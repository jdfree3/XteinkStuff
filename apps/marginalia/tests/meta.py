"""The 1.0 pages and records on the real build: chapter headings, endings, results, the Library, challenges, the seed,
news, unlocking. Screens are saved as PNG. python3 apps/marginalia/tests/meta.py [OUTDIR]"""
import os, sys
H_ = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(H_, '..', '..', '..', 'tools'))
from harness import Harness
B = os.path.join(H_, '..', 'build'); O = (sys.argv[1] if len(sys.argv) > 1 else '/tmp/mmeta').rstrip('/') + '/'; os.makedirs(O, exist_ok=True)
bad = []; N = 0
def shot(h, n):
    global N
    c = h.render(O + n + '.png'); e = h.L.eval('tostring(__TEST.api.err())'); f = h.L.eval('__TEST.api.L.read_fail')
    m = h.L.eval('__TEST.api.L.missed')
    if e != 'nil' or f or c > 1000 or m: bad.append((n, c, e, f, m))
    N += 1
def check(what, ok):
    if not ok: bad.append(what)
SETUP = "A=__TEST.api; S=A.S; D=A.D; Run=A.Run; M=A.M; D.AMBUSH=0"
def new():
    h = Harness(B); h.draw(); h.L.execute(SETUP); return h
h = new(); ev = h.L.eval; do = h.L.execute
check('title', ev('S.screen') == 'title')
# sealed heroes on a new device, and no challenge open
h.press('Begin a Run'); h.draw(); check('heroes page', ev('S.screen') == 'heroes')
h.tap(240, 74); shot(h, 'heroes_sealed'); h.tap(310, 747); h.draw(); check('sealed hero cannot be chosen', ev('S.screen') == 'heroes')
h.tap(48, 74); shot(h, 'heroes_open')
h.press('Challenges'); shot(h, 'challenges_locked')
do("for _,k in ipairs({'thick_hides','dry_well','heavy_tome','fierce_margins','wounded_start','second_author'}) do M.get().ch[k]=true end"); h.draw()
h.tap(240, 120); h.draw(); h.tap(240, 94 + 57 * 2 + 20); h.draw(); h.tap(240, 94 + 57 * 9 + 20); shot(h, 'challenges')
check('three on', ev('M.count(S.pick_ch)') == 3); h.tap(240, 694); shot(h, 'seed_pad')
for x, y in ((136, 240), (240, 240), (136, 330)): h.tap(x, y); h.draw()
shot(h, 'seed_typed'); h.tap(240, 757); h.draw(); check('seed', ev('S.pick_seed') == 124); h.tap(240, 757); shot(h, 'heroes_ready'); check('back with the heroes', ev('S.screen') == 'heroes')
h.press('Begin'); shot(h, 'chapter_escargot_1'); check('chapter', ev('S.run.phase') == 'chapter'); check('seed used', ev('S.run.seed') == 124)
check('challenges in the run', ev('S.run.ch.thick_hides and S.run.ch.dry_well and S.run.ch.second_author') is True)
# leave from the chapter page and come back
h.back(); h.draw(); shot(h, 'chapter_menu'); h.press('Save and leave'); h.draw(); check('title again', ev('S.screen') == 'title'); h.press('Continue'); h.draw(); check('back on the chapter', ev('S.run.phase') == 'chapter')
h.press('Turn'); shot(h, 'map1'); check('map', ev('S.run.phase') == 'map')
# news between pages
do("S.run.stats.top_spells=4; S.run.stats.quick=true; M.check(S.run)"); shot(h, 'news_hero'); h.press('Continue'); shot(h, 'map_after_news')
do("M.get().ch={}; M.check(S.run)"); shot(h, 'news_challenge'); h.press('Continue'); h.draw()
# every chapter heading and ending
do('M.open_all()')
for hero in ('escargot', 'thistle', 'cinnabar', 'gloss', 'scraper'):
    for v in (1, 2, 3):
        do("S.run.hero='%s'; S.run.second=D.HEROES['%s'].ink=='verd' and 'gilt' or 'verd'; D.set_hero(S.run.hero,S.run.second); S.run.volume=%d; S.run.phase='chapter'; M.news={}" % (hero, hero, v)); shot(h, 'chapter_%s_%d' % (hero, v))
    for ink in ('gilt', 'verm', 'gall', 'verd', 'lamp'):
        if ev("D.HEROES['%s'].ink" % hero) == ink: continue
        do("S.run.hero='%s'; S.run.second='%s'; D.set_hero(S.run.hero,S.run.second); S.run.volume=3; S.run.floor=15; S.run.phase='won'; S.run.result=nil; S.endpage=nil; M.reset({v=1,pages={}}) M.finish(S.run)" % (hero, ink)); shot(h, 'ending_%s_%s' % (hero, ink))
