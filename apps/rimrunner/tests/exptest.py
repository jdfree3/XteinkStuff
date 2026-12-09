from t import *
S=api.S; R=api.R
ok=0; fails=[]
for sd in range(1,80):
    api.build(sd); S.hired=L.table(); S.starter=1; S.mods=None; R.start(S); S.started=True; S.screen='port'
    S.day=12; S.cr=500
    n0=len(S.map.sys)
    got=[]
    for eid,ci in (('x_gate',1),('x_settlement',3),('x_cache',1),('r_pilot',3),('r_engineer',2)):
        S.epday=S.day; S.ep=L.table(id=eid,stage='choose'); S.screen='episode'
        S.rn=0
        for tries in range(30):
            S.rn=tries; S.ep=L.table(id=eid,stage='choose'); S.seen[eid]=None
            draw(); 
            if eid=='x_settlement': tap(240,436+0*92+40)
            else: tap(240,436+(ci-1)*92+40)
            if 'ep' in dir(S) and S.ep and S.ep.stage=='done' and any('new system' in str(S.ep.lines[i]) or 'joins' in str(S.ep.lines[i]) for i in range(1,len(S.ep.lines)+1)): break
        tap(240,756); draw()
    n1=len(S.map.sys); h1=len(S.hired)
    names=[S.map.sys[i].name for i in range(1,n1+1)]
    known=sorted(i for i in range(1,n1+1) if S.map.known[i])
    hired=[S.cands[S.hired[i]].first for i in range(1,h1+1)]
    api.save(); api.build(999); api.load()
    n2=len(S.map.sys); names2=[S.map.sys[i].name for i in range(1,n2+1)]
    known2=sorted(i for i in range(1,n2+1) if S.map.known[i])
    hired2=[S.cands[S.hired[i]].first for i in range(1,len(S.hired)+1)]
    if (names,known,hired)!=(names2,known2,hired2): fails.append(sd)
    else: ok+=1
    # every system reachable and a fly screen renders
    S.screen='fly'; S.dest=n2; ops=draw()
    if any('ERR' in str(o[3]) for o in ops if o[0]=='text'): fails.append(('fly',sd))
print('ok',ok,'fails',fails[:5],'last map',n0,'->',n1,'hired',hired)
render('/tmp/shots/expmap.png')
