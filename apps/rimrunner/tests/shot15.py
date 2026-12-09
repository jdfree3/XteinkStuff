from t import *
import t
S=api.S; R=api.R
api.PG._reset()
api.build(7); S.screen='creator'; draw(); render('/tmp/shots/c_creator.png')
S.hired=L.table(1,2); S.screen='ship'; draw(); render('/tmp/shots/c_ship.png')
api.tap(400,270); draw(); render('/tmp/shots/c_ship2.png'); print(S.ship.name, S.ship.cls, R.hold_cap(S), R.fuel_max(S), S.ship.hull)
R.start(S); S.started=True; S.cargo[11]=3; S.cargo[12]=2; S.cargo[3]=2
S.screen='market'
rows=R.rows(S)
for i in range(1,len(rows)+1):
    if rows[i].g==12: S.gsel=i
draw(); render('/tmp/shots/c_market.png')
S.screen='status'; draw(); render('/tmp/shots/c_status.png')
