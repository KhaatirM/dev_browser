# Chrome DevTools Protocol (CDP) Preservation

Dev Browser must remain **CDP-compatible** so DevTools, Playwright, Puppeteer, and custom panels work without proprietary glue.

## What CDP requires in the tree

| Component | Path (approx) | Purpose |
|---|---|---|
| DevTools agent | `content/browser/devtools/` | Per-target debugging |
| Inspector protocol | `third_party/inspector_protocol/` | Code generation |
| DevTools frontend | `third_party/devtools-frontend/` | Built-in inspector UI |
| Remote debugging | `chrome/browser/devtools/` | `--remote-debugging-port`, WebSocket |
| Headless mode | `headless/` | CI and automation |

**Do not** add these to the strip list.

## Required compile / GN settings

In `args.gn.devbrowser`:

```gn
enable_devtools = true
# Do not set is_debug = true for shipping builds (huge binary)
# symbol_level = 1  # for crash stacks in beta
```

Avoid:

```gn
# NEVER for Dev Browser
enable_devtools = false
headless_use_embedded_resources = false  # only if you know the impact
```

## Required command-line flags (must work)

| Flag | Use |
|---|---|
| `--remote-debugging-port=9222` | Playwright, Puppeteer, external tools |
| `--user-data-dir=<path>` | Isolated profiles / workspaces |
| `--auto-open-devtools-for-tabs` | Dev-first default (optional default) |
| `--disable-extensions` | Fine when extensions compiled out |
| `--headless=new` | CI smoke tests |
| `--enable-logging --v=1` | Engine debugging |

## Smoke checklist

After every strip patch or GN change, verify:

### 1. Remote debugging endpoint

```powershell
$chrome = "C:\src\devbrowser_chromium\src\out\DevBrowser\chrome.exe"
Start-Process $chrome -ArgumentList @(
  "--remote-debugging-port=9222",
  "--user-data-dir=$env:TEMP\devbrowser-cdp-test",
  "about:blank"
)
Start-Sleep -Seconds 2
Invoke-RestMethod http://127.0.0.1:9222/json/version
```

Expect JSON with `Browser`, `Protocol-Version`, `webSocketDebuggerUrl`.

Open a new tab via CDP (Chrome 120+ requires **PUT**, not GET):

```powershell
Invoke-RestMethod -Method Put "http://127.0.0.1:9222/json/new?https://example.com"
```

Or run the full smoke script: `.\engine\scripts\cdp-smoke.ps1`

### 2. DevTools UI

1. Open `chrome://inspect` or attach from `devtools://` frontend
2. Open **Console**, **Network**, **Sources** on `https://example.com`
3. Set breakpoint in inline script — must hit

### 3. Source maps

1. Load a Vite/React dev server (`npm run dev`)
2. Sources panel shows original `.tsx` paths
3. Breakpoints bind to original sources

### 4. Network presevation

1. Record network log
2. Export HAR from DevTools
3. WebSocket frames visible on a WS echo test page

### 5. Playwright compatibility

```javascript
const { chromium } = require('playwright');
const browser = await chromium.connectOverCDP('http://127.0.0.1:9222');
const page = browser.contexts()[0].pages()[0];
await page.goto('https://example.com');
```

### 6. WebGPU (game dev path)

1. Open https://webgpu.github.io/webgpu-samples/
2. Sample renders; no GL fallback errors in console

## CDP extensions (Dev Browser shell)

The shell will add **CDP clients** (not protocol forks) for built-in panels:

```
┌─────────────────┐     WebSocket CDP      ┌──────────────────┐
│  Dev Browser    │ ◄────────────────────► │  Browser process │
│  Shell (Rust/   │                        │  + renderers     │
│   C++/Tauri)    │                        └──────────────────┘
│  Built-in panels│
└─────────────────┘
```

Use existing libraries:

- **Rust:** `chromiumoxide`, `headless_chrome`
- **Node:** `chrome-remote-interface`, `puppeteer-core`
- **C++:** `devtools-frontend` embedding or direct protocol client

Do **not** patch CDP message formats unless upstream does — stay compatible.

## Automation in CI

```yaml
# Example GitHub Actions step (Linux headless)
- name: CDP smoke
  run: |
    ./out/DevBrowser/chrome --headless=new --remote-debugging-port=9222 &
    sleep 3
    curl -sf http://127.0.0.1:9222/json/version
    node scripts/cdp-smoke.mjs
```

Add `engine/scripts/cdp-smoke.mjs` when CI is wired (checks version + navigates via CDP).

## Regression signals

If any of these break after a strip, **revert the strip**:

- `Runtime.enable` / `Debugger.enable` fail
- `Network.getResponseBody` missing
- Source map resolution fails universally
- `--remote-debugging-port` silently ignored
- Playwright `connectOverCDP` throws
