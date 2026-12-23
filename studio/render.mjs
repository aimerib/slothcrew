// The projection booth: compiles a scene and exposes it on the GPU, one sample
// at a time, in headless Chrome. No dependencies beyond playwright-core and an
// installed Chrome (the same pair the resume PDF uses).
//
//   node studio/render.mjs cover --size 960x540 --spp 32 --out /tmp/cover.png
//
//   --size WxH        frame size (default 960x540)
//   --spp N           samples per pixel (default 32)
//   --out FILE        .png (8 bit), .png16 for 16 bit, or .jpg
//   --frame N | --frames A-B[/STEP]   animation frames; {f} in --out is the number
//   --set name=value  set any uniform the scene declares (repeatable)
//   --def NAME[=V]    add a #define (repeatable)
//   --alpha           keep the background transparent
//   --crop x,y,w,h    render part of the frame, in full-frame pixels (y from top)
//   --grain           leave the film as shot, without the denoiser
//   --burst MS        how long to hold the GPU at a time (default 95); less if it gives up
//   --raw FILE        also save the undeveloped film, to re-grade without re-rendering
//   --develop FILE    skip rendering; develop a film saved with --raw
//   --exposure, --power, --sat, --bloom, --vignette   override the scene's grade

import { existsSync } from 'node:fs';
import { readFile, writeFile, mkdir, open, rename, unlink } from 'node:fs/promises';
import os from 'node:os';
import path from 'node:path';
import zlib from 'node:zlib';
import { fileURLToPath } from 'node:url';
import { execFile } from 'node:child_process';
import { promisify } from 'node:util';
import { chromium } from 'playwright-core';

const run = promisify(execFile);
const here = path.dirname(fileURLToPath(import.meta.url));

const argv = process.argv.slice(2);
const opt = { set: {}, def: {}, size: '960x540', spp: '32' };
let sceneName;
for (let i = 0; i < argv.length; i++) {
  const a = argv[i];
  if (!a.startsWith('--')) { sceneName = a; continue; }
  const key = a.slice(2);
  if (['alpha', 'quiet', 'grain'].includes(key)) { opt[key] = true; continue; }
  const val = argv[++i];
  if (key === 'set') { const [k, v] = val.split('='); opt.set[k] = v.split(',').map(Number); }
  else if (key === 'def') { const [k, v = '1'] = val.split('='); opt.def[k] = v; }
  else opt[key] = val;
}
if (!sceneName) { console.error('Which scene? e.g. node studio/render.mjs cover'); process.exit(1); }

const [W, H] = opt.size.split('x').map(Number);
const crop = opt.crop ? opt.crop.split(',').map(Number) : null;
const frames = opt.frames
  ? (([r, s = 1]) => { const [a, b = a] = r.split('-').map(Number); const o = []; for (let i = a; i <= b; i += Number(s)) o.push(i); return o; })(opt.frames.split('/'))
  : [Number(opt.frame ?? 0)];

