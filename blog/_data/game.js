// What the game page shows before the game itself has arrived: the first page, and the
// pictures it may need. The words come from the game, so there is only one copy of them.
import { readFileSync } from 'node:fs';

const world = JSON.parse(readFileSync(new URL('../../assets/js/game-data.json', import.meta.url), 'utf8'));
const [first] = world.room_blueprints;
const text = world.narratives.find(narrative => narrative.id === first.narrative).text;

export default {
  first: text.replace(/[{}]/g, '').split(/\n+/).map(paragraph => `<p>${paragraph}</p>`).join('\n'),

  // The names are the ones that picture() in game-book.js gives. "focus" is the part to keep
  // when a window does not show the whole height, from 0, the top, to 1 ("wide" is the same
  // for wide windows, if it is not the same there); "loops" is what moves.
  scenes: [
    { name: 'door', shot: 'door', loops: ['shut', 'opens'], focus: 0.62, alt: 'A door standing by itself on a very small planet, at night. There is light all around its edges. The sloth is in front of it, holding up his lantern.' },
    { name: 'door-dark', shot: 'door-dark', loops: ['shut'], focus: 0.62, alt: 'The door again, without the light. Only the sloth’s lantern is left.' },
    { name: 'door-open', shot: 'door', state: 'open', loops: ['open'], focus: 0.62, alt: 'The door is open. There is no room behind it, only the dark, and lines of type going down into it: You are on a very small planet. There is a door here.' },
    { name: 'door-alone', shot: 'door-alone', focus: 0.62, alt: 'The door, shut, with light all around its edges. There is nobody in front of it. The doormat says: Take your time.' },
    { name: 'door-timeless', shot: 'door-timeless', focus: 0.62, alt: 'The door, shut, and nobody in front of it. The doormat says: Take your.' },
    { name: 'lamps-0', shot: 'lamps', state: '0', focus: 0.33, alt: 'Three odd street lamps, all of them out, and the sloth with his lantern.' },
    { name: 'lamps-1', shot: 'lamps', state: '1', focus: 0.33, alt: 'The first of three street lamps is lit.' },
    { name: 'lamps-2', shot: 'lamps', state: '2', focus: 0.33, alt: 'Two of three street lamps are lit.' },
    { name: 'lamps-3', shot: 'lamps', state: '3', focus: 0.33, alt: 'Three street lamps, all of them lit. The third is hung with small lanterns.' },
    { name: 'birds', shot: 'birds', loops: true, focus: 0.25, alt: 'A bare tree crowded with felt birds, on a planet of wool. The sloth sits in the middle of them.' },
    { name: 'neighbors', shot: 'neighbors', loops: true, focus: 0.12, alt: 'A crooked cuckoo clock, and a glass drinking bird in a top hat. The sloth sits between them on a fence of matchsticks, with a telephone at his feet: two tin cans and a red thread.' },
    { name: 'quiet', shot: 'neighbors', loops: ['flattery'], focus: 0.12, alt: 'The glass bird is nodding at the cuckoo clock, which is still.' },
    { name: 'river', shot: 'river', loops: true, focus: 0.4, alt: 'A great tree by a river in the dark, with words printed on its leaves. The sloth hangs from a branch.' },
    { name: 'river-leaf', shot: 'river-leaf', loops: true, focus: 0.4, alt: 'One branch of the tree has come down. The leaf on it says killa. The sloth is looking at the river.' },
    { name: 'moon', shot: 'moon', loops: true, focus: 0.4, alt: 'A full moon has come up over the river, behind the sloth. The leaf that says killa hangs from the tree.' },
    { name: 'mailbox', shot: 'letters', loops: true, focus: 0.05, alt: 'A red mailbox so full that letters are falling out of it. The sloth sits under it and reads a very long letter.' },
    { name: 'sunday', shot: 'cover', loops: true, ratio: 0.5625, focus: 0.62, wide: 1, alt: 'The sloth hangs from a crooked tree on a very small patchwork planet, in front of a full moon, and holds out a brass lantern.' },
    { name: 'desk', shot: 'visitor', loops: true, focus: 0.5, alt: 'A small desk at night. The sloth hangs from the desk lamp above a small machine that prints a paper tape: the, the, the, the.' },
  ],
};
