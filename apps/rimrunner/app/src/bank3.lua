-- Story bank, part three: solo scenes, departures, arrivals, acts, endings.
local B = {}

-- the captain alone; bg limits a scene to one captain background (1 soldier, 2 smuggler, 3 pilot, 4 doctor, 5 hustler)
B.SOLO = {
  { t = "Night Watch", p = { "The ship was quiet. {cap} took the late watch alone, with a cold mug and the lane stretching ahead.", "It is a strange job, {cap} thought, to be responsible for a hull full of other people's hopes. The drive hummed. The stars did not move.", "Eventually the chart blurred and the mug went cold. The ship carried on regardless, and so did the Captain." } },
  { t = "Old Charts", p = { "{cap} spread an old paper chart across the table, the kind with coffee rings and handwritten notes in the margin.", "Half the names on it no longer existed. Half the ones that did had changed hands twice. The Rim moved on, whether anyone kept up or not.", "The chart went back where it lived. Some things were worth keeping even when they were wrong." } },
  { t = "Talking to the Ship", p = { "Nobody else was awake, so {cap} talked to the ship. Not out loud, exactly. More of a thought pressed against the bulkhead.", "The ship answered the way ships do, with a groan in the frame and a flicker in the lights. It was not much of a conversation. It was enough.", "Then the drive note settled and {cap} went back to the chart, feeling less alone than the empty corridors said." } },
  { t = "The Ledger", p = { "{cap} opened the ledger and read it from the first page, the way some people read old letters.", "Every crate bought and sold, every wage paid, every bad decision written down in a steady hand. It added up to a ship that was still flying.", "That was not nothing. On the Rim, that was close to everything." } },
  { t = "Inventory", c = "cargo", p = { "{cap} walked the hold with a lamp, counting {good} by touch.", "There was a particular comfort in cargo. It was money that had not happened yet, sitting in the dark, waiting to be somewhere else.", "The last strap checked, {cap} switched off the lamp and let the hold go back to its silence." } },
  { t = "The Note", c = "debt", p = { "The Ariati note lived in a folder in the Captain's locker, and tonight {cap} took it out and read it again.", "{debt} credits. The number did not care how hard anyone worked. It only cared whether it was paid.", "{cap} put it away and went to bed. Tomorrow there would be a market, and a market was a chance." } },
  { t = "Free and Clear", c = "debtfree", p = { "{cap} took the old Ariati note out of the locker and looked at the stamp across it: PAID.", "There had been nights when this piece of paper was the heaviest thing aboard. Now it weighed what paper weighs.", "{cap} folded it into the log book, a bookmark for the page where the ship became theirs." } },
  { t = "Old Drills", c = "", bg = 1, p = { "{cap} woke before the alarm, as always, and lay listening for footsteps that would never come. Old barracks habits.", "Somewhere a sergeant was still shouting at recruits. Somewhere the war was still a reason. Out here it was only a story nobody asked to hear.", "{cap} got up, made the bunk with square corners, and went to make the coffee. Some habits were worth keeping." } },
  { t = "Hidden Spaces", bg = 2, p = { "{cap} ran a hand along the bulkhead behind the galley, feeling for the seam. Every ship had a hiding place, if you knew where to knock.", "This one had two. Old smuggler's luck, or an old smuggler's ship. {cap} did not ask which.", "The panel went back, quiet as a secret. You never knew when a secret would come in handy." } },
  { t = "Hands on the Stick", bg = 3, p = { "{cap} took the helm for the night shift and switched off the autopilot, just to feel the ship again.", "She was heavy and stubborn and drifted left when she was tired. So did most pilots. {cap} let her drift a little, then brought her back.", "By morning they understood each other better. A ship and a pilot can have that, if they are patient." } },
  { t = "The Old Bag", bg = 4, p = { "{cap} unpacked the old medical bag and checked every instrument, though nothing had been used in weeks.", "A doctor who stops checking the bag stops being a doctor. {cap} had heard that from an old teacher and had never been able to forget it.", "Everything clean, everything ready. That was the only promise a doctor could make out here, and {cap} kept it." } },
  { t = "Practice", bg = 5, p = { "{cap} practiced a smile in the dark of the viewport. The one for customs officers. The one for buyers. The one for the Ariati.", "Charm was a tool like any other. It wore down if you used it too much and rusted if you did not use it enough.", "{cap} put the smiles away for the night. Tomorrow there would be someone to use them on." } },
  { t = "Alone Aboard", c = "solo", p = { "Nobody else signed on, and the ship was very large with only one person in it.", "{cap} talked to the coffee, the drive and the cargo in turn. None of them answered, which made them better listeners than most.", "One day there would be a crew. For now there was the lane, and the Captain, and that would have to be enough." } },
  { t = "Raider Space", c = "raider", p = { "The lane ran through raider space, and {cap} spent the watch with the lights low and the scope turned all the way up.", "Every blip was a ship until it was a rock. Every rock was a ship until it was a rock again.", "By the end of the watch nothing had come. That was the best thing that could happen out here, and nobody ever thanked it." } },
}

