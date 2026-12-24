import pickle,ink,cv2,numpy as np
o=pickle.load(open('lay/layers.pkl','rb')); ORD=[2,1,4,3,5,6]
def comp(k,have):
    I,M=o[k,0]; c=np.where(M,I,0).astype(bool)
    for ps in(1,2):
        for s in ORD:
            t=(s,)+have.get(s,(0,1))
            if (k,ps,t) in o: i,m=o[k,ps,t]; c=np.where(m,i,c)
    return c.astype(np.uint8)*255
if __name__=='__main__':
    A={i:(1,2) for i in range(1,7)}; B={1:(2,3),2:(2,2),3:(2,3),4:(2,3),5:(2,2),6:(2,3)}; C={i:(1,3) for i in range(1,7)}; D={1:(1,1),3:(1,1),5:(1,1),4:(2,1)}
    R=[]
    for h in(A,B,C,D,{}): R.append(np.hstack([cv2.resize(comp('L',h),(900,450),interpolation=0),cv2.resize(comp('S',h),(570,372),interpolation=0) if 0 else np.pad(cv2.resize(comp('S',h),(570,372),interpolation=0),((0,78),(0,0)))]))
    cv2.imwrite('out/laycmp.png',np.vstack(R))
