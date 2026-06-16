# Engine Patches

Apply ordered patches to the Chromium checkout after `gclient sync`.

Naming: `NNNN-short-description.patch` (e.g. `0001-devbrowser-branding.patch`)

Document each patch in [STRIP_LIST.md](../docs/engine/STRIP_LIST.md#patch-log).

`apply-config.ps1` applies all `*.patch` files in numeric order using `git apply` from `chromium/src`.
