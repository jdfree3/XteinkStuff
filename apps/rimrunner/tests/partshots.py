"""every portrait part by name, put together by the game itself: python3 partshots.py OUT.png [first new only]"""
import sys, os
from io import BytesIO
from t import *
from PIL import Image, ImageDraw, ImageFont
import re
PG=api.PG; src=open(os.path.join(BUILD,'..','app','src','main.lua')).read()
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',15); B=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',20)
def names(k): return re.findall(r"'([^']+)'",re.search(r"'%s', \{(.*?)\}"%k,src,re.S).group(1))
def pic(**k):
    lk=dict(face=1,hair=1,beard=1,coat=1,prop=1,eyes=1,mouth=1); lk.update(k); IMGS.clear(); PG._reset(); PG.init(G.ctx); PG.begin(); assert PG.draw(G.gg,0,0,140,L.table(**lk),True)
    return Image.open(BytesIO([v for q,v in IMGS.items() if isinstance(q,int)][-1])).convert('L')
new=len(sys.argv)>2; W=5; cells=[]
for title,key,base in(('Hair','hair',{}),('Beards','beard',{'hair':7}),('Jackets','coat',{'hair':15}),('Extras','prop',{'hair':15})):
    n=names(key); cells.append((title,[(n[i],pic(**{**base,'face':1+i%6,key:i+1})) for i in range(6 if new else 0,len(n))]))
H=sum(40+-(-len(c)//W)*172 for _,c in cells)+10; im=Image.new('L',(W*160+20,H),255); d=ImageDraw.Draw(im); y=6
for t,c in cells:
    d.text((14,y+6),t,font=B,fill=0); d.line((14,y+34,W*160+6,y+34),fill=0,width=2); y+=40
    for i,(n,p) in enumerate(c): x=10+i%W*160; q=y+i//W*172; im.paste(p,(x+10,q)); d.text((x+80,q+145),n,font=f,fill=0,anchor='ma')
    y+=-(-len(c)//W)*172
im.save(sys.argv[1]); print(im.size)
