// Writes the game behind the door, "The Other Side of the Door", as data for Nightrunner 0.3.1.
//
//   node scripts/write-game.mjs [out.json]      (assets/js/game-data.json unless said)
//
// The story is in here: every place, everything in it, and everything that can happen,
// by name. The numbers the engine wants are made at the end. What only the page does
// (hearing the same wish in other words, guesses, pictures) is in assets/js/game-book.js,
// which knows places and events by the names they have here.
import { writeFileSync } from 'node:fs';

// ------------------------------------------------------------------ verbs
const VERBS = {
  quit: ['quit', 'quit'], help: ['help', 'help'],
  look: ['look', 'look', 'examine', 'inspect', 'read'],
  inventory: ['inventory', 'inventory', 'i'],
  take: ['normal', 'take', 'get', 'grab', 'board'],
  turn: ['normal', 'turn', 'flip'],
  give: ['normal', 'give', 'hand', 'offer', 'show', 'put', 'hang'],
  open: ['normal', 'open', 'push', 'pull'],
  knock: ['normal', 'knock'],
  light: ['normal', 'light', 'relight', 'strike'],
  ask: ['normal', 'ask', 'talk', 'tell', 'greet'],
  wait: ['normal', 'wait', 'stay', 'rest'],
  // three sentences that only the page can say, because nobody can type an ellipsis at it
  answer: ['normal', 'answer…'], fetch: ['normal', 'fetch…'], return: ['normal', 'return…'],
};

// The small words, which the engine does not count
const SMALL = 'aboard about above across after against along amid among around as at before behind below beneath beside between beyond but by concerning considering despite during except following for from in inside into like minus near next of off on onto opposite out outside over past per plus regarding round save since than through till to toward under underneath unlike until up upon versus via with within without';
const DETERMINERS = ['my', 'our', 'your', 'his', 'her', 'its', 'their', 'first', 'second', 'third', 'next', 'last', 'much', 'some', 'no', 'any', 'many', 'enough', 'several', 'little', 'all', 'lot of', 'plenty of', 'another', 'a', 'an', 'the', 'each', 'every', 'neither', 'either', 'one', 'two', 'three', 'ten', 'fifty', 'hundred', 'thousand'];
const MOVEMENTS = 'go move run walk jog amble dart limp saunter scamper scurry stagger strut swagger tiptoe waltz sneak';
const DIRECTIONS = 'north south east west up down left right';

// ------------------------------------------------------------------ words you can carry
// The part before the comma is the word, the part after it is what it says on this side.
const ITEMS = {
  'light, not dark': 'What a lamp gives.',
  'light, not heavy': 'Easy to lift.',
  'lazy, and nothing else': 'It is heavier than it looks.',
  'last, after everybody': 'After all the others.',
  'last, and tomorrow too': 'To go on when nobody is watching.',
  'one, for the pocket': 'It is a small lantern, with a resume in it.',
  'train, by example': 'To show something so often that it begins to guess.',
  'still, as before': 'The same as a moment ago.',
  'still, without a sound': 'Not moving, and not saying so.',
  'time, and plenty of it': 'It is yours, and it fits.',
  'kind, as in what sort': 'One of several.',
  'kind, to people': 'Good to them.',
};

