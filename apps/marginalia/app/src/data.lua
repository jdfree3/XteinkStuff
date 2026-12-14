-- Content for Volume I: Sir Escargot, the Gilt, Verdigris and neutral cards (with their Revised
-- versions), the Volume I foes, elites and bosses, relics, Vials and Marginal Notes. Numbers follow
-- the design doc; foe health is scaled to the fight lengths the balance bot measures.
-- Card fields: name, ink, type (ally | spell | charm | curse), cost, rar (s c u r), target
-- (none | foe | ally | lane), text (rules; *word* is bold), key (hand card line: {i=icon, t=text}),
-- pic (sprite suffix), atk/hp/kw for allies, fx (effect in combat.lua), n (the effect's number),
-- up (fields that change when Revised), and flags.
local D = {}

D.HERO = { key = 'escargot', name = 'Sir Escargot', title = 'The Snail Knight', ink = 'gilt', hp = 80,
  power = { name = 'Shell Up', cost = 1, text = 'Gain 5 Ward.' },
  trait = { name = 'Slow and Steady', text = 'At the start of your turn, keep half of your Ward.' } }
D.SECOND = 'verd'
D.INK_NAME = { gilt = 'Gilt', verd = 'Verdigris', neu = 'Neutral', verm = 'Vermilion', gall = 'Gall', lamp = 'Lampblack' }

D.CARDS = {
  strike = { name = 'Strike', ink = 'neu', type = 'spell', cost = 1, rar = 's', target = 'foe', pic = 'strike', n = 6,
    text = 'Deal 6.', key = { { i = 'sword', t = 'Deal 6' } }, fx = 'strike',
    up = { n = 9, text = 'Deal 9.', key = { { i = 'sword', t = 'Deal 9' } } } },
  parry = { name = 'Parry', ink = 'neu', type = 'spell', cost = 1, rar = 's', target = 'none', pic = 'parry', n = 5,
    text = '*Ward* 5.', key = { { i = 'ward', t = 'Ward 5' } }, fx = 'ward',
    up = { n = 8, text = '*Ward* 8.', key = { { i = 'ward', t = 'Ward 8' } } } },
  candle = { name = 'Candle', ink = 'neu', type = 'spell', cost = 0, rar = 'c', target = 'none', pic = 'candle', erase = true, n = 3,
    text = '*Proofread* 3. Draw 1. *Erase.*', key = { { t = 'Read 3' } }, fx = 'candle',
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
-- allies on the board use these portraits (sprite ally_<name>)
D.PORTRAIT = { squire = 'squire', hedgehog = 'hedgehog', paladin = 'paladin', gilt_lion = 'gilt_lion', hart = 'hart',
  old_oak = 'old_oak', bookworm = 'bookworm', kit = 'kit', gargoyle = 'gargoyle', drake = 'drake', sapling = 'sapling' }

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

D.STARTER = { 'strike', 'strike', 'strike', 'strike', 'parry', 'parry', 'parry', 'parry', 'squire', 'hedgehog' }
D.POOL = { 'candle', 'bookworm', 'gild', 'lantern', 'shield_wall', 'paladin', 'heraldry', 'gilt_lion', 'bulwark',
  'warren', 'bramble', 'burrow', 'hart', 'greening', 'old_oak', 'stampede', 'gargoyle', 'redraft', 'drake' }

------------------------------------------------------------------ foes
-- pattern entries: attack {dmg, hits, blot, pierce, volley}, defend {n}, grow {n}, hex {stain},
-- fade {n}, summon {foe, hp}, steal {n} (also swaps your allies), aim, charge {dmg}, bays {smudge}
D.FOES = {
  margin_snail = { name = 'Margin Snail', hp = 14, barbed = 1,
    pattern = { { k = 'defend', n = 5 }, { k = 'attack', dmg = 6 } } },
  pipe_monkey = { name = 'Pipe Monkey', hp = 16, first = 1,
    pattern = { { k = 'fade', n = 2 }, { k = 'attack', dmg = 5, hits = 2 }, { k = 'attack', dmg = 5, hits = 2 } } },
  hooded_hare = { name = 'Hooded Hare', hp = 14, dash = true,
    pattern = { { k = 'attack', dmg = 8 }, { k = 'attack', dmg = 8 }, { k = 'defend', n = 4 } } },
  creeping_vine = { name = 'Creeping Vine', hp = 14, atk = 4,
    pattern = { { k = 'grow', n = 2 }, { k = 'attack', vine = true } } },
  paper_wasp = { name = 'Paper Wasp', hp = 5, first = 1,
    pattern = { { k = 'attack', dmg = 3, blot = 1 } } },
  inkling = { name = 'Inkling', hp = 12,
    pattern = { { k = 'hex', stain = 1 }, { k = 'attack', dmg = 7 } } },
  -- elites
  hedge_knight = { name = 'Hedge Knight', hp = 42, elite = true, first = 1,
    pattern = { { k = 'attack', dmg = 9 }, { k = 'defend', n = 8 }, { k = 'attack', dmg = 14, pierce = true, lance = true } } },
  snail_squire = { name = 'Snail Squire', hp = 18, guard = true, first = 1,
    pattern = { { k = 'defend', n = 6 }, { k = 'attack', dmg = 5 } } },
  green_man = { name = 'The Green Man', hp = 46, elite = true, first = 1,
    pattern = { { k = 'summon', foe = 'creeping_vine', hp = 9 }, { k = 'attack', dmg = 8, volley = true }, { k = 'attack', dmg = 12 } } },
  -- bosses
  gryphon = { name = 'Gryphon of the Gutter', short = 'Gryphon', hp = 110, boss = true, first = 1, gild_half = 2,
    pattern = { { k = 'attack', dmg = 10, volley = true }, { k = 'attack', dmg = 18, pierce = true, dive = true }, { k = 'defend', n = 20, molt = true } } },
  reynard = { name = 'Reynard the Fox', short = 'Reynard', hp = 96, boss = true, first = 1, escape = true,
    pattern = { { k = 'steal', n = 15 }, { k = 'attack', dmg = 12, hits = 2 }, { k = 'attack', dmg = 9 } } },
  questing_beast = { name = 'The Questing Beast', short = 'Questing Beast', hp = 118, boss = true, first = 1,
    pattern = { { k = 'bays', smudge = 2 }, { k = 'aim' }, { k = 'charge', dmg = 24 }, { k = 'attack', dmg = 8 } } },
}

-- each card knows its own key (the art for a card is found by its key first, then by its picture)
for k, v in pairs(D.CARDS) do v.ckey = k end

-- skirmish groups by tier: 'easy' for floors 1 and 2, 'normal' after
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
}
D.ELITES = {
  { name = 'The Hedge Knight', foes = { 'snail_squire', 'hedge_knight', false } },
  { name = 'The Green Man', foes = { false, 'green_man', false } },
}
D.BOSSES = { 'gryphon', 'reynard', 'questing_beast' }

------------------------------------------------------------------ relics and Vials
D.RELICS = {
  pressed_flower = { name = 'Pressed Flower', rar = 'c', text = 'Heal 5 after each fight.' },
  bookweight = { name = 'Bookweight', rar = 'c', text = 'Start each fight with 6 *Ward*.' },
  silver_stylus = { name = 'Silver Stylus', rar = 'c', text = 'The first card you play each fight costs 0.' },
  ribbon_bookmark = { name = 'Ribbon Bookmark', rar = 'u', text = 'Each turn, the card you have selected when you end your turn stays in your hand.' },
  brass_clasp = { name = 'Brass Clasp', rar = 'u', text = 'Allies enter with +0/+2.' },
  pumice_stone = { name = 'Pumice Stone', rar = 'u', text = 'Once each fight, *Erase* a card from your hand and draw 1: select the card, then tap Erase.' },
  wax_seal = { name = 'Wax Seal', rar = 'r', text = 'The first time each fight you would drop below 1 health, stay at 1.' },
  reading_lamp = { name = 'Reading Lamp', rar = 'u', text = 'Its light reaches into the margins: a Marginal Note is never an ambush.' },
  -- boss relics
  iron_gall_inkhorn = { name = 'Iron Gall Inkhorn', rar = 'b', text = '+1 ink each turn. Card rewards show 2 cards instead of 3.' },
  black_candle = { name = 'Black Candle', rar = 'b', text = '+1 ink each turn. Candles can no longer heal.' },
  cracked_lens = { name = 'Cracked Lens', rar = 'b', text = '+1 ink each turn. Foe intents show the action but not the number.' },
  chained_tome = { name = 'Chained Tome', rar = 'b', text = 'Draw 6 cards each turn instead of 5. Start each fight with a Stain in hand.' },
}
D.RELIC_POOL = { 'pressed_flower', 'bookweight', 'silver_stylus', 'ribbon_bookmark', 'brass_clasp', 'pumice_stone', 'wax_seal', 'reading_lamp' }
-- the chance (percent) that a Marginal Note is an ambush: a skirmish instead of an event
D.AMBUSH = 25
D.BOSS_RELICS = { 'iron_gall_inkhorn', 'black_candle', 'cracked_lens', 'chained_tome' }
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
D.EVENT_POOL = { 'monk', 'duel', 'misprint', 'spring', 'cage', 'margin' }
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
  revised = 'Revised: an upgraded card, made at a Candle. A + follows its name.',
  curse = 'Curse: a card that clogs your hand. Pedlars remove cards for leaf.',
}
-- which glossary entries each card shows in the full card view
D.CARD_GLOSS = {
  strike = {}, parry = { 'ward' }, candle = { 'proofread', 'erase' }, bookworm = { 'lastword', 'wet' },
  squire = { 'guard', 'wet' }, gild = { 'illumine', 'ward' }, lantern = { 'ward', 'retain' }, shield_wall = { 'ward', 'guard' },
  paladin = { 'guard', 'firstword' }, heraldry = { 'charm' }, gilt_lion = { 'guard', 'ward' }, bulwark = { 'charm', 'ward' },
  hedgehog = { 'barbed', 'wet' }, warren = { 'kit' }, bramble = { 'barbed' }, burrow = { 'ward' }, hart = { 'firstword', 'pack' },
  greening = { 'charm', 'flourish' }, old_oak = { 'guard', 'flourish' }, stampede = { 'wet' }, stain = { 'erase' }, kit = { 'kit', 'wet' },
  gargoyle = { 'guard', 'wet' }, redraft = { 'erase' }, drake = { 'wet' }, regret = { 'curse' }, smudge = { 'erase', 'curse' },
  sapling = { 'wet' },
}

return D
