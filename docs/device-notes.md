# Device notes: what the X4 Pro and XTOS Licorice really do

Findings from real hardware. Each has the firmware build or date where known. The detailed probe
logs from the toolkit author are in `vendor/touch-licorice-apps/docs/firmware-notes.md`; this page
is the short version plus what we found ourselves building Josh's apps (Dec 2026, firmware
XTOS Licorice **26120501**). When something new is learned on the device, add it here.

## The hardware

* Screen **480 x 800** portrait, e-ink. Primitives are black on white; there is no grey ink for
  lines, fills or text.
* **No flat greys anywhere:** grey images are drawn as black and white dots (see Images and
  art-pipeline.md, "Shading").
* Touch screen plus side buttons. Lua heap about 1 MB.
* The sleep screen (Settings) accepts a **480 x 800 PNG**.

## The app model

* One Lua file runs: `index.lua` (made by `build_app.py` from `src/`). There is no `require` for
  package files, so the bundler adds its own.
* Entry points (globals): `on_load(ctx)`, `on_draw(ctx, gg)`, `on_input(ctx, ev)` returning true
  when handled, `on_leave()`, and for lock screens `on_tick()`.
* `ctx` is also a global. **Every `ctx.*` function is a method: call it with a colon**
  (`ctx.storage:write(...)`). A dot call shifts the arguments and fails.
* Ask for a redraw with `ctx:invalidate()` (gamekit: `kit.refresh()`).
* Input events:
  * pointer: `{type = 'pointer', phase = 'down' | 'move' | 'up' | 'hold', x, y, gesture}`; the
    gesture (`tap`, `double_tap`, `long`, `swipe_*`) comes on the `up` event. Act on `up`.
  * keys: `{type = 'key', key = 'back' | ..., phase}`; one press can arrive as several events.
    Ignore release phases and the same key again within about 250 ms (`kit.key_accepted(ev)`).
  * Return false from `on_input` for the back key on the first screen so the host can close the app.

## Lua 5.5 (the biggest trap)

* **For loop variables are constant.** `for a in s:gmatch(...) do a = tonumber(a) end` does not
  compile, and the app dies at launch ("attempt to assign to const variable" or "App error,
  closed"). Use a new local. Rim Runner 0.13.0 crashed on the device this way. `build_app.py`
  compiles every build with real Lua 5.5 (lupa) to catch it.
* **Integers are probably 32 bit.** Keep integer arithmetic under 2^31 (hashes modulo 2^24, seeds
  under 16777216). `string.format('%08x', ...)` of a value near 2^32 failed on the device.
* `collectgarbage` is missing (use `ctx.gc`). `"•"` and other symbols are several UTF-8 bytes.

## Drawing

* Calls on `gg`: `clear(0)`, `rect(x, y, w, h, {line_width, fill})`, `line`, `circle`,
  `polygon(pts, {fill, line_width})`, `polyline(pts)`, `text(x, y, s, {font})`,
  `text_box(...)`, `image(img, x, y, {w, h})`.
* **About 1024 draw commands per frame.** Past that the host silently drops the rest (buttons
  vanish). Count commands in the harness and keep a margin: Rim Runner screens run 300 to 500.
  One `polyline` with many points is one command (chunk at about 60 points).
* **Text is always black**, even when asked for white, so it disappears on a filled box. Mark
  selection with thicker frames, not fills.
* **Large black areas ghost** on e-ink. Keep fills small; prefer hatching and frames.
* A white box over drawn things: stretch a decoded 1x1 white JPEG with `{w, h}`.
* **The real fonts are wider than the harness fake** (serif, firmware 26120501, Dec 2026): about 0.57 of the line height per character for mixed case text and about 0.68 for capitals (a 28 letter capital title at `medium` ran about 450 px). Test layouts with the fake set to about 0.66 and wrap or split anything dynamic with `font:measure`.
  Rim Runner's harness (`apps/rimrunner/tests/t.py`) has `DEVFONT=1`, which measures and draws text with DejaVu Serif at 19, 23 and 28 px for small, medium and large. Those sizes matched device photos (Dec 9, 2026): `Morale` about 68 px, a 32 character line about 316 px. Six labeled readings in one 464 px row did not fit; three per row did.
* Fonts: `ctx.fonts.small / medium / large` (line heights 20 / 24 / 30), `fonts:size(n)` snaps
  to those three. Measure with `font:measure(s)` (`kit.width(f, s)`). Text with right to left
  letters is not drawn at all.
* There is no full refresh call on API 2.x that works; the screens did not need one.

## Images

* `ctx.image:decode(bytes)` returns `{width, height, release}` at the image's own size (option
  tables are ignored, no scaling on decode). Draw with `gg:image(img, x, y)` or scaled with
  `{w =, h =}`. **`g:image(x, y, img)` (other order) draws nothing.**
