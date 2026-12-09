# Apps

Each folder is a project in the layout from `docs/workflow.md`, plus the last packaged `.xtapp`
handed over (install that file as is). Rebuild any of them from the repo root with:

```bash
python3 tools/build_app.py apps/<folder>
```

| folder | app | version | how it builds | notes |
|---|---|---|---|---|
| `rimrunner` | Rim Runner | 0.15.0 | gamekit bundle of `app/src` | space trading game; `DESIGN.md` is the design doc (exported Dec 8, 2026), `art/portraits` holds Josh's layer PNGs, `art_prep.py` turns them into `app/src/portdata.lua`, `tests/` has the harness, fuzzers and bots |
| `gridchess` | Chess | 0.2.0 | `prebuild.py` fills the board tiles from `assets/`, then gamekit bundle | Lichess puzzles by difficulty in `app/data/`, play vs computer |
| `gridsudoku` | Sudoku | 0.1.0 | `prebuild.py` writes `index.lua` from `template.lua` and `puzzles.json` | 480 generated puzzles, no gamekit |
| `godfreegazette` | Godfrey Gazette | 0.2.0 | hand written `app/index.lua` | daily newspaper; the content and the daily task live in jdfree3/x4-daily-paper |
| `wordoftheday` | Word of the Day | 0.1.0 | `prebuild.py` joins `src/common.lua` into `index.lua` and `lockscreen.lua` | app plus lock screen; words and engravings come from jdfree3/x4-daily-paper |
| `topple` | Topple Buddies | 0.2.2 | gamekit bundle of `app/src`; puzzle banks in `app/data` made by `gen/make_bank.js` | domino chain logic puzzle with buddy faces; `tests/t.py` solves each size and plays the win sequence |
| `ledprobe` | LED Probe | 0.1.0 | hand written `app/index.lua` | a probe used to test the device's LED; not a real app |

Godfrey Gazette and Word of the Day here are newer than the copies in jdfree3/x4-daily-paper
(borderless icons, Dec 6, 2026). Treat this repo as the source for the app code.

Not here because they were built in other sessions: Recipe Book (jdfree3/recipebook) and the
NYT games (jdfree3/X4nytgames).

Rim Runner tests run from `apps/rimrunner/tests` after a build, for example
`python3 uitest.py`. They import `t.py`, which loads `../build/index.lua`.
