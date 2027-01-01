-- The words of milestone 6 (1.0): a chapter heading for each hero and Volume, an ending for each hero
-- and second ink, what is said when a hero falls, the Colophons and the Bestiary's notes.
local L = {}

L.CHAPTER = {
  escargot = {
    'Sir Escargot set out on a Tuesday, and by the following Tuesday he could no longer see his leaf. No snail had ever come so far on purpose. Ahead, the vines of the border stood as tall as steeples, and things with too many knees were fighting over the capitals. He lowered his lance. It was, he felt, important to arrive looking unhurried.',
    'Nobody in the cloister had ever been besieged by a snail, so nobody had thought to lock the door. Inside, the beasts of the second Volume lay open on their desks, each beside the lie some monk had told about it. Sir Escargot read every caption. He had been drawn wrong once himself, by a man in a hurry, and had decided to live up to it.',
    'Here the ruled lines ran out, and then the words did. A knight stood beside the road with only his outline left, saluting. Sir Escargot returned the salute and waited, because it deserved an answer, however long that took. Then he went on. He had been slow all his life. It occurred to him now that he might also have been, very gradually, catching up.' },
  thistle = {
    'In the margins of the Psalter the hares always won. They tried the hunter, sentenced the hound and were home by the bottom of the page. Then one morning the bottom of the page was gone. Thistle counted the warren by ear, tied the eye patch tighter and took down the long halberd. Eleven had not answered. In the margins, nobody had ever not answered before.',
    'The hare, the monks had written, sleeps with her eyes open, and is timid, and changes her mind. Thistle read it aloud to the Kits, who laughed until they had to lie down. Then she turned the leaf and saw what the monks had written about the things that eat hares. That part, she noticed, they had checked.',
    'There is a silence that a field makes just before the hawk. Thistle had known it all her life, and here it was the only thing left on the page. The Kits had stopped asking how far it was. She walked in front, so that they would have something to look at. Behind her, softly, they began to count off. When they came to the eleven, they counted them too.' },
  cinnabar = {
    'Mother Cinnabar kept one rule in her house: red is for the days that matter. She had ruled the calendar with it for sixty years, the feasts and the fasts and the deaths of the kind. This morning she dipped her quill to mark the day and found the square already black. She did not blot it. She packed the whole pot of vermilion, and left the door open for the others.',
    'A moth in a library is either a scholar or a disaster, and the beasts of the second Volume watched her closely to see which. Mother Cinnabar went from desk to desk, correcting. She wrote the name of each creature in red at the head of its page, so that it would know where it began. Several of them wept. One of them tried to eat her, and she corrected that too.',
    'As a girl she had been told to stay away from the candle. She had grown old, and been made abbess, chiefly by staying away from the candle. In the last Volume there was no light except the one she carried, and it was burning down toward her fingers. Mother Cinnabar, who had been careful for a very long time, held it higher.' },
  gloss = {
    'Brother Gloss had never once disagreed with the main text. He had only added to it, in small letters, at the side, where it might be missed. (It was missed.) Then the main text stopped in the middle of a word. He sharpened three quills, wrapped a cheese, and stepped out into the margin he had been writing in for thirty years. It was larger than he had noted.',
    'The Bestiary was wrong about everything. The bonnacon did not burn three acres, merely two. The sciapod did not avoid company, only conversation. Brother Gloss wrote it all down as he ran. Somewhere past the second cloister it came to him that he was a little happy, and he made a note of that as well, and then, for accuracy, struck out a little.',
    'Here the words had been crossed out, and under the strokes he could still read them. That is the trouble with a scholar\'s eye. Every line he passed had been somebody\'s best attempt. He began to copy them, very small, on the inside of his sleeve: a birth, a recipe, half of a joke. By evening he had run out of sleeve. He turned down the other one and went on.' },
  scraper = {
    'Every page of the Great Codex was once a goat. The scribes did not care to dwell on it. The Scraper remembered all of it: the hill, the bell, the wind off the sea, and then the knife, and the long patience of the frame. A page can be scraped and written over many times and still keep the first thing it was. This one had kept the hill. It had also, lately, kept the knife.',
    'The beasts knew the Scraper, the way cattle know weather. They had been drawn on it, after all. One of them asked, in a low voice, if it had hurt. The Scraper turned the question over from desk to desk, down the whole length of the cloister. Not the writing, it said at last. The writing was company. It was being put back on the shelf.',
    'It had expected to feel at home here. Everything in the last Volume was scraped, everything was faint, everything was almost what it used to be. But a page that has been cleaned to be used again is one thing, and a page that has been emptied is another. The Scraper felt its way along the dark with the flat of the knife, lightly, as you would feel for a pulse.' },
}

