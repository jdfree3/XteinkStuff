"""Headless engine test: a simple bot plays many fights with random practice decks.
python3 tests/enginebot.py [fights]"""
import sys, os
import sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'tools'))
from lua32 import lua55
HERE=os.path.dirname(os.path.abspath(__file__))
L=lua55.LuaRuntime(unpack_returned_tuples=True)
L.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE)
N=int(sys.argv[1]) if len(sys.argv)>1 else 300
BOT=open(os.path.join(HERE,'bot.lua')).read()
res=L.execute(BOT+r'''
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
    bot_turn(S)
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
