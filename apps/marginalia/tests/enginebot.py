"""Headless engine test: a simple bot plays many fights with random practice decks.
python3 tests/enginebot.py [fights]"""
import sys, os
from lupa import lua55
HERE=os.path.dirname(os.path.abspath(__file__))
L=lua55.LuaRuntime(unpack_returned_tuples=True)
L.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE)
N=int(sys.argv[1]) if len(sys.argv)>1 else 300
res=L.execute(r'''
local C=require('combat'); local D=require('data'); local R=require('rng')
local N=...
local stats={win=0,lose=0,turns=0,hp=0,byenc={}}
for n=1,N do
  local g=R.new(n*7919)
  local deck={} for _,k in ipairs(D.STARTER) do deck[#deck+1]=k end
  local pool={} for _,k in ipairs(D.POOL) do pool[#pool+1]=k end
  R.shuffle(g,pool) for i=1,6 do deck[#deck+1]=pool[i] end
  local enc=(n-1)%#D.ENCOUNTERS+1
  local S=C.new({deck=deck,foes=D.ENCOUNTERS[enc].foes,seed=n*31+7,kind="skirmish"})
  local guard=0
  while not S.over and guard<60 do
    guard=guard+1
    local acted=true
    while acted and not S.over do
      acted=false
      if S.pending and S.pending.kind=='redraft' then C.resolve(S,nil) elseif S.pending then for k=1,#S.pending.cards do S.pending.marked[k]=(D.CARDS[S.pending.cards[k].key].type=='curse') end C.resolve(S) end
      -- 1 allies into empty lanes facing foes, 2 strikes at the weakest foe, 3 ward if damage is coming
      local best,bi,bl=-1,nil,nil
      local pv=C.preview(S)
      for i=1,#S.hand do
        if C.playable(S,i) then
          local d=D.CARDS[S.hand[i].key]
          local score,lane=-1,nil
          if d.type=='ally' then
            for l=1,3 do if not S.allies[l] and S.foes[l] then lane=l break end end
            if not lane then for l=1,3 do if not S.allies[l] then lane=l break end end end
            if lane then score=50+d.cost end
          elseif d.type=='charm' then score=40
          elseif d.target=='foe' then
            local lo=999 for l=1,3 do local f=S.foes[l] if f and f.hp<lo then lo=f.hp lane=l end end
            score=30
          elseif d.target=='ally' then for l=1,3 do if S.allies[l] then lane=l break end end; if lane then score=20 end
          elseif d.type=='curse' then score=5
          else score=(pv.loss>0) and 35 or 10 end
          if score>best then best,bi,bl=score,i,lane end
        end
      end
      if bi then if C.play(S,bi,bl) then acted=true end end
      if not acted and C.power_ok(S) and C.preview(S).loss>0 then C.power(S) acted=true end
    end
    C.end_turn(S)
  end
  if S.over=='win' then stats.win=stats.win+1 else stats.lose=stats.lose+1 end
  stats.turns=stats.turns+S.turn; stats.hp=stats.hp+(S.hero.max-S.hero.hp)
  local e=stats.byenc[enc] or {w=0,n=0,loss=0}; e.n=e.n+1; e.w=e.w+(S.over=='win' and 1 or 0); e.loss=e.loss+(S.hero.max-S.hero.hp); stats.byenc[enc]=e
end
local out={string.format('fights %d win %d lose %d avg turns %.1f avg hp lost %.1f',N,stats.win,stats.lose,stats.turns/N,stats.hp/N)}
for i,e in pairs(stats.byenc) do out[#out+1]=string.format('  %-26s win %3d/%3d  avg hp lost %.1f',D.ENCOUNTERS[i].name,e.w,e.n,e.loss/e.n) end
return table.concat(out,'\n')
''', N)
print(res)
