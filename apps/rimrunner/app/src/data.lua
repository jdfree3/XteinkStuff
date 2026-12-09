-- Static tables for Rim Runner: names, roles, origins (backstory and background trait), quirks, goods.
local D = {}

D.FIRST = { 'Reuben', 'Nell', 'Hollis', 'Odalys', 'Rook', 'Imre', 'Percival', 'Wren', 'Tamsin', 'Caleb', 'Josephine', 'Ansel',
  'Mara', 'Silas', 'Delphine', 'Garrick', 'Ione', 'Barnaby', 'Sable', 'Thaddeus', 'Lucinda', 'Ezra', 'Marguerite', 'Jasper',
  'Oona', 'Cormac', 'Philippa', 'Dov', 'Ines', 'Rufus', 'Calla', 'Magnus', 'Zeke', 'Tilda', 'Bram', 'Odette' }
D.LAST = { 'Vale', 'Torvik', 'Quill', 'Fenn', 'Calloway', 'Dask', 'Lund', 'Okafor', 'Marsh', 'Holloway', 'Reyes', 'Pike',
  'Brandt', 'Sorrel', 'Whitlock', 'Draven', 'Kessler', 'Okonkwo', 'Vance', 'Harrow', 'Moreau', 'Tanaka', 'Bellweather', 'Crane',
  'Ashby', 'Voss', 'Ferreira', 'Gallagher', 'Ng', 'Stroud', 'Abernathy', 'Kowal', 'Birch', 'Salazar', 'Thorne', 'Wick' }
D.SHIPS = { 'Tin Cow', 'Patience', 'Lucky Strike', 'Second Wind', 'Dusty Rose', 'Long Odds', 'Honest Abe', 'Slow Burn', 'Kettle',
  'Bad Penny', 'Wayward Son', 'Iron Lily', 'Little Mercy', 'Hardtack', 'Pocket Moon', 'Rattlesnake', 'Grace Under', 'Loose Change',
  'Jackalope', 'Meridian' }
D.SYS_A = { 'Dust', 'Iron', 'Kessel', 'Gallows', 'New', 'Bone', 'Copper', 'Salt', 'Hollow', 'Red', 'Cinder', 'Lantern', 'Tin',
  'Mercy', 'Raven', 'Sunder', 'Brass', 'Hangman' }
D.SYS_B = { 'water', 'bridge', 'Rest', 'Gap', 'Canaan', 'yard', 'Hollow', 'Landing', 'Crossing', 'Reach', 'Wells', 'Ford',
  'Station', 'Bluff', 'Row', 'Haven', 'Drift', 'Mesa' }
D.FACTIONS = { 'the Ariati', 'Settler League', 'Free Traders', 'the Marshals', 'Dust Union', 'Mercy Church' }

D.GOODS = { 'Water ice', 'Fuel cells', 'Grain', 'Machine parts', 'Ore', 'Scrap alloy', 'Synth silk', 'Spirits', 'Fine art',
  'Medical stims', 'Whiskey crates', 'Hot parts' }

D.BASE = { 20, 30, 12, 45, 25, 35, 60, 50, 120, 90, 40, 70 }
D.CONTRA = { [11] = true, [12] = true }
D.KIND_A = { hub = 'a hub port', town = 'a frontier town', rock = 'a rock and dock' }
D.KIND_NAME = { hub = 'Hub port', town = 'Frontier town', rock = 'Rock and dock' }
D.FUEL_MAX = { 100, 80, 90 }
D.FUEL_COST = { 8, 11, 10 }

D.STATS = { 'Grit', 'Wits', 'Charm', 'Gunnery', 'Piloting', 'Savvy' }
D.SKEY = { 'g', 'w', 'c', 'u', 'p', 's' }

