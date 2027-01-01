# Art for the X4 Pro

## Shading: the panel dithers every grey (tested Dec 2026)

Apps cannot show flat greys. Marginalia's device test drew a 16 step ramp as an 8 bit paletted BMP,
a 4 bit paletted BMP and a JPEG; all three came out as black and white dots (error diffusion
style), with no flat grey bands. Rim Runner's grey 124 is shown the same way. So:

* **Shade with dots or angled hatching.** Dots suit engravings and portraits; angled hatching
  suits vector art, bars and frames. A grey in an image is only a dot density.
* **Dither it yourself at the exact display size** for full control: reduce the art in a prep
  script with error diffusion (Floyd Steinberg or Atkinson) and ship a 1 bit BMP, which decodes
  fastest. Letting the firmware dither an 8 bit image also works, but its dots shift with scaling.
* **Never put text or small icons on a dotted area.** Dots behind 16 to 20 px letters break them
  up. Keep labels on white, or clear a white box under them.
* **Leave white margins around dotted pictures.** A dotted area also showed a faint ghost of the
  previous screen after a partial refresh; solid black areas ghost worse.
* Large flat greys (a tinted panel, a grey button) are not possible; use a thin double frame or a
  coarse angled hatch instead.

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

* **Tones:** draw in pure black and white, or in black, one grey and white if the grey is meant as
  a dot texture (see Shading above: the panel dithers every grey). Josh's Rim Runner portraits use
  **black (0,0,0), grey (124,124,124), white (255,255,255)**, no anti aliasing, transparent where
  empty; they show on the device as an 8 bit paletted BMP with the grey dithered.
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
renders each glyph to 1 bit rows, `tools/make_sprites.py` renders SVG art to 1 bit sprites (in `art/gen/`, packed into the data section by `tools/pack_sprites.py` since Marginalia 0.3.4)
(zero runs packed), and `src/layer.lua` ORs glyphs and sprites into one 480 x 800 1 bit BMP in
Lua, 32 rows at a time with 32 bit words (the device's integers are 32 bit; never 64 bit words). The screen draws that image
first, then pictures and vector frames on top. A full combat screen is about 30 draw commands.
The image is rebuilt only when its contents change. On the device (0.1.0, Dec 2026) the full
screen 1 bit BMP decodes and draws fine, and a text heavy screen takes about 600 ms to build in Lua
(about 140 ms in the PC harness), so rebuild only the bands that changed. The bitmap font is
readable down to 16 px.

## Photographic engravings as 1 bit sprites (Marginalia bosses, Dec 2026)

Josh's boss engravings (1024 px JPEGs with a printed border) go through `tools/make_bosses.py`:
crop inside the border, autocontrast, reduce with area averaging to the exact display size, lift the
midtones slightly (gamma 0.8) so dots stay open, then Atkinson error diffusion to pure 1 bit. Two
sizes per boss: 96 px for the combat lane (1 bit for all seven, a packed sprite in `src/bossdata.lua`,
merged into the sprite table by `layer.lua`, so no image slot and no decode) and 220 px for the foe
view and boss intro (four tone like the heroes for six bosses, `src/bossart.lua`, drawn as a picture;
the Blot stays a 1 bit sprite). Large solid
black areas (the Blot) ghost on the panel; keep a white margin around them.

**Decision (Dec 11 2026): lane sprites are four tone too.** Josh settled on four tone for every foe in the
combat lane (96 px bosses, 84 px commons, 72 by 96 px elites), the same as the large portraits and the
hero art. The Blot stays 1 bit at both sizes. Built in 0.1.6 (see the section on picture data below). Four tone lane sprites are pictures, so
each one uses an image slot (8 decoded at once) and the greys rely on the panel dithering; the fallback is
the 1 bit sprites already in `bossdata.lua`.

## Foe engravings (Dec 2026; in the game since 0.1.6)

Fourteen foe engravings are in `apps/marginalia/art/foes/`: Margin Snail, Pipe Monkey, Hooded Hare,
Creeping Vine, Paper Wasp, Inkling, Basilisk Chick, Blemmye, Bonnacon, Hedge Knight, The Green Man,
The Corrector, The Index, The Mad Abbot. Commons are 1024 square, elites are 864 by 1152. They are in the
mockups (Foe pages board, and the Pipe Monkey, Creeping Vine and Inkling lanes on the combat boards) as
four tone: lane size 84 px for commons and 72 by 96 for elites, large portrait 220 px wide.
`tools/foe_art_clean.py` and `tools/foe_art_prep.py` make them. Not in the game yet. Four tone lanes are
decided (see above). Open points: the Green Man turns into a dark smudge at lane size, and the fine grass
and paper texture may turn to noise on the panel. Size: a 220 px four tone portrait is about 16 KB
as base64 Lua, so the roster would not fit the 512 KB code limit (0.1.4 is at 431 KB). Decided plan for the
next build: zlib compress the 2 bit pixels, base64 them into uniform line text files in `app/data/`, and
decode on demand with `ctx.package`, `ctx.base64` and `ctx.zlib:decompress`. Measured for the 14 foe
engravings: large portraits 248 KB as code versus about 121 KB compressed in data, lane sprites 32 KB versus
about 19 KB. Full resolution is kept; 160 px large portraits are the fallback. `ctx.package` and `ctx.zlib`
are not yet confirmed on the device, so test one portrait first (see the Marginalia README, Next build).

## Remaining engravings: Volume II and III foes, ally summons, ink icons (Dec 13 2026; in 0.1.6)

Twenty nine more engravings are in `apps/marginalia/art/foes/` (ten more: Sciapod, Manticore Cub, Cloister
Shade, Leucrota, Drip, Strikethrough, Erratum, Ink Hound, The Unwritten, The Smear), `art/allies/`
(Squire, Hedgehog, Paladin, Hart, Old Oak, Gilt Lion, Red Imp, Wasp, Grave Moth, Owl Scribe, Copyist, Book
Worm, Gargoyle, Drake) and `art/icons/` (Sun for Gilt, Flame for Vermilion, Quill for Iron Gall, Leaf for
Verdigris, Drop for Lampblack). `tools/art_prep_batch.py` makes the four tone files in `art/prepped/`
(all 24 foes, 14 allies and 5 icons; the first 14 foes were made with `foe_art_prep.py`).

Differences from the first sets: the paper is flattened to white (paper estimate divided out), printed
frames are painted out by hand placed boxes, and each subject is auto cropped to its ink box so small
subjects fill their slot. Sizes: foe lane 84 px (Leucrota 72 by 96), foe large 220 px wide (Leucrota 220 by
296); ally lane 62 by 58 and ally card picture 92 square; icons 24 px 1 bit, 36, 48 and 96 px four tone.
Not in the game yet. Notes: the Smear is a large black mass and will ghost, keep a white margin; the Unwritten
is the word Deleatur, wide and small at lane size; card art frames are 168 by 92 in the current design and
the new card pictures are square, so the card layout needs a decision.

## Picture data in the package (Marginalia 0.1.6, Dec 13 2026)

Built in 0.1.6: every four tone picture (heroes, bosses, all 24 foes, 14 allies, the ink icons; 114
pictures) is packed by `apps/marginalia/tools/pack_art.py` into `app/data/art.txt`, about 770 KB, and
read on demand with `ctx.package`. The plan above changed in one point: plain base64 instead of zlib,
because the data section has no tight limit, zlib only saved about 30 percent, and `ctx.zlib` is not
confirmed on the device.

* Format: 2 bits a pixel (3 is white), rows padded to whole bytes, base64. Every line is `|`, a three
  character record number in non base64 marker characters, then 397 base64 characters, so all lines
  are 401 characters and xtpack packs the file as fixed records (stride 402). A picture's last line is
  padded with `.`. The decoder skips markers and padding. `src/artindex.lua` gives each picture's size,
  first record and record count.
* Reading: seek to first record times 402, read the lines and check each marker. If the markers do
  not match (seek not working), the game rereads from the top of the file.
* Image limit: lane sprites are composited into strips in Lua (one 480 by 96 picture for the three
  foes, one per run of allies), so a combat frame needs at most 4 pictures besides the paper layer.
* Card pictures: the full card view shows a 136 px square engraving (`cardview_NAME.png`, also made by
  `art_prep_batch.py`) centred in the card's 252 by 140 picture box. The hand keeps the 1 bit vignettes.
* Title medallion: `cover.py` now leaves the five roundels empty (rings at 26 and 29 px) and the game
  draws the 36 px ink icons in them.
