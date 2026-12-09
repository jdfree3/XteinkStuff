-- Story bank, part two: conversations. Each topic is four spoken beats, A then B then A then B.
local B = {}

B.TOPICS = {
  { t = "About Money", l = { "Do you ever add up what we owe on payday?", "Every week. Then I stop adding and start flying.", "The numbers look better when you squint.", "Then squint harder. We have a season to get through." } },
  { t = "About the Rim", l = { "Ever notice how nobody out here asks where you came from?", "They ask where you are headed and whether you can pay.", "That suits me fine.", "It suits most of us. That is why we are out here." } },
  { t = "About Home", l = { "Do you miss it, wherever it was?", "Some days. Mostly the smell of it, if I am honest.", "Mine smelled of machine oil and boiled cabbage.", "Mine too, near enough. Strange how that sticks." } },
  { t = "About Luck", l = { "You think this ship has any luck left in it?", "It has been lucky enough to bring us this far.", "That is not the same as lucky.", "It is the only kind I ever trusted." } },
  { t = "About the Hold", l = { "What is the strangest thing you ever hauled?", "A crate of live bees, and a signed receipt for them.", "And the worst?", "Anything that ticks. I never ask what ticks." } },
  { t = "About the Quiet", l = { "It gets quiet out here, between the lanes.", "You get used to it. Then you start listening for what is under it.", "And what is under it?", "Engines. Always engines. Somebody else's, sooner or later." } },
  { t = "About a Song", l = { "Is that you humming?", "Was I? An old tune. I do not even know the words.", "Keep going. It beats the coolant pumps.", "Do not tell the pumps. They get jealous." } },
  { t = "About Food", l = { "If you could eat one thing right now, anywhere on the Rim, what would it be?", "Fried dumplings from the night market on the hub. With the hot sauce.", "I would settle for anything that did not come out of a ration tin.", "That is the dream, isn't it. Low ambitions, high hopes." } },
  { t = "About Sleep", l = { "How do you sleep with the drive that loud?", "Same way you sleep anywhere. Badly, then all at once.", "I count rivets. There are four hundred and twelve above my bunk.", "You counted. Of course you counted." } },
  { t = "About Stars", l = { "Do you know any of their names?", "A few. My grandmother taught me the ones you can navigate by.", "Which one is that, then?", "No idea. That one is new. Or I am lost. One of the two." } },
  { t = "About Ports", l = { "Best port you ever landed at?", "A rock out past the dust belt. Terrible food, best people.", "And the worst?", "A hub port where they charged me to breathe. Itemized." } },
  { t = "About Old Ships", l = { "This bucket is older than both of us put together.", "She has character.", "She has rust.", "Rust is just character you can see." } },
  { t = "About Rules", l = { "Do you ever think about what we would do if we went straight? Properly straight.", "We are straight. Mostly. Within the meaning of the lane.", "That is not a legal phrase.", "It is out here." } },
  { t = "About Getting Old", l = { "My knees have started making noises in the cold.", "Mine started years ago. You get used to the music.", "Is that what happens? You just get used to it?", "You get used to most things. Then you get older and get used to that." } },
  { t = "About the War", l = { "Were you old enough to remember the war?", "Old enough to remember the ships going over. Not old enough to understand why.", "I am not sure anyone was.", "Some of them thought they were. That was the trouble." } },
  { t = "About Letters", l = { "When was the last time you got a letter? A real one, on paper?", "Two years ago. A bill.", "That does not count.", "It had my name on it. It counts." } },
  { t = "About Weather", l = { "I miss weather. Rain, mostly.", "Rain gets into everything. Boots, bread, bunks.", "That is what I miss about it.", "You are a strange one. I like it." } },
  { t = "About Cards", l = { "Do you play?", "Only for money.", "Then I am not playing with you.", "Wise. I cheat when I am losing." } },
  { t = "About Names", l = { "Who names a ship {ship}?", "Somebody with a sense of humor, or no sense at all.", "Which do you think?", "Look around. Both." } },
  { t = "About Being Lost", l = { "Have you ever been properly lost out here?", "Once. Three days without a beacon. Longest week of my life.", "Three days is not a week.", "It is when you are counting the air." } },
  { t = "About Children", l = { "Do you ever think about settling down? Kids, a garden, the whole business?", "Every time I see a garden. Then I see the fuel bill for getting to one.", "Maybe one day.", "Maybe. The Rim is long and days are short." } },
  { t = "About Ghosts", l = { "Do you believe in ship ghosts?", "I believe in loose wiring and bad sleep.", "That is not a no.", "It is a no with a nightlight." } },
  { t = "About the Captain", c = "warm", l = { "What do you make of the Captain?", "Fair. Stubborn. Owes the ship more than the ship owes back.", "That sounds like most captains.", "It sounds like most people. Pass the salt." } },
  { t = "About Tomorrow", l = { "What do we do when we land?", "Sell, fuel, eat, sleep. In that order if we are lucky.", "And if we are not lucky?", "Then we eat first. Always eat first." } },
  { t = "About Engines", l = { "Can you hear that tick in the drive?", "That tick has been there since before I came aboard.", "Should we be worried?", "Only when it stops." } },
}

