"""0.2.4 checks: the Redraft pick screen (it had no screen before and stopped the game) and a spell
card's full view with its engraving.   python3 apps/marginalia/tests/redraft.py OUTDIR"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/redraft'
os.makedirs(out, exist_ok=True)
h = Harness(os.path.join(HERE, '..', 'build'))
bad = []
def shot(name):
    n = h.render(os.path.join(out, name + '.png'))
    err = h.L.eval('tostring(__TEST.api.err())')
    print('%-16s %4d draw commands%s' % (name, n, '' if err == 'nil' else '  ERROR ' + err))
    if err != 'nil': bad.append(name)
h.L.execute('__TEST.api.U.start_fight(6)')
h.L.execute('''
local S=__TEST.api.S; local C=__TEST.api.C; local F=S.fight
F.hero.ink=9
local keys={'strike','parry','candle','lantern','bramble','warren','squire','hart','strike','parry','gild','burrow','drake','old_oak'}
F.discard={} for i,k in ipairs(keys) do F.discard[i]={id=700+i,key=k} end
F.hand={{id=901,key='redraft'},{id=902,key='strike'}}
assert(C.play(F,1,nil) ~= false or F.pending)
''')
ok = h.L.eval('__TEST.api.S.fight.pending and __TEST.api.S.fight.pending.kind')
print('pending', ok)
shot('redraft_p1')
h.tap(400, 612); shot('redraft_p2')            # More
h.tap(60, 200); shot('redraft_sel')             # pick the first card on page 2
h.tap(240, 686); shot('redraft_done')           # Return to hand
n = h.L.eval('#__TEST.api.S.fight.hand')
print('hand now', n, 'pending', h.L.eval('tostring(__TEST.api.S.fight.pending)'))
if n != 2 or h.L.eval('__TEST.api.S.fight.pending') is not None: bad.append('resolve')
for k in ('strike', 'warren', 'lantern'):
    h.L.execute('__TEST.api.S.view={kind="card",card={id=1,key="%s"}}' % k); shot('cardview_' + k)
print('all ok' if not bad else 'FAILED ' + ', '.join(bad))
