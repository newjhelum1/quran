// Page motion: smooth scroll, headlines revealing line by line, sections and screens coming
// in as they are reached, the sun's path drawing itself, screens drifting with the scroll and
// the legal pages' contents highlight. Without JS (or with Reduce Motion) everything is simply visible.
import Lenis from 'lenis';

const reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;
const hasIO = 'IntersectionObserver' in window;

// The rolling rows of screens: each keeps its own pace in px a second, whatever its length
// (the track holds two copies, so half its width is one lap).
const pace = () => document.querySelectorAll('.roll').forEach((row) => {
  const track = row.querySelector('.roll-track');
  const lap = track.scrollWidth / 2;
  if (lap) track.style.setProperty('--roll', `${lap / Number(row.dataset.speed || 30)}s`);
});
pace();
addEventListener('load', pace);
addEventListener('resize', pace);

if (!reduce) {
  // Header links glide to their section quickly (0.6 s), not with the slow wheel easing.
  const lenis = new Lenis({ lerp: 0.09, anchors: { offset: -90, duration: 0.6, easing: (t) => 1 - Math.pow(1 - t, 3) } });
  const raf = (t) => { lenis.raf(t); requestAnimationFrame(raf); };
  requestAnimationFrame(raf);
}

const onceVisible = (selector, onIn, opts) => {
  const els = document.querySelectorAll(selector);
  if (!hasIO) { els.forEach(onIn); return; }
  const io = new IntersectionObserver((entries) => {
    for (const e of entries) {
      if (!e.isIntersecting) continue;
      onIn(e.target);
      io.unobserve(e.target);
    }
  }, opts || { rootMargin: '0px 0px -8% 0px', threshold: 0.08 });
  els.forEach((el) => io.observe(el));
};

// Legal pages: highlight the section being read in the contents list.
const tocLinks = [...document.querySelectorAll('.toc a')];
if (tocLinks.length && hasIO) {
  const tio = new IntersectionObserver((entries) => {
    for (const e of entries) {
      if (!e.isIntersecting) continue;
      tocLinks.forEach((a) => a.classList.toggle('on', a.getAttribute('href') === `#${e.target.id}`));
    }
  }, { rootMargin: '-30% 0px -60% 0px' });
  document.querySelectorAll('.legal-body section[id]').forEach((s) => tio.observe(s));
}

if (hasIO && !reduce) {
  // Headlines: wrap each line (split on <br>) so it can slide up on its own.
  document.querySelectorAll('h1, main h2').forEach((h) => {
    if (h.closest('.legal-body')) return;
    const parts = h.innerHTML.split(/<br\s*\/?>/i);
    h.innerHTML = parts.map((p) => `<span class="ln"><span>${p.trim()}</span></span>`).join('');
    h.classList.add('lines');
  });

  const items = document.querySelectorAll('.head, .rolls, .row-copy > :not(h2):not(.typed), .tile, .scene, .strip, .adv-list article, .deep-copy, .sunpath, .typed, .dl-card, .final-ar, .dl-page > *, .legal-body section, .toc');
  items.forEach((el, i) => {
    el.classList.add('reveal');
    el.style.transitionDelay = `${(i % 3) * 70}ms`;
  });
  onceVisible('.reveal', (el) => el.classList.add('in'));
  // The search words come in one by one.
  document.querySelectorAll('.typed li').forEach((li, i) => { li.style.transitionDelay = `${120 + i * 70}ms`; });
  onceVisible('.lines', (el) => el.classList.add('in'));

  // Phone pairs drift against the scroll for a little depth.
  const drifters = [...document.querySelectorAll('[data-drift]')];
  const drift = () => {
    const vh = innerHeight;
    for (const el of drifters) {
      const r = el.getBoundingClientRect();
      if (r.bottom < 0 || r.top > vh) continue;
      const k = (r.top + r.height / 2 - vh / 2) / vh;
      el.style.transform = `translateY(${k * -46}px)`;
    }
  };
  addEventListener('scroll', drift, { passive: true });
  drift();
}

// A download for a store the app is not on yet opens the Coming soon popup (Base.astro).
const soon = document.getElementById('coming-soon');
if (soon) {
  document.addEventListener('click', (e) => {
    const link = e.target.closest('[data-soon]');
    if (!link) return;
    e.preventDefault();
    const [device, store] = link.dataset.soon.split('|');
    soon.querySelector('[data-soon-where]').textContent = ` to the ${store}, for ${device}`;
    soon.showModal();
  });
  // A click on the dimmed page around the card closes it too.
  soon.addEventListener('click', (e) => { if (e.target === soon) soon.close(); });
}
