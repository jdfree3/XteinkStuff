# Marginalia

A roguelike deckbuilder for the X4 Pro, set in the margins of an unfinished book. The design
document is the live Claude Doc "Marginalia: game design document"; the mockups are the
"Marginalia mockups" design canvas.

## Milestone 1 (0.1.0): combat core

Sir Escargot, 20 cards (Gilt, Verdigris, neutral), the six Volume I foes in six encounters,
practice fights, the full card view (hold a card, an ally or a foe), the Proofread picker and a
device test page (grey ramps, font sizes, layer build time).

## 0.15.1 (the Unwriter moves less, Reset unlocks)

* **The Unwriter moves only when a card is played and with every step of a turn.** Picking a card, the hero power, a Vial and a page over the fight leave it as it is.
* **Settings, Reset unlocks:** heroes, the Pages of the inks with the cards and relics they opened, challenges, seals, colophons and the met entries of the Library
  close again. Past runs, wins, the best score and the settings stay. A page says all this first; its black button keeps everything, and Back does too.
  The button is there only when something is open. Device Test moved to the foot of the page.
* A run under way at the reset goes on with its hero and cards, but opens no hero and no challenge (`skip` in the records, until that run ends). Its Pages count as always.
* Tap costs in the Unwriter's fight are those of 0.15.0. Rules and numbers of the fights did not change.

## 0.15.0 (the Unwriter moves, Revised cards on offer)

* **The Unwriter moves with every refresh of the fight page:** a card picked or played, the hero power, a Vial, every step of a turn, and when a page over
  the fight is closed. Ten heads (turned, tilted, bowed, grinning, howling, the lights in its eyes looking at different places), six places for each hand
  (always four fingers), two sets of rays for each of the six sizes. Never the same head twice in a row. Its dice are its own, so the fight does not depend on them.
* The hands stand farther apart and farther from the face than before.
* How: `art/ink/unwriter.py` draws the parts, `src/unwriter.lua` puts them together while the page before is being looked at, and `L.scene`, `L.under` and
  `L.prepaint` (`src/layer.lua`) lay the finished top of the page under the rest. A tap sooner than about half a second finds it as it was.
  Parts instead of whole pictures: 5.6 KB more data (857 KB of 960) for 4,320 poses.
* **Revised cards after fights and at the Pedlar** (`D.REVISED`): each card on offer is Revised with a chance of 0, 10 and 15 in 100 in Volumes I, II and III.
  The Pedlar asks half as much again for one. They carry the black seal and the +. The fourth card of the Inkwell and a redrawn offer count too.
* **Tap costs** with the Unwriter on the page (Lua steps, 0.14.0 in brackets): select a card 74,800 (75,000), strike 133,300 (133,500), place an ally 140,000 (144,900),
  End Turn 80,900 (132,500), the step in which it rises 147,600 (186,300). Opening a saved fight with it: 342,000 (288,200), once.
* **Balance:** 1,000 runs: 14, 33 and 47 percent lost in Volumes I, II and III (aim 15, 30, 50), 30 percent won. No foe was changed.
* `tests/unwriter.py`: it moves when the page changes and only then, what is painted ahead is what would have been painted, no tap pays for it.

## 0.14.0 (boss relics are rewards and nothing else)

* **Eight of the ten boss relics took something away; none does now**, and each does something of its own (seven of them gave 1 ink a turn):
  * Iron Gall Inkhorn: +1 ink each turn.
  * Black Candle: after each fight, heal a quarter of the health you are missing.
  * Cracked Lens: every foe enters a fight Torn 3, those called later too.
  * Chained Tome: draw 7 cards each turn instead of 5.
  * Crown of Nettles: whenever a foe hits your hero, it takes 6 damage.
  * Monk's Vow: at the start of your turn, gain 4 Ward.
  * Twice Rung Bell (was the Silent Bell): the hero power twice each turn, the first time for nothing (`C.power_cost`). New picture.
  * Backward Quill: the third card you play each turn gives back 1 ink and draws a card.
  * Master's Proof: every card in your deck is Revised when you take it (was 5 random ones). Overgrown Page is as it was.
* A relic already in a saved run works the new way.
* **Balance:** with the new relics alone the bot won 39 percent, so the foes of Volumes II and III are a little stronger. Last check, 1,000 runs:
  14, 33 and 52 percent lost in Volumes I, II and III (aim 15, 30, 50), 28 percent won. Over the last two checks (2,000 runs) the runs that held a
  given boss relic won between 36 and 47 percent. `tests/balance.py N SEED cards` lists every relic and card.
* A foe that falls to its own blow on a thorn no longer finishes the attack when it is the Blot.

## 0.13.1 (the rays behind the Unwriter's head)

* **The rays grow** with every turn of the undone page, in six sizes (`U.rays`, `band_unw0a` to `band_unw5b`). They keep clear of the words
  beside the head. From the third turn they break through the bar at the top, black on white (`rays_top`); the word Turn is gone by then and
  its number stays.
* **They move:** there are two poses, long and short rays changing places, and every step of End Turn shows the other one. They hold still while
  you play cards, so no tap repaints them.
* **Speed** (Lua steps, 0.13.0 in brackets): with the page fully undone End Turn 132,400 (82,500, without the other pose), next step 72,200 (68,500),
  place an ally 144,900 (148,000). The picture of the next step is read while this one is looked at.
* Pictures 852 KB. The rules and the balance are those of 0.13.0.

## 0.13.0 (after Josh's first finished run: bosses behind their lanes, a harder book)

* **Bosses stand behind their lanes**, as the hero stands behind his. `S.foes` has five places: the three lanes, the boss in 4, the
  Wyvern's second head in 5. An ally strikes the minion in its lane, or the boss where the lane is open. Cards, powers and Vials
  reach the boss only while a lane is open (`C.reach`); Blot and Burn already at work go on behind held lanes. The left lane leads to
  the Wyvern's left head, the right lane to the right head, the middle to the one with less health (`C.behind`). Minions act first, then
  the boss: it strikes at a lane it picked a turn ahead, guards itself or calls minions into open lanes, and a boss with two lanes open
  calls first, never twice in a row. The fight ends when the boss falls.
