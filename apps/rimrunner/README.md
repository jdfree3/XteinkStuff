# Rim Runner

A Firefly style space trading and crew game. See `DESIGN.md` for the design (exported from the
Claude Docs design doc on Dec 8, 2026; the live doc may be newer).

* Build: `python3 tools/build_app.py apps/rimrunner` from the repo root.
* Code size is close to the 512 KB limit (about 497 KB after minifying). New text should go to
  `app/data/` rather than Lua strings.
* Portrait art: `python3 art_prep.py` rewrites `app/src/portdata.lua` from `art/portraits/*.png`.
* Tests (after a build, from `tests/`): `uitest.py` walks the screens, `fuzz2.py` taps randomly,
  `layouttest.py` checks text fits, `combattest.py`, `storytest.py`, `eptest.py`, `pqtest.py`,
  `camptest.py`, `portest.py` check systems, `bot.py`, `econbot*.py`, `combatbal.py`,
  `shipbal.py` are balance bots, `hardbot.py` measures how soon captains of four skill levels own the ship,
  `costtest.py` measures tap cost and memory, `artshots.py` draws every screen with rendered art, `shot15.py` and `portshot.py` render preview screenshots to `/tmp`.
