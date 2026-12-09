-- Story bank, part one: settings, character beats, voices, closers.
-- An entry is a string, or { text, conds } where conds is a space separated list that must all hold.
-- Conditions: cargo nocargo contra lowmorale highmorale hurt tired debt debtfree act1 act2 act3
--   raider patrol plain rich poor lowfuel side1 side2 side3 flag:name warm cold
-- Tokens: {A} {B} names, {ship}, {cap}, {good}, {from}, {dest}, {debt}, {due}, {side}, {home}
local B = {}

B.SETTINGS = {
  "The ship ran quiet in the long middle of the trip. In the galley, {A} and {B} had the table to themselves.",
  "Somewhere between one port and the next, the lights dimmed to ship night and {A} found {B} awake in the corridor.",
  "The kettle was on in the galley. {A} was in no hurry, and neither was {B}.",
  "Out past the traffic lanes the stars hung still. {A} and {B} ended up side by side at the observation port.",
  "It was a slow stretch of the lane. {A} wandered aft and found {B} with a crate for a chair.",
  "The drive hummed a steady note. In the cargo bay, {A} and {B} were the only ones still on their feet.",
  "The coolant pumps had a cough that came and went. {A} sat listening to it, and {B} sat listening to {A} listen.",
  "Ship night, third watch. {B} was on the bridge with the lights low when {A} came up with two mugs.",
  "The galley smelled of burned beans and engine grease, which on the {ship} meant breakfast. {A} and {B} were the first ones up.",
  "A loose panel rattled somewhere above the corridor. {A} was hunting for it with a screwdriver when {B} wandered by to help, or to watch.",
  "Between watches the ship belonged to nobody. {A} and {B} shared the long bench by the airlock and a bag of dried fruit.",
  "The chart table glowed in the dark of the bridge. {A} was tracing the lane to {dest} with a finger, and {B} was pretending not to notice.",
  "Someone had left the radio on a music channel from a port three systems back. It had faded to static and one stubborn trumpet. {A} and {B} let it play.",
  "The heaters were losing the argument with the cold again. {A} and {B} sat in the engine room, the warmest place aboard, with their coats on.",
  "Laundry day on the {ship} meant wet shirts hung on every pipe. {A} and {B} were folding what had dried, badly.",
  { "The hold was full of {good}, and the air smelled of it. {A} and {B} were checking the straps for the third time that shift.", "cargo" },
  { "Every crate in the hold had been checked twice and the contraband three times. {A} and {B} had stopped pretending not to think about patrols.", "contra" },
  { "The hold was empty and the ship rode high and light. {A} and {B} played catch with a rag ball in the echoing cargo bay.", "nocargo" },
  { "Nobody had laughed aboard in two days. {A} found {B} in the galley staring at a cold mug.", "lowmorale" },
  { "Somebody had strung lights along the galley ceiling for no reason at all. {A} and {B} were sitting under them, grinning like fools.", "highmorale" },
  { "The med cabinet stood open and the ship smelled of antiseptic. {A} and {B} kept their voices down for the sake of whoever was trying to sleep.", "hurt" },
  { "Half the crew was dead on their feet. {A} and {B} were the half that was still pretending otherwise.", "tired" },
  { "The lane was dashed red on the chart: raider space. {A} and {B} sat on the bridge with the running lights dimmed.", "raider" },
  { "A Marshal beacon pinged at the edge of the scope every hour or so. {A} and {B} kept the manifest within reach.", "patrol" },
  { "The fuel gauge was lower than anyone liked. {A} and {B} were doing sums on the back of a ration wrapper.", "lowfuel" },
  { "The Syndic note sat pinned above the chart table, the figure circled in red. {A} and {B} were both trying not to look at it.", "debt act1" },
  { "Halfway through the season and the note was still a weight in every conversation. {A} and {B} talked around it like a hole in the deck.", "debt act2" },
  { "The last stretch of the season. Every lane counted now, and {A} and {B} both knew it.", "act3" },
  { "The note was paid and the ship was theirs. {A} and {B} had taken to walking the corridors like landlords.", "debtfree" },
  { "There was money in the strongbox for once. {A} and {B} were arguing pleasantly about what to spend it on.", "rich" },
  { "The strongbox rattled when it was shaken, which was a bad sign. {A} and {B} were splitting the last of the good coffee.", "poor" },
  { "The grey cat was asleep on the warmest pipe in the engine room. {A} and {B} had come in to check on it and stayed.", "flag:cat" },
}