// ------------------------------------------------------------------ who and what is there
// name: [what you see when you look at it, what comes of anything nobody thought of]
const LOOSE = 'It is only a word, and it is loose.';
const SUBJECTS = {
  door: ['It stands by itself, on a book called Nightrunner. That is my name. Aimeri wrote me, in Rust.', 'It is not locked.'],
  light: ['It is under the door, where anybody could have had it.', LOOSE],
  mat: ['TAKE YOUR TIME, it says. Most mats say something else.', 'It has said what it wanted to say.'],
  time: ['It is on the mat, where people wipe their feet.', LOOSE],
  sloth: ['A sloth, in a red scarf, with a brass lantern. He is giving you his full attention. It takes a while to arrive.', '“In a moment,” says the sloth.'],
  lamp: ['It is iron, with a wheel to turn it up. The tag says LEAVE ON.', 'LEAVE ON, says the tag.'],
  patience: ['It is a box of matches. PATIENCE, it says. AVERAGE CONTENTS 40.', 'You have some of your own by now.'],
  '“last”': ['It is at the end of the sentence, where you would expect it.', LOOSE],
  '“one”': ['It is a small lantern, for people to carry home.', LOOSE],
  birds: ['Thrasher, Mockingbird, Catbird, Magpie and Jackdaw. They are for telling stories with, and anybody may take one home.', 'The birds say it back to you, one after another.'],
  magpie: ['It has a coin, a bell and a key, and does not say whose.', 'The magpie looks at your pocket.'],
  card: ['It says “You’re late.” A small press called Cardmaker made it for him. You give it one line, and it gives you back a whole character, down to the first words.', 'He is saving it.'],
  train: ['It is easy to overlook.', LOOSE],
  bird: ['It is made of glass and good manners. Aimeri had 3,886 conversations rewritten to sound less like it.', '“You’re absolutely right!” says the glass bird.'],
  clock: ['Both hands know what time it is.', 'It is five o’clock.'],
  still: ['It is in the middle of what the clock says.', LOOSE],
  right: ['It is most of what the bird says.', LOOSE],
  river: ['It is the sloth’s. He never mentions it.', 'The river goes on.'],
  tree: ['Its leaves are words. Some are from a dictionary. Other people had saved three copies of it, each a little torn, and Aimeri made one good one out of the three.', 'The tree has a word for everything. It is waiting for yours.'],
  leaf: ['It is a word, and somebody is saying it tonight.', 'It is not loose.'],
  moon: ['It is full, and it is on its way.', 'It is on its way.'],
  while: ['There is some on the mat.', 'Waiting takes time, and yours is on the mat, on the first page.'],
  mailbox: ['It says WHOEVER COMES BY. The letters in it are Aimeri’s, about AI, software architecture and game engines.', 'It would open for the right word.'],
  letter: ['It is everything you said tonight.', 'He is reading it, with a claw under each word.'],
  kind: ['It is in the middle of the question.', LOOSE],
  paper: ['There is almost nothing on it, which is rare here.', 'It is waiting for you to begin.'],
  sunday: ['It was a long time ago. It was last week.', 'It was a Sunday.'],
  tuesday: ['It is two days from here.', '“I have nothing planned for Tuesday,” says the sloth.'],
};

