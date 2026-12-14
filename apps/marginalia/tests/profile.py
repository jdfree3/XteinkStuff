"""Frame cost profile: plays whole runs with random input like runfuzz and times what each frame
and each input does in the PC harness (Lua time). Device time is several times the PC time; the
point is to find which work is big and how often it happens.
python3 apps/marginalia/tests/profile.py [steps] [seed]"""
import sys, os, random, time
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
steps = int(sys.argv[1]) if len(sys.argv) > 1 else 1500
seed = int(sys.argv[2]) if len(sys.argv) > 2 else 1
rnd = random.Random(seed)
h = Harness(os.path.join(HERE, '..', 'build'))
G, L = h.G, h.L
L.globals().pyclock = time.perf_counter
L.execute(r'''
PROF = { pic = 0, pic_t = 0, strip = 0, strip_t = 0, layer = 0, layer_t = 0, save = 0, save_t = 0, save_b = 0, ser_max = 0 }
local A = __TEST.api.A; local L = __TEST.api.L; local RU = __TEST.api.RU
local four = A.four_tone_bmp
A.four_tone_bmp = function(n) local t = pyclock(); local r = four(n); PROF.pic = PROF.pic + 1; PROF.pic_t = PROF.pic_t + pyclock() - t; return r end
local get = A.get
A.get = function(n)
  local t = pyclock(); local r = get(n)
  if n:sub(1, 2) == 'S|' and pyclock() - t > 0.0005 then PROF.strip = PROF.strip + 1; PROF.strip_t = PROF.strip_t + pyclock() - t end
  return r
end
local comp = L.compose
L.compose = function() local t = pyclock(); local r = comp(); PROF.layer = PROF.layer + 1; PROF.layer_t = PROF.layer_t + pyclock() - t; return r end
local save = RU.save
RU.save = function()
  local t = pyclock(); save(); PROF.save = PROF.save + 1; PROF.save_t = PROF.save_t + pyclock() - t
  local s = store and store.run
  if type(s) == 'string' then PROF.save_b = PROF.save_b + #s; if #s > PROF.ser_max then PROF.ser_max = #s end end
end
__TEST.api.RU.new_run()
''')
P = lambda k: L.eval('PROF.' + k)
frames, inputs = [], []
def timed_input(ev):
    t = time.perf_counter(); G.on_input(G.ctx, L.table(**ev)); inputs.append(time.perf_counter() - t)
def tap(x, y):
    timed_input(dict(type='pointer', phase='down', x=x, y=y)); timed_input(dict(type='pointer', phase='up', gesture='tap', x=x, y=y))
worst = []
for i in range(steps):
    snap = {k: P(k) for k in ('pic', 'strip', 'layer')}
    t = time.perf_counter(); h.draw(); dt = time.perf_counter() - t
    frames.append(dt)
    scr = L.eval('__TEST.api.S.screen == "run" and __TEST.api.S.run and (__TEST.api.S.run.phase .. (__TEST.api.S.rv and ("/" .. __TEST.api.S.rv.kind) or "")) or __TEST.api.S.screen')
    worst.append((dt, scr, P('pic') - snap['pic'], P('strip') - snap['strip'], P('layer') - snap['layer']))
    ph = L.eval('__TEST.api.S.screen == "run" and __TEST.api.S.run and __TEST.api.S.run.phase or __TEST.api.S.screen')
    if ph in ('dead', 'won'): L.execute('__TEST.api.RU.new_run()'); continue
    if ph == 'cleared': tap(240, 668); continue
    if ph == 'title': tap(256, 445); continue
    if ph in ('encounters', 'test', 'gallery', 'settings'): h.back(); continue
    if ph == 'map':
        xy = L.eval('''(function() local X = __TEST.api.S.run; local ids = {}
            for id in pairs(__TEST.api.Run.reachable(X)) do ids[#ids+1] = id end
            if #ids == 0 then return nil end
            local id = ids[%d %% #ids + 1]
            if id == 'boss' then return '240,110' end
            local x, y = __TEST.api.RU.node_screen(id); if x then return math.floor(x) .. ',' .. math.floor(y) end end)()''' % rnd.randrange(100))
        if xy: x, y = map(int, xy.split(',')); tap(x, y); h.draw(); tap(x, y); continue
    if rnd.random() < 0.3: h.run_timers(1)
    r = rnd.random()
    if r < 0.3: tap(rnd.choice([60, 180, 300, 420]), rnd.choice([580, 720]))
    elif r < 0.45: tap(rnd.choice([80, 240, 400]), rnd.choice([120, 290]))
    elif r < 0.55: tap(400, 432)
    elif r < 0.75: tap(rnd.choice([95, 240, 355, 397, 400]), rnd.choice([195, 290, 362, 715, 740, 757]))
    else: tap(rnd.randrange(480), rnd.randrange(800))
ms = lambda v: v * 1000
frames.sort(); inputs.sort()
print('frames %d: median %.1f ms, 90%% %.1f, 99%% %.1f, max %.1f' % (len(frames), ms(frames[len(frames)//2]), ms(frames[int(len(frames)*.9)]), ms(frames[int(len(frames)*.99)]), ms(frames[-1])))
print('inputs %d: median %.1f ms, 90%% %.1f, max %.1f' % (len(inputs), ms(inputs[len(inputs)//2]), ms(inputs[int(len(inputs)*.9)]), ms(inputs[-1])))
print('pictures read %d (%.1f ms each), strips built %d (%.1f ms each), layers %d (%.1f ms each)' % (
    P('pic'), ms(P('pic_t') / max(1, P('pic'))), P('strip'), ms(P('strip_t') / max(1, P('strip'))), P('layer'), ms(P('layer_t') / max(1, P('layer')))))
print('saves %d (%.1f ms each), average %d bytes, largest %d bytes' % (P('save'), ms(P('save_t') / max(1, P('save'))), P('save_b') // max(1, P('save')), P('ser_max')))
worst.sort(reverse=True)
for w in worst[:12]: print('  %.1f ms  %-16s pictures %d strips %d layer %d' % (ms(w[0]), w[1], w[2], w[3], w[4]))