-- roles: primary and secondary stat index, passive Skill, active Command
D.ROLES = {
  { name = 'Pilot', pri = 5, sec = 2, wage = 42, skill = 'Steady Hand', stext = 'Flee checks gain +1.', cmd = 'Evade', ctext = 'In a fight, enemies need 4 more to hit for one turn.' },
  { name = 'Medic', pri = 2, sec = 3, wage = 39, skill = 'Bedside Manner', stext = 'Injured crew heal a day sooner.', cmd = 'Stim', ctext = 'In a fight, patch up the worst hurt crew member one step.' },
  { name = 'Engineer', pri = 2, sec = 1, wage = 35, skill = 'Jury Rig', stext = 'Repairs cost 3 credits less per point.', cmd = 'Patch', ctext = 'In a fight, restore 3 hull.' },
  { name = 'Gunner', pri = 4, sec = 1, wage = 49, skill = 'Quick Draw', stext = '+1 on Gunnery in a fight.', cmd = 'Broadside', ctext = 'In a fight, a shot for double damage.' },
  { name = 'Trader', pri = 6, sec = 3, wage = 32, skill = 'Silver Tongue', stext = 'Haggling gains +1.', cmd = 'Sweet Talk', ctext = 'In a fight, talk at 3 easier.' },
  { name = 'Deckhand', pri = 1, sec = 5, wage = 28, skill = 'Odd Jobs', stext = 'Cargo hauling costs 1 less fuel a jump.', cmd = 'Brace', ctext = 'In a fight, absorb the next 4 damage.' },
}

-- origins: a background trait and three ways to start a backstory
D.ORIGINS = {
  { name = 'Old soldier', trait = 'Old Soldier', ttext = '+1 Grit in a fight.', homes = {
    'Fought for the losing side of the Unification War.', 'Mustered out of a border garrison with nothing to show.', 'Deserted a Core fleet and never looked back.' } },
  { name = 'Dock rat', trait = 'Port Born', ttext = '+1 Savvy at the market.', homes = {
    'Grew up under the cargo cranes of a hub port.', 'Worked the loading docks from the age of nine.', 'Slept in cargo crates and learned every trick.' } },
  { name = 'Settler', trait = 'Hardscrabble', ttext = 'Wages cost 10 percent less.', homes = {
    'Lost a failing homestead to the dust.', 'Came off a settler ship and into the Rim.', 'Raised on a water ice farm at the edge of nowhere.' } },
  { name = 'Clerk', trait = 'Ledger Eyes', ttext = 'Spots a bad price at a glance.', homes = {
    'Kept books for an Ariati agent until the numbers stopped adding up.', 'Left a counting house with a stolen ledger.', 'Audited cargo manifests for the Ariati.' } },
  { name = 'Performer', trait = 'Showman', ttext = '+1 Charm in parley.', homes = {
    'Toured the frontier with a traveling show.', 'Sang for supper in every cantina on the Rim.', 'Walked a high wire until the circus went bust.' } },
  { name = 'Ex convict', trait = 'Jailbird', ttext = '+1 against patrols and bribes.', homes = {
    'Did six years in an Ariati work camp.', 'Broke out of a prison barge.', 'Served time for a crime that may not have been theirs.' } },
  { name = 'Field medic', trait = 'Field Trained', ttext = 'Crew recover faster at port.', homes = {
    'Patched up miners at a company clinic.', 'Served as a field medic in the border wars.', 'Trained at a mission hospital that burned down.' } },
  { name = 'Scholar', trait = 'Book Smart', ttext = '+1 Wits on mystery checks.', homes = {
    'Dropped out of the Academy over a forbidden theory.', 'Taught school until the money ran out.', 'Studied old star charts for a dead cartographer.' } },
  { name = 'Smuggler kin', trait = 'Back Lane Kid', ttext = '+1 Savvy hiding contraband.', homes = {
    'Born to a family of smugglers.', 'Ran packages between moons as a child.', 'Learned every back route from an uncle who did not make it.' } },
  { name = 'Chapel kid', trait = 'Steady Faith', ttext = 'Morale falls more slowly.', homes = {
    'Raised in a mission chapel.', 'Left the pulpit after fever took the congregation.', 'Walked away from a church that sold out.' } },
}

D.GOALS = { 'Wants a ship that feels like home.', 'Is saving up for a plot of land.', 'Owes a debt that keeps growing.',
  'Is running from a name they no longer use.', 'Is looking for a sibling lost on the Rim.', 'Wants to see the Core worlds once.',
  'Trusts nobody with a badge.', 'Is tired of taking orders.', 'Carries a grudge against the Ariati.', 'Just wants a hot meal and a quiet bunk.' }

