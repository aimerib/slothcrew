// Plays the game behind the door without a browser, to see that the story still holds together.
//
//   npm test
//
// Worth doing after every change to write-game.mjs, or to game-book.js and game-tale.js in
// assets/js. A change that breaks a way through the story is easy to make and hard to see.
import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Tale } from '../assets/js/game-tale.js';
import book from '../assets/js/game-book.js';
import page from '../blog/_data/game.js';

const root = fileURLToPath(new URL('..', import.meta.url));
const read = file => readFileSync(path.join(root, file));
const world = JSON.parse(read('assets/js/game-data.json'));
const shots = JSON.parse(read('blog/_data/shots.json'));

// Nightrunner is packed for bundlers. Here its two halves have to be put together by hand.
const half = 'node_modules/@nightrunner/nightrunner_lib/nightrunner_lib_bg';
const engine = await import(`data:text/javascript;base64,${read(`${half}.js`).toString('base64')}`);
const { instance } = await WebAssembly.instantiate(read(`${half}.wasm`), { './nightrunner_lib_bg.js': engine });
engine.__wbg_set_wasm(instance.exports);

const open = () => new Tale(engine.NightRunner, world, book);

// The same book, put away and taken out again, which is also what the browser does with it.
const copy = tale => {
  const other = open();
  assert.ok(other.load(JSON.parse(JSON.stringify(tale.save()))), 'a book that was put away cannot be opened again');
  assert.equal(other.at, tale.at);
  assert.equal(other.page.place, tale.page.place);
  return other;
};

// Somebody who always takes the first guess has to arrive on Tuesday.
const arrive = (tale, from) => {
  const said = [];
  while (tale.page.place !== 'tuesday') {
    assert.ok(said.length < 90, `stuck in “${tale.page.place}”, ${from}, after: ${said.slice(-6).join('; ')}`);
    said.push(book.guesses(tale)[0]);
    tale.say(said.at(-1));
  }
  return tale;
};

const whole = arrive(open(), 'on the first way');
const everywhere = [whole];

test('the data is what write-game.mjs writes', () => {
  const folder = mkdtempSync(path.join(tmpdir(), 'other-side-'));
  try {
    const file = path.join(folder, 'game-data.json');
    execFileSync(process.execPath, [path.join(root, 'scripts/write-game.mjs'), file]);
    assert.deepEqual(JSON.parse(readFileSync(file, 'utf8')), world, 'run: node scripts/write-game.mjs');
  } finally {
    rmSync(folder, { recursive: true });
  }
});

test('the first guess leads to the end, the second and the third time, too', () => {
  const tale = copy(whole);
  for (const time of ['second', 'third']) {
    tale.say('restart');
    assert.equal(tale.at, 0);
    arrive(tale, `the ${time} time`);
  }
  everywhere.push(tale);
});

test('from every page there are other ways, and they lead to the end as well', () => {
  whole.pages.forEach((_, number) => {
    const tale = copy(whole);
    tale.goTo(number);
    for (const guess of book.guesses(tale).slice(1)) tale.say(guess);
    everywhere.push(arrive(tale, `after turning back to page ${number + 1}`));
  });
});

test('a sentence the engine does nothing with does no harm later', () => {
  whole.pages.forEach((_, number) => {
    const tale = copy(whole);
    tale.goTo(number);
    tale.say('quit talking');   // Nightrunner says no_op to that, but keeps a new state all the same
    if (number) tale.goTo(number - 1);
    arrive(tale, `after “quit talking” on page ${number + 1}`);
  });
});

test('every place was seen, and there is a picture for it', () => {
  const seen = new Set(everywhere.flatMap(tale => tale.pages.map(({ place }) => place)));
  assert.deepEqual(world.room_blueprints.map(({ name }) => name).filter(name => !seen.has(name)), []);

  const shown = new Set(everywhere.flatMap(tale => tale.pages.map(one => book.picture(tale, one))));
  shown.delete('night');   // the end is dark
  for (const name of shown) assert.ok(page.scenes.some(scene => scene.name === name), `there is no scene “${name}”`);
  for (const { name, shot, state, loops } of page.scenes) {
    assert.ok(shots[shot], `“${name}” is a picture that nobody shoots`);
    if (state) assert.ok(shots[shot].states[state], `“${name}”: there is no state “${state}”`);
    for (const loop of Array.isArray(loops) ? loops : []) assert.ok(shots[shot].loops[loop], `“${name}”: there is no loop “${loop}”`);
  }
});

test('the same wish in other words has the same answer', () => {
  const wishes = {
    'take the light': ['TAKE LIGHT', 'may I have the light?', 'take “light”', 'give me the light', 'Hand me the light, please.', 'Can I have the light?', 'I would like the light', 'let me take the light', 'ok, now take the light'],
    'give the light to the door': ['give “light” to the door', 'Give the door the light!'],
    'look': ['look around', 'let me see', 'show me around', 'have a look'],
    'look at the sloth': ['show me the sloth', 'x sloth', 'may I see the sloth?'],
    'help': ['give me a hint', 'any tips?', 'I need help', 'show me how to play', 'now what?'],
    'resume': ['give me your resume', 'show me the CV', 'can I have the resume, please?'],
    'leave': ['get me out of here', 'let me out', 'goodbye'],
    'try again': ['give me another chance', 'one more try, please'],
  };
  const answer = said => {
    const tale = open();
    if (said.toLowerCase().includes('door')) tale.say('take the light');
    const { page: written, aside } = tale.say(said);
    return written ? written.event : `${aside.kind}: ${aside.text}`;
  };
  for (const [wish, others] of Object.entries(wishes)) {
    for (const said of others) assert.equal(answer(said), answer(wish), `“${said}” is not heard as “${wish}”`);
  }
});

test('whatever somebody says, the answer is one of the book’s own', () => {
  const odd = ['look', 'take', 'take the', 'open', 'give', 'turn', 'xyzzy', 'eat the moon', 'go up', 'go north', 'ask', 'ask him', 'who are you?',
    'what?', '?', '!!!', 'help', 'i', 'quit', 'the', 'take it', 'look at it', 'give it to him', 'turn it over', 'turn “the” over', 'привет', '🦥'];
  const places = new Map(everywhere.flatMap(tale => tale.pages.map(({ place }, number) => [place, { tale, number }])));
  for (const [place, { tale, number }] of places) {
    const other = copy(tale);
    for (const said of odd) {
      other.goTo(number);
      const answer = other.say(said);
      if (!answer?.aside) continue;   // it led to another page, or there was nothing to answer
      assert.ok(answer.aside.text || answer.aside.kind === 'look', `no answer to “${said}” in “${place}”`);
      assert.doesNotMatch(answer.aside.text, /can't|don't|won't|You now have|carrying|undefined|null|…,/, `the engine itself answers “${said}” in “${place}”`);
    }
  }
});
