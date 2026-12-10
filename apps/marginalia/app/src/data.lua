-- Milestone 1 content: Sir Escargot, 20 cards (Gilt, Verdigris, neutral), the six Volume I foes,
-- their encounters and the keyword glossary. Numbers follow the design doc (Dec 10, 2026).
-- Card fields: name, ink, type (ally | spell | charm | curse), cost, rar (s c u r), target
-- (none | foe | ally | lane), text (rules; *word* is bold), key (hand card line: list of {i=icon, t=text}),
-- pic (sprite suffix), atk/hp/kw for allies, fx (effect name for combat.lua), and flags.
local D = {}

D.HERO = { key = 'escargot', name = 'Sir Escargot', title = 'The Snail Knight', ink = 'gilt', hp = 80,
  power = { name = 'Shell Up', cost = 1, text = 'Gain 5 Ward.' },
  trait = { name = 'Slow and Steady', text = 'At the start of your turn, keep half of your Ward.' } }

D.CARDS = {
  strike = { name = 'Strike', ink = 'neu', type = 'spell', cost = 1, rar = 's', target = 'foe', pic = 'strike',
    text = 'Deal 6.', key = { { i = 'sword', t = 'Deal 6' } }, fx = 'strike' },
  parry = { name = 'Parry', ink = 'neu', type = 'spell', cost = 1, rar = 's', target = 'none', pic = 'parry',
    text = '*Ward* 5.', key = { { i = 'ward', t = 'Ward 5' } }, fx = 'parry' },
  candle = { name = 'Candle', ink = 'neu', type = 'spell', cost = 0, rar = 'c', target = 'none', pic = 'candle', erase = true,
    text = '*Proofread* 3. Draw 1. *Erase.*', key = { { t = 'Read 3' } }, fx = 'candle' },
  bookworm = { name = 'Bookworm', ink = 'neu', type = 'ally', cost = 2, rar = 'c', target = 'lane', pic = 'bookworm', atk = 2, hp = 3,
    kw = { lastword = 'draw' }, text = '*Last Word:* draw a card.', key = { { t = 'Last Word' } } },
  squire = { name = 'Squire', ink = 'gilt', type = 'ally', cost = 1, rar = 's', target = 'lane', pic = 'squire', atk = 1, hp = 2,
    kw = { guard = true }, text = '*Guard.*', key = { { t = 'Guard' } } },
  gild = { name = 'Gild', ink = 'gilt', type = 'spell', cost = 1, rar = 'c', target = 'ally', pic = 'gild',
    text = '*Illumine* 1. *Ward* 4.', key = { { t = '+1/+1' }, { i = 'ward', t = '4' } }, fx = 'gild' },
  lantern = { name = 'Lantern', ink = 'gilt', type = 'spell', cost = 0, rar = 'c', target = 'none', pic = 'lantern', retain = true,
    text = '*Ward* 3. *Retain.*', key = { { i = 'ward', t = 'Ward 3' } }, fx = 'lantern' },
  shield_wall = { name = 'Shield Wall', ink = 'gilt', type = 'spell', cost = 2, rar = 'c', target = 'none', pic = 'shield_wall',
    text = '*Ward* 8. Each *Guard* ally gains +0/+2.', key = { { i = 'ward', t = 'Ward 8' } }, fx = 'shield_wall' },
  paladin = { name = 'Paladin', ink = 'gilt', type = 'ally', cost = 3, rar = 'u', target = 'lane', pic = 'paladin', atk = 2, hp = 4,
    kw = { guard = true }, text = '*Guard. First Word:* Ward 4.', key = { { t = 'Guard' } }, fw = 'ward4' },
  heraldry = { name = 'Heraldry', ink = 'gilt', type = 'charm', cost = 2, rar = 'u', target = 'none', pic = 'heraldry',
    text = 'Allies you play enter with +1/+1.', key = { { t = 'Charm' } }, charm = 'heraldry' },
  gilt_lion = { name = 'Gilt Lion', ink = 'gilt', type = 'ally', cost = 4, rar = 'r', target = 'lane', pic = 'gilt_lion', atk = 4, hp = 6,
    kw = { guard = true, lion = true }, text = '*Guard.* When it blocks, gain *Ward* equal to the damage it blocked.', key = { { t = 'Guard' } } },
  bulwark = { name = 'Bulwark', ink = 'gilt', type = 'charm', cost = 2, rar = 'r', target = 'none', pic = 'bulwark',
    text = 'Your *Ward* no longer ends at the start of your turn.', key = { { t = 'Charm' } }, charm = 'bulwark' },
  hedgehog = { name = 'Hedgehog', ink = 'verd', type = 'ally', cost = 1, rar = 's', target = 'lane', pic = 'hedgehog', atk = 1, hp = 2,
    kw = { barbed = 1 }, text = '*Barbed* 1.', key = { { i = 'thorn', t = '1' } } },
  warren = { name = 'Warren', ink = 'verd', type = 'spell', cost = 2, rar = 'c', target = 'none', pic = 'warren',
    text = 'Fill each empty lane with a *Kit*.', key = { { t = 'Kits' } }, fx = 'warren' },
  bramble = { name = 'Bramble', ink = 'verd', type = 'spell', cost = 1, rar = 'c', target = 'ally', pic = 'bramble',
    text = 'An ally gains +0/+3 and *Barbed* 3.', key = { { t = '+0/+3' }, { i = 'thorn', t = '3' } }, fx = 'bramble' },
  burrow = { name = 'Burrow', ink = 'verd', type = 'spell', cost = 0, rar = 'c', target = 'ally', pic = 'burrow',
    text = 'Return an ally to your hand. Gain 3 *Ward.*', key = { { i = 'ward', t = 'Ward 3' } }, fx = 'burrow' },
  hart = { name = 'Hart', ink = 'verd', type = 'ally', cost = 3, rar = 'u', target = 'lane', pic = 'hart', atk = 3, hp = 4,
    kw = {}, text = '*First Word:* gain +1/+1 for each other ally.', key = { { t = 'Pack' } }, fw = 'pack' },
  greening = { name = 'Greening', ink = 'verd', type = 'charm', cost = 2, rar = 'u', target = 'none', pic = 'greening',
    text = 'At the start of your turn, all allies *Flourish* 1.', key = { { t = 'Charm' } }, charm = 'greening' },
  old_oak = { name = 'Old Oak', ink = 'verd', type = 'ally', cost = 5, rar = 'r', target = 'lane', pic = 'old_oak', atk = 3, hp = 9,
    kw = { guard = true, flourish = 2 }, text = '*Guard. Flourish* 2.', key = { { t = 'Guard' } } },
  stampede = { name = 'Stampede', ink = 'verd', type = 'spell', cost = 2, rar = 'r', target = 'none', pic = 'stampede',
    text = 'Every ally strikes now, ignoring *Wet Ink.*', key = { { t = 'All strike' } }, fx = 'stampede' },
  stain = { name = 'Stain', ink = 'neu', type = 'curse', cost = 1, rar = 'c', target = 'none', pic = 'stain', erase = true,
    text = 'Unplayable. Pay 1 ink to *Erase* it.', key = { { t = 'Erase: 1' } }, fx = 'stain' },
  kit = { name = 'Kit', ink = 'verd', type = 'ally', cost = 0, rar = 'c', target = 'lane', pic = 'warren', atk = 1, hp = 1, token = true,
    kw = {}, text = 'A 1/1 Beast summoned by Warren.', key = { { t = 'Kit' } } },
}
-- allies on the board use these portraits (sprite ally_<name>)
D.PORTRAIT = { squire = 'squire', hedgehog = 'hedgehog', paladin = 'paladin', gilt_lion = 'gilt_lion', hart = 'hart',
  old_oak = 'old_oak', bookworm = 'bookworm', kit = 'kit' }

