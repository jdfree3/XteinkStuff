"""python3 apps/gridchess/tests/t.py after a build: screens, puzzles, games, stats, old saves, cost and a fuzzer."""
import sys, os, random, base64
HERE = os.path.dirname(os.path.abspath(__file__)); B = os.path.join(HERE, '..', 'build')
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
import harness
from harness import Harness
harness.FONT = '/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf'
harness.CTX = harness.CTX.replace('return #s * math.floor(lh * 0.52)', 'return pymeasure(s, lh)') + r'''
DAY, INV, WRITES = 21, 0, 0
ctx.invalidate = function(_, a) assert(not a) INV = INV + 1 end
ctx.package = { open_text = function(self, n) return PKG(n) end }
ctx.clock = { millis = function() fake = fake + 3 return fake end, now = function() return { year = 2026, month = 12, day = DAY } end }
local w = ctx.storage.write
ctx.storage.write = function(...) WRITES = WRITES + 1 return w(...) end
'''
from PIL import ImageFont
FT = {20: ImageFont.truetype(harness.FONT, 16), 24: ImageFont.truetype(harness.FONT, 19), 30: ImageFont.truetype(harness.FONT, 24)}
class Reader:
    def __init__(s, n): s.l = open(os.path.join(B, 'data', n), encoding='latin-1').read().split('\n'); s.i = 0
    def read_line(s, *a):
        if s.i >= len(s.l) or s.l[s.i] == '': return None
        s.i += 1; return s.l[s.i-1]
    def close(s, *a): pass
real = harness.lua55.LuaRuntime
SEED = {}
def LR(**k):
    L = real(**k); g = L.globals(); g.PKG = lambda n: Reader(n); g.pymeasure = lambda s, lh: int(FT[int(lh)].getlength(s)) + 1
    old = L.execute
    class P:                                       # put saved files in place before on_load runs
        def __getattr__(s, a): return getattr(L, a)
        def execute(s, code, *a):
            r = old(code, *a)
            if code is harness.CTX:
                for n, v in SEED.items(): g.store[n] = v
            return r
    return P()
harness.lua55 = type('X', (), {'LuaRuntime': staticmethod(LR)})

def new(seed=None):
    SEED.clear(); SEED.update(seed or {}); h = Harness(B); draw(h); return h
def draw(h):
    ops = h.draw(); e = h.api.err(); assert e is None, e
    for o in ops:
        if o[0] == 'text':
            assert not str(o[3]).startswith('draw ERR'), o[3]
            f = int(o[4]['font']['line_height']); x1 = int(o[1]) + FT[f].getlength(str(o[3]))
            assert o[1] >= 0 and x1 <= 480, ('text off screen', o[1:4]); assert '-' not in str(o[3]), o[3]
    assert len([o for o in ops if o[0] == 'image']) == 1 and len(ops) < 90, len(ops)
    return ops
def tap(h, x, y): h.tap(x, y + 8); return draw(h)
def sq(h, name, flip=False):
    f, r = ord(name[0]) - 97, int(name[1]) - 1
    if flip: f, r = 7 - f, 7 - r
    tap(h, 12 + f * 57 + 28, 91 + (7 - r) * 57 + 28)
def run_timers(h):
    g = h.L.globals(); ts = list(g.timers.values()); g.timers = h.L.table()
    for t in ts: t(g.ctx)
def settle(h):
    for _ in range(4): run_timers(h); draw(h)
def think(h):
    g = h.L.globals(); n = 0
    while h.api.G.think is not None and n < 100000:
        run_timers(h); n += 1
    draw(h)
_back = Harness.back
def back(h): h.L.execute('fake = fake + 400'); _back(h)              # past the key debounce
Harness.back = back
def shot(h, n): draw(h); h.render('/tmp/ch_%s.png' % n, ss=1)

h = new(); shot(h, 'home'); assert h.api.screen() == 'home'
g = h.L.globals(); i, w = g.INV, g.WRITES
for ph in ('down', 'move', 'move'): assert h.G.on_input(h.G.ctx, h.L.table(type='pointer', phase=ph, x=100, y=150)) is True
assert (g.INV, g.WRITES) == (i, w), 'finger moves must not redraw or save'
# a tap asks at once, never writes storage itself, asks again after the frame, then stays quiet
settle(h); i, w = g.INV, g.WRITES; h.tap(240, 188); assert (g.INV, g.WRITES) == (i + 1, w)
draw(h); run_timers(h); assert g.INV == i + 2 and g.WRITES > w; settle(h); assert g.INV == i + 2
# a dropped redraw is asked for until a frame was drawn
i = g.INV; h.tap(35, 38)
for _ in range(3): run_timers(h)
assert g.INV == i + 4; draw(h); settle(h); assert g.INV == i + 5 and len(g.timers) == 0
tap(h, 240, 180); assert h.api.screen() == 'tiers'
# solve three puzzles first try, one with a wrong move, one shown
P = h.api.PZ
tap(h, 240, 74 + 118 * 2 + 40); assert h.api.screen() == 'puzzle' and P.bank == 3
def mv():
    m = str(P.puzzle.moves[P.ply]); return m[:2], m[2:4]