* **Minions:** Gryphlet, Cutpurse, Grimbert, Belly Hound, Coil, Hatchling, Small Drips, the beasts of the Bestiarist, and Blanks. Seven new
  foes with pictures (`art/ink/kin13.py`) and a line in the Bestiary (47 foes).
* **The Blot lies still when it falls and gets up in its own turn**, which is that whole turn. Nothing tells of it before: the map, the
  foe page, the challenge list and the name of a relic (now the Backward Quill) no longer do. The Unwriter writes your fallen allies back
  as Blanks (`S.lost`), then Small Drips.
* **The Unwriter is drawn anew:** a skull with its jaw open leaning out of a black page, four fingers of each hand over the edge.
* **The page comes undone** once it is there (`draw_undone`, `U.fading` in `ui.lua`), a little more each turn for four turns: ink
  runs from the lines, smudges and thumb prints lie on pictures, lines break, letters slip or drop out of names. Numbers, rules
  and bars stay whole and no tap area moves.
* **Fight page of a boss** (`draw_boss_lanes`): the boss leans over the line, minions and allies are a picture, a name and one line each.
* **Harder, and steeper from Volume to Volume.** Target for the bot of `tests/balance.py`: 15, 30 and 50 percent of the runs that
  reach a Volume end in it. The last check of 800 runs:
  15, 35 and 48 percent, 29 percent won (75 percent in 0.11.0), heroes between 22 and 36. Foes of every Volume hit harder, elites and bosses
  most of all. No boss opens with a Volley.
* **Heroes:** Sir Escargot 90 health and Shell Up 7 Ward (80 and 5), Thistle 84 (72), Mother Cinnabar 74 and heals 2 a foe (78 and
  3), Brother Gloss 72 (74), the Scraper 82 (84).
* **One hero a run:** the first seal to break is the only one (`X.unsealed`); the other feats count again in the next run.
* **Rarity on every card**, between the seal and the ink: one, two or three diamonds, a hollow one on a starter.
* **Relics have a button** in the bar of a fight and of every run page; the deck opens from the bar of a fight too. A full Vial is solid
  ink, an empty place a faint dotted shape.
* **Title page:** the book is the whole screen. With a run saved, Abandon run stands under the plaques (two taps, and it counts like
  any other).
* **Data file:** the letters of the pictures follow each other without gaps, 819 KB for 1,096 pictures (944 KB for 1,007). A fight
  saved by 0.12.0 opens: its boss steps back from its lane (`C.migrate`).
* **Speed** (Lua steps, 0.12.0 in brackets): select a card 57,200 (58,000), Strike a foe 114,500 (118,400), place an ally 146,400 (149,500), End
  Turn 131,300 (133,100), next step 122,700 (108,300; another fight, as the foes hit harder). In a boss fight: place an ally 124,200, a
  step 64,100 to 138,300. With the page fully undone: place an ally 148,000, open the fight 289,700. The painter skips the white half of a
  wide picture (`src/layer.lua`).
* **Tests:** `tests/bossfuzz.py` plays every boss with random taps; `tests/rules.py` has 75 checks of the new rules; `tests/layout.py` looks at
  every boss, move, minion and Blank and every stage of the undone page; `tests/meta.py` at the one hero rule and the title button.

## 0.12.0 (Josh's first evening with 0.11.0)

* **The Reliquary has a picture:** a house shaped shrine with three saints, its roof open and shining; shut once it is empty.
* **Fights that come out of a Marginal Note bring the foes of its picture.** The Fox in the Pulpit: the Mitred Fox and two
  Faithful Geese. The Trolls of the Gutter: the Toll Troll and the Clerk Troll. Four new foes with pictures, notes in
  the Bestiary (40 foes now) and places in Practice. In Volumes II and III they come back stronger (`D.brawl_foe`); before, those
  Volumes sent any fight of theirs. Both Notes are redrawn with the same faces (`art/ink/brawl4.py`). Ambushes stay as they were.
* **Ink words that fit Volume I:** "a card of an ink you do not carry" in place of "a third ink", and "your ink" while there is only one.
* **Revised cards** have a solid black seal with a white cost, in every size (`cost_in`). The line under a chosen card, the page of an
  ally and the charms on the hero's page now show the Revised rule; they showed the plain one.

## 0.11.0 (the second ink comes after Volume I)

* **A run begins with the hero's ink alone.** Starting deck: four Strikes, four Parries and two of the hero's starter ally. In
  Volume I rewards and the Pedlar hold the hero's ink and neutral cards only (`X.second` and `D.SECOND` are false).
* **After the boss of Volume I** the player picks one of two inks (`Run.ink_offer`, always the same two for a seed and hero). Its
  starter ally joins the deck (`Run.choose_ink`), then Volume II opens.
* **From Volume II on every card reward holds one card of each ink** (the third is 60 hero, 30 second, 10 neutral). Before, the
  second ink only had its 30 percent; with two Volumes left for it that would have been too few cards.
* **Pages:** a run that ends in Volume I earns them for the hero's ink only.
* **Choose your hero** now starts the run; challenges and the seed have a button there. The Library plays a seed again with the
  same hero; the second ink is chosen anew.
* Runs saved by an older version keep the second ink they began with.
* **Balance** (600 bot runs each, 0.10.0 in brackets): runs won 75 percent (69), Volume I passed by 97 percent (97).

## 0.10.0 (the new look of the pages, after the approved mockups)

* **Fights:** allies mirror the foes: health by the arrow, then the name, the figure and the action at the foot. An ally that
  waits is gray with the hourglass on it. Foes and allies are larger, health bars are solid, effects stand in small boxes,
  the last two lines of the fight are always on the page (tap them for the last turn; the Log button is gone).
* **Cards** are torn leaves with a wax seal for the cost. The chosen card has its name in white on black. Rewards show large
  cards with the whole rule; a rule of five or six lines gets the small picture so that nothing is cut off.
* **Type:** rules, messages and stories are lower case IM Fell English (`r18`, `r20`, `r22`, italic `i18`, `i20`); titles, names and
  buttons stay small capitals. `K.say` and `K.rich` set reading type, `K.text` small capitals.