-- one crew member, alone with their thoughts; chosen by goal chain and quest stage
B.FOCUS = {
  kin = {
    pre = { "{N} sat in the bunk with an old photograph, the kind with soft corners from too much handling. A family, before the war. One face was circled in pencil, a long time ago. {N} put the photograph away and lay awake listening to the drive." },
    mid = { "{N} read the letter again by the bunk light. The handwriting was the same as the circled face in the old photograph, only older and shakier. Somewhere past the next port was the end of an eleven year question. {N} did not sleep much, and did not mind." },
    done = { "{N} had a new photograph on the bunk wall now: two people outside a prefab hut, squinting into a dust storm, smiling anyway. {N} looked at it every night before sleeping. It was the best picture anyone aboard owned." },
  },
  debt = {
    pre = { "{N} counted out the week's wages on the bunk and set half aside in a tin, the way it had been done every week for nine years. The tin went to a collector at the next port. It always did. {N} closed the lid and lay back and did the sums again, as if they might change." },
    mid = { "{N} had the copy of the old note spread on the galley table, and was reading the forged signature over and over. Nine years of paying for a name that was not even theirs. The anger came slowly, the way the tide comes, and {N} let it." },
    done = { "{N} still had the old tin. Now it held seeds, a few coins and a ticket stub from a dance hall. It rattled with things that belonged to nobody but {N}." },
  },
  past = {
    pre = { "{N} practiced signing a name on the back of a ration wrapper: the old name, the new name, the old name again. Then the wrapper went into the galley stove, and {N} watched it burn all the way down." },
    mid = { "{N} sat with their back to the wall in the galley and watched the door for an hour. Somewhere a file with an old name on it was sitting in an iron cabinet. Somewhere a man wanted to sell it. {N} wanted very badly to stop watching doors." },
    done = { "{N} had stopped sitting with their back to the wall. Nobody else aboard noticed, but {N} did, every single meal, and it felt like spring." },
  },
  home = {
    pre = { "{N} measured the dead space behind the galley with a length of string, and drew shelves on the back of a cargo slip. Nothing fancy. Somewhere to put a few things that would stay put. The slip went into a pocket, folded small, like a wish." },
    mid = { "{N} had hung a curtain over the bunk, and behind it was a shelf with four books, a lamp and a jar of buttons. It was the first room {N} had ever had. It was two feet wide. It was perfect." },
    done = { "{N} had a framed deed hanging over the bunk now, for a hillside with a creek on it. Some nights {N} read it like a story before sleeping. It always ended well." },
  },
  core = {
    pre = { "{N} took the old postcard out of the locker: white towers on a blue world, sharp as a promise. The corners were soft from twenty years of handling. {N} looked at it for a long time, then put it back exactly where it lived." },
    mid = { "{N} had a liner schedule pinned next to the postcard now, with one date circled. It was a long way off. It was the closest the towers had ever been." },
    done = { "{N} had seen the towers. There was a new postcard in the locker now, bought on the spot, slightly crooked, and on the back {N} had written one word: real." },
  },
  grudge = {
    pre = { "{N} sharpened a knife in the galley for no reason anyone had asked about. Somewhere out there was a man in a grey coat who had burned an orchard for tax. {N} did not want the knife for him. {N} just wanted to be ready, the way some people want to be warm." },
    mid = { "{N} had page nine of the ledger folded into a shirt pocket, and touched it the way some people touch a medal. The proof was there. What to do with it was a harder question than finding it had ever been." },
    done = { "{N} had stopped sharpening the knife. It sat in a drawer now with the spoons. {N} laughed more, and slept, and the ship was better for both." },
  },
}

