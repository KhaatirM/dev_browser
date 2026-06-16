import { invoke } from "@tauri-apps/api/core";

interface WorkspaceSummary {
  name: string;
  path: string;
}

interface EngineStatus {
  running: boolean;
  port: number | null;
  browser: string | null;
  protocol: string | null;
  target_count: number;
}

const workspaceList = document.getElementById("workspace-list")!;
const engineState = document.getElementById("engine-state")!;
const statusLine = document.getElementById("status-line")!;
const cdpLog = document.getElementById("cdp-log")!;
const urlBar = document.getElementById("url-bar") as HTMLInputElement;
const btnStart = document.getElementById("btn-start-engine") as HTMLButtonElement;
const btnNavigate = document.getElementById("btn-navigate") as HTMLButtonElement;
const btnReload = document.getElementById("btn-reload") as HTMLButtonElement;

let activeWorkspace: string | null = null;

function log(message: string) {
  const time = new Date().toLocaleTimeString();
  cdpLog.textContent = `[${time}] ${message}\n` + cdpLog.textContent;
}

async function refreshWorkspaces() {
  const workspaces = await invoke<WorkspaceSummary[]>("list_workspaces");
  workspaceList.innerHTML = "";
  for (const ws of workspaces) {
    const li = document.createElement("li");
    li.textContent = ws.name;
    li.dataset.name = ws.name;
    if (ws.name === activeWorkspace) li.classList.add("active");
    li.addEventListener("click", () => selectWorkspace(ws.name));
    workspaceList.appendChild(li);
  }
  if (!activeWorkspace && workspaces.length > 0) {
    await selectWorkspace(workspaces[0].name);
  }
}

async function selectWorkspace(name: string) {
  activeWorkspace = name;
  await invoke("set_active_workspace", { name });
  await refreshWorkspaces();
  statusLine.textContent = `Active workspace: ${name}`;
  log(`Selected workspace "${name}"`);
}

async function refreshEngineStatus() {
  const status = await invoke<EngineStatus>("engine_status");
  if (status.running) {
    engineState.textContent = `CDP :${status.port} — ${status.target_count} target(s)`;
    engineState.style.color = "var(--accent)";
    btnStart.textContent = "Restart engine";
  } else {
    engineState.textContent = "Not connected";
    engineState.style.color = "var(--muted)";
    btnStart.textContent = "Start engine";
  }
}

btnStart.addEventListener("click", async () => {
  if (!activeWorkspace) {
    log("No workspace selected");
    return;
  }
  try {
    btnStart.disabled = true;
    statusLine.textContent = "Starting engine…";
    const msg = await invoke<string>("start_engine");
    log(msg);
    await refreshEngineStatus();
    statusLine.textContent = "Engine running — page renders in Chromium window";
  } catch (e) {
    log(`Engine error: ${e}`);
    statusLine.textContent = String(e);
  } finally {
    btnStart.disabled = false;
  }
});

btnNavigate.addEventListener("click", async () => {
  const url = urlBar.value.trim();
  if (!url) return;
  try {
    const msg = await invoke<string>("navigate", { url });
    log(msg);
  } catch (e) {
    log(`Navigate error: ${e}`);
  }
});

btnReload.addEventListener("click", async () => {
  try {
    const msg = await invoke<string>("reload_active_tab");
    log(msg);
  } catch (e) {
    log(`Reload error: ${e}`);
  }
});

document.addEventListener("keydown", (e) => {
  if (e.ctrlKey && e.key === "l") {
    e.preventDefault();
    urlBar.focus();
    urlBar.select();
  }
});

refreshWorkspaces();
refreshEngineStatus();
setInterval(refreshEngineStatus, 3000);