* **One solid black button a page** for the main action. Plain even lines between the parts of a page.
* **Choose your hero:** all five faces in a row, the whole figure large, the starter ally beside it.
* **The Pedlar** is a toad in a wizard's hat (`art/ink/stall.py`), with a line of his own each visit; prices are tags, wares
  are pictures, the words of the chosen ware stand below. The bunting is torn swallowtail scraps with the five ink marks.
* **Story pages** open with a drawn capital. The reward page shows the allies that held the lanes.
* **Every relic has a picture** (`art/ink/relics3.py`, 64 x 58): rewards, chest, shop, your relics, the Library.
* **Painting** (`src/layer.lua`): `L.fill`, `L.invert`, `L.wipe` and `L.gray` paint areas by whole words, column by column. `L.piece`
  keeps a finished button, tag, bar or large card and starts it on a whole word. `src/b64.lua` decodes a picture in
  less than half the steps; all 961 pictures come out the same as with the old decoder.
* **Speed** (Lua steps, 0.9.2 in brackets): open the title 340,000 (522,000), open a fight 417,000 (520,000), select a card
  58,000 (41,000), Strike a foe 118,000 (114,000), place an ally 149,000 (129,000), End Turn 133,000 (100,000), next step
  108,000 (97,000), next page of cards 168,000 (167,000), choose a reward 57,000 (30,000), choose a ware 110,000 (32,000). Pages that open slower, as they hold more:
  heroes 333,000 (257,000), rewards 357,000 (189,000), the shop 437,000 (319,000).
* **Tests:** `tests/fit.py` checks all 185 cards, plain and Revised, small on four leaves and large (1,850 faces).
  `tests/layout.py` is new: no words over other words, over an edge or under a button, on 1,123 pages. Buttons are tapped by their label (`h.press`).

## 0.9.2 (Josh's first look at 0.9.1 on the device)

* **Taps that did not refresh the screen:** the reader can lose a redraw that is asked for while it is busy, and 0.9.1
  asked only once. `U.refresh` (`src/main.lua`) now asks again until the frame was drawn, and once or twice after it. The
  timed steps of End Turn use it too. A tap is held back while the new page is not out yet and for 0.4 seconds after a
  different page appears, so it cannot press a button nobody saw. A repeated frame is the kept one and costs nothing.
  The run is saved after the frame, no longer inside the tap. `tests/refresh.py` imitates a reader that loses requests: 0.9.1
  left an old page up in every lossy run, 0.9.2 in none. The Device Test page counts redraws asked again and taps held back.
* **Small cards:** nothing runs over the frame any more. The line under the picture goes on two lines when it is long (on
  an ally the second stands between its two numbers), names stay inside the banner, costs and ally numbers sit in the middle
  of their marks. `tests/fit.py` checks all 185 cards, plain and Revised, on both frames (740 faces) pixel by pixel.
* **Heroes:** the five whole figures are line work with no filled areas (`art/ink/figures.py`). The small faces are
  unchanged. Sealed heroes keep their hatched shape.
* **Speed** (Lua steps, 0.9.1 in brackets): Strike a foe 114,100 (130,200), place an ally 129,100 (145,000), next step 97,100
  (95,600), select a card 41,100 (40,600), open a fight 520,200 (516,300).

## 0.9.1 (0.9.0 showed a blank page on the device)

* **Cause:** the reader's Lua has 32 bit integers and the painter of 0.5.0 and 0.9.0 read 8 bytes at a time
  (`string.unpack('i8')`), so neither version could draw a page. The PC tests ran on a 64 bit Lua and passed.
* **Fix:** `src/layer.lua` and `src/b64.lua` work in 32 bit words. Every staged screen is pixel for pixel the same as
  0.9.0 (272 compared; only the version number differs).
* **Tests** now run on a 32 bit Lua 5.5 (`tools/lua32.py`), where 0.9.0 fails with the message in Josh's photo; the
  build refuses 8 byte packing and wide shifts.
* **Faults show more:** if the painter fails, the page comes up as plain text in the reader's own font and not blank.
  The error box shows the version and the whole message; a tap on it puts it away (`tests/int32.py`).
* **Speed** (Lua steps, `tests/cost.py`; 0.9.0 on the 64 bit Lua in brackets): select a card 40,600, Strike a foe
  130,200 (116,500), place an ally 145,000 (138,500), End Turn 99,100 (104,900), next step 147,600 (149,400), open a
  fight 516,300 (528,900). Changing a Library card page takes 165,500, a whole new page of nine pictures.

## 0.9.0 (milestones 4, 5 and 6 in one: Pages and the Library, the full set, endings)

* **Cards: 180** (32 for each ink, 20 neutral), 78 of them new, in `app/src/cards4.lua`. 4 new cards of each ink and
  the 8 neutral ones are there from the start; the other 10 of each ink open with that ink's levels. No card of an
  earlier version was locked. One of the two cards called Paladin is now Errant, as no two cards share a name.
* **Relics: 60**, 48 new (`app/src/relics.lua`, rules in `combat.lua` and `run.lua`); 25 open with the ink levels.
* **Marginal Notes: 30**, 24 new (`app/src/events.lua`). A choice is a list of small steps (`OP` in `run.lua`), so a new
  Note is only text and data. Every Note has a picture, 250 x 138.
* **Pages and levels** (`app/src/meta.lua`, storage key `meta`): a run earns 1 Page a floor, 5 a boss and 10 for a win,
  for both of its inks. Levels at 20, 50, 90, 140 and 200 Pages open 2 cards and 1 relic each. What opened is told on a
  page of its own, never in a fight.
* **Heroes:** Sir Escargot and Thistle are open. Mother Cinnabar opens when a Volume I boss falls, Brother Gloss after 4
  spells in one turn, the Scraper on reaching Volume III. A run saved by an older version counts for these when it is
  first found. Settings, Open everything, opens all of it at once.
* **Ten challenges** before a run (the inks page), each opened by a feat; a win stamps a seal on the hero's page and
  adds a line to that hero's Colophon. The Second Author adds a third phase to the Blot, the Editor. The same page takes
  a seed: a seed gives the same maps and offers for the same hero and inks.
* **The Library** (`app/src/library.lua`, on the title): heroes, inks, every card met with its Revised form, the Bestiary
  with a line of lore and each foe's moves, relics, and the last 20 runs, any of which can be played again by its seed.
