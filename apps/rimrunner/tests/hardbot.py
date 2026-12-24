"""How soon does a strong player own the ship? This captain fills the hold with the best mix of goods
for each port in reach, looks up to three hops ahead, compares credits per day, buys tank pods early,
keeps a float and puts the rest on the note. Skill levels: sharp (knows every price on the chart),
steady (only trades towards ports already visited, or on a hunch), casual (one hop, visited ports).
python3 hardbot.py [seeds per starter]"""
import sys, random, collections
from t import *
S=api.S; R=api.R; D=api.D
V=lambda t: list(t.values())
one=lambda x: x[0] if isinstance(x,tuple) else x
def fill(S,loc,dest,cap,cr,stock,dstock):
    """best cargo mix by marginal profit, with the market moving under each crate"""
    cand=[]
    for g in stock:
        b=R.buy_price(S,g); s=R.price(S,dest,g)*85/100*(1 if g in dstock else .7)*max(.3,(100+R.depth(g)*R.impact_n(S,dest,g))/100)
        if s>b: cand.append([g,b,s,0,R.depth(g)])
    got=collections.Counter(); prof=0; left=cap; cash=cr
    while left>0:
        best=None
        for c in cand:
            b=c[1]*(100+c[4]*c[3])/100; s=c[2]*max(30,100-c[4]*c[3])/100; m=s-b
            if m>1 and b<=cash and (best is None or m>best[0]): best=(m,c,b)
        if not best: break
        m,c,b=best; c[3]+=1; got[c[0]]+=1; prof+=m; left-=1; cash-=b
    return prof,got
def event(S,ev):
    pick=None; bf=0; chs=V(R.choices(S,ev))
    for c in chs:
        if c.enabled is False or c.key=='fight': continue
        if c.stat is not None:
            f=R.check(S,c.stat,c.diff,c.plus).faces
            if f>=4 and f>bf: pick,bf=c,f
    if pick is None:
        for c in chs:
            if c.key in('pay','skirt','leave','hand','wave') and c.enabled is not False: pick=c; break
    R.resolve(S,ev,pick or chs[0])
