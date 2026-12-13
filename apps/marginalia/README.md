# Marginalia

A roguelike deckbuilder for the X4 Pro, set in the margins of an unfinished book. The design
document is the live Claude Doc "Marginalia: game design document"; the mockups are the
"Marginalia mockups" design canvas.

## Milestone 1 (0.1.0): combat core

Sir Escargot, 20 cards (Gilt, Verdigris, neutral), the six Volume I foes in six encounters,
practice fights, the full card view (hold a card, an ally or a foe), the Proofread picker and a
device test page (grey ramps, font sizes, layer build time).

## How it draws

The firmware cannot load fonts, so the app sets IM Fell English SC (SIL OFL, `assets/OFL.txt`)
itself: `src/layer.lua` ORs pre-rendered 1 bit glyphs and sprites into one 480 x 800 1 bit BMP,
drawn with a single image call and rebuilt only when the screen changes. Four tone pictures
(`src/art.lua`) and a few vector frames are drawn on top. A typical frame is 20 to 35 draw
commands. If the device refuses the image, the layer falls back to the firmware font.

## Files

| path | what |
|---|---|
| `app/src/main.lua` | entry points, input (tap, hold, back) |
| `app/src/ui.lua` | screens and tap areas |
| `app/src/combat.lua` | the rules engine (plain data state, deep copied for the end of turn preview) |
| `app/src/data.lua` | hero, cards, foes, encounters, glossary |
| `app/src/layer.lua`, `b64.lua` | the paper layer compositor |
| `app/src/art.lua` | four tone BMPs, grey ramp test pictures |
| `app/src/fontdata.lua`, `spritedata.lua`, `artdata.lua` | generated: do not edit |
| `tools/make_font.py` | IM Fell glyphs to `fontdata.lua` |
| `tools/make_sprites.py`, `svgkit.py`, `art_new.py`, `art_mockup.json` | art to `spritedata.lua` and `artdata.lua` (needs playwright with chromium) |
| `tools/make_bosses.py` | the seven boss engravings in `art/bosses/*.jpg` to `bossdata.lua` (0.1.4: 96 px lane sprites 1 bit Atkinson dots; 220 px view portraits four tone, the Blot 1 bit. Decided: lane sprites become four tone in the next build, the Blot stays 1 bit) |
| `tools/tone_proc.py`, `proc.py` | hero engravings to four tone PNGs (`art/four_tone`) |
| `art/heroes_src` | Josh's hero engravings |
| `tests/` | `shots.py` screens, `board.py` a set board, `fuzz.py` click fuzzer, `enginebot.py` balance bot |

## Build and test

```bash
python3 tools/build_app.py apps/marginalia
python3 apps/marginalia/tests/shots.py /tmp/mshots
python3 apps/marginalia/tests/fuzz.py 4000
python3 apps/marginalia/tests/enginebot.py 600
```

## Notes for milestone 3 (Volume II boss art)

The Wyvern Twins and Leviathan Initial engravings are single square pieces, but the design puts them
across several lanes. Wyvern Twins: cut into a left head and a right head, each cropped to its own
portrait for one outer lane (shared neck trimmed); the full picture is the large intro portrait.
Leviathan Initial: crop to a wide 3:2 shape that keeps the head and coils, sized for the two lanes it
fills (320 px wide); fallback is the square portrait across both lanes with plain paper either side.
Lane sprites and large portraits are both four tone (the Blot stays 1 bit).

## Next build (decided, not built)

1. **Four tone lane sprites for every foe.** Josh settled on four tone in the lane, as for the large
   portraits and the heroes: 96 px bosses, 84 px commons, 72 by 96 px elites; the Blot stays 1 bit.
   Use the 14 engravings in `art/foes/` for the commons and elites (prep scripts `tools/foe_art_clean.py`
   and `tools/foe_art_prep.py`), replacing the vector placeholders; the Snail Squire has no engraving yet.
   Lane sprites are pictures, so each takes an image slot (8 decoded at once). Check the Green Man at
   lane size and the panel dithering of the fine texture on the device.
3. **Store picture art in the data section, zlib compressed, at full resolution.** Four tone art as
   base64 Lua does not fit the 512 KB code limit (the 14 foe portraits alone are 248 KB that way). Plan:
   * The prebuild packs each picture's 2 bit pixels, compresses them with zlib, base64 encodes the result
     and writes it to a text file in `app/data/` as uniform lines (for example `art_large.txt` and
     `art_lane.txt`), with a small index (name, first line, line count, width, height) kept in code.
   * At draw time the app reads the lines with `ctx.package`, joins them, runs `ctx.base64` then
     `ctx.zlib:decompress`, builds the BMP and caches it; drop the cache when it leaves the screen, to
     stay within 8 decoded images.
   * Measured: 14 large portraits about 121 KB, 14 lane sprites about 19 KB, none of it in code. Also
     move the hero art (`artdata.lua`) and boss art (`bossart.lua`, `bossdata.lua`) the same way to free
     code space for milestone 2.
   * First, prove it with one portrait on the device: that `ctx.package` reads the file, that
     `ctx.zlib:decompress` works, and how long a decode takes. Then convert the roster.
   * Fallback if the device path fails or decoding is too slow: large portraits at 160 px (about half
     the size) and keep the lane sprites at their current sizes.
2. **Resolve each character in a lane one at a time, with a 1.5 second delay between characters,** so every
   effect can be followed. After each character resolves, redraw to show its effects, then wait 1.5
   seconds. Replaces resolving a whole phase in one redraw. To settle while building: the order within a lane
   (ally before foe, and whether the ally and foe phases stay separate), whether taps are ignored during the
   sequence or can skip the wait, and the e-ink refresh cost per step. Also in the design doc, Turn order.

4. **Use the remaining engravings (all in `art/`, prepped in `art/prepped/`):** 24 foes, 14 allies and the five
   ink icons, made by `tools/art_prep_batch.py`. Ally lane sprites are 62 by 58 four tone; the card pictures
   are 92 px square, so the card art frame (168 by 92 today) needs a layout decision. Icons replace the vector
   ink glyphs: 24 px 1 bit for chips, 36 to 96 px four tone for the title medallion and ink pages.
