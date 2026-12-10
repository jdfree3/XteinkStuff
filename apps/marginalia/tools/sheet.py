"""Contact sheet of the generated sprites (decoded from spritedata.lua), for review."""
import re, base64, sys
from PIL import Image
def load(path):
    s=open(path).read(); out={}
    for name,w,h,b in re.findall(r"S\['(\w+)'\] = \{ (\d+), (\d+), '([^']*)' \}",s):
        raw=base64.b64decode(b); o=bytearray(); i=0
        while i<len(raw):
            if raw[i]==0: o+=bytes(raw[i+1]); i+=2
            else: o.append(raw[i]); i+=1
        w,h=int(w),int(h); bw=(w+7)//8
        im=Image.new('L',(w,h),255)
        for y in range(h):
            for x in range(w):
                if o[y*bw+x//8]>>(7-x%8)&1: im.putpixel((x,y),0)
        out[name]=im
    return out
if __name__=='__main__':
    S=load('app/src/spritedata.lua'); pat=sys.argv[2] if len(sys.argv)>2 else ''
    W=int(sys.argv[3]) if len(sys.argv)>3 else 620
    sel=[(n,im) for n,im in S.items() if re.search(pat,n)]
    x=y=rowh=0; placed=[]
    for n,im in sel:
        if x+im.width>W: x=0; y+=rowh+6; rowh=0
        placed.append((im,x,y)); x+=im.width+6; rowh=max(rowh,im.height)
    sheet=Image.new('L',(W,y+rowh),180)
    for im,x,y in placed: sheet.paste(im,(x,y))
    sheet.save(sys.argv[1])
