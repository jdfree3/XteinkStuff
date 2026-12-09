# Josh's X4 Pro apps

| app | app_id | source | notes |
|---|---|---|---|
| Godfrey Gazette | `godfreegazette` | `apps/godfreegazette`; content in [jdfree3/x4-daily-paper](https://github.com/jdfree3/x4-daily-paper) | daily newspaper; a scheduled Claude task writes `editions/latest/` each morning, the app fetches it (`net`) |
| Word of the Day | `wordoftheday` | `apps/wordoftheday`; content in jdfree3/x4-daily-paper | hard word plus engraving; also a lock screen (`lockscreen.lua`) |
| Recipe Book | | [jdfree3/recipebook](https://github.com/jdfree3/recipebook) | recipes as standard JSON by type; a recipe-book skill adds recipes from a link |
| NYT games | | jdfree3/X4nytgames (private) | the day's Wordle and Connections |
| Rim Runner | `rimrunner` | `apps/rimrunner` | Firefly style space trader; `DESIGN.md` plus the live Claude Docs design doc; 0.15.0 (Dec 2026) |
| Sudoku | `gridsudoku` | `apps/gridsudoku` | own generated puzzles |
| Chess | `gridchess` | `apps/gridchess` | Lichess puzzles by difficulty, play vs computer |
| LED Probe | `ledprobe` | `apps/ledprobe` | device probe, not a real app |
| Topple Buddies | `topple` | `apps/topple` | domino chain logic puzzle with buddy faces; 700 tables made on the PC; 0.2.2 (Dec 2026) |

Packages Josh has installed are also kept on his laptop in `E:\XTApps`.

When an app gets a repo, give it the project layout from `docs/workflow.md` (app/, scripts, a
design doc) so `tools/build_app.py` builds it directly, and update this table.