-- what a person is doing when the scene opens, by role
B.DOING = {
  Captain = { "{N} was plotting the next leg on the chart table.", "{N} was going over the books with a stub of pencil and a frown.", "{N} was standing at the viewport with a hand on the cold glass.", "{N} was writing in the log, slowly, as if every word cost fuel.", "{N} was checking the strongbox, then checking it again." },
  Pilot = { "{N} was trimming the burn by a hair.", "{N} had the helm in one hand and a sandwich in the other.", "{N} was humming along to the drive, perfectly in tune with it.", "{N} was tapping the nav display like it owed money.", "{N} had both feet up on the console and both eyes on the scope." },
  Medic = { "{N} was counting stims in the medical cabinet.", "{N} was boiling instruments in the galley kettle, which nobody liked.", "{N} was rolling bandages with the care of someone who expected to need them.", "{N} was checking everyone's color without asking permission.", "{N} was reading a medical text so old the pages had gone soft." },
  Engineer = { "{N} was elbow deep in the coolant lines.", "{N} was talking to the drive in a low, encouraging voice.", "{N} had a part in each hand and a third clamped in their teeth.", "{N} was wiping down a gauge that would never be clean again.", "{N} was asleep on the engine room floor with a wrench for a pillow, or pretending to be." },
  Gunner = { "{N} was stripping the cannon feed for the third time.", "{N} was cleaning a sidearm that had never needed cleaning.", "{N} was running targeting drills on empty space.", "{N} was sharpening a knife for no reason anyone had asked about.", "{N} was sitting in the turret, just sitting, the way some people sit in a church." },
  Trader = { "{N} was working the manifest figures with a stub of pencil.", "{N} was reading old price sheets like they were letters from home.", "{N} was practicing a sales pitch on a crate of {good}.", "{N} was counting coins into stacks, then counting the stacks.", "{N} had three ledgers open and was arguing with all of them." },
  Deckhand = { "{N} was lashing down a crate that had worked itself loose.", "{N} was mopping a deck that was already clean.", "{N} was carrying something heavy from one end of the ship to the other, for exercise or penance.", "{N} was patching a cargo net with twine and patience.", "{N} was stacking the galley crockery into a tower that defied physics." },
}

-- how a person shows their quirk
B.QUIRK = {
  Hothead = { "{N} slammed a palm on the nearest bulkhead, then apologized to it.", "{N} was still angry about something that happened three ports ago and did not care who knew.", "{N} kicked a locker shut hard enough to rattle the cups.", "{N} had been looking for an argument all shift and had not found one worthy yet.", "{N} glared at the scope as if raiders might appear out of sheer spite." },
  Gambler = { "{N} shuffled a worn deck and dealt a hand to nobody.", "{N} was flipping a coin and keeping score in a small black book.", "{N} had bet someone a week's dessert on the arrival time.", "{N} rolled a pair of dice across the table and smiled at what came up.", "{N} was offering odds on whether the coffee would boil before the kettle burst." },
  Teetotaler = { "{N} nursed a mug of plain tea and said nothing at all about the spirits in the hold.", "{N} was drinking water from a tin cup with great dignity.", "{N} had hidden the galley rum again and was not taking questions.", "{N} looked at the cantina receipts with quiet disappointment.", "{N} was making cocoa, the one vice allowed aboard by common treaty." },
  Sentimental = { "{N} glanced at a faded picture taped above the bunk, then glanced again.", "{N} was writing a letter that would probably never be sent.", "{N} kept a pressed flower in the log book and checked on it every watch.", "{N} had gone quiet at a song on the radio and pretended it was the dust.", "{N} was telling the ship goodnight under their breath." },
  ["Night Owl"] = { "{N} was wide awake, as always, at the deadest hour of the ship's night.", "{N} had the only lamp lit aboard and a book open under it.", "{N} looked fresh as morning at three in the morning, which annoyed everyone.", "{N} had been up so long the coffee had stopped working and started a conversation.", "{N} was watching the stars with the patience of someone who never sleeps anyway." },
  Frugal = { "{N} was steeping the same tea leaves for a third time and calling it a bargain.", "{N} was darning a sock that had been darned so often it was mostly darn.", "{N} had turned off every light nobody was using, and some people were using.", "{N} was saving the string from the ration packs, for later.", "{N} was eating the stale bread first, on principle." },
  Superstitious = { "{N} knocked twice on the hull for luck and muttered something about omens.", "{N} would not whistle aboard and would not let anyone else either.", "{N} had touched the brass plate by the airlock on the way past, as always.", "{N} was reading the tea leaves in a cup that had held coffee.", "{N} refused to say the name of the next port out loud until they landed." },
  ["Loyal to a fault"] = { "{N} had not questioned a single order since the ship left the dock, and said so with pride.", "{N} was polishing the ship's nameplate, which did not need it.", "{N} had double checked the Captain's straps before anyone else's.", "{N} was ready for orders that had not been given yet.", "{N} defended the ship's honor to the coffee pot, which had started it." },
}

