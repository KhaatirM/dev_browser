# Chromium Strip List

Goal: remove consumer/Google overhead while keeping **rendering, JS, network, sandbox, and CDP** intact.

Status key: `[ ]` not started · `[~]` in progress · `[x]` done

## Never remove (platform + dev)

These directories/features are required for a developer browser:

- `third_party/blink/` — rendering
- `v8/` — JavaScript
- `content/browser/devtools/` — DevTools backend
- `third_party/devtools-frontend/` — DevTools UI (or embed external frontend)
- `services/network/` — HTTP stack
- `gpu/` — WebGL / WebGPU
- `sandbox/` — process isolation
- Remote debugging flags and CDP endpoints
- `storage/`, `sql/`, IndexedDB, Cache API
- WebSocket, WebRTC (if game/voice dev needed)
- WebAssembly runtime
- Source maps support in DevTools

## Phase 1 — Remove or disable (high impact, low dev risk)

### Google account & sync

| Item | GN / patch approach | Savings |
|---|---|---|
| Google Sync | `enable_google_now = false`, remove sign-in UI | Memory + background network |
| Gaia / OAuth sign-in | `enable_dice_support = false` | Fewer services |
| Google API keys dependency | Empty keys + `use_official_google_api_keys = false` | Telemetry endpoints |

### Telemetry & experiments

| Item | Approach | Notes |
|---|---|---|
| UKM (metrics) | `enable_ukm = false` | Keep local tracing |
| Field trials / variations | `disable_fieldtrial_testing_config = true` | Predictable behavior for devs |
| Crash reporting to Google | `enable_crashpad = false` or local-only | Use your own crash pipeline later |
| RLZ | `enable_rlz = false` | |

### Consumer features

| Item | Approach |
|---|---|
| Safe Browsing | `safe_browsing_mode = 0` — **dev risk accepted** |
| Translate | `enable_translate = false` |
| Media Router / Cast | `enable_media_router = false` |
| Hangouts / Duo integration | Remove services |
| Shopping / coupons / promos | Strip UI and keyed-service factories |
| Optimization hints | `enable_optimization_hints = false` |
| Background sync (push) | Disable unless testing PWA push |
| Autofill server upload | Keep local autofill, disable sync |
| Password manager sync | Local only |
| Supervised users / Family Link | Off |
| Chrome Web Store integration | Off in Phase 1; revisit for extensions |

### Update & component infrastructure

| Item | Approach | Notes |
|---|---|---|
| Google update ( Omaha ) | Replace with Dev Browser updater later | Ship manual updates in alpha |
| Component updater (widevine, etc.) | Minimal set only | May need CRLSet; skip SW reporter |
| Widevine CDM | Optional off | No Netflix; fine for dev |

### Extensions (Phase 1 default: off)

| Item | Approach | Notes |
|---|---|---|
| Extension system | `enable_extensions = false` | **Re-enable in Phase 2** for React/Vue devtools |
| Native Messaging | Follows extensions | |

## Phase 2 — Trim further (measure first)

| Item | Approach | Tradeoff |
|---|---|---|
| PDF viewer | `enable_pdf = false` | Use system viewer |
| Print preview | Simplify | |
| NaCl | Already deprecated; ensure off | |
| VR / XR | `enable_vr = false` unless game dev | |
| Lens / image search | Remove | |
| Tab search / tab groups UI | Replace with workspace UI | |
| Prefetch / prerender | Default off via policy | Faster dev, less RAM |
| Site isolation per origin | Configurable to per-site | Major memory lever |

## Phase 3 — Runtime policy (shell, not compile)

Not compile flags — enforced by Dev Browser shell:

- Tab hibernation after N minutes idle
- Max renderer process count
- Kill service workers on workspace close
- Disable `dns_prefetch` and `preconnect` by default
- Block third-party cookies by default (configurable)

## Patch workflow

1. Make the change in `chromium/src` locally
2. `git diff > ../../dev_browser/engine/patches/NNNN-description.patch`
3. Document the patch in the table below
4. `apply-config.ps1` applies patches in order

### Patch log

| ID | File / area | Description | Status |
|---|---|---|---|
| 0001 | `chrome/BUILD.gn` | Branding binary name `devbrowser` | `[ ]` |
| 0002 | `google_apis/` | Stub API keys, no outbound calls | `[ ]` |
| 0003 | `chrome/browser/ui/` | Remove sign-in promo UI | `[ ]` |
| 0004 | `components/ukm/` | Disable UKM keyed services | `[ ]` |

## Verification after each strip

Run the [CDP smoke checklist](./CDP.md#smoke-checklist) and:

```powershell
# Must still work
chrome.exe --remote-debugging-port=9222
# DevTools opens, Console/Network/Sources functional
# Navigate to a React/Vite app, HMR works
# webgpu sample runs (if WebGPU enabled in args.gn)
```

## Reference: canonical GN args

See `engine/args.gn.devbrowser` in this repo for the aggregated flag set implementing Phase 1 strips.
