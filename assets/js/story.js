// The two pictures that answer to the reader, the lamps and the door, and the letter.

const reduced = window.matchMedia('(prefers-reduced-motion: reduce)');
const still = () => reduced.matches || document.documentElement.classList.contains('hold-still');
const upright = window.matchMedia('(max-aspect-ratio: 5/4)');

initLamps();
initDoor();
initLetter();
// Whoever comes back with the back button finds the page as it was, but the letter may be new.
window.addEventListener('pageshow', ({ persisted }) => { if (persisted) initLetter(); });

// Each lamp lights when the paragraph about it comes up to reading height. On a phone
// the words are below the picture, so there the lamps light one after another instead,
// and go out only when the whole picture has gone.
function initLamps() {
  const chapter = document.querySelector('[data-lamps]');
  if (!chapter) return;
  const frame = chapter.querySelector('.frame');
  const states = [...chapter.querySelectorAll('.state')];
  const marks = [...chapter.querySelectorAll('[data-lit]')];
  let lit = 0, timer = 0;

  const light = n => {
    lit = n;
    states.forEach(state => state.classList.toggle('is-lit', Number(state.dataset.state) <= n));
  };
  const stop = () => { clearInterval(timer); timer = 0; };

  const read = () => {
    if (still()) return light(3);
    if (upright.matches) return;
    const line = window.innerHeight * 0.56;
    const n = marks.reduce((most, mark) => mark.getBoundingClientRect().top < line ? Math.max(most, Number(mark.dataset.lit)) : most, 0);
    if (n !== lit) light(n);
  };

  const watch = new IntersectionObserver(entries => {
    if (still() || !upright.matches) return stop();
    const { isIntersecting, intersectionRatio } = entries.at(-1);
    if (!isIntersecting) { stop(); return light(0); }
    if (!timer && (lit || intersectionRatio >= 0.6)) timer = setInterval(() => lit < 3 ? light(lit + 1) : stop(), 900);
  }, { threshold: [0, 0.6] });

  onScroll(chapter, read);
  // The phone was turned, or everything was asked to hold still: look again from here.
  const again = () => { stop(); read(); watch.unobserve(frame); watch.observe(frame); };
  again();
  upright.addEventListener('change', again);
  window.addEventListener('stillness', again);
}

// The door opens as you read towards it, one frame at a time.
function initDoor() {
  const chapter = document.getElementById('door');
  const door = chapter?.querySelector('[data-door]'), reels = [...(door?.querySelectorAll('.loop[data-reel]') ?? [])];
  if (!reels.length) return;

  const read = () => {
    let open = 1;
    if (!still()) {
      const height = window.innerHeight;
      if (upright.matches) {
        const box = door.getBoundingClientRect();
        open = (height * 0.75 - box.top - box.height * 0.4) / (height * 0.45);
      } else {
        const box = chapter.querySelector('.prose').getBoundingClientRect();
        open = (height * 0.72 - box.top - box.height * 0.42) / (box.height * 0.5);
      }
    }
    open = Math.min(1, Math.max(0, open));
    for (const reel of reels) {
      const { frames, columns, rows } = reel.dataset;
      const frame = Math.round(open * (frames - 1));
      door.dataset.door = frame === 0 ? 'shut' : frame === frames - 1 ? 'open' : 'moving';
      reel.querySelector('img').style.transform = `translate(${-100 * (frame % columns) / columns}%, ${-100 * Math.floor(frame / columns) / rows}%)`;
    }
  };
  onScroll(chapter, read);
}

// Whoever has been behind the door may have begun a letter there. It is waiting on this one.
function initLetter() {
  const form = document.getElementById('contact'), paper = form?.querySelector('#message'), subject = form?.querySelector('#subject');
  let letter = null;
  try { letter = JSON.parse(sessionStorage.getItem('letter')); } catch { /* nothing was kept */ }
  if (!letter || !paper || paper.value) return;
  paper.value = letter;
  subject.value ||= 'From the other side of the door';
  form.addEventListener('submit', () => sessionStorage.removeItem('letter'));
}

function onScroll(element, read) {
  let near = false, queued = false;
  const update = () => { queued = false; read(); };
  const queue = () => { if (near && !queued) { queued = true; requestAnimationFrame(update); } };
  new IntersectionObserver(([entry]) => { near = entry.isIntersecting; read(); }, { rootMargin: '50%' }).observe(element);
  window.addEventListener('scroll', queue, { passive: true });
  window.addEventListener('resize', queue);
  window.addEventListener('stillness', queue);
}
