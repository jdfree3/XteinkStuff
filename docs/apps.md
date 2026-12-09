# Josh's X4 Pro apps

| app | app_id | source | notes |
|---|---|---|---|
| Godfrey Gazette | `godfreegazette` | [jdfree3/x4-daily-paper](https://github.com/jdfree3/x4-daily-paper) `apps/godfreegazette` | daily newspaper; a scheduled Claude task writes `editions/latest/` each morning, the app fetches it (`net`) |
| Word of the Day | `wordoftheday` | jdfree3/x4-daily-paper `apps/wordoftheday` | hard word plus engraving; also a lock screen (`lockscreen.lua`) |
| Recipe Book | | [jdfree3/recipebook](https://github.com/jdfree3/recipebook) | recipes as standard JSON by type; a recipe-book skill adds recipes from a link |
| NYT games | | jdfree3/X4nytgames (private) | the day's Wordle and Connections |
| Rim Runner | `rimrunner` | not in a repo yet (Claude workspace `/home/claude/rimrunner`) | Firefly style space trader; design doc in Claude Docs; 0.15.0 (Dec 2026) |
| Sudoku | | not in a repo yet | own generated puzzles |
| Chess | | not in a repo yet | Lichess puzzles by difficulty, play vs computer |
| Topple Buddies | | not in a repo yet | domino chain logic puzzle with faces |

Packages Josh has installed are also kept on his laptop in `E:\XTApps`.

When an app gets a repo, give it the project layout from `docs/workflow.md` (app/, scripts, a
design doc) so `tools/build_app.py` builds it directly, and update this table.
