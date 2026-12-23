// The part of the game that is not a page: no browser in here, so it can also be
// played (and tested) from the command line.
//
// Nightrunner decides what happens. This puts the player's words the way the engine likes
// them, and finds something better to say than "You can't do that" when the engine refuses.
//
// It also keeps the pages. A page is written when something happened. Looking at things, and
// being told no, happen on the page you are on. Nightrunner never changes the world in
// place, it makes a new one and keeps the old, so no page is ever lost: go back a few and
// say something else, and there are two ways on from there, both still in the book.

// People are polite, they hesitate, and they say two things at once. The engine hears only the
// wish itself, and of two wishes the first.
const WOULD = 'should|could|can|must|might|may|will|would|want to|need to|have to|am going to|are going to';
const LEAD_IN = new RegExp(`^(?:(?:${[
  'please', 'now', 'then', 'and', 'so', 'ok', 'okay', 'just', 'maybe', 'perhaps', 'yes', 'oh', 'well(?! done)', 'wait(?= ,)',
  "let's", 'lets', 'let (?:us|me)', 'try to', '(?:try|go|go ahead) and',
  '(?:can|could|may|shall|should|will|would) (?:i|we|you)(?: like to)?', 'you (?:should|could)',
  `(?:i|we)(?: (?:(?:would )?like to|${WOULD}))?`, "(?:i |we )?(?:can't|cannot|can not)(?= (?:open|lift|push|pull|move|unlock)\\b)", "(?:i|we)'(?:ll|d)(?: like to)?",
].join('|')})(?: ,)* )+(?!(?:please|now|then|again)(?: ,)*$)(?=[^\\s,])`);
const LEAD_OUT = /^(?!(?:play|try|once) again$)(.*?[^\s,])(?: (?:please|now|again|then|too|as well|instead|quickly|slowly|carefully|gently|for me|if i may))+$/;
const DO = '(?:take|turn|give|go|open|light|look|ask|wait|read|knock|x)\\b';
// Whoever says "give me" or "can I have" would like to take it, "show me" is a look, and
// "take me" is a walk.
const WISHES = [
  [/^(?:(?:take|get|have|need|want|find|read|look at|look for|show(?: me)?|give(?: me)?|any|are there|is there|what are|what is) )*(?:(?:a|an|any|some|the|another|one|more|small|little|good) )*(?:hints?|clues?|tips?|advice|help|instructions|manual|tutorial|rules|controls|commands|solution|walkthrough)(?: here| for me)?$/, 'help'],
  [/^(?:show|tell|teach) me (?:the way|how\b.*|what (?:to|i can) .*)$|^(?:give|lend) me a (?:little )?hand$|^(?:tell me|show me|give me|what is|what are|need|want|have) (?:the |an )?answers?$/, 'help'],
  [/^(?:take|bring|get|lead|guide|fly) (?:me|us) (?=(?:to|in|into|inside|through|across|over|out|outside|home|away|back to|back$)\b)/, 'go '],
  [/^(up|down|left|right|upstairs|downstairs|north-?(?:east|west)|south-?(?:east|west)|[ns][ew])$/, 'go $1'],
  [/^(?:give|hand|pass|lend|bring|get|fetch|buy|throw|find|spare) me (?=\S)/, 'take '],
  [/^(?:give|hand|pass|lend|bring|throw) (.+) to me$/, 'take $1'],
  [/^(?:take|have) (?:a |the )?seat$/, 'sit'], [/^have patience$/, 'be patient'], [/^have (?:fun|a (?:nice|good|great|lovely) \S+)$/, 'goodbye'],
  [/^have (?!(?:mercy|faith)$)(?=(?:(?:the|a|an|another|some|your|his|my|this|that) )?(?:small |little |paper )?\S+$)/, 'take '],
  [/^show me (?=around\b)/, 'look '], [/^show me (?=\S)/, 'look at '],
  [/^(?:see|look at|show me)(?: (?:some|any|every)thing| it all| more)?$/, 'look'],
  [/^(?:take|have|need|want) (?:(?:a|an|one|another|just|short|little|quick) )*(?:break|rest|pause|breath|minute|moment|second|sec)$/, 'wait'],
  [/^(?:take|have|need|want) (?:(?:some|any)thing|(?:some )?more)$/, 'take'],
  [/^(?:(?:take|have|need|want) )?(?:(?:a|another|one|more|second) )+(?:chance|try|go)$/, 'try again'],
  [/^(?:(?:take|have|need|want)|(?:give|offer) (?:the sloth|sloth|him)) (?:(?:a|another|big|warm) )*(hug|kiss|cuddle)$/, '$1'],
];
const SEVERAL = new RegExp(`^(knock|look|wait|${DO} [^,]+?)(?: ,| and then| then| and)+ ${DO}.*$`);

