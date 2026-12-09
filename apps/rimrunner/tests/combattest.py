import random
from t import *
S=api.S; R=api.R
def run(seed, hires, starter, kind, acts, save):
    api.kit.close(); api.build(seed)
    S.hired=L.table(*hires) if hires else L.table()
    S.starter=starter
    R.start(S); S.started=True
    S.cr=400
    if kind=='patrol': S.cargo[11]=3; S.cargo[1]=2
    ev=R.make_event(S,kind,1,5)
    S.fl=L.eval("{from=1,to=2,dep=1,jumps=1,pos=50,risk=3,cost=5,lane='plain'}")
    S.ev=L.eval("{stage='choose'}"); S.ev.ev=ev
    S.screen='event'
    back(); back()
    ch=R.choices(S,ev)
    idx=[i for i in range(1,len(ch)+1) if ch[i].key=='fight'][0]
    tap(100,354+(idx-1)*92+20)
    assert S.screen=='combat', S.screen
    rnd=random.Random(acts)
    errs=0; n=0
    while S.screen=='combat' and n<400:
        n+=1
        if rnd.random()<0.35: tap(240,756)
        else:
            draw()
            comp = S.cb and S.cb.ordr and len(S.cb.ordr)>12
            col=rnd.randint(0,2); row=rnd.randint(0,4 if comp else 3)
            tap(40+col*154,(480+row*52) if comp else (490+row*64))
        if kind: pass
        k=kc=0
        if rnd.random()<0.5 and save:
            api.save(); api.load()
        for op in draw():
            if op[0]=='text' and isinstance(op[3],str) and 'ERR' in op[3]: errs+=1; print('ERR',op[3])
        assert S.hull>=0
        # dismiss modal
        back()
    return (S.screen,S.cr,S.hull,S.day,S.rn,S.fuel,S.morale), errs, n
def kit_modal():
    try: return L.eval("false")
    except: return False
tot=0; bad=0; res={}
for sd in range(1,60):
    for kind in ('raid','patrol'):
        for st in (1,3):
            hires=(1,2) if sd%2 else None
            a=run(sd*7,hires,st,kind,sd,False)
            b=run(sd*7,hires,st,kind,sd,True)
            tot+=1
            if a[0]!=b[0]: bad+=1; print('MISMATCH',sd,kind,st,a,b)
            if a[1] or b[1]: bad+=1
            res[a[0][0]]=res.get(a[0][0],0)+1
print('runs',tot,'bad',bad,res)
