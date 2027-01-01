"""Boss art screens: python3 apps/marginalia/tests/bosses.py OUTDIR"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/bshots'
os.makedirs(out, exist_ok=True)
h = Harness(os.path.join(HERE, '..', 'build'))
S = h.api.S
def shot(name):
    n = h.render(os.path.join(out, name + '.png'))
    err = h.L.eval('tostring(__TEST.api.err())')
    print('%-20s %4d draw commands%s' % (name, n, '' if err == 'nil' else '  ERROR ' + err)); return n
shot('title')
h.press('Practice'); shot("encounters")
for i, k in enumerate(['gryphon', 'reynard', 'questing_beast']):
    h.L.execute('__TEST.api.U.start_fight(%d)' % (i + 1))
    shot('bossview_' + k)   # the portrait opens the fight
    h.L.execute('__TEST.api.S.view = nil')
    shot('boss_' + k)
    h.L.execute('__TEST.api.S.screen = "encounters"')
h.L.execute('__TEST.api.S.encpage = 3')
shot('encounters3')