async function load(file, seen = new Set()) {
  if (seen.has(file)) return '';
  seen.add(file);
  const src = await readFile(file, 'utf8');
  let out = '';
  for (const line of src.split('\n')) {
    const m = line.match(/^\s*#include\s+"(.+)"/);
    out += m ? await load(path.resolve(path.dirname(file), m[1]), seen) : line + '\n';
  }
  return out;
}

const sceneFile = path.join(here, 'scenes', `${sceneName}.glsl`);
const scene = await load(sceneFile);
const grade = { exposure: 1, power: 1.25, sat: 1.15, bloom: 0.07, vignette: 0.5, shadowTint: [1, 1, 1], lightTint: [1, 1, 1] };
for (const m of scene.matchAll(/^\/\/@\s*(\w+)\s*=\s*(.+)$/gm)) {
  const v = m[2].trim().split(/[\s,]+/).map(Number);
  grade[m[1]] = v.length > 1 ? v : v[0];
}
for (const k of ['exposure', 'power', 'sat', 'bloom', 'vignette']) if (opt[k] !== undefined) grade[k] = Number(opt[k]);

// Lettering the scene has ordered: //@ print 0 = text | font family | weight or style
const prints = [...scene.matchAll(/^\/\/@\s*print\s+(\d+)\s*=\s*(.+)$/gm)].map(m => {
  const [text, font = 'American Typewriter', style = ''] = m[2].split('|').map(s => s.trim());
  const cut = /\bcut\b/.test(style);
  return { slot: Number(m[1]), text, font, style: style.replace(/\bcut\b/, '').trim(), cut };
});

const part = f => load(path.join(here, 'engine', f));
const [head, core, trace, survey, develop, clean] = await Promise.all(
  ['head.glsl', 'core.glsl', 'trace.glsl', 'survey.glsl', 'develop.glsl', 'clean.glsl'].map(part));
const defs = Object.entries(opt.def).map(([k, v]) => `#define ${k} ${v}`).join('\n');
const stage = head.replace('precision highp float;', `${defs}\nprecision highp float;`) + core + scene;

// One booth at a time: the GPU is shared with the rest of the Mac. And if something else
// needs it, `touch $TMPDIR/slothcrew-booth.quiet`: while that file is there, the booth leaves
// the GPU alone for two thirds of the time.
const lockFile = path.join(os.tmpdir(), 'slothcrew-booth.lock');
const quietFile = path.join(os.tmpdir(), 'slothcrew-booth.quiet');
async function lock() {
  for (;;) {
    try { const f = await open(lockFile, 'wx'); await f.writeFile(String(process.pid)); await f.close(); return; }
    catch (e) {
      if (e.code !== 'EEXIST') throw e;
      const pid = Number(await readFile(lockFile, 'utf8').catch(() => ''));
      let alive = false;
      if (pid) try { process.kill(pid, 0); alive = true; } catch {}
      if (pid && !alive) { await unlink(lockFile).catch(() => {}); continue; }
      await new Promise(r => setTimeout(r, 300));
    }
  }
}
const unlock = () => unlink(lockFile).catch(() => {});
await lock();
for (const s of ['SIGINT', 'SIGTERM', 'SIGHUP']) process.on(s, async () => { await unlock(); process.exit(130); });

const args = ['--use-angle=metal', '--enable-gpu', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'];
let browser;
try {
  browser = await chromium.launch(
    process.env.RESUME_CHROME_PATH
      ? { executablePath: process.env.RESUME_CHROME_PATH, args }
      : { channel: 'chrome', args },
  );
  const page = await browser.newPage();
  page.on('console', m => { if (!opt.quiet) console.log(m.text()); });
  await page.goto('about:blank');
  // Faces that are not on this Mac come from Google Fonts, like the site's own.
  await page.evaluate(async ({ faces }) => {
    for (const face of faces) {
      const wide = f => { const c = document.createElement('canvas').getContext('2d'); c.font = `80px ${f}`; return c.measureText('Slowly, by lantern').width; };
      if (wide(`"${face}", monospace`) !== wide('monospace')) continue;
      const link = Object.assign(document.createElement('link'), { rel: 'stylesheet', href: `https://fonts.googleapis.com/css2?family=${face.replaceAll(' ', '+')}&display=block` });
      await new Promise((ok, no) => { link.onload = ok; link.onerror = () => no(new Error(`No font called ${face}`)); document.head.append(link); });
      await document.fonts.load(`80px "${face}"`);
    }
  }, { faces: [...new Set(prints.map(p => p.font))] });

  await page.evaluate(({ stage, trace, survey, develop, clean, prints }) => {
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl2', { antialias: false, powerPreference: 'high-performance' });
    for (const e of ['EXT_color_buffer_float', 'OES_texture_float_linear', 'EXT_float_blend'])
      if (!gl.getExtension(e)) throw new Error('This GPU lacks ' + e);
    const vs = `#version 300 es
    out vec2 vUv;
    void main(){ vec2 p = vec2((gl_VertexID<<1)&2, gl_VertexID&2); vUv = p; gl_Position = vec4(p*2.0-1.0,0,1); }`;
    const build = fs => {
      const p = gl.createProgram();
      for (const [type, src] of [[gl.VERTEX_SHADER, vs], [gl.FRAGMENT_SHADER, fs]]) {
        const s = gl.createShader(type);
        gl.shaderSource(s, src); gl.compileShader(s); gl.attachShader(p, s);
        if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) {
          if (gl.isContextLost()) throw new Error('The GPU gave up on this scene; make map() cheaper or try again.');
          const log = gl.getShaderInfoLog(s);
          const lines = src.split('\n');
          const at = [...log.matchAll(/ERROR: \d+:(\d+)/g)].slice(0, 8).map(m => `${m[1]}: ${lines[m[1] - 1]}`);
          throw new Error(log + '\n' + at.join('\n'));
        }
      }
      gl.linkProgram(p);
      if (!gl.getProgramParameter(p, gl.LINK_STATUS)) throw new Error('link: ' + gl.getProgramInfoLog(p));
      return p;
    };
    const params = (target, f, wrap) => {
      gl.texParameteri(target, gl.TEXTURE_MIN_FILTER, f);
      gl.texParameteri(target, gl.TEXTURE_MAG_FILTER, f);
      for (const w of [gl.TEXTURE_WRAP_S, gl.TEXTURE_WRAP_T, gl.TEXTURE_WRAP_R]) if (target === gl.TEXTURE_3D || w !== gl.TEXTURE_WRAP_R) gl.texParameteri(target, w, wrap);
    };
    // A render target made of n float layers
    const target = (w, h, n = 1, linear = false) => {
      const t = [], fb = gl.createFramebuffer();
      gl.bindFramebuffer(gl.FRAMEBUFFER, fb);
      for (let i = 0; i < n; i++) {
        t[i] = gl.createTexture();
        gl.bindTexture(gl.TEXTURE_2D, t[i]);
        gl.texStorage2D(gl.TEXTURE_2D, 1, gl.RGBA32F, w, h);
        params(gl.TEXTURE_2D, linear ? gl.LINEAR : gl.NEAREST, gl.CLAMP_TO_EDGE);
        gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0 + i, gl.TEXTURE_2D, t[i], 0);
      }
      gl.drawBuffers(t.map((_, i) => gl.COLOR_ATTACHMENT0 + i));
      return { t, fb, w, h, free() { t.forEach(x => gl.deleteTexture(x)); gl.deleteFramebuffer(fb); } };
    };
    const setU = (p, name, v) => {
      const l = gl.getUniformLocation(p, name);
      if (l === null) return false;
      if (typeof v === 'number') gl.uniform1f(l, v);
      else gl[`uniform${v.length}fv`](l, v);
      return true;
    };
    const seti = (p, name, v) => { const l = gl.getUniformLocation(p, name); if (l !== null) gl.uniform1i(l, v); };
    const bind = (p, name, unit, tex, kind = gl.TEXTURE_2D) => { gl.activeTexture(gl.TEXTURE0 + unit); gl.bindTexture(kind, tex); seti(p, name, unit); };
    const draw = () => gl.drawArrays(gl.TRIANGLES, 0, 3);
    const b64 = u8 => {
      let s = ''; const n = 0x8000;
      for (let i = 0; i < u8.length; i += n) s += String.fromCharCode.apply(null, u8.subarray(i, i + n));
      return btoa(s);
    };

    gl.bindVertexArray(gl.createVertexArray());

    // Random number tables. Fixed seed: the set looks the same on every shoot.
    const N = 64, rand = (s => () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return (t ^ (t >>> 14)) >>> 24; })(20190527);
    const base = Uint8Array.from({ length: N * N * N }, rand), at = (x, y, z) => base[(x & 63) + ((y & 63) + (z & 63) * N) * N];
    const corners = new Uint8Array(N * N * N * 4);
    for (let z = 0, k = 0; z < N; z++) for (let y = 0; y < N; y++) for (let x = 0; x < N; x++, k += 4) {
      corners[k] = at(x, y, z); corners[k + 1] = at(x + 1, y, z); corners[k + 2] = at(x, y + 1, z); corners[k + 3] = at(x + 1, y + 1, z);
    }
    const table = (data, one) => {
      const t = gl.createTexture();
      gl.bindTexture(gl.TEXTURE_3D, t);
      gl.texImage3D(gl.TEXTURE_3D, 0, one ? gl.R8 : gl.RGBA8, N, N, N, 0, one ? gl.RED : gl.RGBA, gl.UNSIGNED_BYTE, data);
      params(gl.TEXTURE_3D, one ? gl.LINEAR : gl.NEAREST, gl.REPEAT);
      return t;
    };
    const tNoise = table(corners), tHash = table(Uint8Array.from({ length: N * N * N * 4 }, rand)), tFluff = table(base, true);

    // The print shop: every line of lettering gets a 1024 x 256 strip of one sheet.
    const sheet = document.createElement('canvas'), inkSize = new Float32Array(32);
    const cuts = prints.some(p => p.cut), glyphs = new Float32Array(48 * 4), cells = new Float32Array(48 * 2);
    sheet.width = sheet.height = prints.length ? 2048 : 1;
    const pen = sheet.getContext('2d', { willReadFrequently: cuts });
    pen.fillRect(0, 0, 2048, 2048);
    pen.fillStyle = '#fff'; pen.textAlign = 'center'; pen.textBaseline = 'middle';
    let nth = 0;
    for (const { slot, text, font, style, cut } of prints) {
      const face = px => `${style} ${px}px "${font}"`, x0 = (slot & 1) * 1024, y0 = 2048 - ((slot >> 1) * 256 + 128);
      pen.font = face(200);
      if (cut) {
        // one letter to a cell, as large as the widest and tallest allow
        const cell = 1024 / text.length, all = [...text].map(c => pen.measureText(c));
        const px = 200 * Math.min(...all.map(m => Math.min((cell - 28) / 2 / Math.max(m.actualBoundingBoxLeft, m.actualBoundingBoxRight),
          114 / Math.max(m.actualBoundingBoxAscent, m.actualBoundingBoxDescent, 1))));
        const whole = pen.measureText(text).width / 200;
        pen.font = face(px);
        inkSize[slot * 2] = px; inkSize[slot * 2 + 1] = whole;
        [...text].forEach((c, i) => {
          const wide = all[i].width / 200, x = x0 + (i + 0.5) * cell;
          pen.fillText(c, x, y0);
          glyphs.set([x, 2048 - y0, pen.measureText(text.slice(0, i + 1)).width / px - wide / 2 - whole / 2, px], nth * 4);
          cells.set([cell / 2, wide], nth++ * 2);
        });
        continue;
      }
      const rows = text.split(' / ');
      if (rows.length > 1) {
        // short lines share a strip: two abreast, four deep
        const px = Math.min(50, ...rows.map(row => 200 * 496 / pen.measureText(row).width));
        pen.font = face(px); pen.textAlign = 'left';
        inkSize[slot * 2] = px;
        rows.forEach((row, i) => pen.fillText(row, x0 + 8 + 512 * (i & 1), y0 - 96 + 64 * (i >> 1)));
        pen.textAlign = 'center';
        continue;
      }
      const px = Math.min(180, 200 * 990 / pen.measureText(text).width);
      pen.font = face(px);
      inkSize[slot * 2] = px; inkSize[slot * 2 + 1] = pen.measureText(text).width / px;
      pen.fillText(text, x0 + 512, y0);
    }
    const tPrint = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, tPrint);
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, true);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.R8, gl.RED, gl.UNSIGNED_BYTE, sheet);
    gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, false);
    params(gl.TEXTURE_2D, gl.LINEAR, gl.CLAMP_TO_EDGE);

    // How far every pixel is from the edge of a cut letter: squared distances, first
    // down the columns, then along the rows (Felzenszwalb and Huttenlocher).
    const outline = () => {
      const n = 2048, rgba = pen.getImageData(0, 0, n, n).data, out = new Float32Array(n * n), INF = 1e12;
      const f = new Float64Array(n), z = new Float64Array(n + 1), v = new Int32Array(n);
      const line = (g, at, step) => {
        for (let q = 0; q < n; q++) f[q] = g[at + q * step];
        let k = 0; v[0] = 0; z[0] = -INF; z[1] = INF;
        for (let q = 1; q < n; q++) {
          let s;
          do { const r = v[k]; s = (f[q] - f[r] + q * q - r * r) / (q - r) / 2; } while (s <= z[k] && --k > -1);
          v[++k] = q; z[k] = s; z[k + 1] = INF;
        }
        for (let q = 0, k = 0; q < n; q++) { while (z[k + 1] < q) k++; const r = v[k]; g[at + q * step] = f[r] + (q - r) ** 2; }
      };
      const outer = new Float64Array(n * n), inner = new Float64Array(n * n);
      for (let i = 0; i < n * n; i++) {
        const a = rgba[i * 4] / 255, d = 0.5 - a;
        outer[i] = a <= 0 ? INF : d > 0 ? d * d : 0;
        inner[i] = a >= 1 ? INF : d < 0 ? d * d : 0;
      }
      for (const g of [outer, inner]) { for (let x = 0; x < n; x++) line(g, x, n); for (let y = 0; y < n; y++) line(g, y * n, 1); }
      for (let y = 0; y < n; y++) for (let x = 0; x < n; x++) {
        const i = y * n + x; out[(n - 1 - y) * n + x] = Math.sqrt(outer[i]) - Math.sqrt(inner[i]);
      }
      return out;
    };
    const tCut = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, tCut);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.R16F, cuts ? 2048 : 1, cuts ? 2048 : 1, 0, gl.RED, gl.FLOAT, cuts ? outline() : new Float32Array(1));
    params(gl.TEXTURE_2D, gl.LINEAR, gl.CLAMP_TO_EDGE);

    let prog, plan, poser, marks;
    const grid = [];
    const uniforms = (p, set, frame) => {
      seti(p, 'uFrame', frame);
      bind(p, 'uNoise', 0, tNoise, gl.TEXTURE_3D); bind(p, 'uHash', 1, tHash, gl.TEXTURE_3D); bind(p, 'uFluff', 2, tFluff, gl.TEXTURE_3D);
      bind(p, 'uPrint', 5, tPrint); gl.uniform2fv(gl.getUniformLocation(p, 'uInk'), inkSize);
      bind(p, 'uCut', 6, tCut); gl.uniform4fv(gl.getUniformLocation(p, 'uGlyph'), glyphs); gl.uniform2fv(gl.getUniformLocation(p, 'uCell'), cells);
      if (marks) gl.uniform4fv(gl.getUniformLocation(p, 'uMark'), marks);
      const missing = [];
      for (const [k, v] of Object.entries(set)) if (!setU(p, k, v.length === 1 ? v[0] : v)) missing.push(k);
      return missing;
    };

    window.booth = {
      compile() {
        const t = performance.now();
        plan = build(stage + survey);
        prog = build(stage + trace);
        poser = build(stage.replace('precision highp float;', '#define REHEARSAL\nprecision highp float;')
          + 'out vec4 o; void main(){ sceneInit(); int i = int(gl_FragCoord.x); o = i < 96 ? gMark[i] : i < 97 ? bounds() : ' + (/vec4\s+hero\s*\(/.test(stage) ? 'hero()' : 'vec4(0)') + '; }');
        return performance.now() - t;
      },
      // Work out the poses and ask the scene how big it is.
      rehearse({ frame, set }) {
        const T = target(98, 1), px = new Float32Array(98 * 4);
        marks = null;
        gl.useProgram(poser); gl.viewport(0, 0, 98, 1); uniforms(poser, set, frame); draw();
        gl.readPixels(0, 0, 98, 1, gl.RGBA, gl.FLOAT, px); T.free();
        marks = px.slice(0, 96 * 4);
        const b = [...px.slice(96 * 4, 97 * 4)], h = [...px.slice(97 * 4)];
        this.boxes = [[b[0], b[1], b[2], b[3] * 1.02], h[3] > 0 ? h : [1e6, 1e6, 1e6, 1]];
        this.hasHero = h[3] > 0;
      },
      survey({ frame, set, n }) {
        const t0 = performance.now(), fb = gl.createFramebuffer(), px = new Float32Array(4);
        this.rehearse({ frame, set });
        this.n = n;
        gl.useProgram(plan); uniforms(plan, set, frame);
        for (let i = 0; i < (this.hasHero ? 2 : 1); i++) {
          if (!grid[i]) {
            grid[i] = gl.createTexture();
            gl.bindTexture(gl.TEXTURE_3D, grid[i]);
            gl.texStorage3D(gl.TEXTURE_3D, 1, gl.RGBA16F, n, n, n);
            params(gl.TEXTURE_3D, gl.LINEAR, gl.CLAMP_TO_EDGE);
          }
          gl.bindFramebuffer(gl.FRAMEBUFFER, fb); gl.viewport(0, 0, n, n);
          uniforms(plan, set, frame); setU(plan, 'uBox', this.boxes[i]);
          gl.enable(gl.SCISSOR_TEST);
          let rows = 24;
          for (let z = 0, y = 0; z < n;) {
            const t = performance.now();
            // Many slices per breath in empty air, part of a slice where it is busy
            for (let left = rows; left > 0 && z < n;) {
              if (y === 0) gl.framebufferTextureLayer(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, grid[i], 0, z);
              gl.drawBuffers([gl.COLOR_ATTACHMENT0]);
              setU(plan, 'uSlice', (z + 0.5) / n);
              const k = Math.min(left, n - y);
              gl.scissor(0, y, n, k);
              draw();
              left -= k; y += k;
              if (y >= n) { y = 0; z++; }
            }
            gl.readPixels(0, 0, 1, 1, gl.RGBA, gl.FLOAT, px);
            const ms = performance.now() - t;
            rows = Math.max(4, Math.min(n * 8, Math.round(rows * Math.min(2, Math.max(0.3, 38 / Math.max(ms, 1))))));
          }
          gl.disable(gl.SCISSOR_TEST);
        }
        gl.deleteFramebuffer(fb);
        return performance.now() - t0;
      },
      load({ w, h, full, cropAt, frame, set }) {
        const film = target(w, h, 4);
        gl.viewport(0, 0, w, h); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT);
        gl.useProgram(prog);
        const missing = uniforms(prog, set, frame);
        if (missing.length) console.log('no uniform called', missing.join(', '));
        bind(prog, 'uSet', 3, grid[0], gl.TEXTURE_3D); bind(prog, 'uHero', 4, grid[1] ?? grid[0], gl.TEXTURE_3D);
        setU(prog, 'uSetBox', this.boxes[0]); setU(prog, 'uHeroBox', this.boxes[1]); setU(prog, 'uGridN', this.n);
        setU(prog, 'uRes', [w, h]); setU(prog, 'uFull', full); setU(prog, 'uCrop', cropAt);
        seti(prog, 'uSpp', 1);
        window.film = { film, w, h, count: 0, rows: Math.max(1, Math.round(30000 / w)) };
      },
      // One sample, in bursts of about a tenth of a second: macOS stops programs that hold
      // the GPU while the screen is waiting for it. Bursts must not be too small either, or
      // most of the GPU stands idle behind one long ray.
      async expose({ burst, rest }) {
        const f = window.film, { w, h } = f, px = new Float32Array(4), least = Math.max(1, Math.round(147 * burst / w));
        gl.enable(gl.SCISSOR_TEST); gl.enable(gl.BLEND); gl.blendFunc(gl.ONE, gl.ONE);
        seti(prog, 'uSampleBase', f.count);
        for (let y = 0; y < h;) {
          const r = Math.min(f.rows, h - y), t = performance.now();
          gl.scissor(0, y, w, r);
          draw();
          gl.readPixels(0, y, 1, 1, gl.RGBA, gl.FLOAT, px); // wait for the GPU
          if (gl.isContextLost()) throw new Error('The GPU gave up on this scene; make map() cheaper or try again.');
          const ms = performance.now() - t;
          y += r;
          f.rows = Math.max(least, Math.min(h, Math.round(f.rows * Math.min(1.6, Math.max(0.4, burst / Math.max(ms, 1))))));
          if (rest) await new Promise(done => setTimeout(done, ms * rest));
        }
        gl.disable(gl.SCISSOR_TEST); gl.disable(gl.BLEND);
        f.count++;
      },
      clean(keep) {
        const { film, w, h, count } = window.film;
        const p = this.cleaner ??= build(clean);
        gl.useProgram(p); gl.viewport(0, 0, w, h);
        let a = target(w, h, 2), b = target(w, h, 2);
        const pass = (mode, src, dst) => {
          gl.bindFramebuffer(gl.FRAMEBUFFER, dst.fb);
          bind(p, 'uCol', 0, src.t[0]); bind(p, 'uVar', 1, src.t[1]);
          bind(p, 'uAlb', 2, film.t[2]); bind(p, 'uNrm', 3, film.t[3]);
          seti(p, 'uMode', mode); draw();
        };
        setU(p, 'uCount', count); setU(p, 'uHalfCount', Math.ceil(count / 2));
        pass(0, film, a); pass(1, a, b); [a, b] = [b, a];
        [1, 2, 4, 8].forEach((s, i) => { seti(p, 'uStep', s); setU(p, 'uK', [0.75, 0.8, 0.9, 1.0][i]); pass(2, a, b); [a, b] = [b, a]; });
        pass(3, a, b);
        a.free();
        window.film.clean = b;
      },
      raw() {
        const { film, clean, w, h, count } = window.film;
        const d = new Float32Array(w * h * 4);
        gl.bindFramebuffer(gl.FRAMEBUFFER, (clean ?? film).fb);
        gl.readBuffer(gl.COLOR_ATTACHMENT0);
        gl.readPixels(0, 0, w, h, gl.RGBA, gl.FLOAT, d);
        if (!clean) for (let i = 0; i < d.length; i++) d[i] /= count;
        return b64(new Uint8Array(d.buffer));
      },
      loadRaw(s, w, h) {
        const bin = atob(s), u = new Uint8Array(bin.length);
        for (let i = 0; i < bin.length; i++) u[i] = bin.charCodeAt(i);
        const f = target(w, h);
        gl.bindTexture(gl.TEXTURE_2D, f.t[0]);
        gl.texSubImage2D(gl.TEXTURE_2D, 0, 0, 0, w, h, gl.RGBA, gl.FLOAT, new Float32Array(u.buffer));
        window.film = { film: f, w, h, count: 1 };
      },
      develop({ grade, alpha, rect, deep, fullH }) {
        const { film, clean, w, h, count } = window.film;
        const src0 = (clean ?? film).t[0], cnt = clean ? 1 : count;
        this.blur ??= build(`#version 300 es
          precision highp float; in vec2 vUv; out vec4 o; uniform sampler2D uT; uniform vec2 uD;
          void main(){ vec4 s = vec4(0); float n = 0.; for (int i=-8;i<=8;i++){ float g = exp(-float(i*i)/22.); s += min(texture(uT, vUv + uD*float(i)), vec4(1e4))*g; n += g; } o = s/n; }`);
        this.dev ??= build(develop);
        const levels = [], scale = fullH / 1080;
        let src = src0;
        gl.useProgram(this.blur);
        for (const m of [2, 5, 12, 30]) {
          const f = Math.max(1, Math.round(m * scale / 1.5));
          const lw = Math.max(2, Math.ceil(w / f)), lh = Math.max(2, Math.ceil(h / f));
          const A = target(lw, lh, 1, true), B = target(lw, lh, 1, true);
          gl.viewport(0, 0, lw, lh);
          const step = m * scale * 0.62;
          bind(this.blur, 'uT', 0, src);
          gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR); gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
          gl.bindFramebuffer(gl.FRAMEBUFFER, A.fb); setU(this.blur, 'uD', [step / w, 0]); draw();
          bind(this.blur, 'uT', 0, A.t[0]);
          gl.bindFramebuffer(gl.FRAMEBUFFER, B.fb); setU(this.blur, 'uD', [0, step / h]); draw();
          A.free(); levels.push(B); src = B.t[0];
        }
        const p = this.dev;
        gl.useProgram(p);
        const out = target(w, h);
        gl.viewport(0, 0, w, h);
        [src0, ...levels.map(l => l.t[0])].forEach((t, i) => bind(p, i ? `uBloom${i - 1}` : 'uImg', i, t));
        const set = (k, v) => setU(p, k, v);
        set('uCount', cnt); set('uExposure', grade.exposure); set('uBloomAmt', grade.bloom); set('uPower', grade.power);
        set('uSat', grade.sat); set('uVignette', grade.vignette); set('uShadowTint', grade.shadowTint); set('uLightTint', grade.lightTint);
        set('uAlpha', alpha ? 1 : 0); set('uFrameRect', rect);
        draw();
        const d = new Float32Array(w * h * 4);
        gl.readPixels(0, 0, w, h, gl.RGBA, gl.FLOAT, d);
        levels.forEach(l => l.free()); out.free(); film.free(); clean?.free();
        const ch = alpha ? 4 : 3, max = deep ? 65535 : 255;
        const o = deep ? new Uint8Array(w * h * ch * 2) : new Uint8Array(w * h * ch);
        let k = 0;
        for (let y = h - 1; y >= 0; y--) for (let x = 0; x < w; x++) for (let c = 0; c < ch; c++) {
          const v = Math.round(Math.min(1, Math.max(0, d[(y * w + x) * 4 + c])) * max);
          if (deep) { o[k++] = v >> 8; o[k++] = v & 255; } else o[k++] = v;
        }
        return b64(o);
      },
    };
  }, { stage, trace, survey, develop, clean, prints });

  const rw = crop ? crop[2] : W, rh = crop ? crop[3] : H;
  const cropAt = crop ? [crop[0], H - crop[1] - crop[3]] : [0, 0];
  const rect = [cropAt[0] / W, cropAt[1] / H, rw / W, rh / H];
  const name = (p, f) => p.replace('{f}', String(f).padStart(2, '0'));
  const say = s => { if (!opt.quiet) console.log(s); };

  if (!opt.develop) say(`${sceneName}: compiled in ${(await page.evaluate(() => window.booth.compile()) / 1000).toFixed(1)}s`);
  for (const f of frames) {
    if (opt.develop) {
      const film = await readFile(name(opt.develop, f));
      await page.evaluate(([s, w, h]) => window.booth.loadRaw(s, w, h), [film.toString('base64'), rw, rh]);
    } else {
      const s = await page.evaluate(a => window.booth.survey(a), { frame: f, set: opt.set, n: Number(opt.grid ?? 288) });
      await page.evaluate(a => window.booth.load(a), { w: rw, h: rh, full: [W, H], cropAt, frame: f, set: opt.set });
      const start = performance.now(), burst = Number(opt.burst ?? 95);
      for (let i = 0; i < Number(opt.spp); i++) await page.evaluate(a => window.booth.expose(a), existsSync(quietFile) ? { burst, rest: 2 } : { burst, rest: 0 });
      const ms = performance.now() - start;
      if (!opt.grain) await page.evaluate(() => window.booth.clean());
      say(`frame ${f}: ${rw}x${rh} at ${opt.spp} spp in ${(ms / 1000).toFixed(1)}s (+${(s / 1000).toFixed(1)}s survey), ${(rw * rh * opt.spp / ms / 1000).toFixed(2)}M samples/s`);
      if (opt.raw) await writeFile(name(opt.raw, f), Buffer.from(await page.evaluate(() => window.booth.raw()), 'base64'));
    }
    const out = name(opt.out ?? `${sceneName}.png`, f);
    const deep = out.endsWith('.png16');
    const file = deep ? out.replace(/\.png16$/, '.png') : out;
    await mkdir(path.dirname(path.resolve(file)), { recursive: true });
    const data = Buffer.from(await page.evaluate(a => window.booth.develop(a), { grade, alpha: !!opt.alpha, rect, deep, fullH: H }), 'base64');
    const image = png(rw, rh, opt.alpha ? 4 : 3, deep, data);
    if (/\.jpe?g$/.test(file)) {
      const tmp = file + '.tmp.png';
      await writeFile(tmp, image);
      await run('/usr/bin/sips', ['-s', 'format', 'jpeg', '-s', 'formatOptions', '88', tmp, '--out', file]);
      await unlink(tmp);
    } else {
      await writeFile(file + '.part', image);   // whole or not at all
      await rename(file + '.part', file);
    }
    say('wrote ' + file);
  }
} catch (e) {
  console.error(String(e.message ?? e));
  process.exitCode = 1;
} finally {
  await browser?.close();
  await unlock();
}

