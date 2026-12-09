# episodes: every episode, every choice, ok and fail, across seeds: no errors, text fits, saves round trip
from t import *
import random
S=api.S; R=api.R
EPS=[R.EP[i] for i in range(1,len(R.EP)+1)]
def fresh(sd):
    api.build(sd); S.hired=L.table(2); S.starter=1+sd%3; S.mods=None; R.start(S); S.started=True; S.screen='port'
def lines_of(s, w=428): return len(L.eval('function(s,w) return #kit_wrap(s,w) end')(s,w)) if False else None
bad=[]; maxhook=0; maxres=0; n=0
for sd in range(1,25):
    for e in EPS:
        for ci in range(1,len(e.ch)+1):
            for force in (0,1):
                fresh(sd*3+ci)
                S.day=10; S.cr=400
                S.epday=S.day; S.ep=L.table(id=e.id,stage='choose'); S.screen='episode'
                ops=draw()
                errs=[o for o in ops if o[0]=='text' and 'ERR' in str(o[3])]
                if errs: bad.append((e.id,'draw',errs[0][3])); continue
                # hook line count: texts drawn between y 270 and 420 at x 26
                hook=[o for o in ops if o[0]=='text' and o[1]==26 and 268<=o[2]<425]
                maxhook=max(maxhook,len(hook))
                if hook and hook[-1][3].endswith('...'): bad.append((e.id,'hook cut'))
                api.save(); api.build(999); api.load()
                if S.screen!='episode': bad.append((e.id,'reload lost',S.screen)); continue
                S.rn = S.rn + force*7
                draw(); tap(240,436+(ci-1)*92+40)
                if S.ep and S.ep.stage=='done':
                    ops=draw()
                    errs=[o for o in ops if o[0]=='text' and 'ERR' in str(o[3])]
                    if errs: bad.append((e.id,ci,'done draw',errs[0][3]))
                    res=[o for o in ops if o[0]=='text' and o[1]==26 and o[2]>=268]
                    maxres=max(maxres,len(res))
                    if res and res[-1][3].endswith('...'): bad.append((e.id,ci,'result cut'))
                    tap(240,756); draw()
                    if S.screen not in ('port','combat'): bad.append((e.id,ci,'after',S.screen))
                    if S.screen=='combat':
                        api.save(); api.build(999); api.load()
                        if S.screen!='combat' or not S.cb.bounty or S.cb.bounty<100: bad.append((e.id,'combat reload'))
                    n+=1
                elif S.screen=='episode':
                    pass  # disabled choice (cost or berth)
print('runs',n,'max hook lines',maxhook,'max result lines',maxres,'bad',len(bad)); print(bad[:8])