# a win with challenges: seals, Colophon, Pages, levels
do("M.reset({v=1,pages={gilt=15,lamp=45}}); M.get(); local X=S.run; X.hero='escargot'; X.second='lamp'; D.set_hero('escargot','lamp'); X.ch={thick_hides=true,second_author=true}; X.phase='won'; X.volume=3; X.floor=15; X.result=nil; X.leaf=143; X.map.floors=14; X.stats.elites=5; X.relics={'wax_seal','bookweight','cracked_lens','long_quill'}; S.endpage=nil; M.finish(X)")
shot(h, 'win_ending'); h.tap(240, 757); shot(h, 'win_results')
check('pages of a win', ev('S.run.result.pages') == 10 + 12 + 14 + 15 + 10); check('score', ev('S.run.result.total') == (360 + 125 + 300 + 300 + 14) + (360 + 125 + 300 + 300 + 14) * 35 // 100)
check('seals', ev("M.get().seals.escargot.second_author") is True); check('level', ev("M.level('gilt')") == 2 and ev("M.level('lamp')") == 3); check('hist', ev('#M.get().hist') == 1)
h.tap(240, 755); shot(h, 'news_level'); n = 0
while ev('S.screen') == 'news' and n < 20: h.tap(240, 757); h.draw(); n += 1; shot(h, 'news_%02d' % n) if n < 6 else None
check('news end on the title', ev('S.screen') == 'title'); check('news told', n >= 5)
# one hero a run (0.13.0): a run that does all three feats opens one of them, the next run another
do("M.reset({v=1,pages={}}); M.get(); M.news={}; local X=Run.new(8,'thistle',nil,{}); X.volume=3; X.stats.bosses=2; X.stats.top_spells=5; M.check(X); M.check(X)")
check('one hero', ev('M.count(M.get().heroes)') == 3); do("M.news={}; local X=Run.new(9,'thistle',nil,{}); X.volume=3; M.check(X)"); check('another with the next run', ev('M.count(M.get().heroes)') == 4)
do("M.news={}")
# abandon a run from the title: two taps, and it is counted
h.L.execute("A.RU.new_run('thistle',nil,5); S.run.phase='map'; S.run.floor=4; A.RU.save(); S.run=nil; S.screen='title'; S.tsure=nil"); shot(h, 'title_run'); nr = ev('M.get().runs')
h.press('Abandon run'); shot(h, 'title_sure'); check('asks first', ev("store.run") is not None); h.press('Practice'); h.draw(); h.back(); h.draw(); check('asks again', ev('S.tsure') is None)
h.press('Abandon run'); h.draw(); h.press('Tap again'); shot(h, 'title_abandoned'); check('abandoned from the title', ev('S.screen') == 'run' and ev('M.get().runs') == nr + 1 and ev("store.run") is None)
# a loss
h.L.execute("S.run=nil; A.RU.new_run('gloss','verm',5); S.run.phase='dead'; S.run.floor=7; S.run.stats.fights=5; S.run.stats.turns=31; S.endpage=nil; A.RU.save()"); shot(h, 'loss_results')
h.tap(240, 690); n = 0
h.draw()
while ev('S.screen') == 'news' and n < 20: h.tap(240, 757); h.draw(); n += 1
check('new run goes to the heroes', ev('S.screen') == 'heroes')
# abandoning a run
h.L.execute("A.RU.new_run('gloss','verm',5); S.run.phase='map'; S.run.floor=4; S.run.at=nil"); h.draw(); h.back(); h.draw(); h.tap(240, 565); h.draw(); h.tap(240, 565); shot(h, 'abandoned'); check('abandoned counts', ev('M.get().hist[1].quit') is True); check('run gone', ev("store.run") is None); h.tap(240, 755); h.draw()
do("S.screen='title'; S.run=nil; M.news={}")
# the Library
h.draw(); h.press('The Library'); shot(h, 'library')
do("local t=M.get(); for k in pairs(D.CARDS) do t.cards[k]=true end t.cards.phoenix=nil; for _,k in ipairs(A.LB.foe_list()) do t.foes[k]=true end t.foes.editor=nil; for k in pairs(D.RELICS) do if #k%4~=0 then t.relics[k]=true end end t.colo.escargot=4; t.wins.escargot=4")
def lib(p, extra=''): do("S.screen='library'; S.lib={page='%s',n=1%s}" % (p, extra))
lib('heroes'); shot(h, 'lib_hero'); h.tap(240, 670); shot(h, 'lib_colophon'); h.back(); h.draw(); h.tap(395, 757); shot(h, 'lib_hero2'); h.tap(395, 757); shot(h, 'lib_hero_sealed')
lib('inks'); shot(h, 'lib_inks'); h.tap(240, 120); shot(h, 'lib_ink')
lib('cards')
for i in range(1, 14):
    do('S.lib.n=%d' % i); shot(h, 'lib_cards_%02d' % i)
    if i >= ev("(function() local n=0 for _ in pairs(D.CARDS) do n=n+1 end return n end)()") // 16: break
do('S.lib.n=1'); h.draw(); h.tap(60, 130); shot(h, 'lib_card'); h.tap(60, 130); shot(h, 'lib_card_revised'); h.tap(60, 130); h.draw(); check('card closed', ev('S.lib.card') is None)
lib('foes'); shot(h, 'lib_foes'); h.tap(395, 757); shot(h, 'lib_foes2'); h.tap(395, 757); shot(h, 'lib_foes3')
for k in ('margin_snail', 'gryphon', 'leviathan', 'wyvern_left', 'blot', 'editor', 'corrector'): do("S.lib.foe='%s'" % k); shot(h, 'lib_foe_' + k)
lib('relics')
for i in range(1, 9): do('S.lib.n=%d' % i); shot(h, 'lib_relics_%d' % i)
lib('runs'); shot(h, 'lib_runs'); h.tap(240, 130); shot(h, 'lib_run_sel'); h.tap(340, 757); h.draw(); check('seed played again', ev('S.run and S.run.phase') == 'chapter' and ev('S.run.seed') == ev('M.get().hist[1].seed'))
do("S.run=nil; S.screen='title'; A.RU.forget()")
# every Marginal Note, choosing and the result
h.L.execute("A.RU.new_run('escargot','verm',5); S.run.phase='event'")
for k in list(ev('D.EVENT_POOL').values()):
    do("local X=S.run; X.phase='event'; X.vials={}; X.hp=50; X.leaf=100; X.deck={}; for _,c in ipairs(D.starter('gilt','verm')) do X.deck[#X.deck+1]={key=c} end X.event={key='%s',stage='choose'}; S.rv=nil" % k); shot(h, 'note_' + k)
    for i in range(1, 4):
        do("local X=S.run; X.phase='event'; X.fight=nil; X.vials={}; X.hp=50; X.leaf=100; X.deck={}; for _,c in ipairs(D.starter('gilt','verm')) do X.deck[#X.deck+1]={key=c} end X.event={key='%s',stage='choose'}; local c=D.EVENTS['%s'].choices[%d]; if c then Run.choose(X,c[3]) end" % (k, k, i))
        if ev("S.run.phase") == 'event' and ev("S.run.event.stage") == 'result': shot(h, 'note_%s_%d' % (k, i))
# four cards and a redraw; the Twin Candle; settings
do("local X=S.run; X.event=nil; X.fight=nil; X.phase='reward'; X.relics={'misprinted_plate','inkwell','magpie_nest'}; X.reward={kind='skirmish',title='Victory',lines={'The Pressed Flower heals 5.','Found in the fight: 12 leaf.'},leaf=17,cards={'archangel','wildfire','seraph','unicorn'},redraw=true,vial='gall'}"); shot(h, 'reward4'); h.tap(60, 400); shot(h, 'reward4_sel')
do("local X=S.run; X.reward=nil; X.phase='candle'; X.relics={'twin_candle'}; X.hp=30; X.candle={done=false}"); shot(h, 'twin_candle'); h.tap(400, 376); shot(h, 'twin_rested'); check('twin still lit', ev('S.run.candle.done') is False)
do("S.screen='settings'; S.from='title'"); shot(h, 'settings'); h.tap(130, 670); shot(h, 'settings_sure'); h.tap(130, 670); shot(h, 'settings_open'); check('all open', ev('M.all_open()') is True)
# reset the unlocks: the page that asks, keeping everything, then the reset; the run under way opens nothing, the next one does
do("local t=M.get(); t.runs=7; t.best=432; t.wins={escargot=2}; t.cards.raven=true; S.run.phase='map'; S.run.reward=nil; S.run.candle=nil; S.pick_hero='gloss'; S.pick_ch={thick_hides=true}"); before = ev("#M.get().hist")
h.press('Reset unlocks'); shot(h, 'settings_reset'); check('asks first', ev('M.all_open()') is True); h.press('Keep everything'); check('kept', ev('M.all_open()') is True and ev('S.sure') is None); shot(h, 'settings_kept')
h.press('Reset unlocks'); h.draw(); h.back(); check('back keeps', ev('M.all_open()') is True and ev('S.screen') == 'settings'); h.draw()
h.press('Reset unlocks'); h.press('Reset'); shot(h, 'settings_after')
check('reset', ev("M.any_open()") is False and ev("M.hero_open('escargot') and M.hero_open('thistle') and not M.hero_open('gloss') and not M.any_ch() and M.level('gilt')==0 and next(M.get().cards)==nil") is True)
check('records stay', ev("M.get().runs==7 and M.get().best==432 and M.get().wins.escargot==2 and #M.get().hist") == before); check('choices cleared', ev('S.pick_hero==nil and S.pick_ch==nil') is True)
check('written at once', 'raven' not in ev('store.meta') and ev('store.meta').count('=') > 0)
do("local X=S.run; X.volume=3; X.stats.bosses=2; X.stats.top_spells=5; X.stats.rests=9; M.check(X)"); check('the run under way opens nothing', ev("M.hero_open('cinnabar') or M.hero_open('scraper') or M.hero_open('gloss') or M.any_ch()") is False)
do("local X=S.run; X.phase='won'; X.result=nil; X.ch=nil; X.unsealed=nil; M.finish(X)"); check('nor when it is won', ev("M.any_ch()") is False and ev('M.get().runs') == 8 and ev('M.get().skip') is None)
do("local X=Run.new(99,'thistle',nil,{}); X.volume=2; X.stats.bosses=1; M.check(X)"); check('the next one does', ev("M.hero_open('cinnabar')") is True)
do("M.open_all(); S.screen='settings'; S.sure=nil"); h.draw()
# the records come back after a restart
saved = ev('store.meta'); check('meta saved', bool(saved))
h2 = Harness(B); h2.L.globals().store['meta'] = saved; h2.draw(); h2.L.execute(SETUP); check('records read back', h2.L.eval('M.all_open()') is True and h2.L.eval('#M.get().hist') == ev('#M.get().hist'))
print('%d screens, ' % N, 'all ok' if not bad else bad[:8]); sys.exit(bool(bad))
