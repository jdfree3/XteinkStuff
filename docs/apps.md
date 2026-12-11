# Josh's X4 Pro apps

| app | app_id | source | notes |
|---|---|---|---|
| Godfrey Gazette | `godfreegazette` | `apps/godfreegazette`; content in [jdfree3/x4-daily-paper](https://github.com/jdfree3/x4-daily-paper) | daily newspaper; a scheduled Claude task writes `editions/latest/` each morning, the app fetches it (`net`) |
| Word of the Day | `wordoftheday` | `apps/wordoftheday`; content in jdfree3/x4-daily-paper | hard word plus engraving; also a lock screen (`lockscreen.lua`) |
| Recipe Book | `recipebook` | [jdfree3/RecipeBook](https://github.com/jdfree3/RecipeBook) | recipes as standard JSON by type; a recipe-book skill adds recipes from a link; package in the repo root |
| NYT Games | `nytgames` | jdfree3/X4nytgames (private) | the day's Wordle and Connections fetched from NYT on the device (`net`), with past puzzles and a solved tracker; 0.2.0 (Dec 2026) |
| Rim Runner | `rimrunner` | `apps/rimrunner` | Firefly style space trader; `DESIGN.md` plus the live Claude Docs design doc; 0.17.1 (Dec 2026) |
| Sudoku | `gridsudoku` | `apps/gridsudoku` | own generated puzzles |
| Chess | `gridchess` | `apps/gridchess` | Lichess puzzles by difficulty, play vs computer |
| LED Probe | `ledprobe` | `apps/ledprobe` | device probe, not a real app |
| Topple Buddies | `topple` | `apps/topple` | domino chain logic puzzle with buddy faces; 700 tables made on the PC; 0.2.2 (Dec 2026) |
| Marginalia | `marginalia` | `apps/marginalia` | roguelike deckbuilder; design in the Claude Doc "Marginalia: game design document"; IM Fell text via a 1 bit paper layer; 0.1.4 book cover title screen (five ink medallion, occult seals, perspective spine); combat with boss practice fights and the seven boss engravings (1 bit lane sprites, four tone large portraits) (Dec 2026); next build: four tone lane sprites for all foes and one at a time resolution with a 1.5 second delay |

Packages Josh has installed are also kept on his laptop in `E:\XTApps`.

When an app gets a repo, give it the project layout from `docs/workflow.md` (app/, scripts, a
design doc) so `tools/build_app.py` builds it directly, and update this table.
