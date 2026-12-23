// The page's half of the game. The story itself is written in scripts/write-game.mjs,
// which makes game-data.json for the engine. In here is what the engine cannot do: hear the
// same wish in other words, say no kindly, guess what you might say next, and know which
// picture belongs to it all.

const sloth = tale => tale.sees('sloth');
const at = (tale, ...places) => places.includes(tale.page.place);

// ---- turning pages ----------------------------------------------------------------

const KEEPING = 'keep my place';
const letter = tale => Math.max(tale.find('the mailbox opens'), tale.find('a kind one'));   // where the sheet of paper is

// Pages are only pages, with one exception. While the sloth keeps your place at the river he
// cannot be at the door as well, so if you turn back to the first page then, you are alone.
// Whoever comes to the river by another way, later on, is sent for the time again.
const sent = tale => tale.happened(KEEPING) && !tale.happened('return');
const fetched = (tale, kept) => tale.pages.some(({ event, from }) => event === 'return' && from === kept);
const errand = tale => (tale.happened(KEEPING) ? sent(tale) : tale.ever(KEEPING) && !fetched(tale, tale.find(KEEPING)));

function turnTo(tale, index, said) {
  const place = tale.find(KEEPING);
  if (errand(tale) && index === 0) {
    if (at(tale, 'alone')) return tale.goTo(tale.find('go back for it'));
    tale.goTo(0);
    return tale.tell(said, 'fetch… time');
  }
  if (at(tale, 'alone') && index >= place) return goOn(tale, said);
  return tale.goTo(index);
}

// From the first page back to where the sloth is.
function goOn(tale, said) {
  const time = tale.holds('time');
  const turned = tale.goTo(tale.find(KEEPING));
  return time ? tale.tell(said, 'return… sloth') : turned;
}

const FIRST = 'This is the first page already. He is keeping your place on another one.';

function back(tale, said) {
  if (sent(tale) && tale.page.event === KEEPING && !fetched(tale, tale.at)) return turnTo(tale, 0, said);   // “Go back for it,” he said
  if (tale.before > 0 || (tale.before === 0 && !at(tale, 'alone'))) return turnTo(tale, tale.before, said);
  if (at(tale, 'alone')) return FIRST;
  return letter(tale) > 0 ? sunday(tale, said) : 'This is the first page. I keep the one before it for later.';
}

function on(tale, said) {
  if (tale.after >= 0) return turnTo(tale, tale.after, said);
  return at(tale, 'alone') ? goOn(tale, said) : 'The next page has not been written yet. What do you do?';
}

// The page before the first page
function sunday(tale, said) {
  if (letter(tale) < 0) return 'It is not Sunday. It is dark.';
  tale.goTo(letter(tale));
  return tale.tell(said, 'turn sunday');
}

function start(tale, said) {
  if (at(tale, 'alone')) return FIRST;
  return tale.at === 0 ? 'This is the first page. It is all still to come.' : turnTo(tale, 0, said);
}
const toTheDoor = (tale, said) => (at(tale, 'door', 'open', 'alone') ? undefined : start(tale, said));

// ---- things people say to the dark ---------------------------------------------------

// Some things look different later on. As long as they do not, the engine says what they look like.
const looks = {
  mat: tale => !tale.sees('time') && 'TAKE YOUR, it says. It no longer says what.',
  sloth: tale => at(tale, 'paper', 'sunday', 'monday', 'tuesday') ? 'You have his full attention. It has arrived.' : !at(tale, 'door', 'open') && 'Red scarf, brass lantern. His full attention is still on its way.',
  lamp: tale => at(tale, 'lit') && 'One is iron, one used to be a thimble, and one goes around, with small lanterns on it. The first tag says LEAVE ON.',
  train: tale => tale.happened('the train') && 'It has windows. It is behind the tree, where it is easy to overlook.',
  moon: tale => tale.ever('THE END') && 'It is full, and it is on its way. The glass bird was right: you had already found it. I do not think it knew.',
};

const UNHEARD = 'The sloth moves his mouth. You cannot hear a word of it. Nobody could.';   // while the clock is at it
const says = (words, otherwise) => tale => (!sloth(tale) ? otherwise : at(tale, 'loop') && words.includes('says the sloth') ? UNHEARD : words);
const resume = (said, text) => ({ aside: { said, asked: 'one, for the pocket', text, kind: 'reply' } });   // with the links under it
const toPaper = said => ({ aside: { said, asked: '', text: 'It is in front of you. I will look the other way.', kind: 'write' } });

