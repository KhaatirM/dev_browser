# Resuming Dev Browser (after disk cleanup)

This document picks up where the project left off when local disk space ran out during the Chromium checkout.

**Repository:** [github.com/KhaatirM/dev_browser](https://github.com/KhaatirM/dev_browser)

---

## What is already done (in this repo)

| Area | Status |
|---|---|
| Engine docs | Architecture, build guide, strip list, CDP notes |
| Engine config | `engine/args.gn.devbrowser`, patch placeholder |
| Fetch/build scripts | PowerShell scripts under `engine/scripts/` |
| UX prototype | Tauri + Vite shell with workspace YAML |
| Product spec | MVP in `docs/product/MVP.md` |
| CDP smoke test | Verified against stock Chrome (`cdp-smoke.mjs`) |

## What was blocked locally

Chromium `gclient sync` failed at ~37% with **No space left on device** (~237 GB total disk, ~0.7 GB free after partial checkout).

- Partial checkout lived at `C:\src\devbrowser_chromium\` (~60+ GB downloaded before sync failed)
- Failed deps were moved under `_bad_scm\` (catapult, dawn, devtools-frontend, etc.)
- `gclient runhooks` also failed (vpython cache could not write)

**You need a machine with ~100–150 GB free** for sync + first build (not just the initial git clone).

---

## Safe to delete locally (to free space)

Delete these **before** or **after** cloning this repo from GitHub. None of them are required in git.

| Path | Approx. size | Notes |
|---|---|---|
| `C:\src\devbrowser_chromium\` | 60+ GB | Partial Chromium checkout — delete entirely |
| `C:\Users\admin\AppData\Local\vpython-root.0\` | varies | vpython wheel cache; safe to delete |
| `C:\src\depot_tools\` | small | Re-downloaded by `install-prerequisites.ps1` |
| `C:\src\node\` | ~50 MB | Portable Node; reinstall if needed |

**Keep or re-clone:** `C:\Users\admin\Documents\dev_browser\` (this repo) — or clone fresh from GitHub.

---

## Fresh start on a new machine

### 1. Clone this repo

```powershell
git clone https://github.com/KhaatirM/dev_browser.git
cd dev_browser
```

### 2. Prerequisites (Windows)

- **Disk:** 100–150 GB free on the drive that will hold Chromium (default `C:\src\`)
- **Visual Studio 2022** with "Desktop development with C++" workload
- **Git** for Windows
- **Rust** (for Tauri prototype): https://rustup.rs
- **Node.js** 18+ (for prototype + CDP smoke test)

Run the helper script (installs depot_tools, checks tools):

```powershell
.\engine\scripts\install-prerequisites.ps1
```

If Node MSI install fails (no admin), use a portable Node and add it to `PATH`, as done previously at `C:\src\node`.

### 3. Fetch Chromium

Use the **fixed** fetch script (handles SSL revocation errors on some networks):

```powershell
cd C:\path\to\dev_browser
.\engine\scripts\fetch-chromium-fixed.ps1
```

Defaults:

- Output: `C:\src\devbrowser_chromium`
- Depot tools: `C:\src\depot_tools`

If `src/` already exists from a partial run, the script skips `fetch` and runs `gclient runhooks` then `gclient sync -D`. For a clean retry after disk cleanup, **delete** `C:\src\devbrowser_chromium` first.

Alternate drive (if you have D: or external SSD):

```powershell
.\engine\scripts\fetch-chromium-fixed.ps1 -OutputDir "D:\devbrowser_chromium"
```

Then pass that path to `apply-config.ps1` below.

**Expect:** multi-hour download; `STALL DETECTED` every 5 minutes during sync is normal.

### 4. Apply Dev Browser GN config

```powershell
.\engine\scripts\apply-config.ps1 -ChromiumSrc "C:\src\devbrowser_chromium\src"
```

### 5. Build

```powershell
cd C:\src\devbrowser_chromium\src
autoninja -C out/DevBrowser content_shell   # quick smoke
autoninja -C out/DevBrowser chrome          # full browser (2–6 hours first time)
```

Full details: [docs/engine/BUILD.md](engine/BUILD.md)

### 6. CDP smoke test

With built Chrome or stock Chrome on port 9222:

```powershell
.\engine\scripts\launch-chrome-debug.ps1   # or your chrome.exe path
node .\engine\scripts\cdp-smoke.mjs
```

Note: Chrome 120+ requires **PUT** (not GET) for `/json/new` — already fixed in scripts and prototype.

### 7. UX prototype (no custom build required)

```powershell
cd prototype
npm install
npm run tauri dev
```

Edit `prototype/workspaces/example.yaml` — set `engine.binary` to Chrome or your built `chrome.exe`.

---

## Project phases (roadmap)

1. **Engine** — finish sync, build, apply strip list patches (`docs/engine/STRIP_LIST.md`)
2. **Prototype** — wire Tauri shell to custom `chrome.exe`
3. **Product** — implement MVP features (`docs/product/MVP.md`)

---

## Session log

See [WORK_LOG.md](WORK_LOG.md) for dated EST timestamps of prior work.

---

## Quick checklist when you return

- [ ] Machine has 100+ GB free (or use `-OutputDir` on another drive)
- [ ] Clone `KhaatirM/dev_browser` from GitHub
- [ ] Run `install-prerequisites.ps1`
- [ ] Delete any old `C:\src\devbrowser_chromium` if present
- [ ] Run `fetch-chromium-fixed.ps1` to completion
- [ ] Run `apply-config.ps1` then build per BUILD.md
- [ ] Run `cdp-smoke.mjs` against built browser
- [ ] Point prototype `example.yaml` at your binary
