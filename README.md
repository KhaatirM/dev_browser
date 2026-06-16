# Dev Browser

A dedicated browser for developers — Chromium-compatible platform, DevTools/CDP-native, lean by default, organized around **workspaces**.

> **Paused (disk space):** Chromium checkout did not finish locally. All project code and docs are in this repo. To pick up later, start with **[docs/RESUME.md](docs/RESUME.md)**.

## Roadmap (current order)

| Phase | Status | Location |
|---|---|---|
| **1. Engine path** | Docs + scripts ready | [`docs/engine/`](docs/engine/), [`engine/`](engine/) |
| **2. UX prototype** | Tauri shell scaffold | [`prototype/`](prototype/), [`docs/ux/`](docs/ux/) |
| **3. Product spec** | MVP defined | [`docs/product/MVP.md`](docs/product/MVP.md) |

## Quick start — Engine (Windows)

**Requirements:** ~100 GB disk, Visual Studio 2022, Git

```powershell
# 1. Fetch Chromium (~60+ GB download; see RESUME.md for disk requirements)
.\engine\scripts\fetch-chromium-fixed.ps1

# 2. Apply Dev Browser GN args + patches
.\engine\scripts\apply-config.ps1 -ChromiumSrc "C:\src\devbrowser_chromium\src"

# 3. Build (first compile: 2–6 hours)
cd C:\src\devbrowser_chromium\src
autoninja -C out/DevBrowser content_shell   # smoke test
autoninja -C out/DevBrowser chrome          # full browser

# 4. CDP smoke test
.\out\DevBrowser\chrome.exe --remote-debugging-port=9222 --user-data-dir=$env:TEMP\devbrowser-test about:blank
node C:\Users\admin\Documents\dev_browser\engine\scripts\cdp-smoke.mjs
```

See [docs/engine/BUILD.md](docs/engine/BUILD.md) for full setup.

## Quick start — UX prototype

```powershell
cd prototype
npm install
npm run tauri dev
```

Edit `prototype/workspaces/example.yaml` and set `engine.binary` to Chrome or your built `chrome.exe`.

See [docs/ux/PROTOTYPE.md](docs/ux/PROTOTYPE.md).

## Repository layout

```
dev_browser/
├── docs/
│   ├── engine/          # Architecture, build, strip list, CDP
│   ├── product/         # MVP specification
│   └── ux/              # Prototype design
├── engine/
│   ├── args.gn.devbrowser
│   ├── patches/         # Chromium patch series
│   └── scripts/         # fetch, apply-config, cdp-smoke
└── prototype/           # Tauri shell (Phase 2)
```

Chromium source lives **outside** this repo at `C:\src\devbrowser_chromium\` by default.

## Key documents

- **[Resume guide](docs/RESUME.md)** — clone, cleanup, and continue after pausing
- [Work log](docs/WORK_LOG.md) — session timestamps (EST)
- [Engine architecture](docs/engine/ARCHITECTURE.md)
- [Strip list](docs/engine/STRIP_LIST.md) — what we remove from Chromium
- [CDP preservation](docs/engine/CDP.md)
- [MVP product spec](docs/product/MVP.md)
