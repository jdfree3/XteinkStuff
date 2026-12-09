# the bot trades greedily and pays the note whenever it can spare the money; does it make the installments?
src=open('bot.py').read().split("if __name__=='__main__':")[0]
hook="""        # pay the note when docked where the Syndic takes payment, keeping a trading float
        if R.can_pay_here(S) and S.debt>0 and S.cr>RESERVE+100:
            R.pay_note(S, S.cr-RESERVE)
        R.inst_check(S)
        if S.day>=20 and marks.get(20) is None: marks[20]=S.paid
        if S.day>=40 and marks.get(40) is None: marks[40]=S.paid
"""
src=src.replace("        # refuel and repair\n", hook+"        # refuel and repair\n",1)
src=src.replace("    return S.over, S.day,","    return marks, S.over, S.day,",1)
src=src.replace("def run(seed, starter, greedy=True, hire=(1,2)):","def run(seed, starter, greedy=True, hire=(1,2)):\n    global marks\n    marks={}",1)
exec(src)
import statistics
for RESERVE in (250,400):
    rows=[]
    for starter in (1,2,3):
        for seed in range(1,21):
            m,over,day,*rest=run(seed*104729%16777000+1,starter)
            rows.append((m.get(20,0),m.get(40,0),S.paid,over,S.missed))
    ok1=sum(1 for r in rows if r[0]>=1000); ok2=sum(1 for r in rows if r[1]>=2000); free=sum(1 for r in rows if r[2]>=3000)
    repo=sum(1 for r in rows if r[3]=='repo')
    print('reserve',RESERVE,'runs',len(rows),'inst1 ok',ok1,'inst2 ok',ok2,'paid off',free,'repo',repo,
          'median paid d20/d40/end',statistics.median(r[0] for r in rows),statistics.median(r[1] for r in rows),statistics.median(r[2] for r in rows))
