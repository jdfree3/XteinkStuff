import people as P, pickle, cv2, numpy as np
from pt import raw
C={'face':(0,6),'hair':(1,6),'beard':(2,6),'coat':(3,6),'prop':(4,6),'eyes':(5,3),'mouth':(6,3)}
out={}
def do(key,l,sizes):
    d=P.shots(P.look(l),'pf',sizes); 
    for s in sizes: out[key,s]=(P.ink_face(d[s]),P.ink_face(d[s],grey=True),raw(d[s],2))
for c,(i,n) in C.items():
    for v in range(1,n+1):
        if v==1 and c in('beard','prop'): continue
        l=[1,1,1,1,1,1,1]; l[i]=v; do((c,v),l,(140,))
    pickle.dump(out,open('out/people.pkl','wb')); print('done',c,flush=True)
for l in [(5,4,1,1,1,3,3),(4,5,1,2,2,2,3),(4,1,1,1,1,1,2),(2,5,1,2,1,2,3),(4,6,1,6,2,2,3),(6,2,4,4,1,1,1),(3,3,6,3,5,2,1),(1,1,2,5,4,3,3)]:
    do(l,l,(140,88,76,72)); pickle.dump(out,open('out/people.pkl','wb'))
print('all',flush=True)
