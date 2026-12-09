from t import *
import itertools
S=api.S;A=api.A;G_=api.G
bad=0;tot=0;short=0
for seed in range(1,121):
    m=G_.map(seed)
    if not m: continue
    for i in range(1,len(m.sys)+1): m.known[i]=True
    del ops[:]
    A.map(G.gg,22,96,m,L.table(font=G.ctx.fonts.small,loc=1,sel=3))
    texts=[o for o in ops if o[0]=='text']
    boxes=[]
    for o in texts:
        w=len(o[3])*10; boxes.append((o[1],o[2],w,20,o[3]))
    tot+=len(boxes)
    for a,b in itertools.combinations(boxes,2):
        if a[0]<b[0]+b[2] and b[0]<a[0]+a[2] and a[1]<b[1]+b[3] and b[1]<a[1]+a[3]: bad+=1
    short+=sum(1 for b in boxes if '~' in b[4])
print('labels',tot,'overlapping pairs',bad,'shortened',short)
