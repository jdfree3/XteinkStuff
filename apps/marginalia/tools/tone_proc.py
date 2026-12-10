from proc import SRC
from PIL import Image, ImageOps, ImageDraw
import numpy as np, json
from scipy import ndimage as nd
FULL=(70,70,794,1082)
def fs(a, levels):
    out=a.astype(float).copy(); H,W=out.shape
    for y in range(H):
        for x in range(W):
            old=out[y,x]; new=levels[np.argmin(abs(levels-old))]; out[y,x]=new; e=old-new
            if x+1<W: out[y,x+1]+=e*7/16
            if y+1<H:
                if x>0: out[y+1,x-1]+=e*3/16
                out[y+1,x]+=e*5/16
                if x+1<W: out[y+1,x+1]+=e/16
    return out.astype(np.uint8)
def tone4(name, box, w, h, out, black=45, white=210):
    g=ImageOps.grayscale(Image.open(SRC[name]).crop(box)).resize((w,h),Image.LANCZOS)
    a=np.clip((np.asarray(g).astype(float)-black)/(white-black)*255,0,255)
    Image.fromarray(fs(a,np.array([0,85,170,255.])),'L').save(out)
def mask(name, box):
    g=np.asarray(ImageOps.grayscale(Image.open(SRC[name]).crop(box))).astype(float)
    ink=g<185
    ink=nd.binary_closing(ink, structure=np.ones((3,3)), iterations=7)
    ink=nd.binary_fill_holes(ink)
    ink=nd.binary_opening(ink, structure=np.ones((3,3)), iterations=3)
    lab,n=nd.label(ink); sizes=nd.sum(ink,lab,range(1,n+1))
    keep=np.isin(lab, [i+1 for i,s in enumerate(sizes) if s>0.01*ink.size])
    return keep
def silhouette(name, box, w, h, out, spacing=5, line=2):
    m=Image.fromarray((mask(name,box)*255).astype(np.uint8)).resize((w,h),Image.LANCZOS)
    m=np.asarray(m)>127
    edge=m & ~nd.binary_erosion(m, iterations=line)
    yy,xx=np.mgrid[0:h,0:w]
    hatch=((xx+yy)%spacing)==0
    img=np.full((h,w),255,np.uint8)
    img[m & hatch]=0
    img[edge]=0
    Image.fromarray(img,'L').save(out)
if __name__=='__main__':
    boxes={'escargot':(455,185,700,430)}
    tone4('escargot',FULL,196,274,'q_escargot_196.png')
    tone4('escargot',FULL,246,344,'q_escargot_246.png')
    for n in ['escargot','thistle','cinnabar']:
        tone4(n,FULL,270,378,f'q_{n}_270.png'); tone4(n,tuple(boxes[n]),72,72,f'q_{n}_head72.png')
    tone4('escargot',tuple(boxes['escargot']),92,92,'q_escargot_head92.png')
    for n in ['gloss','scraper']:
        silhouette(n,FULL,270,378,f's_{n}_270.png',spacing=5,line=2)
        silhouette(n,tuple(boxes[n]),72,72,f's_{n}_head72.png',spacing=4,line=1)
    ims=[Image.open(f) for f in ['q_escargot_270.png','q_thistle_270.png','q_cinnabar_270.png','s_gloss_270.png','s_scraper_270.png']]
    c=Image.new('L',(5*280,378+90),255)
    for i,im in enumerate(ims): c.paste(im,(i*280,0))
    for i,f in enumerate(['q_escargot_head92.png','s_gloss_head72.png','s_scraper_head72.png','q_cinnabar_head72.png']):
        c.paste(Image.open(f),(i*110,384))
    c.save('preview4.png')
