from t import *
S=api.S; R=api.R; C=api.C
bad=[]; done=0; chains=set()
for sd in range(1,60):
    api.build(sd); S.hired=L.table(1,2); S.starter=1; S.mods=None; R.start(S); S.started=True; S.screen='port'
    S.cr=2000; S.day=2
    cid=S.hired[1]; cd=S.cands[cid]; chains.add(R.chain(cd)); R.pq_ready(S)
    for step in range(1,4):
        S.day += 5
        ready=[q for _,q in R.pq_ready(S).items() if q.who==cid]
        if not ready: bad.append((sd,'not ready',step)); break
        q=ready[0]
        S.epday=S.day; S.ep=L.table(id=q.id,stage='choose',who=cid,page=1); S.screen='episode'
        ops=draw()
        if any('ERR' in str(o[3]) for o in ops if o[0]=='text'): bad.append((sd,'draw',q.id)); break
        # page turn and reload mid quest
        tap(240,300); api.save(); api.build(999); api.load()
        if S.screen!='episode' or S.ep.who!=cid: bad.append((sd,'reload')); break
        # pick the no roll choice if any, else retry until success
        e=R.ep_by_id(q.id)
        ci=[i for i in range(1,4) if not e.ch[i].stat]
        if ci:
            draw(); tap(240,436+(ci[0]-1)*92+40)
        else:
            for t in range(40):
                S.rn=t; S.ep=L.table(id=q.id,stage='choose',who=cid,page=1); S.pq[cid].d=S.day-5
                draw(); tap(240,436+40)
                if R.pq(S,cid).s==step: break
        if R.pq(S,cid).s!=step: bad.append((sd,'no advance',q.id,R.pq(S,cid).s)); break
        draw(); tap(240,756)
    if R.pq(S,cid).s==3:
        done+=1
        api.save(); api.build(999); api.load()
        if not S.cands[cid].pqdone: bad.append((sd,'pqdone lost'))
print('quests done',done,'chains',sorted(chains),'bad',bad[:5])
# rumors
ok=0; found=0
for sd in range(1,60):
    api.build(sd); S.hired=L.table(); S.starter=1; S.mods=None; R.start(S); S.started=True; S.screen='cantina'
    S.cr=500; draw()
    TB=C.bar(api.SH(),'triple'); x=TB.aux[1]+10; y=TB.aux[2]+10; tap(x,y); draw()
    rum=[i for i in range(1,len(S.map.sys)+1) if S.rum and S.rum[i]]
    if rum:
        ok+=1
        i=rum[0]; S.screen='fly'; p=S.map.sys[i]; tap(22+p.x,96+p.y)
        if S.dest!=i: print('select fail',sd); continue
        ops=draw()
        if any('ERR' in str(o[3]) for o in ops if o[0]=='text'): print('err',sd)
        for d in range(8):
            BR=C.bar(api.SH(),'pair'); tap(BR.main[1]+10,BR.main[2]+10)
            if S.map.known[i]: found+=1; break
            S.day+=1
        api.save(); api.build(999); api.load()
print('rumor rounds with a system',ok,'found by scan',found)
