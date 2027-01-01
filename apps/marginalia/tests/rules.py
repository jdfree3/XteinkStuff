"""The 1.0 rules checked against their card text: new cards, relics, challenges and Marginal Notes.
python3 tests/rules.py"""
import os
import sys; sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'tools'))
from lua32 import lua55
HERE = os.path.dirname(os.path.abspath(__file__))
L = lua55.LuaRuntime(unpack_returned_tuples=True)
L.execute("package.path='%s/../app/src/?.lua;'..package.path" % HERE)
BOT = open(os.path.join(HERE, 'bot.lua')).read()
print(L.execute(BOT + r'''
local C = require('combat'); local D = require('data'); local Run = require('run'); local ser = require('ser')
local errs, n = {}, 0
local function eq(what, got, want) n = n + 1; if got ~= want then errs[#errs + 1] = what .. ': got ' .. tostring(got) .. ', want ' .. tostring(want) end end
-- a fight with an empty hand, plenty of ink and foes of 100 health that do not hit back
local function F(o)
  o = o or {}
  D.set_hero(o.hero or 'gloss', o.second or 'gilt')
  local S = C.new({ deck = o.deck or D.starter('gall', 'gilt'), foes = o.foes or { 'pipe_monkey', 'pipe_monkey', 'pipe_monkey' }, seed = o.seed or 5,
                    hero_key = o.hero or 'gloss', kind = o.kind or 'skirmish', relics = o.relics, ch = o.ch, vials = o.vials, hero = o.hp and { hp = o.hp, max = 70 } or nil })
  if not o.keep then for l = 1, 3 do local f = S.foes[l]; if f then f.hp, f.max, f.barbed = 100, 100, 0; f.pattern = nil end end S.hand = {}; S.hero.ink = 9 end
  return S
end
local function play(S, key, lane, up) table.insert(S.hand, 1, { key = key, up = up or false, id = 900 + #S.hand }); local ok, why = C.play(S, 1, lane); if not ok then errs[#errs + 1] = key .. ' not played: ' .. tostring(why) end return ok end
local function has_key(list, k) local c = 0 for _, x in ipairs(list) do if x.key == k then c = c + 1 end end return c end
local S
-- neutral
S = F(); S.hand = { { key = 'stain' }, { key = 'stain' }, { key = 'strike' } }; play(S, 'blotter'); eq('blotter ward', S.hero.ward, 5); eq('blotter hand', #S.hand, 1); eq('blotter erased', #S.erased, 2)
S = F(); play(S, 'mendicant', 1); eq('mendicant', S.found_leaf, 3)
S = F(); play(S, 'sling', 1, true); eq('sling', S.foes[1].hp, 92); eq('sling erased', has_key(S.erased, 'sling'), 1)
S = F(); play(S, 'hourglass'); eq('hourglass draw', #S.hand, 1); eq('hourglass ink', S.ink_next, 2)
S = F(); play(S, 'almanac'); eq('almanac pending', S.pending and #S.pending.cards, 4); C.resolve(S); eq('almanac draw', #S.hand, 2)
S = F(); S.discard = { { key = 'strike' }, { key = 'strike' } }; local d0 = #S.draw; play(S, 'ouroboros'); eq('ouroboros draw', #S.hand, 3); eq('ouroboros piles', #S.draw + #S.discard, d0 + 2 - 3)
S = F(); S.turn = 4; play(S, 'golem', 2); eq('golem', S.allies[2].atk, 6)
S = F(); play(S, 'chimera', 2); local a = S.allies[2]; eq('chimera', a.guard or not a.wet or a.barbed == 3, true)
-- gilt
S = F(); play(S, 'herald', 1); eq('herald fetch', #S.hand, 1); eq('herald is ally', D.def(S.hand[1]).type, 'ally')
S = F(); play(S, 'buckler'); eq('buckler', S.hero.ward * 10 + #S.hand, 41)
S = F(); play(S, 'tilt', 1); eq('tilt', S.foes[1].hp, 94); S.hero.ward = 1; play(S, 'tilt', 1); eq('tilt ward', S.foes[1].hp, 84)
S = F({ hp = 40 }); play(S, 'benediction'); eq('benediction', S.hero.hp, 44)
S = F(); play(S, 'sentinel', 1); play(S, 'phalanx', 1); eq('phalanx', S.allies[1].hp, 9)
S = F(); play(S, 'vigil'); eq('vigil', S.hero.ward, 5); eq('vigil next', S.ward_next, 5)
S = F(); S.foes[1].hp = 5; play(S, 'tithe', 1); eq('tithe', S.found_leaf, 12)
S = F(); play(S, 'crozier', 1); eq('crozier', S.foes[1].faded * 10 + S.hero.ward, 26)
S = F(); S.hero.ward = 7; play(S, 'archangel', 2); eq('archangel', S.hero.ward, 14)
S = F(); play(S, 'coronation'); S.hero.ward = 10; C.end_turn(S); local dmg = 300 - S.foes[1].hp - S.foes[2].hp - S.foes[3].hp; eq('coronation', dmg, 5)
S = F(); play(S, 'standard'); play(S, 'sentinel', 1); play(S, 'sentinel', 2); for l = 1, 3 do S.foes[l].intent = { k = 'defend', n = 1 } end C.end_turn(S); eq('standard', S.hero.ward, 4)
S = F({ hp = 30 }); play(S, 'pilgrim', 1); S.foes = { false, false, S.foes[3] }; local h = S.hero.hp; S.foes[3].faded = 0; S.foes[3].intent = { k = 'defend', n = 1 }; C.end_turn(S); eq('pilgrim', S.hero.hp, h + 1)
-- verdigris
S = F(); play(S, 'acorn', 1, true); eq('acorn', S.allies[1].flourish, 2)
S = F(); play(S, 'den_mother', 2); eq('den mother', (S.allies[1] and 1 or 0) + (S.allies[3] and 1 or 0), 2); play(S, 'ivy'); eq('ivy', S.hero.ward, 12); play(S, 'bite'); eq('bite', S.foes[2].hp, 98)
S = F(); play(S, 'adder', 1); play(S, 'bite'); eq('adder', S.foes[1].faded, 1)
S = F(); play(S, 'foxglove', 1); play(S, 'strike', 1); eq('foxglove', S.foes[1].hp, 91)
S = F(); play(S, 'dormouse', 1); S.allies[1].hp = 1; play(S, 'hibernate', 1); eq('hibernate', S.allies[1].hp, 4); eq('hibernate atk', S.allies[1].atk, 3); play(S, 'overgrowth', 1); eq('overgrowth', S.allies[1].atk * 10 + S.allies[1].hp, 68)
S = F(); play(S, 'thicket'); play(S, 'dormouse', 1); eq('thicket', S.allies[1].barbed, 2)
S = F(); play(S, 'dormouse', 1); play(S, 'dormouse', 3); play(S, 'wild_goose', 2); play(S, 'bite'); eq('wild goose', S.foes[2].hp, 94)
S = F(); play(S, 'dormouse', 1); play(S, 'graft', 1); eq('graft', S.allies[1].atk, 5); C.end_turn(S); eq('graft ends', S.allies[1] and S.allies[1].atk or 1, 1)
S = F(); play(S, 'magpie', 1); play(S, 'dormouse', 1); eq('magpie', S.ink_next, 1)
-- vermilion
S = F(); play(S, 'cinder', 1); play(S, 'cinder', 1); eq('cinder', 300 - S.foes[1].hp - S.foes[2].hp - S.foes[3].hp, 4)
S = F(); play(S, 'flint'); eq('flint', 300 - S.foes[1].hp - S.foes[2].hp - S.foes[3].hp, 9)
S = F(); play(S, 'sear', 1); eq('sear', S.foes[1].hp * 10 + S.foes[1].torn, 951)
S = F(); play(S, 'cauterize'); eq('cauterize', S.hero.ward, 5); S.hero.ward = 0; S.hero.hp = 10; play(S, 'cauterize'); eq('cauterize fervor', S.hero.ward, 10)
S = F(); play(S, 'tinder'); play(S, 'stoke'); eq('stoke', S.burn, 14)
S = F(); play(S, 'dormouse', 1); play(S, 'fever'); eq('fever', S.allies[1].atk, 4)
S = F(); play(S, 'torchbearer', 1); eq('torchbearer', S.burn, 5)
S = F(); S.foes[1].hp = 3; local ink = S.hero.ink; play(S, 'hellmouth', 1); eq('hellmouth', S.hero.ink, ink)
S = F({ hp = 20 }); play(S, 'contrition'); eq('contrition', S.hero.hp, 26)
S = F(); play(S, 'wildfire'); play(S, 'tinder'); play(S, 'tinder'); C.end_turn(S); eq('wildfire', S.burn, 4)
S = F({ hp = 20 }); play(S, 'seraph', 1); eq('seraph', S.allies[1].atk * 10 + S.allies[1].hp, 87)
S = F(); play(S, 'scapegoat', 1); local h1 = S.hero.hp; play(S, 'sentinel', 1); eq('scapegoat', S.hero.hp, h1 - 2)
-- gall
S = F(); play(S, 'asterisk', 1); eq('asterisk', #S.hand, 0); play(S, 'asterisk', 1); eq('asterisk gloss', #S.hand, 1)
S = F(); play(S, 'bookplate'); play(S, 'bookplate'); eq('bookplate', S.hero.ward, 14)
S = F(); play(S, 'scrivener', 1); play(S, 'asterisk', 1); eq('scrivener', S.hero.ward, 2)
S = F(); S.hand = { { key = 'strike' }, { key = 'strike' }, { key = 'strike' } }; play(S, 'tally', 1); eq('tally', S.foes[1].hp, 94)
S = F(); S.hand = { { key = 'strike' }, { key = 'strike' }, { key = 'strike' } }; play(S, 'fresh_sheet'); eq('fresh sheet', #S.hand, 3)
S = F(); play(S, 'asterisk', 1); play(S, 'parrot', 1); eq('parrot', #S.hand, 2)
S = F(); play(S, 'asterisk', 1); play(S, 'rebuttal', 1); eq('rebuttal', S.foes[1].faded, 2)
S = F(); S.hand = { { key = 'strike' } }; play(S, 'concordance'); eq('concordance', #S.hand, 6)
S = F(); play(S, 'abacus'); local i0 = S.hero.ink; play(S, 'asterisk', 1); play(S, 'asterisk', 1); eq('abacus', S.hero.ink, i0 + 1)
S = F(); play(S, 'monkey_scribe', 1); for l = 1, 3 do S.foes[l].intent = { k = 'defend', n = 1 } end C.end_turn(S); eq('ape scribe', has_key(S.hand, 'asterisk'), 1)
S = F(); play(S, 'strike', 1); play(S, 'ibid'); eq('ibid', S.foes[1].hp, 88)
S = F(); S.hand = { { key = 'ibid' } }; eq('ibid alone', (C.playable(S, 1)), false)
S = F(); play(S, 'dormouse', 1); play(S, 'fair_copy', 1); eq('fair copy', has_key(S.hand, 'dormouse'), 1); eq('fair copy cost', C.cost(S, S.hand[1]), 0)
S = F(); play(S, 'asterisk', 1); play(S, 'asterisk', 1); play(S, 'magnum_opus', 2); eq('magnum opus', S.foes[2].hp, 94)
S = F(); play(S, 'great_owl', 1); for l = 1, 3 do S.foes[l].intent = { k = 'defend', n = 1 } end C.end_turn(S); S.hand = { { key = 'strike' } }; eq('great owl', C.cost(S, S.hand[1]), 0)
-- lampblack
S = F(); play(S, 'soot'); eq('soot', S.foes[1].blot + S.foes[2].blot + S.foes[3].blot, 6)
S = F({ hp = 20 }); play(S, 'leech', 1); play(S, 'bite'); eq('leech', S.hero.hp, 21)
S = F(); play(S, 'blackletter', 1); play(S, 'dregs', 1); play(S, 'blackletter', 1); eq('blackletter', S.foes[1].hp, 85)
S = F(); S.hand = { { key = 'strike' } }; play(S, 'crumple'); eq('crumple', S.pending and S.pending.mode, 'erase'); C.resolve(S, 1); eq('crumple erased', #S.hand, 0)
S = F(); play(S, 'plague_rat', 1); play(S, 'dormouse', 1); eq('plague rat', S.foes[1].blot + S.foes[2].blot + S.foes[3].blot, 4)
S = F(); play(S, 'evil_eye', 1); eq('evil eye', S.foes[1].faded * 10 + S.foes[1].torn, 21)
S = F(); play(S, 'dregs', 1); play(S, 'shroud', 1); eq('shroud', S.hero.ward, 8); play(S, 'bleed_through', 1); eq('bleed', S.foes[1].blot * 100 + S.foes[2].blot * 10 + S.foes[3].blot, 666)
S = F(); play(S, 'ghoul', 1); S.hand = { { key = 'strike' } }; play(S, 'crumple'); C.resolve(S, 1); eq('ghoul', #S.hand, 1)
S = F(); play(S, 'memento_mori'); S.foes[1].hp = 1; local i1 = S.hero.ink; play(S, 'strike', 1); eq('memento', S.hero.ink, i1 - 1 + 1); eq('memento draw', #S.hand, 1)
S = F(); play(S, 'carrion_crow', 1); S.foes[1].hp = 1; play(S, 'strike', 1); eq('carrion crow', S.allies[1].atk, 4)
S = F(); play(S, 'tar_pot'); play(S, 'dregs', 1); C.end_turn(S); eq('tar pot', S.foes[1].blot, 4)
S = F(); S.hand = { { key = 'strike' }, { key = 'strike' } }; play(S, 'black_page'); eq('black page', S.foes[2].hp, 92)
-- relics in fights
local function R(k, o) o = o or {}; o.relics = { [k] = true }; return F(o) end
S = R('sharpened_nib'); play(S, 'strike', 1); eq('nib', S.foes[1].hp, 91)
S = R('thick_parchment'); play(S, 'parry'); eq('parchment', S.hero.ward, 8)
S = R('goose_feather', { keep = true }); eq('goose', #S.hand, 7)
S = R('inkstone', { keep = true }); eq('inkstone', S.hero.ink, 3)
S = R('snail_shell'); S.foes = { false, false, S.foes[3] }; S.foes[3].intent = { k = 'attack', dmg = 5 }; S.foes[3].faded = 0; local hh = S.hero.hp; C.end_turn(S); eq('snail shell', S.hero.hp, hh)
S = R('glass_stopper', { hp = 20, vials = { 'gold_leaf' } }); C.use_vial(S, 1); eq('stopper', S.hero.hp, 24)
S = R('silver_bell', { kind = 'boss', foes = { false, 'gryphon', false }, keep = true }); eq('bell', S.foes[2].faded, 2)
S = R('beetle_brooch'); play(S, 'dormouse', 1); play(S, 'dormouse', 2); eq('brooch', S.allies[1].atk * 10 + S.allies[2].atk, 31)
S = R('thorn_ring'); play(S, 'dormouse', 1); eq('ring', S.allies[1].barbed, 1)
S = R('tin_whistle', { keep = true }); eq('whistle', S.allies[2] and S.allies[2].key, 'kit')
S = R('oak_gall', { keep = true }); eq('oak gall', S.foes[1].blot, 2)
S = R('cork_stopper'); S.hero.ink = 5; C.end_turn(S); eq('cork', S.hero.ink, 3 + 2)
S = R('heralds_horn'); play(S, 'dormouse', 1); eq('horn', S.allies[1].wet, false)
S = R('falconers_glove'); play(S, 'dormouse', 1); play(S, 'bite'); eq('glove', S.foes[1].hp, 98)
S = R('ember_jar'); play(S, 'tinder'); eq('ember', S.burn, 6)
S = R('cinnabar_cake', { hp = 40 }); eq('cake', C.fervor(S), true)
S = R('wyrm_tooth'); play(S, 'dormouse', 1); play(S, 'dormouse', 2); play(S, 'dormouse', 3); eq('tooth', 300 - S.foes[1].hp - S.foes[2].hp - S.foes[3].hp, 6)
S = R('reading_stone'); for _ = 1, 4 do S.draw[#S.draw + 1] = { key = 'strike' } end play(S, 'almanac'); eq('stone', #S.pending.cards, 6)
S = R('spare_quill'); play(S, 'strike', 1); eq('spare quill', #S.hand, 2)
S = R('black_feather'); play(S, 'soot'); eq('feather', S.foes[1].blot, 3)
S = R('palimpsest_strip'); play(S, 'dregs', 1); eq('strip', S.hero.ward, 3)
S = R('titivillus_sack'); eq('sack', C.cost(S, { key = 'stain' }), 0)
S = R('nesting_box'); play(S, 'dormouse', 1); play(S, 'dormouse', 1); eq('nest', #S.hand, 1)
S = R('golden_bough'); play(S, 'dormouse', 1); eq('bough', S.allies[1].flourish, 1)
S = R('angels_trumpet'); S.foes[1].hp = 1; local i2 = S.hero.ink; play(S, 'strike', 1); eq('trumpet', S.hero.ink, i2)
S = R('echo_bell'); play(S, 'strike', 1); play(S, 'strike', 1); eq('echo', S.foes[1].hp, 82)
S = R('silent_bell'); eq('silent bell', C.power_ok(S), false); C.end_turn(S); eq('silent bell ink', S.hero.ink, 4)
S = R('overgrown_page', { keep = true }); eq('overgrown', S.allies[1].key .. tostring(S.allies[2]) .. S.allies[3].key, 'kitfalsekit')
S = R('crown_of_nettles', { hp = 30, keep = true }); eq('nettles', S.hero.hp, 27)
S = R('unwriters_quill'); S.draw = {}; S.discard = { { key = 'strike' }, { key = 'strike' } }; C.drawcards(S, 1); eq('quill', has_key(S.draw, 'stain') + has_key(S.hand, 'stain'), 1)
S = R('paw_print'); play(S, 'dormouse', 1); for l = 1, 3 do S.foes[l].intent = { k = 'attack', dmg = 9 }; S.foes[l].faded = 0 end C.end_turn(S); eq('paw', S.allies[1] and S.allies[1].hp, 1)
S = R('ivy_crown'); play(S, 'sentinel', 1); play(S, 'archangel', 3); for l = 1, 3 do S.foes[l].intent = { k = 'defend', n = 1 } end C.end_turn(S); eq('ivy crown', S.allies[1].atk, 2)
S = R('long_quill'); for _ = 1, 3 do for l = 1, 3 do S.foes[l].intent = { k = 'defend', n = 1 } end S.hero.hp = 70; C.end_turn(S) end eq('long quill', S.hero.ink, 6)
S = R('bone_folder', { hero = 'escargot' }); C.power(S); eq('bone folder', S.hero.ward, 8)
S = R('dragon_scale'); for l = 1, 3 do S.foes[l].intent = { k = 'attack', dmg = 5 }; S.foes[l].faded = 0 end local h3 = S.hero.hp; C.end_turn(S); eq('scale', h3 - S.hero.hp, 12)
S = R('blotting_paper'); S.draw = { { key = 'stain' } }; C.drawcards(S, 1); eq('blotting', S.hero.ward, 4)
-- challenges in fights
S = F({ ch = { thick_hides = true }, keep = true, foes = { false, 'gryphon', false }, kind = 'boss' }); eq('thick hides', S.foes[2].hp, 127)
S = F({ ch = { dry_well = true }, keep = true }); eq('dry well', S.hero.ink, 1)
S = F({ ch = { faint_intents = true }, keep = true }); local _, t = C.intent(S.foes[1], S); eq('faint', t:find('?', 1, true) ~= nil, true); C.end_turn(S)
S = F({ ch = { fierce_margins = true }, keep = true, foes = { false, 'mad_abbot', false }, kind = 'elite' }); local f = S.foes[2]; eq('fierce', f.gilded == 2 or f.barbed == 3 or f.hp > 88, true)
S = F({ ch = { second_author = true }, keep = true, foes = { false, 'blot', false }, kind = 'boss' }); S.foes[2].hp = 1; S.hand = {}; S.hero.ink = 9; play(S, 'strike', 2)
local guard = 0
while not S.over and guard < 60 do guard = guard + 1; local ff = S.foes[2]; if ff then ff.hp, ff.ward = 1, 0; S.hero.hp = 70; S.hero.ink = 9; S.hand = {}; S.pending = nil; play(S, 'strike', 2) end; if S.foes[2] and S.foes[2].key == 'editor' then S.saw = true end; if not S.over then C.end_turn(S) end end
eq('second author', S.saw, true); eq('second author ends', S.over, 'win')
-- runs: relics, rewards, challenges
-- a Marginal Note that ends in a fight brings the foes of its picture, in every Volume (0.12.0)
for _, q in ipairs({ { 'pulpit', 2, 'faithful_goose', 'mitred_fox' }, { 'toll', 2, 'toll_troll', false } }) do
  local last = 0
  for v = 1, 3 do
    local X = Run.new(5, 'thistle', nil, { lv = {} }); local seen = {}; Run.on_see = function(kind, k) if kind == 'foe' then seen[k] = true end end
    X.volume = v; X.phase = 'event'; X.event = { key = q[1], stage = 'choose' }; Run.choose(X, D.EVENTS[q[1]].choices[q[2]][3])
    eq(q[1] .. ' fights', X.phase, 'combat'); local F, sum = X.fight, 0
    for l = 1, 3 do local f = F.foes[l]; if f then sum = sum + D.FOES[f.key].hp; eq(q[1] .. ' face', D.FOES[f.key].note, true) end end
    eq(q[1] .. ' left', F.foes[1].name, D.FOES[q[3]].name); eq(q[1] .. ' middle', F.foes[2] and F.foes[2].name or false, q[4] and D.FOES[q[4]].name or false)
    eq(q[1] .. ' stronger in each Volume', sum > last, true); last = sum; eq(q[1] .. ' remembered', seen[q[3]], true); eq(q[1] .. ' no second entry', seen[q[3] .. '_2'] or seen[q[3] .. '_3'], nil)
    F.over = 'win'; Run.after_fight(X); eq(q[1] .. ' relic', X.reward.relic ~= nil, true); eq(q[1] .. ' title', X.reward.title, q[1] == 'pulpit' and 'The sermon is over' or 'The toll is waived'); Run.on_see = nil
  end
end
-- the second ink comes after Volume I (0.11.0)
do
  for _, hk in ipairs(D.HERO_ORDER) do
    local X = Run.new(91, hk, nil, { lv = {} }); local own = D.HEROES[hk].ink
    eq(hk .. ' one ink', X.second, false); eq(hk .. ' ten cards', #X.deck, 10)
    local function inks(n) local seen = {} for i = 1, n do X.reward = nil; X.phase = 'map'
      for _, k in ipairs(Run.card_offer(X, 'skirmish', 3)) do seen[D.CARDS[k].ink] = (seen[D.CARDS[k].ink] or 0) + 1 end end return seen end
    local a = inks(60); local b = 0 for k, n in pairs(a) do if k ~= own and k ~= 'neu' then b = b + n end end
    eq(hk .. ' no other ink in Volume I', b, 0); eq(hk .. ' some neutral', (a.neu or 0) > 5, true)
    Run.open_shop(X); for _, c in ipairs(X.shop.cards) do local k = D.CARDS[c.key].ink; eq(hk .. ' shop I', k == own or k == 'neu', true) end
    local of = Run.ink_offer(X); eq(hk .. ' offer', of[1] ~= of[2] and of[1] ~= own and of[2] ~= own, true)
    X = ser.decode(ser.encode(X)); D.set_hero(X.hero, X.second); eq(hk .. ' saved', X.second, false); eq(hk .. ' same offer', Run.ink_offer(X)[1], of[1])
    eq(hk .. ' takes it', Run.choose_ink(X, of[1]), true); eq(hk .. ' only once', Run.choose_ink(X, of[2]), false)
    eq(hk .. ' ally', X.deck[11].key, D.STARTER_ALLY[of[1]]); Run.next_volume(X)
    for i = 1, 30 do local n = 0 for _, k in ipairs(Run.card_offer(X, 'skirmish', 3)) do if D.CARDS[k].ink == of[1] then n = n + 1 end end eq(hk .. ' one of the second ink', n >= 1, true) end
    Run.open_shop(X); local n = 0 for _, c in ipairs(X.shop.cards) do if D.CARDS[c.key].ink == of[1] then n = n + 1 end end eq(hk .. ' shop II', n, 2)
  end
end
local function X0(o) local X = Run.new((o and o.seed) or 77, 'escargot', 'verd', o); return X end
local X = X0(); X.leaf = 60; Run.give_relic(X, 'pedlars_purse'); eq('purse', X.leaf, 180); Run.give_relic(X, 'fine_sand'); eq('sand', X.max, 88); Run.give_relic(X, 'masters_proof'); local ups = 0 for _, c in ipairs(X.deck) do if c.up then ups = ups + 1 end end eq('proof', ups, 5)
Run.give_relic(X, 'monks_vow'); eq('vow', Run.add_leaf(X, 50), 0)
X = X0({ ch = { heavy_tome = true, wounded_start = true } }); eq('tome', #X.deck, 11); eq('wounded', X.hp, 60)
X = X0(); X.phase = 'candle'; X.candle = { done = false }; X.hp = 10; eq('rest', Run.rest(X), 24)
X = X0({ ch = { short_candles = true } }); X.candle = { done = false }; X.hp = 10; Run.give_relic(X, 'candle_stub'); eq('short rest', Run.rest(X), 24); eq('done', X.candle.done, true)
X = X0(); Run.give_relic(X, 'twin_candle'); X.candle = { done = false }; X.hp = 10; Run.rest(X); eq('twin', X.candle.done, false); Run.revise(X, 1); Run.candle_used(X, 'revise'); eq('twin done', X.candle.done, true)
local function win(X, kind) local fo = kind == 'boss' and D.BOSS[X.boss].foes or { false, 'margin_snail', false }
  X.fight = C.new({ deck = X.deck, foes = fo, seed = 3, hero = { hp = X.hp, max = X.max }, hero_key = X.hero, relics = Run.relic_set(X), vials = X.vials, kind = kind, name = 't' }); X.fight.over = 'win'; X.phase = 'combat'; Run.after_fight(X) end
X = X0(); win(X, 'skirmish'); eq('three cards', #X.reward.cards, 3); Run.give_relic(X, 'inkwell'); Run.give_relic(X, 'iron_gall_inkhorn'); win(X, 'elite'); eq('inkwell', #X.reward.cards, 3); local d4 = D.CARDS[X.reward.cards[3]].ink; eq('third ink', d4 ~= 'gilt' and d4 ~= 'verd' and d4 ~= 'neu', true)
X = X0({ ch = { lean_pickings = true } }); win(X, 'boss'); eq('lean', #X.reward.cards, 2)
X = X0(); Run.give_relic(X, 'misprinted_plate'); Run.give_relic(X, 'magpie_nest'); win(X, 'skirmish'); eq('redraw', Run.redraw(X), true); eq('redraw once', Run.redraw(X), false); local lf = X.leaf; Run.finish_reward(X); eq('magpie', X.leaf, lf + 20)
X = X0(); Run.give_relic(X, 'saints_knuckle'); X.hp = 20; win(X, 'elite'); eq('knuckle', X.hp, 35)
-- locks: with every ink at level 0 nothing locked is offered
local lv = { gilt = 0, verd = 0, verm = 0, gall = 0, lamp = 0 }
X = X0({ lv = lv }); for _ = 1, 60 do for _, k in ipairs({ 'skirmish', 'elite', 'boss' }) do X.volume = 1; X.phase = 'combat'; win(X, k); for _, c in ipairs(X.reward.cards) do if D.CARDS[c].lock then errs[#errs + 1] = 'locked card offered: ' .. c end end if X.reward.relic and D.RELICS[X.reward.relic].lock then errs[#errs + 1] = 'locked relic ' .. X.reward.relic end end Run.open_shop(X); for _, it in ipairs(X.shop.cards) do if D.CARDS[it.key].lock then errs[#errs + 1] = 'locked shop card ' .. it.key end end for _, it in ipairs(X.shop.relics) do if D.RELICS[it.key].lock then errs[#errs + 1] = 'locked shop relic' end end end
-- every Marginal Note, every choice, in every Volume, saved and loaded between steps
local ne = 0
for _, k in ipairs(D.EVENT_POOL) do
  for ci, c in ipairs(D.EVENTS[k].choices) do
    for v = 1, 3 do for seed = 1, 6 do
      local ok, e = pcall(function()
        local X = Run.new(seed * 91 + v, D.HERO_ORDER[seed % 5 + 1], seed % 2 == 0 and D.HERO_ORDER[seed % 5 + 1] ~= 'cinnabar' and 'verm' or (D.HERO_ORDER[seed % 5 + 1] ~= 'gloss' and 'gall' or 'gilt'))
        X.volume = v; X.leaf = 100
        X.event = { key = k, stage = 'choose' }; X.phase = 'event'
        if not Run.choice_ok(X, c[3]) then return end
        assert(Run.choose(X, c[3]))
        X = assert(ser.decode(ser.encode(X)))
        if X.phase == 'combat' then while not X.fight.over and X.fight.turn < 60 do bot_turn(X.fight) end if not X.fight.over then X.fight.over = 'lose' end; Run.after_fight(X); if X.phase == 'reward' then if k ~= 'duel' then assert(X.reward.relic, 'no relic for the brawl') end Run.finish_reward(X) end return end
        if X.event.stage == 'pick' then
          local m = 0
          for i = 1, #X.deck do if m < X.event.pick.count and Run.pick_ok(X, X.event.pick.why, i) then X.event.pick.chosen[i] = true; m = m + 1 end end
          X = assert(ser.decode(ser.encode(X)))
          assert(Run.finish_pick(X), 'pick not finished')
        end
        assert(X.event.stage == 'result', 'stage ' .. X.event.stage)
        local r = X.event.result
        assert(not r:find('[{}]') and not r:find('by nothing') and not r:find('^nothing'), 'unfilled: ' .. r)
        assert(X.hp >= 1 and X.hp <= X.max, 'health')
        for _, cc in ipairs(X.deck) do assert(D.CARDS[cc.key]) end
        ne = ne + 1
      end)
      if not ok then errs[#errs + 1] = k .. ' choice ' .. ci .. ': ' .. tostring(e) end
    end end
  end
end
if #errs == 0 then return 'checks ' .. n .. ', notes taken ' .. ne .. '\nall ok' end
return table.concat(errs, '\n', 1, math.min(#errs, 40)) .. '\n' .. #errs .. ' errors of ' .. n
'''))
