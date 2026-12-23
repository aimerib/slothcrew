// Takes the final pictures and develops them for the web.
//
//   node studio/shoot.mjs                  everything on the shot list
//   node studio/shoot.mjs tree lamps       only these
//   node studio/shoot.mjs tree --draft     a quick, grainy pass, to try things on the page
//   node studio/shoot.mjs tree --part wide | tall | loops     or two of them: tall,loops
//   node studio/shoot.mjs --develop        encode again from the masters in studio/film/
//   node studio/shoot.mjs tree --go-on     go on where a shoot stopped: masters that are there are kept
//
// The shot list is blog/_data/shots.json, and the page reads it too, so a loop is
// always laid exactly over the spot it was cut from:
//
//   wide, tall   size of the picture; tall is shot with uPortrait = 1
//   states       the same picture several times, with other settings
//   loops        parts that move, as contact sheets: the crop in each picture, how many
//                frames in how many columns; "reel" names a setting that goes from 0 to 1
//                (or over a "range"), "set" gives a loop settings of its own, and "spp" is
//                how long to expose it, 48 unless said; less will do where "scale" is small
//   sprite       a small picture used here and there, with its frames side by side;
//                "alpha" leaves the background clear
//   icon, share  where to put a home screen icon, or the picture for shared links
//   scale        develop it smaller than it was shot (loops: 0.75 unless said)
//   quality      of the AVIF, 72 unless said; less will do for things shown very small
//
// Masters are 16-bit PNGs in studio/film/ (not in git); the page gets AVIF, with WebP
// for older browsers.
// Needs avifenc, cwebp and ImageMagick (brew install libavif webp imagemagick).

import { execFile } from 'node:child_process';
import { existsSync } from 'node:fs';
import { mkdir, readFile, rm, stat } from 'node:fs/promises';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { promisify } from 'node:util';

const run = promisify(execFile);
const here = path.dirname(fileURLToPath(import.meta.url));
const film = path.join(here, 'film');
const site = path.join(here, '../assets/images/story');
const shots = JSON.parse(await readFile(path.join(here, '../blog/_data/shots.json'), 'utf8'));

const flags = process.argv.slice(2);
const has = f => flags.includes(f);
const parts = has('--part') ? flags[flags.indexOf('--part') + 1].split(',') : ['wide', 'tall', 'loops'];
const named = ['wide', 'tall'].filter(format => parts.includes(format)), formats = named.length ? named : ['wide', 'tall'];
const names = flags.filter((f, i) => !f.startsWith('--') && flags[i - 1] !== '--part');

// Anything it does not know would otherwise mean "everything", which takes hours: say how it works instead.
const strange = flags.filter((f, i) => flags[i - 1] !== '--part' && !['--draft', '--part', '--develop', '--go-on'].includes(f) && !(f in shots));
if (strange.length) {
  const help = strange.every(f => f === '--help');
  if (!help) console.error(`What is ${strange.join(', ')}?\n`);
  console.log((await readFile(fileURLToPath(import.meta.url), 'utf8')).split('\n\n')[0].replace(/^\/\/ ?/gm, ''), `\n\nThe pictures: ${Object.keys(shots).join(', ')}`);
  process.exit(help ? 0 : 1);
}

const SPP = 48;
const SIZES = { wide: [2560, 1600], tall: [1440, 960] };

const number = f => String(f).padStart(2, '0');

await mkdir(film, { recursive: true });
await mkdir(site, { recursive: true });

// A frame is a number, or "0-14" for several, which go to {f} in the name.
async function expose(scene, size, out, set, { frame = 0, more = [], spp = SPP } = {}) {
  if (has('--develop')) return;
  if (has('--go-on')) {
    const [first, last = first] = String(frame).split('-').map(Number);
    const master = f => out.replace('{f}', number(f)).replace(/16$/, '');
    let next = first;
    while (next <= last && existsSync(master(next))) next++;
    if (next > last) return;
    if (last > first) frame = `${next}-${last}`;
  }
  const args = [path.join(here, 'render.mjs'), scene, '--size', size, '--spp', String(has('--draft') ? 10 : spp), '--out', out, '--frames', String(frame)];
  for (const [k, v] of Object.entries(set)) args.push('--set', `${k}=${v}`);
  // When something else needs the GPU badly, macOS takes it away. Wait a little, then take it in smaller bites.
  for (const [wait, burst] of [[0, 95], [20, 50], [60, 25], [180, 25], [0, 0]]) {
    if (!burst) throw new Error(`${scene}: gave up after four tries`);
    await new Promise(on => setTimeout(on, wait * 1000));
    const film = await run('node', [...args, ...more, '--burst', String(burst)], { maxBuffer: 1e8 }).catch(error => {
      if (!/GPU gave up|CONTEXT_LOST|Target (?:page|closed)/.test(error.message + error.stdout)) throw error;
      console.log(`again: ${error.message.split('\n').find(line => /Error:/.test(line)) ?? error.message}`);
    });
    if (film) return console.log(film.stdout.split('\n').filter(l => /^frame/.test(l)).join('\n'));
  }
}