function png(w, h, ch, deep, data) {
  const crcTable = png.t ??= Array.from({ length: 256 }, (_, n) => { let c = n; for (let k = 0; k < 8; k++) c = c & 1 ? 0xedb88320 ^ (c >>> 1) : c >>> 1; return c >>> 0; });
  const chunk = (type, body) => {
    const b = Buffer.concat([Buffer.from(type), body]);
    let c = 0xffffffff; for (const x of b) c = crcTable[(c ^ x) & 255] ^ (c >>> 8);
    const len = Buffer.alloc(4), crc = Buffer.alloc(4);
    len.writeUInt32BE(body.length); crc.writeUInt32BE((c ^ 0xffffffff) >>> 0);
    return Buffer.concat([len, b, crc]);
  };
  const bpp = ch * (deep ? 2 : 1), stride = w * bpp;
  const rows = Buffer.alloc((stride + 1) * h);
  for (let y = 0; y < h; y++) {
    rows[y * (stride + 1)] = 1; // Sub filter
    for (let x = 0; x < stride; x++) rows[y * (stride + 1) + 1 + x] = (data[y * stride + x] - (x >= bpp ? data[y * stride + x - bpp] : 0)) & 255;
  }
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0); ihdr.writeUInt32BE(h, 4); ihdr[8] = deep ? 16 : 8; ihdr[9] = ch === 4 ? 6 : 2;
  return Buffer.concat([Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]), chunk('IHDR', ihdr), chunk('IDAT', zlib.deflateSync(rows, { level: 6 })), chunk('IEND', Buffer.alloc(0))]);
}
