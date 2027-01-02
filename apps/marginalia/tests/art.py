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
    need += ['handpic_' + k, 'mid_' + k, 'cardview_' + k] + (['ally_' + k] if t == 'ally' else [])
for k, a in L.execute("local o={} for k,f in pairs(D.FOES) do o[k]=(D.FOE_ART[k] or f.art or k)..'|'..(D.FOE_BIG[k] or f.art or k) end return o").items():
    l, b = a.split('|'); need += ['lane_' + l, 'big_' + b]
need += ['lane_' + k for k in L.execute("local o={} for k in pairs(D.BOSS) do o[k]=1 end return o").keys()]
need += [h + s for h in L.execute("local o={} for k in pairs(D.HEROES) do o[k]=1 end return o").keys() for s in ('_head80', '_196', '_240', '_292')]
need += ['loom_' + k for k in ('gryphon', 'reynard', 'questing_beast', 'bestiarist', 'leviathan', 'wyvern_left', 'wyvern_right', 'blot', 'editor')] + ['unw_rays%d%s' % (z, q) for z in range(6) for q in 'ab'] + ['unw_h%s%s' % (n, q) for n in 'abcdefghij' for q in 'mw'] + ['unw_%s%s%s' % (sd, n, q) for sd in 'lr' for n in 'abcdef' for q in 'mw'] + ['ribbon_bar', 'b_relic']
need += ['rar_%s%d' % (k, z) for k in 'scur' for z in (0, 1)]
# whoever can stand in the lane of a boss
need += ['mini_' + k for k in L.execute('''local o={} local function put(k) if k and k~='blank' then o[D.FOES[k].art or k]=1 end end
  for _,b in pairs(D.BOSS) do for l=1,3 do put(b.foes[l]) end end for _,f in pairs(D.FOES) do if f.boss then for _,e in ipairs(f.pattern) do if e.k=='summon' then if e.foe~='vol2' then put(e.foe) end for _,k in ipairs(e.kin or {}) do put(k) end end end end end
  for _,k in ipairs(D.VOL2_COMMONS) do put(k) end return o''').keys()]
need += ['blank_' + k for k, t in L.execute("local o={} for k,c in pairs(D.CARDS) do o[k]=c.type end return o").items() if t == 'ally']
need += ['rl_' + k for k in L.execute("local o={} for k in pairs(D.RELICS) do o[k]=1 end return o").keys()]
# every chapter and ending begins with a letter that is drawn
need += ['cap_' + c for c in set(L.execute("local o={} local function f(t) for _,v in pairs(t) do if type(v)=='table' then f(v) elseif type(v)=='string' then o[#o+1]=v:sub(1,1) end end end f(require('lore').CHAPTER) f(require('lore').ENDING) return o").values()) if c.isupper()]
bad += ['not packed: ' + n for n in need if not have(n)]
src = ''.join(open(os.path.join(R, 'app', 'src', f)).read() for f in ('ui.lua', 'runui.lua', 'library.lua'))
import re
bad += ['drawn but not packed: ' + n for n in re.findall(r"L\.(?:try_)?sprite\('(\w+)',", src) if not have(n)]
n = 0
lst = os.path.join(R, 'Marginalia art asset list detailed.csv')
# sizes that changed after the list was made (0.10.0)
NEW = lambda k, w, h: (250, 138) if k.startswith('cardview_') else (112, 76) if k.startswith('ally_') else (112, 96) if k == 'fallen_foe' or k.startswith('lane_') and (w, h) == (84, 84) else (w, h)
for x in csv.DictReader(open(lst, encoding='utf-8-sig')):
    if x['File key'].startswith('rar_') or x['File key'] in ('big_unwriter', 'lane_unwriter', 'cover'): continue           # drawn anew in 0.13.0
    if x['File key'].endswith('_head72'): x['File key'] = x['File key'].replace('72', '80'); x['Width'] = x['Height'] = 80
    k = {'ally_warren': 'ally_kit', 'ally_greening': 'ally_sapling'}.get(x['File key'], x['File key']).replace('book_worm', 'bookworm'); n += 1
    a = cv2.imread(os.path.join(R, 'art', 'ink', 'png', k + '.png'), 0)
    if a is None: bad.append('no picture: ' + k)
    elif a.shape[::-1] != NEW(k, int(x['Width']), int(x['Height'])): bad.append('size: %s %s' % (k, a.shape[::-1]))
print('%d pictures needed by the game, %d rows on the asset list' % (len(set(need)), n))
print('all ok' if not bad else '\n'.join(bad)); sys.exit(bool(bad))