B.DEPART = {
  "The clamps released with a clank that went through the whole frame. Dock lights slid by the viewport and then fell behind.",
  "Thrusters pushed the ship gently clear of the dock. For a few seconds nobody spoke, and then the drive caught.",
  "The traffic controller gave a tired clearance and the ship eased off the pad. Beyond the glass, the void opened up.",
  "With a shudder and a roar the ship lifted. The port shrank behind them until it was just another light among the lights.",
  "Dock hands waved from the gantry as the {ship} pulled away. Nobody aboard waved back, but everyone thought about it.",
  "The ramp came up, the seals hissed, and {from} turned into a picture on the viewport, then a speck, then nothing.",
  "Clearance came late and grudging, the way it always did at {from}. The {ship} backed off the pad like a cart horse leaving a stable.",
  "A last bump against the docking ring, a last groan from the clamps, and the ship was free and falling outward.",
  "The drive lit on the third try, which on the {ship} counted as the first. The crew let out a breath nobody admitted to holding.",
  "Somebody in the control tower wished them luck over the open channel. It was unusual enough that the whole bridge remembered it.",
  { "The ship rode heavy with {good}, sluggish off the pad and slow to answer the helm. Full holds fly like full stomachs.", "cargo" },
  { "The hold was empty and the ship leapt off the pad like a dog let off a lead.", "nocargo" },
  { "Nobody looked at the third crate on the way out. Everybody thought about it.", "contra" },
  { "The fuel gauge settled lower than anyone liked as the drive warmed. Every jump counted now.", "lowfuel" },
}

B.LANE = {
  plain = { "The lane ahead is an ordinary one, with no patrol and no word of trouble.", "Plain space ahead: no beacons, no patrols and, with luck, no surprises.", "The lane is a quiet one. The dock gossip had nothing to say about it, which is the best thing gossip can say." },
  patrol = { "The lane ahead is patrolled. Expect a hail from the Marshals and a long look at the manifest.", "Marshal beacons blink along the lane like porch lights. Safe, mostly, and slow.", "A patrolled lane: tidy, watched and taxed, like a good road in a bad town." },
  raider = { "Word on the dock was that raiders work this lane. The Captain checked the locks twice.", "Raider space. The kind of lane where pilots fly with one hand and pray with the other.", "Every dockhand at {from} said the same thing about this lane: do not stop for anybody." },
}

