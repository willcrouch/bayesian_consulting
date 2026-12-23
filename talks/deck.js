/* ===== Slide decks: the parts every talk shares =====
   Shows one .slide at a time. The address keeps the slide's id, so a link can
   point at a slide and a reload stays on it. Each time a slide opens it gets a
   "slide:open" event, which a talk's own script can listen for; load that
   script before this one, so it is listening when the first slide opens.

   A slide can build up click by click. data-from="2" on an element shows it
   from the slide's second click on; data-until="2" shows it until then.
   data-clicks="6" on the slide itself asks for six clicks with nothing to
   show or hide. The slide's data-at holds the clicks so far, for the CSS. */

(function () {
  'use strict';

  function setupDeck() {
    const slides = Array.from(document.querySelectorAll('.slide'));
    const controls = document.querySelector('.deck-controls');
    if (!slides.length || !controls) return;

    const count = controls.querySelector('.deck-count');
    const buttons = Array.from(controls.querySelectorAll('[data-step]'));
    let at = -1;      // the slide showing
    let clicks = 0;   // how far it has built up

    const builds = slides.map(s => {
      const parts = Array.from(s.querySelectorAll('[data-from], [data-until]'));
      const last = Math.max(Number(s.dataset.clicks || 0),
        ...parts.map(p => Number(p.dataset.from || p.dataset.until)));
      return { parts, last };
    });

    const fromAddress = () => slides.findIndex(s => '#' + s.id === location.hash);

    const build = (n) => {
      clicks = n;
      slides[at].dataset.at = String(n);
      builds[at].parts.forEach(p => {
        if (p.dataset.from) p.classList.toggle('waiting', n < Number(p.dataset.from));
        if (p.dataset.until) p.classList.toggle('done', n >= Number(p.dataset.until));
      });
      // aria-disabled, not disabled: a disabled button would drop keyboard focus.
      const ends = { '-1': at === 0 && n === 0, '1': at === slides.length - 1 && n === builds[at].last };
      buttons.forEach(b => b.setAttribute('aria-disabled', String(ends[b.dataset.step])));
    };

    const show = (i, n) => {
      at = i;
      slides.forEach((s, k) => s.classList.toggle('current', k === i));
      count.textContent = `${i + 1} / ${slides.length}`;
      build(n);
      window.scrollTo({ top: 0, behavior: 'instant' });
      slides[i].dispatchEvent(new CustomEvent('slide:open'));
    };

    // Moving replaces the address, so Back leaves the deck in one press.
    const go = (to, n) => {
      if (to === at || to < 0 || to >= slides.length) return;
      history.replaceState(null, '', '#' + slides[to].id);
      show(to, n);
    };

    // Going back lands on the slide as it was left: fully built.
    const step = (by) => {
      const n = clicks + by;
      if (n >= 0 && n <= builds[at].last) build(n);
      else if (by > 0) go(at + 1, 0);
      else if (at > 0) go(at - 1, builds[at - 1].last);
    };

    buttons.forEach(b => b.addEventListener('click', () => step(Number(b.dataset.step))));

    // Page Up and Page Down are what a presenter's clicker sends.
    const keys = {
      ArrowRight: () => step(1), PageDown: () => step(1),
      ArrowLeft: () => step(-1), PageUp: () => step(-1),
      Home: () => go(0, 0), End: () => go(slides.length - 1, 0)
    };
    document.addEventListener('keydown', (e) => {
      if (e.altKey || e.ctrlKey || e.metaKey || e.shiftKey || !(e.key in keys)) return;
      e.preventDefault();
      keys[e.key]();
    });

    // A link to a slide, such as one in the table of contents. The link goes
    // out of sight with its slide, so focus moves to the slide it opened.
    window.addEventListener('hashchange', () => {
      const i = fromAddress();
      if (i < 0) return;
      if (i !== at) show(i, 0);
      slides[i].tabIndex = -1;
      slides[i].focus({ preventScroll: true });
    });

    document.documentElement.classList.add('deck-on');
    controls.hidden = false;
    show(Math.max(fromAddress(), 0), 0);
  }

  setupDeck();
})();