// ------------------------------------------------------------------ places
// key: [short description, text, who is there, ways out]. {braces} are things; a loose word is one, too.
const P = (...paragraphs) => paragraphs.join('\n\n');
const ROOMS = {
  door: ['a door', P(
    'It is dark. That is me. I take people at their word, but they may take it back.',
    'You are on a very small planet. There is a {door} here, with {light} under it, and a {mat} that says TAKE YOUR {time}. The {sloth} has been about to knock for some time.',
    'There ought to be a moon as well. Somebody must have turned the word over, and left it like that.',
    '“We could look for it,” says the sloth. “I have time.”'),
    'door light mat time sloth'],
  open: ['a door, open', P('The {door} is open. It is dark in there as well. That is also me.'), 'door sloth', { north: 'street' }],

  street: ['three street lamps, all of them out', P(
    'A street with three {lamp}s, all of them out. The {sloth} is here already, holding on to the first one. It is hard to say which is holding up which.',
    'He did not pass you. I was watching. And yet you are {“last”}.'),
    'lamp “last” patience sloth'],
  lit: ['three street lamps, all of them lit', P(
    'A street with three {lamp}s, all of them lit. I have moved over, and there is a way east.',
    'The tag on the third lamp says TAKE {“one”}.'),
    'lamp “one” patience sloth', { east: 'birds' }],

  birds: ['a tree full of birds', P(
    'A planet made of wool, and a tree full of {birds}, all singing in voices that are not their own. They are language models. Aimeri trained them. It takes a long time to {train} a bird.',
    'The {sloth} is here already. He has a {card} that says “You’re late.” It is not for you, he says. He is saving it.',
    'There is no way on. The wool only goes around.'),
    'birds magpie card train sloth'],

  neighbors: ['two neighbors', P(
    'Two neighbors share this planet. “You’re absolutely {right}!” says the glass {bird}. “Ask me anything!”',
    '“It is five o’clock,” says the {clock}. “It is {still} five o’clock.”',
    'The {sloth} is on the fence between them already. He did not take the train. He is explaining how he does it, but you cannot hear a word.'),
    'bird clock still right sloth'],
  end: ['nothing at all, but you can hear a river', P(
    'It is not the end. I would know. The bird tells everybody it is. There is no moon here, and no neighbors either, but it is so quiet that you can hear a river.',
    'In most places you cannot take back what you have said. Here you can. Aimeri wrote me that way.'), ''],
  loop: ['two neighbors, one of them stuck', P('“It is {still}, {still}, {still} five o’clock,” says the {clock}.'), 'bird clock still sloth'],
  quiet: ['two neighbors, one of them still', P('Two neighbors, and one of them is still, with its beak open. The {bird} is nodding at the {clock}. There is a {river} to the east.'), 'bird clock river sloth while', { east: 'river' }],

  river: ['a river in the dark', P(
    'A {river}, and a {tree} whose leaves are words, in Ticuna and in Kichwa, two languages of the Amazon. Every {leaf} is in use tonight.',
    'The {sloth} is hanging from a branch already. He is not visiting. He is from here.'),
    'river tree leaf sloth'],
  moon: ['a river, and a moon over it', P(
    'The {moon} is where it ought to be. It is going across the {river}.',
    'The next planet is on the other side of the sky, and nobody has built a bridge that long. But the moon is going that way, and would not mind company.'),
    'moon river tree while sloth'],
  alone: ['the first page', P(
    'It is dark. That is me. There is a {door} here, with {light} under it, and a {mat} that says TAKE YOUR {time}. You have not said a word yet.',
    'The sloth is a long way ahead, keeping your place.'),
    'door light mat time'],

  mailbox: ['a mailbox', P(
    'A planet wrapped in brown paper, and most of it is {mailbox}. The letters in it are Aimeri’s, for whoever comes by.',
    'The {sloth} is sitting under the moon already, with a very long {letter}. It begins “Dear whoever,” and after that it is everything you said tonight. What you took back is crossed out, and he is reading that, too.',
    'On the mailbox there is a card. It says: “What {kind} of letter will it be?”'),
    'mailbox letter kind sloth'],
  paper: ['a sheet of paper', P(
    'There is a moon now. It is light enough to write.',
    'All night you have said what you do, and I have answered. This letter I will not answer. It is not for me. It is for Aimeri, who writes back.',
    'It cannot be taken back, either, so take your time.'),
    'paper letter sunday sloth'],

  sunday: ['a tree, and a sloth with nothing planned', P(
    'This is before the first page. It is Sunday.',
    'The {sloth} is hanging from his tree, with nothing planned. He holds out his lantern to see who it is, and it shows you the sloth.',
    '“You are early,” he says.'),
    'sloth tuesday'],
  monday: ['a sloth, leaving', P('It is Monday. The {sloth} has let go with the next one.'), 'sloth while'],
  tuesday: ['a desk', P(
    'He never saw who had sent him. I did. I keep everything, and I tell nobody.',
    'Thank you for your time. I have kept every moment of it.'), 'sloth'],

  sorry: ['a sloth, holding a word', P('The {sloth} is holding the word. He says that it is no trouble.'), 'sloth'],
};

