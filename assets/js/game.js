// The page of the game: what is written on it, what the reader has in hand, and the picture
// beside it. What happens is up to Nightrunner (game-tale.js); how it is put is up to the
// book (game-book.js).

import { NightRunner } from '@nightrunner/nightrunner_lib';
import world from './game-data.json';
import book from './game-book.js';
import { Tale } from './game-tale.js';

// What the picture does when something has happened, before it settles: a scene for a while
// (in milliseconds), or a reel at so many frames a second. "Words" is how many paragraphs
// are there from the start; the others wait for the picture.
const FILMS = {
  prototype: { film: [['lamps-1', 1300]] },
  open: { film: [['door', 450], ['door', 'opens', 8]] },
  lasting: { film: [['lamps-1', 700], ['lamps-2', 700]] },
  moonrise: { film: [['river-leaf', 700], ['river-leaf', 'moonrise', 6]], words: 2 },
  'go back for it': { film: ['river', 'birds', 'lamps-0', 'door-open'].map(name => [name, 340]) },
  'back to Sunday': { film: ['mailbox', 'moon', 'river', 'quiet', 'birds', 'lamps-3', 'lamps-1', 'lamps-0', 'door-open', 'door'].map(name => [name, 340]), words: 1 },
};
const SHELF = 'other-side', LETTER = 'letter';

const $ = id => document.getElementById(id);
const game = $('game'), page = $('game-page'), aside = $('game-aside'), pocket = $('game-bag');
const hands = $('game-hands'), ways = [...$('game-ways').children], input = $('game-input');
const tape = $('game-tape'), back = $('game-back'), on = $('game-on');
const scenes = new Map([...game.querySelectorAll('.scene')].map(scene => [scene.dataset.scene, scene]));
const reduced = window.matchMedia('(prefers-reduced-motion: reduce)'), upright = window.matchMedia('(max-aspect-ratio: 5/4), (max-width: 28em)');   // the second as in game.css
const still = () => reduced.matches || document.documentElement.classList.contains('hold-still');

let tale;
let near = '';          // what you have just looked at, and may want to give something to
let carried = [];       // what was in the pocket on the last page
let hush = 0;           // when the voice falls silent
let pictures = 0;       // how many there have been, so that a film knows when it is over
let leaving = 0;        // when the last picture is taken away
let hurried = false;

const minds = {};       // what is kept if the browser keeps nothing

begin(shelf(SHELF));
game.classList.add('is-ready');

// ---- what the reader can do ---------------------------------------------------------------

$('game-say').addEventListener('submit', event => {
  event.preventDefault();
  if (!say(input.value)) return;
  input.value = '';
  if (view() < 0.8 * tall) page.focus({ preventScroll: true });   // or the keyboard on the screen would lie on the answer
});

// How much there is to see of the window, and how much it was before a keyboard came up
let tall = 0;
const view = () => window.visualViewport.height * window.visualViewport.scale;
input.addEventListener('focus', () => { tall = view(); });

// What was said before, one at a time, as at any prompt
input.addEventListener('keydown', event => {
  const step = { ArrowUp: 1, ArrowDown: -1 }[event.key];
  const said = [...new Set(tale.words.map(({ said }) => said).reverse())], here = said.indexOf(input.value);
  if (!step || (here < 0 && (step < 0 || input.value)) || here + step >= said.length) return;
  event.preventDefault();
  input.value = said[here + step] ?? '';
});

game.addEventListener('click', event => {
  const { say: words, page: to } = event.target.closest('button')?.dataset ?? {};
  if (words) say(words);
  else if (to) turn(book.turnTo(tale, Number(to), 'turn back'));
});

// The second half of a double click would land on whatever lies under the pointer by then: a guess
// that nobody has read yet, or a link that leads out of the story.
let pressed = -Infinity;
window.addEventListener('click', event => {
  if (event.detail && event.timeStamp - pressed < 500) {
    event.preventDefault();
    event.stopPropagation();
  } else if (event.target.closest('[data-say], [data-page], #game-again')) pressed = event.timeStamp;
}, true);

back.addEventListener('click', () => say('turn back'));
on.addEventListener('click', () => say('read on'));