* **Words** (`app/src/lore.lua`): 15 chapter headings, 20 endings (hero and second ink), 30 Colophon lines, 36 foes.
* **Results page:** the score line by line (10 a floor, 25 an elite, 100 a boss, 300 for the Blot, leaf, challenges),
  Pages for both inks, new seals, relics and the seed. Abandoning a run now ends on this page and counts.
* **Fixed:** the end pages named Sir Escargot for every hero; the back key in the Gallery closed the Gallery instead of
  the open card; a full stop after a bold word stood apart from it.
* **Balance** (`tests/balance.py` with the stronger bot in `tests/smart.lua`; it tries every play on a copy of the fight,
  and takes reward cards at random): 2,500 runs, 69 percent won. Escargot 70, Thistle 68, Cinnabar 72, Gloss 70, Scraper
  64; no ink pair more than 15 points from the middle. Changes: Annotate also gives 4 Ward; Scrape is 4 Blot and Faded 1;
  health Thistle 72, Scraper 84; the Blot 130 and the Unwriter 100, both hitting harder; elites of all Volumes up; Candle
  reads 2 (was 3); Great Stag costs 5; Briar Hedge 0/8; Raven 3/3; Copyist 1/3; Seep 5 Blot; Ink Rot 4. The design
  target for health lost to elites (15 to 25) and bosses (25 to 40) is NOT met for this bot: it loses 4 to 9 to elites
  and 7 to 14 to bosses. The simple bot of the earlier versions wins 28 percent.
* **Speed** (Lua steps, 0.5.0 in brackets): select a card 38,100 (37,800), Strike 116,500 (114,800), place an ally 138,500
  (131,900), End Turn 104,900 (104,300), a step 149,400 (148,400), open a fight 528,900 (528,200). The Library paints the
  next page of cards while you read this one, so turning costs 156,400 instead of 601,400; the first page of an ink that
  was not prepared costs about 600,000, as the Gallery does. Memory in the harness 1.7 MB (1.2 MB).
* **Pictures:** 345 new ones (`art/ink/spells3.py`, `allies3.py`, `notes_ink.py`); `data/sprites.txt` 658 KB (432 KB).
  Package 1.08 MB (712 KB). Code 416 KB of 512.
* Tests: `tests/rules.py` checks 150 card, relic and challenge rules against their text and takes every choice of every
  Note; `tests/meta.py` stages 202 pages; `tests/balance.py` as above.

## 0.5.0 (every picture redrawn in wet ink; could not draw on the device, see 0.9.1)

* **Art:** all 320 rows of the asset list are drawn again as marks written with a broad nib in wet ink, pure black
  and white: 107 cards (hand and card view), 36 allies, every foe and boss (lane and large), the five heroes, inks,
  map pages, the Candle, the cover and the interface icons. Kit, Sapling, Smudge and the two Paladins have pictures
  of their own (they shared one before). `tests/art.py` checks that nothing is missing.
* **Where it comes from:** `tools/make_ink.py` draws the strokes in `art/ink/*.py` to `art/ink/png/NAME.png` (all of
  them in about a minute, or only the names you give it); `tools/pack_sprites.py` packs the PNGs. To use a picture
  made another way, save it over the PNG at the same size and list its name in `art/ink/png/keep.txt`.
  Drawn but not packed, as no screen uses them: page_art, page_scene, title_frame, plate, slip_wide, gutter,
  wordmark, icon24, icon48. The engravings of the earlier versions stay in `art/`; the game no longer uses them.
* **Card view:** the picture is 250 x 138 and fills the width of the card, without the inner panel.
* **One page image:** with no greys left, every picture goes into the paper layer with the text. The game now keeps
  one decoded image and one data file open (`data/sprites.txt`, 432 KB; it was 1.17 MB in two files, and the pictures
  went missing on the device when readers or images ran out). `src/art.lua` is gone. Package 711 KB (was 1.47 MB).
* **Speed** (Lua steps, `tests/cost.py`, before is 0.4.3): select a card 38,000 (136,000), read a card again 8,400
  (213,400), Strike a foe 114,800 (582,100), place an ally 131,900 (625,800), End Turn 104,300 (353,900), next step
  148,400 (566,200), open a fight 533,000 (1,308,200). Every tap within a screen is under the 150,000 target.
  How: the layer paints 48 bits at a time and four rows with one `string.unpack`; a line of text is one item; hand
  cards are painted once and kept (`L.stamp`); each band of the page is one string; pictures are stored as the change
  from the row above; the map is written into the save once; picking or reading a card saves nothing.
* **Gallery** (Device Test): every foe, then every card, 16 to a page; tap one to read it. The grey ramps are gone; a
  solid ink picture shows how even the black is and whether it leaves a trace.
* Tests: `tests/screens.py` stages 65 screens, `tests/cost.py` measures taps (give it another build to compare).

## 0.4.3 (engravings gave out after a few fights in 0.4.2)

* On the device the four tone engravings (hero plate, foes, Candle) went missing after a few fights
  while the 1 bit card art stayed. Likely cause: the game can keep only two data readers open, and
  0.4.1 and 0.4.2 used three (two art files plus sprites). The PC harness now refuses a third open
  reader, and run on the 0.4.2 build it reports 19 refused opens; on 0.4.3, none.
* Back to one art file: `data/art.txt` holds only the four tone pictures (894 KB, under the 972 KB
  known to work). The 1 bit `d_` copies (card art, ally faces, ink symbols, hero heads and portraits)
  are written by `tools/pack_art.py` to `art/gen/onebit.lua` and packed into `data/sprites.txt` by
  `tools/pack_sprites.py` (279 KB). Four tone copies nothing drew (hand pictures, small ink symbols,
  the 196 portraits) are gone. Data section 1.17 MB, below 0.3.4.
* `tests/runfuzz.py` fails if any art read failed or a reader was refused.

## 0.4.2 (hero portraits missing on hero select in 0.4.1)