def solve():
    while not P.done:
        a, b = mv(); fl = P.me == 'b'; sq(h, a, fl); assert P.sel; sq(h, b, fl)
for n in range(3):
    solve(); assert h.api.ui.modal() is not None
    if n == 0: shot(h, 'solved')
    h.back(); draw(h); assert h.api.ui.modal() is None and h.api.screen() == 'puzzle'
    if n == 1: g.DAY = 22
    tap(h, 290, 730); assert not P.done                       # Next
s, c = h.api.tier_counts(3); assert (s, c) == (3, 3)
a, b = mv(); fl = P.me == 'b'; sq(h, a, fl)
shot(h, 'puzzle')
wrong = next(f + r for f in 'abcdefgh' for r in '45' if (f + r) not in (a, b) and P.board[(int(r) - 1) * 8 + ord(f) - 96] is None)
sq(h, wrong, fl); assert P.mistakes == 1; solve(); h.back(); draw(h)
s, c = h.api.tier_counts(3); assert (s, c) == (4, 3)
tap(h, 290, 730)
while not P.done: tap(h, 170, 730)                            # Show
h.back(); draw(h); st = h.api.stats()
assert (st.streak, st.max_streak, st.last_day) == (2, 2, st.last_day) and sum(st.days.values()) == 4
assert str(h.api.flags_of(3))[:5] == '22211'
tap(h, 400, 730); assert h.api.screen() == 'list'; shot(h, 'list')
tap(h, 390, 710); assert P.lpage == 2; tap(h, 90, 710); assert P.lpage == 1
tap(h, 24 + 88 * 3 + 30, 100); assert h.api.screen() == 'puzzle' and P.idx[3] == 4
for want in ('tiers', 'home'): tap(h, 35, 30); assert h.api.screen() == want, h.api.screen()
# game against the computer
tap(h, 240, 340); assert h.api.ui.modal() is not None; shot(h, 'new')
def press(h, label):
    m = h.api.ui.m
    for row in m.rows.values():
        for b in row.values():
            if b[1] == label: b[2](); draw(h); return
    raise AssertionError(label)
press(h, 'Easy'); press(h, 'White'); G = h.api.G; assert h.api.screen() == 'play'
for a, b in (('e2', 'e4'), ('g1', 'f3')):
    sq(h, a); assert G.sel; sq(h, b); think(h); assert G.pos.side == 1
sq(h, 'f1'); shot(h, 'play'); sq(h, 'f1')
tap(h, 240, 730); think(h); assert G.hint is not None; shot(h, 'hint')
n = len(list(G.history.values())); tap(h, 80, 730); assert len(list(G.history.values())) == n - 2     # Undo
# fool's mate: the reader (white) loses to us as black; counted once, also after undo
h.api.new('ai', 1, -1); G.think = None
def force(u):
    m = h.api.R.from_uci(G.pos, u); f = h.L.eval('function(a, m) a.play(m) end'); f(h.api, m)
for u in ('f2f3', 'e7e5', 'g2g4'): force(u)
G.think = None; draw(h); sq(h, 'd8', True); sq(h, 'h4', True); assert G.result is not None
assert h.api.stats()['w1'] == 1; shot(h, 'mate'); h.back(); draw(h)
tap(h, 80, 730); G.think = None; draw(h); sq(h, 'd8', True); sq(h, 'h4', True); assert h.api.stats()['w1'] == 1; h.back(); draw(h)
shot(h, 'mate2')
h.back(); draw(h); assert h.api.screen() == 'home'
tap(h, 120, 625); assert h.api.screen() == 'stats'; shot(h, 'stats')
settle(h); saved = {k: str(v) for k, v in g.store.items()}
h2 = new(saved); assert h2.api.stats()['w1'] == 1 and h2.api.tier_counts(3) == (5, 3) and h2.api.screen() == 'stats'
# saves written by 0.2.1
old = {'puzzles.txt': 'bank=1\nply=2\nmistakes=0\nshown=false\ndone=false\nbanks=' + ';'.join('%d:%d:%s' % (k, 213, ('2' * 200 + '1' * 12 if k == 1 else '').ljust(400, '0')) for k in range(1, 7)),
       'game.txt': 'mode=ai\nlevel=2\nme=1\nmoves=e2e4 e7e5 g1f3 b8c6', 'screen.txt': 'home'}
