"""Milestone 2 walkthrough: every run page through the real UI, with outcomes forced in Lua so it
stays quick. python3 apps/marginalia/tests/runwalk.py OUTDIR
Renders the map, combat in a run (Vials), the reward, Reliquary, Candle and Revise, Pedlar and
removal, each event, the duel, the boss and its relics, the Volume I page, a death, the menu, and a
save written, read back and resumed in a fresh harness. Fails on any error drawn on screen."""
import sys, os
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, '..', '..', '..', 'tools'))
from harness import Harness
out = sys.argv[1] if len(sys.argv) > 1 else '/tmp/runwalk'
os.makedirs(out, exist_ok=True)
BUILD = os.path.join(HERE, '..', 'build')
h = Harness(BUILD)
bad = []


def shot(name, hh=None):
    hh = hh or h
    n = hh.render(os.path.join(out, name + '.png'))
    err = hh.L.eval('tostring(__TEST.api.err())')
    pics = sum(1 for op in hh.ops if op[0] == 'image')
    print('%-18s %4d draw commands, %d pictures, phase %s%s' % (name, n, pics, hh.L.eval('__TEST.api.S.run and __TEST.api.S.run.phase'),
                                                              '' if err == 'nil' else '  ERROR ' + err))
    if err != 'nil': bad.append(name)
    if n > 900: bad.append(name + ' draw count')
    if pics > 6: bad.append(name + ' pictures')
    return n


def lua(s): return h.L.execute(s)
def ev(s): return h.L.eval(s)


lua('X = nil; function RX() return __TEST.api.S.run end')
lua('__TEST.api.M.open_all()')                    # nothing new opens here (tests/meta.py covers that)
lua('__TEST.api.D.AMBUSH = 0')                    # events stay events here; ambushes are tested below
shot('title')
h.tap(256, 445); shot('heroes')                    # Begin a Run: choose a hero
h.press('Begin')
if ev('RX().second') is not False or ev('#RX().deck') != 10: bad.append('a run begins with one ink and ten cards')
shot('chapter1'); h.press('Turn')                    # the chapter heading
shot('map')
assert ev('__TEST.api.S.screen') == 'run'


def go_type(t, extra=''):
    """Turn the next reachable node into type t, select it and press Go."""
    lua('''local X = RX(); local Run = __TEST.api.Run
      local ids = {} for id in pairs(Run.reachable(X)) do ids[#ids+1] = id end
      table.sort(ids, function(a,b) return tostring(a) < tostring(b) end)
      if ids[1] == 'boss' and '%s' ~= 'B' then
        X.at = nil; ids = {} for id in pairs(Run.reachable(X)) do ids[#ids+1] = id end
        table.sort(ids, function(a,b) return tostring(a) < tostring(b) end)
      end
      NEXT = ids[1]
      if NEXT ~= 'boss' then X.map.nodes[NEXT].t = '%s' end''' % (t, t) + extra)
    h.draw()
    if ev('NEXT') == 'boss': x, y = 240, 110
    else:
        x, y = ev('(function() local x, y = __TEST.api.RU.node_screen(NEXT); return math.floor(x) end)()'), \
               ev('(function() local x, y = __TEST.api.RU.node_screen(NEXT); return math.floor(y) end)()')
    h.tap(x, y); h.draw(); h.tap(x, y)


def win():
    lua('local F = RX().fight; for l=1,5 do F.foes[l] = false end; F.over = "win"')


# a skirmish with Vials
go_type('S')
lua('RX().fight.vials = { "vermilion", "gall", "green" }')
shot('combat')
lua('__TEST.api.S.view = { kind = "hero" }'); shot('hero'); lua('__TEST.api.S.view = nil')
lua('__TEST.api.S.view = { kind = "card", card = { id = 1, key = "hart" } }'); shot('cardview'); lua('__TEST.api.S.view = nil')
h.tap(67, 16); shot('vial_selected')               # Vermilion: tap a foe
fl = ev('(function() local F = RX().fight; for l=1,3 do if F.foes[l] then return l end end end)()')
h.tap([80, 240, 400][fl - 1], 120); shot('vial_used')
lua('local F = RX().fight; F.hero.ink = 9')
win(); h.draw(); lua('if RX().reward then RX().reward.vial = nil end')   # the cards sit lower when a Vial is offered
shot('reward')
h.tap(240, 340); shot('reward_card_sel')            # middle card
h.press('Take '); shot('reward_taken')
h.press('Continue'); shot('map2')