const clean = text => text.toLowerCase().replace(/[“”"«»*_<>]/g, '').replace(/[‘’`]/g, "'")
  .replace(/\b(what|who|where|when|how|why|it|that|there|he)'s\b/g, '$1 is').replace(/\bi'm\b/g, 'i am')
  .replace(/\s*(?:[,;!?…]+|[.:]+(?=\s|$))+/g, ' , ').replace(/\s+/g, ' ').trim()
  .replace(/^(?:(?:ok|okay|so|and|but|well|oh)(?: ,)* )*(?:now what|what now)(?: please)?(?: ,)*$/, 'help')
  .replace(/\b(?:i|we)(?:'d| would) like (?!to\b)/, 'take ').replace(LEAD_IN, '').replace(SEVERAL, '$1').replace(/(?:^| ),(?= |$)/g, '').trim().replace(LEAD_OUT, '$1')
  .replace(/^(?:x|examine|inspect) (?=\S)/, 'look at ').replace(/^(?:take|have) (?:(?:a|an|another|one) )?(?:\S+ )?look(?= |$)/, 'look');
const tidy = text => WISHES.reduce((wish, [pattern, put]) => wish.replace(pattern, put), clean(text));
const plain = parts => (parts instanceof Map ? Object.fromEntries(parts) : parts);
const lines = text => text.split('\n').filter(Boolean);
const thing = line => line.replace(/^an? /, '');

// A word you can carry has a name in two halves, "light, not dark". This is the first one,
// which is what people call it.
const head = name => name.replace(/[“”]/g, '').split(',')[0];
const named = (text, word) => ` ${text} `.includes(` ${word} `);
// The same, but not "one" as in "one lamp", or "last" as in "last night".
const alone = word => new RegExp(`(^|\\s)${word}(?=$|\\s(?:to|on|onto|into|in|at|with|under|against|for|from|over|round|around|back|up|down|off|away|by|and)\\b)`);

// What the engine says to a look at something that is somewhere else.
const UNSEEN = "I can't see that here";
const NOTHING_HAPPENS = new Set(['look', 'inventory', 'help', 'subject_no_event']);

export class Tale {
  #engine;
  #small;
  #ways = { __proto__: null, n: 'north', s: 'south', e: 'east', w: 'west', north: 'north', south: 'south', east: 'east', west: 'west' };

  constructor(NightRunner, world, book) {
    this.world = world;
    this.book = book;
    this.#engine = new NightRunner(JSON.stringify(world));
    this.#small = new Set([...world.allowed_prepositions.prepositions, ...world.allowed_determiners.determiners]);
    this.pages = [];   // in the order they were written
    this.words = [];   // everything that was said: { said, on, page }, with the page it was said on, and the one it wrote, if any
    this.at = -1;
    this.#write({ said: '', asked: '', ...plain(this.#engine.first_room_text().message_parts) });
  }

  get page() { return this.pages[this.at]; }
  get before() { return this.page.from; }                                                // the page before, or -1
  get after() { return this.pages.findLastIndex(({ from }) => from === this.at); }       // the page after, or -1

  // The way from the first page to this one.
  path(to = this.at) {
    const path = [];
    for (let i = to; i >= 0; i = this.pages[i].from) path.unshift(i);
    return path;
  }

  // What the book may ask about the page we are on, and about all of them.
  get exits() { return this.#room().exits.map(({ direction }) => direction); }
  happened(name) { return this.path().some(i => this.pages[i].event === name); }
  ever(name) { return this.pages.some(page => page.event === name); }
  sees(word) { return this.page.here.some(name => head(name) === word); }
  holds(word) { return this.page.bag.find(name => name === word || head(name) === word); }
  find(name) { return this.pages.findLastIndex(page => page.event === name); }           // the page where it happened, or -1

  // Say something. Answers with { page } if something happened, { turned, page } if it was
  // about the pages themselves, and otherwise { aside }: words, on the same page.
  say(text) {
    const said = text.trim().replace(/\s+/g, ' ');
    const answer = this.#hear(said, tidy(said) || (said.includes('?') ? 'help' : ''));
    if (answer?.aside) this.words.push({ said, on: this.at });
    return answer;
  }

  #hear(said, heard) {
    if (!heard) return null;
    const aside = (text, kind, asked = '') => ({ aside: { said, asked, text, kind } });

    for (const [pattern, reply] of this.book.replies) {
      const match = heard.match(pattern);
      const answer = match && (typeof reply === 'function' ? reply(this, said, ...match.slice(1)) : reply);
      if (answer) return typeof answer === 'string' ? aside(answer, 'reply') : answer;
    }

    let usual = null;   // what somebody always says, for when nothing better turns up
    const wordings = this.#wordings(heard);
    for (const asked of wordings) {
      const answer = this.#ask(asked);
      if (!answer) continue;
      if (!NOTHING_HAPPENS.has(answer.type)) return { page: this.#write({ said, asked, ...answer }) };
      this.#engine.rewind_state();
      if (answer.text === UNSEEN || answer.type === 'help') continue;   // the engine has a manual of its own, but not for this book
      const { verb, item, subject } = this.#meant(asked);
      if (answer.type === 'look' && lines(answer.text)[0] === this.#room().description) {
        if (asked === 'look') return aside('', 'look');
        continue;   // it looked for something and saw only the place
      }
      this.page.it = item?.name ?? subject?.name ?? this.page.it;
      if (answer.type !== 'subject_no_event') return aside((subject && this.book.look(this, head(subject.name))) || answer.text, answer.type, asked);
      usual ??= aside((verb && subject && this.book.usual(this, { verb: verb.names[0], who: subject.name, held: item?.name, asked })) ?? answer.text, 'usual', asked);
    }
    if (usual) return usual;

    // It has happened before, or it is too early for it.
    for (const asked of wordings) {
      const events = this.#events(asked);
      const next = events.find(({ name }) => !this.happened(name));
      if (next) return aside(this.book.refuse(this, { kind: 'not yet', event: next.name }), 'no');
      if (events.length) return aside(events.at(-1).add_item ? this.book.refuse(this, { kind: 'worn' }) : this.book.again[events.at(-1).name] ?? this.#narrative(events.at(-1).narrative), 'again', asked);
    }
    return aside(this.book.refuse(this, this.#why(heard, wordings)), 'no');
  }

  // The book says something of its own, and the player's words stand over it.
  tell(said, asked) {
    const answer = this.#ask(asked);
    return answer && { page: this.#write({ said, asked, ...answer }) };
  }

  // Go to any page. The engine takes back one state after another until both ways are the
  // same, and from there the old words are said again, which lead to the same place.
  goTo(index) {
    const here = this.path(), there = this.path(index);
    const shared = there.filter((page, i) => page === here[i]).length;
    for (let i = shared; i < here.length; i++) this.#engine.rewind_state();
    for (const page of there.slice(shared)) this.#ask(this.pages[page].asked);
    this.at = index;
    return { turned: there.length - here.length, undone: shared < here.length ? this.pages[here[shared]].event : null, page: this.page };
  }

  // Enough to write the same book again.
  save() {
    return { pages: this.pages.slice(1).map(({ from, said, asked }) => [from, said, asked]), words: this.words.map(({ said, on, page }) => [said, on, page]), at: this.at };
  }
  load({ pages, words, at }) {
    for (const [from, said, asked] of pages) {
      if (!(from in this.pages)) return false;
      this.goTo(from);
      const answer = this.#ask(asked);
      if (!answer || NOTHING_HAPPENS.has(answer.type)) return false;
      this.#write({ said, asked, ...answer });
    }
    if (!(at in this.pages) || !words.every(([, on, page]) => on in this.pages && (page == null || page in this.pages))) return false;
    this.words = words.map(([said, on, page]) => ({ said, on, ...(page != null && { page }) }));
    this.goTo(at);
    return true;
  }

  #room(name = this.page.place) { return this.world.room_blueprints.find(room => room.name === name); }
  #narrative(id) { return this.world.narratives.find(narrative => narrative.id === id)?.text ?? ''; }

  // The same wish in the words the engine may know, best first.
  #wordings(heard) {
    const others = this.book.sayings.flatMap(([pattern, put]) => {
      const match = heard.match(pattern);
      if (!match) return [];
      const sentence = typeof put === 'function' ? put(this, ...match.slice(1)) : heard.replace(pattern, put);
      return [sentence].flat().filter(Boolean);
    });
    return [...new Set([...others, heard].map(text => this.#worded(text)))];
  }

  // "It" is what was last in hand, or last spoken of. A word you carry is asked for by its
  // whole name, because the engine knows its two sides as two things. And a few loose words,
  // like “last”, wear quotation marks, or the engine would not hear them at all.
  #worded(text) {
    if (this.world.items.some(({ name }) => text.includes(name))) return text;
    const [verb, ...rest] = text.split(' ');
    let line = rest.map(word => (/^(it|this|that)$/.test(word) ? this.#it() : /^(him|he|her|she)$/.test(word) ? 'sloth' : word)).join(' ').replace(/(^| )(?:the )?words? (?=\S)/, '$1');
    const held = this.page.bag.find(name => alone(head(name)).test(line));
    const quoted = this.page.here.find(name => name.startsWith('“') && alone(head(name)).test(line));
    const name = held ?? quoted;
    if (name && !line.includes(name)) line = line.replace(alone(head(name)), `$1${name}`);
    return `${verb} ${line}`.trim();
  }

  #it() {
    const { it, bag, here } = this.page;
    const same = name => it && head(name) === head(it);
    return head(bag.find(same) ?? here.find(same) ?? bag.at(-1) ?? here[0] ?? 'it');
  }

  // What a sentence is about, read as the engine reads it: the verb, a word from the pocket,
  // and who or what is there. That is the last word, not counting the small ones.
  #meant(sentence) {
    const { allowed_verbs, items, subjects } = this.world;
    const [first, ...words] = sentence.split(' ');
    const last = words.findLast(word => !this.#small.has(word));
    return {
      verb: allowed_verbs.find(({ names }) => names.includes(first)),
      item: items.find(({ name }) => named(sentence, name)),
      subject: subjects.find(({ name }) => name === last),
    };
  }

  // The events here that answer to a sentence, in the order the engine tries them.
  #events(sentence) {
    const { verb, item, subject } = this.#meant(sentence);
    return !verb || !(item || subject) ? [] : this.world.events.filter(event => event.location === this.#room().id
      && event.required_verb === verb.id && event.required_item === (item?.id ?? null) && event.required_subject === (subject?.id ?? null));
  }

  // Why the engine said no.
  #why(heard, wordings) {
    const { allowed_verbs, allowed_movements, subjects, items } = this.world;
    const words = heard.split(' '), way = this.#ways[words.at(-1)];
    if (way && (words.length === 1 || allowed_movements.movements.includes(words[0]))) return { kind: 'no way', way };
    const known = wordings.find(asked => allowed_verbs.some(({ names }) => names.includes(asked.split(' ')[0])));
    if (!known) return { kind: 'no verb', verb: words[0], heard };
    const [verb, ...rest] = known.split(' ');
    const said = rest.filter(word => !this.#small.has(word));
    if (!rest.length) return { kind: 'no object', verb };
    const names = [...subjects, ...items].map(({ name }) => head(name)).filter(name => rest.some(word => head(word) === name));
    if (!names.length) return said.length ? { kind: 'no such thing', verb, thing: said.at(-1) } : { kind: 'no object', verb };
    const absent = names.find(name => !this.sees(name) && !this.holds(name));
    return absent ? { kind: 'not here', verb, thing: absent } : { kind: 'no use', verb, thing: names.at(-1) };
  }

  #ask(sentence) {
    try {
      const { messageType: type, data } = this.#engine.parse(sentence);
      if (type === 'no_op') {   // nothing came of it, but the engine keeps a state for that, too
        this.#engine.rewind_state();
        return null;
      }
      return data?.message_parts ? { type, ...plain(data.message_parts) } : { type, text: String(data).trim() };
    } catch { return null; }
  }

  // One page: what was said, what came of it, and what is here now. The engine is asked for
  // the last part, with a look round and a look into the pocket, which are then taken back.
  #write({ said, asked, type, room_text = '', event_text = '' }) {
    const written = this.pages.findIndex(page => page.from === this.at && page.asked === asked && (page.said === said || !asked.startsWith('ask ')));
    if (written > 0) { this.at = written; return this.page; }   // said before, on this very page. But a question is only the same in the same words.

    const before = this.page;
    const event = type === 'event_success' ? this.#events(asked).find(({ name, narrative }) => !this.happened(name) && this.#narrative(narrative) === room_text) : null;
    const look = lines(this.#ask('look').text), pocket = lines(this.#ask('inventory').text).slice(1);
    this.#engine.rewind_state();
    this.#engine.rewind_state();
    const place = this.world.room_blueprints.find(({ description }) => description === look[0]);
    const { item, subject } = before ? this.#meant(asked) : {};
    const gained = event_text.match(/You now have an? (.+)/)?.[1];
    this.pages.push({
      from: this.at, said, asked,
      place: place.name,
      moved: before?.place !== place.name,
      event: event?.name ?? null,
      text: event ? room_text : '',
      placeText: this.#narrative(place.narrative),
      here: look.slice(1).filter(line => line.trim() !== 'Here you see:').map(thing),
      bag: pocket.map(thing),
      it: this.book.it[event?.name] ?? gained ?? item?.name ?? subject?.name,
    });
    if (before) this.words.push({ said, on: this.at, page: this.pages.length - 1 });
    this.at = this.pages.length - 1;
    return this.page;
  }
}

export { head };
