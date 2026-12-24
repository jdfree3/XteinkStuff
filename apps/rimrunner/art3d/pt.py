import people as P, numpy as np, cv2
def raw(d,s=2):
    a=np.clip(np.clip(d['rgb'],0,None)**.45*255*d['a']+(1-d['a'])*150,0,255).astype('uint8'); return cv2.resize(a,(a.shape[1]//3*s,a.shape[0]//3*s),interpolation=cv2.INTER_AREA)
if __name__=='__main__':
    R=[]
    for n,l in enumerate([(5,4,5,3,1,1,1),(3,5,4,4,2,2,3),(2,3,1,6,3,3,2),(4,2,2,5,6,3,1)]):
        d=P.shots(P.look(l),'pt%d'%n); u=lambda i:cv2.resize(i,(352,352),interpolation=0)
        R.append(np.hstack([raw(d[140],2),cv2.resize(P.ink_face(d[140]),(280,280),interpolation=0),cv2.resize(P.ink_face(d[140],grey=True),(280,280),interpolation=0)]+[cv2.resize(P.ink_face(d[88],grey=q),(264,264),interpolation=0) [:, :] if 0 else np.pad(cv2.resize(P.ink_face(d[88],grey=q),(264,264),interpolation=0),((8,8),(8,8)),constant_values=128) for q in(False,True)]))
    cv2.imwrite('/tmp/pt.png',np.vstack(R))