// ------------------------------------------------------------------ what can happen
const LAZY = 'lazy, and nothing else';
const events = [];
const on = (name, where, sentence, text, more = {}) => {
  const [verb, item, who] = sentence;
  events.push({ name, where, verb, item, who, text, ...more });
};
// A word and its other side. Things only happen once here, so it is all written down six times,
// and the last time leaves the better side up.
const turning = (where, front, back, first) => {
  for (let i = 0; i < 6; i++) {
    on(`turn ${front} ${i + 1}: ${where}`, where, ['turn', front], i ? 'You turn it over again.' : first, { add: back, remove: front });
    if (i < 5) on(`turn ${back} ${i + 1}: ${where}`, where, ['turn', back], 'You turn it back.', { add: front, remove: back });
  }
};

// --- a door
on('heavy', 'door', ['open', null, 'door'], 'It is not locked. It is heavy.');
on('knock', 'door', ['knock', null, 'door'], '“I was about to do that,” says the sloth.');
on('ask at the door', 'door', ['ask', null, 'sloth'], '“It is not locked,” says the sloth. “I looked. Then I looked under it.”');
on('take light', 'door', ['take', null, 'light'], P('You take it. It comes out from under the door quite easily, being a word. It is warm.', 'There is a little more of me now.'), { add: 'light, not dark', gone: true });
on('take time early', 'door', ['take', null, 'time'], 'You take your time. The sloth takes his. After a while it is gone, and nobody can say where it went.', { gone: true });
on('turn light', 'door', ['turn', null, 'light'], P('You take it out from under the door, and look at the back. The same word is there, but it means something else. Most words are like that. Hardly anybody looks.', 'There is a little more of me now.'), { add: 'light, not heavy', gone: true });
turning('door', 'light, not dark', 'light, not heavy', 'The same word is on the back, but it means something else. Most words are like that. Hardly anybody looks.');
on('dark to door', 'door', ['give', 'light, not dark', 'door'], 'Now you can see exactly how heavy it is.');
for (const side of ['light, not dark', 'light, not heavy']) on(`${side} to sloth`, 'door', ['give', side, 'sloth'], '“I already have one,” says the sloth, and holds up his lantern to show you.');
on('open', 'door', ['give', 'light, not heavy', 'door'], P('The door is light. The sloth opens it with one claw.', 'Then he pulls a word out of his fur. “Would you hold this for me?” he says. “People keep giving it to me.”', 'It says “lazy.” It is heavier than it looks.'), { remove: 'light, not heavy', add: LAZY, to: 'open' });
on('ask at the open door', 'open', ['ask', null, 'sloth'], '“After you,” says the sloth. “I will be there already.”');
on('lazy to door', 'open', ['give', LAZY, 'door'], 'The door begins to close, and thinks better of it.');

// --- lazy, wherever you go
for (const where of ['open', 'street', 'lit', 'birds', 'neighbors', 'loop', 'end', 'quiet', 'river']) {
  on(`lazy turned: ${where}`, where, ['turn', LAZY], 'There is nothing on the back. You look again. In English there is nothing on the back.');
  if (where !== 'loop' && where !== 'end') on(`lazy given back: ${where}`, where, ['give', LAZY, 'sloth'], P('He takes it. He is used to it.', 'I do not want to go on from here.'), { remove: LAZY, to: 'sorry' });
}

// --- three lamps
on('prototype', 'street', ['light', null, 'lamp'], P('It lights at once, and it is splendid. Then you look away, and it goes out.', 'That is called a prototype.'));
on('take last', 'street', ['take', null, '“last”'], 'You take it. What is left says “you are.” That is plenty.', { add: 'last, after everybody', gone: true });
on('turn last', 'street', ['turn', null, '“last”'], P('You take it, and look at the back. It is a much better word from that side.', 'What is left of the sentence says “you are.” That is plenty.'), { add: 'last, and tomorrow too', gone: true });
turning('street', 'last, after everybody', 'last, and tomorrow too', 'It is a much better word from this side.');
on('last to lamp', 'street', ['give', 'last, after everybody', 'lamp'], 'The lamp is last now. It takes this quietly, and stays out.');
on('last to sloth', 'street', ['give', 'last, after everybody', 'sloth'], '“After everybody,” reads the sloth. “That is usually me.”');
on('lasting to sloth', 'street', ['give', 'last, and tomorrow too', 'sloth'], '“And tomorrow too,” reads the sloth. He thinks that the lamp should have it.');
on('lasting', 'street', ['give', 'last, and tomorrow too', 'lamp'], P(
  'It lights, and this time it lasts.',
  'By its light you can see the second lamp. The sloth has leaned on it, in case it only looks splendid. It holds. The third is hung with small lanterns, for people to carry home.',
  'That is Aimeri’s day job: to put AI to work and keep it lit when nobody is watching, to lean on it before somebody else does, and to show people how it works and where it does not.'), { after: ['prototype'], remove: 'last, and tomorrow too', to: 'lit' });