def run(seed,starter,skill='sharp',hire=(1,2),res=200,noise=0):
    rnd=random.Random(seed*31+noise); api.build(seed); S.hired=L.table(*hire); S.starter=starter; S.mods=None; S.flags=None; S.parts=0
    if S.ships: S.ship=S.ships[{1:1,2:1,3:2}[starter]]
    R.start(S); S.started=True; M={}; seen={S.loc}; plan=[]
    for _ in range(300):
        if S.over: break
        loc=S.loc; seen.add(loc)
        if not plan:
            for g in range(1,13):
                q=S.cargo[g] or 0
                if q: R.sell(S,g,q)
        for q in(20,40):
            if S.day>=q and q not in M: M[q]=S.paid; M['nw%d'%q]=R.net_worth(S)
        if S.cr>40 and (R.fuel_price(S)<=3 or S.fuel<35): R.refuel(S,999)
        if S.hull<4 and S.cr>200: R.repair(S,3)
        if R.is_yard(S) and skill!='casual':
            for slot,last in((2,30),(1,25)):
                if one(R.mod(S,slot))==0 and S.day<=last and S.cr>=R.slot_price(S)+(250 if slot==2 else 500):
                    S.cr=S.cr-R.slot_price(S); S.mods[slot]=L.table(R.yard_offer(S,slot),1)
        if S.debt<=0 and 'off' not in M: M['off']=S.day
        if not plan:
            # keep working money while it grows, unless an installment is close; then pay
            due=one(R.next_inst(S)); need=max(0,due.paid-S.paid) if due else 0; close=due and due.day-S.day<=6
            if R.can_pay_here(S) and S.debt>0:
                work=res+ (45 if skill=='sharp' else 30)*R.hold_cap(S)*(1 if S.day<50 else 0)
                if S.cr>=S.debt+60: R.pay_note(S,S.debt)
                elif close and need and S.cr>need+60: R.pay_note(S,need)
                elif S.cr>work: R.pay_note(S,S.cr-work)
            if S.debt<=0 and 'off' not in M: M['off']=S.day
            stock=V(R.stock(S,loc)); best=None; depth={'sharp':3,'steady':2,'casual':1}[skill]
            stack=[(loc,[],0,0,0)]
            while stack:
                cur,path,cost,days,risk=stack.pop()
                if path:
                    dest=path[-1]
                    if S.map.known[dest] and (skill=='sharp' or dest in seen or rnd.random()<.25):
                        pr,got=fill(S,loc,dest,R.hold_cap(S),S.cr-15,stock,V(R.stock(S,dest)))
                        val=(pr*(1+(rnd.random()-.5)*.5*(noise>0))-cost*2.5-days*R.weekly(S)/7-risk*(25 if skill=='sharp' else 12))/(days+.3)
                        if (R.can_pay_here(S) is False) and close and need and (S.map.sys[dest].kind=='hub'): val+=20
                        if best is None or val>best[0]: best=(val,path,got)
                if len(path)<depth:
                    for nb in V(S.map.sys[cur].adj):
                        if nb==loc or nb in path or not S.map.known[nb]: continue
                        e=one(R.edge(S,cur,nb)); c=cost+R.fuel_cost(S,e)
                        if c<=S.fuel: stack.append((nb,path+[nb],c,days+e.jumps,risk+e.risk))
            if best is None:
                if R.refuel(S,999): continue
                R.check_end(S)
                if S.fuel<R.min_cost(S): S.over=S.over or 'stranded'
                continue
            if best[0]<=0:
                nbs=[n for n in V(S.map.sys[loc].adj) if R.fuel_cost(S,one(R.edge(S,loc,n)))<=S.fuel]; plan=[rnd.choice(nbs)] if nbs else best[1]
            else:
                plan=list(best[1])
                for g,n in best[2].items(): R.buy(S,g,n)
        nxt=plan.pop(0); r=one(R.travel(S,nxt))
        if r is None:
            if R.refuel(S,999): plan.insert(0,nxt); continue
            plan=[]; continue
        R.settle(S)
        if r.ev is not None: event(S,r.ev)
        if EXTRA: EXTRA(S,rnd)
        R.check_end(S)
    M['over']=S.over; M['paid']=S.paid; M['nw']=R.net_worth(S); M['missed']=S.missed; M['end']=R.ending(S) if S.over else '?'; M['day']=S.day
    return M
def EXTRA(S,rnd):
    # episodes: about three in four arrivals, worth a little on average
    if rnd.random()<.75 and EPV: S.cr=max(0,S.cr+rnd.choice([-60,0,0,40,80,120]))
EPV=True
def expert(sd,st,tries=8):
    """the best of several tries on one seed, with and without hands: a player who reads the chart well"""
    rs=[run(sd,st,'sharp',hire=(() if k%2 else (1,)),noise=k) for k in range(tries)]
    return min(rs,key=lambda r:(r.get('off',99),-r['nw']))
def table(n=20,skill='sharp',quiet=False,**k):
    rows=[(expert if skill=='expert' else run)(sd*104729%16777000+1,st,*(() if skill=='expert' else (skill,)),**k) for st in(1,2,3) for sd in range(1,n+1)]; N=len(rows)
    off=[r.get('off',99) for r in rows]; md=lambda k: sorted(int(r.get(k,0)) for r in rows)[N//2]; pc=lambda c: round(100*sum(c)/N)
    res=dict(skill=skill,off_act1=pc(x<=20 for x in off),off_act2=pc(20<x<=40 for x in off),off_act3=pc(40<x<=61 for x in off),never=pc(x>61 for x in off),
        miss1=pc(r['missed']>=1 for r in rows),ends=dict(collections.Counter(r['end'] for r in rows)),median_off=sorted(off)[N//2],paid20=md(20),nw20=md('nw20'),paid40=md(40),nw=md('nw'))
    if not quiet: print(res,flush=True)
    return res
if __name__=='__main__':
    n=int(sys.argv[1]) if len(sys.argv)>1 else 20
    for s in('expert','sharp','steady','casual'): table(n,s)
