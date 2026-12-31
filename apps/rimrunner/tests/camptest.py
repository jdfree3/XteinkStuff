# the campaign: arc beats in order for every background and payment pattern, repossession, finale fights, endings, act and epilogue stories
from t import *
S=api.S; R=api.R; K=api.K
bad=[]; endings={}
def story_ok(kind,a=0):
    S.story=L.table(kind=kind,a=a,b=0,c=0,jumps=0,lane='plain',page=1,ret='port'); S.screen='story'
    pages=0; txts=[]
    for _ in range(12):
        ops=draw(); pages+=1
        for o in ops:
            if o[0]=='text' and isinstance(o[3],str):
                txts.append(o[3])
                if 'ERR' in o[3] or '{' in o[3]: bad.append((kind,a,o[3][:60]))
        if S.story is None or S.screen!='story' or S.story.page>=S.story.pages: break
        tap(100,750)
    return pages,txts
def run(sd,bg,p1,p2,choice):
    api.build(sd); S.hired=L.table(1,3); S.starter=1+sd%3; S.mods=None; R.start(S); S.started=True; S.screen='port'
    S.cap.bg=bg; S.cr=5000
    seq=[]
    for d in range(2,61):
        S.day=d
        if d==20 and p1: S.paid=max(S.paid,700); S.debt=R.NOTE-S.paid
        if d==40 and p2: S.paid=max(S.paid,R.INST[2].paid); S.debt=max(0,R.NOTE-S.paid+R.MISS_FEE*S.missed)
        R.inst_check(S)
        if S.over: break
        e=R.arc_due(S)
        if not e: continue
        S.ep=L.table(id=e.id,stage='choose',page=1)
        ci=min(choice,len(e.ch)); c=e.ch[ci]
        if not R.ep_choice_on(S,c): ci=1; c=e.ch[1]
        lines,fight=R.ep_resolve(S,e,c)
        for l in lines.values():
            if '{' in str(l) or 'ERR' in str(l): bad.append((e.id,str(l)[:60]))
        if fight:
            K.start(S,L.table(kind='raid',diff=11,bounty=fight[2],ret='port')); S.cb.done='win'; K.finish(S); S.cb=None
        S.ep=None; seq.append(int(e.arc))
    return seq
for bg in range(1,6):
    for p1 in (1,0):
        for p2 in (1,0):
            for choice in (1,2,3):
                seq=run(bg*7+p1*3+p2+choice,bg,p1,p2,choice)
                over=S.over
                if not over: S.over='time'
                end=R.ending(S); endings[end]=endings.get(end,0)+1
                want=[1,2,3,4,5,6] if (p1 or p2) else [1,2,3]
                if seq!=want: bad.append(('arcs',bg,p1,p2,choice,seq,over))
                if not p1 and not p2 and over!='repo': bad.append(('no repo',bg))
                if choice==1 and (p1 or p2) and not S.flags.final_ok and bg in (1,2): bad.append(('final fight',bg))
                n,_=story_ok('epilogue')
for a in (2,3):
    for p in (0,1):
        api.build(50+a+p); S.hired=L.table(2); S.starter=1; S.mods=None; R.start(S); S.started=True
        S.day=21 if a==2 else 41; S.paid=[0,700,R.INST[2].paid][a-1]*p
        story_ok('act',a)
print('endings',endings,'bad',len(bad)); print(bad[:10])
for tag in ('free','down','stranded'):
    api.build(77); S.hired=L.table(1,4); S.starter=2; S.mods=None; R.start(S); S.started=True; S.day=60
    if tag=='free': S.debt=0; S.over='time'
    else: S.over=tag
    e=R.ending(S); n,tx=story_ok('epilogue')
    print(tag,'->',e,'pages',n, '|', ' '.join(tx[1:4])[:150])
print('bad',len(bad),bad[:5])
