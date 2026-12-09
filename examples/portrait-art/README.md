# Layered portrait art

From Rim Runner (Dec 2026). See `docs/art-pipeline.md` for how it works.

* `art_prep.py LAYER_FOLDER OUT_LUA`: reads `coat_1..6.png, face_1..6, eyes_1..3, mouth_1..3,
  beard_2..6, hair_1..6, prop_2..6` (140 x 140, transparent, black, grey 124, white) and writes a
  Lua module of run length encoded layers at sizes 140, 88, 76, 72, 54, 42. Edit `KEYS` and
  `SIZES` for other art. Needs numpy and Pillow.
* `portrait.lua`: the runtime side. Composes a look into one BMP, decodes it once, caches it within
  the 8 image limit, and falls back from 8 bit to 1 bit to "return false" so the caller can draw
  vector art.
