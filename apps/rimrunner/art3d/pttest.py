"""quick sheet of a few whole busts while changing a model or the ink: python3 pttest.py [indices] [reink]
Renders are kept in out/pq.pkl, so "reink" tries new ink rules without rendering."""
import sys,people as P,numpy as np,cv2,pickle
S=[(5,5,6,4,1,2,1),(3,1,6,2,1,2,1),(1,2,1,4,3,1,1),(4,4,4,3,4,2,1),(2,6,5,6,1,1,3),(6,4,1,5,5,3,2),(3,3,2,1,2,1,1),(1,1,3,1,6,1,2)]
if 'reink' in sys.argv: P.reset(); P.mats(); D=pickle.load(open('out/pq.pkl','rb'))
else:
    a=[int(i) for i in sys.argv[1].split(',')] if len(sys.argv)>1 else range(len(S)); D=[]
    for i in a: D.append(P.shots(P.look(S[i]),'pq',(140,88,72,54))); print(S[i],flush=True)
    pickle.dump(D,open('out/pq.pkl','wb'))
o=[]
for d in D:
    f=[cv2.resize(P.ink_face(d[s]),(s*z,s*z),interpolation=0) for s,z in((140,3),(88,2),(72,2),(54,2))]
    r=np.full((420,176),128,np.uint8); y=0
    for q in f[1:]: r[y:y+q.shape[0],:q.shape[1]]=q[:420-y]; y+=q.shape[0]
    o.append(np.pad(np.hstack([f[0],r]),3,constant_values=128))
cv2.imwrite('/tmp/q.png',np.vstack([np.hstack((o+[o[0]*0]*3)[i:i+4]) for i in range(0,len(o),4)]))
