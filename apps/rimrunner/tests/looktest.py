"""Lua steps for a tap in the captain creator over 400 random looks: python3 looktest.py"""
import sys,os,random; 
from t import *
S=api.S; G=L.globals(); random.seed(2)
L.execute('COST=0 function hook_on() COST=0 debug.sethook(function() COST=COST+100 end,"",100) end function hook_off() debug.sethook() return COST end')
api.build(7); S.screen='creator'; draw(); w=[]
for i in range(400):
    v=dict(face=random.randint(1,6),hair=random.randint(1,16),beard=random.randint(1,11),coat=random.randint(1,11),prop=random.randint(1,16),eyes=1,mouth=1)
    for k,x in v.items(): S.cap.look[k]=x
    draw(); G.hook_on(); G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=200,y=330)); G.on_draw(G.ctx,G.gg); w.append((int(G.hook_off()),tuple(v.values())))
w.sort(); print('median',w[200][0],'worst',w[-4:])