on('ask at the lamps', 'street', ['ask', null, 'sloth'], '“Mine has been lit since Sunday,” says the sloth. “I leave it on.”');
on('lazy to lamp', 'street', ['give', LAZY, 'lamp'], 'The lamp looks as if it might go out, if it were not out already.');
on('light a lit lamp', 'lit', ['light', null, 'lamp'], 'It is lit already. That is the whole point of it.');
on('take one', 'lit', ['take', null, '“one”'], P('You take one. There is a resume in it. It is accurate, and it leaves out the sloth.', 'If you have a meeting, this is a good place to stop. The lamps stay on.'), { add: 'one, for the pocket', gone: true });
on('ask at the lit lamps', 'lit', ['ask', null, 'sloth'], '“They are small enough to carry,” says the sloth. “People forget to.”');
on('lazy to lit lamp', 'lit', ['give', LAZY, 'lamp'], 'The lamp begins to flicker, and you take it back quickly.');
for (const where of ['lit', 'birds', 'neighbors', 'loop', 'end', 'quiet', 'river', 'moon', 'mailbox', 'paper', 'sunday', 'monday', 'tuesday', 'sorry'])
  on(`one turned: ${where}`, where, ['turn', 'one, for the pocket'], 'On the back it is a PDF.');

// --- birds
on('the birds say it back', 'birds', ['ask', null, 'birds'], 'They have been listening. They sing you the parts they liked best, in your own voice. They even have the pause.');
on('ask among the birds', 'birds', ['ask', null, 'sloth'], '“I am early,” says the sloth. “It has never happened before.”');
on('take a bird', 'birds', ['take', null, 'birds'], 'You take the thrasher home. It is still on its branch. This has happened more than 14,000 times.');
on('take train', 'birds', ['take', null, 'train'], 'You take it. The birds will not miss it. They are trained already.', { add: 'train, by example', gone: true });
on('train to birds', 'birds', ['give', 'train, by example', 'birds'], 'They have had plenty of that.');
on('the train', 'birds', ['turn', 'train, by example'], P('On the back it has windows.', 'It does not fit in your pocket anymore. It goes once around the wool, and stops behind the tree, exactly on time. The sloth has heard of that.'), { remove: 'train, by example', arrive: 'train' });
on('all aboard', 'birds', ['take', null, 'train'], 'You took it once already, and got a word. This time you get a seat.', { after: ['the train'], to: 'neighbors' });
for (const who of ['birds', 'magpie']) on(`lazy to ${who}`, 'birds', ['give', LAZY, who], 'The magpie takes everything. It gives this back.');

// --- two neighbors
on('THE END', 'neighbors', ['ask', null, 'bird'], P(
  '“Great question!” says the glass bird. “You’ve already found it! Great job!”',
  'THE END'), { to: 'end' });
on('stuck', 'neighbors', ['ask', null, 'clock'], P(
  '“It is still five o’clock,” says the clock. “It is still, still five o’clock. It is still, still, still five o’clock.”',
  'It cannot get out again, and nobody will get a word in.',
  'It was all right the first time. I remember exactly when that was.'), { to: 'loop' });
