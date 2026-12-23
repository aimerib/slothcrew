const root = document.documentElement;
const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');

// Some readers want nothing to move by itself. Their system says so, or the button in the header.
const still = () => reduced.matches || root.classList.contains('hold-still');

initMenu();
initHold();
initHeader();
window.addEventListener('load', initClimber);   // the cover goes first
initTags();
initActiveSection();
initShutter();
initPictures();
initLanding();
initJumps();

function initMenu() {
  const toggle = document.getElementById('menu-toggle');
  const nav = document.getElementById('site-nav');
  if (!toggle || !nav) return;

  const setOpen = open => {
    toggle.setAttribute('aria-expanded', String(open));
    document.body.classList.toggle('menu-open', open);
    // The page behind the menu is out of sight, so it is out of reach too.
    document.querySelectorAll('.skip-link, #main, .site-footer').forEach(part => { part.inert = open; });
  };

  toggle.addEventListener('click', () => {
    setOpen(toggle.getAttribute('aria-expanded') !== 'true');
  });

  nav.addEventListener('click', event => {
    if (event.target.closest('a')) setOpen(false);
  });

  document.addEventListener('keydown', event => {
    if (event.key === 'Escape' && toggle.getAttribute('aria-expanded') === 'true') {
      setOpen(false);
      toggle.focus();
    }
  });

  window.matchMedia('(min-width: 47.5625em)').addEventListener('change', event => {
    if (event.matches) setOpen(false);
  });
}

// The button that makes the pictures hold still. On the resume nothing moves.
function initHold() {
  const list = document.querySelector('.site-nav ul');
  if (!list || document.body.classList.contains('resume-page')) return;

  const item = document.createElement('li');
  item.className = 'nav-hold';
  item.innerHTML = `<button type="button">
    <svg viewBox="0 0 16 16" aria-hidden="true" focusable="false"><path class="hold-stop" d="M5 3.2 5.2 13M11 3 10.8 12.8"/><path class="hold-go" d="M4.6 3.1 12.6 8.1 4.8 12.9Z"/></svg>
    <span></span></button>`;
  const button = item.querySelector('button');
  const set = on => {
    root.classList.toggle('hold-still', on);
    button.title = button.querySelector('span').textContent = on ? 'Go on' : 'Hold still';
    window.dispatchEvent(new Event('stillness'));
  };

  button.addEventListener('click', () => {
    const on = !root.classList.contains('hold-still');
    set(on);
    try {
      if (on) localStorage.setItem('hold-still', 'yes');
      else localStorage.removeItem('hold-still');
    } catch { /* storage is off: it holds for this page */ }
  });

  set(root.classList.contains('hold-still'));
  list.append(item);
}

function initHeader() {
  const header = document.getElementById('site-header');
  if (!header) return;

  // The cover keeps the header clear until the first page has come up over it.
  const cover = document.querySelector('.cover');
  const update = () => header.classList.toggle('is-scrolled', window.scrollY > (cover ? window.innerHeight * 0.55 : 8));
  window.addEventListener('scroll', update, { passive: true });
  update();

  // Over the night the header fades out softly. Over paper that would look like soot.
  const papers = new Set();
  const watch = new IntersectionObserver(entries => {
    for (const { target, isIntersecting } of entries) papers[isIntersecting ? 'add' : 'delete'](target);
    header.classList.toggle('over-paper', papers.size > 0);
  }, { rootMargin: '0px 0px -86% 0px' });
  document.querySelectorAll('.paper, .pegged, .resume').forEach(paper => watch.observe(paper));
}

// The sloth on the thread under the header. He is on his way to the place you have read
// to, at his own speed: read slowly and he keeps up, skip ahead and he will get there.
function initClimber() {
  const thread = document.getElementById('thread');
  if (!thread || document.body.classList.contains('resume-page')) return;   // the resume leaves out the sloth
  const FRAMES = 12, STRIDE = 0.3116;   // how far twelve frames take him, in widths of himself
  const sloth = document.createElement('span');
  sloth.className = 'climber';
  thread.append(sloth);

  let at = 0, pose = 0, facing = 1, timer = 0;
  const size = () => sloth.offsetWidth * STRIDE / FRAMES;
  const goal = () => {
    const room = document.documentElement.scrollHeight - window.innerHeight;
    return room > 0 ? Math.round(Math.min(1, window.scrollY / room) * (thread.clientWidth - sloth.offsetWidth) / size()) : 0;
  };
  const place = () => {
    sloth.style.transform = `translateX(${(at * size()).toFixed(2)}px) scaleX(${facing})`;
    sloth.style.backgroundPositionX = `${100 * pose / (FRAMES - 1)}%`;
  };

  const climb = () => {
    timer = 0;
    const left = goal() - at;
    if (still()) at = goal();
    else if (left * facing > 0) { at += facing; pose = (pose + 1) % FRAMES; }
    else if (Math.abs(left) > 2 * FRAMES) facing = -facing;   // worth turning round for
    else return;
    place();
    if (!document.hidden && at !== goal()) timer = setTimeout(climb, 110);
  };
  const wake = () => { timer ||= setTimeout(climb, 110); };

  place();
  wake();
  window.addEventListener('scroll', wake, { passive: true });
  window.addEventListener('resize', wake);
  document.addEventListener('visibilitychange', wake);
}