-- habits that come from where a person grew up
B.ORIGIN = {
  ["Old Soldier"] = { "{N} sat with their back to the wall, out of old habit.", "{N} cleaned up after the meal with military speed and no wasted motion.", "{N} still woke at the old reveille hour, whether there was a reason or not." },
  ["Port Born"] = { "{N} could tell what a dock was hauling from the smell of it.", "{N} haggled with the ration dispenser out of pure reflex.", "{N} knew a song for every port on the Rim, most of them rude." },
  Hardscrabble = { "{N} ate every crumb and looked at the plate for more.", "{N} mended things instead of replacing them, out of an old farm habit.", "{N} talked about weather on planets that did not have any." },
  ["Ledger Eyes"] = { "{N} had already noticed the galley stores were three tins short.", "{N} kept a running total of everything in a small neat hand.", "{N} read the fine print on the coffee tin, for practice." },
  Showman = { "{N} told the story with hand gestures that took up the whole galley.", "{N} sang a line of something and bowed to no applause.", "{N} could not walk through a door without making an entrance." },
  Jailbird = { "{N} still ate with one arm curled around the plate.", "{N} noticed every lock aboard, and which ones were worth picking.", "{N} flinched, only slightly, at the sound of a hatch slamming." },
  ["Field Trained"] = { "{N} checked everyone's pupils over dinner without seeming to.", "{N} kept a field kit packed and ready by the bunk.", "{N} could sleep anywhere, anytime, for exactly ten minutes." },
  ["Book Smart"] = { "{N} quoted a philosopher nobody had heard of.", "{N} had annotated the ship's manual in three colors of ink.", "{N} corrected someone's grammar and then apologized for it." },
  ["Back Lane Kid"] = { "{N} knew a shortcut through every corridor aboard, even the ones that did not have one.", "{N} sat facing the door, always.", "{N} had a hiding place on the ship that nobody else had found." },
  ["Steady Faith"] = { "{N} said a quiet word over the meal before anyone touched it.", "{N} kept a small worn book in a shirt pocket.", "{N} had a calm about them that the ship seemed to lean on." },
}

-- what being hurt or worn out looks like
B.COND = {
  Tired = { "{N} was yawning so wide it looked painful.", "{N} had fallen asleep standing up, twice, and denied it both times.", "{N} was running on coffee and stubbornness and was low on both.", "{N} had dark rings under their eyes and a short temper to match." },
  Injured = { "{N} moved carefully, favoring the side that had taken the hit.", "{N} had a fresh bandage and a fresh opinion about raiders.", "{N} winced at every jolt of the drive and pretended it was a sneeze.", "{N} kept one arm in a sling made from a cargo strap." },
  Down = { "{N} was in the bunk with the curtain drawn and the medkit open on the floor.", "{N} lay pale and quiet while the ship flew on." },
}

-- how each kind of person talks
B.VERB = {
  Hothead = { "snapped", "growled", "said sharply" },
  Gambler = { "said with a grin", "said with a wink", "drawled" },
  Teetotaler = { "said evenly", "said primly", "said mildly" },
  Sentimental = { "said softly", "said, eyes far away", "murmured" },
  ["Night Owl"] = { "murmured", "said into the dark", "said quietly" },
  Frugal = { "said", "said dryly", "said, not wasting words" },
  Superstitious = { "muttered", "whispered", "said, touching the hull" },
  ["Loyal to a fault"] = { "said firmly", "said proudly", "said, chin up" },
  Captain = { "said", "said slowly", "said evenly" },
  _ = { "said", "said quietly", "said simply" },
}

-- the captain's voice depends on the life before
B.CAPVOICE = {
  { "said, in the old parade ground voice", "said flatly", "said" },
  { "said, half smiling", "said lightly", "said" },
  { "said, eyes on the scope", "said easily", "said" },
  { "said gently", "said, the way doctors do", "said" },
  { "said with a grin", "said smoothly", "said" },
}

B.CLOSE_WARM = {
  "The ship hummed on. Neither said more, and it was the easy kind of quiet.",
  "They sat a while longer. The lane went by outside, and nothing else needed saying.",
  "Neither of them would admit later that the talk had helped. It had.",
  "The lights ticked up to ship day. Both of them went back to work a little lighter.",
  "{B} refilled both mugs without asking. That was answer enough.",
  "Later, someone found them both asleep at the galley table, mid sentence.",
  "{A} laughed, properly, for the first time in days. The sound went all the way to the engine room.",
  "It was a small thing, a talk at the end of a watch. Ships are held together by small things.",
}
B.CLOSE_COLD = {
  "{B} left first. {A} stayed, and the galley felt smaller than it was.",
  "Neither of them said goodnight. The ship noticed.",
  "The silence after was the kind that follows people around the corridors.",
  "{A} took the long way back to the bunks, the way that did not pass {B}'s.",
  "They would be civil at breakfast. That was the most anyone could expect.",
  "Somewhere a pump coughed. It was the friendliest sound in the room.",
}
B.CLOSE = {
  "Down the corridor a pump coughed and caught. The moment passed, but it left something behind.",
  "Nobody wrote it in the log. It stayed between them and the walls of the ship.",
  "The drive note changed by a hair, the way it does near the end of a lane. Back to work.",
  "Then the scope pinged, and the talk was over, and the ship needed them again.",
  "The kettle boiled dry while they talked. Nobody minded.",
  "It was not much of a talk. It did not need to be.",
  { "Below them the {good} shifted in its straps, and the ship flew on toward {dest}.", "cargo" },
  { "The red figure above the chart table did not change, but it felt a little lighter to look at.", "debt" },
}

return B
