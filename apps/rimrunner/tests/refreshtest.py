"""A rough reader: one frame at a time, each busy for a while, and redraws asked for while it is busy are
lost. Compares what is on the panel with where the game is, and counts taps that land on unseen screens."""
import random, sys
from t import *
S=api.S; R=api.R; V=api.V
G.on_input=L.eval('RAWINPUT')
now=[0]; L.globals().pynow=lambda: now[0]
L.execute('ctx.clock.millis=function() return math.floor(pynow()) end')
class Host:
    def __init__(s,busy,lose): s.busy=busy; s.lose=lose; s.until=0; s.want=False; s.tm=[]; s.panel=None; s.frames=0; s.lost=0
    def inv(s,*a):
        if now[0]<s.until and s.lose: s.lost+=1; return
        s.want=True
    def after(s,self,ms,fn): s.tm.append((now[0]+ms,fn)); return True
    def step(s,to):
        while now[0]<to:
            now[0]+=5
            due=[x for x in s.tm if x[0]<=now[0]]; s.tm=[x for x in s.tm if x[0]>now[0]]
            for _,f in due: f()
            if s.want and now[0]>=s.until:
                s.want=False; G.on_draw(G.ctx,G.gg); s.panel=where(); s.frames+=1; s.until=now[0]+s.busy
where=lambda: (S.screen, S.pop, S.story.page if S.story else 0)
def play(busy,lose,gap,n=400,seed=3):
    rnd=random.Random(seed); H=Host(busy,lose); L.globals().pyinv=H.inv; L.globals().pyafter=H.after
    L.execute('ctx.invalidate=function(self) pyinv() end ctx.after=function(self,ms,fn) return pyafter(self,ms,fn) end')
    api.PG._reset(); api.build(5); S.hired=L.table(1,2); S.starter=1; S.mods=None; S.cb=None; S.story=None; S.ev=None; S.ep=None; S.fl=None; R.start(S); S.started=True; S.screen='port'
    V.asked=V.drawn=0; H.inv(); H.step(now[0]+2000); blind=stuck=acted=0; ig0=V.ignored
    for i in range(n):
        x,y=rnd.randint(5,475),rnd.randint(70,795)
        G.on_input(G.ctx,L.table(type='pointer',phase='down',x=x,y=y)); H.step(now[0]+60)
        seen=H.panel; was=where(); a0=V.ignored
        G.on_input(G.ctx,L.table(type='pointer',phase='up',gesture='tap',x=x,y=y))
        if V.ignored==a0:
            acted+=1
            if seen!=was: blind+=1
        H.step(now[0]+rnd.choice(gap))
        # give it two seconds now and then: the panel must have caught up
        if i%10==9: H.step(now[0]+2000); stuck+=H.panel!=where()
    print('busy %d ms, lost requests %s: acted %d, ignored %d, blind taps %d, stale after 2 s %d, frames %d'%(busy,lose,acted,V.ignored-ig0,blind,stuck,H.frames)); return blind,stuck
bad=0
for busy in(200,450,800):
    for lose in(False,True): b,s=play(busy,lose,(80,250,600,1200)); bad+=b+s
print('problems',bad)