// The tape is one stop for the tab key, and the arrows go along it.
tape.addEventListener('keydown', event => {
  const words = [...tape.querySelectorAll('button')], here = words.indexOf(event.target);
  const next = words[{ ArrowLeft: here - 1, ArrowRight: here + 1, Home: 0, End: words.length - 1 }[event.key]];
  if (!next) return;
  event.preventDefault();
  words[here].tabIndex = -1;
  next.tabIndex = 0;
  next.focus();
});

// Back to the first page, as if you had said it, so that it can be taken back. From there, and from
// the last page, it is a new book.
$('game-again').addEventListener('click', () => {
  if (tale.at && !['alone', 'tuesday'].includes(tale.page.place)) say('start again');
  else {
    begin();
    keep();
    settle();
  }
  page.focus({ preventScroll: true });
});

// Nobody has to wait for a picture. The key or the tap that says so says nothing else.
const waiting = () => game.classList.contains('is-waiting');
window.addEventListener('pointerdown', () => { hurried = true; });
window.addEventListener('stillness', () => { hurried = true; });
window.addEventListener('keydown', event => {
  const { key, target, repeat } = event;
  if (/^(?:Enter| )$/.test(key) && !target.matches('input, textarea') && (waiting() || (repeat && target.matches('button')))) event.preventDefault();
  if (waiting()) hurried = true;
}, true);

// The space bar is for reading on, as long as the button that it would press is out of sight.
let reading = false;
game.addEventListener('keydown', event => {
  const { top, bottom } = event.target.getBoundingClientRect(), middle = (top + bottom) / 2;
  reading = event.key === ' ' && event.target.matches('button') && (middle < 0 || middle > window.innerHeight);
  if (!reading || event.defaultPrevented) return;
  event.preventDefault();
  window.scrollBy({ top: window.innerHeight * (event.shiftKey ? -0.8 : 0.8) });
});
game.addEventListener('keyup', event => { if (reading) event.preventDefault(); });   // Firefox presses on the way up

// What was kept may come from an older story, and not fit this one. Then it begins from the beginning.
function begin(saved) {
  tale = new Tale(NightRunner, world, book);
  near = '';
  try {
    if (saved && !tale.load(saved)) throw new Error('It is not the same story anymore.');
    write({ kept: tale.at > 0 });
    hold();
  } catch (problem) {
    if (saved) return begin();
    throw problem;
  }
  show(book.picture(tale));
}

function say(text) {
  const answer = tale.say(text);
  if (answer?.aside) mutter(answer.aside);
  else if (answer) turn(answer);
  return !!answer;
}

// ---- the page --------------------------------------------------------------------------------

function turn(answer) {
  const film = 'turned' in answer ? undefined : FILMS[tale.page.event];
  near = '';
  write(answer, film?.words);
  hold();
  keep();
  settle(!film && scenes.get(book.picture(tale))?.classList.contains('is-on'));
  show(book.picture(tale), film);
}

// One page: what you said, what came of it, and where that is.
function write({ turned = 0, undone, kept }, first) {
  const now = tale.page, title = book.title(now), before = kept ? book.kept : turned < 0 && book.turned(tale, undone, turned), parts = [];
  if (before) parts.push(make('p', 'game-turned', before));
  if (now.said) parts.push(make('p', 'game-said', now.said));

  let titled = !now.moved || !title;
  const heading = () => { titled = true; return make('h2', '', title); };
  for (const line of lines(now.text)) {
    if (!titled && line.toLowerCase() === `${title.toLowerCase()}.`) parts.push(heading());
    else parts.push(/^[A-Z ]{6,}$/.test(line) ? make('h2', 'game-banner', line) : make('p', '', ...tongue(line)));
  }
  if (now.event === 'the birds say it back') parts.push(make('ul', 'game-song', ...book.song(tale).map(line => make('li', '', line))));
  if (now.event === 'take one' || now.event?.startsWith('one turned')) parts.push(resume());

  if (!titled) parts.push(heading());
  parts.push(place(now, now.moved));
  if (now.place === 'mailbox' && now.moved) parts.push(letter());
  if (now.place === 'paper') parts.push(sheet());
  if (now.place === 'tuesday') parts.push(make('ul', 'game-out', ...book.out.map(([to, chapter, words]) => make('li', '', link('', to, chapter), ` ${words}`))));

  if (first !== undefined) parts.slice(first + 1).forEach(part => part.classList.add('is-late'));
  page.replaceChildren(...parts);
  page.setAttribute('aria-label', `Page ${tale.at + 1}`);
  aside.hidden = true;
  $('game-head').classList.toggle('is-title', tale.at === 0);
  $('game-head').classList.toggle('is-there', !now.moved && !!title);
  $('game-where').textContent = title ?? '';
  const found = pocket.contains(document.activeElement) ? [] : now.bag.filter(name => !carried.includes(name));   // in there, the slip speaks for itself
  carried = now.bag;
  if (game.classList.contains('is-ready')) speak(before, now.text, found.length && `In your pocket: ${found.join('; ')}.`, now.moved && title, now.moved && now.placeText, ...extras(parts.filter(part => now.moved || !part.matches('.game-sheet'))));
}