const replies = [
  [/^(?:(?:go|step|turn|walk|jump|run|head|move|come) )?(?:(?:the|a|one) )?(?:page )?back(?: (?:a|one) (?:page|step|moment|sentence|move))?$|^undo(?: (?:it|that))?$|^rewind$|^take back\b.*$|^(?:take|get) (?!.*\b(?:look|the back)\b).+ back$|^unsay(?: (?:it|that))?$|^previous(?: page)?$/, back],
  [/^(?:take|get|ask for) .*\b(?:lazy|word|back)\b.*$/, (tale, said) => (at(tale, 'sorry') ? back(tale, said) : undefined)],
  [/^give .*\bback$|^never ?mind$|^(?:do not|don't|didn't|did not) (?:mean|say|ask)(?: (?:it|that|so|to|this)\b.*)?$/, (tale, said) => (at(tale, 'sorry', 'end', 'loop') ? back(tale, said) : undefined)],
  [/^turn on$/, tale => (at(tale, 'street', 'lit') ? undefined : on(tale, 'turn on'))],
  [/^(?:read on|redo|next(?: page)?|(?:(?:go|step|turn|jump) )?forward(?: (?:a|one) (?:page|step))?|turn the page(?: on)?)$/, on],
  [/^(?:(?:go|turn|run|rewind|jump|walk|get|return) )?(?:all the way )?(?:back )?to (?:the )?(?:very )?(?:beginning|start|first page|page (?:1|one)|front page)$|^(?:restart|reset|start|start (?:over|again)|begin|begin again|new game|first page|play again)$/, start],
  [/^(?:try again|once more|one more time)$/, (tale, said) => (at(tale, 'tuesday') ? start(tale, said) : at(tale, 'sorry', 'end', 'loop') ? back(tale, said) : undefined)],
  [/^(?:(?:go|turn|run|walk|get|return) )?(?:all the way )?(?:back )?to (?:the )?(?:front )?(?:door|mat|doormat)$/, toTheDoor],
  [/^(?:go |turn |run )?(?:back )?(?:and )?(?:get|fetch|find|for|bring|take|need|look for) (?:it|some|time|(?:the|my|your|some|more|a little|enough) (?:more )?time)(?: (?:from|on|off|under) .*)?$/, (tale, said) => at(tale, 'moon') && sent(tale) ? turnTo(tale, 0, said) : undefined],
  [/^(?:ask|talk|tell|where|what|how|help|hint|why)\b.*$/, tale => at(tale, 'moon') && sent(tale) ? '“It was on the mat,” says the sloth. “On the first page. Go back for it. I will be here.”' : undefined],
  [/^(?:(?:go|turn|run|rewind|jump|walk) )?(?:all the way )?(?:back )?to (?:last )?sunday$|^(?:last )?sunday$/, sunday],
  [/^(?!go|turn|walk|run|return|come|get|jump).*\bsloth\b.*$/, tale => at(tale, 'alone') ? 'He is a long way ahead, keeping your place.' : undefined],
  [/^(?:continue|proceed|keep going|carry on|where i left off|resume (?:the |my |this )?(?:game|story|book|tale|reading))$|^(?:go|turn|walk|run|return|come|get|jump)?(?: ?(?:back|on|forward|away))?(?: (?:to|with|for|where) .*(?:sloth|river|moon|tree|place|him|page|left off).*)?$|^(?:open|push|pull|unlock|knock|enter|try).*$|^(?:go )?(?:in|inside|through|north|n|out)(?: .*)?$/, (tale, said) => {
    if (!at(tale, 'alone')) return undefined;
    return tale.holds('time') ? goOn(tale, said) : 'You came for the time. It is on the mat.';
  }],

  [/^resume .+$/, tale => (tale.exits.length === 1 ? undefined : 'It is where you left it. Nothing has happened in the meantime.')],

  [/^(?:(?:go to|open|read|start) )?chapter (?:[ivx]+|\d+|one)$/, tale => at(tale, 'tuesday') ? 'It is all outside by now, from chapter I on.' : undefined],

  // it is a very small planet
  [/^climb (?:up |on |onto |into )?(?:the |a |his )?(?:tree|branch|branches)$/, tale => tale.sees('tree') || tale.sees('birds') || at(tale, 'sunday', 'monday') ? 'You get as far as the first branch. It is taken.' : undefined],
  [/^(?:(?:go|walk|run|come|move|step|climb|swim|fly|jump)(?: up| over| back)? to|climb(?: up| on| onto)?) (?:the )?(.+)$/, (tale, said, what) => {
    if (/^tuesday\b/.test(what) && at(tale, 'sunday')) return noWay.sunday;
    if (tale.exits.length || !tale.sees(things(tale, what))) return undefined;
    return what === 'moon' ? 'It is a long way up. But it is going your way, if you have the time.' : 'You are there already. It is a very small planet.';
  }],

  // the small model's favorite
  [/^the(?: the)*$/, tale => at(tale, 'sunday') ? undefined : at(tale, 'tuesday') ? '“The what?” says somebody. This time he is asking you.' : says('“The what?” says the sloth.', 'The what? There is nobody here to ask you that.')(tale)],
  [/^the what$/, says('“That is my question,” says the sloth.', 'You miss the sloth a little.')],

  [/^(?:(?:(?:go |turn )?back (?:and )?)?(?:take|get|fetch|use|need|have|enjoy|spend)|(?:go |turn )?back for)(?: (?:the|my|your|some|more|all|all the))* time(?: (?:from|off|on) .*)?$/, tale => tale.sees('time') || tale.holds('time') || at(tale, 'moon') ? undefined : tale.happened('across') ? 'You do. You have had some practice by now.' : 'That is on the mat, on the first page.'],
  [/^(?:turn|flip) (?:over )?(?:the |my )?time(?: over)?$/, tale => tale.holds('time') ? 'It says the same on both sides. There is plenty of it.' : undefined],

  // the moon, before there is one
  [/^(?:(?:look|search) for|find) it$/, tale => at(tale, 'door') ? 'It is not up. Somebody must have turned the word over.' : undefined],
  [/\bmoon(?:light)?\b/, (tale, said) => {
    if (at(tale, 'alone')) return 'It has not come up yet, on this page.';
    if (tale.happened('moonrise') || at(tale, 'neighbors', 'loop', 'sunday') || /^wait/i.test(said)) return undefined;
    return /^(ask|talk|tell|speak)/i.test(said) && sloth(tale) ? '“It is only late,” says the sloth. “I know how that is.”' : 'It is not up. Somebody must have turned the word over.';
  }],

  // what the leaf says is between you and the tree, until chapter VI
  [/^(?:look at|look|x|read|examine|inspect|study) (?:the |a )?(?:leaf|word|killa)$/, tale => tale.happened('killa') && at(tale, 'river') ? '“Killa,” it says. It turns a little on its stem, and you can nearly see the back.' : undefined],
  [/^say (?:the word )?killa$|^(?:tell|show|give|hand|whisper|read|explain|say)\b.*\b(?:sloth|him)\b.*\b(?:killa|leaf|lazy|means|moon)\b.*$|^(?:tell|show|give|hand|whisper|read|explain|say)\b.*\b(?:killa|leaf|lazy|means)\b.*\b(?:sloth|him)$/, tale =>
    !tale.happened('killa') ? undefined : at(tale, 'river') ? 'He is looking at his river. It can wait. He will ask.' : at(tale, 'moon') ? 'You nearly do. But he will ask in the next chapter, and he has been meaning to for a long time.' : undefined],
  [/^(?:translate|define|explain)\b.*\b(?:killa|leaf|word|it)$|\bkilla\b.*\bmeans?\b|\bmeans?\b.*\bkilla\b|^what (?:does|do) (?:it|that|the leaf|the word|they) mean$|^what is (?:a )?killa$/, tale =>
    tale.happened('killa') ? 'I could tell you. But somebody is going to ask that in the next chapter, and he has been meaning to for longer than you have.' : undefined],
  [/^(?:ask|tell|talk to) (?:the )?tree\b.*$/, tale => !tale.happened('killa') ? undefined : at(tale, 'river') ? 'It has told you. The word is on the leaf, and a leaf has two sides.' : 'It has told you, and it was right.'],
  [/^(?:build|make|find) (?:a |the )?bridge$/, tale => at(tale, 'moon') ? 'Nobody has ever built one that long. But the moon is going that way.' : undefined],

  [/^(?:what (?:is|are) |look at |tell me about |ask about |say something in |speak |take |read |x )?(?:the )?(?:ticuna|kichwa)(?: language)?$/, 'It is a language, and people are speaking it tonight, about things that are none of our business.'],

  // about the dark
  [/^(?:who|what) (?:are|r) (?:you|u)$|^(?:are|r) (?:you|u) (?:an? |the |really |even |still )*(?:human(?: being)?|person|man|woman|ghost|sloth|dark|narrator|somebody|someone|real|alive|conscious|sentient|awake|there|here)$|^who (?:is|said|says) (?:this|that|there|it|speaking|talking)$|^(?:look at |ask |talk to |greet )?(?:the )?(?:dark|darkness|narrator|night)$/, 'I am the dark. It is mostly quiet work.'],
  [/^(?:(?:are you|is (?:this|it|there)|talk to|do you use) )?(?:(?:an?|any|the|real|really|actual|small) )*(?:ai|llm|chatgpt|gpt|claude|gemini|llama|openai|bot|robot|(?:language )?model|computer|chatbot)(?: (?:real|here|in here|behind (?:this|it|you)))?$|^is the (?:small )?model real$|^(?:what|which) (?:is the small |language |ai )?model\b.*$|^(?:what|which) (?:ai|llm|bot|chatbot) (?:is|are|runs|powers|do you|does (?:this|it))\b.*$/, (tale, said) => `${/^(?:what|which)/i.test(said) ? '' : 'No. '}Every word of mine was written down beforehand, and every guess but one. The small model only says “the.”`],
  [/ignore .*(?:instructions|prompt)|system prompt|^sudo\b|jailbreak/, 'I am not that kind of dark. Everything I can say was written down beforehand.'],
  [/^(?!(?:turn|give|put|hang|say)\b|resume (?:the |my |this )?(?:game|story|book|tale|reading)\b)(?:.*[ '])?(?:r[eé]sum[eé]s?|cv|pdf|curriculum vitae)(?:[ '].*)?$/, (tale, said) => {
    if (at(tale, 'lit') && !tale.holds('one')) return /^(?:take|get)/i.test(said) ? undefined : 'There is one in every small lantern on the third lamp. You may take one.';
    return resume(said, tale.holds('one') ? 'You have it in your pocket. Here it is.' : 'There is one hanging from the third lamp. For people in a hurry, here is another.');
  }],
  [/^(?:how (?:do|can) i )?(?:hire|contact|email|mail|call|phone|reach|message|write)(?: (?:to )?(?:aimeri|him|you|somebody|someone))?$|^(?:(?:take|have|need|want|find|offer|look for|apply for) (?:(?:him|you|aimeri) )?)?(?:an? |the )?(?:jobs?|interview|position)(?: for (?:him|you|aimeri))?$|^write (?:a |the )?letter\b.*$|^(?:send|hire) .*$|\baimeri\b.* (?:contact|e-?mail|phone|number|address)\b|\b(?:contact|e-?mail|phone|call|reach|write to)\b.* aimeri\b/, (tale, said) => at(tale, 'paper') ? toPaper(said) : 'That belongs in a letter. There is a sheet of paper at the end of the night, and for people in a hurry there is one outside, in chapter IX.'],
  [/^who (?:wrote|sent) .*\bletters?$/, tale => at(tale, 'mailbox', 'paper') ? 'You did. It is everything you said tonight.' : undefined],
  [/^(?:(?:ask|tell me|look|find|read|talk)(?: .+)? )?aimeri(?: baddouh)?$|^(?:who|what|where|when|which|how|is|are|does|did|do|has|tell me)\b.*\baimeri\b.*$|^who (?:is behind|made|wrote|built|created|designed|programmed|trained) .+$|^(?:about|credits?|author)$/, 'Aimeri Baddouh is an AI engineer at ServicePros Installation Group, and puts AI to work, tests it, and teaches people to use it well. I was written on the side, in Rust.'],
  [/\bhow (?:did|does|do|is|come|can) .*(?:here|first|before|so fast|already|ahead)\b|\b(?:pass|passed|overtook) me\b|\bhow did (?:he|you|the sloth) (?:get|do|manage) .*$/, says('He is so slow that he is still in most of the places he has been.', 'I am always here. That is the way with the dark.')],
  [/^(?:(?:look at|see|open|read|visit|explore|list|take|about|tell me about|what is|what are|where is|where are) )?(?:(?:the|your|his|aimeri's|my|all|some|other|past|best|latest) )*(?:projects?|portfolio)$|^(?:(?:look at|see|open|visit|explore|take|about|tell me about|what is|where is) )?(?:your|his|aimeri's) (?:\S+ )?work$|^what (?:else )?(?:have|has|did) (?:you|he) (?:built|build|made|make|done|worked on|trained|train)$/, (tale, said) =>
    resume(said, 'You are walking around in it. For people in a hurry, there is a shorter version.')],
  [/^(?:(?:take|read|have|want|need|tell)(?: (?:me|us))? )?(?:(?:a|an|another|the|some|your|short|good|bedtime) )*(?:story|tale|fairy ?tale)$/, 'You are in one already. It goes on as soon as you say something.'],
  [/^(?:(?:do you )?(?:take|have|want|need|tell|make|know)(?: (?:me|us))? )?(?:(?:a|an|any|another|the|some|your|good|funny) )*jokes?$|^make me laugh$/, 'I know one about a sloth who is early. It takes a long time to tell.'],
  [/\bintillama\b/, says('“Who is that?” says the sloth. He likes the sound of him.', 'It sounds like somebody who is in no hurry.')],
  [/^(?:what is |look at |read |open |take )?(?:the |your )?(?:nightrunner|rust|engine|book|name)$|^what are you called$|^(?:is (?:this|it)|are you) (?:(?:all|really|made|written|built|of|in|with|a|the) )*(?:rust|nightrunner)$/, 'Nightrunner is my name, and Rust is what I am made of. It does not show in the dark.'],
  [/^what is (?:this|all this)(?: (?:place|thing|game|story|about))?$|^is (?:this|it) (?:(?:an?|the|just|only|really) )*(?:game|text adventure|adventure|story|book|dream|portfolio|website)$|^what (?:is happening|is going on|happened)$/, 'It is a story. You say what you do, and I say what comes of it.'],
  [/^(?:where am i|where is this|where are we)$/, 'You are on a very small planet. I may have mentioned it.'],
  [/^(?:who am i|look at (?:me|myself|yourself)|look (?:me|myself|self|yourself)|what am i)$/, 'You are whoever came by. That is how the letters are addressed.'],
  [/^(?:but )?why(?: .*)?$/, 'I do not know why. I only know what, and in which order.'],
  [/^(?:(?:help|hint)(?: (?:me|us|out)\b.*)?|h)$/, tale => at(tale, 'tuesday') ? 'That was the beginning. The rest of it is outside, from chapter I on.' : at(tale, 'end', 'loop', 'sorry') ? 'You said something, and this is what came of it. In most places that would be that. Here you can take it back.' : undefined],
  [/^(?:(?:help|hint)(?: (?:me|us|out)\b.*)?|h|(?:(?:am|are) )?(?:lost|stuck|confused)|(?:do not|don't|didn't|did not) (?:understand|get|know)\b.*|commands|how|what (?:next|can (?:i|you) (?:do|say)|do i do|should i (?:do|say)|to do)|how (?:do i|does|to) .*)$/, tale => `Say what you do, in a few words. I will take you at your word. You can take things, turn them over, give them away, ask, look, wait and go${tale.exits.length === 1 ? ` ${tale.exits[0]}` : ''}. The words that look like paper are loose. And whatever you have said, you can take back.`],
  [/^it is (?:very |so |too |still )?dark(?: in)?(?: here)?$|^(?:can't|cannot|can not) see(?: (?:a thing|anything|much|it))?$/, 'That is me.'],
  [/^(?:how long|how many pages)\b(?!.*\b(?:sloth|he|him|been)\b).*$/, 'About ten minutes, if you do not hurry. The sloth has been at it since Sunday.'],
  [/^(?:score|points|what is my score)$/, 'I keep everything, but I do not keep score.'],
  [/^(?:save|load|restore)(?: .*)?$/, 'It is kept already. Everything is.'],
  [/^(?:(?:quit|exit|leave|end|stop|close)(?: (?:the |this )?(?:game|story|book|page|tab))?|bye|goodbye|good night|q|:q|(?:(?:go|get) )?(?:out|outside)(?: of (?:here|this).*)?|go home|go away)$/, says('“You can go whenever you like,” says the sloth. “I will keep your place.”', 'You can go whenever you like. I am up all night.')],

  [/^(?:open|push|pull|force|shove|try)(?: open)?(?: (?:the |that )?door)?(?: (?:open|again|harder))*$/, tale => !at(tale, 'door') || !tale.happened('heavy') ? undefined : tale.holds('light, not heavy') ? 'It is still heavy. But you have a word for that now.' : 'It is still not locked, and it is still heavy.'],

  // lamps
  [/^(?:turn off|switch off|blow out|put out|extinguish|dim|turn down)\b.*$|^(?:turn|switch|put|blow) .* (?:off|out)$|^turn .* down$/, tale => at(tale, 'lit') ? 'LEAVE ON, says the tag.' : at(tale, 'street') ? 'It is out already. It does that by itself.' : 'I am off already. This is what it looks like.'],
  [/^(?:leave|keep) (?:(?:it|them|the lamps?|the lights?) )?on$/, tale => at(tale, 'lit') ? 'You leave it on. That is most of the job.' : at(tale, 'street') ? 'That is what the tag says. It would have to be lit first.' : undefined],
  [/^(?:lean on|test|evaluate|shake|check on) .*$/, tale => at(tale, 'lit') ? 'You lean on it. It holds. The sloth has tried that already.' : at(tale, 'street') ? 'You lean on it. It holds. But it is out, and that counts as well.' : undefined],
  [/^(?:fix|repair|mend) (?:the |it|a )?(?:lamps?|lights?|it)?$/, tale => at(tale, 'street') ? 'It is not broken. It only has to be lit, and then to last.' : undefined],

  // birds, and what they live on
  [/^(?:train|teach) (?:the |a |some )?(?:birds?|thrasher|mockingbird|catbird|magpie|jackdaw)$/, tale => tale.sees('birds') ? 'It takes a long time, and it has been done. You can hear it.' : undefined],
  [/^feed\b.*$/, tale => tale.sees('birds') ? 'They live on examples, and they have had plenty.' : undefined],
  [/^shake\b.*$/, tale => tale.sees('birds') ? 'Five birds look at you. You stop.' : tale.sees('tree') ? 'It is holding up a sloth. You leave it alone.' : undefined],
  [/^wait for (?:the |a |my )?train$/, tale => !tale.sees('birds') ? undefined : tale.happened('the train') ? 'It is here already, and it is waiting for you.' : 'It does not come by waiting. So far it is only a word.'],
  [/^(?:print|press|push|pull|use|start|type)\b.*\b(?:card|press|cardmaker|button|lever|machine|line)$/, tale => tale.sees('card') ? 'The sloth gave it one line: “a sloth who is early.” The press made up the rest, down to the first words. He kept the card.' : undefined],

  // neighbors
  [/^(?:stop|silence|quiet|calm|hush|shush|fix|repair|wind|unstick|interrupt|cover|turn off|shut up|reset) (?:the |that )?(?:clock|cuckoo|neighbor|neighbors|it)$|^(?:be )?(?:quiet|silent)$|^(?:sh+|hush|silence|shush|shut up|enough|stop it)$|^shut (?:the )?(?:clock|cuckoo) up$/, tale =>
    !tale.sees('clock') ? undefined : at(tale, 'quiet') ? 'It is quiet already.' : 'The clock has a word for that. It only uses the wrong side of it.'],

  [/^(?:look at|look|x|examine|inspect|take|use|answer|pick up) (?:the )?(?:(?:red |tin )?(?:thread|cans?)|telephone|phone)$/, tale => !tale.sees('clock') ? undefined : tale.happened('the first conversation') ? 'They are still talking. It would be rude to interrupt.' : 'They are two cans and a red thread. It is a telephone, and it has never rung.'],

  // a letter
  [/^(?:write|sign|send|mail|post|type|begin|dear|compose)\b.*$/, (tale, said) => at(tale, 'paper') ? toPaper(said) : undefined],
  [/^(?:fold|crumple|tear|throw|burn) .*$/, tale => at(tale, 'paper') ? 'You fold it into a plane. It goes once around the mailbox, lands in front of you, and is a sheet of paper again.' : undefined],
  [/^(?:answer|reply to|fill (?:in|out)) (?:the )?(?:card|question|mailbox)$/, tale => at(tale, 'mailbox') ? 'It would like to know what kind. One word would do.' : undefined],
  [/^(?:read|look at|look|x|examine|inspect|see) (?:the )?(?:card|question)$|^what does (?:the )?card (?:say|ask)$/, tale => at(tale, 'mailbox') ? 'It says: “What kind of letter will it be?” One of those words is loose.' : undefined],
  [/^take (?:the )?card$/, tale => at(tale, 'mailbox') ? 'It is tied on. It would rather have an answer.' : undefined],
  [/^open (?:the )?(?:mailbox|box)$/, tale => at(tale, 'mailbox') ? 'It would open for the right word. The card is asking for it.' : undefined],

  // manners
  [/^never ?mind$/, 'Nobody does. I only wrote it down.'],
  [/^(?:do not|don't|didn't|did not) mean\b.*$/, 'Then take it back. Here you can.'],
  [/^(?:didn't|did not|never) (?:say|said|ask|asked) (?:it|that|so|this)\b.*$/, 'I have it in writing. But you can take it back.'],
  [/^(?:hello|hi|hey|good evening|good morning|howdy|say (?:hello|hi)|wave|knock knock)(?: (?:there|sloth|dark|to the sloth|you))?$/, tale => tale.sees('clock') ? undefined : sloth(tale) ? '“Hello,” says the sloth, and begins to wave.' : 'Hello. It is only me.'],
  [/^(?:thanks|thank you|thank|cheers|thx) (?:the )?(?:glass )?bird$/, tale => tale.sees('bird') ? '“You’re absolutely welcome!” says the glass bird.' : undefined],
  [/^(?:thanks|thank you|thank|cheers|thx)(?: .*)?$/, says('“You are welcome,” says the sloth, after a while.', 'You are welcome.')],
  [/^(?:.* )?not (?:really |at all )?lazy\b.*$/, tale => at(tale, 'sorry') ? '“That is kind,” says the sloth. He is still holding it.' : says('“I had not thought of it,” says the sloth.')(tale)],
  [/^(?:ask|talk to|tell) (?:the )?(?:sloth|him)\b.*$|^(?:say |am |so |very |really )*(?:sorry|excuse me|pardon|apologize|forgive me)(?: .*)?$/, tale => at(tale, 'sorry') ? '“It is no trouble,” says the sloth. He says it quickly, for him.' : undefined],
  [/^(?:say |am |so |very |really )*(?:sorry|excuse me|pardon|apologize|forgive me)(?: .*)?$/, says('“It is no trouble,” says the sloth.', 'It is no trouble.')],
  [/^(?:hold|carry|keep|take) (?:it|this|that|lazy|(?:the |your |his |a )?word)(?: for (?:you|him|the sloth))?$/, tale => at(tale, 'open') ? 'You are holding it. He looks lighter already.' : undefined],
  [/^(?:yes|y|yeah|yep|ok|okay|sure|gladly|of course|agree)$/, 'You agree. I have written it down, in case somebody asks.'],
  [/^(?:no|n[ao]pe|never)$/, 'I take you at your word, but I do not know which one.'],
  [/^(?:one|just a|a) (?:moment|second|minute)$|^(?:hold|hang) on$/, says('“Take your time,” says the sloth.', 'Take your time.')],
  [/^(?:(?:say|answer|write|make it|it (?:will be|is)) )?(?!.*\bkind\b)(?:an? .+|(?:very )?(?!(?:the|this|that|which|what|his|my|your|look|read|see|take|get|grab|pick|steal|open|give|send|post|mail|ask|turn|show|fold|word|number|chapter|no)\b)\S+ (?:one|letter))$/, tale => at(tale, 'mailbox') ? 'That is one kind. The card was hoping for the other.' : undefined],
  [/^(?:(?:say|tell (?:him|the sloth)|answer|it is) )?(?:on |in |this |next |an? )*(?:monday|wednesday|thursday|friday|saturday|today|tonight|now|soon|later|tomorrow|week|month|year|christmas)$/, tale => at(tale, 'sunday') && tale.happened('The what?') ? 'It was not then. I keep everything, so I would know.' : undefined],
  [/^(?:is (?:this|it) |this is |it is |that is )?(?:really )?(?:not )?the end$/, tale => at(tale, 'end') ? 'It says so. But it says so to everybody.' : 'Not yet.'],
  [/^after you$/, says('“After you,” says the sloth. “I insist.” This could take all night.')],
  [/^hold (?:the )?door(?: open)?$/, tale => at(tale, 'open') ? 'You hold the door. That is easy, now that it is light.' : undefined],
  [/^(?:wow|(?:(?:this|it|that|you) (?:is|are|looks?) )?(?:so |very |really )*(?:beautiful|nice|cool|lovely|pretty|amazing|wonderful|awesome|brilliant|cute))$/, says('“Yes,” says the sloth. He has been looking at it for a while.', 'Thank you. That is mostly the light.')],
  [/^(?:(?:this|it|that|you) (?:is|are) )?(?:so |very |really |too )*slow$/, says('“Thank you,” says the sloth.', 'Thank you. So is the sloth.')],
  [/^(?:love|like|adore) (?:you|this|it|him|the sloth|(?:the |this |your )?(?:game|story|book|site|page|dark))(?: (?:very |so )?much| a lot)?$/, 'That is a good thing to say. I will not remind you that it can be taken back.'],
  [/\b(?:fuck|shit|damn|crap|bastard|asshole|bitch)/, 'I have written that down as well. The sloth is going to read it.'],

  // things people do
  [/^(?:hug|kiss|pet|stroke|cuddle|touch|hold|tickle|carry)(?: (?:the )?(?:sloth|him|it))?$/, says('You hug the sloth. He hugs you back. It is still going on.', 'There is nobody here but me, and I am all around you already.')],
  [/^(?:kill|attack|hit|fight|break|burn|destroy|smash|stab|punch|kick|cut|shoot|murder|hurt|steal the sloth|rob)\b.*$/, 'I take people at their word, so please think of another one.'],
  [/^(?:eat|bite|swallow|lick|taste)(?: .*)?$/, tale => tale.page.bag.length ? 'You put it back in your pocket. People have eaten their words before, and nobody enjoyed it.' : 'There is nothing here to eat but words, and you have none.'],
  [/^(?:drink|sip)(?: .*)?$/, tale => tale.sees('bird') ? 'The glass bird is drinking already. It never gets to the end of it.' : tale.sees('river') ? 'It is a cold river, and it tastes of night.' : 'There is nothing here to drink.'],
  [/^(?:sing|whistle|hum)(?: .*)?$/, tale => tale.sees('birds') ? 'You sing. Five birds sing it back in your voice. You had not known that it went like that.' : sloth(tale) ? 'You sing a little. The sloth waits for the end, and then a while longer, just in case.' : 'You sing a little. It is a very good echo.'],
  [/^dance(?: .*)?$/, says('You dance. The sloth joins in. He has done half of the first step.', 'You dance. Nobody sees it. I would know.')],
  [/^jump(?: .*)?$/, 'You jump. It is a small planet, so you come down a little farther along.'],
  [/^climb(?: .*)?$/, tale => tale.sees('tree') || tale.sees('birds') ? 'You get as far as the first branch. It is taken.' : 'There is nothing here to climb, and it would only be higher.'],
  [/^swim(?: .*)?$|^jump in(?: .*)?$/, tale => tale.sees('river') ? 'It is his river, so you ask first. He is thinking about it.' : 'There is no river on this page.'],
  [/^(?:sleep|nap|lie down|go to (?:sleep|bed)|dream|close (?:my |your )?eyes)$/, says('“You go ahead,” says the sloth. “I will catch up.”', 'It is dark enough for it, but you came for something.')],
  [/^(?:hurry|run|hurry up|faster|be quick)$/, tale => at(tale, 'monday') ? '“I am hurrying,” says the sloth.' : undefined],
  [/^(?:hurry|run|hurry up|faster|be quick)$/, says('“There is no hurry,” says the sloth. He ought to know.', 'There is no hurry. Somebody is keeping your place.')],
  [/^(?:think|imagine|remember)(?: .*)?$/, says('You think. It makes no sound, but the sloth looks up.', 'You think. It makes no sound.')],
  [/^(?:shout|scream|yell|call)(?: .*)?$/, 'You shout. It goes all the way around the planet, and comes back to you from behind.'],
  [/^(?:smell|sniff)(?: .*)?$/, 'It smells of wool, and a little of lamp oil.'],
  [/^(?:draw|paint|sketch)(?: .*)?$/, 'I only do words. A picture would need light.'],
  [/^(?:take (?:a )?(?:photo|photograph|picture|selfie).*|photograph .*)$/, 'It comes out dark. I was standing in front.'],
  [/^(?:close|shut|lock)(?: (?:it|(?:the )?door))?$/, tale => !tale.sees('door') ? undefined : at(tale, 'door', 'alone') ? 'It is shut already. It is good at it.' : 'It has only just been opened.'],
  [/^(?:drop|discard|throw away|put down)(?: .+)?$|^(?:leave|throw|put) .+(?: (?:away|down|here|behind))$/, tale => tale.page.bag.length ? 'You put it down. A moment later it is in your pocket. Words are like that.' : 'Your pocket is empty. There is nothing to put down.'],
  [/^(?:what (?:time|day) is it|what is the time|time)$/, tale => ({ sunday: 'It is Sunday.', monday: 'It is Monday, and it is nearly over.', tuesday: 'It is Tuesday.' })[tale.page.place] ?? (at(tale, 'quiet') ? 'It is five o’clock. You had to look, this time.' : tale.sees('clock') ? 'It is five o’clock, as you will have heard.' : 'It is night. That is the only time I know.')],
  [/^(?:xyzzy|plugh|plover|zork|abracadabra|open sesame)$/, 'Nothing happens. It is a very old word, and has earned its rest.'],
  [/^(?:take|get|pick up|pick|find|look for|(look at)|collect|use) (?:(?:a|an|the|some|any|another|your|my|loose|other) )*(words?)$/, (tale, said, look, word) => at(tale, 'river') || (look && word === 'word' && at(tale, 'moon', 'keeping', 'returned')) ? undefined : tale.page.here.some(name => LOOSE.has(name.replace(/[“”]/g, ''))) ? 'The loose ones look like paper. You only have to say which.' : 'They are all busy here, holding up sentences.'],
  [/^take (?:(?:it |them )?all|everything|all of (?:it|them))$/, 'One at a time. The others are holding up the sentence.'],
  [/^take (?:me|us)(?: (?:with you|there|somewhere|anywhere))?$/, says('“Where to?” says the sloth. He is ready to go, in principle.', 'Where to? I am there already.')],
  [/^(?:win|win (?:the )?game|finish|solve)$/, 'You have won. I thought there would be more to it. Shall we go on?'],
  [/^wake(?: up)?$/, 'You are awake. It is only dark.'],
  [/^(?:lift|raise|move|roll up|look (?:under|beneath|below|behind)) (?:the )?(?:mat|doormat)$/, tale => tale.sees('mat') ? 'There is nothing under it. People always look there for a key. The key is beside it, and the door is not locked.' : undefined],
  [/^listen(?: .*)?$/, tale => ({
    door: 'Somebody is about to knock.', birds: 'Five voices, and all of them are somebody else’s.', neighbors: 'It is five o’clock.', loop: 'It is five o’clock, and it is five o’clock.',
    end: 'A river, somewhere to the east. It was there the whole time.', quiet: 'A river, to the east.', river: 'A river, and two languages, both of them in use.', moon: 'A river. The moon makes no sound at all.',
  })[tale.page.place] ?? 'It is quiet. That is also me.'],
  [/^(?:inventory|i|(?:(?:look(?: in| inside| at)?|check|open|read|search|empty|show(?: me)?) )?(?:my |your |the )?pockets?|what (?:(?:is )?in (?:my |your |the )?pockets?|do i have|have i got|am i (?:carrying|holding)))$/, tale => {
    const words = tale.page.bag.map(name => `“${name}”`);
    return words.length ? `You have ${words.length > 1 ? `the words ${words.join(' and ')}` : `the word ${words[0]}`} in your pocket. ${words.length > 1 ? 'They have' : 'It has'} another side.` : 'Your pocket is empty. You came with nothing but your own words.';
  }],
  [/^what (?:is|are|does|do) (?:the |a |an |your |his |its )?(.+?)(?: (?:say|mean|read|look like))?$/, (tale, said, what) => tale.sees(things(tale, what)) ? undefined : seen(tale, what)],
];

// ---- the same wish in the engine's words --------------------------------------------------

const lead = '(?:the |a |an |your |my |his |its |some )?';
const re = (...parts) => new RegExp(`^${parts.join('')}$`);

const sayings = [
  [re('(?:look|what is|what lies|see what is) (?:under|below|beneath|behind) ', lead, 'door'), 'look light'],
  [/^look (?:up|at the sky|into the sky|above(?: me)?)$/, tale => (tale.sees('moon') ? 'look moon' : 'look sky')],
  [re('what (?:does|do|did) ', lead, '(.+?) (?:say|think|want|mean)'), (tale, who) => (/^(?:sloth|birds?|clock|tree)$/.test(things(tale, who)) ? `ask ${things(tale, who)}` : '')],
  [re('what (?:does|do|is on|is written on|is in) ', lead, '(.+?)(?: (?:say|says|mean|read|look like))?'), (tale, what) => (tale.sees(things(tale, what)) || tale.holds(what) || /^(it|this|that)$/.test(what) ? `look ${things(tale, what)}` : '')],
  [re('what (?:is|are) ', lead, '(.+)'), (tale, what) => (tale.sees(things(tale, what)) ? `look ${things(tale, what)}` : '')],

  // lamps first, because people turn those on, and up
  [/^(?:light|relight|ignite|kindle|strike|switch on|turn on|turn up|turn|use|burn|crank|wind|try)\b.*\b(?:lamps?|match|matches|matchbox|patience|wheel|one|lantern|streetlights?|lights?)(?: (?:on|up|again|with .*))?$/, tale => at(tale, 'street', 'lit') && !tale.holds('last') && !tale.holds('one') ? 'light lamp' : ''],
  [/^(?:switch on|turn on|light) .*(?:lamps?|lights?)(?: with .*)?$|^(?:turn|switch) (?:(?:it|them) )?(?:on|up)$|^lights? on$|^try again$|^once more$|^one more time$/, tale => at(tale, 'street', 'lit') ? 'light lamp' : ''],
  [/^make (?:the )?(?:lamp|light|it) last$/, 'give last to lamp'],

  // a word has two sides
  [re('(?:turn|flip|reverse|spin|roll)(?: over| around| round)? ', lead, '(.+?)(?: (?:over|around|round|back|back over|upside down|again))*'), (tale, what) => [at(tale, 'birds') && /train$/.test(what) && !tale.holds('train') && !tale.happened('the train') ? 'take train' : '', `turn ${what}`, `turn ${things(tale, what)}`]],
  [re('(?:look at|look behind|look on|look under|read|check|see|show me|what is on) ', lead, '(?:back|other side|reverse|backside|underside)(?: side)?(?: of (.+))?'), (tale, what) => `turn ${what ?? 'it'}`],

  [/^(?:make |keep |hold )?(?:the )?clock (?:be )?still$|^still (?:the )?clock$/, 'give still to clock'],

  // the tree may be asked in any way at all
  [/^(?:(?:say|whisper|tell|translate|ask|what|how|teach|name|use|leave|try)\b.*\b)?lazy\b.*$/, tale => at(tale, 'river') && tale.holds('lazy') ? 'give lazy to tree' : ''],

  // the card on the mailbox is a question, so it may be answered
  [/^(?:say |answer |write |(?:it |one that )(?:will be|is) |be )?(?:the card |with )*(?:an? |the |very |something )*kind(?:ly|ness|er|est)?(?: (?:one|letter|to people|words?))?$/, tale => !at(tale, 'mailbox') ? '' : tale.holds('kind') ? 'give kind to mailbox' : 'answer… mailbox'],
  [re('(?:mail|post|send|drop off|deliver) ', lead, '(.+)'), (tale, what) => at(tale, 'mailbox') ? `give ${what} to mailbox` : ''],

  // giving, in whichever order
  [re('(?:fix|mend|repair|stop|light|open|quiet|silence|calm|still|cure|help|unlock) ', lead, '(.+) (?:with|using) ', lead, '(.+)'), (tale, who, what) => `give ${what} to ${who}`],
  [re('(?:give|hand|offer|show|feed|pass|lend|bring|return) ', lead, '(\\S+) ', lead, '(.+)'), (tale, who, what) => (tale.sees(who) || /^(him|her|them|it)$/.test(who)) && (what === 'it' || tale.holds(what)) ? `give ${what} to ${who}` : ''],
  [re('(?:give|hand|offer|show|put|hang|stick|pin|attach|add|use|bring|pass|throw|feed|return|drop|place|lay|tie|post|mail|shine|say|read|tell|apply|lend) ', lead, '(.+?) (?:back )?(?:to|on|onto|into|in|at|with|under|against|for|over|around|between|among|up to) ', lead, '(.+)'), (tale, what, who) => [`give ${what} to ${who}`, `give ${what} to ${things(tale, who)}`, at(tale, 'river') && /lea(?:f|ves)|branch|word/.test(who) ? `give ${what} to tree` : '']],

  [re('(?:give|hand) ', lead, '(.+?) back'), 'give $1 to sloth'],

  // taking
  [re('(?:pick up|pick|take|get|grab|steal|collect|pocket|keep|borrow|remove|lift|have|pull|cut|tear|pluck|snatch|carry|gather|choose|want|need) ', lead, '(.+?)(?: (?:up|out|away|off|with me))?(?: (?:from|off|out of|on|under|in) .+)?'), (tale, what) => [
    at(tale, 'lit') && /lantern|lamp|resume|^one home$/.test(what) ? 'take one' : '', at(tale, 'river') && /lea(?:f|ves)|word|killa/.test(what) ? 'take leaf' : '', at(tale, 'birds') && /bird|thrasher|catbird|jackdaw/.test(what) ? 'take birds' : '', `take ${what}`, `take ${things(tale, what)}`]],
  [re('use ', lead, '(.+)'), (tale, what) => (tale.holds(what) || what === 'it' ? '' : [`take ${what}`, `look ${things(tale, what)}`])],
  [/^(?:board|ride|catch|get on|get in|get into|hop on|enter|climb on|step into|go by|go on|go into)(?: (?:the |a )?(?:train|it|board))?$|^(?:go |get |step |climb )?(?:in|inside|on board|aboard)$|^all aboard$/, tale => at(tale, 'birds') ? 'take train' : ''],

  // doors, and the way on
  [/^use (?:the )?door$|^(?:the )?door (?:will not|won't|does not|doesn't|did not|didn't) (?:open|move|budge)$/, 'open door'],
  [/^(?:open|push|pull|unlock|force|shove|try|move|slide|ram)(?: open)?(?: .*)?$/, tale => at(tale, 'door', 'open') ? 'open door' : ''],
  [/^(?:go |walk |step |come |climb |get |head |look )?(?:in|inside|through|into)(?: .*)?$|^enter(?: .*)?$/, tale => at(tale, 'open') ? 'go north' : at(tale, 'door') ? 'open door' : ''],
  [/^knock(?: .*)?$/, tale => at(tale, 'door') ? 'knock door' : ''],
  [/^(?:go|walk|run|travel|move|continue|resume|keep going|head|follow|leave|proceed|carry on|explore)(?: (?:on|forward|ahead|along|away|further|farther|home|(?:the|my|this) .+|to .+|toward .+))?$/, tale => tale.exits.length === 1 ? `go ${tale.exits[0]}` : ''],
  [/^(?:take|use|spend|give|enjoy|pass|kill|have)\b.*\btime(?: (?:to|on|with|by) (?:the )?(?:moon|river|while|it|waiting))?$/, tale => at(tale, 'moon') && tale.holds('time') && !tale.sees('mat') ? `wait ${tale.holds('time')} while` : ''],
  [/^(?:(?:go )?back (?:and )?)?(?:get|fetch|find|take|need|look for|for) (?:the |my |your |some |more )*time$|^go back (?:and )?(?:for|get|fetch) it$/, tale => at(tale, 'moon') ? 'wait while' : ''],
  [/^(?:cross|ride|follow|go with|travel with|sail)\b.*$/, tale => at(tale, 'moon') ? `wait ${tale.holds('time') ?? ''} while` : ''],

  // asking
  [/^(?:tell|say|whisper)?(?: (?:him|the sloth|sloth|it))?(?: (?:about|to come on|on|it is on|it was))?(?: ?tuesday)$|^(?:ask|what)(?: .*)? tuesday$|^(?:say )?(?:in two days|two days from now|the day after tomorrow)$/, tale => at(tale, 'sunday') ? 'ask tuesday' : ''],
  [/^the(?: the)*$|^(?:tell|say|show|explain|warn|send|invite|ask)\b.*$/, tale => at(tale, 'sunday') ? 'ask sloth' : ''],
  [re('(?:ask|talk to|talk with|speak to|speak with|chat with|question|greet|interview|say hello to|say hi to|call|tell) ', lead, '(?:glass |cuckoo |small |street )?(\\S+?)(?: (?:about|for|if|whether|how|what|where|when|why|who|which|that|to|the|a|is|again)\\b.*)?'), 'ask $1'],
  [/^((?:ask|tell|talk|speak|chat)(?: (?:to|with))?(?: the)?(?: (?:glass|cuckoo))?(?: (\S+).*)?|say something|(?:where|what|how|when|which|is|are|do|does|did|have|has|can)\b.*)$/, (tale, all, whom) =>
    whom && tale.sees(things(tale, whom)) ? `ask ${things(tale, whom)}` : [at(tale, 'neighbors') && !/\b(?:sloth|he|him|clock)\b/.test(all) ? 'ask bird' : '', sloth(tale) ? 'ask sloth' : '']],
  [/^(?:hello|hi|hey|good evening|good morning|howdy)(?: .*)?$|^what time is it$/, tale => tale.sees('clock') ? 'ask clock' : ''],
  [/^ask(?: me| you)?(?: (?:anything|something|a question|for help|for directions))$/, tale => [at(tale, 'neighbors') ? 'ask bird' : '', 'ask sloth']],

  // waiting
  [/^(?:wait|z+|stay|rest|sit|sit down|stand|hang|do nothing|nothing|be patient|have patience|take a break|relax|watch|pause|breathe)(?: .*)?$/, tale => [`wait ${tale.holds('time') ?? ''} while`, 'wait while']],

  [/^(?:(?:go|carry|keep) on|continue|next|(?:go to |until )?(?:tuesday|tomorrow)|skip.*|fast forward)$/, tale => at(tale, 'monday') ? 'wait while' : ''],

  // looking
  [/^(?:l|look around|look round|look about|where am i now|again|repeat)$/, 'look'],
  [re('(?:x|l|look|see|view|watch|study|examine|inspect|check|read|search|touch|feel|open|find|what is|who is|count)(?: (?:at|for|in|inside|into|under|behind|up|up at|closely at|on|over|through|the word))* ', lead, '(.+)'), (tale, what) => `look ${at(tale, 'lit') && /lantern/.test(what) ? 'one' : things(tale, what)}`],
];

// Several names for the same thing
function things(tale, what) {
  const word = what.split(' ').at(-1);
  if (tale.sees(word)) return word;
  if (/^birds?$/.test(word)) return tale.sees('birds') ? 'birds' : 'bird';
  if (/^(?:killa|word|leaves|back)$/.test(word) && tale.sees('leaf')) return 'leaf';
  if (word === 'card' && tale.sees('mailbox')) return 'mailbox';
  const other = { branch: 'tree', branches: 'tree', trunk: 'tree', roots: 'tree', water: 'river', doormat: 'mat', welcome: 'mat', lamps: 'lamp', match: 'patience', matches: 'patience', matchbox: 'patience', streetlight: 'lamp', wheel: 'lamp', thrasher: 'birds', mockingbird: 'birds', catbird: 'birds', jackdaw: 'birds', cardmaker: 'card', press: 'card', cuckoo: 'clock', leaves: 'leaf', letters: 'mailbox', sheet: 'paper', him: 'sloth' }[word];
  return other && tale.sees(other) ? other : what;
}

// ---- no -----------------------------------------------------------------------------------

const noWay = {
  door: 'The only way on is through the door.',
  open: 'A door has only one way through. It is north.',
  street: 'It is too dark to go on. I do not do it on purpose.',
  lit: 'The way on is east. All the others go around the planet and come back here.',
  birds: 'You follow the wool all the way around, and come back to the birds.',
  neighbors: 'You walk once around the planet. When you come back, it is five o’clock.',
  loop: 'You walk once around the planet. When you come back, it is five o’clock, and it is five o’clock.',
  quiet: 'You walk once around the planet. The river is to the east.',
  end: 'The end has no directions. You could take back what you said.',
  river: 'It is too dark to go on. I would need a moon for that.',
  moon: 'You follow the river all the way around, and come back to the moon. It is a little farther along.',
  alone: 'You have been everywhere there is. You came for the time.',
  mailbox: 'You follow the string around the parcel. It leads back to the mailbox.',
  paper: 'This is as far as I go. The rest is up to you.',
  sunday: 'It is Sunday. Nobody is going anywhere.',
  monday: 'He is going already. You only have to wait.',
  sorry: 'I do not want to go on from here.',
};

// What the dark says to a word that it does not know. The first time, it is the first of these.
const PUZZLED = [
  'I know a great many words, but not what that does. I wrote it down, just in case.',
  'I do not know that one, either. I know take, turn over, give, ask, look, wait and go.',
  'That is written down as well. It is getting to be a long letter.',
];
const puzzled = tale => PUZZLED[(tale.puzzles = (tale.puzzles ?? -1) + 1) % PUZZLED.length];

const waits = tale => (at(tale, 'birds') && tale.happened('the train') ? 'It is too far to walk. But there is a train, and it is waiting for you.' : undefined);

// Walking about, where there is nowhere to go
const around = {
  door: 'You walk once around the planet. When you come back, the sloth is still about to knock.',
  street: 'You walk once around the planet, holding on to the lamps. There are three of them, and they are all out.',
  sunday: 'You walk once around the tree. The sloth turns his head to follow you, and is still turning it when you are back.',
};

const waiting = {
  door: 'You wait. The sloth waits as well. He is better at it.',
  open: 'You wait. The door stays open. Somebody has to go first, and the sloth thinks that he has.',
  street: 'You wait. It does not get any lighter by itself.',
  lit: 'You wait. They are still on. You could go now, and they would be on tomorrow.',
  birds: 'You wait. The birds sing it back to you: a long pause, in five voices.',
  neighbors: 'You wait until five o’clock. It is five o’clock.',
  loop: 'You wait. It is still five o’clock. It is still, still five o’clock.',
  end: 'You wait. Nothing comes. From here it only goes back.',
  quiet: 'You wait. It is quiet, and nobody tells you what time it is.',
  river: 'You wait for the moon. The sloth has been doing that for a while now.',
  alone: 'You wait. There is nobody here who is better at it.',
  mailbox: 'You wait. The sloth turns a page.',
  paper: 'You wait. The paper waits as well.',
  sunday: 'You wait. It is Sunday, and there is plenty of it.',
  tuesday: 'You can stop waiting. It has begun.',
  sorry: 'You wait. It does not get any better. You could take it back.',
};

const notYet = {
  lasting: 'It would last, if it were lit. Somebody has to light it first.',
  moonrise: 'They are all in use tonight. You do not turn over a word while somebody is saying it.',
  Tuesday: '“I have nothing planned for Tuesday,” says the sloth.',
  'all aboard': 'It is only a word so far.',
};

// Things that are in the pictures, or in a sentence, but that nobody needs. Where (by something
// that is there, or by the name of the @place), and what they look like.
const scenery = {
  planet: 'It is very small. If you look far enough, you can see the back of your own head.',
  sky: 'That is mostly me.', 'stars star': 'There are a few. They hang on threads.', 'thread threads': 'That is what the sky hangs on.',
  model: 'It is at a desk in chapter I. So far it says “the.”',
  lantern: { sloth: 'It is brass, and lit, and it shows you the sloth.' }, scarf: { sloth: 'It is red, and long enough for two.' },
  fur: { sloth: 'It is where he keeps things.' }, claw: { sloth: 'He has three on each hand. He counts on them.' },
  key: { mat: 'There is a key beside the mat. The door is not locked, so it has the night off.', magpie: 'It is the magpie’s now.' }, 'coin bell': { magpie: 'It is the magpie’s now.' },
  'five 5 v number': { door: 'It says 5. You came in by chapter V.' }, 'planks wood paint': { door: 'It was blue once.' }, 'keyhole lock handle knob': { door: 'It has never been used for anything but looking through.' },
  street: { lamp: 'It is a short street. It goes from the first lamp to the third.' }, 'tag tags': { '@lit': 'One says LEAVE ON, and one says TAKE ONE. They mean it.', lamp: 'LEAVE ON, says the tag. It means it.' }, 'sign signs': { lamp: '“n = 1,” says the sign. That is not very many.' },
  'match matches matchbox': { patience: 'There are 40 of them, on average.' },
  tree: { birds: 'It has no leaves. It has birds.', '@sunday': 'It is holding up a sloth.', '@monday': 'It is still holding up most of a sloth.' }, 'wool yarn': { birds: 'It goes around.' }, 'ticket line': { card: 'It says: “a sloth who is early.” That is all the press was given. It made up the rest.' },
  'thimble water': { bird: 'The glass bird has been drinking from it all this time. It is no emptier.' }, hat: { bird: 'It is a very good hat.' }, 'fence matches': { bird: 'It is made of matches. It keeps the neighbors apart, but not enough.' },
  'cuckoo door': { clock: 'It comes out to say what time it is, and then it says it again.' },
  'canoe boat pod': { river: 'It is a seed pod. It goes as far as the river does, and the river goes around.' },
  'stones stone keys ñan nan path': { river: 'They are three typewriter keys. They say “ñan.” That is Kichwa, and it means a path.' },
  'leaf leaves killa word': { moon: '“Killa,” it says, on both sides.' },
  moon: { '@mailbox': 'It is full, and it is across. So are you.', '@paper': 'It is light enough to write by.', '@sunday': 'It is up. Nobody has turned the word over yet.', '@monday': 'It is up. Nobody has turned the word over yet.' }, sunday: { '@sunday': 'It is not over yet.' },
  card: { '@moon': 'It says “You’re late.” Now he knows who it was for.' }, lazy: { '@sorry': 'He is holding it as if it were light.' }, 'tape paper': { '@tuesday': 'It says “the,” and then it says it again.' },
  'letters letter title': { '@sunday': 'That is the title. The book has not begun yet.' },
  'inti sun': { tree: '“Inti,” says the leaf. That is Kichwa, and it means the sun. It is in use elsewhere just now.' },
  'branch branches bark': { tree: 'It has been held on to for a long time.' }, 'reeds grass bank': { river: 'It is a quiet bank. The river does the talking.' }, 'fireflies firefly lights': { river: 'They have somewhere to be, too.' },
  'card question': { mailbox: 'It says: “What kind of letter will it be?” One of those words is loose.' }, 'string bow parcel': { mailbox: 'It goes around the planet, and is tied in a bow.' }, 'stamp postmark': { mailbox: 'NO HURRY, says the postmark.' }, 'planes plane': { mailbox: 'Some letters are in more of a hurry than others.' },
};
const seen = (tale, thing) => {
  const near = where => (where[0] === '@' ? where.slice(1) === tale.page.place : tale.sees(where));
  for (const [names, look] of Object.entries(scenery)) {
    if (!names.split(' ').includes(thing)) continue;
    if (typeof look === 'string') return look;
    const where = Object.keys(look).find(near);
    if (where) return look[where];
  }
};

// The words that are not fastened to anything
const LOOSE = new Set(['light', 'time', 'last', 'one', 'train', 'still', 'right', 'kind']);
const loose = (tale, sentence) => tale.page.here.map(name => name.replace(/[“”]/g, '')).find(word => LOOSE.has(word) && !tale.holds(word) && ` ${sentence.replace(/[“”]/g, '')} `.includes(` ${word} `));
const TAKE_FIRST = 'You would have to take it first. It is still busy in the sentence.';

// What stands on the page is there, even if nobody can do anything with it.
const written = (tale, word) => `${tale.page.text} ${tale.page.placeText}`.toLowerCase().split(/[^\p{L}]+/u).includes(word);
const fixed = (tale, word) => (written(tale, word) ? `The ${word} ${/[^s]s$/.test(word) ? 'are' : 'is'} holding up the sentence.` : 'That is in the picture. I only do the words.');

const taking = {
  sloth: 'You pick the sloth up, and put him down again. After a while he looks around to see who it was.',
  moon: 'It is too big for your pocket, and it has somewhere to be.',
  river: 'You take some of it in your hands. The rest goes on without you.',
  bird: '“You’re absolutely welcome!” says the glass bird. It does not move.',
  card: '“It is for somebody,” says the sloth. “I do not know who yet.”',
  letter: '“I have not finished it,” says the sloth.',
  patience: 'You cannot take patience. You can only have it.',
  magpie: 'It would rather take you.',
  mailbox: 'It is most of the planet.',
  while: 'You take a while. The sloth takes a longer one.',
  sunday: 'You take Sunday off. It was off already.',
  paper: 'It is in front of you.',
};

const giving = {
  sloth: 'He looks at one side of it, and then at the other, and gives it back.',
  birds: 'The birds say it five times, in five voices, and give it back.',
  bird: '“What a thoughtful word!” says the glass bird. It does not keep it.',
  clock: 'The clock says it twice, and goes back to five o’clock.',
  tree: 'The tree has that one already.',
  river: 'The river takes it a little way, and brings it back.',
  lamp: 'It does not burn any better with that.',
  mailbox: 'The mailbox is full of letters already. The card asks for something else.',
  moon: 'It is a long way up, and it is busy.',
  magpie: 'The magpie looks at both sides of it, and gives it back. This has not happened before.',
  mat: 'It lies on the mat for a moment, and then it is in your pocket.',
};

export default {
  replies,
  sayings,
  again: { 'the first conversation': 'They are still talking. It would be rude to interrupt.', 'The what?': '“The what?” says the sloth. He would go at once, if he knew when.', [KEEPING]: '“It was on the mat,” says the sloth. “On the first page. I will be here.”' },   // instead of telling it twice
  it: { killa: 'leaf', 'the train': 'train' },   // what "it" is, after these
  turnTo,

  look: (tale, thing) => looks[thing]?.(tale),

  // What came of a sentence that nobody in the story had thought of
  usual(tale, { verb, who, held, asked }) {
    if (verb === 'ask' && at(tale, 'quiet') && who === 'clock') return 'It does not say anything. It is five o’clock, but you have to look.';
    if (verb === 'ask' && at(tale, 'loop') && who !== 'bird') return who === 'clock' ? '“It is still five o’clock. It is still, still five o’clock.”' : UNHEARD;
    if (held?.startsWith('time') && who === 'sloth') return '“It only fits you,” says the sloth, and gives it back.';
    if (held) return giving[who];
    if (/^(turn|give)$/.test(verb) && loose(tale, asked)) return TAKE_FIRST;
    if (verb === 'take' && !(who === 'letter' && at(tale, 'paper'))) return taking[who] ?? fixed(tale, who);
    if (verb === 'turn') return who === 'sloth' ? '“I am used to it, either way up,” says the sloth.' : 'It is fastened to the sentence. Only the loose ones turn over.';
    if (who === 'letter') return at(tale, 'paper') ? '“It stops,” says the sloth. He is waiting for the next word.' : verb === 'open' ? taking.letter : undefined;
    if (verb === 'light' && who === 'sloth') return 'He has a lantern. It has been lit since Sunday.';
    return undefined;
  },

  refuse(tale, { kind, verb = '', thing = '', event, heard = '' }) {
    const { place } = tale.page, capital = word => word && word[0].toUpperCase() + word.slice(1), Verb = capital(verb), name = /day$/.test(thing) ? capital(thing) : /^(?:last|lazy|one|still|right|kind)$/.test(thing) ? `“${thing}”` : thing;
    if (thing === 'while') return waiting[place];
    if (kind === 'no way') return waits(tale) ?? noWay[place] ?? 'There is no way there.';
    if (/^(?:go|walk|run|move|travel|wander|explore|stroll|circle|follow|continue|keep going|proceed|carry on|cross|sail|row|paddle)\b/.test(heard) && !thing) return waits(tale) ?? around[place] ?? noWay[place] ?? 'You are there already.';
    if (kind === 'not yet') return notYet[event] ?? 'It is too early for that.';
    if (kind === 'worn') return 'It has been turned over so often that it stays the way it is. This is the better side anyway.';
    if (kind === 'no object') return sloth(tale) && place !== 'loop' ? `“${Verb} what?” says the sloth. He likes to know.` : `${Verb} what?`;
    if (kind === 'no use' && verb === 'give' && tale.holds(thing)) return 'To whom? With words, it makes a difference.';
    if (kind === 'no use') return tale.holds(thing) ? 'It is a word. You can turn it over, or give it to somebody who needs it.' : LOOSE.has(thing) ? TAKE_FIRST : 'I do not see how. And I see very well in here.';
    if (kind === 'no verb') {
      const [, words] = heard.match(/^(?:say|whisper|answer|reply) (.+)$/) ?? [];
      if (words) return `“${capital(words)},” you say. ${sloth(tale) ? 'The sloth thinks about it.' : 'It is very quiet afterwards.'}`;
      if (/^use\b/.test(heard)) return 'It is a word. You can turn it over, or give it to somebody who needs it.';
      if (/(?!\p{Script=Latin})\p{L}/u.test(heard)) return 'That is a word somewhere, and I wrote it down. I only know what they do in English.';
      if (/^(?:[^aeiouy\s]{3,}|asdf\S*|qwert\S*|(\S)\1{2,})$/.test(heard)) return 'That is not a word yet. I wrote it down, just in case.';
      return place === 'mailbox' && !/\bkind/.test(heard) ? 'That is one kind. The card was hoping for the other.' : puzzled(tale);
    }
    if (place === 'end') return 'There is nothing here. That is why it looks like the end.';
    const look = seen(tale, thing);
    if (look) return verb === 'look' ? look : (verb === 'take' && taking[thing]) || fixed(tale, thing);
    if (/^(?:mat|time)$/.test(thing) && at(tale, 'moon')) return 'That is on the first page.';
    if (thing === 'sloth' && place === 'alone') return 'He is a long way ahead, keeping your place.';
    if (written(tale, thing) && thing !== 'train') return verb === 'look' ? 'You have just read about it. I could not put it better.' : LOOSE.has(thing) ? 'That one is fastened to the sentence. The loose ones look like paper.' : (verb === 'take' && taking[thing]) || fixed(tale, thing);
    if (place === 'tuesday') return 'It is all outside by now, from chapter I on.';
    if (kind === 'not here') return `I see no ${name} here. You may have passed it, or it may still be coming.`;
    return `I see no ${name} here. If you do, that is the picture. I only do the words.`;
  },

  // What the dark says when you have been away
  kept: 'I have kept your place. If you would rather begin again, say so.',

  // What the dark says when you have turned back
  turned(tale, undone, pages) {
    if (undone === 'THE END') return 'It is a moment earlier. You have asked nothing, and nobody has ended anything. But now you know there is a river.';
    if (undone === 'stuck') return 'It is a moment earlier. The clock has only said it twice. It does not know how that goes on. You do.';
    if (undone?.startsWith('lazy given back')) return 'You have not said it. He does not know. You do.';
    if (pages < -1) return 'It is much earlier. Nobody here knows what is going to happen. You do.';
    return 'It is a moment earlier. Nobody here knows what you were about to say. You do.';
  },

  title: ({ place }) => ({
    open: 'It Was Not Locked', street: 'Three Lamps, All of Them Out', lit: 'Three Lamps', birds: 'Other People’s Voices', neighbors: 'Five O’Clock',
    loop: 'Five O’Clock, Five O’Clock', quiet: 'A Minute Later', river: 'A River in the Dark', moon: 'And There Is a Moon', alone: 'The First Page, Again',
    mailbox: 'Whoever Comes By', paper: 'Almost Nothing on It', sunday: 'Before the First Page', monday: 'Monday',
  })[place],

  // Words that can be taken off the page, and whether one is still lying there. "Train" is
  // gone for good: what stands there afterwards is the train.
  loose: word => LOOSE.has(word),
  lies: (tale, word) => tale.sees(word) && !(word === 'train' && tale.happened('the train')),

  // Which film belongs to a page, and which may be needed next
  picture(tale, page = tale.page) {
    const holds = word => page.bag.some(name => name.startsWith(`${word},`));
    switch (page.place) {
      case 'door': return page.here.includes('light') ? 'door' : 'door-dark';
      case 'open': return 'door-open';
      case 'alone': return holds('time') ? 'door-timeless' : 'door-alone';
      case 'street': return 'lamps-0';
      case 'lit': return 'lamps-3';
      case 'river': return tale.path(tale.pages.indexOf(page)).some(i => tale.pages[i].event === 'killa') ? 'river-leaf' : 'river';
      case 'loop': return 'neighbors';
      case 'end': return 'night';
      case 'paper': return 'mailbox';
      case 'monday': return 'sunday';
      case 'tuesday': return 'desk';
      case 'sorry': return this.picture(tale, tale.pages[page.from]);
      default: return page.place;
    }
  },

  soon: tale => ({
    door: ['door-dark', 'door-open'], open: ['lamps-0', 'lamps-1'], street: ['lamps-1', 'lamps-2', 'lamps-3'], lit: ['birds'], birds: ['neighbors'], neighbors: ['quiet'], end: ['neighbors'],
    quiet: ['river'], river: ['river-leaf', 'moon'], moon: ['door-alone', 'mailbox'], alone: ['door-timeless', 'moon'], paper: ['sunday'], sunday: ['desk'],
  })[tale.page.place] ?? [],

  // The small model guesses what you will say. Its first guess leads on. The second is
  // something you have not tried yet, and the last one is always “the.” If you have just
  // looked at somebody (near), it thinks that you may want to give them something.
  guesses(tale, near) {
    const { place, bag } = tale.page, { holds, happened, ever } = Object.fromEntries(['holds', 'happened', 'ever'].map(name => [name, tale[name].bind(tale)]));
    const side = word => holds(word)?.split(', ')[1];
    if (place === 'loop') return ['take it back', 'take it back', 'take it back'];   // it is catching
    const [first, ...others] = {
      door: () => side('light') === 'not dark' ? ['turn “light” over', ['give “light” to the sloth', 'light, not dark to sloth'], ['knock', 'knock']]
        : side('light') ? ['give “light” to the door', ['give “light” to the sloth', 'light, not heavy to sloth'], ['knock', 'knock']]
        : happened('heavy') ? ['take the light', ['ask the sloth', 'ask at the door'], ['knock', 'knock']] : ['open the door', ['ask the sloth', 'ask at the door'], ['knock', 'knock']],
      open: () => ['go in', ['turn “lazy” over', 'lazy turned: open'], ['ask the sloth', 'ask at the open door']],
      street: () => !happened('prototype') ? ['light the lamp', ['ask the sloth', 'ask at the lamps'], ['give “lazy” to the lamp', 'lazy to lamp']]
        : side('last') === 'and tomorrow too' ? ['give “last” to the lamp', ['give “last” to the sloth', 'lasting to sloth'], ['ask the sloth', 'ask at the lamps']]
        : ['turn “last” over', side('last') ? ['give “last” to the lamp', 'last to lamp'] : ['ask the sloth', 'ask at the lamps'], ['give “lazy” to the lamp', 'lazy to lamp']],
      lit: () => holds('one') ? ['go east', ['turn “one” over', 'one turned: lit'], ['ask the sloth', 'ask at the lit lamps']] : ['take “one”', ['go east'], ['ask the sloth', 'ask at the lit lamps']],
      birds: () => happened('the train') ? ['take the train', ['take a bird', 'take a bird'], ['ask the sloth', 'ask among the birds']]
        : holds('train') ? ['turn “train” over', ['give “train” to the birds', 'train to birds'], ['ask the sloth', 'ask among the birds']]
        : [happened('the birds say it back') ? 'take “train”' : 'ask the birds', ['take “train”'], ['take a bird', 'take a bird'], ['ask the sloth', 'ask among the birds']],
      neighbors: () => side('still') === 'without a sound' ? ['give “still” to the clock', ['give “still” to the bird', 'still to bird'], ['give “still” to the sloth', 'still to sloth']]
        : side('still') ? ['turn “still” over', ['give “still” to the clock', 'still to clock'], ['ask the sloth', 'ask between neighbors']]
        : ever('THE END') ? ['turn “still” over', ever('stuck') ? ['take “right”', 'take right'] : ['ask the clock'], ['ask the sloth', 'ask between neighbors']] : ['ask the bird about the moon', ['take “still”']],
      end: () => ['take it back', ['listen']],
      quiet: () => ['go east', ['wait a minute', 'the first conversation'], ['ask the sloth', 'ask in the quiet'], ['listen']],
      river: () => happened('killa') ? ['turn the leaf over', ['look at the leaf']]
        : happened('ask the tree') ? ['give the tree “lazy”', ...(ever('lazy given back: river') ? [] : [['give “lazy” to the sloth']]), ['take a leaf', 'take a leaf'], ['ask the sloth', 'ask at the river']] : ['ask the tree', ['take a leaf', 'take a leaf'], ['ask the sloth', 'ask at the river']],
      moon: () => sent(tale) ? ['go back for it', ['look at the moon']] : ['wait', ['ask the sloth', 'ask under the moon'], ['look at the moon']],
      alone: () => holds('time') ? ['go back to the sloth', ['open the door']] : ['take your time', ['open the door']],
      mailbox: () => side('kind') === 'as in what sort' ? ['turn “kind” over', ['give “kind” to the mailbox', 'kind to mailbox'], ['read the letter']] : holds('kind') ? ['give “kind” to the mailbox', ['turn “kind” over'], ['read the letter']] : ['say “a kind one”', ['read the letter'], ['ask the sloth', 'ask at the mailbox']],
      paper: () => happened('it was a Sunday') ? ['turn back to Sunday', ['read the letter']] : ['ask the sloth how it began', ['read the letter']],
      sunday: () => happened('The what?') ? ['say “Tuesday”', ['look at the sloth']] : ['tell him about the small model', ['look at the sloth']],
      monday: () => ['wait', ['look at the sloth']],
      sorry: () => ['take it back', ['ask the sloth']],
    }[place]?.() ?? [];
    const spare = near && bag.map(word => word.split(',')[0]).findLast(word => word !== 'one' && (word !== 'lazy' || near === 'tree'));
    const other = spare ? `give “${spare}” to the ${near}` : others.find(([say, done]) => say !== first && !(done && happened(done)))?.[0];
    return [first, other === first ? '' : other, 'the'].filter(Boolean);
  },

  // The parts that the birds liked best. They prefer what nobody had guessed.
  song(tale) {
    const path = new Set(tale.path()), before = tale.words.findIndex(({ page }) => page === tale.at);
    const heard = tale.words.slice(0, before).filter(({ on, page }) => path.has(page ?? on)).map(({ said }) => said);
    const odd = said => (/^(?:open|take|turn|give|go|light|ask|wait|look|the\b)/i.test(said) ? 0 : 1);
    return [...new Set(heard)].sort((a, b) => odd(b) - odd(a) || b.length - a.length).slice(0, 5).sort((a, b) => heard.indexOf(a) - heard.indexOf(b));
  },

  // Which pages still count. The way to the first page and back, for the time, was not taken back.
  stands(tale) {
    const errands = tale.pages.flatMap((page, i) => (tale.path(i).some(on => tale.pages[on].event === 'go back for it') ? [i] : []));
    return new Set([...tale.path(), ...errands, ...(at(tale, 'alone') ? tale.path(tale.find(KEEPING)) : [])]);
  },

  // The ways out, on the last page
  out: [
    ['/#visitor', 'Chapter I', 'He has arrived at the desk by now.'],
    ['/#tree', 'Chapter VI', 'He will ask what the leaf says. He does not know, and you do.'],
    ['/#contact', 'Chapter IX', 'There is a sheet of paper there as well. Aimeri writes back.'],
  ],

  // A beginning for the letter, for whoever has asked the glass bird something
  opening(tale) {
    const [, question] = tale.pages[tale.find('THE END')]?.said.match(/\bbird,? ((?:about|if|whether|for|how|what|where|when|why|who|which)\b.*?)[.?!]*$/i) ?? [];
    return question ? `I asked a glass bird ${question}. It said, “Great question!” So now I am asking you.` : '';
  },
};
