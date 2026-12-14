"""0.2.2: the art must survive a reader that leaks, reads that fail, and no data at all, and every boss
must draw with only the 1 bit sprites (0.2.1 stopped on the Gryphon). python3 apps/marginalia/tests/artfail.py OUTDIR"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/artfail'
os.makedirs(out, exist_ok=True)
BUILD = os.path.join(HERE, '..', 'build')
bad = []
def shot(h, name):
    n = h.render(os.path.join(out, name + '.png'))
    err = h.L.eval('tostring(__TEST.api.err())')
    print('%-22s %4d draw commands, art %s, opens %d%s' % (name, n, h.L.eval('__TEST.api.A.status'), h.opens, '' if err == 'nil' else '  ERROR ' + err))
    if err != 'nil': bad.append(name)

# 1. a package that allows only 2 opens: one reused reader must be enough for a whole fight and more
h = Harness(BUILD); h.max_opens = 2
h.L.execute('__TEST.api.RU.new_run()')
for i in range(1, 6):
    h.L.execute('__TEST.api.U.start_fight(%d)' % i); h.L.execute('__TEST.api.S.view = nil'); shot(h, 'fewopens_fight%d' % i)
h.L.execute('__TEST.api.S.view = { kind = "foe", lane = 2 }'); shot(h, 'fewopens_view')
if h.L.eval('__TEST.api.A.status') != 'ok': bad.append('art switched off with a reused reader')

# 2. reads start failing in the middle of a fight: fall back to sprites, then recover
h = Harness(BUILD)
h.L.execute('__TEST.api.U.start_fight(6)'); shot(h, 'before')
h.read_fail = True
h.L.execute('local F = __TEST.api.S.fight; F.hand = {{id=1,key="hart"},{id=2,key="strike"}}; F.hero.ink = 9')
h.L.execute('__TEST.api.C.play(__TEST.api.S.fight, 1, 2)')        # a new ally: its picture cannot be read
for k in range(3): shot(h, 'failing%d' % k)
h.read_fail = False
for k in range(45): h.draw()
shot(h, 'recovered')
print('fails', h.L.eval('__TEST.api.A.fails'), 'last error', h.L.eval('__TEST.api.A.err'))

# 3. no picture data at all: every boss, every view, no stop
h = Harness(BUILD); h.data = {}
for i in (1, 2, 3):
    h.L.execute('__TEST.api.U.start_fight(%d)' % i); shot(h, 'nodata_bossview%d' % i)
    h.L.execute('__TEST.api.S.view = nil'); shot(h, 'nodata_boss%d' % i)
h.L.execute('__TEST.api.S.view = { kind = "hero" }'); shot(h, 'nodata_hero')
h.L.execute('__TEST.api.RU.new_run()'); shot(h, 'nodata_map')
print('FAILED: ' + ', '.join(bad) if bad else 'all ok')
sys.exit(1 if bad else 0)