-- a crew member's remark on leaving, by role; conds pick the mood
B.DEPART_SAY = {
  Captain = { "We are not late. We are exactly as early as the lane allows.", "Steady as she goes. Somebody write that down, it sounds official.", "Next stop, {dest}. Try to look like we meant to go there." },
  Pilot = { "The lane is quiet. I do not trust quiet.", "Hold on to something. Or someone. I am not fussy.", "She is pulling left again. I like a ship with opinions." },
  Medic = { "Everyone sleeps better once somebody has checked on them.", "If anybody feels sick, tell me before you are sick, not after.", "I packed extra bandages. Do not make me use them." },
  Engineer = { "This ship holds together on spit and good intentions.", "If you hear a bang, that is normal. If you hear two bangs, call me.", "The drive likes this lane. I can tell. It purrs." },
  Gunner = { "Give me a target and a minute and I will give you a lesson.", "Guns are warm. Let nobody say we were not polite about it.", "Raiders are like weather. You do not argue with them, you prepare." },
  Trader = { "Every crate down there is a story waiting for the right price.", "We are flying money, friends. Do not drop it.", "I have a buyer in mind at {dest}. I have a backup buyer too. I always have a backup buyer." },
  Deckhand = { "Somebody has to carry it. May as well be me.", "Straps are tight, crates are dry, and I am hungry. All normal.", "If the cargo shifts, blame the pilot. I tied it proper." },
}
B.DEPART_MOOD = {
  { "{N} was humming. Actually humming. Morale on the {ship} had never been better.", "highmorale" },
  { "{N} said nothing at all on the way out, which was worse than complaining.", "lowmorale" },
  { "{N} was still bandaged from the last fight and refused to sit down for the launch.", "hurt" },
  { "{N} fell asleep in the launch chair before the clamps had even released.", "tired" },
  { "{N} looked at the note pinned above the chart table, then at the fuel gauge, then decided not to look at anything.", "debt act2" },
}

