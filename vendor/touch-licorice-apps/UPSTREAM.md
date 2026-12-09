# Vendored from omer-faruq-xteink/touch-licorice-apps

Source: https://github.com/omer-faruq-xteink/touch-licorice-apps (MIT, see LICENSE and NOTICE.md)
Commit: c0d04ba30464b032a3b8d07fc28467cd0ddbcc16 (2026-12-08)
Previous: b68125f849ad61a5bd778883bc733c1149624df7 (2026-11-18)

Copied unchanged, keeping the upstream folder layout because the scripts find each other by
relative path (`bundle.py` looks for `../gamekit.lua`, `xtpack.py` imports `tools/vendor/xtapp.py`):

| file | what it does |
|---|---|
| `xtpack.py` | packs an app folder (manifest.json, index.lua, icon.png, data/) into an encrypted `.xtapp` |
| `tools/vendor/xtapp.py`, `mksd.py` | the package format and device key that `xtpack.py` uses (MIT, see LICENSE-x4pro-emu) |
| `tools/gamekit/gamekit.lua` | the shared kit (`kit.*`): fonts, text width and wrap, storage, buttons, modal dialogs, key debounce |
| `tools/gamekit/bundle.py` | joins gamekit.lua and an app's `src/*.lua` into one `index.lua` with a small `require` |
| `tools/gamekit/harness.py` | upstream's own offline test harness (lupa) |
| `tools/gamekit/*.lua` | optional shared modules: `cards`, `imgview`, `ai`, `aiui`, `fsrs`, `highlights`, `links`, `offline`, `today` |
| `tools/lualint55.py` | static check for code Lua 5.5 rejects (assigning to a for loop variable) |
| `docs/firmware-notes.md` | upstream's reverse engineering and probe notes for the firmware |

To refresh: clone upstream, copy the same files over these, update the commit line above, then
build the template app (`python3 tools/build_app.py template`) to check nothing broke.