* Formats: **JPEG** works (baseline, progressive, grey, colour). **Small PNGs** work (1 bit grey,
  8 bit grey, RGB; a 184x98 picture), but **large PNGs (78 KB and up) closed the app**. **1 bit
  BMP** decodes fast (about 31 ms, used by an offline map app). PNG decode is slow (about 0.2 s).
* Rim Runner (0.14, Dec 2026) builds 8 bit paletted BMPs in Lua (black, grey 124, white) and the
  three tone portraits showed on the device. It falls back to 1 bit BMP, then to vector drawing.
* **Grey pictures are dithered, not shown in grey** (Marginalia 0.1.0 device test, 10 Dec 2026,
  firmware build not recorded): a 16 step ramp drawn as an 8 bit paletted BMP, as a JPEG and as a
  4 bit paletted BMP all came out as black and white noise dithering, with no flat grey levels.
  4 bit paletted BMPs decode. A dithered area also showed a faint ghost of the previous screen.
  Treat greys as dither patterns: fine for portraits, not for flat tints behind text.
* **A full screen 480 x 800 1 bit BMP built in Lua works** and draws in one image call
  (Marginalia's paper layer: IM Fell glyphs and sprites ORed into it). Building it took
  **about 600 ms** on the device for a text heavy page (about 140 ms in the PC harness). The
  bitmap font is readable down to 16 px.
* **At most 8 decoded images alive at once.** Release ones you no longer draw, but **never
  release an image before the frame that draws it has finished**: release at the start of the
  next frame or in a sweep at the end of `on_draw` for images not drawn this frame.
* `{src = {...}}` cropping on a decoded picture returns `invalid_argument`. Draw runtime pictures
  whole; keep one picture per thing rather than a sprite sheet.
* `ctx.layers:create(w, h)` gives an offscreen layer (`draw(fn)`, `release`); at most 4, each up
  to 800 px.
* `ctx.qr:encode(text)` returns a QR image, one pixel per module; draw it scaled by a whole factor.
* Heavy work inside one frame (building a picture in Lua): call `ctx.budget:extend()` first.

## Storage and data

* `ctx.storage:write(name, data)`, `read(name)` (whole file; missing is `nil, 'not_found'`),
  `exists`, `size`, `remove`, `list()`, `usage()`. Plain names only (no `/`, no spaces). Binary is
  fine. Quota 128 MB and 512 files. gamekit: `kit.read`, `kit.write`, `kit.kv` for `k=v` lines.
* The sandbox is the SD card folder `XTApps/<app_id>/files/`. Installing a new version over the app
  keeps it; **uninstalling deletes it**. Files copied there over USB are readable by the app.
* **Package data section:** files in `app/data/*.txt|tsv|csv` are packed separately from code and
  read with `ctx.package` / `ctx.data` (`open_text`, `read_text`, `size`, `exists`). A file where
  nearly every line has the same length is packed as fixed length records (seek to record N at
  N * stride); other lines of a different length are dropped from such a file, so keep record
  files strictly uniform. Use this for big text banks instead of Lua strings.
* `ctx.zlib:decompress(s)`, `ctx.base64`, `ctx.hex`, `ctx.json:decode/encode`, `ctx.hash`,
  `ctx.url`, `ctx.random:uuid()` exist. `ctx.json` handling of arrays inside objects is not
  trusted; the Gazette parses its JSON with its own small decoder.

## Size limits

* **Data files: keep each under 1 MiB.** Marginalia 0.4.0 (Dec 14 2026, Josh): `data/art.txt` grew from
  972 KB (worked) to 1.06 MB and no picture from it showed at all. 0.4.1 splits it into two files of
  627 KB and 433 KB; to be confirmed on the device. `tools/build_app.py` refuses a data file of 1 MiB
  or more.
* **Marginalia 0.4.1 (Dec 14 2026, Josh's photo):** after the split, the 1 bit `d_` hero heads (read
  from both art files, drawn into the paper layer) showed on hero select, so the split brought the
  reads back; the 196 x 274 four tone portrait (an 8 bit BMP of about 54 KB) still did not show.
  0.4.2 draws a 1 bit copy in the paper layer instead.
* **Marginalia 0.4.2 (Dec 14 2026, Josh's photos):** the hero plate head (four tone, art1.txt) was
  blank from the first fight, and after a few fights the foe engravings and the Candle scene fell back
  to the vector sprites, while card art from the other files kept showing. **Likely limit: two data
  readers open at once** (here art1.txt, art2.txt and sprites.txt were all kept open; whichever opened
  third failed). 0.4.3 goes back to one art reader plus the sprites reader, as 0.3.4. The harness
  models the limit (`max_live = 2`). To be confirmed.
* **Code section: 512 KB** (512 x 1024 = 524,288 bytes of `index.lua` after bundling). `xtpack.py`
  refuses bigger. Move text and tables to `data/` when it gets close. Rim Runner's `prebuild.py`
  moves its long story strings (about 62 KB) into `data/eptext.txt`, cut into lines of at most
  400 bytes, and the game reads them back once with `ctx.package:open_text` (0.17.1: code
  452,563 bytes). Not yet confirmed on the device.
* The installer refused a 34 MB package.

## Network

* Needs `"permissions": ["net"]` in the manifest (api 2.18 and later on current firmware).
* `ctx.net:request({url, method = 'GET', headers, body, timeout_ms}, function(ctx, resp) end)`;
  `resp.body`, `resp.status` (or `resp.code`), `resp.headers`. HTTP and HTTPS. **Only GET and
  POST work**; PATCH, PUT and DELETE never answer. Bodies are binary safe.
* `ctx.net:keep_wifi(ms)` takes **milliseconds**: `keep_wifi(5 * 60 * 1000)` while in use,
  `keep_wifi(1)` in `on_leave`. The first request after Wi-Fi was down takes 7 to 8 s; each HTTPS
  request after that about 1.4 s.
* Give every request your own timeout too, and keep the last good answer in storage.
* Raw files from a **public** GitHub repo work as a free backend (Godfrey Gazette, Word of the Day).

## Lock screen

* Manifest:
  ```json
  "lockscreen": { "enabled": true, "entry": "lockscreen.lua", "interval_sec": 3600, "net": true }
  ```
* The lock screen entry is its own Lua file with `on_load`, `on_draw`, `on_tick`, `on_input`
  (return false). In `on_load` call `ctx.lock:set_interval(seconds)` (30 to 3600); after drawing
  call `ctx.lock:done()` (wait until any fetch has finished).
* From the main app: `ctx.lockscreen:set_default()` (shows the system "Set as lock screen" dialog),
  `is_default()`, `clear_default()`. Needs Settings, Display, Off wallpaper set to Default.

## Other host calls

* `ctx.input:text({title, text}, fn)`: full screen keyboard; the starting text is `text`.
* `ctx.dialog:confirm({title, text}, fn)` and `ctx.dialog:toast(s)`.
* `ctx.clock:now()` (`hour`, `minute`, `epoch_sec`, `local_sec` ...), `ctx.clock:millis()`.
* `ctx.device:battery()`, `ctx.device.firmware`, `ctx.device.model`.
* `ctx:set_tick(ms)` for periodic `on_tick` calls (colon call).
* `ctx:after(ms, fn)` calls `fn` once after `ms` (Topple Buddies 0.2.2 steps its win sequence
  with it every 200 ms); call `ctx:invalidate()` inside `fn` to redraw.
* `ctx.package:open_text(name, { max_line_bytes = 512 })` with `read_line()`, `seek(bytes)` and
  `close()` reads a data file; seeking a record file to N * stride works (Topple Buddies).
* **Confirmed on Marginalia 0.1.6 (Dec 13 2026, Device Test page photo):** a 770 KB record file in the
  data section reads; seeking to N * 402 works; reading and base64 decoding one 72 px four tone picture
  took about 273 ms; `ctx:after` is present; the title (5 pictures) and the test page had no refused
  images. The 480 x 800 paper layer built in about 335 ms.
* **Marginalia 0.2.0 on the device (Dec 13 2026):** after a while of play, picture reads from the data
  section started failing (first an ally strip, then all four tone art). The game opened a new
  `ctx.package:open_text` reader for every picture; the likely cause is that readers are limited or
  not freed by `close`. 0.2.2 keeps one reader open and seeks within it. Not yet confirmed.

* **Marginalia 0.3.1 on the device (Dec 14 2026, Josh):** during a full run the app sometimes
  stopped with a "timed out" message, and some taps seemed lost, then applied together with the next
  tap. Likely causes, fixed in 0.3.2 and not yet confirmed: `on_input` saved the run and redrew on
  **every** pointer event, including `down` and each streamed `move`; each card play rebuilt the
  hand and ally pictures (strips built in Lua and decoded, about 0.5 s each on the device); and a
  full garbage collection ran after every picture. Lesson: **handle only `up` (tap), `hold` and keys,
  redraw only when something changed, and keep one frame under about a second.** PC harness time is
  roughly 1/500 of device time for this Lua work (a 0.6 ms picture read in the harness was 273 ms
  on the device). The Device Test page now shows frame times; Settings can show each frame's time.

* **Marginalia 0.3.3 Device Test (Dec 14 2026, Josh's photo):** one combat frame took **15.6 s** in
  the paper layer alone (normal frames about 0.4 to 0.5 s), picture reads were only **8 ms**, and the
  run save 39 ms. Likely cause: the Lua heap (about 1 MB) nearly full, so allocations force repeated
  collections. In the PC harness the compiled app took about 1.1 MB (64 bit Lua), a third of it the
  generated sprite module. 0.3.4 moves all sprites into the data section (`data/sprites.txt`, read
  when first drawn, kept in a 96 KB cache), bringing the code from 410 KB to 245 KB.
* **A redraw asked for inside `on_draw` is dropped** (seen twice: 0.2.0 fallbacks appeared only after
  the next tap; 0.3.2 title medallion symbols stayed missing). Ask from a timer instead:
  `ctx:after(40, function() ctx:invalidate() end)`.
* **Answer `true` to every pointer event.** 0.3.2 returned false for `down` and `move`; on the device a
  menu tap then needed a second tap. (Likely the host treats a refused `down` as not ours.)

## Icons

* `app/icon.png` is packed into the package's icon slot as **1 bit, dark pixels black**, scaled to
  the grid slot and clipped to rounded corners. Josh wants **no border** around icons.

## Install and update

* Copy the `.xtapp` to the SD card root over USB, then All Files, tap it, Install.
* `app_id` must never change, or it installs as a separate app. Bump `version` each build.
* The `api` field must be one the firmware accepts; `2.26` and `2.18` work on 26120501.
