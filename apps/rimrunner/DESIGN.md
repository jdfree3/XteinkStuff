# Rim Runner: Game Design

Dec 5, 2026 · @Josh

## Overview

Rim Runner is a space trading and crew management game for the Xteink X4 Pro, played in short sessions of 5 to 10 minutes. You build a Captain, scrape together a crew and a bare bones ship, and haul cargo across a frontier sector that is generated fresh for every run. Along the way you fight raiders and live through one story episode per day.

The tone is Firefly: a Western on starships, with debts, odd jobs, found family and no empire to save. The look is engraved black and white art on paper tone, with Western type and double rule frames, as shown in the seven mockup screens. The mockups show one example crew and ship; in the game every character, ship and map is generated.

**Pillars**

1. **Every run is new.** The Captain, the crew candidates, the ship and the star map are generated from a seed. No two campaigns look or play alike.
2. **Build the crew and the ship.** Finding people and upgrading a bare ship is the story, not a menu chore. You start with almost nothing.
3. **Short sessions, long arc.** One day of play is a handful of taps. The campaign runs about 60 in game days.
4. **Honest odds.** Every roll shows its chance before you commit. Losses come from risk you chose.
5. **Made for e-ink.** Static screens, few redraws, no animation, large touch targets, side buttons for the common actions.

**Platform and scope**

| Item | Decision |
| --- | --- |
| Device | Xteink X4 Pro, 480x800, touch and side buttons |
| Format | XTAPP mini app, Lua, saved to storage after every action |
| Players | Single player, offline |
| Session | 5 to 10 minutes, one in game day |
| Campaign | About 60 days, one ending reached by debt, fame or exile |

## Core loop

Each in game day follows the same shape: pick a port action, travel, meet one event, settle up. A day ends when you tap Depart and the next port loads.

1. **Port.** Review the hub: credits, fuel, hull, cargo, the daily bulletin. Buy, sell, take contracts, repair, hire, upgrade.
2. **Plot a course.** Choose a destination on the star map. The map shows jumps, fuel cost and a risk rating.
3. **Travel.** Fuel is spent. A risk roll decides whether a random event triggers on the way.
4. **Encounter.** Either the daily episode (a story scene with skill check choices) or a skirmish with raiders, lawmen or rivals.
5. **Arrive and settle.** Contracts pay out, wages accrue, prices update, morale shifts, and the game saves.

Two timers keep pressure on. Wages come due every 7 days. A debt note to the Ariati grows by 5 percent every 10 days until paid. With an empty hold and too little money to fuel the cheapest jump, an Ariati tanker fills the tank and adds the bill plus 100 credits to the note. It does this twice a season; the third time the run ends stranded. Any purchase or payment that would leave you in that spot asks first.

## Stats, skills and the roll system

Every check is one die plus a stat against a target: **d6 + stat + bonuses must meet or beat the difficulty**. The UI shows the odds as filled pips out of 6, the number of die faces that succeed. A stat of 7 against difficulty 9 succeeds on a 2 or higher, shown as 5 of 6.

**Six stats**, each 1 to 10, shown as pip bars:

| Stat | Used for | Typical stations |
| --- | --- | --- |
| Grit | Taking damage, standing firm, boarding fights, resisting fear | Captain, Gunner |
| Wits | Puzzles, scanning, spotting lies, repairs under pressure | Engineer, Medic |
| Charm | Haggling, parley, hiring, bribes | Captain, Cantina |
| Gunnery | Ship weapon attacks, personal firearms | Gunner |
| Piloting | Evasion, fleeing, tight maneuvers, fuel efficient burns | Pilot |
| Savvy | Trade sense, contraband handling, knowing the Rim | Captain, Trader |

**Bonuses** stack up to +4: station match +1, a module that supports the check +1 to +2, a crew skill +1, and morale at 4 or 5 pips gives +1.

**Difficulty** runs from 6 (easy) to 14 (near impossible). Combat difficulties come from enemy stats. Encounter difficulties are printed on each choice.

**Skills.** Each crew member has two ability slots, a Skill (passive or free) and a Command (an active ability that costs energy in combat or a once per day use outside combat). Skills unlock at levels 1, 3 and 5. Examples:

| Ability | Type | Effect |
| --- | --- | --- |
| Quick Draw | Skill | Free shot at the start of each fight |
| Rally | Command | Crew may re roll one failed check this battle |
| Evade | Command | Raise Evade by 3 for one round |
| Broadside | Command | Double damage, costs 2 energy |
| Patch | Command | Restore 2 hull outside a fight, 1 in a fight |
| Stim | Command | Remove stun and give +2 to the next check |

**Leveling.** Crew earn XP for checks won in their stat. Each level gives +1 to one stat (player picks) and may unlock a skill. The cap is level 5.

## Crew

The crew is built during the run, not handed to you. You design the Captain, hire only two crew from six generated candidates, and find everyone else through the story. Finding and keeping a crew is a main thread of the campaign.

**Captain creation.** Before day 1 the player builds the Captain from a set of options, shown live on the portrait.

| Option | Choices |
| --- | --- |
| Face | 6 face shapes |
| Hair or hat | 6 styles |
| Facial hair | 6 styles, including none |
| Coat | 6 coats |
| Prop | 6 props: none, goggles, scarf, cigar, bandolier, eyepatch |
| Name | Pick from 8 generated names, reroll for 8 more |
| Background | Ex soldier, Smuggler, Former pilot, Drifter doctor, Hustler |

The background sets the starting stats, one unique Skill, a Background trait and a short generated backstory shown under the options. Every stat starts at 3, the background adds 3 points in a fixed pattern, and the player assigns 4 more points freely. The cosmetic options have no effect on stats.

**Starting candidates.** At the first port, six generated candidates wait at the cantina. Each shows a portrait, name, role, three strong stats, a Skill, a quirk, a Background trait, a short backstory and a weekly wage. The player hires exactly two. The other four stay in the world as generated people who can reappear later as hires, rivals or contacts.