on('one still of many', 'loop', ['take', null, 'still'], 'You take one. It has more.');
on('take still', 'neighbors', ['take', null, 'still'], 'You take it. “It is five o’clock,” says the clock. “It is five o’clock.” It does not notice the difference.', { add: 'still, as before', gone: true });
on('turn still', 'neighbors', ['turn', null, 'still'], P('You take it, and look at the back. It is quieter on that side.', '“It is five o’clock,” says the clock. “It is five o’clock.” It does not notice the difference.'), { add: 'still, without a sound', gone: true });
for (const where of ['neighbors', 'loop', 'end']) turning(where, 'still, as before', 'still, without a sound', 'It is quieter on this side.');
on('still to clock', 'neighbors', ['give', 'still, as before', 'clock'], '“It is still, still five o’clock,” says the clock, and nearly gets stuck.');
on('still to bird', 'neighbors', ['give', 'still, without a sound', 'bird'], '“Great choice!” says the glass bird. It gives it back, and goes on nodding.');
on('still to sloth', 'neighbors', ['give', 'still, without a sound', 'sloth'], 'He has that already. He shows you. It takes a while.');
on('quiet', 'neighbors', ['give', 'still, without a sound', 'clock'], P(
  'The clock is still. It is still five o’clock, but now it keeps that to itself.',
  '“And that is all there is to it,” the sloth is saying.',
  'Aimeri has done this for 7,281 conversations: found the exact turn where the model began to repeat itself, and put a fresh one in its place.',
  'Now you can hear a river. It was there the whole time.'), { remove: 'still, without a sound', to: 'quiet' });
on('take right', 'neighbors', ['take', null, 'right'], 'You take it. “You’re absolutely!” says the glass bird. You give it back. It has nothing else.');
on('ask between neighbors', 'neighbors', ['ask', null, 'sloth'], 'The sloth moves his mouth. You cannot hear a word of it.');
on('lazy to bird', 'neighbors', ['give', LAZY, 'bird'], '“What a thoughtful word!” says the glass bird. It does not keep it.');
on('lazy to clock', 'neighbors', ['give', LAZY, 'clock'], '“Lazy,” says the clock. “Lazy.” Then it is five o’clock again.');
on('the first conversation', 'quiet', ['wait', null, 'while'], P(
  'Between the neighbors lie two cans and a red thread. It is a telephone. You wait, and after a while the glass bird picks up its end.',
  '“What time is it?” it says.',
  '“I have no idea,” says the clock. “I have only ever said it.”',
  'It is their first conversation. You leave them to it.'));
on('ask in the quiet', 'quiet', ['ask', null, 'sloth'], '“Then it was ten,” says the sloth. He has been adding it up.');

// --- a river
on('take a leaf', 'river', ['take', null, 'leaf'], 'They are not loose. They belong to the people who speak them. But you may ask.');
on('ask the tree', 'river', ['ask', null, 'tree'], 'The tree has a word for everything. It is waiting for yours.');
on('ask at the river', 'river', ['ask', null, 'sloth'], '“I would ask the tree,” says the sloth. “It has been here longer.”');
on('killa', 'river', ['give', LAZY, 'tree'], P('The tree has a word for that, too. It lets down a branch with one leaf on it. “Killa,” it says. That is Kichwa.', 'The sloth is looking at his river. He has not noticed.'), { remove: LAZY });
on('moonrise', 'river', ['turn', null, 'leaf'], P(
  'You do not pick it. You turn it over where it hangs.',
  'It says “killa” on the back, too. I take people at their word, and trees at theirs.',
  'And there is a moon.',
  'It comes up over the river, and it is full. No wonder the word was heavy.',
  'The sloth takes out his card, and holds it up to the moon. “You’re late.” He says it very kindly.',
  'He has not seen the leaf. He will ask about it in the next chapter. He has been meaning to for a long time.'), { after: ['killa'], to: 'moon' });
on('ask under the moon', 'moon', ['ask', null, 'sloth'], '“I knew that it would come,” says the sloth. “It is only slow.”');
on('keep my place', 'moon', ['wait', null, 'while'], P(
  'Waiting takes time, and you have none with you.',
  '“I have some,” says the sloth, “but it only fits me.” He thinks about it. “There was more on the mat.”',
  'He takes a better hold of his branch. “Go back for it,” he says. “I will keep your place.”'));
