"""Balance runs with the smart bot (smart.lua), in parallel: win rates by hero and by ink pair, health lost per fight, and how
decks holding each card do. python3 apps/marginalia/tests/balance.py [runs per hero] [seed] [cards]
OPTS='{ ch = { dry_well = true }, lv = {} }' in the environment plays with challenges, or with every ink at level 0."""
import os, sys, time
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'tools'))
from collections import defaultdict
from multiprocessing import Pool
HERE = os.path.dirname(os.path.abspath(__file__))
L = None
HEROES = ['escargot', 'thistle', 'cinnabar', 'gloss', 'scraper']
def init():
    global L
    from lua32 import lua55
    L = lua55.LuaRuntime(unpack_returned_tuples=True)
    L.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE)
    L.execute(open(os.path.join(HERE, 'bot.lua')).read()); L.execute(open(os.path.join(HERE, 'smart.lua')).read())
    if os.environ.get('OPTS'): L.execute('BOT_OPTS = ' + os.environ['OPTS'])
    L.execute(r'''BOT_PICK = 'random'
function one(hero, seed)
  BOT_HERO = hero
  local X, recs = run_one(seed)
  local D = require('data')
  local deck, r, seen = {}, {}, {}
  for _, c in ipairs(X.deck) do if not seen[c.key] then seen[c.key] = true; deck[#deck + 1] = c.key end end
  for _, q in ipairs(recs) do r[#r + 1] = q.kind .. ':' .. q.lost .. ':' .. q.turns .. ':' .. q.over .. ':' .. q.name end
  return table.concat({ X.hero, X.second or 'none', X.phase, X.volume, X.floor, table.concat(deck, ','), table.concat(X.relics, ','), table.concat(r, '|') }, ';')
end''')
def run(a):
    try: return L.globals().one(*a)
    except Exception as e: return 'ERR;%s;%s' % (a, e)
def main():
    n = int(sys.argv[1]) if len(sys.argv) > 1 else 40; s0 = int(sys.argv[2]) if len(sys.argv) > 2 else 1; t0 = time.time()
    jobs = [(h, s0 * 100000 + i * 5 + k) for i in range(n) for k, h in enumerate(HEROES)]
    with Pool(initializer=init) as p: R = p.map(run, jobs, 4)
    er = [r for r in R if r.startswith('ERR')]; print('errors', len(er), er[:2]); R = [r.split(';') for r in R if not r.startswith('ERR')]
    W = defaultdict(lambda: [0, 0, 0, 0]); P = defaultdict(lambda: [0, 0]); F = defaultdict(lambda: [0, 0, 0, 0]); K = defaultdict(lambda: [0, 0]); C = defaultdict(lambda: [0, 0]); Rl = defaultdict(lambda: [0, 0])
    for h, sec, ph, vol, fl, deck, rel, recs in R:
        w = ph == 'won'; a = W[h]; a[0] += 1; a[1] += w; a[2] += int(vol) >= 2; a[3] += int(vol) >= 3; P[h + '+' + sec][0] += 1; P[h + '+' + sec][1] += w
        for c in deck.split(','): C[c][0] += 1; C[c][1] += w
        for c in filter(None, rel.split(',')): Rl[c][0] += 1; Rl[c][1] += w
        for q in recs.split('|'):
            k, lost, t, ov, nm = q.split(':'); f = F[k]; f[0] += 1; f[1] += int(lost); f[2] += int(t); f[3] += ov == 'lose'
            K[nm + ' (' + k + ')'][0] += 1; K[nm + ' (' + k + ')'][1] += ov == 'lose'
    tot = sum(a[1] for a in W.values()); N = sum(a[0] for a in W.values())
    print('%d runs, %.0f%% won, %.0f s' % (N, 100 * tot / N, time.time() - t0))
    for h in HEROES: a = W[h]; print('  %-9s won %3.0f%%   Vol II %3.0f%%   Vol III %3.0f%%' % (h, 100 * a[1] / a[0], 100 * a[2] / a[0], 100 * a[3] / a[0]))
    print('  pairs: ' + ', '.join('%s %.0f' % (k, 100 * v[1] / v[0]) for k, v in sorted(P.items(), key=lambda q: -q[1][1] / q[1][0])))
    for k in sorted(F, key=lambda k: (k[-1], k)): f = F[k]; print('  %-10s %5d fights, %4.1f turns, lost %5.1f health, %4.1f%% deaths' % (k, f[0], f[2] / f[0], f[1] / f[0], 100 * f[3] / f[0]))
    print('  deadliest: ' + ', '.join('%s %.0f%%' % (k, 100 * v[1] / v[0]) for k, v in sorted(K.items(), key=lambda q: -q[1][1] / q[1][0])[:14]))
    if len(sys.argv) > 3:
        from lua32 import lua55
        l = lua55.LuaRuntime(); l.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE); D = l.eval("(require('data'))")
        by = defaultdict(list)
        for c, (m, w) in C.items():
            d = D.CARDS[c]
            if m >= 12 and d: by[d.ink].append((100 * w / m, m, c, d.rar))
        for ink, q in by.items():
            av = sum(a * b for a, b, *_ in q) / sum(b for _, b, *_ in q); print('  %s, average %.0f' % (ink, av)); q.sort(reverse=True)
            print('    ' + ', '.join('%s(%s) %+.0f/%d' % (c, r, a - av, m) for a, m, c, r in q))
        print('  relics: ' + ', '.join('%s %.0f/%d' % (k, 100 * v[1] / v[0], v[0]) for k, v in sorted(Rl.items(), key=lambda q: -q[1][1] / q[1][0]) if v[0] > 11))
if __name__ == '__main__': main()
