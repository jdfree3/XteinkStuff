"""Every card, ally, foe and boss of the game has its ink picture in the package, and every picture on the
asset list exists at its size. python3 apps/marginalia/tests/art.py"""
import csv, os, sys
import cv2
import sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'tools'))
from lua32 import lua55
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); bad = []
L = lua55.LuaRuntime(); L.execute("package.path='%s/app/src/?.lua;'..package.path; D=require('data'); I=require('spriteindex')" % R)
have = lambda n: L.eval("I['%s'] ~= nil" % n)
need = []
for k, t in L.execute("local o={} for k,c in pairs(D.CARDS) do o[k]=c.type end return o").items():
    need += ['handpic_' + k, 'cardview_' + k] + (['ally_' + k] if t == 'ally' else [])
for k, a in L.execute("local o={} for k,f in pairs(D.FOES) do o[k]=(D.FOE_ART[k] or f.art or k)..'|'..(D.FOE_BIG[k] or f.art or k) end return o").items():
    l, b = a.split('|'); need += ['lane_' + l, 'big_' + b]
need += ['lane_' + k for k in L.execute("local o={} for k in pairs(D.BOSS) do o[k]=1 end return o").keys()]
need += [h + s for h in L.execute("local o={} for k in pairs(D.HEROES) do o[k]=1 end return o").keys() for s in ('_head72', '_196')]
bad += ['not packed: ' + n for n in need if not have(n)]
src = ''.join(open(os.path.join(R, 'app', 'src', f)).read() for f in ('ui.lua', 'runui.lua'))
import re
bad += ['drawn but not packed: ' + n for n in re.findall(r"L\.(?:try_)?sprite\('(\w+)',", src) if not have(n)]
n = 0
lst = os.path.join(R, 'Marginalia art asset list detailed.csv')
for x in csv.DictReader(open(lst, encoding='utf-8-sig')):
    k = {'ally_warren': 'ally_kit', 'ally_greening': 'ally_sapling'}.get(x['File key'], x['File key']).replace('book_worm', 'bookworm'); n += 1
    a = cv2.imread(os.path.join(R, 'art', 'ink', 'png', k + '.png'), 0)
    if a is None: bad.append('no picture: ' + k)
    elif a.shape[::-1] != ((250, 138) if k.startswith('cardview_') else (int(x['Width']), int(x['Height']))): bad.append('size: %s %s' % (k, a.shape[::-1]))
print('%d pictures needed by the game, %d rows on the asset list' % (len(set(need)), n))
print('all ok' if not bad else '\n'.join(bad)); sys.exit(bool(bad))
