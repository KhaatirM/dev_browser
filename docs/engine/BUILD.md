# Build Environment

Chromium on Windows requires significant disk, RAM, and time for the first build. Plan for **~100 GB disk**, **16 GB RAM minimum** (32 GB recommended), and **2–6 hours** first compile depending on CPU.

## Prerequisites (Windows)

### 1. Visual Studio 2022

Install [Visual Studio 2022](https://visualstudio.microsoft.com/vs/) with:

- Desktop development with C++
- Windows 10/11 SDK (10.0.22621.0 or newer)
- MSVC v143
- C++ ATL (if prompted by `gclient runhooks`)

### 2. depot_tools

```powershell
# Clone depot_tools (one-time, outside the chromium tree)
git clone https://chromium.googlesource.com/chromium/tools/depot_tools.git C:\src\depot_tools

# Add to USER PATH (prepend so depot_tools wins over system python)
[Environment]::SetEnvironmentVariable(
  "Path",
  "C:\src\depot_tools;" + [Environment]::GetEnvironmentVariable("Path", "User"),
  "User"
)

# New terminal after PATH change
gclient --version
```

Set `DEPOT_TOOLS_WIN_TOOLCHAIN=0` only if you use a custom toolchain; default uses Google's pinned MSVC.

### 3. Git configuration

Chromium's hooks expect long paths on Windows:

```powershell
git config --global core.longpaths true
git config --global core.autocrlf false
git config --global core.filemode false
```

## Fetch Chromium

From the `dev_browser` repo root:

```powershell
.\engine\scripts\fetch-chromium.ps1
```

Or manually:

```powershell
mkdir C:\src\dev_browser_chromium
cd C:\src\devbrowser_chromium
fetch --nohooks chromium
cd src
gclient runhooks
gclient sync
```

The checkout defaults to `main`. For a reproducible fork base, pin a branch after fetch:

```powershell
cd C:\src\devbrowser_chromium\src
git checkout -b devbrowser-base refs/remotes/branch-heads/6834   # example; use current stable
gclient sync
```

Check [Chrome release versions](https://chromiumdash.appspot.com/releases) for the current `branch-heads` number.

## Apply Dev Browser configuration

```powershell
# From dev_browser repo root
.\engine\scripts\apply-config.ps1 -ChromiumSrc "C:\src\devbrowser_chromium\src"
```

This copies `engine/args.gn.devbrowser` to `out/DevBrowser/args.gn` and applies patches from `engine/patches/`.

## Generate build files and compile

```powershell
cd C:\src\devbrowser_chromium\src

# Generate ninja files
gn gen out/DevBrowser --args="import(`"C:/Users/admin/Documents/dev_browser/engine/args.gn.devbrowser`")"

# Or if apply-config.ps1 already created out/DevBrowser/args.gn:
gn gen out/DevBrowser

# Build content_shell first (faster smoke test)
autoninja -C out/DevBrowser content_shell

# Full browser
autoninja -C out/DevBrowser chrome
```

Binary locations:

- `out/DevBrowser/content_shell.exe`
- `out/DevBrowser/chrome.exe` (rename to `devbrowser.exe` in packaging step)

## Fast iteration loop

```powershell
# After changing only shell code
autoninja -C out/DevBrowser chrome

# After changing args.gn
gn gen out/DevBrowser
autoninja -C out/DevBrowser chrome

# After gclient sync / upstream merge
gclient runhooks
gn gen out/DevBrowser
autoninja -C out/DevBrowser chrome
```

## Linux (secondary / CI)

```bash
# deps (Debian/Ubuntu example)
sudo apt install git python3 lsb-release sudo
git clone https://chromium.googlesource.com/chromium/tools/depot_tools.git ~/depot_tools
export PATH="$HOME/depot_tools:$PATH"

fetch --nohooks chromium
cd chromium/src
gclient runhooks
gclient sync
./engine/scripts/apply-config.sh ../..   # adapt path to dev_browser clone
gn gen out/DevBrowser
autoninja -C out/DevBrowser chrome
```

See [Chromium Linux build instructions](https://chromium.googlesource.com/chromium/src/+/main/docs/linux/build_instructions.md) for distro-specific packages.

## Troubleshooting

| Symptom | Fix |
|---|---|
| `gn: command not found` | depot_tools not on PATH |
| LINK fatal errors | Run from **x64 Native Tools** prompt or ensure VS C++ installed |
| Python version errors | Use depot_tools bundled python; don't override with old system Python |
| Out of disk | `gclient sync` needs ~30 GB; full tree + out/ needs ~100 GB |
| Hooks fail | `gclient runhooks` again after VS install |
| Slow builds | `sccache` optional; ensure antivirus excludes `out/` and `src/` |

## CI smoke test (headless CDP)

After build:

```powershell
.\out\DevBrowser\chrome.exe --headless=new --remote-debugging-port=9222 --dump-dom https://example.com
```

See [CDP.md](./CDP.md) for the full verification checklist.
