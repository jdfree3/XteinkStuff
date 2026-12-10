# Art for the X4 Pro

## Vector art (drawn in code)

Most art in the apps so far is drawn with `gg` primitives at run time, which costs no package size
and no image slots.

* Black lines on white. Shade with **hatching at an angle** (never vertical or horizontal lines;
  Josh's rule for Rim Runner), dots, or stipple, not with fills: big black areas ghost.
* Watch the draw budget: a hatch of 40 lines is 40 commands. Prefer one `polyline` over many
  `line`s, and coarse hatch spacing (4 to 6 px).
* Write art as small functions `draw_thing(gg, x, y, w, h, variant)` so every screen and the
  harness can reuse them.

## Bitmap art (PNG made by hand)

The device can show images (see device-notes.md, "Images"), with these limits: at most 8 decoded at
once, no cropping of decoded pictures, slow PNG decode, large PNGs crash. Plan art around them:

* **Tones:** pure black and white is safest. Josh's Rim Runner portraits use **three tones:
  black (0,0,0), grey (124,124,124), white (255,255,255)**, no anti aliasing, and transparent where
  empty. They showed on the device as 8 bit paletted BMP.
* **Sizes:** draw at the largest size the art is shown, or at a clean multiple. The portraits were
  drawn at 140 x 140 and reduced in a prep script for each display size.
* **Layers:** for characters with options, draw each option as its own transparent PNG on the
  same canvas (coat, face, eyes, mouth, beard, hair, prop), so any combination composes.
* **App icon:** `app/icon.png`, any size (it is scaled), black on white, no border.
* **Sleep screen:** a 480 x 800 PNG set in the reader's settings, outside any app.

## The layered portrait method (examples/portrait-art)

Built for Rim Runner, reusable for any app that composes layered art:

1. **Prep on the PC** (`art_prep.py`): read the layer PNGs, classify each pixel as transparent,
   black, grey or white, reduce to each display size with area averaging (black wins at 28 percent
   coverage, so thin lines survive), and run length encode each layer into a Lua module
   (`portdata.lua`, one character per run). About 38 KB of code for 34 layers at 6 sizes.
2. **Compose on the device** (`portrait.lua`): paint the chosen layers back to front into a pixel
   table, write an 8 bit paletted BMP (or a 1 bit BMP with grey as angled hatch if the host refuses
   8 bit), decode it once and cache the image keyed by look and size.
3. **Cache rules:** count frames; a picture not drawn this frame is released in a sweep at the end
   of `on_draw`; when a new one is needed and 7 are alive, release a stale one first; if none can
   be released, draw the vector fallback for that one.
4. **Fallback chain:** 8 bit BMP, then 1 bit BMP, then the old vector portrait. The app shows which
   mode is active on its home screen so a device photo tells you.

Running it:

```bash
python3 examples/portrait-art/art_prep.py LAYER_PNG_FOLDER app/src/portdata.lua
```

Then `require('portrait')` in the app: `P.init(ctx)` in `on_load`, `P.begin()` at the start of
`on_draw`, `P.sweep()` at its end, and `P.draw(gg, x, y, size, look, plain)` where the portrait
goes (returns false when it could not, so draw the fallback).

## Asking Josh for art

Give exact canvas sizes, the tone rule, file names per layer, what is transparent, and a template
sheet with guides. Check new art in the harness (render screens with it) before building.

## Custom fonts and many sprites: the paper layer (Marginalia, Dec 2026)

The firmware draws text only in its own font, and allows about 1000 draw commands and 8 decoded
images. Marginalia sets its own font (IM Fell English SC) another way: `tools/make_font.py`
renders each glyph to 1 bit rows, `tools/make_sprites.py` renders SVG art to 1 bit sprites
(zero runs packed), and `src/layer.lua` ORs glyphs and sprites into one 480 x 800 1 bit BMP in
Lua, 32 rows at a time with 24 bit words (safe with 32 bit integers). The screen draws that image
first, then pictures and vector frames on top. A full combat screen is about 30 draw commands.
The image is rebuilt only when its contents change. Untested on the device as of 0.1.0: the build
time per change and the full screen 1 bit BMP decode; the device test page shows the build time.
