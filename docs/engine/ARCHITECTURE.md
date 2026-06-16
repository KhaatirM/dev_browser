# Engine Architecture

Dev Browser is built on a **trimmed Chromium fork**. We inherit Blink, V8, the network stack, sandbox, and Chrome DevTools Protocol (CDP). We differentiate in the shell layer (workspaces, resource governor, built-in panels) and in what we **remove** from Chromium's default build.

## Why Chromium

| Requirement | Chromium | Gecko | From scratch |
|---|---|---|---|
| Site compatibility | Excellent | Good | Poor for years |
| DevTools / CDP | Native | Different protocol | Must build |
| WebGPU / WASM / modern APIs | Full | Full | Years behind |
| Playwright / Puppeteer | Works out of the box | Partial | No |
| Resource control | Strip + policy layer | Strip + policy layer | Full control, huge cost |

Chromium is the only engine path that satisfies "all the mechanics Google has" on a realistic timeline.

## Repository layout (two-repo model)

We keep product code in **this repo** (`dev_browser`). The engine lives in a **separate Chromium checkout** managed by `depot_tools`, with patches applied from `engine/patches/`.

```
dev_browser/                    ← this repo (shell, docs, patches, scripts)
engine/
  patches/                      ← quilt-style or `git format-patch` series
  args.gn.devbrowser            ← canonical GN args template
  scripts/                      ← fetch, sync, patch, build helpers

../dev_browser_chromium/        ← local checkout (gitignored, ~30–100 GB)
  src/
    chrome/                     ← branding, resources (may live in fork remote later)
    content/browser/devtools/   ← DO NOT strip
    third_party/blink/          ← DO NOT strip
    v8/                         ← DO NOT strip
```

Long term, maintain a Git remote fork of Chromium (e.g. `github.com/you/devbrowser-chromium`) and point `.gclient` at it. For Phase 1, patch upstream Chromium locally.

## Process model (what we inherit)

Chromium's multi-process architecture is the main source of memory use:

```
Browser process
├── GPU process
├── Network service (often utility)
├── Per-tab (or per-site) renderer processes
├── Extension processes (if enabled)
└── Various utility processes (audio, storage, etc.)
```

Dev Browser controls usage at three levels:

1. **Build time** — disable features in `args.gn` and `strip_list` (see [STRIP_LIST.md](./STRIP_LIST.md))
2. **Runtime policy** — `ResourceGovernor` in the shell (tab discard, process caps, prefetch off)
3. **Workspace defaults** — per-project YAML config (see `prototype/` and future shell)

We do **not** fork Blink or V8 in Phase 1.

## Components we own vs inherit

| Layer | Owner | Notes |
|---|---|---|
| Blink, V8, CC, net | Chromium | Track upstream releases (e.g. stable channel + 2 weeks) |
| DevTools backend + CDP | Chromium | Preserve; extend via CDP clients in shell |
| `chrome/` browser UI | Fork | Replace gradually with dev-first shell |
| Google services | **Removed** | Sync, GCM, variations, UKM, etc. |
| Extensions | Phase 1: optional off | Re-enable when dev workflows need them |
| Dev Browser shell | **Us** | Workspaces, panels, config, branding |

## Build targets

| Target | GN label | Purpose |
|---|---|---|
| Dev Browser (default) | `chrome` | Full browser binary |
| Content shell | `content_shell` | Fast iteration on rendering only |
| Headless | `headless_shell` | CI, automated tests, CDP smoke tests |

Use `content_shell` during early engine bring-up; switch to `chrome` once branding and flags are wired.

## Release cadence

- Track **Chromium stable** branch (`refs/branch-heads/XXXX`)
- Monthly security merge from upstream
- Dev Browser semver independent (e.g. `0.3.0` on Chromium `131.0.6778.x`)

## Security note

Disabling Safe Browsing, component updater, and auto-update shifts responsibility to the user and your release pipeline. Document this in release notes. For a dev tool used on localhost, this is usually acceptable; do not ship the same config to non-technical end users.

## Next documents

- [BUILD.md](./BUILD.md) — machine setup and compile
- [STRIP_LIST.md](./STRIP_LIST.md) — what to remove
- [CDP.md](./CDP.md) — debugging protocol preservation
