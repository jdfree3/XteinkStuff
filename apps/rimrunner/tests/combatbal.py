from t import *
S=api.S; R=api.R
import collections, sys
Kmod=api.K
out=collections.defaultdict(lambda: collections.Counter()); rounds=collections.defaultdict(list); hulls=collections.defaultdict(list)
def pick(cb):
    ords={v.key:v for _,v in Kmod.orders(S).items()}
    on=lambda k: k in ords and ords[k].on
    if S.hull<=3 and on('flee'): return 'flee'
    if on('fire'):
        if cb.sh==0 and cb.intent==2 and cb.scan and on('shield'): return 'shield'
        for k,o in ords.items():
            if str(k).startswith('cmd:') and o.cmd=='Broadside' and o.on: return k
        return 'fire'
    if cb.round==1 and on('scan'): return 'scan'
    if cb.intent==5 and on('talk'): return 'talk'
    if cb.sh<2 and on('shield'): return 'shield'
    for k,o in ords.items():
        if str(k).startswith('cmd:') and o.cmd=='Sweet Talk' and o.on: return k
    if cb.round%2==0 and on('talk'): return 'talk'
    return 'flee' if on('flee') else 'talk'
for sd in range(1,150):
  for st in (1,3):
    for kind in ('raid','patrol'):
      for hard in (0,1):
        if kind=='patrol' and hard: continue
        api.build(sd*13); S.hired=L.table(1,2) if sd%2 else L.table(); S.starter=st
        R.start(S); S.started=True; S.cr=400
        if kind=='patrol' and sd%3==0: S.cargo[11]=2
        ev=R.make_event(S,kind,1,5)
        if hard: ev.diff=11
        Kmod.start(S,ev)
        cb=S.cb; en=cb.en
        n=0
        while not cb.done and n<60:
            n+=1
            Kmod.order(S,pick(cb))
            if not cb.done: Kmod.enemy_turn(S)
        r=cb.done or 'stuck'
        out[(en,'armed' if st==3 else 'unarmed')][r]+=1; rounds[(en,st)].append(cb.round); hulls[(en,st)].append(S.hull)
        Kmod.finish(S)
for k in sorted(out): print(k,dict(out[k]))
for k in sorted(rounds): print(k,'avg rounds %.1f avg hull left %.1f'%(sum(rounds[k])/len(rounds[k]),sum(hulls[k])/len(hulls[k])))
