import random
from t import *
S=api.S; R=api.R; C=api.C
def cen(r): return (int(r[1])+int(r[3])//2, int(r[2])+int(r[4])//2)
def tr(r): tap(*cen(r))
def start(seed):
    api.build(seed); S.hired=L.table(*([2,5][:seed%3])); S.starter=1+seed%3; R.start(S); S.started=True; S.screen='port'
def snap():
    cg=[S.cargo[g] or 0 for g in range(1,13)]
    kn=sorted(i for i in range(1,17) if S.map.known[i])
    return (S.fl.pos if S.fl else -1, S.day,S.cr,S.owed,S.rn,S.arr,S.loc,S.fuel,S.hull,tuple(cg),tuple(kn),S.over,S.morale,S.rested,S.stn.helm,S.stn.engine,tuple(sorted(i for i in range(1,7) if S.gone[i])),tuple(S.hired[i] for i in range(1,len(S.hired)+1)),S.screen,(S.story.kind,S.story.page,S.story.ret) if S.story else None,tuple(sorted(i for i in range(1,17) if S.visited[i])),S.trips,S.epday,len(S.map.sys),tuple(sorted(k for k in S.seen)) if S.seen else (),(S.ep.id,S.ep.stage) if S.ep else None,tuple(sorted((k,v.s,v.d) for k,v in S.pq.items())) if S.pq else (),tuple(sorted(k for k in S.rum)) if S.rum else (),tuple(sorted((k,v.w,v.tired,v.hurt,v.hd) for k,v in S.cond.items())) if S.cond else (),tuple(sorted((k,v) for k,v in S.rel.items() if v)) if S.rel else (),S.burnwk)
VIS={}
def play(seed, reload, steps=220):
    random.seed(seed)
    start(seed)
    mx=0
    for k in range(steps):
        sc=S.screen
        VIS[sc]=VIS.get(sc,0)+1
        if sc=='port':
            r=random.random()
            P=C.PORT[api.SH()]
            if r<0.3: tr(P.market)
            elif r<0.4: tr(P.dock)
            elif r<0.5: tr(P.cantina)
            elif r<0.6: tr(P.crew)
            else: tr(P.fly)
        elif sc=='market':
            row=random.randint(0,7)
            M=C.MKT[api.SH()]; tap(M.lx+100,128+row*44+10)
            tr(random.choice([M.buy[1],M.buy[2],M.buy[3],M.sell[1],M.sell[2],M.sell[3]]))
            if random.random()<0.3: tr(M.hag); tap(240,400)
            if random.random()<0.5: tr(M.back)
        elif sc=='dock':
            D=C.DOCK[api.SH()]; tr(random.choice([D.f10,D.fill,D.r1,D.rall]))
            if random.random()<0.5: tr(C.bar(api.SH(),'single').main)
        elif sc=='fly':
            m=S.map; loc=m.sys[S.loc]
            nbs=list(loc.adj.values()); nb=random.choice(nbs); p=m.sys[nb]
            draw(); tap(*[int(v) for v in L.eval('function(m,i) return __TEST.api.A.map_pt(m,i,22,96) end')(m,nb)]); PB=C.bar(api.SH(),'pair'); tr(PB.main)
            if S.screen=='fly': tr(PB.back)
        elif sc=='event':
            ch=list(R.choices(S,S.ev.ev).values()); i=random.randint(0,len(ch)-1)
            if S.ev.stage=='choose': tap(240,354+i*92+30)
            else: tap(240,756)
            if S.screen=='event' and S.ev.stage=='choose': pass
        elif sc=='status': tap(240,756)
        elif sc=='crew':
            for _ in range(random.randint(1,4)):
                tap(random.randint(20,460),random.randint(130,540))
            PB=C.bar(api.SH(),'triple')
            if random.random()<0.2: tr(PB.aux)
            tr(PB.main if random.random()<0.3 else PB.back)
        elif sc=='look':
            for _ in range(random.randint(1,4)): tap(random.randint(20,460),random.randint(260,456))
            PB=C.bar(api.SH(),'pair')
            if random.random()<0.3: tr(PB.main)
            tr(PB.back)
        elif sc=='cantina':
            TB=C.bar(api.SH(),'triple'); tap(240,random.choice([150,350])); tr(TB.main); tr(TB.aux)
            if random.random()<0.5: tr(TB.back)
        elif sc=='episode':
            if S.ep.stage=='choose':
                if random.random()<0.15: tap(240,756)
                else: tap(240,436+random.randint(0,2)*92+40)
            else: tap(240,756)
        elif sc=='combat':
            if random.random()<0.4: tap(240,756)
            else: draw(); tap(40+random.randint(0,2)*154,490+random.randint(0,3)*64); tap(240,756)
        elif sc=='flight': tap(240,756)
        elif sc=='story': tap(240,756)
        elif sc=='ledger': break
        o=draw(); mx=max(mx,len(o))
        for op in o:
            if op[0]=='text' and isinstance(op[3],str) and 'ERR' in op[3]: raise Exception(op[3])
        if reload and (S.screen in ('port','flight','story') or (S.screen=='event' and S.ev.stage=='choose') or (S.screen=='episode' and S.ep.stage=='choose')):
            sv=snap(); api.save(); api.load(); 
            assert snap()==sv,(k,snap(),sv)
    return snap(), mx
VIS={}
bad=0; mxx=0
for seed in range(1,41):
    a,m1=play(seed,False); b,m2=play(seed,True)
    mxx=max(mxx,m1,m2)
    if a!=b: bad+=1; print('MISMATCH',seed,a,b)
print('mismatches',bad,'max cmds',mxx,'episode steps',VIS.get('episode',0),'combat steps',VIS.get('combat',0))