-- talk shaped by a person's goal, before the quest, during it, and after
B.GOAL = {
  kin = {
    pre = {
      { t = "About Family", l = { "I had a brother once. Or a sister. Depends who you ask, and I do not ask anymore.", "Had? Or have?", "That is the question, isn't it. The Rim swallowed them after the war.", "The Rim spits things back out, sometimes. Keep your eyes open." } },
      { t = "About Faces", l = { "I look at every crowd for one face. Every port.", "Whose face?", "Someone I lost a long time ago. It is a bad habit.", "It is a good habit with a bad ending so far. Endings change." } },
    },
    mid = {
      { t = "About the Trail", l = { "I have a direction now. A name on a manifest, a postmark. It is more than I had in eleven years.", "And it scares you.", "It terrifies me. What if they do not want to be found?", "Then at least you will know. Knowing is a kind of peace." } },
    },
    done = {
      { t = "About Family", l = { "I keep reading the last letter. It says they are well. It says thank you.", "You did a hard thing, and you did it well.", "We did it. The ship did it.", "Then the ship is family now too. Do not tell it, it will get ideas." } },
    },
  },
  debt = {
    pre = {
      { t = "About Owing", l = { "I owe money. Old money. It never gets smaller, no matter what I pay.", "That is how they like it.", "I borrowed to bury my father. I have been paying for the funeral for nine years.", "Then that is a debt to someone who is gone. The living should not collect it forever." } },
      { t = "About Collectors", l = { "Every time a man with a ledger walks down a dock, my stomach turns over.", "Because of the debt?", "Because of the debt. One day one of them will have my name in it.", "Then we will be standing next to you when he does." } },
    },
    mid = {
      { t = "About the Note", l = { "The signature on my note is not mine. It never was.", "Then you never owed it.", "I owed it for nine years anyway. That is how fear works.", "Then let us make it stop working." } },
    },
    done = {
      { t = "About Being Free", l = { "I keep reaching for my pocket on payday, to set aside the debt money. It is not there anymore.", "Spend it on something stupid.", "Like what?", "Like a hat. Everyone free should own a stupid hat." } },
    },
  },
  past = {
    pre = {
      { t = "About Names", l = { "Did you always go by that name?", "Why do you ask?", "No reason. Some of us collect names like coats.", "Then you know better than to ask. Pass the bread." } },
      { t = "About Badges", l = { "A Marshal looked at me too long on the last dock.", "Marshals look at everyone too long. It is the job.", "I know. I still checked the exits.", "We all have a past. Some of ours just walk around with a badge on." } },
    },
    mid = {
      { t = "About the File", l = { "There is a file on me, somewhere in an iron cabinet. One old job that went wrong.", "Only one?", "Only one that anyone wrote down.", "Then we find the cabinet. Paper burns." } },
    },
    done = {
      { t = "About a Clean Name", l = { "I signed my real name on a cargo receipt today. First time in fifteen years.", "How did it feel?", "Like taking off a coat in summer.", "Then leave the coat off. It never fit you anyway." } },
    },
  },
  home = {
    pre = {
      { t = "About Home", l = { "Do you have anywhere you think of as home?", "This ship, for now. Before that, nowhere for a long time.", "I want somewhere with my name on the door. Even a small door.", "Small doors are the best kind. Nobody important comes through them." } },
      { t = "About a Garden", l = { "If I had land I would grow beans. Just beans. Rows of them.", "Why beans?", "Because nobody ever stole a bean field.", "That is the saddest reason for gardening I ever heard. I love it." } },
    },
    mid = {
      { t = "About the Bunk", l = { "Did you see the shelf I put up? It holds four books.", "I saw. It is crooked.", "It is crooked on purpose. It is mine.", "Then it is the best shelf on the ship." } },
    },
    done = {
      { t = "About the Hillside", l = { "I have a creek on my land. A real creek. I have never seen it.", "One day you will.", "One day. For now the deed is enough. Is that strange?", "No. Most people never get a someday. You have one framed." } },
    },
  },
  core = {
    pre = {
      { t = "About the Core", l = { "Have you ever seen the Core worlds?", "On postcards. Same as everyone.", "I want to see them once. Just to know they are real.", "They are real. Whether they are worth it is another question." } },
      { t = "About Postcards", l = { "I have a postcard of a city with white towers. I have carried it through two wars.", "Show me.", "Not yet. When I have seen it myself.", "Then I will hold you to that." } },
    },
    mid = {
      { t = "About Leaving", l = { "If I went to the Core, even for a season, would the ship hold my berth?", "The ship holds what we hold for it.", "That is not an answer.", "It is the only one anyone ever gets out here. Go and see your towers." } },
    },
    done = {
      { t = "About the Towers", l = { "They were real, you know. The towers. Whiter than the postcard.", "And?", "And I missed the coffee here. The terrible coffee.", "That is the best review this galley ever got." } },
    },
  },
  grudge = {
    pre = {
      { t = "About the Syndic", l = { "Every Syndic badge I see, I see the man who burned our orchard.", "That is a heavy thing to carry around.", "It is the only thing I own that they did not take.", "Then set it down sometimes. It will still be yours." } },
      { t = "About Orders", l = { "I took orders for twenty years. I am done taking them.", "You take them from the Captain.", "That is different. The Captain asks.", "The Captain asks politely. It is still an order." } },
    },
    mid = {
      { t = "About the Ledger", l = { "Page nine. My family is on page nine of a thief's ledger.", "What will you do with it?", "I do not know yet. Something that lets me sleep.", "Revenge rarely does. But the truth sometimes does." } },
    },
    done = {
      { t = "About Letting Go", l = { "I slept eight hours last night. Eight. I had forgotten that was possible.", "What changed?", "I stopped carrying him around. He was heavier than I knew.", "Then you have room to carry better things now." } },
    },
  },
}

