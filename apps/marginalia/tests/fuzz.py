"""Click fuzzer: random taps, holds and back presses on every screen; fails on any error drawn
on screen. Also reports the largest frame in draw commands. python3 tests/fuzz.py [steps] [seed]"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
steps = int(sys.argv[1]) if len(sys.argv) > 1 else 3000
seed = int(sys.argv[2]) if len(sys.argv) > 2 else 1
rnd = random.Random(seed)
h = Harness(os.path.join(HERE, '..', 'build'))
G = h.G; L = h.L
def long(x, y):
    h._later()
    G.on_input(G.ctx, L.table(type='pointer', phase='down', x=x, y=y))
    G.on_input(G.ctx, L.table(type='pointer', phase='up', gesture='long', x=x, y=y))
def button(rnd):                # any tap area on the page, by its middle
    T = [t for t in h.L.eval('__TEST.api.U.hits()').values() if t.tap]
    if T: t = rnd.choice(T); h.tap(t.x + t.w // 2, t.y + t.h // 2)
maxops, screens, fights, wins, losses = 0, {}, 0, 0, 0
last_fight = None
for i in range(steps):
    ops = h.draw()
    maxops = max(maxops, len(ops))
    for op in ops:
        if op[0] == 'text' and str(op[3]).startswith('ERR'):
            print('ERROR at step', i, op[3]); sys.exit(1)
    S = h.api.S
    screens[S.screen] = screens.get(S.screen, 0) + 1
    F = S.fight
    if F is not None and F != last_fight:
        fights += 1; last_fight = F
    if F is not None and F.over == 'win' and screens.get('_w%d' % fights) is None: wins += 1; screens['_w%d' % fights] = 1
    if F is not None and F.over == 'lose' and screens.get('_l%d' % fights) is None: losses += 1; screens['_l%d' % fights] = 1
    if rnd.random() < 0.3: h.wait(rnd.choice([200, 900, 1600]), draw=False)    # the 1.5 s steps of End Turn
    r = rnd.random()
    # targeted taps on the hand, lanes and end turn make fights progress
    if r < 0.03: h.back()
    elif r < 0.10: long(rnd.randrange(480), rnd.randrange(800))
    elif r < 0.35: h.tap(rnd.choice([60, 180, 300, 420]), rnd.choice([580, 720]))
    elif r < 0.55: h.tap(rnd.choice([80, 240, 400]), rnd.choice([120, 290]))
    elif r < 0.62: h.tap(400, 432)
    elif r < 0.66: h.tap(150, 484)
    elif r < 0.76: button(rnd)
    else: h.tap(rnd.randrange(480), rnd.randrange(800))
print('steps %d max draw commands %d fights %d wins %d losses %d' % (steps, maxops, fights, wins, losses))
print('screens', {k: v for k, v in screens.items() if not k.startswith('_')})
