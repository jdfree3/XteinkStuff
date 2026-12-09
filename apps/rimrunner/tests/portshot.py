from t import *
import os
S=api.S; R=api.R
os.makedirs('/tmp/shots',exist_ok=True)
api.PG._reset()
api.build(7); S.screen='creator'; ops=draw(); print('creator cmds',len(ops)); render('/tmp/shots/p_creator.png')
S.hired=L.table(1,2,3); R.start(S); S.started=True
S.screen='crew'; ops=draw(); print('crew3 cmds',len(ops)); render('/tmp/shots/p_crew3.png')
S.hired=L.table(1,2,3,4,5); ops=draw(); print('crew5 cmds',len(ops)); render('/tmp/shots/p_crew5.png')
S.screen='home'; ops=draw(); render('/tmp/shots/p_home.png'); print(api.PG.label())
