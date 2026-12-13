# Working on Josh's Xteink X4 Pro apps

Read `docs/device-notes.md` before designing or changing an app, and `docs/workflow.md` for the
process. Add anything new learned on the device to `docs/device-notes.md` (with firmware build and
date) and keep `docs/apps.md` current.

## Process

* Projects use the layout `PROJECT/app/{manifest.json, icon.png, src/*.lua, data/}`. Build with
  `python3 tools/build_app.py PROJECT`; never hand edit `build/` or `index.lua`.
* Every build must pass the Lua 5.5 compile check and stay under 512 KB of code. Never assign to a
  for loop variable.
* Test in the harness (`tools/harness.py`) before handing over: screenshots of changed screens,
  draw counts under about 1000, a click fuzzer for anything with many screens.
* Bump `version` in the manifest for every package handed over. Never change `app_id`.
* Name every delivered file with the app's display name and version: `NYT Games 0.2.3.xtapp` and
  `NYT Games 0.2.3 preview.png` (display name from the manifest, version from the manifest, a space
  between, only letters, digits, spaces and dots). `build_app.py` writes `<app_id>.xtapp` in the project
  folder; copy it to the versioned name when delivering, and use the same name when saving it to
  `E:\XTApps`.
* Deliver the `.xtapp` plus a preview PNG of the changed screens. Say plainly what was tested only
  on the PC and what needs checking on the device.
* Wrap `on_draw` and `on_input` in `pcall` and draw the error on screen, so a device photo shows
  the cause.

## Josh's preferences

* No emojis. No dashes in responses, documents or text shown in the apps. Concise and factual.
* App icons have no border.
* Rim Runner: all hatching at an angle, never vertical or horizontal.
* He tries builds on the device and reports with photos; expect to iterate.