-- arrivals
B.KIND = {
  hub = {
    "A great wheel of docks turns slowly in the light of the local star. Ships queue at every spoke, and the traffic controllers sound permanently exhausted.",
    "The hub port rises out of the dark like a stack of lit windows. Cargo cranes swing between the docking rings, and the air smells of coolant and fried noodles.",
    "The station is vast and old, patched where it should have been replaced. Every corridor hums with trade and every trader seems to be talking at once.",
    "Three docking rings, nine hundred berths and one exhausted harbor master. The hub never sleeps, mostly because it cannot afford to.",
    "The hub glitters like a chandelier somebody hung in the void. Up close, every crystal is a cargo pod, and every pod has a price.",
    "Banners for a dozen companies hang from the main concourse, most of them faded, two of them bankrupt. Business carries on under them anyway.",
  },
  town = {
    "A cluster of pressure domes sits on a pale plain, each ringed by hand built walls. A single landing pad is marked with fading paint and a windsock that has nothing to measure.",
    "The frontier town spreads across a shallow crater, a few dozen lit windows against a wide dark. Dust drifts across the landing field in slow ribbons.",
    "Low houses and a tall water tower. The landing field is a flat square of packed earth, and children run beside the ship as it settles.",
    "One main street, two churches, three saloons and a general store that sells everything badly. The town has the look of a place that was meant to be temporary forty years ago.",
    "The town sits in the shadow of a dead volcano, its domes huddled like sheep. Somebody has painted a mural on the water tower: a ship, a sunrise, a promise.",
    "Wind turbines turn slowly on the ridge above town. The landing field has one tractor, one dog and one official who is also the mayor.",
  },
  rock = {
    "The rock is more machine than moon. A derrick rig crawls over the surface, ore carts rattle on rails, and the dock is a steel cradle bolted into raw stone.",
    "An asteroid hollowed like a honeycomb, with a crane arm for a front door. Miners in patched suits wave the ship in with lamps.",
    "The dock hangs off the side of the rock on cables and prayers. Everything here is built to be bolted down, and most of it has been welded twice.",
    "The rock spins slowly, and so does the dock, and so does everyone's stomach until they get used to it. The miners never do. They just stop mentioning it.",
    "A single bar, a fuel pump and a chapel the size of a closet. The rock has everything a person needs and nothing a person wants.",
    "The landing cradle on this rock is older than the war. The dockhand who works it might be too.",
  },
}
B.FACTION = {
  { "The Ariati runs the port, and it shows. Everything is clean, everything is labelled, and everything has a fee posted in small print beside the door.", "Ariati grey on every wall. A clerk at the gate stamps your papers without looking up, and the stamp costs extra.", "The Ariati keeps this port very orderly. Too orderly. The dockhands work like they are being watched, because they are." },
  { "The Settler League keeps the peace here. Signs are hand painted, the people are plain spoken, and nobody locks a door they do not have to.", "Settler country. A bell rings at sundown, everyone stops work, and the whole town eats supper at the same time.", "The Settler League runs this place on handshakes and stubbornness. It has worked so far." },
  { "Free Traders hold the docks. Flags from a dozen homeworlds hang from the gantries, and every second person is shouting a price at the other.", "The Free Traders run this port like a bazaar run by a debate club. Everything is for sale, and everything is up for argument.", "Free Trader rules: no tariffs, no questions and no refunds. The dock is loud and honest in its own way." },
  { "The Marshals keep order, quietly and thoroughly. The streets are tidy, the stares are long, and a badge turns up whenever someone raises a voice.", "A Marshal post sits on the hill above town, its flag snapping in the wind. Everyone below walks a little straighter.", "Marshal country. Smugglers land here carefully, and only once." },
  { "The Dust Union owns this place. Red grit lines every seam, hard hands shake yours without being asked, and the mess hall is the busiest room in town.", "Union posters on every wall: fair wages, safe shafts, one voice. The miners here look tired and proud in equal parts.", "The Dust Union hall is the biggest building in town, and on shift change the whole place pours out of it singing." },
  { "The Mercy Church tends the port. A bell rings the hours, the chapel door is always open, and a bowl of soup is offered to every new arrival, whether they ask or not.", "Mercy Church country. The sisters meet every ship with soup and a blessing, and the soup is better than the blessing, but only just.", "The Mercy Church runs a hospital, a school and a dock here, in that order of importance." },
}
B.REACT = {
  Pilot = { "looked the dock over with a pilot's eye and sniffed. \"Landing cradle is a little tight. We will manage.\"", "set her down so gently the coffee did not ripple, and then looked around to make sure everyone had noticed.", "had already found the best departure lane on the chart, just in case." },
  Medic = { "asked where the clinic was before asking where the cantina was, which is the sort of thing a medic does.", "sniffed the air and said the water here was probably safe to drink, boiled, twice.", "made everyone wash their hands before going ashore. Nobody argued. Nobody ever does." },
  Engineer = { "stared at the dock machinery with open professional envy. \"That coupling is older than I am,\" came the verdict.", "was already bartering with a dockhand for a part the ship did not strictly need.", "listened to the dock cranes for a while and diagnosed three of them from the sound alone." },
  Gunner = { "counted the exits and the guards without seeming to. \"Could be worse,\" came the report. \"Could be better.\"", "noted which roofs had a clear line of sight to the pad, out of habit.", "checked the sidearm, then checked it again, then went to find a drink." },
  Trader = { "already had a notebook out. \"There is money here,\" came the verdict. \"The only question is whose.\"", "was reading the market board before the ramp was down.", "sniffed the air and said, with total confidence, that the {good} would sell here. Nobody asked how a person can smell a price." },
  Deckhand = { "shouldered the first crate before anyone had finished asking. \"Where to?\"", "had the ramp down and the cargo net open before the engines had cooled.", "was already talking to the dock crew like an old friend. On the Rim, every deckhand is everyone's old friend." },
  Captain = { "stood at the top of the ramp and took a long breath of the port air, whatever it smelled of.", "paid the dock fee in coins and got a nod from the harbor master, which was worth more than the receipt.", "looked over the port, the ship and the crew, and found all three still standing. A good start." },
}
B.REACT_Q = {
  Superstitious = "touched the ground at the foot of the ramp for luck before taking a step.",
  Gambler = "had already found out where the card game was.",
  Hothead = "squared up to a dockhand over a parking space before anyone could stop it.",
  Sentimental = "said this port reminded them of somewhere, and would not say where.",
  Teetotaler = "looked at the line outside the saloon with deep and silent judgment.",
  Frugal = "had already found the cheapest place to eat and the second cheapest, for variety.",
  ["Night Owl"] = "was the only one aboard still wide awake for the night market.",
  ["Loyal to a fault"] = "stayed with the ship until the Captain was ashore, as always.",
}
B.ARRIVE_CLOSE = {
  "Dock fees were posted. The ship was tied down. There was a day of business ahead.",
  "The crew tied the ship down and counted what was left of the fuel. Then came the business of the day.",
  "Gangways clanked into place. The first thing anyone did was look for a hot meal, and the second was look for a buyer.",
  "The harbor master logged them in with a yawn. Another ship, another day, another set of debts and dreams.",
  "Somebody found the coffee before anybody found the market. Priorities.",
  { "The {good} would not sell itself. The crew went to see who was buying.", "cargo" },
  { "The Ariati office had its lights on. {debt} credits owed, and here was a place to pay some of it.", "debt" },
}