D.QUIRKS = {
  { name = 'Hothead', text = '+1 Gunnery in a fight, picks fights in port.' },
  { name = 'Gambler', text = '+1 Charm at the market, wage costs 10 more.' },
  { name = 'Teetotaler', text = 'Steady nerves, but sours cantina nights.' },
  { name = 'Sentimental', text = 'Morale swings by one more either way.' },
  { name = 'Night Owl', text = '+1 on checks made at sundown.' },
  { name = 'Frugal', text = 'Wage costs 5 less, hates upgrades.' },
  { name = 'Superstitious', text = 'Dreads risky routes, +1 Wits on omens.' },
  { name = 'Loyal to a fault', text = 'Never leaves, never questions the Captain.' },
}

-- Captain backgrounds: origin index, Skill, stat bonus pattern (indices into STATS)
D.CAP_BG = {
  { name = 'Ex soldier', origin = 1, skill = 'Quick Draw', stext = '+1 on Gunnery in a fight.', bonus = { 1, 1, 4 } },
  { name = 'Smuggler', origin = 9, skill = 'Slip Away', stext = 'Patrol checks gain +1.', bonus = { 6, 6, 3 } },
  { name = 'Pilot', origin = 3, skill = 'Born Flyer', stext = 'Flee checks gain +1.', bonus = { 5, 5, 2 } },
  { name = 'Doctor', origin = 7, skill = 'Steady Hands', stext = 'Heal one injury a day.', bonus = { 2, 2, 3 } },
  { name = 'Hustler', origin = 5, skill = 'Smooth Talk', stext = 'Haggling gains +1.', bonus = { 3, 3, 6 } },
}

D.FACE_N, D.HAIR_N, D.BEARD_N, D.COAT_N, D.PROP_N = 6, 6, 6, 6, 6
D.STARTERS = {
  { name = 'Engine', mod = 'Stovepipe Drive', gives = 'Fuel 8 a jump and a full tank.', lacks = 'No weapons, small hold.' },
  { name = 'Cargo', mod = 'Tank pods', gives = '30 more crates of hold.', lacks = 'Heavy, fuel 11 a jump, small tank.' },
  { name = 'Weapons', mod = 'Ion Cannon', gives = 'Can fire, shots hit for 5.', lacks = 'Small hold, slow early trade.' },
}

-- ship modules: six slots, two models each, three marks. fx strings use %d for the mark value.
D.SLOT_NAME = { 'Engine', 'Cargo', 'Weapons', 'Shields', 'Quarters', 'Bridge' }
D.MODS = {
  { { name = 'Stovepipe Drive', text = 'Fuel {a} a jump.' }, { name = 'Ion Drive', text = 'Fuel {a} a jump, tank +{b} percent.' } },
  { { name = 'Tank pods', text = '+{a} crates. Heavy, fuel +1 a jump.' }, { name = 'Smuggler hold', text = '+{a} crates, +{b} hiding contraband. Fuel +1 a jump.' } },
  { { name = 'Ion Cannon', text = 'Shots hit for {a}.' }, { name = 'Rail Gun', text = 'Shots hit for {a}, 1 harder to land.' } },
  { { name = 'Patchwork Plating', text = 'Shields hold {a}, recharge 1.' }, { name = 'Deflector Mesh', text = 'Shields hold {a}, recharge 2.' } },
  { { name = 'Six bunks', text = 'Wages {a} percent lower.' }, { name = 'Mess hall', text = 'Morale +1 each payday{b}.' } },
  { { name = 'Cracked canopy', text = 'Scan +{a} in a fight.' }, { name = 'Long range array', text = 'Flee +{a} in a fight.' } },
}
D.MK = { 'Mk I', 'Mk II', 'Mk III' }
D.UPG = { { 0, 0 }, { 200, 3 }, { 350, 6 } } -- credits and parts to reach each mark
D.PART_PRICE = 40
return D
