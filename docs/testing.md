# Testing on the PC

Every build goes through the PC harness before it goes to the reader. The harness runs the real
`build/index.lua` under **Lua 5.5 with 32 bit integers**, as on the device (`tools/lua32.py`), with a fake host, so logic, crashes, layouts and draw
counts are checked in seconds. What it cannot prove (an image format, a host call, speed) still
needs the device.

## The harness

```python
import sys; sys.path.insert(0, 'path/to/XteinkStuff/tools')
from harness import Harness

h = Harness('myapp/build')        # after: python3 tools/build_app.py myapp --no-pack
h.render('/tmp/home.png')         # one frame to a 480x800 PNG
ops = h.draw()                    # list of draw commands: ('rect', x, y, w, h, opts), ('text', ...)
h.tap(240, 650)                   # pointer down and up with gesture 'tap'
h.back()                          # the back key
h.api.S                           # whatever the app exported in __TEST.api
h.L.execute('...')                # run Lua inside the app's state
Harness('myapp/build', fail_images='all')   # images fail to decode: test the fallbacks
h.run_timers()                    # fire pending ctx:after callbacks (and ones they schedule)
h.wait(1500)                      # let time pass: callbacks that fall due, and a frame whenever one was asked for
h.data = {}                       # no package data section: test the fallbacks
h.no_seek = True                  # ctx.package readers ignore seek
```

`ctx.package:open_text(name)` reads the build's `data/` files as xtpack packs them (record files
normalised), with `read_line`, `seek` (bytes) and `close`.

The fake host: fonts measure each character as about half the line height (the device fonts are
a little different, so leave slack in tight layouts), storage is a table (`store` in Lua), the
clock advances on each call, `ctx.image:decode` decodes with Pillow and the renderer pastes the
pictures. Add fakes to `CTX` in `tools/harness.py` when an app uses another host call.

## Tests worth having for every app

Keep them as small scripts next to the app (Rim Runner has about 20):

* **Screens:** render every screen and look at the PNGs. Stitch several side by side to review a
  flow at once (and to send as a preview).
* **Draw budget:** assert each frame stays under about 1000 commands.
* **Click fuzzer:** a seeded random walk of thousands of taps and back presses across every
  screen, failing on any Lua error or an error string drawn on screen. It finds the crashes a
  person would only find on the device.
* **Layout check:** walk the screens and flag text drawn past the screen or a box edge, using the
  fake font widths (`kit.width`).
* **Save and load round trip:** play, save, load into a fresh state, compare.
* **Logic tests:** direct calls into exported modules (rules, generators, economy).
* **Bots for balance:** a scripted player run over many seeds, reporting win rates and money
  curves (Rim Runner's trading and combat bots tuned prices, debts and enemy strength).
* **Content checks:** for generated text, sample many outputs and check for unfilled tokens,
  repeated phrases and length limits.

## Before handing over a build

1. `python3 tools/build_app.py PROJECT` passes (size, Lua 5.5 compile).
2. The test scripts pass.
3. Screenshots of what changed have been looked at.
4. The version in `manifest.json` is bumped.