L.ENDING = {
  escargot = {
    verd = 'Where the Blot had been there was a clean white space about the size of a field, so Sir Escargot planted it. He drew one leaf, because it was what he knew, and the leaf had opinions, and grew. By the time the first hedgehogs came there was shade for them. He had meant to start for home that evening. Then he looked again at the leaf, at the notch in it and the way it leaned, and saw that he was there.',
    verm = 'They wanted a feast day for it. The sisters ruled a square in red and asked Sir Escargot on which day he had won. He had to tell them that he was not sure. The last blow fell on a Thursday, but he had begun it, he thought, some time around Easter. So they made it a season. It is still kept in the margins. Everyone sets out early, and nobody is ever told that they are late.',
    gall = 'The scholars came to write it down, and asked him how it had been done. Sir Escargot said that he had gone toward it, and then gone on going toward it. They waited with their quills raised. That was all, he said. There are eleven volumes of commentary now. The best of them is a single line, by a rat, in the gutter of the last page. He means it, says the note. See above, the whole way.',
    lamp = 'There was a little of the Blot left over, about a spoonful, and it was only ink after all. Sir Escargot asked if he might have it. With great care he used it to draw a line from the last page of the book back to the first, so that anybody lost there could find the road. It wavers, it goes around things, and in a low light it shines. Children follow it with one finger all the way to the end, and ask to go again.' },
  thistle = {
    gilt = 'They offered her a knighthood. Thistle asked what came with it, and they said honor, and she asked what else, and they said a chair. She had the chair sent down to the warren. It is gold, with lions on the arms, and no hare has ever sat in it for long, since it is a poor place to listen from. But that night, when they counted off, she heard eleven small voices from behind it, all trying not to laugh.',
    verm = 'Thistle wrote the names of the eleven in red, because red is for the days that matter, and she had decided that each of them was a day. It took up most of the last page. Nobody told her that it was not an ending. In the morning there were tracks across the wet letters, eleven sets of them, heading out, and from somewhere in the long grass of the border came a great deal of giggling.',
    gall = 'A hare is not supposed to be able to read, and Thistle let the monks go on thinking so. It was useful. But at the end of the book, with the quill in her paw and nobody watching, she went back through all three Volumes and put a small mark at each place where one of the eleven had stood. In time every mark got up and followed her home. The spaces are still there. The current theory is fleas.',
    lamp = 'The eleven were inside the Blot. Of course they were. It had swallowed every page it crossed, and it had never known how to throw anything away. Thistle went in after them on a rope. She was gone for one whole blank page. What came out was black to the ears, and swearing, with a Kit under each arm and another by the scruff, and behind her, each one holding the tail in front, came all the rest.' },
  cinnabar = {
    gilt = 'They gilded her initial. It was meant as an honor and it weighed a good deal. Mother Cinnabar stood inside the great gold M with her wings folded, and watched the lamplight slide over it, and thought: so this is what the candle was trying to show me. She gave them an hour. Then she climbed down to see about supper, and left the letter lit, so that the young ones would have somewhere to go at night and no reason to burn.',
    verd = 'Where the red had fallen, poppies came up. She had not planned it, and she was not certain that it was allowed. Mother Cinnabar walked through the new field with her magnifier, finding fault with none of it, while the beasts of the border followed at a distance that kept getting smaller. By noon a hedgehog was asleep on her hem. She stood quite still until evening. It was the longest office she had ever kept.',
    gall = 'One square of the calendar was left, the one that had gone black. She had scraped it clean, and now it wanted a name. The scholars sent suggestions, of which the shortest was four pages. Mother Cinnabar read them all, out of courtesy. Then she dipped her quill in the last of the red and wrote: Today. It has been a feast ever since. The difficulty, say the scholars, is that it keeps moving. That, says Mother Cinnabar, is what it is for.',
    lamp = 'Red and black. The old pages never had more than the two, and she had spent her life believing that one of them was the enemy. Mother Cinnabar keeps the last drop of the Blot in an inkwell on her desk, with the lid off. In the evenings it asks her things, and she answers as she would a novice. It has a good hand, she reports, when it is given something to say. Last week she let it write a Monday.' },
  gloss = {
    gilt = 'They offered to move him into the main text. There would be a gold initial, and wide clean borders, and nobody writing up the side of him. Brother Gloss went and stood in it for an afternoon. It was very quiet. There was nothing to lean on. He thanked them, and climbed back down into the margin, and beside the place where his name would have been he wrote, in letters so small that you will need the glass: most kind, but see over.',
    verd = 'The beasts had corrections. They had been waiting nine hundred years for somebody who would take them down properly, and they formed a line. Brother Gloss wrote the new Bestiary just as they told it, and where two accounts differed he put in both. Under Rat, the monks had written: a thief, a gnawer, unclean. He looked at that for some time. Then the fox reached past him, took the quill, and wrote underneath: a friend of ours.',
    verm = 'He wrote the last line himself. He had expected to feel proud, and instead he felt the way one does after shouting. It was in red, and it was in the middle of the page, and there was no note beside it. All evening he kept finding reasons to walk past. Near midnight he could bear it no longer, and added a very small star. At the foot of the page, where the star leads, it says: I meant this.',
    lamp = 'He had the lost words on his sleeves, both of them, up to the shoulder. Brother Gloss sat down on the clean white page and copied everything back: the birth, the recipe, the half of a joke. It took until spring. The joke gave him the most trouble. He tried eleven endings, and none was right, so he left a space. Readers turn to it first, he is told. They stand there a while, and then they laugh, each at something different.' },
  scraper = {
    gilt = 'They gilded the goat. It was the least they could do, said the monks, and the Scraper agreed that it was. On the last leaf now there is a hill laid down in gold, with a bell on it too small to see. Tilt the page and the light goes over it the way wind goes over grass. The Scraper tilts it every evening. It is not the hill. But somebody asked what the hill had been like, and wrote down the answer, and that had never happened before.',
    verd = 'It scraped the last page down to the skin, as gently as it knew how, and then it went on, a little farther than any scribe had dared. Under the skin there was grass. It came up through the parchment smelling of rain. Somewhere above, a bell began, and was answered. The Scraper laid the knife on the gatepost, where someone might want it, and did not look back, and after four steps was running on all its feet.',
    verm = 'The first thing ever written on it had been red. It had forgotten that. Under the psalm, under the tax roll, under the love poem and the list of sheep, when the knife had gone down through every other voice, there was one small red word in the letters of a child who was learning them. It was the child\'s own name. The Scraper did not scrape that. It laid everything back on top, leaf by leaf, the way you would tuck somebody in.',
    gall = 'The scholars have a way of reading what was scraped away. They hold the page up to the sun. When the Blot was gone they lifted the Scraper very carefully by the corners, and read it: four hundred years of other people\'s words, each of them faint, each of them still there. It took all summer. Nobody had ever read the whole of it before. At the end the oldest cleared his throat, and asked if there was anything of its own that it would like to add.' },
}

