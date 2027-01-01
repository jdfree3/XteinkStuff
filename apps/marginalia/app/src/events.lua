-- The 24 Marginal Notes added in 1.0 (the first six are in data.lua). A choice is
-- { label, line, ops, say, need }: ops run in order (run.lua, OP), say is what the page tells you after
-- ({c} is the card or cards, {r} the relic, {v} the Vial, {n} the amount healed), need is what you must have.
return {
  titivillus = { name = 'The Demon of Errors',
    text = 'A small demon sits on the ruled line with a sack of dropped letters. He is called Titivillus, and he is paid by the mistake.',
    choices = {
      { 'Give him one', 'Remove a card from your deck. Lose 5 health.', { { 'hp', -5 }, { 'pick', 'drop', 1 } }, 'He bites off a corner to be sure it is real, then drops {c} in the sack. It was never spelled that way again.', { hp = 5, deck = 6 } },
      { 'Sell him a dozen', 'Find 70 leaf. Gain a Regret.', { { 'leaf', 70 }, { 'card', 'regret' } }, 'You dictate, he writes, you both laugh. Only later do you wonder which of them were jokes.' },
      { 'Mind your spelling', 'Leave.', {}, 'He watches you go, pen ready. You do not give him the satisfaction.' } } },
  cat = { name = 'Paw Prints',
    text = 'A cat has walked across the wet page, stopped in the middle to consider something, and walked back.',
    choices = {
      { 'Follow the prints', 'An even chance: a relic, or lose 9 health.', { { 'chance', 50, { { 'relic' } }, 'They end at a warm place on the vellum. The cat has been sitting on the {r}.', { { 'hp', -9 } }, 'They end at the cat. You lose 9 health and, on reflection, the argument.' } }, nil, { hp = 9 } },
      { 'Sit down and wait', 'Heal 14.', { { 'heal', 14 } }, 'In time it comes and is heavy on your knees. You heal {n}. Nothing is asked of you.' },
      { 'Read between them', 'Revise a random card.', { { 'revise', 1 } }, 'A paw has blotted out one word of {c}. It is better without it.', { revise = true } } } },
  court = { name = "The Rabbits' Court",
    text = 'Twelve rabbits in robes have put a hunter on trial. The thirteenth rabbit is the rope. They need one more juror.',
    choices = {
      { 'Guilty', 'Gain a Revised Verdigris card.', { { 'rand', { ink = 'verd', up = true } } }, 'The foreman stamps his foot, which is how it is entered in the record. {c} is offered for your time.' },
      { 'Not guilty', 'Find 55 leaf.', { { 'leaf', 55 } }, 'The hunter empties his pockets into your hands and runs. The rabbits write your name down, without expression.' },
      { 'Ask to see the law', 'Revise 2 random cards. Lose 6 health.', { { 'hp', -6 }, { 'revise', 2 } }, 'It takes all day and there are carrots in it. By evening they have amended {c}.', { hp = 6, revise = true } } } },
  gilder = { name = "The Gilder's Bench",
    text = 'Sheets of leaf so thin they turn over when you breathe. The gilder has gone out and left you holding yours.',
    choices = {
      { 'Gild a page', 'Pay 45 leaf. Revise a card of your choice.', { { 'leaf', -45 }, { 'pick', 'revise', 1 } }, 'You breathe on {c}, lay the leaf down and do not breathe again until it holds.', { leaf = 45, revise = true } },
      { 'Breathe out', 'Find 50 leaf. Lose 6 health.', { { 'leaf', 50 }, { 'hp', -6 } }, 'The air fills with gold. You catch what you can, and walk into the bench doing it.', { hp = 6 } },
      { 'Back away', 'Leave.', {}, 'You leave the way you came, by the nose, slowly.' } } },
  catchword = { name = 'The Catchword',
    text = 'At the foot of the page a single word waits: the first word of the next one, so the binder knows what follows. The next page is missing.',
    choices = {
      { 'Say it aloud', 'An even chance: a rare card, or a Regret.', { { 'chance', 50, { { 'rand', { rar = 'r' } } }, 'The missing page answers with the word after it, and the word after that. You are left holding {c}.', { { 'card', 'regret' } }, 'Nothing answers. You have started a sentence that no one will finish, and it comes along with you.' } } },
      { 'Write the next word', 'Gain 2 random cards of your inks.', { { 'rand', { mine = true } }, { 'rand', { mine = true } } }, 'It is not the right word, but it is a word. The page accepts {c}.' },
      { 'Let it wait', 'Heal 8.', { { 'heal', 8 } }, 'It has waited three hundred years and is good at it. You sit with it a while and heal {n}.' } } },
  wormhole = { name = 'The Wormhole',
    text = 'Something has eaten a neat round tunnel through forty leaves. It goes down through a battle, a recipe and a psalm.',
    choices = {
      { 'Reach in', 'Lose 8 health. Gain a relic.', { { 'hp', -8 }, { 'relic' } }, 'It closes on your wrist, thinks about it, and lets go. In your fingers: the {r}.', { hp = 8 } },
      { 'Feed it', 'Remove a card from your deck.', { { 'pick', 'drop', 1 } }, 'You post {c} into the dark. There is a pause, and then the sound of somebody reading very fast.', { deck = 6 } },
      { 'Drop a leaf and listen', 'Pay 10 leaf. Heal 12.', { { 'leaf', -10 }, { 'heal', 12 } }, 'You never hear it land. It is oddly restful, and you heal {n}.', { leaf = 10 } } } },
  choir = { name = 'The Singing Lesson',
    text = 'Five monks share one great book. The notes are square, the mouths are round, and the smallest monk is pointing at you.',
    choices = {
      { 'Join in', 'Raise your maximum health by 5.', { { 'maxhp', 5 } }, 'You come in late and stay late. By the last verse your ribs have made room for it.' },
      { 'Turn the page for them', 'Gain a charm of your inks.', { { 'rand', { mine = true, type = 'charm' } } }, 'The whole choir nods without missing a beat. {c} was pressed between the leaves.' },
      { 'Hum something else', 'Find 30 leaf. Lose 4 health.', { { 'leaf', 30 }, { 'hp', -4 } }, 'They pay you to stop. One of them also throws his sandal.', { hp = 4 } } } },
  wager = { name = 'The Snail Derby',
    text = 'Two snails, one ruled line. The bookmaker is a stoat with a slate. The race began last Tuesday.',
    choices = {
      { 'A little on the striped one', 'Pay 30 leaf. An even chance of 75.', { { 'leaf', -30 }, { 'chance', 50, { { 'leaf', 75 } }, 'By a tentacle. The stoat counts out 75 leaf as if each one were a relative.', {}, 'The striped one has stopped to eat the course.' } }, nil, { leaf = 30 } },
      { 'Everything on the plain one', 'Pay 80 leaf. An even chance of a relic.', { { 'leaf', -80 }, { 'chance', 50, { { 'relic' } }, 'It wins going away, if that is the word. The stoat cannot cover the bet and hands over the {r}.', {}, 'It was a stone.' } }, nil, { leaf = 80 } },
      { 'Only watch', 'Heal 7.', { { 'heal', 7 } }, 'Nothing happens, beautifully, for some time. You heal {n}.' } } },
  anchoress = { name = 'The Anchoress',
    text = 'She had herself walled in when she was twenty, with one window on the church and one on the street. She keeps this one for you.',
    choices = {
      { 'Ask what to change', 'Revise a card of your choice. Lose 3 maximum health.', { { 'maxhp', -3 }, { 'pick', 'revise', 1 } }, 'She reads {c} twice and hands it back through the bars. "You knew that already," she says.', { revise = true } },
      { 'Bring her bread', 'Pay 20 leaf. Heal 22.', { { 'leaf', -20 }, { 'heal', 22 } }, 'She breaks it and gives you the larger piece. You heal {n}. Later you find she kept the leaf for the next one who asks.', { leaf = 20 } },
      { 'Ask if she is lonely', 'Raise your maximum health by 4.', { { 'maxhp', 4 } }, 'She laughs until the shutter rattles. "You are the ninth today."' } } },
  book_curse = { name = 'The Book Curse',
    text = 'On the flyleaf, in red: whoever steals this book, let him be fried in a pan, let the falling sickness seize him, let him be broken on the wheel. Amen.',
    choices = {
      { 'Steal the book', 'Gain a rare card and a Regret.', { { 'rand', { rar = 'r' } }, { 'card', 'regret' } }, 'It was worth it. You read {c} by the light of a small, distant, patient frying pan.' },
      { 'Add your name to the curse', 'Gain a random Vial. Lose 4 health.', { { 'hp', -4 }, { 'vial' } }, 'You sign as a witness. The ink takes a little of you with it and leaves a {v}.', { hp = 4, vial = true } },
      { 'Put it back', 'Heal 10.', { { 'heal', 10 } }, 'The shelf closes around it like a sigh. You heal {n}.' } } },
  missing_page = { name = 'The Missing Page',
    text = 'Cut out close to the spine with a good knife, by someone who was careful and in a hurry. The pages on either side do not mention it.',
    choices = {
      { 'Write it yourself', 'Lose 9 health. Turn a card into a rare card of its ink.', { { 'hp', -9 }, { 'pick', 'to_rare', 1 } }, 'You write all night. In the morning {c}, and you cannot say which lines are yours.', { hp = 9 } },
      { 'Look for the knife', 'Gain a Penknife, Revised. Find 20 leaf.', { { 'card', 'scribes_knife', true }, { 'leaf', 20 } }, 'It is still in the gutter of the book, and still sharp. So is whoever left it.' },
      { 'Read around it', 'Leave.', {}, 'By the end of the chapter you can almost see its shape.' } } },
  ale = { name = 'A Ring on the Page',
    text = 'A perfect brown circle, where a cup stood on the Book of Kings. The cup is still here. So is some of the ale.',
    choices = {
      { 'Drink what is left', 'Heal 26. Gain a Regret.', { { 'heal', 26 }, { 'card', 'regret' } }, 'It was older than you thought, and so, for an hour, are you. You heal {n}.' },
      { 'Bottle it', 'Gain a random Vial.', { { 'vial' } }, 'Whatever it used to be, it is a {v} now.', { vial = true } },
      { 'Make a sun of it', 'Revise a random card.', { { 'revise', 1 } }, 'Eleven strokes for the rays and one for the smile. {c} looks better in the light.', { revise = true } } } },
  pulpit = { name = 'The Fox in the Pulpit',
    text = 'A fox in a mitre is preaching to a congregation of geese. The sermon is on trust.',
    choices = {
      { 'Hold the plate for him', 'Find 60 leaf. Lose 3 maximum health.', { { 'leaf', 60 }, { 'maxhp', -3 } }, 'The geese give generously. You find that you do not sleep well.' },
      { 'Warn the geese', 'Fight the fox. Win to gain a relic as well.', { { 'fight', { 'faithful_goose', 'mitred_fox', 'faithful_goose' }, 'The Congregation', 'The sermon is over', 'Two of the geese take his side.' } }, nil },
      { 'Stay for the sermon', 'Gain a random card of an ink you do not carry.', { { 'rand', { third = true } } }, 'To be fair, he is very good. You leave with {c} and an uneasy feeling about geese.' } } },
  weighing = { name = 'The Weighing',
    text = 'An angel holds a pair of scales. In one pan is a feather. In the other is a small devil, leaning on it.',
    choices = {
      { 'Step onto the scales', 'If you are above half health, raise your maximum by 9. If not, heal 28.', { { 'weigh', { { 'maxhp', 9 } }, 'You go down like a bell. "Room for more," says the angel, and there is.', { { 'heal', 28 } }, 'You barely move the pan. The angel frowns, and puts a thumb on your side. You heal {n}.' } } },
      { 'Put down a card', 'Remove a card from your deck. Find 20 leaf.', { { 'leaf', 20 }, { 'pick', 'drop', 1 } }, '{c} weighed more than you knew. The angel gives you the difference.', { deck = 6 } },
      { 'Tickle the devil', 'An even chance: a Vial, or lose 7 health.', { { 'chance', 50, { { 'vial' } }, 'He shrieks, lets go, and drops a {v}.', { { 'hp', -7 } }, 'He is not ticklish. You are not, for a while, well.' } }, nil, { hp = 7, vial = true } } } },
  unfinished_knight = { name = 'The Unfinished Knight',
    text = 'He has a helmet, a lance and a look of great resolve. He has no legs. The artist was called to supper.',
    choices = {
      { 'Draw him legs', 'Lose 5 health. A Gilt ally joins your deck, Revised.', { { 'hp', -5 }, { 'rand', { ink = 'gilt', type = 'ally', up = true } } }, 'They are not a matching pair. He looks at them, then at you, and kneels, carefully, for the first time. {c} is yours.', { hp = 5 } },
      { 'Draw him a chair', 'Raise your maximum health by 5.', { { 'maxhp', 5 } }, 'He has been resolute for four hundred years. He sits down and tells you about supper.' },
      { 'Borrow the lance', 'Find 35 leaf.', { { 'leaf', 35 } }, 'You sell it back to him at the end of the page. He is a good sport about it.' } } },
  two_scribes = { name = 'Two Scribes',
    text = 'An old scribe and a young one have been arguing over a comma since morning. Each of them appeals to you.',
    choices = {
      { 'The young one is right', 'Revise 2 Strikes.', { { 'revise_key', 'strike', 2 } }, 'He underlines his victory so hard that the page remembers it.', { has = 'strike' } },
      { 'The old one is right', 'Revise 2 Parries.', { { 'revise_key', 'parry', 2 } }, 'He nods, and shows you how to hold the pen so that nothing gets past it.', { has = 'parry' } },
      { 'What comma?', 'Remove a Regret or a curse if you carry one. Heal 6.', { { 'absolve' }, { 'heal', 6 } }, 'They look. They look again. The young one starts to laugh, then the old one does. You heal {n}.' } } },
  zodiac = { name = 'The Zodiac Man',
    text = 'A patient, naked man with a ram on his head and fishes under his feet. Each part of him is labelled with the star that will kill it.',
    choices = {
      { 'Let him bleed you', 'Lose 12 health. Gain a relic.', { { 'hp', -12 }, { 'relic' } }, 'He takes it from under the Lion, where he says it will not be missed. He pays in kind: the {r}.', { hp = 12 } },
      { 'Ask what is coming', 'Gain 2 random Vials.', { { 'vial' }, { 'vial' } }, 'He looks at his own knees for the answer. "Take these," he says. You take the {v}.', { vial2 = true } },
      { 'Give him your cloak', 'Heal 9. Find 15 leaf.', { { 'heal', 9 }, { 'leaf', 15 } }, 'No one had thought of it. He finds 15 leaf in the lining and insists. You heal {n}.' } } },
  mirror = { name = 'Show Through',
    text = 'The parchment is thin here. The other side of the page shows through, backwards, and something on it has your shape.',
    choices = {
      { 'Hold a card up to it', 'Add a copy of a card to your deck.', { { 'pick', 'dup', 1 } }, 'The ink meets itself in the middle of the skin. Now there are two: {c}.' },
      { 'Trade places', 'Lose 7 health. Revise 2 random cards.', { { 'hp', -7 }, { 'revise', 2 } }, 'Everything is the same there except the direction. You come back with {c}, and parted on the other side.', { hp = 7, revise = true } },
      { 'Wave', 'Heal 8.', { { 'heal', 8 } }, 'It waves first. You decide not to think about that, and heal {n}.' } } },
  owl = { name = "The Owl's Lecture",
    text = 'An owl in spectacles is lecturing to a row of mice. The subject is owls. Attendance is compulsory.',
    choices = {
      { 'Stay to the end', 'Gain a Gall card, Revised.', { { 'rand', { ink = 'gall', up = true } } }, 'There are fewer mice for the second half. You are given {c} for listening.' },
      { 'Fall asleep', 'Heal 15.', { { 'heal', 15 } }, 'You wake to applause and join in. You heal {n}.' },
      { 'Raise your hand', 'Six in ten: a rare card. If not, lose 10 health.', { { 'chance', 60, { { 'rand', { rar = 'r' } } }, '"A good question," says the owl, after a long time, and closes her book. {c}.', { { 'hp', -10 } }, '"We do not raise our hands," says the owl, quite kindly, holding yours.' } }, nil, { hp = 10 } } } },
  drafts = { name = 'The Burning of the Drafts',
    text = 'In the yard they are burning everything that was not good enough. It gives a lovely light.',
    choices = {
      { 'Throw one in', 'Remove a card from your deck.', { { 'pick', 'drop', 1 } }, '{c} goes up with a noise like someone finally understanding something.', { deck = 6 } },
      { 'Throw two in', 'Remove 2 cards. Lose 8 health.', { { 'hp', -8 }, { 'pick', 'drop', 2 } }, '{c}. You stood closer than you meant to.', { hp = 8, deck = 7 } },
      { 'Pull one out', 'Lose 6 health. Gain a random uncommon card, Revised.', { { 'hp', -6 }, { 'rand', { mine = true, rar = 'u', up = true } } }, 'Scorched at the edges, and quite good. Someone gave up on {c} one draft too soon.', { hp = 6 } } } },
  toll = { name = 'The Trolls of the Gutter',
    text = 'Where the pages meet, it is dark, and two trolls live there. They have a table, a lantern and a great many regulations.',
    choices = {
      { 'Pay the toll', 'Pay 35 leaf.', { { 'leaf', -35 } }, 'They write you a receipt. It is longer than the bridge.', { leaf = 35 } },
      { 'Dispute it', 'Fight. Win to gain a relic as well.', { { 'fight', { 'toll_troll', false, 'clerk_troll' }, 'The Dispute', 'The toll is waived', 'They check the rules. You are in breach.' } }, nil },
      { 'Wade underneath', 'Lose 9 health.', { { 'hp', -9 } }, 'It is cold, and full of crumbs. You come out on the next page with somebody else\'s bookmark on your shoulder.' } } },
  dragon = { name = 'The Sleeping Dragon',
    text = 'It is curled around a capital D, and it is what the D was drawn to hold. Leaf is heaped under it like straw.',
    choices = {
      { 'Take one leaf', 'Find 25 leaf.', { { 'leaf', 25 } }, 'One leaf, folded small, turns out to be twenty five. The dragon smiles without waking.' },
      { 'Fill your hat', 'Six in ten: find 110 leaf. If not, lose 14 health.', { { 'chance', 60, { { 'leaf', 110 } }, 'You walk away at the speed of someone who has every right to.', { { 'hp', -14 } }, 'The last piece was holding up the rest. The dragon is not angry. It is simply awake.' } }, nil, { hp = 14 } },
      { 'Finish the letter', 'Raise your maximum health by 6. Lose 6 health.', { { 'maxhp', 6 }, { 'hp', -6 } }, 'You close the D behind it. It turns over, comfortable at last, and one claw thanks you as it goes by.', { hp = 6 } } } },
  apprentice = { name = "The Illuminator's Apprentice",
    text = 'He is nine, he has been told to touch nothing, and he has a brush in each hand. "Hold still," he says.',
    choices = {
      { 'Paint me a friend', 'Gain an ally card of your inks.', { { 'rand', { mine = true, type = 'ally' } } }, 'It has too many legs and a kind face. He writes the name underneath so there can be no mistake: {c}.' },
      { 'Paint me taller', 'Raise your maximum health by 5.', { { 'maxhp', 5 } }, 'He has to stand on the stool to do the top of you.' },
      { 'Paint over that bit', 'Remove a card from your deck. Pay 25 leaf for the gold.', { { 'leaf', -25 }, { 'pick', 'drop', 1 } }, 'Where {c} used to be there is now a very large bee.', { leaf = 25, deck = 6 } } } },
  last_reader = { name = 'The Last Reader',
    text = 'In the corner, in soft brown chalk, a child has drawn a house with smoke coming out of it. It is the newest thing in the book. It is two hundred years old.',
    choices = {
      { 'Draw someone at the door', 'Raise your maximum health by 7.', { { 'maxhp', 7 } }, 'You give them a hand to wave with. It takes you a while to leave.' },
      { 'Sign your name beside it', 'Gain a rare card of your hero\'s ink. Lose 4 maximum health.', { { 'maxhp', -4 }, { 'rand', { hero = true, rar = 'r' } } }, 'Now there are two of you. {c} was folded behind the smoke.' },
      { 'Sit by the fire', 'Heal 18.', { { 'heal', 18 } }, 'The lines are only chalk, but they were drawn by someone who was warm. You heal {n}.' } } },
}
