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
* Touch screen plus side buttons. **Lua memory stops near 5.2 MB** (5,194 KB, found by filling it, Given Lab 0.6.5, Dec 26,
  2026), not at the 1 MB these notes used to say. A picture was refused in a fight with 3,996 KB in use after the page was out,
  "not enough memory". Most of that was garbage: Lua lets it grow to twice what is wanted, and `table.concat`, `string.rep`,
  `gsub` and `string.pack` ask for their buffer without clearing up first, so they fail while half the heap is waste. Call
  `ctx.gc:collect()` from a timer once a page is out, when `ctx.gc:count()` is 500 KB over what the last collection left (it
  took 131 ms at most), and collect and try once more when a picture fails (`H.tidy` in `engine/host.lua` of TheGivenName).
* The sleep screen (Settings) accepts a **480 x 800 PNG**.

## The app model

* One Lua file runs: `index.lua` (made by `build_app.py` from `src/`). The host's own `require('name')` does find a second
  file of code, `name.lua`, put beside `index.lua` in the build folder (Given Lab 0.6.0, Dec 26, 2026). The bundler still adds
  its own for `src/`. 512 KB of code in all, 32 files. `load`, `dofile`, `string.dump` into `load`, `print`, `io`, `os` and `debug` are missing.
* Entry points (globals): `on_load(ctx)`, `on_draw(ctx, gg)`, `on_input(ctx, ev)` returning true
  when handled, `on_leave()`, and for lock screens `on_tick()`.
* `ctx` is also a global. **Every `ctx.*` function is a method: call it with a colon**
  (`ctx.storage:write(...)`). A dot call shifts the arguments and fails.
