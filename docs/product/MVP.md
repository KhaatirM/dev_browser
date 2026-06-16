# Dev Browser — Product Specification (MVP)

Version: 0.1 (draft)  
Audience: software, web, and game developers who live in the browser during build/test cycles.

## Vision

A **development runtime for the web**: Chromium-compatible platform, DevTools/CDP-native, lean by default, organized around **workspaces** instead of consumer browsing habits.

## Personas

| Persona | Primary need |
|---|---|
| Web developer | Fast iteration, network control, multi-viewport, HMR-friendly |
| Software developer | API debugging, storage inspection, automation (Playwright) |
| Game developer (web) | WebGPU/WebGL perf, input latency, WASM inspection |

## MVP scope (v0.1 — "Engine + Shell")

Ship when: trimmed Chromium builds, CDP smoke passes, Tauri shell connects to engine.

### P0 — Must ship

| Feature | Acceptance criteria |
|---|---|
| Chromium fork builds on Windows | `chrome.exe` launches; strip list Phase 1 applied |
| CDP preserved | [CDP smoke checklist](./engine/CDP.md#smoke-checklist) passes |
| Workspace config file | YAML per project; load on startup |
| External engine attach | Shell launches or attaches to `chrome --remote-debugging-port` |
| DevTools one keystroke | F12 or Ctrl+Shift+I opens/docks inspector |
| User-data isolation | Each workspace has its own `--user-data-dir` |
| Lean defaults | Prefetch off, extensions off, no Google sign-in UI |
| Basic tab strip | Open URL, back/forward, reload |

### P1 — Should ship (v0.2)

| Feature | Acceptance criteria |
|---|---|
| Multi-viewport pane | 2–3 synchronized viewports, one URL |
| Network throttle preset | Offline, Slow 3G, custom in workspace YAML |
| Local HTTPS trust | Workspace can trust dev CA cert path |
| Performance overlay | FPS + memory badge toggle |
| HAR export | From built-in network panel or DevTools shortcut |
| `devbrowser open <url>` CLI | Opens URL in active workspace |

### P2 — Later (v0.3+)

| Feature | Notes |
|---|---|
| Extensions re-enabled | React/Vue/Redux devtools via Web Store or sideload |
| Network mock / replay | HAR-based, CDP Network domain |
| WebGPU frame debugger | Custom CDP panel |
| Team workspace sync | Export/import workspace packs |
| Auto-update channel | Replace disabled Omaha updater |
| Linux/macOS builds | After Windows stable |

## Explicit non-goals (MVP)

- Consumer features: sync, shopping, translate, cast
- Competing with Firefox/Safari on general browsing
- Mobile builds
- Proprietary protocol replacing CDP
- Full IDE replacement (editor, git UI stay in VS Code / etc.)

## Workspace config schema (v1)

```yaml
# ~/.devbrowser/workspaces/my-app.yaml
name: my-app
root: C:/projects/my-app

engine:
  binary: C:/src/devbrowser_chromium/src/out/DevBrowser/chrome.exe
  remote_debugging_port: 9222
  user_data_dir: ~/.devbrowser/profiles/my-app
  args:
    - --disable-features=PreloadMediaEngagementData,MediaEngagementBypassAutoplayPolicies

network:
  throttle: none          # none | offline | slow-3g | custom
  proxy: null
  trust_ca: null          # path to dev root CA

devtools:
  dock: right             # right | bottom | undocked
  open_on_startup: false

viewports:
  - name: desktop
    width: 1280
    height: 800
  - name: mobile
    width: 390
    height: 844
    device_scale_factor: 3

resource:
  discard_inactive_tabs_minutes: 30
  max_renderer_processes: 8
```

## Success metrics

| Metric | Target (MVP) |
|---|---|
| Cold start RAM (1 tab, example.com) | ≤ 60% of stock Chrome same scenario |
| CDP compatibility | Playwright `connectOverCDP` works |
| Time to attach DevTools | < 500 ms from keystroke |
| Workspace switch | < 2 s including profile swap |

## Phasing map

```
Phase 0 (now)     Engine docs, GN args, fetch scripts, CDP checklist
Phase 1           First successful trimmed chromium build
Phase 2 (proto)   Tauri shell + workspace YAML + CDP attach
Phase 3           Multi-viewport, network throttle, perf overlay
Phase 4           Extensions, mock/replay, installers
```

## Open decisions

| Decision | Options | Recommendation |
|---|---|---|
| Shell framework | Tauri vs native C++ Views | Tauri for prototype; C++ when replacing chrome UI |
| Extension support timing | v0.2 vs v0.3 | v0.3 — built-in tools first |
| Safe Browsing | On vs off | Off for dev; warn in docs |
| Branding | Fork `chrome/` vs wrapper | Wrapper first; fork branding in Phase 1 patches |
