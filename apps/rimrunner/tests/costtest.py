"""Lua steps per tap and memory for the screens with rendered art, and the 8 picture limit"""
from t import *
S=api.S; R=api.R; K=api.K; A=api.A
L.execute('COST=0 function hook_on() COST=0 debug.sethook(function() COST=COST+100 end,"",100) end function hook_off() debug.sethook() return COST end')
G=L.globals()
def cost(f):
    G.hook_on(); f(); G.on_draw(G.ctx,G.gg); return int(G.hook_off())
mem=L.eval('function() timers={} collectgarbage() collectgarbage() return collectgarbage("count") end')
def V(*ms):
    for i,(v,m) in enumerate(ms,1): S.mods[i]=L.table(v,m)
api.build(7); S.screen='creator'; draw(); CR=cost(lambda:G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=200,y=330)))
api.build(7); S.hired=L.table(1,2); S.starter=1; S.mods=None; R.start(S); S.started=True
for i in range(1,7): R.mod(S,i)
V(*[(2,3),(2,2),(2,3),(2,3),(2,2),(2,3)])
draw(); print('memory after load',round(mem()))
def go(sc): S.screen=sc; S.note=None; S.pop=None
out={'change a look':CR}
out['open port']=cost(lambda:go('port')); out['port again']=cost(lambda:None)
out['open ship']=cost(lambda:go('status')); out['pick a slot']=cost(lambda:G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=200,y=360)))
out['open cantina']=cost(lambda:go('cantina')); out['pick a drifter']=cost(lambda:G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=200,y=360)))
out['open crew']=cost(lambda:go('crew'))
K.start(S,L.table(kind='raid',diff=8)); out['open fight']=cost(lambda:go('combat')); out['fight tap']=cost(lambda:G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=80,y=500)))
S.cb=None; S.story=L.table(kind='vignette',a=2,b=3,c=4,jumps=2,lane='plain',page=1,ret='port'); S.fl=L.eval("{from=1,to=2,dep=1,jumps=2,pos=50,risk=3,cost=5,lane='plain'}"); out['open story']=cost(lambda:go('story')); out['story again']=cost(lambda:None)
for k,v in out.items(): print('%-16s %7d steps'%(k,v))
print('memory at the end',round(mem()),'art off',A.SP.off,A.SP.why)
# most pictures alive at once over a random walk, and memory after a long session
import random
live=[0,0]
_pd=pydecode
def pd(b):
    t=_pd(b)
    if t is not None:
        live[0]+=1; live[1]=max(live[1],live[0])
        t['release']=lambda *a: live.__setitem__(0,live[0]-1)
    return t
A.SP._reset(); api.PG._reset(); G.pydecode=pd
rnd=random.Random(5); api.build(77); S.hired=L.table(1,2); S.starter=1; S.mods=None; S.cb=None; S.story=None; S.ev=None; S.ep=None; S.fl=None; R.start(S); S.started=True; S.screen='port'; big=0
for i in range(6000):
    G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=rnd.randint(0,479),y=rnd.randint(0,799))); G.on_draw(G.ctx,G.gg)
    if i%50==0: del ops[:]; L.execute('timers={}')
print('most pictures alive',live[1],'memory after 6000 taps',round(mem()),'art off',A.SP.off,A.SP.why,'day',S.day,S.screen)
