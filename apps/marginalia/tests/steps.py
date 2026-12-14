"""0.1.6 checks: engravings in every place they are drawn, and the stepped end of turn.

    python3 apps/marginalia/tests/steps.py OUTDIR

Renders the title, combat (skirmish, elite, boss), foe and card views, the device test page and
gallery pages; then plays End Turn one step at a time (firing the ctx:after timers by hand) and
renders each step. Prints draw commands and decoded pictures per frame and fails on any error.
Also checks the fallbacks: a package without seek, and no picture data at all.
"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/steps'
os.makedirs(out, exist_ok=True)
BUILD = os.path.join(HERE, '..', 'build')
h = Harness(BUILD)
S = h.api.S
bad = []


def shot(name, hh=None):
    hh = hh or h
    n = hh.render(os.path.join(out, name + '.png'))
    err = hh.L.eval('tostring(__TEST.api.err())')
    alive = hh.L.eval('require and 0 or 0')
    pics = sum(1 for op in hh.ops if op[0] == 'image')
    print('%-22s %4d draw commands, %d pictures%s' % (name, n, pics, '' if err == 'nil' else '  ERROR ' + err))
    if err != 'nil': bad.append(name)
    if pics > 6: bad.append(name + ' pictures')
    return n


shot('title')
h.L.execute('__TEST.api.U.start_fight(%d)' % 4)            # first elite (Hedge Knight with the Snail Squire)
shot('elite')
h.L.execute('__TEST.api.S.view = { kind = "foe", lane = 2 }'); shot('elite_view')
h.L.execute('__TEST.api.S.view = nil')
h.L.execute('__TEST.api.U.start_fight(1)')                 # Gryphon
h.L.execute('__TEST.api.S.view = nil'); shot('boss')
h.L.execute('__TEST.api.U.start_fight(6)')                 # skirmish: Monkey, Vine and Inkling
F = S.fight
h.L.execute('''
local S=__TEST.api.S; local C=__TEST.api.C; local F=S.fight
F.hero.ink=9
F.hand={{id=901,key='squire'},{id=902,key='bookworm'},{id=903,key='gilt_lion'},{id=904,key='strike'},{id=905,key='parry'}}
C.play(F,1,1); C.play(F,1,3)
for l=1,3 do if F.allies[l] then F.allies[l].wet=false end end
S.sel=1
''')
shot('combat_open_lane')      # Gilt Lion selected: the middle lane prompt splits the ally strips
h.L.execute('__TEST.api.S.sel=nil'); shot('plan_arrows')
h.L.execute('local F=__TEST.api.S.fight; __TEST.api.C.play(F,1,2)'); shot('wet_ally')   # Gilt Lion played: waits
h.L.execute('__TEST.api.S.view={kind="card",card={id=1,key="gilt_lion"}}'); shot('cardview_ally')
h.L.execute('__TEST.api.S.view={kind="foe",lane=1}'); shot('foe_view')
h.L.execute('__TEST.api.S.view=nil')
shot('combat')

# the stepped end of turn
h.tap(400, 432)               # End Turn
k = 0
while True:
    k += 1
    res = h.L.eval('__TEST.api.S.fight.res and (__TEST.api.S.fight.res.act and (__TEST.api.S.fight.res.act[1] .. " " .. __TEST.api.S.fight.res.act[2]) or "-") or nil')
    print('step %d: %s | %s' % (k, res, h.L.eval('__TEST.api.S.fight.log[#__TEST.api.S.fight.log]')))
    shot('step%02d' % k)
    if res is None or k > 12: break
    if h.L.eval('__TEST.api.S.fight.res.summary ~= nil'):
        h.tap(240, 600); continue                 # the summary waits for a tap
    fired = h.run_timers()
    assert fired >= 1, fired          # the step timer, and a redraw timer when a frame waited for reads
print('turn after the steps:', S.fight.turn, 'hand', len(list(S.fight.hand.values())))
shot('after_turn')
h.L.execute('__TEST.api.S.view={kind="lastturn"}'); shot('lastturn')
h.L.execute('__TEST.api.S.view=nil')

# a tap skips the wait; a stale timer does nothing
h.draw(); h.tap(400, 432); h.draw()
n0 = h.L.eval('__TEST.api.S.fight.res and __TEST.api.S.fight.res.n')
h.tap(100, 600); h.draw()
n1 = h.L.eval('__TEST.api.S.fight.res and __TEST.api.S.fight.res.n')
h.run_timers(1)               # the timer armed before the tap: stale
n2 = h.L.eval('__TEST.api.S.fight.res and __TEST.api.S.fight.res.n')
print('tap skip: n', n0, n1, n2)
if n1 is not None and n1 != n0 + 1: bad.append('tap skip')
if n2 != n1: bad.append('stale timer advanced')

# device test and gallery
h.L.execute('__TEST.api.S.screen="test"'); shot('test')
for p in (1, 7, 12, 25, 31, 32, 40, 46):
    h.L.execute('__TEST.api.S.screen="gallery"; __TEST.api.S.gpage=%d' % p); shot('gallery%02d' % p)

# fallback 1: the package cannot seek
h2 = Harness(BUILD); h2.no_seek = True
h2.L.execute('__TEST.api.U.start_fight(6)'); shot('noseek_combat', h2)
print('no seek: status', h2.L.eval("__TEST.api.A.status"), 'seek', h2.L.eval("tostring(__TEST.api.A.seek)"))
# fallback 2: no picture data at all
h3 = Harness(BUILD); h3.data = {}
shot('nodata_title', h3)
h3.L.execute('__TEST.api.U.start_fight(6)'); shot('nodata_combat', h3)
# fallback 3: no ctx:after (taps step the turn)
h4 = Harness(BUILD)
h4.L.execute('ctx.after = nil; __TEST.api.U.start_fight(6)'); h4.draw()
h4.tap(400, 432); h4.draw(); shot('notimer_step1', h4)
h4.tap(240, 600); shot('notimer_step2', h4)
print('no timer', h4.L.eval('__TEST.api.U.no_timer'))

# 0.1.8 settings: manual steps, the delay, saved and loaded
h5 = Harness(BUILD)
h5.draw(); h5.tap(178, 583); shot('settings', h5)              # Settings plaque on the title
assert h5.L.eval('__TEST.api.S.screen') == 'settings'
h5.tap(350, 229); h5.draw()                                     # Tap each step
assert h5.L.eval('__TEST.api.U.cfg.manual') is True
assert 'manual=1' in h5.L.eval('store.settings')
h5.tap(240, 422); shot('settings_3s', h5)                       # 3 s (row 2, column 2)
assert h5.L.eval('__TEST.api.U.cfg.delay') == 3000 and h5.L.eval('__TEST.api.U.cfg.manual') is False
h5.L.execute('ms_seen = {}; ctx.after = function(self, ms, fn) ms_seen[#ms_seen + 1] = ms; timers[#timers + 1] = fn return true end')
h5.L.execute('__TEST.api.U.start_fight(6)'); h5.draw(); h5.tap(400, 432); h5.draw()
seen = [h5.L.eval('ms_seen[%d]' % i) for i in range(1, h5.L.eval('#ms_seen') + 1)]
print('timers armed', seen)                                     # 40 ms ones are redraws after a waiting frame
if 3000 not in seen: bad.append('delay')
h5.L.execute('store.settings = "delay=500\\nmanual=1\\n"; __TEST.api.U.load_settings()')
assert h5.L.eval('__TEST.api.U.cfg.delay') == 500 and h5.L.eval('__TEST.api.U.cfg.manual') is True
h5.tap(240, 600); h5.draw()                                     # a step by tap
n_before = h5.L.eval('#timers')
h5.tap(240, 600); h5.draw()
if h5.L.eval('#timers') != n_before: bad.append('manual armed a timer')
shot('manual_step', h5)
h5.L.execute('local S=__TEST.api.S; S.screen="combat"; S.fight.res=nil; S.view={kind="menu"}'); shot('pause_menu', h5)
print('FAILED: ' + ', '.join(bad) if bad else 'all ok')
sys.exit(1 if bad else 0)
