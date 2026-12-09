import random
from t import *
S=api.S; R=api.R
random.seed(11)
mx=0; errs=0; screens=set(); ends=0
def inv():
    assert S.cr>=0, ('cr',S.cr)
    assert S.fuel>=0, ('fuel',S.fuel)
    assert S.hull>=1, ('hull',S.hull)
    assert S.owed>=0
    used=0
    for g in range(1,13):
        q=S.cargo[g] or 0
        assert q>=0,('cargo',g,q); used+=q
    assert used<=R.hold_cap(S)+0, ('hold',used,R.hold_cap(S))
for n in range(120):
    api.build(random.randint(1,16777000))
    S.hired=L.table(1,2) if False else L.table(1,3)
    S.starter=random.randint(1,3)
    R.start(S); S.started=True; S.screen='port'
    for k in range(260):
        r=random.random()
        if r<0.03: back()
        elif r<0.05:
            api.save(); sv=L.eval("store['run.txt']"); api.load()
        else:
            # bias taps towards buttons and map
            if random.random()<0.5: tap(random.randint(0,479),random.randint(560,790))
            else: tap(random.randint(0,479),random.randint(90,560))
        if S.screen=='flight' and random.random()<0.5: tap(240,756)
        screens.add(S.screen)
        o=draw(); mx=max(mx,len(o))
        for op in o:
            if op[0]=='text' and isinstance(op[3],str) and ('ERR' in op[3]): errs+=1; print('ERR',op[3]); break
        inv()
        if S.screen=='ledger': ends+=1; break
        if errs>3: raise SystemExit
print('max cmds',mx,'errs',errs,'ends',ends,'screens',sorted(screens))
