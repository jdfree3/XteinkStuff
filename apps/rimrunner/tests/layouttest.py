from t import *
C=api.C
def rects(d): return [(k,[int(v) for v in r.values()]) for k,r in d.items() if hasattr(r,'values') and 'back' not in k or True]
bad=0
def chk(name,rs):
    global bad
    for i,(a,ra) in enumerate(rs):
        x,y,w,h=ra
        if x<8 or x+w>472 or y+h>792 or y<0: print('OOB',name,a,ra); bad+=1
        for b,rb in rs[i+1:]:
            X,Y,Wd,Hd=rb
            if x<X+Wd and X<x+w and y<Y+Hd and Y<y+h: print('OVERLAP',name,a,b,ra,rb); bad+=1
def lst(t): return [(k,[int(t[k][j]) for j in (1,2,3,4)]) for k in t.keys()]
for sh in range(1,7):
    chk(f'port{sh}',lst(C.PORT[sh])); chk(f'dock{sh}',lst(C.DOCK[sh])); chk(f'home{sh}',lst(C.HOME[sh]))
    M=C.MKT[sh]; rs=[]
    for n in ('buy','sell'):
        for k in (1,2,3): rs.append((f'{n}{k}',[int(M[n][k][j]) for j in (1,2,3,4)]))
    rs.append(('back',[int(M.back[j]) for j in (1,2,3,4)])); rs.append(('hag',[int(M.hag[j]) for j in (1,2,3,4)]))
    rs.append(('list',[int(M.lx),96,int(M.lw),384]))
    chk(f'mkt{sh}',rs)
    for kind in ('pair','triple','single'): chk(f'{kind}{sh}',lst(C.BARS[kind][sh]))
print('layout problems',bad)
