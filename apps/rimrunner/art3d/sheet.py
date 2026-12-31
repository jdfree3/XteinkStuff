import ink,glob,cv2,numpy as np,sys
def tile(names,cols,scale,mode='engrave',flip=()):
    ims=[]
    for n in names:
        q=ink.prep(ink.load('out/'+n)); im,_=getattr(ink,mode)(q)
        if n.startswith('enemy'): im=im[:,::-1]
        ims.append(cv2.resize(im,None,fx=scale,fy=scale,interpolation=0))
    H=max(i.shape[0] for i in ims)+6; W=max(i.shape[1] for i in ims)+6; r=[]
    for i in ims: c=np.zeros((H,W),np.uint8); c[:i.shape[0],:i.shape[1]]=i; c[-1]=90; c[:,-1]=90; r.append(c)
    while len(r)%cols: r.append(np.zeros((H,W),np.uint8))
    return np.vstack([np.hstack(r[k:k+cols]) for k in range(0,len(r),cols)])
if __name__=='__main__':
    mode=sys.argv[1] if len(sys.argv)>1 else 'engrave'
    cv2.imwrite('out/s_mod.png',tile(['mod%d%d%d'%(s,v,m) for s in range(1,7) for v in(1,2) for m in(1,2,3)],6,2,mode))
    cv2.imwrite('out/s_ship.png',tile(['ship%d_%s'%(h,n) for h in(1,2,3) for n in('bare','a','b')],3,2,mode))
    cv2.imwrite('out/s_en.png',tile(['enemybig%d'%i for i in(1,2,3,4)],2,3,mode))
