"""Hero engravings to device tones (shared helpers for tone_proc.py)."""
import sys
from PIL import Image, ImageOps
import numpy as np
import os as _os
_ART = _os.path.join(_os.path.dirname(_os.path.dirname(_os.path.abspath(__file__))), 'art', 'heroes_src')
SRC = {n: _os.path.join(_ART, n + '.jpg') for n in ('gloss', 'cinnabar', 'escargot', 'scraper', 'thistle')}
def tone3(img, w, h, black=45, white=205):
    g=ImageOps.grayscale(img).resize((w,h), Image.LANCZOS)
    a=np.asarray(g).astype(float)
    a=np.clip((a-black)/(white-black)*255,0,255)
    levels=np.array([0,124,255],float)
    out=a.copy()
    H,W=out.shape
    for y in range(H):
        for x in range(W):
            old=out[y,x]; new=levels[np.argmin(abs(levels-old))]; out[y,x]=new; e=old-new
            if x+1<W: out[y,x+1]+=e*7/16
            if y+1<H:
                if x>0: out[y+1,x-1]+=e*3/16
                out[y+1,x]+=e*5/16
                if x+1<W: out[y+1,x+1]+=e*1/16
    return Image.fromarray(out.astype(np.uint8),'L')
def crop(name, box, w, h, out, **k):
    im=Image.open(SRC[name]).crop(box)
    tone3(im,w,h,**k).save(out)
if __name__=='__main__' and False:
    full=(70,70,794,1082)
    for n in SRC:
        crop(n, full, 270, 378, f'{n}_full.png')