-- act transitions: variants for ahead, on track, behind on the note
B.ACT = {
  [2] = {
    ahead = { "Twenty days gone. The first installment on the note was paid, and paid early, and the Ariati clerk had looked almost disappointed.", "Word gets around the Rim fast. The {ship} was a ship that paid its debts, and doors that had been shut began to open: better marks at the shipyard, a berth for one more hand.", "But the Rim never stays quiet. Out past the busy lanes, the Settler League, the Ariati and the Free Traders were squaring up over the same water, the same ore, the same future. Sooner or later every ship would have to pick a side." },
    behind = { "Twenty days gone, and the first installment was missed. The Ariati added its fee, and its interest, and a polite letter that was not polite at all.", "The crew felt it. A ship behind on its note is a ship that might be taken, and everyone aboard knew what that would mean for them.", "And the Rim was getting hotter. The Settler League, the Ariati and the Free Traders were squaring up, and a ship with a debt was a ship anyone might buy." },
  },
  [3] = {
    ahead = { "Forty days gone. Two installments paid. The {ship} had a name now, at least on the docks where names were spoken.", "The shipyards opened their best work to her, and the cantinas made room for one more hand. There was money in the strongbox and stories in the galley.", "And the Captain's past, which had been patient for a long time, finally caught up. Some debts are not written on an Ariati note." },
    behind = { "Forty days gone, and the Ariati's patience was running thin. One more missed payment and the ship would belong to someone else.", "The crew stopped talking about the future in the galley. Some of them started reading the job boards in every port.", "And then, as if the Rim had a sense of humor, the Captain's past came knocking with one last job. It might be the way out. It might be the end." },
  },
}