**Generation.** A candidate is built from a seed in five steps. The role picks a stat template (primary stat 5 to 7, secondary 4 to 6, the rest 2 to 4). The portrait is assembled from parts. A name comes from the name tables. A Skill comes from the role's pool. One quirk is drawn from the quirk list. An origin is drawn from 10 (old soldier, dock rat, settler, clerk, performer, ex convict, field medic, scholar, smuggler kin, chapel kid). The origin gives the Background trait and the first sentence of a two sentence backstory, and a goal line finishes it. A point budget keeps candidates balanced, so none is strictly better than another. The six starting candidates always cover at least four different roles, so the first choice has real trade offs.

**Background traits.** Every crew member, and the Captain, has one small permanent trait from their origin. It is separate from the Skill and the quirk, and it is the part of their past that the story can call on.

| Origin | Trait | Effect |
| --- | --- | --- |
| Old soldier | Old Soldier | +1 Grit in a fight |
| Dock rat | Port Born | +1 Savvy at the market |
| Settler | Hardscrabble | Wages cost 10 percent less |
| Clerk | Ledger Eyes | Spots a bad price at a glance |
| Performer | Showman | +1 Charm in parley |
| Ex convict | Jailbird | +1 against patrols and bribes |
| Field medic | Field Trained | Crew recover faster at port |
| Scholar | Book Smart | +1 Wits on mystery checks |
| Smuggler kin | Back Lane Kid | +1 Savvy hiding contraband |
| Chapel kid | Steady Faith | Morale falls more slowly |

**Finding the crew.** Hiring is a story thread, not a single shop.

| Source | How it works |
| --- | --- |
| Cantina | 1 or 2 new candidates every 5 days, price shown up front |
| Recruitment episodes | A stranded pilot, an escaped convict mechanic, a medic who owes a debt. Success makes them an offer |
| Contract rewards | A client pays in part with a crew member who wants to leave town |
| Defectors | A beaten rival crew member may switch sides |

Every crew member has a three step Personal Quest, chosen by the goal at the end of their backstory: Lost family, An old debt, An old name, A place of their own, The Core worlds or A Ariati grudge (six chains for the ten goals). A step becomes ready 4 days after the crew member joins or after the last step. Success moves the quest on; a failed roll gives a worse outcome and brings the step back in a few days. Finishing the quest makes the crew member loyal (they never walk out), raises their primary stat by 1 and removes the Gambler's wage premium. The Crew screen shows each person's progress.

**Berths and stations.** The starting ship has 3 berths: the Captain and two hires. Quarters upgrades add berths up to 6. Crew can be assigned to stations. Helm and Engine exist on every ship. Guns requires a Weapons module. Medbay requires a Quarters module of Mk II or higher. Assigning a crew member applies their stat to that system and gives the station match bonus. A crew member can hold one station.

**Morale.** A five pip meter for the whole crew. It rises with profitable days, rest at port and cantina spending. It falls with unpaid wages, deaths, failed episodes and long hauls with no port. At 4 or 5 pips every check gets +1. At 1 pip a crew member may refuse an order or leave at the next port.

**Wages.** Each member costs 40 to 90 credits every 7 days. Skipping payday drops morale by 2 and raises the chance of a walkout. A crew of three is cheap, so early wages are low.

**Injury and loss.** In a fight, a hit that does 4 or more hull damage hurts someone aboard: a fit person becomes Injured, an Injured one goes Down. Losing a fight leaves everyone Injured, and some episodes and lane events can hurt a crew member too. Injured crew roll at -1 (-2 if also Tired) and get no station bonus; Down crew cannot act at all. An injury mends in 3 days, one less each for a fit Medic aboard, a staffed Medbay, a Doctor captain and a Field Trained hand, never under 1. On arrival, anyone Down is stabilized at a hub or town clinic, or by a Medic or the Medbay; on a rock with neither, a crew member is lost for good, and a Captain lost this way ends the campaign. In combat the Medic's Stim heals the worst hurt one step.

**Tired.** Every check outside a fight is work (a failed one counts double), a fight is work for everyone, and each day on a station is work for whoever holds it. At 6 points of work a person is Tired (Loyal to a fault holds out to 8): -1 on checks and no station bonus. A round at the cantina or a Rest a day at the dock clears it. Rest a day also lets injuries mend while wages keep coming due, so a bigger crew is a way to keep fresh hands on the stations.

**Relationships.** Every pair aboard, the Captain included, has a hidden score from -5 to 5. It rises when someone comes through on a hard check (2 in 6 or worse), when a Personal Quest step succeeds, over a round at the cantina and after a won fight; it falls when someone fumbles an easy check (5 in 6 or better) and when wages go unpaid. Each payday pairs drift by temperament: a shared origin or a Sentimental hand pulls them together, a Hothead or a Teetotaler beside a Gambler pushes them apart. The score is never shown. It appears only as a line of scene in the port readout once a pair is at 3 or more either way, it decides who walks out first when morale breaks (and anyone at 3 or more with the Captain stays), and a pair at -4 or worse starts a galley fight on payday that costs a point of morale.

## Trade and economy

Trading is the steady income. Contracts and episodes are the spikes.

**Goods.** 12 goods in 4 categories. Each has a base price, a volatility and a legality flag.

| Category | Goods | Notes |
| --- | --- | --- |
| Staples | Water ice, fuel cells, grain | Low margin, always in demand |
| Industrial | Machine parts, ore, scrap alloy | Mid margin, tied to events |
| Luxury | Synth silk, spirits, art | High margin, small cargo size |
| Contraband | Medical stims, whiskey crates, hot parts | High margin, patrol inspection risk |

**Price model.** Each port has a supply level for each good (glut, normal, scarce). Price = base x port modifier x event modifier x random drift of plus or minus 8 percent. Buying a lot raises the price for the rest of that visit, selling lowers it. Prices refresh every day, and a trend arrow shows the last change.

