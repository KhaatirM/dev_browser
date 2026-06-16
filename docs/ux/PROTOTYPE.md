# UX Prototype

Phase 2 shell: validates **workspace model**, **CDP attach**, and **dev-first layout** before investing in a native C++ chrome UI replacement.

## Stack

| Layer | Choice | Why |
|---|---|---|
| Shell | [Tauri 2](https://v2.tauri.app/) | Native window, low overhead, Rust backend |
| Webview | WebView2 (Windows) | Matches engine family; prototype UI only |
| Engine | External Chromium binary | Built from `engine/`; shell does not embed Blink |
| Config | YAML | Human-editable workspaces |

The prototype webview is **only the browser chrome UI** (tabs, sidebar, settings). Actual page rendering happens in the Chromium process connected via CDP.

## Architecture

```
┌─────────────────────────────────────────────────────────┐
│  Tauri window (prototype UI — React)                    │
│  ┌─────────────┬──────────────────────────────────────┐ │
│  │ Workspaces  │  Tab bar + URL bar + dev panels      │ │
│  │ sidebar     │  (controls only — not page content)  │ │
│  └─────────────┴──────────────────────────────────────┘ │
└───────────────────────────┬─────────────────────────────┘
                            │ spawn / CDP
                            ▼
┌─────────────────────────────────────────────────────────┐
│  devbrowser chrome.exe                                  │
│  --remote-debugging-port=9222                           │
│  --user-data-dir=<workspace profile>                    │
│  Renders web pages in separate OS window (Phase 2)      │
│  or embedded via future native integration (Phase 4)    │
└─────────────────────────────────────────────────────────┘
```

Phase 2 launches Chromium as a **separate window** controlled via CDP. Phase 4 explores embedding or replacing `chrome/browser/ui`.

## Run the prototype

### Prerequisites

- [Rust](https://rustup.rs/)
- [Node.js 18+](https://nodejs.org/)
- WebView2 Runtime (usually preinstalled on Windows 11)
- Built or stock Chromium with remote debugging

### Setup

```powershell
cd prototype
npm install
npm run tauri dev
```

### Configure engine path

Copy `workspaces/example.yaml` and set `engine.binary` to your built `chrome.exe`:

```yaml
engine:
  binary: C:/src/devbrowser_chromium/src/out/DevBrowser/chrome.exe
  remote_debugging_port: 9222
```

### Keyboard shortcuts (prototype)

| Key | Action |
|---|---|
| Ctrl+Shift+I | Open DevTools (via CDP `Page.bringToFront` + auto-open flag) |
| Ctrl+L | Focus URL bar |
| Ctrl+T | New tab (CDP `Target.createTarget`) |

## What this validates

- [ ] Workspace YAML load/save
- [ ] Spawn engine with correct flags per workspace
- [ ] CDP connection and tab list sync
- [ ] Navigate active tab from shell URL bar
- [ ] Switch workspace → new user-data-dir + process

## What this does not validate

- Trimmed binary size / RAM (engine path)
- Embedded web content in same window (deferred)
- Multi-viewport sync (P1 — add panel after CDP attach works)

## Next steps after prototype

1. Wire `Page.navigate` from URL bar to active CDP target
2. Add viewport pane using CDP `Emulation.setDeviceMetricsOverride`
3. Replace separate Chromium window with embedded approach or custom Views UI
