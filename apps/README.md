# Apps

Each folder is a project in the layout from `docs/workflow.md`, plus the last packaged `.xtapp`
handed over (install that file as is). Rebuild any of them from the repo root with:

```bash
python3 tools/build_app.py apps/<folder>
```

| folder | app | version | how it builds | notes |
|---|---|---|---|---|
| `rimrunner` | Rim Runner | 0.17.1 | gamekit bundle of `app/src` | space trading game; `DESIGN.md` is the design doc (exported Dec 8, 2026), `art/portraits` holds Josh's layer PNGs, `art_prep.py` turns them into `app/src/portdata.lua`, `tests/` has the harness, fuzzers and bots |
| `gridchess` | Chess | 0.2.0 | `prebuild.py` fills the board tiles from `assets/`, then gamekit bundle | Lichess puzzles by difficulty in `app/data/`, play vs computer |
| `gridsudoku` | Sudoku | 0.1.0 | `prebuild.py` writes `index.lua` from `template.lua` and `puzzles.json` | 480 generated puzzles, no gamekit |
| `godfreegazette` | Godfrey Gazette | 0.2.0 | hand written `app/index.lua` | daily newspaper; the content and the daily task live in jdfree3/x4-daily-paper |
| `wordoftheday` | Word of the Day | 0.1.0 | `prebuild.py` joins `src/common.lua` into `index.lua` and `lockscreen.lua` | app plus lock screen; words and engravings come from jdfree3/x4-daily-paper |
| `topple` | Topple Buddies | 0.2.2 | gamekit bundle of `app/src`; puzzle banks in `app/data` made by `gen/make_bank.js` | domino chain logic puzzle with buddy faces; `tests/t.py` solves each size and plays the win sequence |
| `marginalia` | Marginalia | 0.1.4 | gamekit bundle of `app/src`; `tools/make_font.py`, `tools/make_sprites.py` (with `tools/cover.py`, the title screen book cover) and `tools/make_bosses.py` generate the font, sprite, art and boss portrait modules | roguelike deckbuilder, milestone 1 (combat); `README.md` explains the paper layer; `tests/` has screens, a set board, a click fuzzer and a balance bot |
| `ledprobe` | LED Probe | 0.1.0 | hand written `app/index.lua` | a probe used to test the device's LED; not a real app |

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
