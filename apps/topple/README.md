# Topple Buddies

A domino chain logic puzzle Claude designed for Josh. Every domino is a buddy with a face. Link
them all into one chain from the start buddy (pennant) to the end buddy (checkered flag), through
each buddy once, then push the first one over. A link reaches the nearest buddy up, down, left or
right. A ring pip means the chain goes straight through that buddy; a dot means it turns there.
Buddies look worried until they have all their links, smile once they do, and fall asleep when
they topple.

* `app/src/main.lua` is the source (gamekit). `app/data/` holds 700 tables: 250 easy (6 by 6),
  250 medium (7 by 7) and 200 hard (8 by 8). The daily table cycles through the medium bank.
* Puzzles are made on a PC because the device is too slow to generate them. `gen/engine.js` is
  the generator and logic solver; `node apps/topple/gen/make_bank.js` rewrites `app/data/`. Each
  table has one solution that the solver reaches without guessing; hard tables need at least two
  "suppose this link" steps.
* Hints run the solver's simple rules on the device. Where a hard table needs a "suppose" step,
  the hint gives the next link from the start instead of an explanation.
* The win sequence topples one buddy every 200 ms with `ctx:after`; a tap or side button skips it.
* Bottom bar: Push (Stand after a push), Undo, Reset, Hint, Menu. Reset clears every link and one
  Undo brings them back. Side buttons: down pushes, up undoes.

Build and test from the repo root:

```bash
python3 tools/build_app.py apps/topple
python3 apps/topple/tests/t.py
```

`topple.xtapp` is version 0.2.2 as handed over and installed (built in another session before this
folder existed; `build_app.py` makes an equivalent, minified package).

The web prototypes and design mockups live in Josh's Claude artifacts: Standoff, Bloom and Topple
(the browser version this came from), and the "Topple for X4 Pro" canvas with the Buddies page.