* Ask for a redraw with `ctx:invalidate()` (gamekit: `kit.refresh()`).
* **A tap that only shows after the next tap** (Marginalia 0.3.x; NYT Games 0.3.2 past games screen, Dec 21, 2026):
  the app has moved on but the screen still shows the old picture. Avoid it this way:
  * a redraw asked for inside `on_draw` is dropped; ask from a timer: `ctx:after(40, function() ctx:invalidate() end)`
  * answer `true` to every pointer event, also `down` and `move`
  * call plain `ctx:invalidate()`, never `ctx:invalidate('full')`
  * keep slow work (many storage reads, long loops) out of `on_input`; NYT Games read 40 files per tap there
  * where it still happens, ask once more from a timer after the tap
  The last three are the NYT Games 0.3.3 fix, confirmed on the device (Dec 21, 2026); which one matters is unknown.
  Josh saw it again in Chess 0.4.0 (Dec 22, 2026), which asked once per tap and wrote storage inside it. Chess 0.5.0
  repeats the request from a timer until one was asked for after a finished frame (`refresh` in `apps/gridchess/app/src/main.lua`),
  writes storage from a timer, and lets the computer think only after the move was drawn. Not yet confirmed on the device.
  Josh saw it in Rim Runner 0.18.1 (Dec 24, 2026), where the next tap then pressed a button on the screen he had not seen.
  That version asked once per event, also for finger down and moves, and saved the game inside `on_input`. Rim Runner 0.18.2
  uses the Chess pattern plus a guard (`refresh`, `too_early` in `apps/rimrunner/app/src/main.lua`): a tap is ignored while a
  frame is still owed, and for 400 ms after a new screen was drawn. `tests/refreshtest.py` imitates a reader that loses
  redraw requests while busy and counts taps on unseen screens (0). Not yet confirmed on the device. **Use this version in new apps.**
  Josh saw it in Marginalia 0.9.1 (Dec 31, 2026, firmware build not noted), which still asked once per tap and saved the run inside
  the tap. 0.9.2 uses the same pattern with three additions (`U.refresh`, `too_early`, `U.again` in `apps/marginalia/app/src/`): steps of a
  turn that come from a timer ask the same way, the guard starts when a different page was *drawn*, and a repeated frame shows the
  kept one without layout or painting (nearly free). `apps/marginalia/tests/refresh.py` shows the fault in 0.9.1 and none in 0.9.2.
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
* **Integers are 32 bit.** Proven on Dec 31 2026 (Josh's photo, firmware build not noted): `string.unpack('i8', ...)`
  stopped Marginalia 0.9.0 with "8-byte integer does not fit into Lua Integer". That page painter came in with 0.5.0,
  so 0.5.0 could not draw either. Keep integer arithmetic under 2^31 (hashes modulo 2^24, seeds under 16777216); past it
  values wrap to negative. 0.9.1, which paints with 32 bit words, draws on the device (Dec 31 2026). `string.format('%08x', ...)` of a value near 2^32 failed on the device. Pack and unpack at
  most 4 bytes (`I4`), shift by at most 31, no number constants over 2^31. Whether floats are 32 bit too is not known.
  The PC missed all this because lupa is 64 bit: the harness and `build_app.py` now use a 32 bit Lua 5.5
  (`tools/lua32.py`), and the build refuses wide pack sizes, shifts and constants.
* `collectgarbage` is missing. `ctx.gc` has `collect()` and `count()`; `ctx.gc.count(ctx.gc)` gave the bytes in use (1126594). `"•"` and other symbols are several UTF-8 bytes.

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
* Place controls below variable height content from its measured end, not at a fixed y. A solved group band in NYT Games grew to three title lines and pushed the tile grid into fixed buttons (Dec 12, 2026). Test every state order, not only one.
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
* A plain grey baseline JPEG (432x116, no dithering in advance) is dithered by the firmware and looks
  good on the panel, a little darker than on a PC (Godfrey Gazette 0.4.0, Dec 21, 2026).
* **Dark mode** flips the whole finished screen, photos included, and **an app cannot see it**: Dark Probe
  0.1.0 compared 227 host values in light and dark mode and none changed (firmware 26120501, Dec 22, 2026).
  `g:image(img, x, y, {w =, h =, invert = true})` draws a negative, which the flip turns back into the photo;
  the Gazette lets the reader choose. `inverted`, `negative`, `mode`, `op`, `dark` and `no_invert` are ignored;
  `color = 0` draws nothing.
* **At most 8 decoded images alive at once.** Release ones you no longer draw, but **never
  release an image before the frame that draws it has finished**: release at the start of the
  next frame or in a sweep at the end of `on_draw` for images not drawn this frame.
* `{src = {...}}` cropping on a decoded picture returns `invalid_argument`. Draw runtime pictures
  whole; keep one picture per thing rather than a sprite sheet.
* `ctx.layers:create(w, h)` gives an offscreen layer (`draw(fn)`, `release`); at most 4, each up
  to 800 px.
* `ctx.qr:encode(text)` returns a QR image, one pixel per module; draw it scaled by a whole factor.
* **Painting a full screen picture in Lua on every tap feels very slow** (Josh, Sudoku 0.4.4 and NYT Games 0.3.1,
  Dec 21, 2026: about 1.3 to 1.8 million Lua steps per tap, against 25 thousand for Sudoku 0.3.2 with native
  drawing). `canvas.lua` in `apps/gridsudoku/app/src` now keeps the picture as 24 row bands, repaints only bands
  that changed, and caches a background layer (`cv.base(true)`): 60 to 140 thousand steps. Count steps with
  `h.cost(...)` in the harness on every build (`docs/workflow.md`, step 7). Josh confirmed both apps feel much better on the device (Dec 21, 2026).
* Heavy work inside one frame (building a picture in Lua): call `ctx.budget:extend()` first.

* **Stacked one bit art** (Rim Runner 0.18.0, Dec 23, 2026, PC only so far): pictures are kept as hex in a
  fixed length data file, read by `open_text` and `r:seek(record * stride)`, turned into bytes with
  `s:gsub('%x%x', TABLE)`, unpacked as 24 bit groups with `string.unpack('>I3I3...')`, masked together
  and handed over as a 1 bit BMP. The C library calls keep a 456x164 scene with a 12 layer ship at about
  50,000 Lua steps. `table.move` from ready made strips made portraits about five times cheaper.
  Each record starts with its own number, so a reader that does not seek is noticed at once.
  **0.18.0 showed no rendered art on the device (Dec 24, 2026)**, only the vector fallback. Cause not proven: the
  likely one is `open_text` on a single 1.2 MB file without `max_bytes` (Chess passes `max_bytes = 2000000`; files
  known to open are under 45 KB). 0.18.1 cuts the art into 41 files of 30 KB, passes `max_bytes`, falls back from
  seeking to scanning to `read_text`, and prints the reason on the title screen when all fail. **0.18.1 shows the art on the device (Dec 24, 2026)**, so
  keep data files small (30 KB works) and pass `max_bytes`.
* **Portraits in the same files** (Rim Runner 0.19.0, Dec 24, 2026, PC only so far): run length text in 246 byte records, three tones,
  1,308 records for 6 sizes and 6 faces (3,533 records in 30 files with the 30 parts added in 0.20.0). Hatched art is mostly one and two pixel runs: 0.20.1 fills each part's shape white first and then draws only the black runs, which took the slowest look from 155,000 to 133,000 steps. Reading bytes 64 at a time (`s:byte(i, i + 63)`) and looking runs up in tables took a
  140 px portrait from 144,000 to 82,000 steps. To mirror a picture, reverse the row strings (`s:reverse()`): it costs nothing.
* **Base64 pictures, cheaper** (Marginalia 0.10.0; works on the device in 0.11.0, Dec 31, 2026, firmware build not noted; speed not measured there): 32 letters with one `byte(s, i, i + 31)`, each letter looked up in one
  of four tables that hold it already shifted, eight `I3` handed straight to one `string.pack`; zero runs put back with one
  `s:gsub('\0(.)', TABLE)`; rows stored as the change from the row above undone four at a time in local variables. 2.2 times
  fewer steps than four letters at a time. See `apps/marginalia/app/src/b64.lua`.
* **Kept pieces on whole words** (same build): a button, tag or card painted once and kept costs half as much to paint again when
  its left edge falls on a whole 32 dot word, so keep the piece with a few blank dots on its left (`L.piece` in `layer.lua`).
* When a feature has a silent fallback, show why it was used somewhere on screen, or a photo cannot tell.
* Do not keep big text in memory: Rim Runner now reads only the episode text it needs (about 80 KB saved).

## Storage and data

* `ctx.storage:write(name, data)`, `read(name)` (whole file; missing is `nil, 'not_found'`),
  `exists`, `size`, `remove`, `list()`, `usage()`. Plain names only (no `/`, no spaces). Binary is
  fine. Quota 128 MB and 512 files. gamekit: `kit.read`, `kit.write`, `kit.kv` for `k=v` lines.
* The sandbox is the SD card folder `XTApps/<app_id>/files/`. Installing a new version over the app
  keeps it; **uninstalling deletes it**. Files copied there over USB are readable by the app.
* **128 data files at most in one package** (the packer refuses more, from the firmware). Make them larger, and `seek`.
* **Package data section:** files in `app/data/*.txt|tsv|csv` are packed separately from code and
  read with `ctx.package` / `ctx.data` (`open_text`, `read_text`, `size`, `exists`). A file where
  nearly every line has the same length is packed as fixed length records (seek to record N at
  N * stride); other lines of a different length are dropped from such a file, so keep record
  files strictly uniform. Use this for big text banks instead of Lua strings. **This closed an app on the device (Dec 26, 2026,
  Given Lab 0.6.1):** a heading line over 48 lines of equal length was dropped, and the PC tests read the unpacked file. Give a
  heading a file of its own, let the tests read files as the packer leaves them, and look for `dropped` in what the packer prints.
* `ctx.zlib:decompress(s)`, `ctx.base64`, `ctx.hex`, `ctx.json:decode/encode`, `ctx.hash`,
  `ctx.url`, `ctx.random:uuid()` exist. `ctx.json` handling of arrays inside objects is not
  trusted; the Gazette parses its JSON with its own small decoder.

## Size limits

* **Data files: keep each under 1 MiB.** Marginalia 0.4.0 (Dec 14 2026, Josh): `data/art.txt` grew from
  972 KB (worked) to 1.06 MB and no picture from it showed at all. 0.4.1 splits it into two files of
  627 KB and 433 KB; to be confirmed on the device. `tools/build_app.py` refuses a data file of 1 MiB
  or more.
  With a file of 944 KB (Marginalia 0.12.0, `sprites.txt`) Josh finished a run and reported no missing picture (Jan 1, 2027,
  firmware build not noted).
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
* The installer refused a 34 MB package. One of 9.9 MB (Given Lab 0.6.1, 92 data files, 459 KB of code) installs and runs (Dec 26, 2026). So does one of 10.3 MB (0.6.4).
* **Opening a data file is what costs, not reading it** (Given Lab 0.6.5, Dec 26, 2026): `open_text` and `close` on 118 KB took
  77 ms, and with 98 lines read 81. A 24 KB file took 25 ms. So about 12 ms, and 0.55 ms for every KB in the file.
  `ctx.package:read(name)` gives all of a file as one string in the same time (115 KB in 72 ms); an offset or a length is
  ignored, and `read_text` gave nothing for a file of that size. Keep the last few files whole in memory, put what is wanted together into one file,
  and fetch the next page's file from a timer while this page is read. A reader knows `close read_line seek tell`.
* **Reading times** (Given Lab 0.6.4, Dec 26, 2026): 24 KB of a data file in lines of 245 letters, unpacked and drawn, about 200 ms. 179 KB more code by `require`, 661 ms and 650 KB of memory. `ctx.storage` 11 KB: 69 ms to write, 24 ms to read.
* **An error inside a `ctx:after` callback closes the app** ("App error, closed", with file, line and message; Dec 26, 2026). Wrap every callback in `pcall` and draw the message instead.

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
  the grid slot and clipped to rounded corners. Josh wants **no border** around icons, drawn in the thin line style of
  `docs/icon-style.md` (finished icons in `assets/icons`). The launcher draws the rounded tile border
  and a label cut to about nine characters itself; an app cannot change the drawer layout.

## Install and update

* Copy the `.xtapp` to the SD card root over USB, then All Files, tap it, Install.
* `app_id` must never change, or it installs as a separate app. Bump `version` each build.
* The `api` field must be one the firmware accepts; `2.26` and `2.18` work on 26120501.