L.FALL = {
  escargot = { 'He went down facing the right way.', 'The shell held. It generally does. He will be along.', 'It is not over. It is only very slow.' },
  thistle = { 'The Kits carry her home. She will deny it.', 'The warren counts off, and somebody answers for her.', 'She had every way out marked. There was one fewer than she thought.' },
  cinnabar = { 'The candle went out first. She was only keeping it company.', 'She marks the day in red. It mattered.', 'The sisters leave the door open, and a light in it.' },
  gloss = { 'His last note reads: see next page.', 'He had a very good answer to that, and would like it recorded.', 'Corrected, for now.' },
  scraper = { 'It has been scraped before. It knows how to wait.', 'Something fainter, underneath, can still be read.', 'Back on the shelf, then. It knows the shelf.' },
}
L.QUIT = 'The book is closed on a finger, to keep the place.'

-- a line for each win with a challenge on, in this order
L.COLOPHON = {
  escargot = { 'Finished by a snail, in good time.', 'If the lines slope, the scribe was on a hill.', 'He asks to be remembered as punctual.',
    'The shell was full of other people\'s letters. All of them are delivered.', 'The page was cold. The company was not.',
    'Done, and done slowly, and done right. Now somebody bring the knight a leaf.' },
  thistle = { 'Written by ear.', 'Whoever tears out this leaf, let him meet the warren.', 'Many paws made this copy. The smudges are theirs, and stay.',
    'She kept one eye on the text, and lent the other.', 'The hunter is forgiven. The hound is under review.',
    'Here the hares win, as they always did. Turn back and see.' },
  cinnabar = { 'Ruled in red by an old moth with a steady foot.', 'Three fingers write, and the whole body is tired.', 'The scorch on this page is a signature.',
    'Whoever reads by candle, think of who held it.', 'No day in this book is without a little red.',
    'The work is over. She has asked for honey, and for the window open.' },
  gloss = { 'Checked twice. The errors that remain are loved.', 'For more, see the margin. For less, see the text.', 'The cheese stain on the ninth leaf is deliberate.',
    'Asked for a word, he gave a paragraph. He is sorry. (He is not.)', 'Where two readings differed he kept them both, and they have become friends.',
    'Here the notes end. He looks up.' },
  scraper = { 'Written on the writer.', 'This skin has been nine books, and was glad of the company.', 'Hold it to the light. Go on.',
    'The knife is back in its drawer, clean.', 'What was scraped is not gone. It is only underneath.',
    'It was a good hill, and there was wind. Let that be written last, and let nobody write over it.' },
}