**Cargo.** The hold has 40 crates at the start. Luxury goods count as 1 crate per unit, bulk goods as 2. The cargo bar on the market screen always shows used and free space.

**Haggling.** One Haggle per visit. It is a Charm check against the port's difficulty. Success shifts the price by 10 percent in your favor on the current trade. Failure raises the price by 5 percent and costs a morale tick if the roll misses by 4 or more.

**Contraband.** Patrol inspections happen at ports with a patrol rating. A Savvy check against the patrol difficulty hides the load. A hidden hold module adds +2. A failed check means the cargo is seized and a fine of 2 times its value is added to the debt.

**Contracts.** The board shows three jobs per port: delivery, salvage and escort. Each lists cargo, destination, deadline in days and pay. Reputation with a faction improves the pay and unlocks harder jobs.

## Star map and travel

The sector is generated from a seed at the start of each run and grows during play. A run begins with only the home port and 3 or 4 nearby systems known. Quests, rumors and story outcomes reveal and add more.

**Generation.** The generator runs in five steps, so every map is connected and playable.

1. **Place systems.** Scatter 12 to 16 systems on the 436x380 map area with a minimum spacing, so labels never overlap.
2. **Connect.** Build a spanning tree first, then add 3 to 5 extra links so there are loops and choices. No route is longer than 3 jumps.
3. **Assign kinds.** Each system is a hub (full services), town (market and cantina) or rock (fuel and rumors). Roughly 2 hubs, 6 towns and the rest rocks.
4. **Assign traits.** Each system gets a name from the name tables, a faction owner, a good it produces and a good it needs, so trade routes arise naturally.
5. **Place hazards.** Add 1 or 2 storm zones, 1 raider den and 1 or more patrol lanes. Raider space is placed away from the home port so early routes are safe.

A generated map is rejected and rerolled if the home port has fewer than 3 neighbors, if no profitable trade pair lies within 2 jumps, or if any system is unreachable.

**Expansion.** The map is not fixed after day 1. Some quests add new systems, such as a derelict gate, a hidden settlement or a smuggler's cache. Buying a round at the cantina brings a rumor: usually an unseen system, which appears on the Fly map as a broken ring with a question mark, otherwise a market tip about a known port. A rumored system is found with a Scan from the Fly screen (Wits against 8, easier with a Cracked canopy), one sweep per system per day. A new system is generated from the same rules with the current day as part of its seed, so it fits the existing map. Expected growth is 4 to 6 extra systems over a campaign.

**Routes.** Each route has a length in jumps, a fuel cost and a type. Patrolled routes are safe but taxed. Raider space is shorter and riskier. Storm zones block a route until they clear, which takes 1 to 3 days.

**Fuel.** The tank holds 100 units. A jump costs 8 to 25 depending on distance and ship weight. Piloting 7 or higher cuts costs by 10 percent. Fuel cells can be bought at any port. At 0 fuel you drift: lose a day, 1 morale and pay a tow fee.

**Risk rating.** Each route has a risk from 1 to 5 shown as pips. On each jump roll d6 against the rating. At or below it, an event triggers. Patrolled routes add 1 to the roll in your favor.

| Event result | Odds at risk 2 | Odds at risk 5 |
| --- | --- | --- |
| Quiet jump | 4 in 6 | 1 in 6 |
| Skirmish with raiders or law | 1 in 6 | 3 in 6 |
| Salvage or distress event | 1 in 6 | 2 in 6 |

**Fog of map.** A system shown dimmed has no price data until visited. Known systems keep their last seen prices, marked with the day they were seen.

## Combat

Combat is turn based ship to ship, and the two sides trade moves: you give one order, then the enemy answers. A fight runs at most 10 rounds and usually 4 to 7. It uses the same d6 plus stat roll as everything else. Both ships stay in the viewport the whole time, and every shot, shield, hit and repair is drawn there.

**Resources.** Your ship has Hull (0 means defeat) and Shields, which absorb damage first. Shields hold 3 on a bare hull and more with a Shields module, regain 1 each round (2 with a Deflector Mesh), and the Shields order overcharges them 2 above their maximum. The enemy has Hull and Shields that regain 1 on each of its turns. There is no Energy: every order takes your whole turn.

**Unarmed ships.** Fire and Broadside need a Weapons module. Without one, the options are Shields, Scan, Talk, Flee, crew Commands and Surrender. An unarmed ship survives by talking or running, which makes the first weapon a real milestone.

**Round structure**

1. **Intent.** On your move the enemy shows what it will do next: Fire, Charge, Evade, Repair or Hail. Until a Scan succeeds only a hint shows, Looks hostile or Holding back.
2. **Your order.** Pick one order from the grid. Each button shows its odds as the number of d6 faces that succeed, for example 4 in 6.
3. **Their move.** Tap Their move and the enemy carries out its intent. Shields recharge, the round count rises and it is your move again.
4. **Damage.** A hit deals damage to shields first, then hull. A 6 on the die is a critical: 3 more damage from your guns, 2 more from theirs.
5. **Viewport and log.** The viewport shows the last action: tracers, hit bursts, shield flares, charge rays, repairs, and cracks and smoke as hull falls. White tags give hull and shield numbers, the effect of the last action and the enemy intent. Each action also writes one log line with its roll, so every result can be traced.

**Actions**

| Order | Roll | Effect |
| --- | --- | --- |
| Fire | Gunnery against enemy Evade | Weapon damage: Ion Cannon 5, Rail Gun 7 at Mk I |
| Shields | None | Shields to maximum plus 2 |
| Scan | Wits against 7 | Shows their plan for the rest of the fight, their Evade down 1, more salvage |
| Talk | Charm against their talk rating | Ends the fight; 3 easier while they hail |
| Flee | Piloting against their pursuit | Ends the fight for 3 fuel |
| Evade (Pilot) | None | They need 4 more to hit you this turn |
| Patch (Engineer) | None | Hull up 3 |
| Broadside (Gunner) | Gunnery | A shot for double damage |
| Brace (Deckhand) | None | Absorbs the next 4 damage this turn |
| Sweet Talk (Trader) | Charm | Talk at 3 easier |
| Surrender | None | Lose half the cargo; reavers refuse |

