-- Content for Volume I: Sir Escargot, the Gilt, Verdigris and neutral cards (with their Revised
-- versions), the Volume I foes, elites and bosses, relics, Vials and Marginal Notes. Numbers follow
-- the design doc; foe health is scaled to the fight lengths the balance bot measures.
-- Card fields: name, ink, type (ally | spell | charm | curse), cost, rar (s c u r), target
-- (none | foe | ally | lane), text (rules; *word* is bold), key (hand card line: {i=icon, t=text}),
-- pic (sprite suffix), atk/hp/kw for allies, fx (effect in combat.lua), n (the effect's number),
-- up (fields that change when Revised), and flags.
local D = {}

-- the five heroes (milestone 3); power.target: none | foe | empty (a lane without an ally)
D.HEROES = {
  escargot = { key = 'escargot', name = 'Sir Escargot', title = 'The Snail Knight', ink = 'gilt', hp = 90,
    power = { name = 'Shell Up', cost = 1, target = 'none', text = 'Gain 7 Ward.' },
    trait = { name = 'Slow and Steady', text = 'At the start of your turn, keep half of your Ward.' } },
  thistle = { key = 'thistle', name = 'Thistle', title = 'The Hare Militant', ink = 'verd', hp = 84,
    power = { name = 'Warren Call', cost = 1, target = 'empty', text = 'Summon a 1/1 Kit in an empty lane.' },
    trait = { name = "Thistle's Muster", text = 'Your Kits are Swift: they strike the turn they arrive.' } },
  cinnabar = { key = 'cinnabar', name = 'Mother Cinnabar', title = 'The Rubricator', ink = 'verm', hp = 74,
    power = { name = 'Red Letter', cost = 1, target = 'foe', text = 'Deal 5 to a foe. Lose 1 health.' },
    trait = { name = 'Burning Hand', text = 'Fervor works at 60 percent health instead of half. Each foe blotted out heals you 2.' } },
  gloss = { key = 'gloss', name = 'Brother Gloss', title = 'The Annotator', ink = 'gall', hp = 72,
    power = { name = 'Annotate', cost = 0, target = 'none', text = 'Proofread 2, then draw 1. Gain 4 Ward.' },
    trait = { name = 'Marginal Notes', text = 'Cards you Retain cost 1 less on your next turn.' } },
  scraper = { key = 'scraper', name = 'The Scraper', title = 'A Palimpsest Ghost', ink = 'lamp', hp = 82,
    power = { name = 'Scrape', cost = 1, target = 'foe', text = 'Apply 4 Blot to a foe. It is Faded 1.' },
    trait = { name = 'Spreading Stain', text = 'When a foe with Blot falls, its Blot moves to the nearest foe.' } },
}
D.HERO_ORDER = { 'escargot', 'thistle', 'cinnabar', 'gloss', 'scraper' }
-- the hero and second ink of the run being played (set by D.set_hero at the start of a run or fight). D.SECOND is false in
-- Volume I: the second ink is chosen when its boss is beaten (0.11.0)
D.HERO = D.HEROES.escargot
D.SECOND = 'verd'
function D.set_hero(key, second)
  D.HERO = D.HEROES[key or 'escargot'] or D.HEROES.escargot
  if second == nil then second = D.HERO.ink == 'verd' and 'gilt' or 'verd' end      -- practice fights
  D.SECOND = second
end
D.INKS = { 'gilt', 'verm', 'gall', 'verd', 'lamp' }
-- each ink's starter ally (in every starting deck of that ink) and a line on how it plays
D.STARTER_ALLY = { gilt = 'squire', verd = 'hedgehog', verm = 'red_imp', gall = 'copyist', lamp = 'wasp' }
D.INK_IDEA = { gilt = 'Order and protection: Ward, Guard and Illumine.', verm = 'Fury and fire: direct damage, Burn, and Fervor at low health.',
  gall = 'Scholarship: cheap spells, Gloss chains, Proofread and Retain.', verd = 'Beasts and growth: Kits, Pack, Flourish and Barbed.',
  lamp = 'Erasure and decay: stacking Blot and Palimpsest.' }
-- the ink symbols of the title medallion, also on the top of each card (0.3.4)
D.INK_ICON = { gilt = 'sun', verm = 'flame', gall = 'quill', verd = 'leaf', lamp = 'drop' }
D.INK_NAME = { gilt = 'Gilt', verd = 'Verdigris', neu = 'Neutral', verm = 'Vermilion', gall = 'Gall', lamp = 'Lampblack' }

D.CARDS = {
  strike = { name = 'Strike', ink = 'neu', type = 'spell', cost = 1, rar = 's', target = 'foe', pic = 'strike', n = 6,
    text = 'Deal 6.', key = { { i = 'sword', t = 'Deal 6' } }, fx = 'strike',
    up = { n = 9, text = 'Deal 9.', key = { { i = 'sword', t = 'Deal 9' } } } },
  parry = { name = 'Parry', ink = 'neu', type = 'spell', cost = 1, rar = 's', target = 'none', pic = 'parry', n = 5,
    text = '*Ward* 5.', key = { { i = 'ward', t = 'Ward 5' } }, fx = 'ward',
    up = { n = 8, text = '*Ward* 8.', key = { { i = 'ward', t = 'Ward 8' } } } },
  candle = { name = 'Candle', ink = 'neu', type = 'spell', cost = 0, rar = 'c', target = 'none', pic = 'candle', erase = true, n = 2,
    text = '*Proofread* 2. Draw 1. *Erase.*', key = { { t = 'Read 2' } }, fx = 'candle',
    up = { n = 4, text = '*Proofread* 4. Draw 1. *Erase.*', key = { { t = 'Read 4' } } } },
  bookworm = { name = 'Bookworm', ink = 'neu', type = 'ally', cost = 2, rar = 'c', target = 'lane', pic = 'bookworm', atk = 2, hp = 3,
    kw = { lastword = 1 }, text = '*Last Word:* draw a card.', key = { { t = 'Last Word' } },
    up = { kw = { lastword = 2 }, text = '*Last Word:* draw 2 cards.' } },
  gargoyle = { name = 'Gargoyle', ink = 'neu', type = 'ally', cost = 3, rar = 'u', target = 'lane', pic = 'gargoyle', atk = 1, hp = 6,
    kw = { guard = true }, text = '*Guard.*', key = { { t = 'Guard' } },
    up = { hp = 8 } },
  redraft = { name = 'Redraft', ink = 'neu', type = 'spell', cost = 1, rar = 'u', target = 'none', pic = 'redraft', erase = true,
    text = 'Return a card from your discard to your hand. *Erase.*', key = { { t = 'Return 1' } }, fx = 'redraft',
    up = { cost = 0 } },
  drake = { name = 'Drake', ink = 'neu', type = 'ally', cost = 5, rar = 'r', target = 'lane', pic = 'drake', atk = 4, hp = 5,
    kw = { sweep = true }, text = 'Its strikes hit every foe.', key = { { t = 'Hits all' } },
    up = { cost = 4 } },
  squire = { name = 'Squire', ink = 'gilt', type = 'ally', cost = 1, rar = 's', target = 'lane', pic = 'squire', atk = 1, hp = 2,
    kw = { guard = true }, text = '*Guard.*', key = { { t = 'Guard' } },
    up = { hp = 3 } },
  gild = { name = 'Gild', ink = 'gilt', type = 'spell', cost = 1, rar = 'c', target = 'ally', pic = 'gild', n = 1,
    text = '*Illumine* 1. *Ward* 4.', key = { { t = '+1/+1' }, { i = 'ward', t = '4' } }, fx = 'gild',
    up = { n = 2, text = '*Illumine* 2. *Ward* 4.', key = { { t = '+2/+2' }, { i = 'ward', t = '4' } } } },
  lantern = { name = 'Lantern', ink = 'gilt', type = 'spell', cost = 0, rar = 'c', target = 'none', pic = 'lantern', retain = true, n = 3,
    text = '*Ward* 3. *Retain.*', key = { { i = 'ward', t = 'Ward 3' } }, fx = 'ward',
    up = { n = 5, text = '*Ward* 5. *Retain.*', key = { { i = 'ward', t = 'Ward 5' } } } },
  shield_wall = { name = 'Shield Wall', ink = 'gilt', type = 'spell', cost = 2, rar = 'c', target = 'none', pic = 'shield_wall', n = 8,
    text = '*Ward* 8. Each *Guard* ally gains +0/+2.', key = { { i = 'ward', t = 'Ward 8' } }, fx = 'shield_wall',
    up = { n = 11, text = '*Ward* 11. Each *Guard* ally gains +0/+2.', key = { { i = 'ward', t = 'Ward 11' } } } },
  paladin = { name = 'Paladin', ink = 'gilt', type = 'ally', cost = 3, rar = 'u', target = 'lane', pic = 'paladin', atk = 2, hp = 4,
    kw = { guard = true }, text = '*Guard. First Word:* Ward 4.', key = { { t = 'Guard' } }, fw = 'ward', n = 4,
    up = { atk = 3, hp = 5, n = 6, text = '*Guard. First Word:* Ward 6.' } },
  heraldry = { name = 'Heraldry', ink = 'gilt', type = 'charm', cost = 2, rar = 'u', target = 'none', pic = 'heraldry',
    text = 'Allies you play enter with +1/+1.', key = { { t = 'Charm' } }, charm = 'heraldry',
    up = { cost = 1 } },
  gilt_lion = { name = 'Gilt Lion', ink = 'gilt', type = 'ally', cost = 4, rar = 'r', target = 'lane', pic = 'gilt_lion', atk = 4, hp = 6,
    kw = { guard = true, lion = true }, text = '*Guard.* When it blocks, gain *Ward* equal to the damage it blocked.', key = { { t = 'Guard' } },
    up = { atk = 5, hp = 7 } },
  bulwark = { name = 'Bulwark', ink = 'gilt', type = 'charm', cost = 2, rar = 'r', target = 'none', pic = 'bulwark',
    text = 'Your *Ward* no longer ends at the start of your turn.', key = { { t = 'Charm' } }, charm = 'bulwark',
    up = { cost = 1 } },
  hedgehog = { name = 'Hedgehog', ink = 'verd', type = 'ally', cost = 1, rar = 's', target = 'lane', pic = 'hedgehog', atk = 1, hp = 2,
    kw = { barbed = 1 }, text = '*Barbed* 1.', key = { { i = 'thorn', t = '1' } },
    up = { hp = 3, kw = { barbed = 2 }, text = '*Barbed* 2.', key = { { i = 'thorn', t = '2' } } } },
  warren = { name = 'Warren', ink = 'verd', type = 'spell', cost = 2, rar = 'c', target = 'none', pic = 'warren',
    text = 'Fill each empty lane with a *Kit*.', key = { { t = 'Kits' } }, fx = 'warren',
    up = { cost = 1 } },
  bramble = { name = 'Bramble', ink = 'verd', type = 'spell', cost = 1, rar = 'c', target = 'ally', pic = 'bramble', n = 3,
    text = 'An ally gains +0/+3 and *Barbed* 3.', key = { { t = '+0/+3' }, { i = 'thorn', t = '3' } }, fx = 'bramble',
    up = { n = 5, text = 'An ally gains +0/+5 and *Barbed* 3.', key = { { t = '+0/+5' }, { i = 'thorn', t = '3' } } } },
  burrow = { name = 'Burrow', ink = 'verd', type = 'spell', cost = 0, rar = 'c', target = 'ally', pic = 'burrow', n = 3,
    text = 'Return an ally to your hand. Gain 3 *Ward.*', key = { { i = 'ward', t = 'Ward 3' } }, fx = 'burrow',
    up = { n = 5, text = 'Return an ally to your hand. Gain 5 *Ward.*', key = { { i = 'ward', t = 'Ward 5' } } } },
  hart = { name = 'Hart', ink = 'verd', type = 'ally', cost = 3, rar = 'u', target = 'lane', pic = 'hart', atk = 3, hp = 4,
    kw = {}, text = '*First Word:* gain +1/+1 for each other ally.', key = { { t = 'Pack' } }, fw = 'pack', n = 1,
    up = { n = 2, text = '*First Word:* gain +2/+2 for each other ally.', key = { { t = 'Pack 2' } } } },
  greening = { name = 'Greening', ink = 'verd', type = 'charm', cost = 2, rar = 'u', target = 'none', pic = 'greening',
    text = 'At the start of your turn, all allies *Flourish* 1.', key = { { t = 'Charm' } }, charm = 'greening',
    up = { cost = 1 } },
  old_oak = { name = 'Old Oak', ink = 'verd', type = 'ally', cost = 5, rar = 'r', target = 'lane', pic = 'old_oak', atk = 3, hp = 9,
    kw = { guard = true, flourish = 2 }, text = '*Guard. Flourish* 2.', key = { { t = 'Guard' } },
    up = { atk = 4, hp = 10 } },
  stampede = { name = 'Stampede', ink = 'verd', type = 'spell', cost = 2, rar = 'r', target = 'none', pic = 'stampede',
    text = 'Every ally strikes now, ignoring *Wet Ink.*', key = { { t = 'All strike' } }, fx = 'stampede',
    up = { cost = 1 } },
  -- curses and tokens
  stain = { name = 'Stain', ink = 'neu', type = 'curse', cost = 1, rar = 'c', target = 'none', pic = 'stain', erase = true,
    text = 'Unplayable. Pay 1 ink to *Erase* it.', key = { { t = 'Erase: 1' } }, fx = 'stain' },
  regret = { name = 'Regret', ink = 'neu', type = 'curse', cost = 0, rar = 'c', target = 'none', pic = 'regret', unplayable = true,
    text = 'Unplayable. It stays in your deck until a Pedlar removes it.', key = { { t = 'Curse' } } },
  smudge = { name = 'Smudge', ink = 'neu', type = 'curse', cost = 0, rar = 'c', target = 'none', pic = 'stain', unplayable = true,
    text = 'When drawn it is *Erased*, and you draw 1 fewer card next turn.', key = { { t = 'Smudge' } } },
  kit = { name = 'Kit', ink = 'verd', type = 'ally', cost = 0, rar = 'c', target = 'lane', pic = 'warren', atk = 1, hp = 1, token = true,
    kw = {}, text = 'A 1/1 Beast summoned by Warren.', key = { { t = 'Kit' } } },
  sapling = { name = 'Sapling', ink = 'verd', type = 'ally', cost = 0, rar = 'c', target = 'lane', pic = 'greening', atk = 3, hp = 3, token = true,
    kw = {}, text = 'A 3/3 ally grown from a Green Vial.', key = { { t = 'Sapling' } } },
}
for _, m in ipairs({ (require('cards3')), (require('cards4')) }) do for k, v in pairs(m) do D.CARDS[k] = v end end
for k, v in pairs(D.CARDS) do v.pic = v.pic or k end
-- the card's rules as played: its Revised version when the card is revised
local UPC = {}
function D.def(c)
  local key, up = c, false
  if type(c) == 'table' then key, up = c.key, c.up end
  local d = D.CARDS[key]
  if not up or not d.up then return d end
  local u = UPC[key]
  if not u then
    u = {}
    for k, v in pairs(d) do u[k] = v end
    for k, v in pairs(d.up) do u[k] = v end
    u.up = nil; u.plus = true; u.base = d
    UPC[key] = u
  end
  return u
end
function D.can_revise(c) return not c.up and D.CARDS[c.key].up ~= nil end
function D.card_name(c) return D.CARDS[c.key].name .. (c.up and '+' or '') end

-- the starting deck: 4 Strike, 4 Parry and the starter ally of the hero's ink twice; with a second ink, one of each ink
function D.starter(hero_ink, second)
  local out = { 'strike', 'strike', 'strike', 'strike', 'parry', 'parry', 'parry', 'parry' }
  out[#out + 1] = D.STARTER_ALLY[hero_ink]
  out[#out + 1] = D.STARTER_ALLY[second or hero_ink]
  return out
end
D.STARTER = D.starter('gilt', 'verd')
-- every card a reward or Pedlar can offer: all but starters, curses and tokens
D.POOL = {}
for k, v in pairs(D.CARDS) do
  if v.rar ~= 's' and v.type ~= 'curse' and not v.token then D.POOL[#D.POOL + 1] = k end
end
table.sort(D.POOL)

------------------------------------------------------------------ foes
-- pattern entries: attack {dmg, hits, blot, pierce, volley}, defend {n}, grow {n}, hex {stain},
-- fade {n}, summon {foe, hp}, steal {n} (also swaps your allies), aim, charge {dmg}, bays {smudge}
D.FOES = {
  margin_snail = { name = 'Margin Snail', hp = 16, barbed = 1,
    pattern = { { k = 'defend', n = 5 }, { k = 'attack', dmg = 8 } } },
  pipe_monkey = { name = 'Pipe Monkey', hp = 18, first = 1,
    pattern = { { k = 'fade', n = 2 }, { k = 'attack', dmg = 6, hits = 2 }, { k = 'attack', dmg = 6, hits = 2 } } },
  hooded_hare = { name = 'Hooded Hare', hp = 16, dash = true,
    pattern = { { k = 'attack', dmg = 10 }, { k = 'attack', dmg = 10 }, { k = 'defend', n = 4 } } },
  creeping_vine = { name = 'Creeping Vine', hp = 16, atk = 5,
    pattern = { { k = 'grow', n = 2 }, { k = 'attack', vine = true } } },
  paper_wasp = { name = 'Paper Wasp', hp = 6, first = 1,
    pattern = { { k = 'attack', dmg = 4, blot = 1 } } },
  inkling = { name = 'Inkling', hp = 13,
    pattern = { { k = 'hex', stain = 1 }, { k = 'attack', dmg = 9 } } },
  -- elites
  hedge_knight = { name = 'Hedge Knight', hp = 54, elite = true, first = 1,
    pattern = { { k = 'attack', dmg = 15 }, { k = 'defend', n = 8 }, { k = 'attack', dmg = 22, pierce = true, lance = true } } },
  snail_squire = { name = 'Snail Squire', hp = 21, guard = true, first = 1,
    pattern = { { k = 'defend', n = 6 }, { k = 'attack', dmg = 7 } } },
  green_man = { name = 'The Green Man', hp = 59, elite = true, first = 1,
    pattern = { { k = 'summon', foe = 'creeping_vine', hp = 9 }, { k = 'attack', dmg = 12, volley = true }, { k = 'attack', dmg = 18 } } },
  -- bosses. Since 0.13.0 they stand behind the lanes and call minions into them: n is how many lanes a call fills, kin or foe
  -- who comes, says and word how the call reads. A boss strikes at a lane it has picked a turn ahead
  gryphon = { name = 'Gryphon of the Gutter', short = 'Gryphon', hp = 66, boss = true, first = 1, gild_half = 2,
    pattern = { { k = 'summon', foe = 'gryphlet', n = 2, says = 'Gryphlets', word = 'Brood' }, { k = 'attack', dmg = 6, volley = true },
                { k = 'attack', dmg = 11, pierce = true, dive = true }, { k = 'defend', n = 12, molt = true } } },
  reynard = { name = 'Reynard the Fox', short = 'Reynard', hp = 67, boss = true, first = 1, escape = true,
    pattern = { { k = 'summon', foe = 'cutpurse', n = 2, says = 'Cutpurses', word = 'Kin' }, { k = 'steal', n = 15 },
                { k = 'attack', dmg = 10, hits = 2 }, { k = 'attack', dmg = 15 } } },
  questing_beast = { name = 'The Questing Beast', short = 'Questing Beast', hp = 94, boss = true, first = 1,
    pattern = { { k = 'summon', foe = 'belly_hound', n = 2, says = 'the hounds in its belly', word = 'Hounds' }, { k = 'aim' },
                { k = 'charge', dmg = 27 }, { k = 'attack', dmg = 13 } } },
  -- their minions
  gryphlet = { name = 'Gryphlet', hp = 9, minion = true, pattern = { { k = 'attack', dmg = 6 }, { k = 'attack', dmg = 7 } } },
  cutpurse = { name = 'Cutpurse', hp = 8, minion = true, pattern = { { k = 'attack', dmg = 6 }, { k = 'attack', dmg = 4, hits = 2 } } },
  grimbert = { name = 'Grimbert', hp = 17, minion = true, pattern = { { k = 'attack', dmg = 8 }, { k = 'defend', n = 6 }, { k = 'attack', dmg = 7 } } },
  belly_hound = { name = 'Belly Hound', hp = 8, minion = true, pattern = { { k = 'attack', dmg = 6 }, { k = 'bays', smudge = 1 }, { k = 'attack', dmg = 7 } } },

  -- Volume II: The Bestiary (milestone 3)
  -- spellhalf: half damage from cards and Vials; hop: jumps to a random open lane before it acts
  blemmye = { name = 'Blemmye', hp = 26, spellhalf = true,
    pattern = { { k = 'defend', n = 8 }, { k = 'attack', dmg = 10 }, { k = 'attack', dmg = 8 } } },
  basilisk_chick = { name = 'Basilisk Chick', hp = 22,
    pattern = { { k = 'gaze', n = 2 }, { k = 'attack', dmg = 10 }, { k = 'attack', dmg = 10 } } },
  bonnacon = { name = 'Bonnacon', hp = 28,
    pattern = { { k = 'attack', dmg = 5, volley = true, blot = 1 }, { k = 'attack', dmg = 11 }, { k = 'defend', n = 7 } } },
  sciapod = { name = 'Sciapod', hp = 20, hop = true,
    pattern = { { k = 'attack', dmg = 12 }, { k = 'attack', dmg = 9 } } },
  manticore_cub = { name = 'Manticore Cub', hp = 23,
    pattern = { { k = 'attack', dmg = 4, hits = 3 }, { k = 'defend', n = 6 }, { k = 'attack', dmg = 4, hits = 3 } } },
  cloister_shade = { name = 'Cloister Shade', hp = 22,
    pattern = { { k = 'hex', stain = 2, into = 'draw' }, { k = 'attack', dmg = 9 }, { k = 'attack', dmg = 9 } } },
  mad_abbot = { name = 'The Mad Abbot', short = 'Mad Abbot', hp = 100, elite = true, first = 1,
    pattern = { { k = 'tax', n = 1, dmg = 13 }, { k = 'attack', dmg = 22 }, { k = 'attack', dmg = 11, hits = 2 }, { k = 'defend', n = 10 } } },
  leucrota = { name = 'Leucrota', hp = 107, elite = true, first = 2,
    pattern = { { k = 'mimic' }, { k = 'attack', dmg = 24 }, { k = 'defend', n = 12 } } },
  bestiarist = { name = 'The Bestiarist', short = 'Bestiarist', hp = 90, boss = true, first = 1,
    pattern = { { k = 'summon', foe = 'vol2', n = 2, pct = 45 }, { k = 'attack', dmg = 18 }, { k = 'attack', dmg = 10, volley = true }, { k = 'defend', n = 14 } } },
  leviathan = { name = 'Leviathan Initial', short = 'Leviathan', hp = 96, boss = true, first = 2,
    pattern = { { k = 'summon', foe = 'coil', n = 2, says = 'its own coils', word = 'Coils' }, { k = 'attack', dmg = 11, volley = true, tidal = true },
                { k = 'attack', dmg = 21 }, { k = 'attack', dmg = 11, hits = 2 } } },
  wyvern_left = { name = 'Wyvern, left head', short = 'Left Head', hp = 45, boss = true, twin = true, first = 1,
    pattern = { { k = 'attack', dmg = 11 }, { k = 'attack', dmg = 7, blot = 2 }, { k = 'defend', n = 9 } } },
  wyvern_right = { name = 'Wyvern, right head', short = 'Right Head', hp = 45, boss = true, twin = true, first = 2,
    pattern = { { k = 'summon', foe = 'hatchling', n = 2, says = 'Hatchlings', word = 'Brood' }, { k = 'attack', dmg = 11 }, { k = 'attack', dmg = 7, blot = 2 } } },
  coil = { name = 'Coil', hp = 12, minion = true, pattern = { { k = 'attack', dmg = 6 }, { k = 'defend', n = 6 }, { k = 'attack', dmg = 7 } } },
  hatchling = { name = 'Hatchling', hp = 9, minion = true, pattern = { { k = 'attack', dmg = 6 }, { k = 'attack', dmg = 4, blot = 1 } } },

  -- Volume III: The Blotted Chapters
  -- split: splits into two small Drips when hit for 8 or more; noblot: Blot does not stick
  drip = { name = 'Drip', hp = 25, split = true,
    pattern = { { k = 'attack', dmg = 11, blot = 1 }, { k = 'attack', dmg = 14 } } },
  drip_small = { name = 'Small Drip', hp = 8, art = 'drip',
    pattern = { { k = 'attack', dmg = 7, blot = 1 }, { k = 'attack', dmg = 9 } } },
  strikethrough = { name = 'Strikethrough', hp = 45,
    pattern = { { k = 'defend', n = 10, cancel = true }, { k = 'attack', dmg = 20 }, { k = 'attack', dmg = 20 } } },
  erratum = { name = 'Erratum', hp = 40,
    pattern = { { k = 'errata', n = 1 }, { k = 'attack', dmg = 19 }, { k = 'attack', dmg = 19 } } },
  ink_hound = { name = 'Ink Hound', hp = 40,
    pattern = { { k = 'attack', dmg = 15, fullpierce = true }, { k = 'attack', dmg = 7, hits = 2 } } },
  the_unwritten = { name = 'The Unwritten', short = 'Unwritten', hp = 37,
    pattern = { { k = 'attack', dmg = 15, unward = true }, { k = 'attack', dmg = 18 } } },
  the_smear = { name = 'The Smear', short = 'Smear', hp = 60, noblot = true,
    pattern = { { k = 'defend', n = 12 }, { k = 'attack', dmg = 20 } } },
  corrector = { name = 'The Corrector', short = 'Corrector', hp = 157, elite = true, first = 1,
    pattern = { { k = 'erase' }, { k = 'attack', dmg = 38 }, { k = 'attack', dmg = 18, hits = 2 }, { k = 'defend', n = 14 } } },
  index = { name = 'The Index', short = 'Index', hp = 141, elite = true, first = 1,
    pattern = { { k = 'summon', foe = 'slain', one = true }, { k = 'attack', dmg = 32 }, { k = 'attack', dmg = 20, volley = true } } },
  blot = { name = 'The Blot', short = 'Blot', hp = 124, boss = true, phase2 = 'unwriter', first = 1,
    pattern = { { k = 'summon', foe = 'drip_small', n = 2, says = 'Small Drips', word = 'Drips' }, { k = 'attack', dmg = 22, volley = true }, { k = 'attack', dmg = 44 }, { k = 'defend', n = 15 } } },
  -- met only when the Blot falls, and told nowhere before. It writes your fallen allies back as Blanks
  unwriter = { name = 'The Unwriter', short = 'Unwriter', hp = 124, boss = true, rage = 1, first = 1, secret = true,
    pattern = { { k = 'summon', foe = 'blank', n = 2 }, { k = 'errata', n = 1, dmg = 30 }, { k = 'attack', dmg = 43 }, { k = 'attack', dmg = 21, volley = true } } },
  -- atk and hp are the least a Blank has; it takes those of the ally it was, up to three times as much
  blank = { name = 'Blank', hp = 9, atk = 7, minion = true, secret = true, pattern = { { k = 'attack', vine = true } } },
  -- met only in the Marginal Notes that end in a fight (0.12.0); D.brawl_foe gives them the strength of the Volume
  mitred_fox = { name = 'Mitred Fox', hp = 18, first = 1, note = true,
    pattern = { { k = 'fade', n = 1 }, { k = 'attack', dmg = 7 }, { k = 'attack', dmg = 4, hits = 2 } } },
  faithful_goose = { name = 'Faithful Goose', hp = 7, note = true,
    pattern = { { k = 'attack', dmg = 3 }, { k = 'attack', dmg = 4 } } },
  toll_troll = { name = 'Toll Troll', hp = 19, note = true,
    pattern = { { k = 'defend', n = 5 }, { k = 'attack', dmg = 9 }, { k = 'attack', dmg = 6, pierce = true } } },
  clerk_troll = { name = 'Clerk Troll', hp = 13, first = 1, note = true,
    pattern = { { k = 'hex', stain = 1 }, { k = 'attack', dmg = 7 }, { k = 'attack', dmg = 4, hits = 2 } } },
  -- the third phase, only with the Second Author challenge
  editor = { name = 'The Editor', short = 'Editor', hp = 137, boss = true, first = 1, secret = true,
    pattern = { { k = 'summon', kin = { 'erratum', 'strikethrough' }, hp = 16, n = 2, says = 'corrections', word = 'Notes' }, { k = 'erase' },
                { k = 'attack', dmg = 23, volley = true }, { k = 'attack', dmg = 46 } } },
}
-- how many lanes the Unwriter and the Editor fill as they rise
D.RISE_CALLS = 2

-- each card knows its own key (the art for a card is found by its key first, then by its picture)
for k, v in pairs(D.CARDS) do v.ckey = k end

-- skirmish groups by Volume and tier: 'easy' for floors 1 and 2, 'normal' after
D.ENCOUNTERS = {
  { name = 'Monkey, Vine and Inkling', tier = 'normal', foes = { 'pipe_monkey', 'creeping_vine', 'inkling' } },
  { name = 'Snail and Hare', tier = 'normal', foes = { 'margin_snail', false, 'hooded_hare' } },
  { name = 'Paper Wasps', tier = 'normal', foes = { 'paper_wasp', 'paper_wasp', 'paper_wasp' } },
  { name = 'Hare and Inkling', tier = 'normal', foes = { 'hooded_hare', 'inkling', false } },
  { name = 'Snail and Monkey', tier = 'normal', foes = { false, 'margin_snail', 'pipe_monkey' } },
  { name = 'Vine, Snail and Inkling', tier = 'normal', foes = { 'creeping_vine', 'margin_snail', 'inkling' } },
  { name = 'A Margin Snail', tier = 'easy', foes = { false, 'margin_snail', false } },
  { name = 'Two Paper Wasps', tier = 'easy', foes = { 'paper_wasp', false, 'paper_wasp' } },
  { name = 'A Hooded Hare', tier = 'easy', foes = { false, 'hooded_hare', false } },
  { name = 'Vine and Inkling', tier = 'easy', foes = { 'creeping_vine', false, 'inkling' } },
  { name = 'A Pipe Monkey', tier = 'easy', foes = { false, 'pipe_monkey', false } },
  -- Volume II
  { vol = 2, name = 'A Blemmye', tier = 'easy', foes = { false, 'blemmye', false } },
  { vol = 2, name = 'A Sciapod', tier = 'easy', foes = { 'sciapod', false, false } },
  { vol = 2, name = 'A Manticore Cub', tier = 'easy', foes = { false, 'manticore_cub', false } },
  { vol = 2, name = 'Shade and Chick', tier = 'easy', foes = { 'cloister_shade', false, 'basilisk_chick' } },
  { vol = 2, name = 'Blemmye and Sciapod', tier = 'normal', foes = { 'blemmye', false, 'sciapod' } },
  { vol = 2, name = 'Bonnacon and Chick', tier = 'normal', foes = { 'basilisk_chick', 'bonnacon', false } },
  { vol = 2, name = 'Two Manticore Cubs', tier = 'normal', foes = { 'manticore_cub', false, 'manticore_cub' } },
  { vol = 2, name = 'Shade, Blemmye and Chick', tier = 'normal', foes = { 'cloister_shade', 'blemmye', 'basilisk_chick' } },
  { vol = 2, name = 'Bonnacon and Shade', tier = 'normal', foes = { false, 'bonnacon', 'cloister_shade' } },
  { vol = 2, name = 'Sciapods and a Cub', tier = 'normal', foes = { 'sciapod', 'manticore_cub', false } },
  -- Volume III
  { vol = 3, name = 'A Drip', tier = 'easy', foes = { false, 'drip', false } },
  { vol = 3, name = 'An Ink Hound', tier = 'easy', foes = { false, 'ink_hound', false } },
  { vol = 3, name = 'The Unwritten', tier = 'easy', foes = { 'the_unwritten', false, false } },
  { vol = 3, name = 'An Erratum', tier = 'easy', foes = { false, false, 'erratum' } },
  { vol = 3, name = 'Drips and a Hound', tier = 'normal', foes = { 'drip', 'ink_hound', false } },
  { vol = 3, name = 'Strikethrough and Erratum', tier = 'normal', foes = { 'strikethrough', false, 'erratum' } },
  { vol = 3, name = 'The Smear and a Drip', tier = 'normal', foes = { false, 'the_smear', 'drip' } },
  { vol = 3, name = 'Unwritten and Hound', tier = 'normal', foes = { 'the_unwritten', false, 'ink_hound' } },
  { vol = 3, name = 'Smear, Erratum and Drip', tier = 'normal', foes = { 'the_smear', 'erratum', 'drip' } },
  { vol = 3, name = 'Strikethrough and Hound', tier = 'normal', foes = { false, 'strikethrough', 'ink_hound' } },
}
for _, e in ipairs(D.ENCOUNTERS) do e.vol = e.vol or 1 end
-- the foes of a Marginal Note in Volumes II and III: the same faces, stronger. Key_2 and key_3 are foes of their own, so
-- that everything that reads D.FOES shows the right numbers; base is the key they are remembered by
for _, k in ipairs({ 'mitred_fox', 'faithful_goose', 'toll_troll', 'clerk_troll' }) do
  local f = D.FOES[k]
  for v, q in pairs({ [2] = { 9, 5, 3, 2 }, [3] = { 27, 10, 2, 1 } }) do
    local g = { base = k, art = k, pattern = {} }
    for a, b in pairs(f) do if a ~= 'pattern' then g[a] = b end end
    g.hp = f.hp * q[1] // q[2]
    for i, e in ipairs(f.pattern) do
      local o = {}
      for a, b in pairs(e) do o[a] = b end
      if o.dmg then o.dmg = o.dmg * q[3] // q[4] end
      if o.k == 'defend' then o.n = o.n * q[3] // q[4] end
      g.pattern[i] = o
    end
    D.FOES[k .. '_' .. v] = g
  end
end
function D.brawl_foe(k, vol) return k and (vol > 1 and D.FOES[k .. '_' .. vol] and k .. '_' .. vol or k) end
-- the fights of the Notes, for practice
D.BRAWLS = { { name = 'The Congregation', foes = { 'faithful_goose', 'mitred_fox', 'faithful_goose' } }, { name = 'The Dispute', foes = { 'toll_troll', false, 'clerk_troll' } } }
D.ELITES = {
  { name = 'The Hedge Knight', foes = { 'snail_squire', 'hedge_knight', false } },
  { name = 'The Green Man', foes = { false, 'green_man', false } },
  { vol = 2, name = 'The Mad Abbot', foes = { 'manticore_cub', 'mad_abbot', false } },
  { vol = 2, name = 'Leucrota', foes = { false, 'leucrota', 'cloister_shade' } },
  { vol = 3, name = 'The Corrector', foes = { false, 'corrector', false } },
  { vol = 3, name = 'The Index', foes = { false, 'index', false } },
}
for _, e in ipairs(D.ELITES) do e.vol = e.vol or 1 end
-- bosses by Volume; a boss key names the fight (its foes, its picture on the map)
D.BOSSES = { { 'gryphon', 'reynard', 'questing_beast' }, { 'bestiarist', 'leviathan', 'wyvern_twins' }, { 'blot' } }
-- foes: the three lanes, then what stands behind them
D.BOSS = {
  gryphon = { foes = { 'gryphlet', false, 'gryphlet', 'gryphon' } },
  reynard = { foes = { 'grimbert', 'cutpurse', false, 'reynard' } },
  questing_beast = { foes = { 'belly_hound', false, 'belly_hound', 'questing_beast' } },
  bestiarist = { foes = { false, 'cloister_shade', false, 'bestiarist' } },
  leviathan = { foes = { 'coil', false, 'coil', 'leviathan' } },
  wyvern_twins = { name = 'The Wyvern Twins', foes = { 'hatchling', false, 'hatchling', 'wyvern_left', 'wyvern_right' }, note = 'two heads' },
  blot = { foes = { 'drip_small', false, 'drip_small', 'blot' } },
}
for k, b in pairs(D.BOSS) do
  local f = D.FOES[b.foes[4]]
  b.name = b.name or f.name
  b.hp = f.hp
end
-- the picture for a foe or boss key: the lane and large engravings
D.FOE_ART = { wyvern_left = 'wyvern_left', wyvern_right = 'wyvern_right', leviathan = 'leviathan_wide',
  drip_small = 'drip' }
D.FOE_BIG = { wyvern_left = 'wyvern_twins', wyvern_right = 'wyvern_twins', drip_small = 'drip' }
D.VOL_NAME = { 'The Illuminated Wilds', 'The Bestiary', 'The Blotted Chapters' }
D.ROMAN = { 'I', 'II', 'III' }
-- Volume II commons the Bestiarist reads off his pages
D.VOL2_COMMONS = { 'blemmye', 'basilisk_chick', 'bonnacon', 'sciapod', 'manticore_cub', 'cloister_shade' }

------------------------------------------------------------------ relics and Vials
D.RELICS = require('relics')
D.RELIC_POOL, D.BOSS_RELICS, D.INK_RELICS = {}, {}, {}
for k, r in pairs(D.RELICS) do
  if r.rar == 'b' then D.BOSS_RELICS[#D.BOSS_RELICS + 1] = k else D.RELIC_POOL[#D.RELIC_POOL + 1] = k end
  if r.ink then D.INK_RELICS[#D.INK_RELICS + 1] = k end
end
table.sort(D.RELIC_POOL); table.sort(D.BOSS_RELICS); table.sort(D.INK_RELICS)
-- the chance (percent) that a Marginal Note is an ambush: a skirmish instead of an event
D.AMBUSH = 25
D.RELIC_PRICE = { c = 150, u = 200, r = 300 }

D.VIALS = {
  vermilion = { name = 'Vermilion Vial', text = 'Deal 10 to a foe.', target = 'foe' },
  gold_leaf = { name = 'Gold Leaf Vial', text = '*Ward* 12.', target = 'none' },
  gall = { name = 'Gall Vial', text = 'Draw 3.', target = 'none' },
  green = { name = 'Green Vial', text = 'Summon a 3/3 Sapling in an empty lane.', target = 'empty' },
  black = { name = 'Black Vial', text = 'Apply 8 *Blot* to a foe.', target = 'foe' },
  quicksilver = { name = 'Quicksilver', text = 'Gain 2 ink.', target = 'none' },
  clear_water = { name = 'Clear Water', text = '*Erase* every Stain in your hand, then draw that many.', target = 'none' },
}
D.VIAL_POOL = { 'vermilion', 'gold_leaf', 'gall', 'green', 'black', 'quicksilver', 'clear_water' }
D.VIAL_SLOTS = 3

------------------------------------------------------------------ prices and rewards
D.CARD_PRICE = { c = 50, u = 75, r = 150, s = 50 }
D.REVISED = { 0, 10, 15 }                       -- in 100: a card offered after a fight or by the Pedlar is Revised, by Volume
D.VIAL_PRICE = 50
D.LEAF = { skirmish = { 12, 20 }, elite = { 28, 38 }, boss = { 80, 80 } }
D.ODDS = { skirmish = { 60, 34, 6 }, elite = { 40, 45, 15 } }

------------------------------------------------------------------ Marginal Notes (events)
-- each choice: label, the line under it, and an action name for run.lua
D.EVENTS = {
  monk = { name = 'The Drowsy Monk', pic = 'ev_monk',
    text = 'A monk dozes over his copying, quill still in hand. His purse hangs loose at his belt.',
    choices = { { 'Wake him', 'He Revises 2 random cards.', 'monk_wake' },
                { 'Let him sleep', 'Take 40 leaf from his purse. Gain a Regret.', 'monk_rob' },
                { 'Leave', 'Tiptoe past.', 'leave' } } },
  duel = { name = 'A Snail Duel', pic = 'ev_duel',
    text = 'A Margin Snail in a tin helmet bars the path and demands a duel of honour, starter cards only.',
    choices = { { 'Accept', 'Fight a Margin Snail with only your starter cards. Win to gain a rare card.', 'duel' },
                { 'Decline', 'Bow and walk around it.', 'leave' } } },
  misprint = { name = 'The Misprint', pic = 'ev_misprint',
    text = 'A page has been set with the letters jumbled. Whatever you lay on it comes back changed.',
    choices = { { 'One card', 'Transform a card into a random card of the same ink.', 'misprint_one' },
                { 'Two cards', 'Transform 2 cards into random neutral cards.', 'misprint_two' } } },
  spring = { name = 'The Inkwell Spring', pic = 'ev_spring',
    text = 'Ink wells up from a crack in the vellum, cold and bright.',
    choices = { { 'Drink', 'Raise your maximum health by 6.', 'spring_drink' },
                { 'Dip a quill', 'Lose 8 health. Revise a card.', 'spring_dip' },
                { 'Fill a Vial', 'Gain a random Vial.', 'spring_vial' } } },
  cage = { name = 'The Open Cage', pic = 'ev_cage',
    text = 'A gilded cage stands open in the margin. Something inside watches you.',
    choices = { { 'Free the beast', 'Gain a random Verdigris ally card.', 'cage' },
                { 'Keep walking', 'Leave it be.', 'leave' } } },
  margin = { name = "The Author's Margin", pic = 'ev_margin',
    text = 'In the author\'s own hand, a note in the margin. The ink is still wet.',
    choices = { { 'Read the note', 'A page of lore. Heal 10.', 'margin_read' },
                { 'Add a line', 'Remove a card from your deck. Lose 5 maximum health.', 'margin_add' } } },
}
for k, e in pairs((require('events'))) do D.EVENTS[k] = e end
D.EVENT_POOL = {}
for k, e in pairs(D.EVENTS) do D.EVENT_POOL[#D.EVENT_POOL + 1] = k; e.pic = 'ev_' .. k end
table.sort(D.EVENT_POOL)
D.LORE = 'Every book has two stories: the one in the middle of the page, and the one in its margins. '
  .. 'When the Author set down the quill, the margins kept writing. Somewhere past the third Volume, '
  .. 'the ink has begun to spread backwards.'

------------------------------------------------------------------ glossary
D.GLOSS = {
  guard = 'Guard: foe attacks aimed at the lanes beside this ally hit it instead. Volley and Pierce ignore it.',
  ward = 'Ward: prevents the next damage to your hero. It ends at the start of your next turn.',
  barbed = 'Barbed: a unit that strikes or attacks this one takes that much damage.',
  flourish = 'Flourish: at the start of your turn, this ally gains +N attack and +N health.',
  illumine = 'Illumine: an ally gains +N attack and +N health for this fight.',
  lastword = 'Last Word: happens when this ally leaves the board, including by Overwrite.',
  firstword = 'First Word: happens when you play this ally.',
  proofread = 'Proofread: look at the top cards of your draw pile and discard any of them.',
  retain = 'Retain: this card is not discarded at the end of your turn.',
  erase = 'Erase: after use, this card leaves your deck for the rest of the fight.',
  kit = 'Kit: a 1/1 Beast ally token.',
  wet = 'Wet Ink: a newly played ally does not strike this turn.',
  blot = 'Blot: at the start of its side\'s turn, the unit loses that much health, then Blot falls by 1.',
  faded = 'Faded: deals 25 percent less damage while it lasts.',
  pack = 'Pack: counts each other ally on the board.',
  charm = 'Charm: stays in effect for the rest of the fight.',
  overwrite = 'Overwrite: playing an ally onto an occupied lane erases the ally that was there.',
  volley = 'Volley: this attack hits every lane: each ally, or the hero where a lane is empty.',
  pierce = 'Pierce: this attack ignores allies and hits the hero.',
  gilded = 'Gilded: this unit deals that much more damage with each attack.',
  revised = 'Revised: an upgraded card, made at a Candle or found in Volumes II and III. A + follows its name.',
  fervor = 'Fervor: bonus text that works while your health is at or below half.',
  burn = 'Burn: deal that much damage to each foe at the start of your next turn, then Burn ends.',
  gloss = 'Gloss: bonus text that works if you already played a spell this turn.',
  swift = 'Swift: this ally ignores Wet Ink and strikes the turn it arrives.',
  palimpsest = 'Palimpsest: happens whenever you Erase a card.',
  torn = 'Torn: takes 50 percent more damage while it lasts.',
  curse = 'Curse: a card that clogs your hand. Pedlars remove cards for leaf.',
}
-- which glossary entries each card shows in the full card view (cards not listed get theirs from
-- the bold words of their text)
D.CARD_GLOSS = {
  strike = {}, parry = { 'ward' }, candle = { 'proofread', 'erase' }, bookworm = { 'lastword', 'wet' },
  squire = { 'guard', 'wet' }, gild = { 'illumine', 'ward' }, lantern = { 'ward', 'retain' }, shield_wall = { 'ward', 'guard' },
  paladin = { 'guard', 'firstword' }, heraldry = { 'charm' }, gilt_lion = { 'guard', 'ward' }, bulwark = { 'charm', 'ward' },
  hedgehog = { 'barbed', 'wet' }, warren = { 'kit' }, bramble = { 'barbed' }, burrow = { 'ward' }, hart = { 'firstword', 'pack' },
  greening = { 'charm', 'flourish' }, old_oak = { 'guard', 'flourish' }, stampede = { 'wet' }, stain = { 'erase' }, kit = { 'kit', 'wet' },
  gargoyle = { 'guard', 'wet' }, redraft = { 'erase' }, drake = { 'wet' }, regret = { 'curse' }, smudge = { 'erase', 'curse' },
  sapling = { 'wet' },
}

local AUTO = { Guard = 'guard', Ward = 'ward', Barbed = 'barbed', Flourish = 'flourish', Illumine = 'illumine',
  ['Last Word'] = 'lastword', ['First Word'] = 'firstword', Proofread = 'proofread', Retain = 'retain', Erase = 'erase',
  Erased = 'erase', Blot = 'blot', Faded = 'faded', Pack = 'pack', Fervor = 'fervor', Burn = 'burn', Gloss = 'gloss',
  Swift = 'swift', Palimpsest = 'palimpsest', Torn = 'torn', Charm = 'charm' }
for k, v in pairs(D.CARDS) do
  if not D.CARD_GLOSS[k] then
    local g, seen = {}, {}
    for w in (v.text or ''):gmatch('%*([^*]+)%*') do
      local ws = w:gsub('[%.:,]', ' ')
      for part in ws:gmatch('%a[%a ]*%a') do
        local e = AUTO[part] or AUTO[part:match('^(%a+)')]
        if not e then for word in part:gmatch('%a+') do e = e or AUTO[word] end end
        if e and not seen[e] then seen[e] = true; g[#g + 1] = e end
      end
    end
    if v.type == 'charm' and not seen.charm then g[#g + 1] = 'charm' end
    if v.type == 'ally' and not (v.kw and v.kw.swift) then g[#g + 1] = 'wet' end
    D.CARD_GLOSS[k] = g
  end
end

return D