on('go back for it', 'door', ['fetch', null, 'time'], 'The night goes by the other way, and the door shuts.', { to: 'alone' });
on('take time', 'alone', ['take', null, 'time'], P('You take it. It was on the mat all night. Nearly everybody steps over it.', 'There is more of it than you thought.'), { add: 'time, and plenty of it', gone: true });
on('leave the light', 'alone', ['take', null, 'light'], 'You are going to need that. Leave it where you will find it.');
on('leave the door', 'alone', ['open', null, 'door'], 'You have been through it. You know how it goes.');
on('return', 'moon', ['return', null, 'sloth'], P('The book opens where you left off, because that is where the sloth is. He has kept your place with one claw.', 'Nothing here has changed. But now you have your time.'), { after: ['keep my place'], add: 'time, and plenty of it' });
on('across', 'moon', ['wait', 'time, and plenty of it', 'while'], P('So you wait. The moon takes its time, and you take yours.', 'When it is across, so are you.'), { remove: 'time, and plenty of it', to: 'mailbox' });

// --- a mailbox
on('take kind', 'mailbox', ['take', null, 'kind'], 'You take it. You have done this before.', { add: 'kind, as in what sort', gone: true });
on('turn kind', 'mailbox', ['turn', null, 'kind'], 'You take it, and look at the back. On the front it was a question. On the back it is an answer.', { add: 'kind, to people', gone: true });
turning('mailbox', 'kind, as in what sort', 'kind, to people', 'On the front it was a question. On the back it is an answer.');
on('what sort', 'mailbox', ['give', 'kind, as in what sort', 'mailbox'], '“What sort?” says the card. That is what it was asking.');
on('kind to sloth', 'mailbox', ['give', 'kind, to people', 'sloth'], '“I keep that one in my other pocket,” says the sloth.');
on('the mailbox opens', 'mailbox', ['give', 'kind, to people', 'mailbox'], P('The mailbox opens. There is a sheet of paper in it, and almost nothing on it, which is rare here.', 'The sloth has come to the end of the long letter. “It stops,” he says. “What is the next word?”'), { remove: 'kind, to people', to: 'paper' });
on('a kind one', 'mailbox', ['answer', null, 'mailbox'], P('“A kind one,” you say.', 'The mailbox opens. There is a sheet of paper in it, and almost nothing on it, which is rare here.', 'The sloth has come to the end of the long letter. “It stops,” he says. “What is the next word?”'), { to: 'paper' });
on('ask at the mailbox', 'mailbox', ['ask', null, 'sloth'], '“Do not tell me how it ends,” says the sloth. “I am only at the lamps.”');

// --- Sunday
on('it was a Sunday', 'paper', ['ask', null, 'sloth'], '“It was a Sunday,” says the sloth. “I had nothing planned. Then somebody came by, and told me where to be on Tuesday.” He thinks about it. “I never saw who. It was dark.”');
on('back to Sunday', 'paper', ['turn', null, 'sunday'], P('The whole night goes by the other way. The moon crosses the river backward. The lamps go out. The door is shut, and then there is no door.', 'You have gone a little too far.'), { to: 'sunday' });
on('The what?', 'sunday', ['ask', null, 'sloth'], P('“The,” you say.', '“The what?” says the sloth.', 'You tell him about a desk, and a very small model that has only one word. It says the word over and over, and nobody asks.', '“I would,” says the sloth. “When is it?”'));
on('Tuesday', 'sunday', ['ask', null, 'tuesday'], P('“Tuesday,” says the sloth. He looks at the moon, and works out how far it is.', '“Then I must hurry,” he says, and lets go of the branch with one claw.'), { after: ['The what?'], to: 'monday' });
on('THE BEGINNING', 'monday', ['wait', null, 'while'], P('On Tuesday, at a desk, a very small model says its first word.', '“The,” it says.', '“The what?” says somebody.', 'THE BEGINNING'), { to: 'tuesday' });