Crew Commands can be used once per fight by each crew member who holds that role.

**Enemy types**

| Enemy | Hull | Shields | Evade | Behavior |
| --- | --- | --- | --- | --- |
| Raider Vulture | 16 | 0 | 8 | Alternates Fire and Charge; a charged shot hits 3 harder |
| Patrol Cutter | 20 | 3 | 7 | Hails first, then mostly fires; easiest to talk down |
| Reaver Gunship | 26 | 4 | 9 | Fires most turns; a hull hit knocks out a station for 2 turns; refuses surrender |
| Ariati Enforcer | 22 | 5 | 8 | Fires, weaves or repairs; seizes contraband if you lose or surrender |

**Outcomes.** Victory pays salvage: credits (about 60 to 180 by enemy), spare parts (2 to 5, one more if you scanned them), 2 or 3 crates from their hold if yours has room, up to 8 fuel from their tanks and 2 hull from plates. Raiders carry common goods, Cutters medical stims, Reavers hot parts and Enforcers whiskey; the last two are contraband. Parts pay for module upgrades. Fleeing costs 3 fuel. Talking ends it clean, though a Cutter still logs your name. After 10 rounds the enemy breaks off. Defeat does not end the game: a third of the cargo and 20 percent of credits are lost, hull drops to 1, a day passes and morale falls 2. Surrender costs half the cargo.

**Boarding (later).** A Grit versus Grit crew contest after a ship is disabled. This is deferred to a later version.

## Ship customization

The ship is generated each run and starts bare bones. It has six numbered module slots, matching the cutaway on the Ship screen, but only one is filled on day 1. Building the ship up over the campaign is a core goal alongside building the crew.

**Generated ship.** At the start of a run the game generates a hull from the seed: a name (for example Tin Cow, Lucky Strike, Patience), a hull shape from a set of 6, a hull mark and a color pattern. The hull stats vary slightly: base cargo of 8 to 12 crates, fuel tank of 80 to 110 units, hull points of 8 to 12. No hull is clearly better than another.

**Starting module.** The player picks one of three starter modules: Engine, Cargo or Weapons. The chosen module fills its own slot and the other five slots start empty. The hull has crude built in thrusters, so a ship without an Engine module can still fly.

| Starter choice | What it gives | What is missing |
| --- | --- | --- |
| Engine, Stovepipe Drive | Full jump range, Burn ability | No weapons, minimal cargo, so trade is slow |
| Cargo, Three tank pods | 40 crates and a hidden hold | Short range, so jumps are costly in fuel |
| Weapons, Ion Cannon | Combat ability, Overload | Small hold, so early trading earns little |

Whatever is not chosen must be bought and installed, so each start has a different first goal. An unarmed ship can still flee, evade or bribe in a fight, but cannot Fire.

**Slots.** Slots 2 to 6 are bought one at a time through the run. The first costs 300 credits, and each later slot costs 150 more than the last. Buying a slot requires a hub port with a shipyard.

| Slot | Controls | Example modules |
| --- | --- | --- |
| 1 Engine | Fuel cost, jump range, flee odds | Stovepipe Drive (Burn: +1 jump when fuel is low), Ion Drive |
| 2 Cargo | Hold size | Tank pods (30 to 50 crates), Smuggler hold (fewer crates, helps hide contraband) |
| 3 Weapons | Damage, special attack | Ion Cannon (Overload: stun), Rail Gun (harder hitting, harder to land) |
| 4 Shields | Shield capacity and recharge | Patchwork Plating (holds 5 to 7), Deflector Mesh (holds 4 to 6, recharges 2) |
| 5 Quarters | Berths, morale decay | Six bunks, Mess hall |
| 6 Bridge | Scanning, evasion, comms | Cracked canopy (Scan: reveal enemy intent), Long range array |

The slot order is fixed, but the module a shipyard offers is generated from its faction and the day, so the shop differs between runs.

**Abilities.** Each engine, weapon, shield and bridge model adds one order to the combat grid, usable once per fight, and its strength grows with the mark (2 plus the mark). Ion Cannon: Overload, a Gunnery shot that stuns, so the enemy loses its next move. Rail Gun: Pierce, a shot that ignores shields. Patchwork Plating: Harden, the next hit is stopped entirely. Deflector Mesh: Reflect, the next hit throws damage back. Cracked canopy: Spot, the enemy plan is revealed and its evade drops for your next shot. Long range array: Jam, the enemy's next shot needs more to hit. Ion Drive: Sprint, a Flee at a bonus. The Stovepipe Drive's Burn works outside combat: once a week it covers a fuel shortfall of up to 4 plus twice the mark, for 1 hull.

**Upgrades and parts.** Each module has three marks, Mk I to Mk III. Mk II costs 200 credits and 3 parts; Mk III costs 350 credits and 6 parts. Parts come from combat salvage and boarded wrecks, and shipyards sell them at 40 credits each. Selling a module returns half the current slot price. All of this happens on the Ship screen, which works as the shipyard when docked at a hub port.

**Appearance.** The ship art shows what is installed. Each filled slot adds its part to the cutaway and to the combat view, and an empty slot shows a bare mounting. Each of the twelve models has its own look, and every mark adds visible hardware: more pods, plates, bunks or dishes, coils and twin barrels, a patched then reframed canopy. The Ship screen shows the selected module in a close up, or the module on offer when the slot is empty at a shipyard. The player can repaint the hull mark and pattern at a shipyard.

