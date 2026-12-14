"""Each hero in a fight: hero select, a fight with new ink cards in hand, the hero power selected
(targeted powers ask for a lane), the hero page, and the choose a card screen.
python3 tests/heroes.py [OUTDIR]"""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/mheroes'
os.makedirs(out, exist_ok=True)
bad = []
HANDS = {
    'escargot': ['bastion', 'halo', 'oath', 'gold_leaf', 'cathedral'],
    'thistle': ['fox_cub', 'nettle', 'badger', 'root_bind', 'wild_hunt'],
    'cinnabar': ['scorch', 'underline', 'salamander', 'phoenix', 'red_wrath'],
    'gloss': ['footnote', 'owl_scribe', 'codex', 'lectern', 'recopy'],
    'scraper': ['seep', 'grave_moth', 'unwrite', 'vellum', 'hollow_monk'],
}
SECOND = {'escargot': 'verm', 'thistle': 'gall', 'cinnabar': 'lamp', 'gloss': 'gilt', 'scraper': 'verd'}
for hero, hand in HANDS.items():
    h = Harness(os.path.join(HERE, '..', 'build'))
    def shot(name):
        h.render(os.path.join(out, name + '.png'))
        n = h.render(os.path.join(out, name + '.png'))
        err = h.L.eval('tostring(__TEST.api.err())')
        print('%-24s %4d draw commands%s' % (name, n, '' if err == 'nil' else '  ERROR ' + err))
        if err != 'nil' or n > 1000: bad.append(name)
    h.draw()
    h.L.execute('''local A = __TEST.api
      A.S.pick_hero, A.S.pick_ink = '%s', '%s'
      A.S.screen = 'run'; A.RU.new_run('%s', '%s')
      local X = A.S.run
      A.Run.enter(X, (function() for id in pairs(A.Run.reachable(X)) do return id end end)())''' % (hero, SECOND[hero], hero, SECOND[hero]))
    h.L.execute('''local A = __TEST.api; local X = A.S.run
      if X.phase ~= 'combat' then X.map.nodes[X.at].t = 'S'; X.phase = 'map'; X.at = nil
        local id = (function() for i in pairs(A.Run.reachable(X)) do return i end end)()
        X.map.nodes[id].t = 'S'; A.Run.enter(X, id) end''')
    h.L.execute('''local A = __TEST.api; local F = A.S.run.fight
      F.hand = {} for i, k in ipairs({ %s }) do F.hand[i] = { id = 900 + i, key = k, up = false } end
      F.hero.ink = 6''' % ','.join("'%s'" % k for k in hand))
    shot(hero + '_combat')
    h.tap(400, 386); shot(hero + '_power')                 # the power button
    if h.L.eval('__TEST.api.S.psel') :
        h.tap(80, 288 if hero == 'thistle' else 120); shot(hero + '_power_used')
    h.L.execute('__TEST.api.S.view = { kind = "hero" }'); shot(hero + '_page'); h.L.execute('__TEST.api.S.view = nil')
    if hero == 'gloss':
        h.L.execute('local A = __TEST.api; local F = A.S.run.fight; A.S.sel = nil; F.hero.ink = 6; F.hand[#F.hand + 1] = { id = 990, key = "recopy", up = false }')
        h.draw()
        h.L.execute('local A = __TEST.api; local F = A.S.run.fight; A.C.play(F, #F.hand, nil)')
        shot('gloss_pick_hand')
print('all ok' if not bad else 'FAILED ' + ', '.join(bad))