-- talk between people who like each other, or do not
B.WARM = {
  { t = "About Each Other", l = { "You know you snore?", "I know you talk in your sleep. About goats.", "They were very good goats.", "I am sure they were." } },
  { t = "About Watches", l = { "Swap watches with me tomorrow? I want to see the sunrise over the next port.", "You are going to owe me.", "I already owe you. Add it to the tab.", "The tab is getting long, you know." } },
  { t = "About a Favor", l = { "Thanks for covering for me last shift.", "You would have done the same.", "I would have complained about it.", "That is why I did it. I do not like hearing you complain." } },
  { t = "About Old Stories", l = { "Tell the one about the hub harbor master and the goat again.", "You have heard it nine times.", "It gets better every time.", "That is because I make it up a little more every time." } },
  { t = "About Trust", l = { "If something happened to me, would you see my things got home?", "Nothing is going to happen to you.", "That is not what I asked.", "Yes. Every last thing. Now stop asking morbid questions." } },
  { t = "About Bad Jokes", l = { "Why do raiders never win at cards?", "Do not.", "Because they always fold under pressure.", "That was terrible. Tell me another." } },
  { t = "About Coffee", l = { "I made it the way you like it. Too strong and too sweet.", "You remembered.", "You complain about it every morning. Hard to forget.", "I only complain because you always remember." } },
  { t = "About Getting Along", l = { "Funny. When I first came aboard I could not stand you.", "And now?", "Now I can stand you for whole hours at a time.", "High praise. I will have it engraved." } },
}
B.COLD = {
  { t = "About the Galley", l = { "You left your mug in the sink again.", "It is a sink. That is where mugs go.", "It is a sink with your mug in it for three days.", "Then wash it, if it offends you so much." } },
  { t = "About Watches", l = { "You were late on watch again.", "By two minutes.", "Two minutes is how long a raider needs.", "Then report me. Go on." } },
  { t = "About Noise", l = { "Do you have to whistle?", "Do you have to breathe that loudly?", "I am not whistling.", "And I am not breathing. Leave it." } },
  { t = "About Shares", l = { "I did most of the work on that last job.", "Funny. That is not how I remember it.", "That is because you were asleep for half of it.", "And you were talking for the other half." } },
  { t = "About Space", l = { "This ship is too small for the two of us.", "Then get off at the next port.", "Maybe I will.", "Maybe I will help you carry your bags." } },
  { t = "About Last Week", l = { "Are we going to talk about what you said last week?", "No.", "We should.", "We should do a lot of things. We are not going to do that one." } },
}
B.CAPWARM = {
  { t = "About the Ship", l = { "I like this ship, Captain. I did not expect to.", "She grows on people. Like mold.", "Like family.", "Same thing, some days." } },
  { t = "About Orders", l = { "Whatever comes next, Captain, I am with you.", "You do not even know what comes next.", "I know who is deciding it. That is enough.", "Careful. I might start believing that." } },
  { t = "About Payday", l = { "You could have cut wages last week and you did not.", "The crew eats before the captain. That is the rule.", "Not on every ship.", "On this one." } },
  { t = "About Second Chances", l = { "Nobody else would have taken me on, Captain. You know that.", "I know a good hand when I see one.", "You saw a bad hand with a good story.", "Then the story was right." } },
}
B.CAPCOLD = {
  { t = "About Pay", l = { "Captain, about the wages.", "They will be paid.", "That is what you said last week.", "And they were paid last week. Mostly." } },
  { t = "About Choices", l = { "I would not have taken that lane, Captain.", "Noted.", "That is all? Noted?", "That is all the bridge has room for today." } },
  { t = "About Leaving", l = { "The job board at the last port had three berths going, Captain.", "Are you telling me something?", "I am telling you there were three berths.", "Then I will make sure this one is worth staying in." } },
  { t = "About Trust", l = { "You never tell us anything until it is already decided.", "That is what captains do.", "It is what bad captains do.", "Then help me be a better one. Talk to me before you sulk." } },
}