**Repair.** Hull repairs cost 15 credits per point at port, or the Engineer's Patch for free outside combat once per day.

**Second ship.** A late campaign reward can be a second hull. The first release has one ship per run.

## Daily episodes and contracts

One new episode is available each in game day. It is a short scene of 60 to 120 words with an illustration, followed by three choices. Each choice names the stat it tests and shows its odds. The episode is the story spine and the main source of reputation, rare parts and new crew.

**Structure**

1. **Hook.** Two short paragraphs setting a situation, such as the drifting freighter in the mockup.
2. **Choice.** Three options, each tied to a different stat so different crews open different doors.
3. **Roll.** Tap a choice. The game rolls, shows the die and the math, then reveals the outcome text.
4. **Consequence.** Credits, cargo, crew change, morale, a flag that alters later episodes, or a follow on fight.

A failed roll is never a dead end. It gives a worse outcome and sometimes a new complication, such as a skirmish or a debt.

**As built.** An episode appears on arrival, after any place story, on about three arrival days in four. The hook is 60 to 120 words, shown six lines at a time in the readout: page dots sit on the subtitle line, a turned corner and a Tap for more hint sit at the bottom, and tapping the readout turns the page while the choices stay in view. Outcomes are one or two sentences plus a line for each change (credits, cargo, parts, fuel, hull, morale, days, a new crew member, a new system). A fourth option, Walk on by, skips an episode for good, or puts off a Personal Quest step. When a role is missing and a berth is free, a recruitment episode for that role gets a 40 percent head start over the rest of the pool; a ready Personal Quest step gets a 45 percent head start over everything else.

**Story banks (M7).** The place, flight, launch, act, walkout, recruit and epilogue stories are built from three banks of lines instead of fixed templates, about ten times the old volume. Each line can carry conditions, and lines whose conditions match are three times as likely to be picked. Conditions read the crew's background and origin, quirk, role, condition (Tired, Injured, Down), relationships with each other and the Captain, morale, the current Personal Quest stage, the cargo in the hold, the note's standing, the side taken, faction reputation and flags from past events such as a won fight. Each quirk has its own speech verbs and each Captain background its own voice, so the same scene reads differently for a Hothead, a Teetotaler or an old soldier. A sample of 2,028 generated scenes produced 5,454 distinct paragraphs.

**Episodes as built in M7.** 22 more pool episodes: eight Faction episodes (an audit, a charter, seed grain and an open market for each side, a Marshal inspection, a cave in, a dry well, a rival crew), five Crew stories that name a crew member (a galley quarrel, a letter from home, a birthday, a fever, a card game), three Mysteries, four Comic relief episodes, and two cargo episodes that read what is in the hold. Episodes can require an act, a reputation level, a side, a Captain background, cargo, contraband, an injury aboard, or a morale range.

**Episode types**

| Type | Share | Example |
| --- | --- | --- |
| Mystery | 30 percent | A silent freighter, a signal with no source |
| Crew story | 25 percent | A crew member's old bounty surfaces, the pilot wants a day off |
| Faction | 25 percent | A Ariati collector, a settler elder asking for medicine |
| Comic relief | 20 percent | A shipment of live chickens, a drunk marshal |

**Content plan.** The release needs 60 episodes in the pool plus 6 story arc beats that fire in fixed order. Because crew, ship and map are generated, episode text uses tokens such as the pilot's name, the ship's name and the nearest system, and each choice names a role or stat instead of a person. A crew story episode is written for a role and a quirk, and fires for any generated crew member who matches. Episodes that have been seen are not repeated. Recruitment episodes and Personal Quests are part of the pool and are chosen by what the crew is missing.

**Contracts.** Contracts are a separate loop from episodes. They are quick jobs from the board that need no story text, only a destination, cargo and a payoff. They are the reliable income for a weak crew.

## Progression, win and loss

The campaign has three acts of 20 days each, 60 days in all. A short story page marks each new act, written for whether the note is ahead of schedule or behind it. Six story beats run through the acts and fire in order on the first arrival after their day, whatever the episode dice say.

| Act | Days | Goal | Unlocks |
| --- | --- | --- | --- |
| 1 Dust | 1 to 20 | Pay 700 of the Ariati note by the end of day 20 | Mk I yard work, 3 berths (the Captain and 2 hands) |
| 2 Iron | 21 to 40 | Pay 1,800 in all by the end of day 40; choose a side in the water rights dispute: Ariati, Settler League or Free Traders | Mk II yard work, 4 berths, episodes for the side you took |
| 3 Rim | 41 to 60 | Run the final job the Captain's past has been waiting for; clear the rest of the note | Mk III yard work, 5 berths, the two part final job |

**Reputation.** Three factions, the Ariati, the Settler League and the Free Traders, each tracked from -5 to +5 and shown as hostile, cool, neutral, friendly, trusted or sworn. Each point moves buy and sell prices by 2 percent at that faction's ports, and reputation and the side you took decide which episodes can appear.

**The Ariati note.** The ship starts 4,500 credits in debt. Payments are made with the Pay note button on the port screen at any hub or Ariati port (marked with a diamond on the fly map), in steps of 100 or 500, the amount due, or all you can spare. Installments fall due at the end of day 20 (700 paid in all) and day 40 (1,800 paid in all). A paid installment adds 1 Ariati reputation; a miss adds a 400 credit fee and costs 2. A second miss ends the run: the Ariati repossesses the ship. Paying ahead also opens the next mark at the shipyards early. Runs started before 0.18.0 keep the old note of 2,500 (700 and 1,600).

**Difficulty (0.18.0).** Josh often owned the ship by the end of Act One. The cause was luxuries: a hold of fine art or medical stims barely moved the market. Now each crate of a good worth 80 credits or more moves its price by 3 percent instead of 1, so a hold of mixed goods beats a hold of art, and the note is larger. `tests/hardbot.py` plays four levels of captain. For the expert (the best of eight tries on a chart it can read), paid off in Act One went from 38 to 0 percent, in Act Two from 45 to 21, in Act Three from 7 to 36, and the median day from 24 to 53. Fights and enemies are unchanged.

