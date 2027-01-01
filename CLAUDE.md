# Working on Josh's Xteink X4 Pro apps

Read `docs/device-notes.md` and `docs/icon-style.md` before designing or changing an app, and `docs/workflow.md` for the
process. Add anything new learned on the device to `docs/device-notes.md` (with firmware build and
date) and keep `docs/apps.md` current.

## Process

* Projects use the layout `PROJECT/app/{manifest.json, icon.png, src/*.lua, data/}`. Build with
  `python3 tools/build_app.py PROJECT`; never hand edit `build/` or `index.lua`.
* Every build must pass the Lua 5.5 compile check and stay under 512 KB of code. Never assign to a
  for loop variable.
* The device's Lua has 32 bit integers. Every test runs on `tools/lua32.py` (the harness does), never on plain lupa.
* Test in the harness (`tools/harness.py`) before handing over: screenshots of changed screens,
  draw counts under about 1000, a click fuzzer for anything with many screens.
* Always optimize for tap responsiveness and screen refreshes, on every build (`docs/workflow.md`, step 7).
  Measure the common taps with `h.cost(...)` before and after the change: at most 150,000 Lua steps for
  a tap within a screen, and no large unexplained increase over the last version. Fix it before handing
  over, and give the numbers when they changed much.
* Bump `version` in the manifest for every package handed over. Never change `app_id`.
* Name every delivered file with the app's display name and version: `NYT Games 0.2.3.xtapp` and
  `NYT Games 0.2.3 preview.png` (display name and version from the manifest, a space between, only
  letters, digits, spaces and dots). `build_app.py` now writes the versioned `.xtapp` name itself; name
  the preview PNG the same way, and use the same names when saving to `E:\XTApps`.
* Deliver the `.xtapp` plus a preview PNG of the changed screens. Say plainly what was tested only
  on the PC and what needs checking on the device.
* Icons: every app uses the icon style in `docs/icon-style.md`. When you build or change an app, copy
  `assets/icons/<app_id>.png` to `PROJECT/app/icon.png` (bump the version), or for a new app draw one
  following that doc. Run `python3 tools/check_icon.py PROJECT` and look at the `--sheet` output at
  real size before delivering; the build prints a warning when the icon does not conform.
* Wrap `on_draw` and `on_input` in `pcall` and draw the error on screen, so a device photo shows
  the cause.
* Every app shows its current version in the bottom right corner of the main menu screen, so Josh
  can confirm which build is running. Read it from the manifest `version`.

## Josh's preferences

* No emojis. No dashes in responses, documents or text shown in the apps. Concise and factual.
* App icons have no border and follow the thin line style in `docs/icon-style.md`.
* Rim Runner: all hatching at an angle, never vertical or horizontal.
* He tries builds on the device and reports with photos; expect to iterate.
