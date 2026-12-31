"""quick sheet of a few whole busts while changing a model or the ink: python3 pttest.py [indices] [reink]
Renders are kept in out/pq.pkl, so "reink" tries new ink rules without rendering."""
import sys,people as P,numpy as np,cv2,pickle
S=[(5,5,6,4,1,2,1),(3,1,6,2,1,2,1),(1,2,1,4,3,1,1),(4,4,4,3,4,2,1),(2,6,5,6,1,1,3),(6,4,1,5,5,3,2),(3,3,2,1,2,1,1),(1,1,3,1,6,1,2)]
S+=[(1+i%6,7+i,1,1+i%6,1,1,1) for i in range(10)]      # 8 to 17: new hair
S+=[(1+i%6,(7,15,1,5,1)[i],7+i,(3,1,2,6,4)[i],1,1,1) for i in range(5)]      # 18 to 22: new beards
S+=[(2+i%5,(15,8,16,1,13)[i],1,7+i,1,1,1) for i in range(5)]      # 23 to 27: new coats
S+=[(1+i%6,(1,7,1,15,7,1,1,14,1,7)[i],(1,1,4,1,1,7,1,1,1,1)[i],(7,1,9,5,2,11,10,4,6,3)[i],7+i,1,1) for i in range(10)]      # 28 to 37: new extras
if 'reink' in sys.argv: P.reset(); P.mats(); D=pickle.load(open('out/pq.pkl','rb'))
else:
    a=[int(i) for i in sys.argv[1].split(',')] if len(sys.argv)>1 else range(len(S)); D=[]
    for i in a: D.append(P.shots(P.look(S[i]),'pq',(140,72))); print(S[i],flush=True)
    pickle.dump(D,open('out/pq.pkl','wb'))
o=[]
for d in D:
    f=[cv2.resize(P.ink_face(d[s]),(s*z,s*z),interpolation=0) for s,z in((140,2),(72,2))]
    r=np.full((280,146),128,np.uint8); y=0
    for q in f[1:]: r[y:y+q.shape[0],:q.shape[1]]=q[:280-y]; y+=q.shape[0]
    o.append(np.pad(np.hstack([f[0],r]),3,constant_values=128))
cv2.imwrite('/tmp/q.png',np.vstack([np.hstack((o+[o[0]*0]*4)[i:i+5]) for i in range(0,len(o),5)]))