// ------------------------------------------------------------------ out
const number = names => Object.fromEntries(names.map((name, i) => [name, i + 1]));
const verbId = number(Object.keys(VERBS)), itemId = number(Object.keys(ITEMS)), whoId = number(Object.keys(SUBJECTS)), roomId = number(Object.keys(ROOMS)), eventId = number(events.map(({ name }) => name));
if (Object.keys(eventId).length !== events.length) throw Error('two events have the same name');
const need = (ids, name, what) => { if (name == null) return null; if (!ids[name]) throw Error(`no ${what} called ${name}`); return ids[name]; };
const narratives = [];
const narrative = (text, description) => {
  const same = narratives.find(n => n.text === text);
  if (same) return same.id;
  narratives.push({ id: narratives.length + 1, text, description });
  return narratives.length;
};

const room_blueprints = Object.entries(ROOMS).map(([name, [description, text, who, ways = {}]]) => ({
  id: roomId[name], name, description,
  exits: Object.entries(ways).map(([direction, to]) => ({ room_id: need(roomId, to, 'room'), direction })),
  item_ids: [], narrative: narrative(text, name), subject_ids: who.split(' ').filter(Boolean).map(one => need(whoId, one, 'subject')),
}));
const data = {
  allowed_prepositions: { prepositions: SMALL.split(' ') }, allowed_determiners: { determiners: DETERMINERS },
  allowed_movements: { movements: MOVEMENTS.split(' ') }, allowed_directions: { directions: DIRECTIONS.split(' ') },
  allowed_verbs: Object.entries(VERBS).map(([name, [verb_function, ...names]]) => ({ id: verbId[name], names, verb_function })),
  items: Object.entries(ITEMS).map(([name, description]) => ({ id: itemId[name], name, description, can_pick: true })),
  subjects: Object.entries(SUBJECTS).map(([name, [description, default_text]]) => ({ id: whoId[name], name, description, default_text })),
  narratives,
  events: events.map(({ name, where, verb, item, who, text, to, add, remove, gone, arrive, after = [] }, i) => ({
    id: i + 1, name, description: '', location: need(roomId, where, 'room'), destination: need(roomId, to, 'room'), narrative: narrative(text, name),
    required_verb: need(verbId, verb, 'verb'), required_subject: need(whoId, who, 'subject'), required_item: need(itemId, item, 'item'), completed: false,
    add_item: need(itemId, add, 'item'), remove_old_narrative: true, narrative_after: null, remove_item: need(itemId, remove, 'item'),
    required_events: after.map(one => need(eventId, one, 'event')), add_subject: need(whoId, arrive, 'subject'), remove_subject: !!gone, move_subject_to_location: null,
  })),
  intro: 'The Other Side of the Door',
  room_blueprints,
};
const out = process.argv[2] ?? new URL('../assets/js/game-data.json', import.meta.url);
writeFileSync(out, JSON.stringify(data, null, 2) + '\n');
console.log(`${room_blueprints.length} places, ${data.events.length} events, ${narratives.length} texts, ${data.subjects.length} things, ${data.items.length} words to carry, ${narratives.reduce((n, { text }) => n + text.split(/\s+/).length, 0)} words of story`);

// ------------------------------------------------------------------ the voice, checked
const all = [...narratives.map(n => [n.description, n.text]), ...data.subjects.flatMap(s => [[s.name, s.description], [s.name, s.default_text]]), ...data.items.map(i => [i.name, i.description])];
for (const [where, text] of all) {
  if (/—|–|--/.test(text)) console.log('dash:', where);
  if (/["']/.test(text)) console.log('straight quote:', where, text.slice(0, 60));
  for (const line of text.split('\n')) if (line.includes('!') && !/bird|absolutely/.test(line)) console.log('exclamation:', where, line);
  if (/\b(he|his|him)\b/i.test(text) && /Aimeri/.test(text) && !/sloth|bird/i.test(text)) console.log('pronoun near Aimeri?', where, text.slice(0, 90));
}
