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
| Marginalia | `marginalia` | `apps/marginalia` | roguelike deckbuilder; design in the Claude Doc "Marginalia: game design document"; IM Fell text via a 1 bit paper layer; book cover title screen; 0.1.6 (Dec 2026): Josh's engravings in four tone for all lanes, foe portraits, ally card pictures and the medallion, read from the package data section (`data/art.txt`); End Turn resolves one character at a time with 1.5 s between them; gallery of all engravings on the Device Test page; 0.1.7: plan arrows, target results, a large step caption, a turn summary and a Log view of the last turn; 0.1.8: Settings screen for the step time or tap to step; 0.2.0 (milestone 2): a Volume I run with map, rewards, Reliquary, Candle, Pedlar, events, deck view and saves, ally engravings on every card; 0.2.1: Marginal Notes without pictures; 0.2.2: art reliability fix, larger top bar, hero page, rarity seals, Revise confirmation, ambushes and the Reading Lamp; 0.2.3: random foe moves, clearer arrows, Kit engraving; 0.2.4: spell card engravings, Candle page engravings, icon M in the title font; 0.3.0 (milestone 3 begun): three Volumes to the Blot, organic map paths; 0.3.1: Snail Squire engraving; 0.3.2: responsiveness (input, saves, 1 bit card art, frame limits, timing); 0.3.3: Unwriter engraving; 0.3.4: sprites in the data section, 10/12/14 floor maps, stacking charms, blotted out lanes, ink symbols on cards; 0.4.0: five heroes with powers and traits, hero select and second ink choice, 102 cards in five inks; 0.4.1: art split over two data files under 1 MiB; 0.4.2: hero portraits as 1 bit in the paper layer; 0.4.3: one art file again, 1 bit art in the sprites file |

Packages Josh has installed are also kept on his laptop in `E:\XTApps`.

When an app gets a repo, give it the project layout from `docs/workflow.md` (app/, scripts, a
design doc) so `tools/build_app.py` builds it directly, and update this table.
