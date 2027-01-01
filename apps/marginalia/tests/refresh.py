"""A rough reader: one frame at a time, each busy for a while, and redraws asked for while it is busy are lost (Josh,
Dec 31 2026: some taps did not refresh the screen). Compares the page on the panel with the page the game is on, and
counts taps that act on a page nobody saw. python3 apps/marginalia/tests/refresh.py [other build folder]"""
import os, random, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
B = sys.argv[1] if len(sys.argv) > 1 else os.path.join(H_, '..', 'build')
STATE = '''(function() local A = __TEST.api; local S = A.S; local X, F = S.run, S.fight
  local t = { S.screen, tostring(S.sel), tostring(S.vsel), tostring(S.psel), S.view and S.view.kind or '', S.rv and S.rv.kind or '', tostring(S.pick_hero), tostring(S.pick_ink), tostring(S.rsel), tostring(S.msel), tostring(S.endpage), tostring(S.gpage), tostring(S.encpage) }
  if S.lib then for k, v in pairs({ page = 1, n = 1, card = 1, foe = 1, ink = 1, sel = 1, up = 1, colo = 1 }) do t[#t + 1] = k .. tostring(S.lib[k]) end table.sort(t) end
  if X and S.screen == 'run' then t[#t + 1] = X.phase .. X.floor .. ',' .. X.hp .. ',' .. (X.leaf or 0) .. ',' .. #X.deck .. (X.event and X.event.stage or '') end
  if F and (S.screen == 'combat' or S.screen == 'run') then t[#t + 1] = 'f' .. #F.hand .. ',' .. F.hero.hp .. ',' .. F.hero.ink .. ',' .. (F.turn or 0) .. ',' .. (F.res and (F.res.n or 0) .. tostring(F.res.summary ~= nil) or '') .. (F.pending and F.pending.kind or '') end
  return table.concat(t, '/') end)()'''

class Reader:
    def __init__(s, busy, lose):
        s.h = Harness(B); s.now = 1000; s.busy, s.lose = busy, lose; s.until = 0; s.want = True; s.tm = []; s.panel = None; s.frames = s.lost = 0
        g = s.h.L.globals(); g.pynow = lambda: s.now; g.pyinv = s.inv; g.pyafter = s.after
        s.h.L.execute('ctx.clock.millis = function() return pynow() end ctx.invalidate = function() pyinv() end ctx.after = function(self, ms, fn) return pyafter(ms, fn) end')
    def state(s): return s.h.L.eval(STATE)
    def inv(s):
        if s.now < s.until and s.lose: s.lost += 1
        else: s.want = True
    def after(s, ms, fn): s.k = getattr(s, "k", 0) + 1; s.tm.append((s.now + ms, s.k, fn)); return True
    def step(s, ms):
        to = s.now + ms
        while s.now < to:
            s.now += 10
            due = sorted((t for t in s.tm if t[0] <= s.now), key=lambda t: t[:2])[:1]
            for t in due: s.tm.remove(t); t[2]()
            if s.want and s.now >= s.until:
                s.want = False; s.h.draw(); s.panel = s.state(); s.frames += 1; s.until = s.now + s.busy
    def ev(s, **k): return s.h.G.on_input(s.h.G.ctx, s.h.L.table(**k))

def play(busy, lose, n, seed):
    r = random.Random(seed); R = Reader(busy, lose); R.step(1500); blind = stale = acted = 0; A = '__TEST.api.'
    for i in range(n):
        if i % 60 == 0:                          # into a fight, a run or the Library now and then
            R.h.L.execute('local A = __TEST.api; local S = A.S; S.view, S.rv, S.lib = nil, nil, nil; if %d == 0 then A.U.start_fight(%d) elseif %d == 1 then A.RU.new_run("thistle", "gilt"); S.run.phase = "map" else S.screen = "title" end' % (i // 60 % 3, r.randint(1, 9), i // 60 % 3)); R.want = True; R.step(2500)
        x, y = (r.choice([60, 180, 300, 420]), r.choice([580, 720])) if r.random() < .5 else (r.randint(5, 475), r.randint(5, 795))
        R.ev(type='pointer', phase='down', x=x, y=y); R.step(r.choice([30, 60, 90]))
        seen, was = R.panel, R.state(); R.ev(type='pointer', phase='up', gesture='tap', x=x, y=y)
        if R.state() != was: acted += 1; blind += seen != was
        R.step(r.choice([60, 200, 500, 1100]))
        if i % 8 == 7: R.step(busy + 600); stale += R.panel != R.state() and not R.want
        if R.h.L.eval('tostring(' + A + 'err())') != 'nil': print(R.h.L.eval('tostring(' + A + 'err())')); return 1, 1
    print('busy %4d ms, requests lost %-5s: %d taps, %d did something, %d on a page not seen, %d times an old page stayed up, %d requests lost, %d frames' % (busy, lose, n, acted, blind, stale, R.lost, R.frames)); return blind, stale

bad = 0
for busy in (250, 600, 1000):
    for lose in (False, True): b, s = play(busy, lose, 360, 5); bad += b + s
print('all ok' if not bad else 'problems %d' % bad); sys.exit(bool(bad))
