from t import *
S=api.S; R=api.R; ST=api.ST
import collections
seen=collections.Counter(); scenes=0; titles=collections.Counter(); samples=[]
for sd in range(1,40):
    api.build(sd); S.hired=L.table(1,2) if sd%3 else L.table(3); S.starter=1+sd%3; S.mods=None; R.start(S); S.started=True
    S.cargo[1+sd%12]=4
    if sd%4==0: R.hurt(S)
    if sd%5==0: R.rel_add(S,S.hired[1],0,4)
    if sd%7==0: R.rel_add(S,S.hired[1],0,-4)
    if sd%2==0: R.pq(S,S.hired[1]).s=1+sd%3
    for day in range(1,40,3):
        S.day=day
        for kind,a,b,c in (('vignette',1,2,day),('vignette',2,3,day+1),('depart',S.loc,S.map.sys[S.loc].adj[1],day),('place',1+day%len(S.map.sys),0,0)):
            st=L.table(kind=kind,a=a,b=b,c=c,jumps=2,lane=['plain','patrol','raider'][day%3],page=1,ret='port')
            o=ST.make(S,st); scenes+=1; titles[o.title]+=1
            ps=[o.paras[i] for i in range(1,len(o.paras)+1)]
            for p in ps: seen[p]+=1
            if len(samples)<4 and kind=='vignette' and sd in (5,6,8): samples.append((o.title,ps))
print('scenes',scenes,'distinct paragraphs',len(seen),'titles',len(titles))
for t,ps in samples[:3]:
    print('==',t); [print(' ',p) for p in ps]
bad=[p for p in seen if '{' in p or ' - ' in p]
print('unfilled tokens',bad[:5])
