# Josh's X4 Pro apps

| app | app_id | source | notes |
|---|---|---|---|
| Godfrey Gazette | `godfreegazette` | `apps/godfreegazette`; content in [jdfree3/x4-daily-paper](https://github.com/jdfree3/x4-daily-paper) | daily newspaper; a scheduled Claude task writes `editions/latest/` each morning, a GitHub Action adds the photos, the app fetches both (`net`); tap the sun or moon in the masthead to draw photos for light or dark mode |
| Word of the Day | `wordoftheday` | `apps/wordoftheday`; content in jdfree3/x4-daily-paper | hard word plus engraving; also a lock screen (`lockscreen.lua`) |
| Recipe Book | `recipebook` | [jdfree3/RecipeBook](https://github.com/jdfree3/RecipeBook) | recipes as standard JSON by type; a recipe-book skill adds recipes from a link; package in the repo root |
| NYT Games | `nytgames` | jdfree3/X4nytgames (private) | the day's Wordle and Connections fetched from NYT on the device (`net`), with past puzzles and a solved tracker; 0.3.4, Letter Blocks look, fast band painter (Dec 2026) |
| Rim Runner | `rimrunner` | `apps/rimrunner` | Firefly style space trader; `DESIGN.md` plus the live Claude Docs design doc; 0.21.0: looks can be changed on the crew screen, 16 hairs, 11 beards, 11 coats and 16 extras, rendered 3D art, all in hatched ink, for ships, modules, enemies, places and portraits (`art3d/`), speakers face each other in crew scenes, taps on unseen screens ignored (Dec 2026) |
| Sudoku | `gridsudoku` | `apps/gridsudoku` | own generated puzzles; Flag feature (test a guess, Clear flag or Rewind); main menu holds New puzzle, difficulty and conflict marks so the board only has play buttons; Letter Blocks look shared with NYT Games (canvas.lua, glyphs from tools/make_glyphs.py), Stats screen (times, streaks, last 7 days, flags); 0.4.5 fast band painter, quiet board, corner dots on related cells, ring on same digit (one frame, bold givens, light entries), pad counts; glyphs keep rows above cap height (lift) (Dec 2026) |
| Chess | `gridchess` | `apps/gridchess` | Lichess puzzles by difficulty, play vs computer, stats; Letter Blocks look, own piece art (`tools/pieces_art.py`); Settings screen with 12 piece sets (Dome 3D is shaded and has its own dark mode art; the extra ones are baked by `make_pieces.py` from `assets/piece_sets.json`) and a dark mode that swaps piece art and square shading for the reader's dark mode; 0.5.0 repeats redraw requests and saves after the frame (Dec 2026) |
| Rim Art Test | `rimart` | `apps/rimart` | probe for the stacked ship art, with timings on screen; not a real app (Dec 2026) |
| LED Probe | `ledprobe` | `apps/ledprobe` | device probe, not a real app |
| Dark Probe | `darkprobe` | `apps/darkprobe` | device probe for dark mode, not a real app |
| Topple Buddies | `topple` | `apps/topple` | domino chain logic puzzle with buddy faces; 700 tables made on the PC; 0.2.2 (Dec 2026) |

Icons: finished icons for every app but LED Probe are in `assets/icons` (see `docs/icon-style.md`); copy
one into `app/icon.png` the next time an app is built.

Packages Josh has installed are also kept on his laptop in `E:\XTApps`.

When an app gets a repo, give it the project layout from `docs/workflow.md` (app/, scripts, a
design doc) so `tools/build_app.py` builds it directly, and update this table.
