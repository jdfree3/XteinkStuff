import sys, random, os
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
from harness import Harness
build = os.path.join(os.path.dirname(__file__), '..', 'build')
h = Harness(build); A = h.api
L = h.L
def lua(s): return L.eval(s)
def cells(): return str(A.S.cells)
def ulen(): return len(list(A.UNDO().values()))
# button geometry from the draw ops
GX, CELL, GY = 15, 50, 72
def tap_cell(r, c): h.tap(GX + c * CELL + 25, GY + r * CELL + 25)
PADY = GY + 450 + 12; PADX = (480 - (9 * 46 + 8 * 4)) // 2
def tap_digit(d): h.tap(PADX + (d - 1) * 50 + 23, PADY + 20)
ACTY = PADY + 56 + 10; FLAGY = ACTY + 48 + 8
def tap_flag_row(side=None):
    x = 240 if side is None else (100 if side == 0 else 380)
    h.tap(x, FLAGY + 24)
def empties():
    g = str(A.S.givens); return [i for i in range(81) if g[i] == '0']
def go(i): tap_cell(i // 9, i % 9)

# 1. flag then rewind
h.draw()
assert A.S.screen == 'menu', 'should launch on the menu'
h.draw(); h.render('/tmp/menu.png')
h.tap(248, 326); h.draw()          # Resume
assert A.S.screen == 'game'
start = cells()
e = empties()
go(e[0]); tap_digit(1); go(e[1]); tap_digit(2)           # two normal moves
before = cells(); n0 = ulen()
tap_flag_row(); h.draw()                                  # arm
assert A.S.arm
go(e[2]); tap_digit(3)                                    # flagged move
assert A.S.flag and A.S.flag.cell == e[2] + 1 and not A.S.arm
go(e[3]); tap_digit(4); go(e[4]); tap_digit(5); go(e[3]); h.tap(240, ACTY + 24)  # erase one (a move too)
assert cells() != before
h.draw(); h.render('/tmp/flag_active.png')
tap_flag_row(1); h.draw()                                  # Rewind
assert cells() == before, 'rewind did not restore'
assert ulen() == n0, (ulen(), n0)
assert A.S.sel == e[2] + 1 and not A.S.flag
# 2. clear flag keeps everything
h.draw(); tap_flag_row(); go(e[2]); tap_digit(3); go(e[3]); tap_digit(4); h.draw()
mid = cells(); u = ulen()
tap_flag_row(0); h.draw()
assert cells() == mid and ulen() == u and not A.S.flag
# 3. undo back through the flagged move clears the flag
tap_flag_row(); go(e[5]); tap_digit(6); assert A.S.flag
h.tap(88, ACTY + 24); h.draw()                             # undo
assert not A.S.flag
# 4. arm then cancel
tap_flag_row(); assert A.S.arm; tap_flag_row(); assert not A.S.arm
# 5. save and load round trip with an active flag
tap_flag_row(); go(e[6]); tap_digit(7); go(e[7]); tap_digit(8); assert A.S.flag
snap = (cells(), str(A.S.flag.cells), A.S.flag.ulen, ulen()); A.save_state()
L.execute("S_ = nil"); A.S.flag = None; A.S.cells = start
lua('on_load')(h.G.ctx)
assert A.S.flag and (cells(), str(A.S.flag.cells), A.S.flag.ulen, ulen()) == snap, 'roundtrip'
h.draw(); tap_flag_row(1); assert cells() == snap[1]
# 5b. menu: Menu button, back key, replace guard, version, conflict toggle
h.draw(); h.tap(392, ACTY + 24); h.draw()
assert A.S.screen == 'menu'
h.render('/tmp/menu_inprogress.png')
ops = h.draw()
assert any(o[0] == 'text' and 'v0.3.2' in str(o) for o in ops), 'version missing from menu'
before_idx = (str(A.S.lv), int(A.S.idx))
h.tap(248, 441); h.draw()                                  # Easy, unfinished: needs a second tap
assert A.S.screen == 'menu' and (str(A.S.lv), int(A.S.idx)) == before_idx
h.render('/tmp/menu_confirm.png')
h.tap(248, 441); h.draw()                                  # second tap starts it
assert A.S.screen == 'game' and (str(A.S.lv), int(A.S.idx)) != before_idx
h.back(); h.draw()                                         # back from board opens menu
assert A.S.screen == 'menu'
chk = bool(A.S.check); h.tap(248, 665); h.draw(); assert bool(A.S.check) != chk; h.tap(248, 665); h.draw()
h.tap(248, 326); h.draw(); assert A.S.screen == 'game'
# no New, difficulty or check buttons on the board
ops = h.draw(); h.render('/tmp/board.png')
txt = ' '.join(str(o) for o in ops if o[0] == 'text')
for bad in ('New', 'Medium', 'Hard', 'Check'):
    assert bad not in txt.replace('Menu', ''), bad
# fresh puzzle: no second tap needed
h.tap(392, ACTY + 24); h.draw(); h.tap(248, 509); h.draw()
assert A.S.screen == 'game' and str(A.S.lv) == 'medium'
# 6. draw budget and fuzz
random.seed(7); worst = 0
for step in range(6000):
    r = random.random()
    if r < 0.05: h.back()
    elif r < 0.07: h.key(random.choice(['up', 'down', 'left', 'right']))
    else: h.tap(random.randint(0, 479), random.randint(0, 799))
    if step % 3 == 0:
        ops = h.draw(); worst = max(worst, len(ops))
    assert A.err() is None, A.err()
# error text anywhere?
ops = h.draw()
assert not any(o[0] == 'text' and 'Error' in str(o[3:5]) for o in ops)
print('worst draw count', worst, 'ok')