h3 = new(old); assert h3.api.tier_counts(1) == (212, 200) and len(list(h3.api.G.history.values())) == 4; shot(h3, 'home2'); h3.api.set_screen('tiers'); shot(h3, 'tiers')
# promotion box and two players
h3.L.eval('function(a) local p = a.R.from_fen("7k/P7/8/8/8/8/8/K7 w - - 0 1") a.new("two", 2, 1) a.G.pos = p end')(h3.api); draw(h3)
sq(h3, 'a7'); sq(h3, 'a8'); assert h3.api.ui.modal() is not None; shot(h3, 'promo'); press(h3, 'Knight'); assert h3.api.G.pos.b[91] == 2
# settings: every set and dark mode draw on every screen, and the choice is kept
h6 = new(old); tap(h6, 350, 625); assert h6.api.screen() == 'settings'; shot(h6, 'settings')
for k in range(12):
    x, y = 12 + (k % 3) * 156 + 70, 198 + (k // 3) * 144 + 60
    tap(h6, x, y); settle(h6)
    for dark in (False, True):
        if ('dark=' + str(dark).lower()) not in str(h6.L.globals().store['settings.txt']): tap(h6, 240, 90); settle(h6)
        for scr in ('home', 'play', 'puzzle'): h6.api.set_screen(scr); draw(h6)
        h6.api.set_screen('settings'); draw(h6)
for scr in ('home', 'play'): h6.api.set_screen(scr); shot(h6, 'dark_' + scr)
h6.G.on_leave()
# every picture the app can ask for exists
src = open(os.path.join(B, '..', 'app', 'src', 'pieces.lua')).read()
for k in (6, 7, 11, 13, 16, 17, 18, 19, 20, 21, 22):
    for suffix, chs in ((('d', 'KQRBNPkqrbnp'), ('e', 'KNPknp')) if k == 22 else ()) + (('i', 'KQRBNPkqrbnp'), ('m', 'kqrbnp'), ('h', 'KNPknp'), ('n', 'p')):
        for ch in chs: assert "P.s%d%s.c['%s']" % (k, suffix, ch) in src, (k, suffix, ch)
again = new({k: str(v) for k, v in h6.L.globals().store.items()})
assert 'set=s22' in str(again.L.globals().store['settings.txt']) and 'dark=true' in str(again.L.globals().store['settings.txt'])
h7 = new(old); print('open settings', h7.cost(lambda: h7.tap(350, 633))); a = h7.cost(lambda: h7.tap(238, 298)); b = h7.cost(lambda: h7.tap(240, 98))
print('pick set', a, 'dark toggle', b)
# cost
h4 = new(old); draw(h4); print('open levels', h4.cost(lambda: h4.tap(240, 190))); print('open puzzle', h4.cost(lambda: h4.tap(240, 130))); P4 = h4.api.PZ
m = str(P4.puzzle.moves[P4.ply]); f = P4.me == 'b'
def raw(n):
    a, r = ord(n[0]) - 97, int(n[1]) - 1
    if f: a, r = 7 - a, 7 - r
    h4.tap(12 + a * 57 + 28, 99 + (7 - r) * 57 + 28)
c1 = h4.cost(lambda: raw(m[:2])); c2 = h4.cost(lambda: raw(m[:2])); print('select piece', c1, 'unselect', c2)
h4.api.set_screen('play'); print('open game', h4.cost()); 
def rs(n): h4.tap(12 + (ord(n[0]) - 97) * 57 + 28, 99 + (8 - int(n[1])) * 57 + 28)
c3 = h4.cost(lambda: rs('f1')); c4 = h4.cost(lambda: rs('c4')); print('game select', c3, 'move', c4); h4.api.G.think = None
assert max(c1, c3) <= 150000
# fuzz
random.seed(3); h5 = new(old); seen = set(); worst = 0
for k in range(int(os.environ.get('FUZZ', 5000))):
    r = random.random()
    if r < 0.02: h5.back()
    elif r < 0.04: h5.key(random.choice(['up', 'down', 'left', 'right']))
    else: h5.tap(random.randint(0, 479), random.randint(0, 799))
    if h5.api.G.think is not None and h5.api.G.think.kind == 'move' and random.random() < 0.9:
        h5.api.G.think = None; ms = list(h5.api.R.legal(h5.api.G.pos).values())
        if ms: h5.L.eval('function(a, m) a.play(m) end')(h5.api, random.choice(ms))
    if k % 400 == 399: h5.api.ui.close(); h5.api.set_screen(('stats', 'home', 'list', 'tiers', 'play', 'puzzle')[k // 400 % 6])
    if k % 2 == 0: worst = max(worst, len(draw(h5)))
    seen.add(h5.api.screen())
assert len(seen) == 6, seen
# a host that cannot decode the picture still shows something
harness_fail = Harness(B, fail_images='all'); harness_fail.draw(); assert harness_fail.api.err() is None
print('fuzz ok, screens', sorted(seen), 'max commands', worst)
