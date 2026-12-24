import ink,cv2,numpy as np,glob,sys,random
def scene(n,L=(.70,.40,.15),stars=True):
    q=ink.prep(ink.load(__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/out/loc_'+n)); im,m=ink.engrave(q,L=L); im=im.copy()
    if stars and n!='cantina':
        r=random.Random(n); 
        for _ in range(34):
            x,y=r.randrange(4,450),r.randrange(4,150)
            if not m[max(0,y-2):y+4,max(0,x-2):x+4].any(): im[y:y+2,x:x+2]=255
    return im,m
if __name__=='__main__':
    N=sys.argv[1:] or ['hub_1','hub_2','hub_3','town_1','town_2','town_3','rock_1','rock_2','rock_3','gate','settlement','cache','wreck','storm','cantina']
    r=[np.pad(cv2.resize(scene(n)[0],None,fx=2,fy=2,interpolation=0),2,constant_values=128) for n in N]
    while len(r)%2: r.append(np.zeros_like(r[0]))
    cv2.imwrite('out/s_loc.png',np.vstack([np.hstack(r[k:k+2]) for k in range(0,len(r),2)]))
