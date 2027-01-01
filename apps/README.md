# Apps

Each folder is a project in the layout from `docs/workflow.md`, plus the last packaged `.xtapp`
handed over (install that file as is). Rebuild any of them from the repo root with:

```bash
python3 tools/build_app.py apps/<folder>
```

| folder | app | version | how it builds | notes |
|---|---|---|---|---|
| `rimrunner` | Rim Runner | 0.21.0 | gamekit bundle of `app/src`; `prebuild.py` moves story text to data | space trading game; `art3d/` makes the rendered art; `DESIGN.md` is the design doc (exported Dec 8, 2026), `art/portraits` holds Josh's layer PNGs, the models for the 3D portraits (used in the game up to 0.18.2 through `art_prep.py`), `tests/` has the harness, fuzzers and bots |
| `gridchess` | Chess | 0.2.0 | `prebuild.py` fills the board tiles from `assets/`, then gamekit bundle | Lichess puzzles by difficulty in `app/data/`, play vs computer |
| `gridsudoku` | Sudoku | 0.1.0 | `prebuild.py` writes `index.lua` from `template.lua` and `puzzles.json` | 480 generated puzzles, no gamekit |
| `godfreegazette` | Godfrey Gazette | 0.5.2 | hand written `app/index.lua` | daily newspaper, six sections (World and US, Tech and AI, Business, Inspiring, Idaho, Gaming), a photo on the front page, each section and each story; `tests/t_pics.py` runs it against a clone of the paper repo; the content and the daily task live in jdfree3/x4-daily-paper |
| `wordoftheday` | Word of the Day | 0.1.0 | `prebuild.py` joins `src/common.lua` into `index.lua` and `lockscreen.lua` | app plus lock screen; words and engravings come from jdfree3/x4-daily-paper |
| `topple` | Topple Buddies | 0.2.2 | gamekit bundle of `app/src`; puzzle banks in `app/data` made by `gen/make_bank.js` | domino chain logic puzzle with buddy faces; `tests/t.py` solves each size and plays the win sequence |
| `marginalia` | Marginalia | 0.9.1 | gamekit bundle of `app/src`; `tools/make_ink.py` draws every picture, `tools/make_font.py` the font, `tools/make_sprites.py` the card frames, `tools/pack_sprites.py` packs them into `app/data` | roguelike deckbuilder with five heroes, 180 cards, 60 relics, three Volumes and a Library that keeps unlocks between runs; `README.md` explains the paper layer and each version; `tests/` has staged screens, fuzzers, tap costs and balance bots |
| `rimart` | Rim Art Test | 0.1.0 | gamekit bundle of `app/src` | device probe for the stacked ship art; not a real app |
| `ledprobe` | LED Probe | 0.1.0 | hand written `app/index.lua` | a probe used to test the device's LED; not a real app |
| `darkprobe` | Dark Probe | 0.1.0 | hand written `app/index.lua` | a probe for whether apps can detect dark mode (they cannot) and how to draw a negative; not a real app; `tests/t.py` |

Godfrey Gazette and Word of the Day here are newer than the copies in jdfree3/x4-daily-paper
(borderless icons, Dec 6, 2026). Treat this repo as the source for the app code.

## Apps kept in their own repos

These live with their data, so each has its own repo in the same project layout (`app/src`,
`app/manifest.json`, the built `.xtapp` in the repo root). Build them with this repo's tool:
`python3 tools/build_app.py ../<repo>`.

| repo | app | version | notes |
|---|---|---|---|
| [jdfree3/RecipeBook](https://github.com/jdfree3/RecipeBook) | Recipe Book | 0.2.0 | recipes as JSON in the same repo, fetched by the app; `recipebook.xtapp` |
| [jdfree3/X4nytgames](https://github.com/jdfree3/X4nytgames) (private) | NYT Games | 0.1.1 | the day's Wordle and Connections; a GitHub workflow fetches puzzles into `data/`; `nytgames.xtapp` |

Rim Runner tests run from `apps/rimrunner/tests` after a build, for example
`python3 uitest.py`. They import `t.py`, which loads `../build/index.lua`.