// One picture, w pixels wide, for the web
async function print(master, name, w, { alpha = false, webp = true, quality = 72 } = {}) {
  const tmp = path.join(film, `${name}.tmp.png`), out = path.join(site, name);
  await run('magick', [master, '-filter', 'Lanczos', '-resize', `${w}x`, `PNG${alpha ? 64 : 48}:${tmp}`]);
  await run('avifenc', ['-q', String(quality), '-d', '10', '-y', quality < 60 ? '420' : '444', '-s', has('--draft') ? '8' : '3', '-j', '4', '--cicp', '1/13/6', tmp, `${out}.avif`]);
  if (webp) await run('cwebp', ['-quiet', '-q', String(quality < 72 ? 74 : 84), '-m', '6', '-sharp_yuv', tmp, '-o', `${out}.webp`]);
  await rm(tmp);
  console.log(`${name}: ${w} wide, ${Math.round((await stat(`${out}.avif`)).size / 1024)} KB`);
}

// Frames next to each other on one sheet
async function sheet(id, frames, columns, alpha) {
  const files = Array.from({ length: frames }, (_, f) => path.join(film, `${id}-${number(f)}.png`));
  await run('magick', ['montage', ...files, '-background', 'none', '-tile', `${columns}x`, '-geometry', '+0+0', `PNG${alpha ? 64 : 48}:${path.join(film, `${id}.png`)}`]).catch(e => {
    if (!/unable to read font/.test(e.stderr)) throw e;   // it wanted to write captions; there are none
  });
}

for (const [name, shot] of Object.entries(shots)) {
  if (names.length && !names.includes(name)) continue;
  const scene = shot.scene ?? name;

  if (shot.sprite && parts.includes('loops')) {
    const { frames = 1 } = shot;
    await expose(scene, shot.sprite.join('x'), path.join(film, `${name}-{f}.png16`), shot.set ?? {}, { frame: `0-${frames - 1}`, more: shot.alpha ? ['--alpha'] : [] });
    await sheet(name, frames, frames, shot.alpha);
    if (shot.icon) await run('magick', [path.join(film, `${name}.png`), '-resize', '180x', '-depth', '8', path.join(here, '..', shot.icon)]);
    else await print(path.join(film, `${name}.png`), name, Math.round(shot.sprite[0] * (shot.scale ?? 1)) * frames, shot);
  }

  for (const format of formats) {
    if (!shot[format]) continue;
    const set = { ...shot.set, ...(format === 'tall' ? { uPortrait: 1 } : {}) };
    const [w, h] = shot[format], alpha = shot.alpha ? ['--alpha'] : [];

    if (named.length) for (const [state, more] of Object.entries(shot.states ?? { '': {} })) {
      const id = [name, format, state].filter(Boolean).join('-');
      await expose(scene, `${w}x${h}`, path.join(film, `${id}.png16`), { ...set, ...more }, { frame: shot.frame ?? 0, more: alpha });
      const widths = SIZES[format].filter(s => s <= w);
      await Promise.all(widths.map((s, i) => print(path.join(film, `${id}.png`), `${id}-${s}`, s, { ...shot, webp: i === widths.length - 1 })));
      // what other sites show next to a link: the top of the picture
      if (shot.share && format === 'wide' && !state) await run('magick', [path.join(film, `${id}.png`), '-resize', '1200x', '-crop', '1200x630+0+0', '+repage', '-depth', '8', '-quality', '88', path.join(here, '..', shot.share)]);
    }

    // Loops and reels: a little smaller and coarser than the picture they lie on. It does not show
    if (parts.includes('loops')) for (const [loop, l] of Object.entries(shot.loops ?? {})) {
      if (!l[format]) continue;
      const id = [name, loop, format].join('-'), strip = path.join(film, `${id}-{f}.png16`);
      const cut = ['--crop', l[format].join(','), ...alpha], also = { ...set, ...l.set };
      if (l.reel) {
        const [from, to] = l.range ?? [0, 1];
        for (let f = 0; f < l.frames; f++) await expose(scene, `${w}x${h}`, strip.replace('{f}', number(f)), { ...also, [l.reel]: from + (to - from) * f / (l.frames - 1) }, { more: cut, spp: l.spp });
      } else await expose(scene, `${w}x${h}`, strip, also, { frame: `0-${l.frames - 1}`, more: cut, spp: l.spp });
      await sheet(id, l.frames, l.columns, shot.alpha);
      await print(path.join(film, `${id}.png`), id, Math.round(l[format][2] * (l.scale ?? 0.75)) * l.columns, { quality: 60, ...shot });
    }
  }
}
