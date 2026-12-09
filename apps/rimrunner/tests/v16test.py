# 0.16.0: pay note from port, seen prices saved, strand guard, tow alert, labeled HUD hit boxes
from t import *
S=api.S; R=api.R
bad=[]
def fresh(sd=7, st=1):
    api.build(sd); S.hired=L.table(2,5); S.starter=st; S.mods=None; R.start(S); S.started=True; S.screen='port'
fresh(); draw()
pb=api.C.PORT[api.C.pick(S.seed)].pay
if pb is None: bad.append('no pay button at hub')
else:
    tap(pb[1]+5,pb[2]+5); m=api.kit.modal()
    if not m or 'Ariati' not in m.title: bad.append('pay button did not open note')
    api.kit.close()
# pay all with empty hold, no fuel: guard asks
S.fuel=0; cr0=S.cr
api.kit.close()
paid=False
# open modal, find 'Pay all you can'
tap(pb[1]+5,pb[2]+5); m=api.kit.modal()
fn=None
for r in m.rows.values():
    for c in r.values():
        if str(c[1]).startswith('Pay all'): fn=c[2]
fn()
m=api.kit.modal()
if not m or 'Strand' not in str(m.title): bad.append('no strand warning')
api.kit.close()
if S.cr!=cr0: bad.append('paid without confirm')
# seen prices survive save and load
fresh(); draw(); S.screen='market'; draw()
d=dict(S.px[S.loc].items()); api.save(); api.load()
d2=dict(S.px[S.loc].items()) if S.px and S.px[S.loc] else {}
if d!=d2: bad.append('px not saved %s %s'%(d,d2))
# tow then stranded
fresh(); S.cr=0; S.fuel=0
for k in range(3):
    r=R.check_end(S); S.fuel=0; S.cr=0
print('tows',S.tows,'over',S.over)
if S.tows!=2 or S.over!='stranded': bad.append('tow count')
api.save(); api.load()
if S.tows!=2: bad.append('tows not saved')
# tow alert shows after input
fresh(); S.cr=0; S.fuel=0; S.screen='dock'; draw()
tap(100,760)  # rest a day bar
for y in range(700,790,10):
    if api.kit.modal(): break
    tap(100,y)
m=api.kit.modal()
print('modal', m and m.title)
if not (m and 'tow' in str(m.title)): bad.append('no tow modal')
api.kit.close()
# HUD bar hits open pops on every ship style
C=api.C
for sd in (1,2,3,4,8,10):
    fresh(sd); draw()
    for k in range(1,6):
        b=S.bar[k]
        if not b: bad.append('no bar %d style %d'%(k,C.pick(sd))); continue
        S.pop=None; tap(b[1]+b[2]//2, b[3]+b[4]//2)
        if S.pop!=k: bad.append('bar %d style %d opens %s'%(k,C.pick(sd),S.pop))
        S.pop=None
print('bad',len(bad),bad)