// What lies on a page besides the text, in words
function extras(parts) {
  return parts.filter(part => part.matches('.game-song, .game-resume, .game-sheet, .game-out')).map(part => part.innerText);
}

// The words that are Kichwa say so, as in chapter VI.
function tongue(line) {
  return line.split(/(\b(?:killa|inti)\b|ñan)/i).map(part => (/^(?:killa|inti|ñan)$/i.test(part) ? Object.assign(make('i', '', part), { lang: 'qvo' }) : part));
}

// The place. On later pages in the same place, only the part with things in it.
function place({ placeText }, whole) {
  const box = make('div', `game-place${whole ? '' : ' is-read'}`);
  box.append(...lines(placeText).filter(line => whole || line.includes('{')).map(line =>
    make('p', '', ...line.split(/([“‘(]*\{[^}]+\}\w*[^\s{\w]*)/).filter(Boolean).map(part => {
      const [, before, what, ending, after] = part.match(/^(.*)\{(.+)\}(\w*)(.*)$/) ?? [];
      if (!what) return part;
      return before || after ? make('span', 'game-whole', before, thing(what, ending), after) : thing(what, ending);
    }))));
  return box;
}

// Things can be looked at. A loose word can be taken, and leaves a gap.
function thing(text, ending) {
  const word = text.replace(/[“”]/g, ''), name = word.toLowerCase();
  if (!book.loose(name)) return button('game-thing', `look at the ${name}`, text + ending);
  if (book.lies(tale, name)) return label(button('slip', `take “${name}”`, word), `${word}, a loose word`);
  const gap = make('span', 'game-gap', make('span', 'visually-hidden', '(a gap)'));
  gap.style.width = `${word.length * 0.6 + 0.6}em`;
  return gap;
}

// An answer that makes no new page: a look at something, or a no. It stands at the foot of this one.
function mutter({ said, text, asked, kind }) {
  const [, what] = asked.match(/^look (\S+)$/) ?? [];
  near = kind === 'look' && what && !book.loose(what) ? what : '';
  const parts = [make('p', 'game-said', said), ...(text ? lines(text).map(line => make('p', '', ...tongue(line))) : [place(tale.page, true)])];
  if (asked.includes('one, for the pocket')) parts.push(resume());
  if (what === 'letter' && !page.querySelector('.game-letter')) parts.push(letter());
  const inside = aside.contains(document.activeElement);
  aside.replaceChildren(...parts);
  aside.hidden = false;
  if (inside) aside.focus({ preventScroll: true });
  speak(text || tale.page.placeText, ...extras(parts));
  hold();
  keep();
  if (kind === 'write') return page.querySelector('textarea')?.focus();
  aside.style.scrollMarginBottom = `${hands.offsetHeight + 80}px`;
  aside.scrollIntoView({ block: 'nearest', behavior: 'instant' });
}

// ---- things that lie on a page ----------------------------------------------------------------

function resume() {
  const pdf = link('', game.dataset.pdf, 'Take the PDF');
  pdf.download = game.dataset.pdfName;
  return make('p', 'game-resume', link('', '/resume/', 'Read the resume'), pdf);
}

// Everything that was said tonight, which was a letter all the time
function letter() {
  const stands = book.stands(tale), sentence = said => `${said[0].toUpperCase()}${said.slice(1)}`.replace(/([^.!?…”"])([”"]?)$/, '$1.$2');
  const sheet = make('div', 'game-letter paper', make('p', '', 'Dear whoever,'),
    make('p', '', ...tale.words.flatMap(({ said, on, page = on }) => [stands.has(page) ? sentence(said) : make('del', '', sentence(said), make('span', 'visually-hidden', ' (taken back)')), ' '])));
  sheet.tabIndex = 0;
  sheet.setAttribute('role', 'region');
  return label(sheet, 'The very long letter');
}

// A sheet of paper with nothing on it. What is written here waits in chapter IX.
function sheet() {
  const dear = make('label', '', 'Dear Aimeri,'), paper = make('textarea', ''), go = link('button', '/#contact', 'Take it to chapter IX');
  const put = () => shelve(LETTER, paper.value.trim() ? paper.value : null), kept = shelf(LETTER);
  paper.id = dear.htmlFor = 'game-paper';
  paper.rows = 4;
  paper.value = kept ?? book.opening(tale);
  paper.addEventListener('input', put);
  go.addEventListener('click', put);
  return make('div', 'game-sheet paper', dear, paper, make('p', '', go, make('span', '', shelve(LETTER, kept) ? 'You can sign it there, and send it.' : 'Your browser will not let me carry it. Copy it first.')));
}

// ---- in the reader's hands ------------------------------------------------------------------------

function hold() {
  const { bag, place } = tale.page, held = pocket.contains(document.activeElement) && document.activeElement.closest('li').dataset.word;
  const before = new Map([...pocket.children].map(({ dataset }) => [dataset.word, dataset.side]));
  $('game-pocket').hidden = !bag.length;
  pocket.replaceChildren(...bag.map(name => {
    const [, word, side] = name.match(/^(.+?), (.+)$/), slip = button('slip', `turn “${word}” over`, word, make('small', '', side));
    const item = make('li', before.has(word) && before.get(word) !== side ? 'is-turned' : '', label(slip, `${word}, ${side}. Turn it over.`));
    Object.assign(item.dataset, { word, side });
    return item;
  }));
  if (held) [...pocket.children].find(({ dataset }) => dataset.word === held)?.firstElementChild.focus({ preventScroll: true });

  const guesses = book.guesses(tale, near);
  ways.forEach((way, i) => {
    const guess = way.firstElementChild;
    way.hidden = !guesses[i];
    guess.dataset.say = guess.textContent = guesses[i] ?? '';
  });
  if (document.activeElement.closest('[hidden]')) ways[0].firstElementChild.focus({ preventScroll: true });
  $('game-guess').textContent = place === 'loop' ? 'The small model has caught it as well:' : 'The small model guesses what you will say:';

  unroll();
  $('game-folio').textContent = tale.at + 1;
  back.classList.toggle('is-idle', tale.before < 0 && place !== 'alone');
  on.classList.toggle('is-idle', tale.after < 0 && place !== 'alone');
}

// The tape. It had been running before you came: “the, the, the.” Then it is all yours, and
// what you have taken back is crossed out. Every sentence leads to the page it was said on, or
// the one it made.
function unroll() {
  const stands = book.stands(tale), inside = tape.contains(document.activeElement), box = tape.parentElement;
  tape.replaceChildren(...[{ said: 'the the the', page: 0 }, ...tale.words].map(({ said, on, page }) => {
    const to = page ?? on, word = label(button('', '', said), `Page ${to + 1}: ${said}${stands.has(to) ? '' : ', taken back'}`);
    word.dataset.page = to;
    word.tabIndex = -1;
    if (page === tale.at) word.setAttribute('aria-current', 'page');
    return make('li', stands.has(to) ? '' : 'is-taken-back', word);
  }));
  const here = tape.querySelector('[aria-current]');
  here.tabIndex = 0;
  if (inside) here.focus({ preventScroll: true });
  const left = tale.at === tale.pages.length - 1 ? box.scrollWidth : here.offsetLeft - (box.clientWidth - here.offsetWidth) / 2;
  box.scrollTo({ left, behavior: still() ? 'instant' : 'smooth' });
}

// ---- the picture --------------------------------------------------------------------------------------

async function show(name, { film = [], words } = {}) {
  const picture = ++pictures, going = () => picture === pictures && !hurried && !still();
  hurried = false;
  game.classList.toggle('is-waiting', words !== undefined && !still());
  for (const [scene, part, fps] of film) {
    if (!going()) break;
    if (fps) await play(scenes.get(scene).querySelector(`[data-loop="${part}"]`), fps, going);
    else if (scenes.get(scene).querySelector('img').naturalWidth) { light(scene); await wait(part); }   // it does without the ones still on their way
  }
  if (picture !== pictures) return;   // another page has been opened
  game.classList.remove('is-waiting');
  await bring(name);
  if (picture !== pictures) return;
  light(name);
  book.soon(tale).forEach(bring);
}

// Pictures come when they are needed, or just before.
function bring(name) {
  const images = [...scenes.get(name)?.querySelectorAll('img') ?? []];
  images.forEach(image => {
    image.loading = 'eager';
    if (image.complete && !image.naturalWidth) image.src = image.src;   // it got lost on the way, the last time
  });
  return images[0]?.decode().catch(() => { /* then there is only its description */ });
}

// Some pages have no picture. Then it is dark as well. The last one stays beneath until the next one is there.
function light(name) {
  const scene = scenes.get(name);
  if (scene?.classList.contains('is-on')) return;
  clearTimeout(leaving);
  scenes.forEach(other => {
    other.classList.toggle('is-last', other.classList.contains('is-on'));
    other.classList.toggle('is-on', other === scene);
  });
  leaving = setTimeout(() => scenes.forEach(other => other.classList.remove('is-last')), 500);
}

// A reel, one frame after another. If it has not come yet, the picture does without it.
async function play(reel, fps, going) {
  const sheet = reel?.querySelector('img');
  if (!sheet?.complete || !sheet.naturalWidth) return;
  const { frames, columns, rows } = reel.dataset;
  reel.classList.add('is-running');
  for (let frame = 0; frame < frames && going(); frame++) {
    sheet.style.transform = `translate(${-100 * (frame % columns) / columns}%, ${-100 * Math.floor(frame / columns) / rows}%)`;
    await wait(1000 / fps);
  }
  setTimeout(() => reel.classList.remove('is-running'), 700);   // when the next picture has come up over it
}

// ---- small things ----------------------------------------------------------------------------------------

function make(tag, className, ...children) {
  const node = document.createElement(tag);
  if (className) node.className = className;
  node.append(...children);
  return node;
}

function button(className, words, ...children) {
  const node = make('button', className, ...children);
  node.type = 'button';
  if (words) node.dataset.say = words;
  return node;
}

function link(className, href, text) {
  return Object.assign(make('a', className, text), { href });
}

function label(node, words) {
  node.setAttribute('aria-label', words);
  return node;
}

function lines(text) { return text.split('\n').filter(Boolean); }
function wait(ms) { return new Promise(done => setTimeout(done, ms)); }

// Only what is new, for those who listen. When it has been said it is gone, or they would come across it a second time.
function speak(...texts) {
  const voice = $('game-voice');
  clearTimeout(hush);
  voice.replaceChildren(...texts.filter(Boolean).flatMap(lines).map(line => make('p', '', ...tongue(line.replace(/[{}]/g, '')))));
  hush = setTimeout(() => voice.replaceChildren(), 8000);
}

// A new page starts at the top, where its picture is. If you have just seen the picture, and it lies above
// the words, the page starts with what you said.
function settle(seen) {
  if (document.activeElement === document.body) page.focus({ preventScroll: true });
  window.scrollTo({ top: 0, behavior: 'instant' });
  if (seen && tale.at && upright.matches) page.firstElementChild.scrollIntoView({ block: 'start', behavior: 'instant' });
}

function keep() { shelve(SHELF, tale.save()); }

// The tale stays in this browser until somebody starts again. The letter is only carried next door.
function store(name) { return name === SHELF ? localStorage : sessionStorage; }

function shelve(name, thing) {
  minds[name] = thing;
  try {
    if (thing === null) store(name).removeItem(name);
    else store(name).setItem(name, JSON.stringify(thing));
    return true;
  } catch { return false; }
}

function shelf(name) {
  try { return JSON.parse(store(name).getItem(name)); } catch { return minds[name] ?? null; }
}
