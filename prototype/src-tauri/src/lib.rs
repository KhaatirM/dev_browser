use serde::{Deserialize, Serialize};
use std::path::{Path, PathBuf};
use std::process::{Child, Command, Stdio};
use std::sync::Mutex;
use tauri::State;

#[derive(Debug, Clone, Deserialize, Serialize)]
pub struct WorkspaceConfig {
    pub name: String,
    pub root: Option<String>,
    pub engine: EngineConfig,
    pub devtools: Option<DevtoolsConfig>,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
pub struct EngineConfig {
    pub binary: String,
    pub remote_debugging_port: u16,
    pub user_data_dir: String,
    #[serde(default)]
    pub args: Vec<String>,
}

#[derive(Debug, Clone, Deserialize, Serialize)]
pub struct DevtoolsConfig {
    pub open_on_startup: Option<bool>,
}

#[derive(Serialize)]
pub struct WorkspaceSummary {
    pub name: String,
    pub path: String,
}

#[derive(Serialize)]
pub struct EngineStatus {
    pub running: bool,
    pub port: Option<u16>,
    pub browser: Option<String>,
    pub protocol: Option<String>,
    pub target_count: usize,
}

struct AppState {
    workspaces_dir: PathBuf,
    active_workspace: Mutex<Option<WorkspaceConfig>>,
    engine_child: Mutex<Option<Child>>,
}

fn workspaces_dir() -> PathBuf {
    let manifest_dir = PathBuf::from(env!("CARGO_MANIFEST_DIR"));
    manifest_dir.join("..").join("workspaces")
}

fn load_workspace(path: &Path) -> Result<WorkspaceConfig, String> {
    let text = std::fs::read_to_string(path).map_err(|e| e.to_string())?;
    serde_yaml::from_str(&text).map_err(|e| e.to_string())
}

fn expand_path(raw: &str) -> PathBuf {
    if raw.starts_with("~/") {
        if let Some(home) = dirs::home_dir() {
            return home.join(raw.trim_start_matches("~/"));
        }
    }
    PathBuf::from(raw)
}

#[tauri::command]
fn list_workspaces(state: State<'_, AppState>) -> Result<Vec<WorkspaceSummary>, String> {
    let mut out = Vec::new();
    let dir = &state.workspaces_dir;
    if !dir.exists() {
        return Ok(out);
    }
    for entry in std::fs::read_dir(dir).map_err(|e| e.to_string())? {
        let entry = entry.map_err(|e| e.to_string())?;
        let path = entry.path();
        if path.extension().and_then(|e| e.to_str()) != Some("yaml") {
            continue;
        }
        let cfg = load_workspace(&path)?;
        out.push(WorkspaceSummary {
            name: cfg.name,
            path: path.to_string_lossy().into_owned(),
        });
    }
    out.sort_by(|a, b| a.name.cmp(&b.name));
    Ok(out)
}

#[tauri::command]
fn set_active_workspace(state: State<'_, AppState>, name: String) -> Result<(), String> {
    let dir = &state.workspaces_dir;
    for entry in std::fs::read_dir(dir).map_err(|e| e.to_string())? {
        let entry = entry.map_err(|e| e.to_string())?;
        let path = entry.path();
        if path.extension().and_then(|e| e.to_str()) != Some("yaml") {
            continue;
        }
        let cfg = load_workspace(&path)?;
        if cfg.name == name {
            let mut active = state.active_workspace.lock().map_err(|e| e.to_string())?;
            *active = Some(cfg);
            return Ok(());
        }
    }
    Err(format!("Workspace not found: {name}"))
}

fn stop_engine(state: &AppState) -> Result<(), String> {
    let mut child_guard = state.engine_child.lock().map_err(|e| e.to_string())?;
    if let Some(mut child) = child_guard.take() {
        let _ = child.kill();
        let _ = child.wait();
    }
    Ok(())
}

#[tauri::command]
async fn engine_status(state: State<'_, AppState>) -> Result<EngineStatus, String> {
    let active = state.active_workspace.lock().map_err(|e| e.to_string())?;
    let Some(cfg) = active.as_ref() else {
        return Ok(EngineStatus {
            running: false,
            port: None,
            browser: None,
            protocol: None,
            target_count: 0,
        });
    };

    let port = cfg.engine.remote_debugging_port;
    let url = format!("http://127.0.0.1:{port}/json/version");
    let client = reqwest::Client::builder()
        .timeout(std::time::Duration::from_secs(2))
        .build()
        .map_err(|e| e.to_string())?;

    match client.get(&url).send().await {
        Ok(res) if res.status().is_success() => {
            let version: serde_json::Value = res.json().await.map_err(|e| e.to_string())?;
            let list_url = format!("http://127.0.0.1:{port}/json/list");
            let targets: Vec<serde_json::Value> = client
                .get(&list_url)
                .send()
                .await
                .and_then(|r| r.error_for_status())
                .ok()
                .and_then(|r| r.json().await.ok())
                .unwrap_or_default();

            Ok(EngineStatus {
                running: true,
                port: Some(port),
                browser: version
                    .get("Browser")
                    .and_then(|v| v.as_str())
                    .map(String::from),
                protocol: version
                    .get("Protocol-Version")
                    .and_then(|v| v.as_str())
                    .map(String::from),
                target_count: targets.len(),
            })
        }
        _ => Ok(EngineStatus {
            running: false,
            port: Some(port),
            browser: None,
            protocol: None,
            target_count: 0,
        }),
    }
}

#[tauri::command]
fn start_engine(state: State<'_, AppState>) -> Result<String, String> {
    stop_engine(&state)?;

    let cfg = {
        let active = state.active_workspace.lock().map_err(|e| e.to_string())?;
        active
            .clone()
            .ok_or_else(|| "No active workspace".to_string())?
    };

    let binary = expand_path(&cfg.engine.binary);
    if !binary.exists() {
        return Err(format!(
            "Engine binary not found: {}. Build Chromium or update workspaces/*.yaml",
            binary.display()
        ));
    }

    let user_data = expand_path(&cfg.engine.user_data_dir);
    std::fs::create_dir_all(&user_data).map_err(|e| e.to_string())?;

    let mut args = vec![
        format!("--remote-debugging-port={}", cfg.engine.remote_debugging_port),
        format!("--user-data-dir={}", user_data.display()),
        "--no-first-run".to_string(),
        "--no-default-browser-check".to_string(),
        "--disable-features=PreloadMediaEngagementData,MediaEngagementBypassAutoplayPolicies".to_string(),
    ];

    if cfg
        .devtools
        .as_ref()
        .and_then(|d| d.open_on_startup)
        .unwrap_or(false)
    {
        args.push("--auto-open-devtools-for-tabs".to_string());
    }

    for a in &cfg.engine.args {
        args.push(a.clone());
    }

    args.push("about:blank".to_string());

    let child = Command::new(&binary)
        .args(&args)
        .stdin(Stdio::null())
        .stdout(Stdio::null())
        .stderr(Stdio::null())
        .spawn()
        .map_err(|e| format!("Failed to spawn engine: {e}"))?;

    {
        let mut child_guard = state.engine_child.lock().map_err(|e| e.to_string())?;
        *child_guard = Some(child);
    }

    Ok(format!(
        "Started {} on CDP port {}",
        binary.display(),
        cfg.engine.remote_debugging_port
    ))
}

#[tauri::command]
async fn navigate(state: State<'_, AppState>, url: String) -> Result<String, String> {
    let port = {
        let active = state.active_workspace.lock().map_err(|e| e.to_string())?;
        let cfg = active.as_ref().ok_or("No active workspace")?;
        cfg.engine.remote_debugging_port
    };

    let client = reqwest::Client::new();
    let encoded = urlencoding::encode(&url);
    let new_url = format!("http://127.0.0.1:{port}/json/new?{encoded}");
    let new_target: serde_json::Value = client
        .put(&new_url)
        .send()
        .await
        .map_err(|e| e.to_string())?
        .json()
        .await
        .map_err(|e| e.to_string())?;

    let id = new_target
        .get("id")
        .and_then(|v| v.as_str())
        .unwrap_or("?");

    Ok(format!("Opened {url} (target {id})"))
}

#[tauri::command]
async fn reload_active_tab(state: State<'_, AppState>) -> Result<String, String> {
    let port = {
        let active = state.active_workspace.lock().map_err(|e| e.to_string())?;
        let cfg = active.as_ref().ok_or("No active workspace")?;
        cfg.engine.remote_debugging_port
    };

    let client = reqwest::Client::new();
    let list: Vec<serde_json::Value> = client
        .get(format!("http://127.0.0.1:{port}/json/list"))
        .send()
        .await
        .map_err(|e| e.to_string())?
        .json()
        .await
        .map_err(|e| e.to_string())?;

    let target = list
        .iter()
        .find(|t| t.get("type").and_then(|v| v.as_str()) == Some("page"))
        .ok_or("No page target")?;

    let id = target
        .get("id")
        .and_then(|v| v.as_str())
        .ok_or("Missing target id")?;

    client
        .get(format!("http://127.0.0.1:{port}/json/activate/{id}"))
        .send()
        .await
        .map_err(|e| e.to_string())?;

    Ok(format!("Activated target {id} (reload in Chromium window)"))
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    let state = AppState {
        workspaces_dir: workspaces_dir(),
        active_workspace: Mutex::new(None),
        engine_child: Mutex::new(None),
    };

    tauri::Builder::default()
        .plugin(tauri_plugin_shell::init())
        .manage(state)
        .invoke_handler(tauri::generate_handler![
            list_workspaces,
            set_active_workspace,
            start_engine,
            engine_status,
            navigate,
            reload_active_tab,
        ])
        .run(tauri::generate_context!())
        .expect("error while running tauri application");
}