L.FOE = {
  margin_snail = 'Scholars have proposed nine reasons why knights in the margins are always fighting snails. Nobody has asked the snails.',
  pipe_monkey = 'Knows one tune, and will not say which end of it is the beginning.',
  hooded_hare = 'Wears the hood so that the hounds will not know him. The hounds know him.',
  creeping_vine = 'Drawn to fill a gap in the border. There is no longer a gap in the border.',
  paper_wasp = 'Builds its nest out of the page it is standing on. Leaves the adjectives.',
  inkling = 'What is still in the pen when the thought has gone.',
  mitred_fox = 'A cousin of Reynard. He went into the Church, the family says, and leaves it there.',
  faithful_goose = 'Has been told about the fox. Has forgiven him in advance.',
  toll_troll = 'Collects the toll for the bridge. There is no bridge. That is a separate form.',
  clerk_troll = 'Has never struck anyone without first reading them the relevant paragraph.',
  hedge_knight = 'Sworn to a lady on the facing page. When the book is shut, they meet.',
  snail_squire = 'Has carried the second best lance for sixty years, and is nearly there.',
  green_man = 'A face the mason found in the leaves, or the leaves found in the mason. It was a long afternoon.',
  gryphon = 'Nests in the gutter, where the pages meet, and lines it with lost bookmarks.',
  reynard = 'Has been hanged in four manuscripts, and attended every one of them as a mourner.',
  questing_beast = 'The baying of sixty hounds comes from its belly. It has never caught what it is looking for either.',
  gryphlet = 'Cannot fly yet, and is furious with the air about it.',
  cutpurse = 'Returns the purse, always. It is a matter of pride. The purse is empty.',
  grimbert = 'Nephew to Reynard, and his counsel. Opens every fight with a reading of the charges.',
  belly_hound = 'One of sixty. It has been out before, and says it is much the same.',
  coil = 'The Leviathan, further along.',
  hatchling = 'Nobody told it about the second head. It is waiting to be told.',
  blank = 'Someone stood here. You would know the outline anywhere.',
  blemmye = 'Has no head, and wears his face on his chest. He has heard the remark you are about to make.',
  basilisk_chick = 'Hatched by a toad from the egg of a rooster. It has had a difficult start.',
  bonnacon = 'Its horns curl inward and are of no use to it. It has made other arrangements.',
  sciapod = 'One foot, large enough to lie under in the sun. Considers two excessive.',
  manticore_cub = 'Three rows of milk teeth, all coming in at once, and it would like you to know.',
  cloister_shade = 'A monk who was told he could leave when he had finished the page.',
  mad_abbot = 'Fasted until he saw the truth, and then went on fasting, in case there was more.',
  leucrota = 'Calls out names at night in a human voice, as the books say. The books do not say that it is asking.',
  bestiarist = 'He has never seen any of these animals. It has not held him back.',
  leviathan = 'An initial that the scribe let out for a little air.',
  wyvern_left = 'Does the thinking. Blames the right.',
  wyvern_right = 'Does the biting. Blames the left.',
  drip = 'A full stop that would not.',
  drip_small = 'A comma, with ambitions.',
  strikethrough = 'Somebody changed their mind here, and it kept moving.',
  erratum = 'For hound, read hare. For hare, read hour. For hour, read nothing at all.',
  ink_hound = 'Follows a sentence by its scent, and always to the end.',
  the_unwritten = 'It was going to be somebody. It still remembers what it was going to say.',
  the_smear = 'A left handed scribe, one warm evening.',
  corrector = 'Takes out what is wrong with a page. Has never yet found where to stop.',
  index = 'Knows where everything is, and nothing about it.',
  blot = 'One drop, from a dry quill, on the last page. It only wanted to see what came before.',
  unwriter = 'What the Blot learned from reading the whole book backward: that every story ends with nobody hurt.',
  editor = 'He has read your work with great interest.',
}

-- a sealed hero, before and after
L.SEALED = {
  cinnabar = 'Somebody is ruling lines in red, on a page you have not reached.',
  gloss = 'A small voice, somewhere to the side, would like to add something.',
  scraper = 'Tilt the page. There is something written underneath.',
}
L.UNSEALED = {
  cinnabar = 'Mother Cinnabar shakes out her wings, trims the wick and asks what day it is.',
  gloss = 'Brother Gloss clears his throat. He has, he says, been taking notes.',
  scraper = 'The page sits up. It has hooves, and a knife, and a great deal to forget.',
}
return L