**Story beats.** (1) Day 5: an Ariati clerk calls about the note. (2) Day 21: the first installment, in a paid or a late version. (3) Day 23: the water rights dispute, where the crew picks a side. (4) Day 41: the second installment, paid or late. (5) Day 43: the final job is offered, written separately for each of the five Captain backgrounds (an old sergeant's convoy, a smuggling partner's last run, the Rim Cup race, a fever outbreak, a long con). (6) Day 50: the job itself. Homework done in part one lowers the difficulty of part two by 1. Some finales end in a fight, and only a won fight counts as the job done.

**Endings.** Six outcomes, each with its own epilogue that follows every crew member to a fate set by their quest, their bond with the Captain and their condition:

1. **Debt free.** Pay off the note and keep your ship.
2. **Legend of the Rim.** Finish the final job and reach +5 with the side you took.
3. **Exile.** The Ariati takes the ship, after a second missed installment or at the season's end with a miss on file and more than half the note unpaid.
4. **Still flying.** Day 60 with the note unpaid but the ship still yours.
5. **Stranded** or **The End.** The run ends early when the ship has no fuel, no cargo and no money, or when the Captain goes Down with no clinic, Medic or medbay to stabilize them.

**Loss.** Exile, Stranded and The End are the losing endings. Each shows its epilogue and then the ledger, which offers a new run.

**Replay.** Every New Run generates a new seed: a new sector, ship, candidate crew and faction names. The seed is shown on the Captain screen so a run can be replayed or shared. The Captain editor remembers the last look, and one carry over perk is offered after each ending, such as +10 percent starting credits or a free Personal Quest hint.

## Screens, input and e-ink constraints

The seven mockup screens are the target UI, plus two setup screens at the start of a run. All are 480x800 and share one frame: a title row, a double rule, content, and a bottom action row. The mockups show example characters and a sample ship; in the game these are generated.

| Screen | Purpose | Primary action |
| --- | --- | --- |
| Captain Creator | Pick face, hair, coat, prop, name, background, stats | Confirm |
| Crew Pick | Compare 6 generated candidates, hire 2 | Hire |
| Port | Hub with status and six menu tiles | Open a menu tile |
| Star Map | Choose a destination, shows only known systems | Plot Course |
| Market | Buy and sell with quantity stepper | Buy or Sell, Haggle |
| Crew | Inspect stats and abilities | Assign Station |
| Ship | Inspect modules, empty slots, upgrades | Upgrade |
| Combat | Take a round | Fire, Shields, Flee, Commands |
| Daily Episode | Read and choose | Tap a choice |

**Input.** Touch is primary. Buttons are at least 60 pixels tall. The side buttons map to Back, Next item and Select, so the whole game works one handed without touching the screen.

**E-ink rules**

- Redraw only when something changes. No timers that animate.
- Avoid large solid black fills, which ghost. Use dither or outlines for bars and highlights.
- Prefer one full screen change per action. Use a full refresh every 8 to 10 screens to clear ghosting.
- Selection is shown by a thick border and outline, not by inverting a large area.
- Art is pre dithered 1 bit images, decoded once and cached.

**Fonts.** The system supplies three sizes (20, 24 and 30 pixel). Display type from the mockups (a Western slab face) cannot be loaded as a font, so titles are pre rendered as images where needed and body text uses the system font.

**Faces in the stories (0.18.0).** In crew scenes, departures, goodbyes and hirings, whoever speaks has their portrait beside the words: the one who starts on the left, the one who answers on the right. Since 0.19.0 the one on the right is mirrored, so they face each other.

## UI and UX design philosophy

The interface should feel like sitting in the captain's chair of a worn, working ship. Every choice below serves that feeling while respecting what a 480 by 800 e-ink screen can do.

**The cockpit is the interface.** Each run seeds one of six ship interiors (Hauler, Skiff, Courier, Tramp, Gunboat, Barge). The frame, indicator strip and button placement come from that interior and stay fixed for the whole run, so the player learns one layout and never relearns it. Screens differ in content, not in structure.

**Viewport, readout, controls.** Every game screen has the same three zones. The viewport shows the world (port, flight, event, ship) and is always black space or a black sky with white filled objects. The readout is a white panel that holds all text, because text cannot be drawn white. The controls sit in the key area below: Menu in the same spot on every screen, one primary action per screen, and a bottom bar for the next step.

**Button order.** The main action is the wide button on the left of the bottom bar and is lit; Back is the narrow button on the right. Every screen follows this, setup screens and story pages included. A disabled button shows its label in parentheses, and tapping it explains why.

**Titles.** Scene screens (port, flight, event, combat) put the title and subtitle as the first lines inside the readout, never above the viewport, and the top strip carries only run status. Tool screens (market, dock, fly, ship, crew, cantina) name themselves on the label line under the top strip. Setup screens before launch, the season ledger and story pages use the plain framed header.

**Fill rules.** Space is black. Objects set against space (ships, rocks, hubs, stars) are white filled with a black outline. Shading uses angled hatching only, never vertical or horizontal lines, because angled strokes read as texture on e-ink while straight ones read as scan lines. Portrait backdrops are a soft gray made by a sparse angled dither, so hair, hats and coats stay legible: faces, coats and hat bands white, hair and brims black.

**Information first.** Show the number or fact the player needs to decide, then the flavor. Costs, risk ratings and odds appear before a choice is confirmed. Nothing important is hidden behind a second tap unless it is rarely needed.

**Text never overflows.** Every text block is wrapped and capped at a fixed line count for its panel. Generated text (names, traits, backgrounds, event lines) is length checked across many seeds in automated tests, and anything too long is shortened with an ellipsis rather than clipped. New content must pass those checks before it ships.

