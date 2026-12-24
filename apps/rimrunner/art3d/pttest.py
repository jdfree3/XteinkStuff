import sys,people as P,numpy as np,cv2,time
S=[(1,1,b,1,1,1,1) for b in(2,3,4,5,6)]+[(5,5,6,4,1,2,1),(3,1,6,2,1,2,1),(1,1,1,4,3,1,1),(4,2,1,1,3,2,1),(1,1,1,1,1,1,2),(1,1,1,1,1,1,3)]
if len(sys.argv)>1: S=[S[int(i)] for i in sys.argv[1].split(',')]
o=[]
for l in S:
    t=time.time(); d=P.shots(P.look(l),'pq',(140,88)); a=cv2.resize(P.ink_face(d[140],grey=True),(420,420),interpolation=0); b=cv2.resize(P.ink_face(d[88],grey=True),(176,176),interpolation=0); b=np.pad(b,((244,0),(0,0)),constant_values=128); o.append(np.pad(np.hstack([a,b]),3,constant_values=128)); print(l,round(time.time()-t,1),flush=True)
while len(o)%3 and len(o)>3: o.append(o[0]*0)
cv2.imwrite('/tmp/q.png',np.vstack([np.hstack(o[i:i+3]) for i in range(0,len(o),3)]))