D.STARTER = { 'strike', 'strike', 'strike', 'strike', 'parry', 'parry', 'parry', 'parry', 'squire', 'hedgehog' }
D.POOL = { 'candle', 'bookworm', 'gild', 'lantern', 'shield_wall', 'paladin', 'heraldry', 'gilt_lion', 'bulwark',
  'warren', 'bramble', 'burrow', 'hart', 'greening', 'old_oak', 'stampede' }

-- intents: attack {dmg, hits, blot}, defend {n}, grow {n}, hex {stain}, fade {n}
D.FOES = {
  margin_snail = { name = 'Margin Snail', hp = 14, barbed = 1,
    pattern = { { k = 'defend', n = 5 }, { k = 'attack', dmg = 6 } } },
  pipe_monkey = { name = 'Pipe Monkey', hp = 16,
    pattern = { { k = 'fade', n = 2 }, { k = 'attack', dmg = 5, hits = 2 }, { k = 'attack', dmg = 5, hits = 2 } } },
  hooded_hare = { name = 'Hooded Hare', hp = 14, dash = true,
    pattern = { { k = 'attack', dmg = 8 }, { k = 'attack', dmg = 8 }, { k = 'defend', n = 4 } } },
  creeping_vine = { name = 'Creeping Vine', hp = 14, atk = 4,
    pattern = { { k = 'grow', n = 2 }, { k = 'attack', vine = true } } },
  paper_wasp = { name = 'Paper Wasp', hp = 5,
    pattern = { { k = 'attack', dmg = 3, blot = 1 } } },
  inkling = { name = 'Inkling', hp = 12,
    pattern = { { k = 'hex', stain = 1 }, { k = 'attack', dmg = 7 } } },
}

D.ENCOUNTERS = {
  { name = 'Monkey, Vine and Inkling', foes = { 'pipe_monkey', 'creeping_vine', 'inkling' } },
  { name = 'Snail and Hare', foes = { 'margin_snail', false, 'hooded_hare' } },
  { name = 'Paper Wasps', foes = { 'paper_wasp', 'paper_wasp', 'paper_wasp' } },
  { name = 'Hare and Inkling', foes = { 'hooded_hare', 'inkling', false } },
  { name = 'Snail and Monkey', foes = { false, 'margin_snail', 'pipe_monkey' } },
  { name = 'Vine, Snail and Inkling', foes = { 'creeping_vine', 'margin_snail', 'inkling' } },
}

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
}
-- which glossary entries each card shows in the full card view
D.CARD_GLOSS = {
  strike = {}, parry = { 'ward' }, candle = { 'proofread', 'erase' }, bookworm = { 'lastword', 'wet' },
  squire = { 'guard', 'wet' }, gild = { 'illumine', 'ward' }, lantern = { 'ward', 'retain' }, shield_wall = { 'ward', 'guard' },
  paladin = { 'guard', 'firstword' }, heraldry = { 'charm' }, gilt_lion = { 'guard', 'ward' }, bulwark = { 'charm', 'ward' },
  hedgehog = { 'barbed', 'wet' }, warren = { 'kit' }, bramble = { 'barbed' }, burrow = { 'ward' }, hart = { 'firstword', 'pack' },
  greening = { 'charm', 'flourish' }, old_oak = { 'guard', 'flourish' }, stampede = { 'wet' }, stain = { 'erase' }, kit = { 'kit', 'wet' },
}

return D
