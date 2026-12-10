"""A set board with allies, to check allies, previews and the ally view: python3 tests/board.py OUTDIR"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/mshots'
h = Harness(os.path.join(HERE, '..', 'build'))
h.L.execute('''
local S=__TEST.api.S; local C=__TEST.api.C
S.seed=4242
S.deck={'strike','strike','parry','squire','hedgehog','paladin','gild','lantern','warren','hart'}
S.fight=C.new(S.deck,1,4242); S.screen='combat'
local F=S.fight
F.hero.ink=5
F.hand={{id=901,key='squire'},{id=902,key='hedgehog'},{id=903,key='paladin'},{id=904,key='lantern'},{id=905,key='strike'},{id=906,key='gild'}}
C.play(F,1,1)  -- squire left
C.play(F,1,2)  -- hedgehog middle
F.foes[1].intent={k='attack',dmg=5,hits=2}
F.foes[2].intent={k='grow',n=2}
F.hero.ink=4
S.sel=1        -- paladin selected
''')
for n in ['board']: print(n, h.render(os.path.join(out, n + '.png')))
h.L.execute('local S=__TEST.api.S; S.sel=nil; S.view={kind="ally",lane=1}')
print('allyview', h.render(os.path.join(out, 'allyview.png')))
h.L.execute('__TEST.api.S.view=nil')
h.tap(360, 640)   # select a hand card (index 3: lantern after plays -> positions shift)
print('sel', h.render(os.path.join(out, 'board_sel.png')))
print('mem KB', h.L.eval('collectgarbage("count")'))
