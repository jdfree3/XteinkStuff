import sys, random, os, json
sys.path.insert(0, os.path.join(os.path.dirname(__file__), '..', '..', '..', 'tools'))
import harness
harness.CTX = harness.CTX.replace('math.floor(lh * 0.52)', 'math.floor(lh * 0.66)')   # device width fonts
harness.CTX += '''
DAY = 21
ctx.clock = { millis = function() return 0 end,
  now = function() T = (T or 1000) + 20 return { year = 2026, month = 12, day = DAY, epoch_sec = T, local_sec = T } end }
'''
from harness import Harness
root = os.path.join(os.path.dirname(__file__), '..')
h = Harness(os.path.join(root, 'build')); A = h.api; L = h.L
sol = json.load(open(os.path.join(root, 'puzzles.json')))
def draw():
    ops = h.draw(); assert A.err() is None, A.err(); return ops
def tap(x, y): h.tap(x, y + 8); draw()          # art coordinates, TOP = 8
def cell(i):
    r, c = i // 9, i % 9
    tap(10 + c * 51 + 25, 95 + r * 51 + 25)
def digit(d): tap(8 + (d - 1) * 52 + 23, 610)
def empties(): g = str(A.S.givens); return [i for i in range(81) if g[i] == '0']
def undo(): tap(60 if A.S.flag else 80, 700)
def flag(): tap(390, 700)
def clear_flag(): tap(290, 700)
def rewind(): tap(410, 700)
def menu(): tap(35, 30)
def resume(): tap(240, 190)
def level(k): tap(150, 306 + k * 84 + 35)

def solve():
    lv = str(A.S.lv)
    g = str(A.S.givens)
    # brute force the unique solution
    def bt(s):
        i = s.find('0')
        if i < 0: return s
        r, c = i // 9, i % 9
        used = {s[r*9+k] for k in range(9)} | {s[k*9+c] for k in range(9)} | {s[(r//3*3+a)*9+c//3*3+b] for a in range(3) for b in range(3)}
        for d in '123456789':
            if d not in used:
                out = bt(s[:i] + d + s[i+1:])
                if out: return out
    ans = bt(g)
    for i in empties():
        if str(A.S.cells)[i] != ans[i]:
            cell(i); digit(int(ans[i]))

draw(); assert A.S.screen == 'menu'
h.render('/tmp/menu_fresh.png')
resume(); assert A.S.screen == 'game'
e = empties()
cell(e[0]); digit(1); cell(e[1]); digit(2)
before = str(A.S.cells); n0 = len(list(A.UNDO().values()))
flag(); assert A.S.arm
h.render('/tmp/armed.png')
cell(e[2]); digit(3); assert A.S.flag and A.S.flag.cell == e[2] + 1
cell(e[3]); digit(4); cell(e[4]); digit(5)
h.render('/tmp/board.png')
# every other cell with the selected number gets a ring
cells_now = str(A.S.cells); want = cells_now.count(cells_now[int(A.S.sel) - 1]) - 1
rings = sum(1 for o in A.art().values() if o[1] == 'ring' and o[4] == 41)
assert want > 0 and rings == want, (rings, want)
rewind(); assert str(A.S.cells) == before and len(list(A.UNDO().values())) == n0 and not A.S.flag
flag(); cell(e[2]); digit(3); mid = str(A.S.cells); clear_flag(); assert str(A.S.cells) == mid and not A.S.flag
undo(); assert str(A.S.cells) != mid
assert A.stats().flags == 2 and A.stats().rewinds == 1

# time does not run on the menu
menu(); t0 = A.S.elapsed
for _ in range(5): draw()
resume(); assert A.S.elapsed - t0 <= 20, (t0, A.S.elapsed)

# replace guard
menu(); idx = int(A.S.idx)
level(0); assert A.S.screen == 'menu' and int(A.S.idx) == idx
h.render('/tmp/menu_confirm.png')
h.back(); draw(); assert A.S.screen == 'menu'
level(0); assert A.S.screen == 'game' and int(A.S.idx) != idx

# solves, streaks and stats
solve(); assert A.S.done and A.stats().easy_n == 1 and A.stats().streak == 1 and A.S.best_new
h.render('/tmp/solved.png')
tap(120, 738); assert A.S.screen == 'game' and not A.S.done          # New puzzle
L.execute('DAY = 22'); solve(); assert A.stats().streak == 2 and A.stats().max_streak == 2
tap(360, 738); assert A.S.screen == 'menu'
level(1); assert str(A.S.lv) == 'medium'; L.execute('DAY = 24'); solve()
assert A.stats().streak == 1 and A.stats().max_streak == 2 and A.stats().medium_n == 1
level_best = A.stats().easy_best
L.eval('on_load')(h.G.ctx); draw()                                   # reload from storage
assert A.stats().easy_n == 2 and A.stats().easy_best == level_best and A.stats().days[L.eval('2')] is None
menu() if A.S.screen == 'game' else None
resume(); h.render('/tmp/resume_solved.png'); menu()
h.render('/tmp/menu.png')
tap(120, 606); assert A.S.screen == 'stats'
ops = draw(); h.render('/tmp/stats.png')
h.back(); draw(); assert A.S.screen == 'menu'
assert any(o[0] == 'text' and '0.4.5' in str(o[3]) for o in draw())

random.seed(7); worst = 0
for step in range(2500):
    r = random.random()
    if r < 0.05: h.back()
    elif r < 0.07: h.key(random.choice(['up', 'down', 'left', 'right']))
    else: h.tap(random.randint(0, 479), random.randint(0, 799))
    if step % 3 == 0:
        ops = draw(); worst = max(worst, len(ops))
assert A.err() is None, A.err()
print('worst draw count', worst, 'ok')