**Touch targets.** Buttons are at least 40 pixels tall where space allows, with a gap between neighbors. Small plus and minus steppers are the one exception and always sit beside a large value readout.

**E ink discipline.** Use integer coordinates, three font sizes only (small 20, medium 24, large 30), a budget well under 1024 draw commands per frame, and avoid large flat black fills that can ghost. Redraw only when state changes. Prefer outlines and hatching over solid areas for anything that changes often.

**Determinism and saves.** Anything the player sees must be reproducible from the run seed and the saved counters, so a reload shows exactly the same ship, port, portrait and combat state. UI work must never consume random numbers outside the seeded streams.

**Tone.** Short, plain sentences in a dry, lived in voice. No exclamation marks, no emojis, no dashes in player facing text.

## Technical plan

The game ships as one XTAPP (Lua 5.5, API 2.x) built with the same pack tool as the Gazette and Chess apps. The code stays under the 1024 draw command limit per frame by drawing each screen as a handful of images and text lines.

**Seeded generation.** One run seed drives everything. A small seeded random number generator, written in Lua so results are identical on every device, produces the map, candidates, ship and shop stock. Later random events use a second stream stored in the save, so reloading cannot reroll a result.

**Data.** Content is data files read at startup. Because people, ships and maps are generated, the files hold parts and rules, not finished characters.

| File | Contents |
| --- | --- |
| goods.txt | 12 goods with base price, volatility, legality, cargo size |
| names.txt | Name tables for people, ships, systems and factions |
| parts.txt | Portrait and ship art parts with their ids and slots |
| roles.txt | Role stat templates, skill pools, wage ranges |
| quirks.txt | Quirks with their rule changes |
| modules.txt | Module list with slot, tier, cost, ability |
| genrules.txt | Map generation limits, spacing, trait tables |
| enemies.txt | Enemy stats and behavior scripts |
| episodes.txt | About 60 episodes with tokens, role requirements, choices, outcomes |

**Saves.** One save slot written after every action. It stores the seed, the generated candidates not yet hired, the full crew and ship state, systems added during play, day, credits, fuel, cargo, reputation, flags, seen episodes and the second random stream. The map can be rebuilt from the seed plus the list of added systems, so the save stays small.

**Rendered art (0.18.0, Dec 2026).** Ships, modules, enemies and places are modeled in 3D in Blender (`art3d/`), rendered from one fixed camera and inked to pure black and white with angled hatching (option A, chosen by Josh over three tones and dithering). A ship is a stack of one bit layers: the hull, then for each slot a shadow layer and a body layer, so any loadout is drawn from 39 pieces a hull. Nine port scenes (hub, town and rock, each in an Ariati, Settler League and Free Trader style), the old gate, the hidden settlement, the cache, the cantina, a wreck and a ring storm are whole pictures 456 by 180, and the player's ship, with its real modules, is stamped onto the pad. Everything sits in `app/data/artNN.txt`, 30 KB each, as hex records. If the host refuses the files or the pictures, the vector art below is drawn instead and the title screen says why.

**Rendered portraits (0.19.0, Dec 2026).** Every face, hair, beard, coat and extra is a 3D model based on Josh's drawings, fitted to each of the six faces and inked in the same hatched black and white as the ships (0.19.1, chosen by Josh over the three tones of 0.19.0). The full beard is long and bushy. The short beard, mutton chops and full beard have the colour of the hair (0.19.2): light, with drawn strands. The mustache and goatee are black. Portraits have no backdrop and no frame on any screen (0.19.3, Josh's rule).

**More looks (0.20.0).** Ten hairs (Buzz cut, Long, Ponytail, Braids, Afro, Dreads, Pompadour, Bob, Side part, Spikes), five beards (Stubble, Handlebar, Walrus, Braided, Forked), five coats (Duster, Poncho, Bomber, Space suit, Dress suit) and ten extras (Western hat, Officer cap, Knit cap, Goggles, Glasses, Cigar, Headset, Scarf, Scar, Optic). Under the three hats tall hair is swapped for a flatter one (`UNDER` in `portrait.lua` and `art3d/ptstack.py`), and the hat clears what is above it. The save holds `looks`, the number of the set of looks its run started with, because the crew is made again from the seed: older runs keep their faces. When adding parts, add a row to `LOOKS` in `gen.lua`, never change an old one.

**Changing a look (0.21.0).** The crew screen has a Change look button for whoever is selected, the Captain included. The page has the large portrait, the same seven settings as the captain creator (`draw_opts`, `tap_opts`) and Random. Changes are free, apply at once and show everywhere; Undo changes goes back to the look from when the page was opened. All parts are offered in older runs too. The save lists only changed crew (`restyled=id:face.hair.beard.coat.prop.eyes.mouth`). Random uses a generator of its own, so it never moves the dice of the run. The extra once labeled Grey beard is the bandana Josh drew: it covers nose and mouth, is tied behind the head, and a beard shows below it.

**Art pipeline, before 0.18.0 and as the fallback.** Portraits, ships and the map are drawn natively from generated parameters with polygons, polylines and circles, so any generated character or hull has art and no image files are decoded. Device notes show PNG decode closed the app in early probes, and layered transparency is unproven, so the original layered image plan was dropped.

| Asset | How it is drawn |
| --- | --- |
| Portrait, 76 to 140 px | Coat, ears, face shape (6), eyes and mouth, beard (6), hair or hat (6), prop (6), about 25 draw commands |
| Ship | Engine bell and block, spine, fin, bridge, cargo pods and turret appear only when installed |
| Sector map | Systems as circles by kind, routes as heavy, light or dashed lines, storm rings |
| Fixed art | Hub, market and episode banners, enemy ships and icons, pre rendered as dithered JPEGs later |

The most complex screen so far issues 254 draw commands, well under the 1024 limit.