go_type('T'); shot('chest'); h.press('Take'); shot('chest_taken'); h.press('Continue')
go_type('C'); shot('candle')
h.press('Revise'); shot('revise_deck')               # Revise
h.tap(60, 110); shot('revise_sel'); h.press('Revise'); shot('candle_done'); h.press('Continue')
go_type('P'); lua('RX().leaf = 600'); shot('pedlar')
h.tap(75, 240); shot('pedlar_sel'); h.press('Buy'); shot('pedlar_bought')
h.tap(400, 410); h.press('Choose a card'); shot('remove_deck'); h.tap(60, 110); h.press('Strike'); shot('pedlar_removed')
h.press('Leave')                                       # Leave
for key in ['monk', 'misprint', 'spring', 'cage', 'margin']:
    go_type('N', '\n RX().seen = {} ; for _, k in ipairs(__TEST.api.D.EVENT_POOL) do if k ~= "%s" then RX().seen[k] = true end end' % key)
    shot('event_' + key)
    lua('X0 = RX().event.key')
    # choose the first available choice through Run.choose, then follow its stage in the UI
    lua('''local X = RX(); local E = __TEST.api.D.EVENTS[X.event.key]
      for _, ch in ipairs(E.choices) do if __TEST.api.Run.choice_ok(X, ch[3]) and ch[3] ~= 'leave' then __TEST.api.Run.choose(X, ch[3]); break end end''')
    if ev('RX().event and RX().event.stage') == 'pick':
        shot('event_%s_pick' % key); h.tap(240, 757); shot('event_%s_deck' % key)
        lua('''local X = RX(); local p = X.event.pick; p.chosen = {}
          local n = 0
          for i = 1, #X.deck do if n < p.count and __TEST.api.Run.pick_ok(X, p.why, i) then p.chosen[i] = true; n = n + 1 end end
          __TEST.api.S.rv = nil; __TEST.api.Run.finish_pick(X)''')
    shot('event_%s_result' % key)
    lua('if RX().phase == "event" then __TEST.api.Run.leave(RX()) end')
    if ev('RX().phase') != 'map': bad.append('event %s did not end' % key)
# an ambush, then the Reading Lamp stops them
lua('__TEST.api.D.AMBUSH = 100')
lua('local X = RX(); for i = #X.relics, 1, -1 do if X.relics[i] == "reading_lamp" then table.remove(X.relics, i) end end')
go_type('N'); shot('ambush')
if ev('RX().phase') != 'combat': bad.append('no ambush at 100 percent')
win(); h.draw(); h.press('Skip')
lua('table.insert(RX().relics, "reading_lamp")')
go_type('N'); shot('lamp_event')
if ev('RX().phase') != 'event': bad.append('Reading Lamp did not stop the ambush')
h.tap(240, 757); lua('__TEST.api.Run.leave(RX())')
lua('__TEST.api.D.AMBUSH = 0')
# the duel
go_type('N', '\n RX().seen = {} ; for _, k in ipairs(__TEST.api.D.EVENT_POOL) do if k ~= "duel" then RX().seen[k] = true end end')
lua('__TEST.api.Run.choose(RX(), "duel"); __TEST.api.S.fight = RX().fight')
shot('duel'); win(); shot('duel_reward'); h.press('Skip')
# the run menu, deck and relics
h.draw(); h.tap(460, 16); shot('menu'); h.press('Your deck'); shot('deck'); h.back(); h.tap(460, 16); h.press('Relics'); shot('relics'); h.press('Close')
# save, read back in a fresh harness, resume
lua('__TEST.api.RU.save()')
saved = ev('store.run')
print('save size', len(saved), 'bytes')
h2 = Harness(BUILD)
h2.L.execute('store.run = ...', saved) if False else h2.L.globals().store.__setitem__('run', saved)
shot('title_continue', h2)
h2.tap(256, 445); shot('resumed', h2)
if h2.L.eval('__TEST.api.S.run.floor') != ev('RX().floor'): bad.append('resume floor')
# the boss
lua('local X = RX(); for _, id in ipairs(X.map.order) do if X.map.nodes[id].f == X.map.floors then X.at = id end end; X.floor = X.map.floors')
go_type('B'); shot('boss_intro'); lua('__TEST.api.S.view = nil'); shot('boss')
win(); shot('boss_reward'); h.press('Take'); shot('boss_relic_taken')
h.press('Skip'); h.draw()                              # Skip the card
shot('cleared')
if ev('RX().phase') != 'cleared': bad.append('not cleared')
if ev('store.run') is None: bad.append('no save between Volumes')
# milestone 3: Volume II and III, the Blot and its second phase, the win
# the second ink (0.11.0): Back leaves the page, the offer stays the same, a saved run comes back to it
h.press('Choose a second ink'); shot('inks'); o1 = ev('table.concat(__TEST.api.Run.ink_offer(RX()), ",")'); h.back(); shot('cleared_again'); h.press('Choose a second ink')
if ev('table.concat(__TEST.api.Run.ink_offer(RX()), ",")') != o1: bad.append('offer changed')
h.tap(150, 400); shot('ink_chosen'); n0 = ev('#RX().deck'); h.press('Take'); shot('chapter2')
if ev('RX().second') != o1.split(',')[1] or ev('#RX().deck') != n0 + 1 or ev('RX().deck[#RX().deck].key') != ev('__TEST.api.D.STARTER_ALLY[RX().second]'): bad.append('second ink not taken')
h.press('Turn'); shot('vol2_map')
if ev('RX().volume') != 2: bad.append('not Volume II')
go_type('S'); shot('vol2_skirmish'); win(); h.draw(); h.press('Skip'); h.draw(); h.tap(240, 757)
go_type('E'); shot('vol2_elite'); win(); h.draw(); h.press('Skip'); h.draw(); h.tap(240, 757)
for boss in ('bestiarist', 'leviathan', 'wyvern_twins'):
    lua('local X = RX(); X.boss = "%s"; for _, id in ipairs(X.map.order) do if X.map.nodes[id].f == X.map.floors then X.at = id end end; X.floor = X.map.floors' % boss)
    shot('map_' + boss)
    go_type('B'); shot('intro_' + boss); lua('__TEST.api.S.view = nil'); shot('boss_' + boss)
    if boss != 'wyvern_twins':
        lua('local X = RX(); X.fight = nil; X.phase = "map"; __TEST.api.S.fight = nil')
