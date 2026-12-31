"""the rendered art must survive a reader that refuses some calls, and say why when it cannot"""
import t
from t import *
S=api.S; R=api.R; A=api.A
api.build(7); S.hired=L.table(1,2); S.starter=1; S.mods=None; R.start(S); S.started=True
def go(ref):
    t.REFUSE.clear(); t.REFUSE.update(ref); A.SP._reset(); api.PG._reset(); out=[]
    for sc in('home','port','status','cantina','home'): S.screen=sc; S.note=None; o=draw(); out.append(sum(1 for x in o if x[0]=='image'))
    print(sorted(ref) or 'nothing','| images',out,'| way',A.SP.way,'| off',A.SP.off,'| why',A.SP.why)
    if A.SP.why: render('/tmp/shots/refuse.png',draw())
for ref in((),('opts',),('seek',),('seek','opts'),('open',),('open','text')): go(ref)
d=L.globals().pydecode; L.globals().pydecode=lambda b: None; go(()); L.globals().pydecode=d
