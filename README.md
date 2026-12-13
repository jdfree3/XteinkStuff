# XteinkStuff

Everything needed to build apps (InkApps) for the **Xteink X4 Pro** e-reader running the stock
**XTOS Licorice** firmware: the build and pack toolchain, an offline test harness, a starter app,
and the notes on how the device really behaves.

## Quick start

```bash
pip install lupa cryptography pillow numpy
cp -r template ../myapp              # a project is a folder with app/ inside
# edit ../myapp/app/manifest.json (app_id, display_name, version) and ../myapp/app/src/main.lua
python3 tools/build_app.py ../myapp  # bundle, check against Lua 5.5, pack -> ../myapp/My App 0.1.0.xtapp
```

Install: put the reader in USB mode, copy the `.xtapp` to the SD card root, then on the reader open
**All Files**, tap the package and choose **Install**. The app appears in the drawer under Ink App.

## What is here

| path | what it is |
|---|---|
| [`docs/workflow.md`](docs/workflow.md) | the end to end process, from idea to the app on the device, and how updates go out |
| [`docs/device-notes.md`](docs/device-notes.md) | the API and the device's limits as found on real hardware (read before designing) |
| [`docs/testing.md`](docs/testing.md) | the PC harness: screenshots, taps, fuzzing, layout and balance bots |
| [`docs/art-pipeline.md`](docs/art-pipeline.md) | drawing art for the device: vector art rules, PNG art, the layered portrait method |
| [`docs/apps.md`](docs/apps.md) | the apps built so far and where each one's source and data live |
| [`CLAUDE.md`](CLAUDE.md) | standing instructions for Claude sessions working on these apps |
| `tools/build_app.py` | one command build: bundle, minify, size check, Lua 5.5 compile check, pack |
| `tools/harness.py` | runs a built app on the PC under Lua 5.5 with a fake host, renders PNG screenshots |
| `apps/` | every app built so far: source, tests, art and the shipped `.xtapp` (see `apps/README.md`) |
| `template/` | a minimal working app with a smoke test; copy it to start a new app |
| `examples/portrait-art/` | the layered PNG portrait pipeline from Rim Runner (prep script and runtime compositor) |
| `vendor/touch-licorice-apps/` | `xtpack.py`, gamekit and firmware notes from Omer Faruk Inel's MIT licensed toolkit |

## Credits

The packer, the package format code, gamekit and the firmware research come from
[omer-faruq-xteink/touch-licorice-apps](https://github.com/omer-faruq-xteink/touch-licorice-apps)
(MIT). See `vendor/touch-licorice-apps/UPSTREAM.md` for the exact files and commit.
