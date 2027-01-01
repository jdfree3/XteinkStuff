"""Run fuzzer: random taps, holds, back presses and timer firings across whole Volume I runs, with
the save read back now and then. Fails on any error drawn on screen, a frame over 900 draw
commands or more than 6 pictures. python3 apps/marginalia/tests/runfuzz.py [steps] [seed]"""
import sys, os, random
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
steps = int(sys.argv[1]) if len(sys.argv) > 1 else 4000
seed = int(sys.argv[2]) if len(sys.argv) > 2 else 1
rnd = random.Random(seed)
h = Harness(os.path.join(HERE, '..', 'build'))
G, L = h.G, h.L
L.execute('__TEST.api.RU.new_run()')
def long(x, y):
    h._later()
    G.on_input(G.ctx, L.table(type='pointer', phase='down', x=x, y=y))
    G.on_input(G.ctx, L.table(type='pointer', phase='up', gesture='long', x=x, y=y))
def button(rnd):                # any tap area on the page, by its middle
    T = [t for t in h.L.eval('__TEST.api.U.hits()').values() if t.tap]
    if T: t = rnd.choice(T); h.tap(t.x + t.w // 2, t.y + t.h // 2)
maxops = maxpics = 0
phases, runs, clears, deaths, loads = {}, 1, 0, 0, 0
for i in range(steps):
    ops = h.draw()
    maxops = max(maxops, len(ops))
    maxpics = max(maxpics, sum(1 for op in ops if op[0] == 'image'))
    for op in ops:
        if op[0] == 'text' and str(op[3]).startswith('ERR'):
            print('ERROR at step', i, op[3]); sys.exit(1)
    S = h.api.S
    ph = L.eval('__TEST.api.S.screen == "run" and __TEST.api.S.run and __TEST.api.S.run.phase or __TEST.api.S.screen')
    phases[ph] = phases.get(ph, 0) + 1
    if ph in ('dead', 'cleared'):
        if ph == 'dead': deaths += 1
        else: clears += 1
        L.execute('__TEST.api.RU.new_run()'); runs += 1; continue
    if ph == 'title':
        h.tap(256, 445); continue                 # Continue or Begin a Run
    if ph in ('encounters', 'test', 'gallery', 'settings'):
        h.back(); continue
    if ph == 'map' and rnd.random() < 0.5:
        xy = L.eval('''(function() local X = __TEST.api.S.run; local ids = {}
            for id in pairs(__TEST.api.Run.reachable(X)) do ids[#ids+1] = id end
            if #ids == 0 then return nil end
            local id = ids[%d %% #ids + 1]
            if id == 'boss' then return '240,110' end
            local x, y = __TEST.api.RU.node_screen(id); if x then return math.floor(x) .. ',' .. math.floor(y) end end)()''' % rnd.randrange(100))
        if xy:
            x, y = map(int, xy.split(',')); h.tap(x, y); h.draw(); h.tap(x, y); continue
    if i % 250 == 249 and L.eval('store.run') is not None:
        loads += 1
        L.execute('__TEST.api.S.run = nil; assert(__TEST.api.RU.resume(), "resume failed")')
    if rnd.random() < 0.3: h.wait(rnd.choice([200, 900, 1600]), draw=False)
    r = rnd.random()
    if r < 0.03: h.back()
    elif r < 0.08: long(rnd.randrange(480), rnd.randrange(800))
    elif r < 0.30: h.tap(rnd.choice([60, 180, 300, 420]), rnd.choice([110, 140, 240, 580, 720]))
    elif r < 0.45: h.tap(rnd.choice([80, 240, 400]), rnd.choice([120, 290]))
    elif r < 0.55: h.tap(400, 432)
    elif r < 0.80: button(rnd)
    else: h.tap(rnd.randrange(480), rnd.randrange(800))
print('steps %d max draw commands %d max pictures %d runs %d cleared %d died %d resumes %d' % (steps, maxops, maxpics, runs, clears, deaths, loads))
print('pages', phases)
fails, reads = h.L.eval('__TEST.api.L.read_fail'), h.L.eval('__TEST.api.L.reads')
print('pictures read', reads, 'failed', fails, 'readers refused', h.refused_live, 'most readers open', h.live_readers)
if h.refused_live or fails or h.live_readers > 1: print('FAILED art reads'); sys.exit(1)
if maxops > 900 or maxpics > 1: print('FAILED limits'); sys.exit(1)
