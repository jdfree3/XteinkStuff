import collections, sys
src=open('bot.py').read().split("if __name__=='__main__':")[0]
src=src.replace("    S.hired=L.table(*hire); S.starter=starter\n","    S.hired=L.table(*hire); S.starter=starter\n    if SHIP=='legacy': S.ship=api.G.ship(seed)\n    elif SHIP: S.ship=S.ships[SHIP]\n",1)
exec(src)
for SHIP in ('legacy',1,2,3):
    c=collections.Counter(); paid=0; n=0
    for starter in (1,2,3):
        for seed in range(1,16):
            o=run(seed*104729%16777000+1,starter); c[o[0] if isinstance(o,tuple) else S.over]+=1; paid+=S.paid; n+=1
    print(SHIP, dict(c), 'mean paid', paid//n)