**Style risk.** Vector portraits are cleaner and more graphic than the engraved mockups. If they feel too plain on the device, a hatch shading pass can be added to hair and coats, since polylines are cheap.

**Size budget.** Target under 800 KB total, mostly art parts and episode text.

**Milestones**

| Milestone | Scope | Result |
| --- | --- | --- |
| M1 Generation | Seeded generator, vector portraits and ships, Captain Creator, Crew Pick, starter module pick, sector map (built as v0.1.0) | A new Captain, crew pool, ship and map on every run |
| M2 Trade | Port, star map, market, fuel, saves (done, v0.3.x). Also built: flight screen with progress bar, status bar with calendar, purse, fuel, hull and hold dropdowns, place banners, hatch shaded art, white on black map with collision avoiding labels, story scenes at launch, departure, in flight, first landing and season end (v0.4.0) | Playable, story told trading loop on a bare ship (complete) |
| M3 Crew | Crew screen, stations, wages, morale, cantina hiring (done, v0.5.0 to v0.7.0). Also built: up to two starting hires, stations that add a roll bonus, a cockpit interface with six ship interiors, and readout panels | People matter to the numbers |
| M4 Combat | Combat screen, enemies, unarmed options (done, v0.8.0 to v0.9.0). Also built: turn by turn orders with odds on every button, crew Commands, Surrender, a battle viewport with both ships and effects for shots, shields, hits and repairs, and salvage loot. Module abilities moved to M5 | Skirmishes on jumps (complete) |
| M5 Ship | Slot purchases, module screen, upgrades, appearance (done, v0.9.0 to v0.9.3): twelve modules across six slots, hub shipyards, three marks paid with parts, unique art for every model and mark, a close up on the Ship screen. Abilities, repaint and faction stock moved to the parking lot | Customization complete (complete) |
| M6 Episodes | Episode engine, recruitment episodes, map expansion quests, first 20 episodes (built in v0.10.0 to v0.11.0): an episode on 75 percent of arrival days, seeded so reloads agree; 20 episodes across Mystery, Crew story, Faction and Comic relief with 60 to 120 word hooks and page turning; 4 recruitment episodes; 3 expansion quests that add a gate, a settlement or a cache to the map; 18 Personal Quest episodes in six chains; cantina rumors found by scanning; flags that chain later episodes; a Marshal bounty fight; four new scene illustrations | Story layer playable (complete) |
| M6.5 Crew and ship depth | Pulled from the parking lot before M7 (first pass in v0.12.0): hidden relationship stat, Tired crew, Injured and Down crew with healing, the Medic's Stim, Rest a day at the dock, module abilities in combat (Overload, Pierce, Harden, Reflect, Spot, Jam, Sprint) and the Stovepipe Drive's Burn | Every person aboard has a condition and a history; every module does something in a fight |
| M7 Content | 60 episodes, 3 acts, endings, balance pass (done, v0.13.0): 76 episodes in all (42 pool, 18 quest, 16 story beats); acts with unlocks; the 2,500 credit Ariati note with two installments; faction reputation and sides; six endings with crew fates; story banks about 10 times larger; a five row combat grid for a full crew; Gunship and installment balance | Complete campaign |

**Open questions.** Final title (Rim Runner is a working name). Whether to include boarding in the first release. Whether the pre rendered Western title images are worth the size cost. How many Personal Quest chains fit in the size budget.

## Parking lot

Ideas to revisit once the initial build is complete. Nothing here is scheduled.

| Idea | Detail |
| --- | --- |
| Deeper story writing | Expand the written text for story moments significantly. Scenes should reference previous events (a raid survived, a debt paid, a lane flown) as well as each crew member's backstory, and show interactions between crew members. |
| Game length options | Once the mechanics are complete, let the player choose the season length: 60, 120, or 360 days. Wages, ranks, pricing pressure, episode count and pacing would need rebalancing for each. |
| More modules and enemies | Add more module models per slot beyond the current two (for example a Flak Battery, Cold storage, a Med bay module) and more enemy types beyond the four (bounty hunters, an Ariati dreadnought, rival traders, salvage drones). Each needs its own close up art, ship art per mark, combat behavior and salvage table. |
| Repaint and faction stock | Left over from M5. Repainting the hull mark and pattern at a shipyard. Shipyard stock chosen by the port's faction instead of by week. (Module abilities were built in M6.5.) Left over from M7: a faction contract board. For now each side's work arrives as episodes for the side you took. |

## Player aids (0.16.0)

* The indicator strip labels every reading in words: Fuel, Hull, Credits, Hold, Day and Morale.
* Each port records what it pays for every good when you visit it. The market shows the best price seen elsewhere for the selected good, and the fly map shows what a port paid, on the day you saw it, for the goods in your hold.
* The port screen shows the next installment and, where it can be paid, a Pay note button.

## Clarity pass (0.16.1 to 0.17.0)

* Status strip: two rows of three readings, each a word, a small instrument and a number. Each cockpit uses its own instruments and frames.
* The note key sits in every port button layout: Pay note at hubs and Ariati ports, Note elsewhere.
* Combat: the first tap on an order explains it (who rolls, the odds, what a hit or a miss does); a second tap, or the bottom bar, carries it out.
* Events and story choices show the odds and what failing costs.
* The fly map zooms to the known systems, marks visited ports with a dot, and keeps labels on the map.
* Disabled buttons name the reason (Tank full, No berth, Mk II in Act Two, Upgrade needs 3 parts).
* Market: an arrow key in the header, haggling asks first and states the stakes, and on side key ships the lower panel lists prices seen elsewhere. The dock panel lists lanes out and their fuel.
* Home states the goal; the hire details split into skills and story pages; the port shows a trading tip on the first trips.

## Build note (0.17.1)

`prebuild.py` runs before bundling and moves every episode `text` and outcome `t` string of 40 bytes or more into `data/eptext.txt`, leaving its number in the code. `R.ep_tokens` turns a number back into text, reading the file once.