win(); h.draw(); h.press('Take'); h.draw(); h.press('Skip'); h.draw()
shot('cleared2')
h.press('Turn'); shot('chapter3'); h.press('Turn'); shot('vol3_map')
if ev('RX().volume') != 3: bad.append('not Volume III')
go_type('S'); shot('vol3_skirmish'); win(); h.draw(); h.press('Skip'); h.draw(); h.tap(240, 757)
go_type('E'); shot('vol3_elite'); win(); h.draw(); h.press('Skip'); h.draw(); h.tap(240, 757)
lua('local X = RX(); for _, id in ipairs(X.map.order) do if X.map.nodes[id].f == X.map.floors then X.at = id end end; X.floor = X.map.floors')
go_type('B'); shot('intro_blot'); lua('__TEST.api.S.view = nil'); shot('boss_blot')
lua('local F = RX().fight; F.foes[2] = false; F.foes[4].hp = 5; F.vials = { "vermilion" }; __TEST.api.C.use_vial(F, 1, 4)')
shot('blot_down')
if not ev('RX().fight.foes[4] and RX().fight.foes[4].down'): bad.append('the Blot did not lie still')
# the turn is played out by taps; the Unwriter stands up in it and shows itself before the next one
lua('__TEST.api.U.cfg.manual = true'); h.press('End Turn'); h.draw()
for _ in range(20):
    if not ev('RX().fight.res and true'): break
    h.tap(240, 600); h.draw()
shot('unwriter_page')
if ev('RX().fight.foes[4] and RX().fight.foes[4].key') != 'unwriter': bad.append('no second phase')
if ev('__TEST.api.S.view and __TEST.api.S.view.kind') != 'foe': bad.append('the Unwriter did not show itself')
lua('__TEST.api.S.view = nil; __TEST.api.U.cfg.manual = false')
for t in range(1, 6): lua('local F = RX().fight; F.turn = F.undone + %d; F.hero.hp = 60' % t); shot('undone%d' % t)
win(); h.draw(); shot('won')
if ev('RX().phase') != 'won': bad.append('not won')
if ev('store.run') is not None: bad.append('save not removed at the end')
# a death
h.tap(240, 757); shot('results'); h.tap(240, 690); shot('heroes_again')
if ev('__TEST.api.S.screen') != 'heroes': bad.append('no new run after the results')
h.press('Begin'); h.draw(); h.press('Turn'); shot('new_run_map')
go_type('S'); lua('local F = RX().fight; F.hero.hp = 0; F.over = "lose"'); shot('dead')
print('FAILED: ' + ', '.join(bad) if bad else 'all ok')
sys.exit(1 if bad else 0)
