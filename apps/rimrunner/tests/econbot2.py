import sys, statistics, collections
src=open('bot.py').read().split("if __name__=='__main__':")[0]
hook="""        tgt = 1000 if S.day<=20 else (2000 if S.day<=40 else 3000)
        if (ANY or R.can_pay_here(S)) and S.paid<tgt and S.cr>RES:
            R.pay_note(S, min(tgt-S.paid, S.cr-RES))
        if S.day>=20 and M.get(20) is None: M[20]=S.paid
        if S.day>=40 and M.get(40) is None: M[40]=S.paid
        # refuel and repair
"""
src=src.replace("        # refuel and repair\n",hook,1)
src=src.replace("    steps=0\n","    steps=0\n    global M\n    M={}\n",1)
exec(src)
def go(any_, res, note=None, i1=None, i2=None):
    global ANY, RES; ANY, RES = any_, res
    if note: L.execute("local R=__TEST.api.R; R.NOTE=%d; R.INST[1].paid=%d; R.INST[2].paid=%d"%(note,i1,i2))
    rows=[]
    for starter in (1,2,3):
        for seed in range(1,21):
            o=run(seed*104729%16777000+1,starter); rows.append((M.get(20,0),M.get(40,0),S.paid,o[0]))
    t1=R.INST[1].paid; t2=R.INST[2].paid
    print('anywhere' if any_ else 'hub/syndic','float',res,'note',R.NOTE,t1,t2,'| inst1',sum(r[0]>=t1 for r in rows),'inst2',sum(r[1]>=t2 for r in rows),
          'paid off',sum(r[2]>=R.NOTE for r in rows),'of',len(rows),dict(collections.Counter(r[3] for r in rows)))
go(False,200); go(True,200)
go(False,200,2500,800,1600)