-- talk about what is going on right now
B.STATE = {
  { t = "About the Cargo", c = "cargo", l = { "How much do you think the {good} will fetch?", "Enough, if the market at {dest} has not heard about it yet.", "And if it has?", "Then we smile a lot and haggle harder." } },
  { t = "About the Cargo", c = "cargo", l = { "Did you check the straps on the {good}?", "Twice. And once more for luck.", "Luck is not a strap.", "Tell that to the {good}. It has not moved yet." } },
  { t = "About What We Carry", c = "contra", l = { "If a Marshal opens that third crate, what do we say?", "That we had no idea, and look shocked.", "I am not a good actor.", "Then let me do the talking, and you look stupid. Naturally." } },
  { t = "About Patrols", c = "contra patrol", l = { "This lane is patrolled and we are carrying things that are not on the manifest.", "I noticed.", "Are you not worried?", "Constantly. It keeps me young." } },
  { t = "About an Empty Hold", c = "nocargo", l = { "An empty hold makes the ship sound like a drum.", "An empty hold makes the purse sound like one too.", "We will fill it at the next port.", "With what money, is the question." } },
  { t = "About Spirits", c = "lowmorale", l = { "Nobody has laughed in days.", "There has not been much to laugh at.", "That never stopped us before.", "Then let us start again. You go first." } },
  { t = "About Spirits", c = "lowmorale", l = { "Do you ever think about walking off at the next port?", "Every day this week.", "But you have not.", "Neither have you. Funny, that." } },
  { t = "About a Good Run", c = "highmorale", l = { "I do not want to jinx it, but this is a good run.", "You just jinxed it.", "I knocked on the hull first.", "Then we are safe. Probably." } },
  { t = "About a Good Run", c = "highmorale", l = { "I have not felt this good on a ship in years.", "It is the coffee.", "The coffee is terrible.", "Then it is the company." } },
  { t = "About Wounds", c = "hurt", l = { "How bad is it, really?", "I have had worse. I have had worse this year.", "That is not reassuring.", "It is not meant to be. It is meant to make you stop asking." } },
  { t = "About Rest", c = "tired", l = { "When was the last time you slept a whole night?", "What day is it?", "That is my answer, then.", "We need a day in port. A real one." } },
  { t = "About the Note", c = "debt act1", l = { "Do you think we will make the first installment?", "If the next two runs go right.", "And if they go wrong?", "Then we find out how patient the Syndic is. Not very, I hear." } },
  { t = "About the Note", c = "debt act2", l = { "We are halfway through the season and still in debt.", "Everyone out here is in debt. It is how the Rim stays full.", "I hate owing them.", "Good. Hate is a fine thing to fly on. It burns clean." } },
  { t = "About the Note", c = "debt act3", l = { "This is the last stretch. Whatever we owe at the end, we owe.", "And whatever we earn, we keep.", "That is a nice way of saying we might lose the ship.", "That is a nice way of saying we might not." } },
  { t = "About Being Free", c = "debtfree", l = { "The note is paid. I keep waiting for someone to tell me it was a mistake.", "It was not a mistake. It was a lot of hauling.", "So the ship is really ours.", "She always was. Now the paperwork agrees." } },
  { t = "About Sides", c = "side1", l = { "Siding with the Syndic still sits wrong with me.", "It keeps the lights on.", "So does a fire.", "Then be glad ours is the kind that keeps us warm." } },
  { t = "About Sides", c = "side2", l = { "The settlers are good people. Slow to pay, but good.", "Good people pay in other ways.", "Name one.", "That pie the elder sent up. Best thing I ate all season." } },
  { t = "About Sides", c = "side3", l = { "The Free Traders treat us like family now.", "Family that charges commission.", "That is the best kind. You always know where you stand.", "Usually in debt to them." } },
  { t = "About Raiders", c = "raider", l = { "Raider space. Every shadow on the scope looks like a ship.", "Some of them are ships.", "That is not helping.", "It was not meant to. Keep watching the shadows." } },
  { t = "About Marshals", c = "patrol", l = { "Marshal lane. They will want to see the manifest.", "Let them. Ours is honest.", "Mostly honest.", "Mostly honest is honest enough for a Marshal with a long shift." } },
  { t = "About Fuel", c = "lowfuel", l = { "Do we have enough fuel to reach {dest}?", "If we do not sneeze.", "And to get back out again?", "That is a problem for a version of us with more money." } },
  { t = "About Money", c = "rich", l = { "There is real money in the strongbox for once.", "Do not look at it too long. It gets shy.", "Should we pay down the note?", "We should. We will. After I look at it a little longer." } },
  { t = "About Money", c = "poor", l = { "We are down to coins and good intentions.", "Good intentions do not buy fuel.", "They buy one round at the cantina, if you smile.", "Then smile harder. We need the fuel more." } },
  { t = "About the Freighter", c = "flag:freighter", l = { "Do you still think about that empty freighter? The warm coffee?", "Every time I make coffee.", "Where do you think they went?", "Somewhere they did not want to be followed. I hope it was worth it." } },
  { t = "About the Cat", c = "flag:cat", l = { "The cat sleeps on my bunk now.", "The cat sleeps on everybody's bunk. She keeps a rotation.", "She likes me best.", "She tells all of us that." } },
  { t = "About Grudges", c = "flag:syndic_grudge", l = { "The Syndic will remember our name now.", "Good. I want them to remember it.", "Remembering is how they collect.", "Then we stay a step ahead. We are good at that." } },
  { t = "About Friends", c = "flag:traders_friend", l = { "The Free Traders waved us in like old friends at the last port.", "Friends are good. Friends with cargo are better.", "You are a cynic.", "I am a trader. It is a cynic with a ledger." } },
  { t = "About Friends", c = "flag:union_friend", l = { "Those loaders cheered us off the pad. Remember that?", "I remember the day it cost us.", "Worth it.", "Worth it. Do not tell the Captain I said so." } },
  { t = "About the Marshal", c = "flag:marshal_friend", l = { "That Marshal we helped waved us through without a look.", "Kindness pays, sometimes.", "Sometimes?", "The rest of the time it buys you a nice warm feeling. Also worth something." } },
  { t = "About the Camp", c = "flag:camp_break", l = { "Do you think the foreman knows it was us?", "Foremen know everything. They just cannot prove any of it.", "That is not comforting.", "It is the Rim. Comfort is extra." } },
  { t = "About the Season", c = "act3", l = { "Where do you think we will be when the season ends?", "Somewhere with a bar, if there is justice.", "There is no justice out here.", "Then somewhere with a bar anyway." } },
  { t = "About the Fight", c = "flag:won_fight", l = { "I keep seeing that raider ship break up. Over and over.", "It was them or us.", "I know. It still visits.", "Let it visit. Just do not let it move in." } },
}

return B
