import re, random
from t import *
S=api.S;R=api.R
ST=api.ST
bad=re.compile(r"\b(he|she|him|her|his|hers|himself|herself)\b|[-–—]",re.I)
pages={}
n=0
for seed in range(1,150):
    api.build(seed); S.hired=L.table(*random.sample(range(1,7),random.randint(0,3))); S.starter=1+seed%3
    R.start(S); S.started=True
    for i in range(1,len(S.map.sys)+1): S.map.known[i]=True
    P=R.party(S); np=len(P)
    scenes=[('launch',0,0,0),('epilogue',0,0,0)]
    S.over='time'
    for i in range(1,len(S.map.sys)+1): scenes.append(('place',i,0,0))
    for d in range(1,30):
        a,b=ST.pair(S,d); scenes.append(('vignette',a,b,d))
    for e in S.map.edges.values() if hasattr(S.map.edges,'values') else []: pass
    scenes.append(('depart',1,2,3))
    for k,a,b,c in scenes:
        st=L.table(kind=k,a=a,b=b,c=c,jumps=2,lane='patrol')
        sc=ST.make(S,st)
        text=' '.join(sc.paras.values())+' '+sc.title
        n+=1
        m=bad.search(text)
        if m: print('BAD',seed,k,m.group(0),text[max(0,m.start()-40):m.end()+20])
        pages.setdefault(k,[]).append(len(text))
for k,v in pages.items(): print(k,min(v),sum(v)//len(v),max(v))
print(n)