* On the device the 1 bit hero heads showed on hero select but the large four tone portrait did not.
  The portraits (`<hero>_196`) now also get 1 bit `d_` copies (2 x 2 pattern for the greys, as the
  card engravings) drawn into the paper layer, on hero select and on the hero page; the four tone
  picture stays as a fallback. `data/art2.txt` 481 KB.

## 0.4.1 (no art on the device in 0.4.0)

* The four new hero portraits took `data/art.txt` from 972 KB to 1.06 MB, past 1 MiB, and the device
  then showed no engravings at all. `tools/pack_art.py` now splits the pictures over `data/art1.txt`
  (627 KB) and `data/art2.txt` (433 KB); a picture never spans two files and record numbers start at 0
  in each. The index entry is { w, h, first record, records, bits, file } and the game keeps one
  reader per file. `tools/build_app.py` refuses a data file of 1 MiB or more and the harness reads
  nothing from one, as the device did.

## 0.4.0 (milestone 3, second part: five heroes and five inks)

* **Heroes:** Begin a Run opens hero select (all five heroes shown, unlocks come with milestone 4),
  then a choice of two random second inks. Each hero has a four tone portrait, a power and a trait:
  * Sir Escargot (Gilt, 80): Shell Up, 1 ink, gain 5 Ward. Slow and Steady: keep half your Ward.
  * Thistle (Verdigris, 74): Warren Call, 1 ink, a Kit in an empty lane. Her Kits are Swift.
  * Mother Cinnabar (Vermilion, 78): Red Letter, 1 ink, deal 5 to a foe and lose 1 health. Burning
    Hand: Fervor at 60 percent health, and each foe blotted out heals her 3.
  * Brother Gloss (Gall, 74): Annotate, free, Proofread 2 then draw 1. Marginal Notes: cards you
    Retain cost 1 less next turn.
  * The Scraper (Lampblack, 76): Scrape, 1 ink, 3 Blot on a foe. Spreading Stain: a fallen foe's Blot
    moves to the nearest foe.
  Targeted powers: tap the power, then a foe or an empty lane; tap the power again to cancel.
* **Inks and cards:** 102 cards (18 per ink, 12 neutral), new cards in `app/src/cards3.lua`. New
  words: Fervor, Burn, Gloss, Swift, Palimpsest. Starter deck: 4 Strike, 4 Parry, the hero ink's
  starter ally (Squire, Hedgehog, Red Imp, Copyist, Wasp) and the second ink's. Card rewards: 60
  percent hero ink (always the first card offered), 30 percent second ink, 10 percent neutral.
* New cards without an engraving show their ink symbol in the picture space; names, keys and power
  names shrink to fit.
* **Balance (bot, 200 runs, 40 per hero):** Escargot 20 wins, Thistle 22, Scraper 11, Cinnabar 4,
  Gloss 4. The bot plays the power first each turn and never plans Retain or Gloss chains, so Gall and
  Vermilion read weaker for it than they should for a person.
* Tests: `tests/cards.py` plays every card, plain and upgraded, for every hero; `tests/heroes.py`
  renders each hero's fight, power targeting and hero page; the bots cycle the heroes and report wins
  per hero.

## 0.3.4 (Josh's run on 0.3.2 and 0.3.3)

* **Memory:** every sprite now lives in the package data section (`data/sprites.txt`, made by
  `tools/pack_sprites.py` from `art/gen/spritedata.lua` and `art/gen/bossdata.lua`, which moved out of
  `app/src`). Sprites are read when first drawn and kept in a 96 KB cache. Code 410 KB down to 245 KB.
  The picture cache keeps 12 small pictures instead of 32.
* **Taps:** every pointer event is answered as ours again (menu buttons needed a second tap in 0.3.2).
  A frame that waits for pictures asks for the next frame from a timer (a redraw asked for inside a
  frame is dropped by the device). The title medallion symbols are 1 bit in the paper layer.
* **Map:** Volumes have 10, 12 and 14 floors before the boss (saves from before keep 8). The map shows
  8 floors and follows you; Up and Down (or a swipe) look four floors ahead or back. The middle floor
  is the Reliquary; maps of 12 and 14 floors have two Pedlars, 14 floors two extra Candles; Elites 3,
  3 to 4, 4 to 5. No path has two Candles in a row.
* **Boss rewards** offer rare cards only.
* **Charms stack:** each copy adds one (two Greenings: Flourish 2; two Heraldries: +2/+2). The hero
  plate shows a Charms chip; tap it for the hero page, which lists each charm with its count.
* **Foe pages** (the boss splash and holding a foe) list every move it can make, as moves are random.
* **Blotted out:** where a foe or an ally falls, its lane shows Josh's charcoal blot
  (`art/scenes/blotted_out.jpg`) and "Blotted out" until something takes the lane or the turn after
  the fall ends. The log says "is blotted out" for allies too.
* **Ink symbols on cards:** the title medallion's symbols (Gilt sun, Verdigris leaf; Vermilion flame,
  Gall quill, Lampblack drop to come) replace the small mark at the top of each card, 18 px on hand
  cards and 26 px on the full card. Neutral cards keep the diamond.
* **Device Test** adds sprite reads and, if the reader offers `ctx.perf:info()`, its figures.
* Bot, 200 runs on the longer maps (Volume I card pool only): 23 won, 150 reach Volume II, 63 Volume III.

## 0.3.3

