import random, statistics
from t import *
S=api.S; R=api.R; D=api.D
def vals(t): return list(t.values())
def edge(loc,nb):
    e=R.edge(S,loc,nb)
    return e[0] if isinstance(e,tuple) else e
def run(seed, starter, greedy=True, hire=(1,2)):
    api.build(seed)
    S.hired=L.table(*hire); S.starter=starter
    R.start(S); S.started=True
    steps=0
    while not S.over and steps<400:
        steps+=1
        loc=S.loc
        # sell everything
        for g in range(1,13):
            q=S.cargo[g] or 0
            if q>0: R.sell(S,g,q)
        # refuel and repair
        if S.cr>150:
            R.refuel(S,999)
            if S.hull<R.hull_max(S): R.repair(S,999)
        elif S.fuel<30: R.refuel(S,max(0,min(30-S.fuel,S.cr//3)))
        # pick trade over paths of one or two hops
        best=None
        st=vals(R.stock(S,loc))
        paths=[]
        for nb in vals(S.map.sys[loc].adj):
            paths.append([nb])
            for n2 in vals(S.map.sys[nb].adj):
                if n2!=loc and n2!=nb: paths.append([nb,n2])
        for path in paths:
            cost=0; days=0; risk=0; cur=loc
            for hp in path:
                e=edge(cur,hp); cost+=R.fuel_cost(S,e); days+=e.jumps; risk+=e.risk; cur=hp
            if cost>S.fuel: continue
            dest=path[-1]
            nst=vals(R.stock(S,dest))
            for g in st:
                if g not in nst: continue
                buy=R.buy_price(S,g); sell=R.price(S,dest,g)*85//100
                qty=0; prof_t=0; spent=0
                while qty<R.hold_cap(S):
                    b=buy*(100+R.P.impact*qty)//100 if False else buy*(100+2*qty)//100
                    sl=sell*max(30,100-2*qty)//100
                    if sl<=b or spent+b>S.cr: break
                    prof_t+=sl-b; spent+=b; qty+=1
                prof=prof_t - cost*R.fuel_price(S) - days*(R.weekly(S)//7) - risk*10*15//100
                if best is None or prof>best[0]: best=(prof,path,g,qty)
        if best is None or best[0]<=0:
            opts=[nb for nb in vals(S.map.sys[loc].adj) if R.fuel_cost(S,edge(loc,nb))<=S.fuel]
            if not opts:
                if S.cr>=3 and R.refuel(S,999)>0: continue
                if R.check_end(S): break
                continue
            path=[random.choice(opts)]
        else:
            prof,path,g,qty=best
            R.buy(S,g,qty)
        for dest in path:
            res=R.travel(S,dest)
            if isinstance(res,tuple): res=res[0]
            if res is None: S.over='stranded'; break
            R.settle(S)
            if res.ev is not None:
                ev=res.ev
                chs=vals(R.choices(S,ev))
                pick=None;bf=-1
                for c in chs:
                    if c.enabled is False: continue
                    if c.stat is not None:
                        ck=R.check(S,c.stat,c.diff,c.plus)
                        if ck.faces>=4 and ck.faces>bf: pick,bf=c,ck.faces
                if pick is None:
                    for c in chs:
                        if c.key in ('pay','skirt','leave','hand','wave') and c.enabled is not False: pick=c;break
                if pick is None: pick=chs[0]
                R.resolve(S,ev,pick)
            if R.check_end(S): break
        if S.over: break
        R.check_end(S)
    return S.over, S.day, R.net_worth(S), S.cr, S.owed, S.fuel, S.hull
import sys, itertools
from collections import Counter
def trial(P, starters=(1,2,3), n=40):
    L.execute("local a=__TEST.api; a.R.P={makes=%d,needs=%d,impact=%d,ease=%d,wage=%d}"%P)
    res={}
    for starter in starters:
        out=[run(seed*104729%16777000+1,starter) for seed in range(1,n+1)]
        nw=sorted(o[2] for o in out)
        res[starter]=(Counter(o[0] for o in out)['stranded'], int(nw[len(nw)//2]), nw[len(nw)//4], nw[3*len(nw)//4])
    return res
if __name__=='__main__':
    for P in [(68,140,2,2,100),(60,155,1,2,100),(60,155,1,2,70),(55,160,1,2,70),(60,150,1,3,60)]:
        print(P, trial(P))
