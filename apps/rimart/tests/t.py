"""harness checks: composed ships match the PC layers, tap cost, draw counts, random taps, preview"""
import sys,os,random
R=os.environ.get('XT','/home/claude/jdfree3/xteinkstuff'); sys.path[:0]=[R+'/tools','/home/claude/rr3d']
import harness; from harness import Harness
HERE=os.path.dirname(os.path.abspath(__file__)); B=HERE+'/../build'
class Rd:
    def __init__(s,b): s.b=b; s.p=0
    def seek(s,n): s.p=int(n)
    def read_line(s):
        if s.p>=len(s.b): return None
        e=s.b.index('\n',s.p); l=s.b[s.p:e]; s.p=e+1; return l
    def close(s): pass
DATA=open(B+'/data/art.txt').read()
harness.CTX+='''
ctx.package={open_text=function(self,n,o) local r=pyopen(n); return setmetatable({}, {__index=function(_,k) return function(_,...) return pycall(r,k,...) end end}) end}
'''
_o=harness.lua55.LuaRuntime
class H2(Harness):
    def __init__(s,*a):
        old=harness.CTX; super().__init__(*a)
L0=harness.lua55.LuaRuntime
def LR(**k):
    L=L0(**k); g=L.globals(); g.pyopen=lambda n: Rd(DATA); g.pycall=lambda r,k,*a: getattr(r,k)(*a); return L
harness.lua55.LuaRuntime=LR
h=Harness(B); A=h.api; S=A.S
def setm(ms):
    for i in range(1,7): v,m=ms.get(i,(0,1)); S.mods[i]=h.L.table(v,m)
import numpy as np, laycmp
rnd=random.Random(3); bad=0
for n in range(40):
    ms={i:(rnd.randint(1,2),rnd.randint(1,3)) for i in range(1,7) if rnd.random()<.8}
    setm(ms)
    for z,w in(('L',300),('S',190)):
        cv,W,hh=A.SP.ship(z,S.mods); c=np.array([int(cv[k]) for k in range(1,W*hh+1)]).reshape(hh,W)
        bits=((c[:,:,None]>>np.arange(23,-1,-1))&1).reshape(hh,-1)[:,:w]; ref=laycmp.comp(z,ms)>0
        bad+=int((bits!=ref).sum())
print('pixel differences over 40 loadouts:',bad)
O=HERE+'/../'
h.L.execute('ctx.clock.millis=function() return 0 end')
setm({i:(1,2) for i in range(1,7)}); S.sel=3; print('ops',h.render('/tmp/p1.png'))
setm({1:(2,3),2:(2,2),3:(2,3),4:(2,3),5:(2,2),6:(2,3)}); S.sel=1; h.render('/tmp/p2.png')
S.view='combat'; h.render('/tmp/p3.png'); S.view='ship'; h.draw()
print('repeat draw',h.cost()); 
print('mark tap',h.cost(lambda:h.tap(420,310)),h.cost(lambda:h.tap(420,410)),'model tap',h.cost(lambda:h.tap(200,360)),'slot',h.cost(lambda:h.tap(100,100)),
 'combat',h.cost(lambda:h.tap(60,720)),'enemy',h.cost(lambda:h.tap(100,100)),'random',h.cost(lambda:h.tap(240,720)),h.cost(lambda:h.tap(240,720)))
mx=0; pk=0; c0=0
mem=h.L.eval('function() return collectgarbage("count") end')
h.L.execute('collectgarbage()'); print('heap now KB',mem())
for i in range(4000):
    h.tap(rnd.randint(0,479),rnd.randint(0,799)); mx=max(mx,len(h.draw()))
    pk=max(pk,mem())
    if i%10==0: c0=max(c0,h.cost(lambda:h.tap(rnd.choice([200,420]),rnd.randint(295,590))))
    if A.err(): print('ERR',A.err()); break
print('peak with garbage',pk,'worst module tap steps',c0,'fuzz ok, max ops',mx,'heap KB after gc',h.L.eval('(function() collectgarbage() return collectgarbage("count") end)()'))
from PIL import Image
im=Image.new('L',(1480,800),120)
for i in(1,2,3): im.paste(Image.open('/tmp/p%d.png'%i),((i-1)*500,0))
im.save(O+'Rim Art Test 0.1.0 preview.png')
h.L.execute('timers={} collectgarbage()'); print('live heap without the harness timers KB',mem())
import gc
h.L.execute('collectgarbage("stop")'); a=mem(); h.tap(240,720); h.draw(); print('garbage plus data made by one full change KB',mem()-a)
