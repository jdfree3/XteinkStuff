"""Render the main screens to PNG and report draw counts: python3 apps/marginalia/tests/shots.py OUTDIR"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/mshots'
os.makedirs(out, exist_ok=True)
h = Harness(os.path.join(HERE, '..', 'build'))
S = h.api.S; U = h.api.U
def shot(name):
    n = h.render(os.path.join(out, name + '.png'))
    print('%-14s %4d draw commands' % (name, n))
    return n
shot('title')
h.tap(240, 576); shot('encounters')
h.tap(240, 120)                                   # encounter 1
F = S.fight
shot('combat')
h.tap(60, 580); shot('combat_sel')                # select first card
for i in range(1, len(F.hand) + 1):
    d = h.api.D.CARDS[F.hand[i].key]
    if d.type == 'ally': 
        S.sel = i; break
shot('combat_ally')
h.L.execute('__TEST.api.S.view = { kind = "card", card = __TEST.api.S.fight.hand[1] }'); shot('cardview')
h.L.execute('__TEST.api.S.view = nil')
# play out a few turns with the bot moves, to show allies, previews and the views
C = h.api.C
L = h.L
L.execute('''
local S=__TEST.api.S; local C=__TEST.api.C; local D=__TEST.api.D
local F=S.fight
for t=1,2 do
  for i=#F.hand,1,-1 do
    local ok=C.playable(F,i)
    if ok then
      local d=D.CARDS[F.hand[i].key]
      local lane=nil
      if d.type=='ally' then for l=1,3 do if not F.allies[l] then lane=l break end end
      elseif d.target=='foe' then for l=1,3 do if F.foes[l] then lane=l break end end
      elseif d.target=='ally' then for l=1,3 do if F.allies[l] then lane=l break end end end
      if d.target=='none' or lane then C.play(F,i,lane) end
      if F.pending then C.resolve(F) end
    end
  end
  if t==1 then C.end_turn(F) end
end
''')
shot('combat_t2')
L.execute('''local S=__TEST.api.S; local F=S.fight; for l=1,3 do if F.allies[l] then S.view={kind="ally",lane=l} break end end''')
shot('allyview')
L.execute('''local S=__TEST.api.S; local F=S.fight; for l=1,3 do if F.foes[l] then S.view={kind="foe",lane=l} break end end''')
shot('foeview')
L.execute('__TEST.api.S.view={kind="menu"}'); shot('menu')
L.execute('__TEST.api.S.view=nil')
L.execute('''local F=__TEST.api.S.fight; F.pending={kind="proofread",cards={F.hand[1],F.hand[2],F.hand[3]},marked={[2]=true},after=1}''')
shot('proofread')
L.execute('''local F=__TEST.api.S.fight; F.pending=nil; F.over="win"''')
shot('result')
L.execute('''__TEST.api.S.screen="test"'''); shot('test')