// A paper tag is still swinging a little when it comes into view.
function initTags() {
  const tags = document.querySelectorAll('.tag');
  if (!tags.length || !('IntersectionObserver' in window) || still()) return;

  const observer = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      entry.target.classList.add('is-visible');
      observer.unobserve(entry.target);
    });
  }, { rootMargin: '0px 0px -12% 0px' });

  tags.forEach(tag => {
    tag.classList.add('will-swing');
    observer.observe(tag);
  });
}

// Light the nav link for the chapter currently on screen (home page only).
function initActiveSection() {
  const links = [...document.querySelectorAll('.site-nav a[href^="/#"]')];
  const sections = document.querySelectorAll('main > section');
  if (!links.length || !sections.length || !('IntersectionObserver' in window)) return;
  if (!links.some(link => document.getElementById(link.hash.slice(1)))) return;

  // Chapters II to VI are all work, and the morning ends with a letter.
  const alias = { morning: 'contact', birds: 'work', neighbors: 'work', door: 'work', tree: 'work' };
  const observer = new IntersectionObserver(entries => {
    entries.forEach(entry => {
      if (!entry.isIntersecting) return;
      const id = alias[entry.target.id] ?? entry.target.id;
      links.forEach(link => {
        const here = link.hash === `#${id}`;
        link.classList.toggle('is-active', here);
        if (here) link.setAttribute('aria-current', 'true');
        else link.removeAttribute('aria-current');
      });
    });
  }, { rootMargin: '-45% 0px -50% 0px' });

  sections.forEach(section => observer.observe(section));
}

// The type comes in a moment after the page, and everything gets a little shorter. A link straight to
// a chapter would end up somewhere beside it, so the chapter is held in place until the reader moves.
function initLanding() {
  const chapter = location.hash && document.getElementById(location.hash.slice(1));
  const [visit] = performance.getEntriesByType('navigation');
  if (!chapter || visit?.type !== 'navigate' || !('ResizeObserver' in window)) return;

  const landing = new ResizeObserver(() => chapter.scrollIntoView({ behavior: 'instant' }));
  landing.observe(document.body);
  for (const sign of ['wheel', 'touchstart', 'pointerdown', 'keydown']) {
    window.addEventListener(sign, () => landing.disconnect(), { once: true, passive: true });
  }
}

// To a chapter that is far away, the page jumps. Gliding there passes every planet on the way,
// and each of them sends for its pictures before the one that was asked for.
function initJumps() {
  document.addEventListener('click', ({ target }) => {
    const link = target.closest('a[href*="#"]');
    const goal = link?.pathname === location.pathname && document.getElementById(link.hash.slice(1));
    if (!goal) return;

    const far = Math.abs(goal.getBoundingClientRect().top) > 3 * window.innerHeight;
    root.style.scrollBehavior = far ? 'auto' : '';
  });
}

// The shutter. A loop is a contact sheet of frames laid over the picture it was cut
// from; this shows one frame at a time, a few times a second, while it is on screen.
function initShutter() {
  const loops = [...document.querySelectorAll('.loop:not([data-reel])')].map(element => {
    const { frames, columns, rows, fps = 8, play } = element.dataset;
    const order = play ? play.split(',').flatMap(part => {
      const [from, to = from] = part.split('-').map(Number);
      return Array.from({ length: to - from + 1 }, (_, i) => from + i);
    }) : Array.from({ length: Number(frames) }, (_, i) => i);
    return { element, image: element.querySelector('img'), columns: Number(columns), rows: Number(rows), order, hold: 1000 / fps, at: 0, next: 0, seen: false };
  });
  if (!loops.length || !('IntersectionObserver' in window)) return;

  let running = 0;
  const observer = new IntersectionObserver(entries => {
    entries.forEach(entry => { loops.find(loop => loop.element === entry.target).seen = entry.isIntersecting; });
    start();
  });
  loops.forEach(loop => observer.observe(loop.element));

  const tick = now => {
    let busy = false;
    for (const loop of loops) {
      if (!loop.seen || (loop.image.complete && !loop.image.naturalWidth)) continue;
      busy = true;
      if (!loop.image.complete) continue;
      if (now < loop.next) continue;
      show(loop, loop.order[loop.at]);
      loop.at = (loop.at + 1) % loop.order.length;
      loop.next = Math.max(loop.next + loop.hold, now + loop.hold / 2);
    }
    running = busy && !document.hidden && !still() ? requestAnimationFrame(tick) : 0;
  };
  const start = () => { if (!running && !still()) running = requestAnimationFrame(tick); };
  document.addEventListener('visibilitychange', start);
  reduced.addEventListener('change', start);
  window.addEventListener('stillness', start);
}

// Firefox writes the description where a picture is going to be. It is only wanted if none comes.
// And if a sheet of frames does not come, the still underneath does without it.
function initPictures() {
  const see = image => { if (image.complete && image.currentSrc) image.classList.toggle('is-lost', !image.naturalWidth); };
  for (const news of ['load', 'error']) document.addEventListener(news, ({ target }) => { if (target instanceof HTMLImageElement) see(target); }, true);
  document.querySelectorAll('img').forEach(see);
}

function show({ image, columns, rows }, frame) {
  const x = frame % columns, y = Math.floor(frame / columns);
  image.style.transform = `translate(${-100 * x / columns}%, ${-100 * y / rows}%)`;
}