* **The Unwriter has its own engraving** (Josh's one eyed ink, `art/bosses/unwriter.jpg`): four tone,
  96 px in its lane (eye and jaws) and 220 px in the foe view (the whole splash), with a lower white
  point (165) because its aged paper is darker than the other engravings. The Blot stays 1 bit; the
  Blot's sprites remain the Unwriter's fallback when pictures cannot be read.

## 0.3.2 (responsiveness: Josh's run on 0.3.1)

* **Input:** only a finished tap, a hold or the back key does anything. Pointer down and finger
  movement used to save the run and redraw the screen on every event (movement streams many
  events), which queued redraws behind the panel: the likely cause of taps that seemed lost and then
  applied together with the next one. A tap on nothing no longer redraws.
* **Saving:** the run is written only when it changed (selecting a card or a page writes nothing).
* **Card and ally engravings** are 1 bit copies (2 x 2 ordered pattern from the four tone art,
  `d_` names in `data/art.txt`) drawn into the paper layer, so playing a card or placing an ally no
  longer rebuilds picture strips. Foe strips, portraits and the full card view stay four tone.
* **Per frame limits:** at most 6 picture reads and 2 new pictures a frame; the rest come in the
  next frame. Memory is freed once a frame instead of after every picture. Together these keep one
  frame short, the likely cause of the "timed out" stops.
* **Timing:** the Device Test page shows frame count, the last and slowest frame and what the
  slowest did, and save counts; Settings, Frame time: Shown prints each frame's time bottom left.
* Test: `tests/input.py`; `tests/profile.py` times frames in the harness.

## 0.3.1

* **Snail Squire engraving:** cut from the background of the Hedge Knight engraving (box 507, 395 to
  815, 830 in `art/foes/hedge_knight.jpg`), four tone at 84 px in the lane and 220 px in the foe view,
  replacing the 1 bit sprite.
* The foe view explains Guard.

## 0.3.0 (milestone 3, first part: Volumes II and III)

* **Organic map paths.** Each path is a curved quill trail that leaves a page heading up and arrives
  heading up, with a slow wobble set by its two ends (the same every frame); pages sit a little looser
  on the grid. Paths still never cross.
* **A run is three Volumes.** Beating a Volume I or II boss and taking its rewards opens a page:
  "Volume I is complete", then Turn to Volume II (heals three quarters of missing health, new map and
  boss). The run is saved between Volumes. Beating the Blot wins the run.
* **Volume II, The Bestiary:** Blemmye (spells and Vials deal half), Basilisk Chick (Gaze: Torn on an
  ally), Bonnacon (Volley with Blot), Sciapod (hops lanes), Manticore Cub (three hits), Cloister Shade
  (Stains into your draw pile); elites the Mad Abbot (curses a card in your next hand to cost 1 more)
  and Leucrota (mimics your last spell); bosses the Bestiarist (reads a Volume II beast onto the
  page), Leviathan Initial (fills two lanes, Tidal Volley) and the Wyvern Twins (two heads in the
  outer lanes; one falling enrages the other, Gilded 4).
* **Volume III, The Blotted Chapters:** Drip (splits when hit for 8 or more), Strikethrough (its
  Defend strikes through your next card), Erratum (a card in your next hand becomes a Stain), Ink
  Hound (Pierce when all three lanes hold allies), The Unwritten (removes your Ward), The Smear (Blot
  does not stick); elites the Corrector (erases your strongest ally) and the Index (calls copies of
  foes beaten this run at a third of their health); the Blot (calls Small Drips) and its second
  phase, the Unwriter (rewrites a card as a Stain; Gilded 1 more each time it acts).
* Lane art: the Wyvern heads are cropped from the twin engraving, the Leviathan is a 144 x 96 crop
  centred across lanes 1 and 2, the Unwriter uses the Blot.
* Practice lists every fight of every Volume. Bot (`tests/runbot.py 200`, Volume I card pool only):
  85 of 200 runs win, 161 reach Volume II, 112 reach Volume III. Tests: `tests/m3fights.py`, and
  `tests/runwalk.py` now walks all three Volumes to the win.
* Still to come in milestone 3: the other four heroes and their inks, and about 100 cards.

## 0.2.4

* **Thin rule** between the ally lanes and the hero on the combat screen (y 359).
* **Engravings on spell cards:** Strike (dagger), Parry (shield), Candle, Lantern, Bramble (thorn branch)
  and Warren, 84 x 42 on hand size cards and 136 square in the full card view.
* **Candle page:** Josh's lit candle until a choice is made, then the snuffed candle with its smoke
  (150 x 180, one crop for both so the candle stays put). The page text moved down to make room.
* **Icon:** the M is now IM Fell English SC, the title's font (`tools/make_icon.py`).
* **Fix: Redraft** had no screen, so playing it stopped the game (found by the click fuzzer). It now
  opens a pick screen of the discard pile, 12 to a page, newest first; tap a card, then Return to hand.
  Test: `tests/redraft.py`.

## 0.2.3 (Josh's second run on the device)

* **Foes no longer follow a fixed order.** Every foe, bosses included, picks its next move at random from
  its moves, never the same move twice in a row. The Questing Beast always charges the turn after it
  aims; the Green Man summons only into a free lane. Run bot, 200 runs: 164 cleared (was 162 to 177).
* **Clearer arrows.** The fleuron median between the foes and allies is gone, so nothing competes with
  the arrows. Heads are solid triangles, dashes are longer, ally arrows cross at y 217 and foe arrows at
  y 209, and foe to hero arrows stop above the lane notes row.
* **Rarity seals** sit on a white square cleared in the paper layer, so the open part of the circle is
  white, not the card frame.
* **Top bars** start 4 px lower: combat bar line at 36, run bar line at 46; deck, relics and Revise page
  titles at y 10.
* **Book spine diamonds** are sheared with the bands, so they turn down the spine with them.
* **No plate border** around the hero, stats and buttons on the combat screen.
* **Kit engraving** (Josh's rabbit with a stick) on the lanes, hand cards and the full card view. Card art
  is now found by the card's own key first, then by its picture.

## 0.2.2 (Josh's first run on the device)

* **Art no longer drops out.** On the device the four tone art vanished mid run (allies first, then all
  of it fell back to line drawings) and the Gryphon then stopped the game with "no sprite foe_gryphon".
  Likely cause: a new `ctx.package` reader was opened for every picture. Now one reader is reused (seek
  per picture), a failed read is retried with a fresh reader, a picture that fails falls back to its
  1 bit sprite for 5 seconds and is then tried again, and the art only turns off after 12 failed reads
  in a row (and is probed again now and then). A missing sprite draws nothing instead of stopping the
  game; the foe view falls back from the large engraving to the boss or foe sprite. The Device Test
  page shows the failure count and the last error. Harness: `max_opens`, `read_fail`; test `artfail.py`.
* **Larger top bar:** 44 px with 25 px text and 22 px icons on run pages (Vials shown as a count, tap
  it for relics and Vials); the combat bar uses 25 px text and 22 px icons in its 32 px.
* **Candle:** after Rest or Revise the text under the candle changes to "The candle gutters out." with
  what you did, so the visit reads as finished.
* **Hero page** (hold the hero plate): the full 196 by 274 engraving, health, Ward, ink, hand, draw and
  discard, Faded and Blot, then everything always in effect: Slow and Steady, Shell Up, every relic and
  any charm in play.
* **Rarity seals** at the foot of hand size cards: open common, half uncommon, full rare (starters,
  curses and tokens none); the full card view adds the word (Ally · Uncommon) and a larger seal.
* **Revise asks first:** tapping a card shows it next to its Revised version with both texts; nothing
  changes until Revise is tapped (also for the Inkwell Spring's dip).
* **Ambushes:** a Marginal Note is a skirmish 25 percent of the time (`D.AMBUSH`); the map says so.
  New uncommon relic **Reading Lamp**: a Marginal Note is never an ambush.
* The combat readout keeps to two lines; the placement line is now "Hart takes the left lane, ready next turn."

## 0.2.1

* Marginal Notes show no picture (the 0.2.0 stand ins, such as the Mad Abbot for the Drowsy Monk, are gone).

## 0.2.0: milestone 2, a Volume I run

* **Title:** Begin a Run (or Continue, with the saved run's floor and health), Practice Fight (the
  encounter list), Settings, Device Test.
* **Volume map** (`src/runui.lua`, rules in `src/run.lua`): 8 floors and the boss, drawn as node glyphs
  (Skirmish, Elite, Marginal Note, Candle, Pedlar, Reliquary) with the boss engraving at the top. Tap a
  page with a dashed ring, then Go; hold a page to read it. The walked path is drawn heavy.
* **Fights in a run** use the Volume, floor and the three Vial slots in the top bar (tap a Vial, then a foe,
  an empty lane or Use), the Pumice Stone (select a card, then Erase) and the Ribbon Bookmark (the card
  selected when you end the turn stays). The run menu replaces the practice pause menu.
* **Reward:** leaf, a Vial and an elite's relic to take, then 1 card from 3 or Skip; bosses add 1 boss relic
  from 3. **Reliquary:** a free relic. **Candle:** Rest (30 percent) or Revise, with the card's current
  and revised text. **Pedlar:** 5 cards (one on sale), 3 relics, 3 Vials, card removal. **Marginal Notes:**
  the six events, with deck picks where an event asks for one. **Deck view** from the top bar.
* **The end:** Volume I complete, or a death, with the run's summary; the save is removed.
* **Saving:** the whole run (map, deck, relics, Vials and the fight in progress) is written to storage as
  `run` after every input and every finished turn (never mid step), and on leaving the app; a save is
  about 2 to 5 KB.
* **Card art everywhere:** every hand size card (hand, Proofread, reward, Pedlar, deck) shows the ally
  engravings: each row of cards becomes one four tone picture of the cards' middle band (frame rows with
  each vignette or 60 by 44 engraving, `handpic_*`), so a full hand costs two images. The full card view
  shows the 136 px engraving. Spells keep their 1 bit vector art (no engravings exist for them).
* The paper layer now frees the old layer before decoding the new one (one fewer image alive).
* Marginal Notes have no pictures yet (0.2.1: Josh asked for no stand in art); they are text and choices.
* One hero and one second ink (Verdigris) as in milestone 1; hero select, second ink choice, Volumes II
  and III and meta progress are later milestones.

## 0.1.8: settings

* **Settings** (a plaque beside Device Test on the title, and a button in the pause menu): combat steps
  Automatic or Tap each step, and the time on each step (0.5, 1, 1.5, 2, 3 or 5 seconds; 1.5 by
  default; choosing a time also turns Automatic on). A tap always moves on at once. Saved in storage as
  `settings` (`delay=` and `manual=` lines) and loaded at start. The Device Test page shows the choice.

## 0.1.7: following the end of turn

* **New allies wait:** an ally played this turn shows a "Next turn" chip and first strikes at the end of
  your next turn (the rule is unchanged; the log line says so too).
* **Plan arrows:** before End Turn (no card selected) arrows show who will hit whom, worked out by
  running the end of turn on a copy: ally to foe up the left of the lane, foe to ally down the right,
  foe to your hero down to the plate (dashed when long).
* **Each step marks its targets:** a heavy arrow from the acting character to each one it hits, and the
  target's name row shows the result ("6 damage", "All 4 blocked", "Blotted out", "Falls", "Block +5",
  "Faded 2" on the hero, and so on).
* **A large caption:** while the turn resolves, the hand area shows the phase (Your allies strike, Blot
  on the foes, The foes act), this step's lines in bold and the turn so far.
* **Turn summary:** when the steps finish, the hand area lists health before and after for everyone the
  turn changed and waits for a tap. The Log button in the top bar reopens the whole last turn (health
  changes and every event in order).

## 0.1.6: engravings everywhere, one character at a time

* **Engravings, four tone, in the lanes:** commons 84 px, elites 72 x 96, bosses 96 px (the Blot
  1 bit), allies 62 x 58. The Snail Squire, Kit and Sapling have no engraving yet and use their 1 bit
  sprites inside the same strips. Large portraits (220 px wide) in the foe view for every foe with
  an engraving; ally card pictures (136 px square, centred in the card's picture box) in the full
  card view; the five ink engravings (36 px) in the title medallion, whose roundels are now empty
  rings. Hand vignettes stay 1 bit vector art (a hand of up to 8 pictures would pass the image limit).
* **Picture data in the package data section:** `tools/pack_art.py` packs every four tone picture
  (114) into `app/data/art.txt` (about 770 KB) with an index in `src/artindex.lua`; the game reads
  one picture at a time with `ctx.package`, seeking to its first record. Code fell from 431 KB to
  332 KB (63 percent of the limit). Plain base64, not zlib: the data section has no tight limit,
  zlib only saved about 30 percent and `ctx.zlib` is unconfirmed on the device.
* **Image count:** all foe lane sprites are drawn as one composited strip, allies as one strip per
  run of lanes (an open lane prompt splits a run), so a combat frame decodes at most 4 pictures
  besides the paper layer (title 5).
* **End Turn resolves one character at a time:** your allies strike left to right, then each foe's
  Blot, then each foe acts left to right. After each one the screen shows it (the acting lane has a
  heavy frame, the log line says what happened), then the next follows 1.5 s later (`ctx:after`).
  A tap or the back key goes on at once; the End Turn button reads Next meanwhile. The fight result
  shows 1.5 s after the deciding blow. Without a working `ctx:after` each tap steps instead.
* **Fallbacks:** if the data cannot be read, every lane and portrait uses the old 1 bit sprites and
  the medallion its small glyphs. If seeking does not work, pictures are read from the top of the file.
* **Device Test page:** shows whether the picture data reads, whether seeking works, the time of
  the last picture read and the timer mode; its Gallery button pages through every engraving (24
  foes, 7 bosses, 14 allies, the ink icons) at device size.

## How it draws

The firmware cannot load fonts, so the app sets IM Fell English SC (SIL OFL, `assets/OFL.txt`)
itself: `src/layer.lua` ORs pre-rendered 1 bit glyphs and pictures into one 480 x 800 1 bit BMP,
drawn with a single image call and rebuilt only when the screen changes. A few vector frames are drawn on
top. A typical frame is 5 to 55 draw commands. If the device refuses the image, the layer falls back to the
firmware font. The sections below about versions before 0.5.0 describe grey pictures that are no longer used.

## Files

| path | what |
|---|---|
| `app/src/main.lua` | entry points, input (tap, hold, back) |
| `app/src/ui.lua` | screens and tap areas (title, combat, settings, gallery) |
| `app/src/runui.lua` | the run pages: map, reward, Reliquary, Candle, Pedlar, events, deck, menu, end; saving |
| `app/src/run.lua`, `ser.lua` | run rules (map generation, rewards, shop, events) and the save format |
| `app/src/combat.lua` | the rules engine (plain data state, deep copied for the end of turn preview) |
| `app/src/data.lua`, `cards3.lua`, `cards4.lua`, `relics.lua`, `events.lua` | heroes, cards, foes, encounters, relics, Marginal Notes, glossary |
| `app/src/meta.lua`, `library.lua`, `lore.lua` | what carries over between runs; the Library, challenges and news pages; chapter headings, endings and lore |
| `app/src/layer.lua`, `b64.lua` | the paper layer compositor |
| `app/src/fontdata.lua`, `spriteindex.lua`, `app/data/sprites.txt`, `art/gen/spritedata.lua`, `art/ink/png/*.png` | generated: do not edit (own pictures: see `keep.txt` under 0.5.0) |
| `tools/make_ink.py`, `art/ink/*.py` | every picture as pen strokes, drawn to `art/ink/png` |
| `tools/pack_sprites.py` | the pictures and card frames to `app/data/sprites.txt` |
| `tools/art_prep_batch.py`, `foe_art_clean.py`, `foe_art_prep.py` | Josh's foe, ally and icon engravings to `art/prepped` (engravings of the versions before 0.5.0, not used now) |
| `tools/make_font.py` | IM Fell glyphs to `fontdata.lua` |
| `tools/make_sprites.py`, `svgkit.py`, `art_new.py`, `art_mockup.json`, `cover.py` | art to `art/gen/spritedata.lua` and `artdata.lua` (needs playwright with chromium); `--only cover` re-renders one sprite; then `tools/pack_sprites.py` packs the sprites into `data/sprites.txt` |
| `tools/tone_proc.py`, `proc.py` | hero engravings to four tone PNGs (`art/four_tone`) (engravings of the versions before 0.5.0, not used now) |
| `art/heroes_src` | Josh's hero engravings |
| `tests/` | `runwalk.py` every run page, `runfuzz.py` whole runs with saves, `runbot.py` run balance, `steps.py` 0.1.6 art, stepped End Turn and fallbacks, `shots.py` screens, `bosses.py`, `bossfuzz.py` every boss under random taps, `board.py` a set board, `fuzz.py` click fuzzer, `layout.py` words over words on every page, `rules.py` every rule against its text, `balance.py` the strong bot and the difficulty targets, `cost.py` the steps of each tap, `enginebot.py` balance bot |

## Build and test

```bash
python3 tools/build_app.py apps/marginalia
python3 apps/marginalia/tests/steps.py /tmp/steps
python3 apps/marginalia/tests/shots.py /tmp/mshots
python3 apps/marginalia/tests/fuzz.py 4000
python3 apps/marginalia/tests/enginebot.py 600
python3 apps/marginalia/tests/rules.py
python3 apps/marginalia/tests/layout.py
python3 apps/marginalia/tests/bossfuzz.py 40
python3 apps/marginalia/tests/balance.py 100
```

## Notes for milestone 3 (Volume II boss art)

The Wyvern Twins and Leviathan Initial engravings are single square pieces, but the design puts them
across several lanes. Wyvern Twins: cut into a left head and a right head, each cropped to its own
portrait for one outer lane (shared neck trimmed); the full picture is the large intro portrait.
Leviathan Initial: crop to a wide 3:2 shape that keeps the head and coils, sized for the two lanes it
fills (320 px wide); fallback is the square portrait across both lanes with plain paper either side.

## To check on the device (0.5.0)

1. Every picture shows and stays through a whole run (Device Test: Pictures read, failed).
2. Solid black: even, and no trace on the next screen (Device Test, solid ink).
3. Small pictures: hand cards (60 x 44 and 84 x 42), 16 pixel icons, map pages.
4. How taps feel against 0.4.3; the frame time setting prints each frame's time.

## Open points

* Seen on the device in 0.11.0 (Dec 31, 2026): pages, pictures and lower case type show as on the PC.
* 0.12.0 is tested on the PC only. To check on the device: how legible the lower case is at 18 px, the gray allies with the hourglass,
  whether the black buttons leave a trace, how fast the shop and the heroes page open.
* From 0.9.2, not yet confirmed on the device: that every tap refreshes the screen, the Library pages and how fast card pages turn, the records
  (`meta`) after leaving and coming back, a run saved by 0.4.3 (the last version that could run), long pages of text, solid seals and ghosting.
* 1.0 waits for a device play test, and for Josh's word on how hard Volumes II and III feel.
* `Marginalia art asset list` files list the pictures of 0.5.0 at their old sizes; those of 0.9.0 and 0.10.0 are not in them yet.