-- endings: each a short run of paragraphs; fates add one line per crew member
B.END = {
  free = { "The last landing of the season. The {ship} came down soft at {from}, and for the first time in sixty days nobody aboard owed anybody anything.", "The Ariati clerk stamped the note PAID and pushed it across the counter without a word. The Captain framed it. It hangs in the galley still, above the coffee.", "Debt free. Ship and crew and all. On the Rim that is not a small ending. It is the best one there is." },
  legend = { "By the end of the season everyone on the Rim knew the {ship}. Dock kids played at being her crew. Barkeeps told stories about her that were mostly true.", "{side} made the Captain an offer at the last landing: a commission, a charter, a place at the table where the Rim gets decided. The Captain took it, with the crew standing behind.", "They say every legend starts with a bad ship, a big debt and a crew nobody else would hire. They say it about the {ship}, anyway." },
  exile = { "The Ariati came for the {ship} at {from}, with papers and two cutters and a very polite clerk who did not meet anyone's eye.", "The crew carried what they could down the ramp: a few bags, a coffee pot, the cat if there was one. The Captain was the last off, and did not look back until the ramp came up.", "There are other ships, the dock gossips said. There are other seasons. There are always people on the Rim with nothing left to lose. Now there were a few more." },
  flying = { "Sixty days. The {ship} came in for the last landing of the season with a hold half full, a note half paid and a crew that was still, against all odds, a crew.", "The Ariati would want its money. The fuel would want its money. The crew would want its money. That was the Rim, and it would still be the Rim tomorrow.", "But the ship was still flying. Out here, that was a victory, even if nobody threw a parade for it." },
  stranded = { "On the last day the {ship} sat dry at the dock. No fuel, no cargo and no credits to fix either.", "The Captain signed the ship over to the port authority for the berth fees and walked the dock one last time.", "It was not the ending anyone wanted. The Rim does not ask what anyone wanted." },
  down = { "The Captain went Down far from any clinic, and did not get up again.", "The crew buried their Captain on a rock with no name, and the {ship} was sold for its debts at the next hub.", "They say the cat stayed on the rock for a week afterward. Nobody could get it to leave." },
}
B.FATE = {
  quest = {
    kin = "{N} went to live near the camp past the dust belt, to be close to the only family left. They write every month.",
    debt = "{N} kept the empty debt tin as a reminder, and never borrowed another credit as long as they lived.",
    past = "{N} signs every receipt with the real name now, in big letters, just because it is possible.",
    home = "{N} built a small house on the hillside with the creek, and planted beans in long straight rows. Nobody ever stole them.",
    core = "{N} saw the white towers, came back, and told the story so many times that the dock kids learned it by heart.",
    grudge = "{N} let the old grudge go and found there was room for a whole life in the space it left behind.",
  },
  warm = { "{N} stayed with the Captain, season after season, and never once asked to leave.", "{N} said it was the best crew they had ever flown with, and meant it.", "{N} named a child after the ship, which the ship took as a great compliment." },
  cold = { "{N} took a berth on a freighter at the next port and did not say goodbye.", "{N} left with the season's wages and a short handshake. Some crews only ever share a ship.", "{N} stayed to the end out of pride, and left the day after out of habit." },
  hurt = { "{N} carried a scar from the season, and showed it off at every cantina on the Rim." },
  role = {
    Pilot = "{N} flew the Rim for thirty more years and never once crashed, though there were some close calls they did not discuss.",
    Medic = "{N} opened a clinic in a frontier town, where they still talk about the doctor who arrived on the {ship}.",
    Engineer = "{N} kept a spanner from the {ship}'s drive room on a shelf at home, polished, for luck.",
    Gunner = "{N} went back to shooting tin cans for dock kids, and told them the raider stories with only a little exaggeration.",
    Trader = "{N} opened a trading post at a hub port, and gave the {ship} a discount forever.",
    Deckhand = "{N} found work on bigger ships, but always said the {ship} was the only one with decent straps.",
  },
}

-- new hands and lost ones
B.CANTINA = {
  "The cantina at {from} was loud and smelled of spilled spirits and fried dough. A piano played somewhere under the noise, badly and with feeling.",
  "The cantina at {from} was half empty and fully dim. A radio in the corner played a ballgame from a world nobody there had ever seen.",
  "The cantina at {from} was the kind of place where the bartender knew everyone's name and most of their secrets.",
  "The cantina at {from} had a sign over the bar that read NO FIGHTING, and three fresh dents in it.",
}
B.WALKOUT = {
  "Morale had been sinking for days. {N} had stopped joining the galley meals, then stopped talking to anyone but the cargo.",
  "It started small. {N} stopped laughing at the jokes, then stopped telling them, then stopped coming to the galley at all.",
  "{N} had been reading the job boards at every port. Everybody noticed. Nobody said anything, which was its own kind of answer.",
}
B.WALKOUT_SAY = {
  "It is not the money, or it is not only the money. This ship has stopped feeling like somewhere to be.",
  "I liked it here, once. I do not know when that stopped.",
  "No hard feelings, Captain. Mostly no hard feelings.",
  "Look after the ship. Somebody should.",
}

return B
