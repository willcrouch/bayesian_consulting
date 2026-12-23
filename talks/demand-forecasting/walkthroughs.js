/* ===== Demand Forecasting: the slides with something to try =====
   Each group of buttons carries its own numbers in data attributes, worked out
   beforehand. Pressing one writes them into CSS custom properties, and
   forecast.css moves the drawing. The buttons stay hidden without this script;
   the slide then shows the middle case. */

(function () {
  'use strict';

  const set = (el, values) => Object.entries(values).forEach(([k, v]) => el.style.setProperty('--' + k, v));
  const numbers = (text) => text.split(',').map(Number);

  const walkthroughs = {
    // Tilt the line about the middle of the dots; each stick reaches from its dot to the line.
    line(slide, d) {
      const scale = Number(slide.querySelector('.sticks').dataset.scale);
      set(slide.querySelector('.best'), { tilt: d.tilt });
      slide.querySelectorAll('.stick').forEach(s =>
        set(s, { len: ((s.dataset.up - d.slope * s.dataset.dx) * scale).toFixed(2) }));
      slide.querySelector('.line-miss').textContent = d.miss;
    },

    // Each week keeps the same share of what the week before had left.
    memory(slide, d) {
      const keep = Number(d.memory);
      slide.querySelector('.memory-value').textContent = keep.toFixed(2);
      slide.querySelectorAll('.bar').forEach((bar, week) => {
        const left = keep ** week;
        set(bar, { h: left.toFixed(4) });
        bar.querySelector('.bar-top b').textContent = Math.round(100 * left);
      });
    },

    // The noisier the new number, the wider its curve and the smaller the update.
    noise(slide, d) {
      const [spread, height, top] = numbers(d.new);
      const [middle, mixSpread, mixHeight, mixTop] = numbers(d.mix);
      set(slide.querySelector('.bell-new'), { s: spread, t: height });
      set(slide.querySelector('.flag-new'), { q: top });
      set(slide.querySelector('.bell-mix'), { m: middle, s: mixSpread, t: mixHeight });
      set(slide.querySelector('.flag-mix'), { p: middle / 10, q: mixTop });
      slide.querySelector('.mix-value').textContent = d.value;
      slide.querySelector('.mix-share').textContent = d.share;
    }
  };

  document.querySelectorAll('.choices').forEach(group => {
    const slide = group.closest('.slide');
    group.hidden = false;
    group.addEventListener('click', (e) => {
      const button = e.target.closest('.choice');
      if (!button) return;
      group.querySelectorAll('.choice').forEach(b => b.setAttribute('aria-pressed', String(b === button)));
      walkthroughs[group.dataset.for](slide, button.dataset);
    });
  });

  // The circle plays once when its slide opens. With reduced motion there is
  // nothing to replay, so the button stays hidden.
  const replay = document.querySelector('.replay');
  if (replay && !window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
    const circle = replay.closest('.circle');
    replay.hidden = false;
    replay.addEventListener('click', () => {
      circle.classList.add('reset');
      void circle.offsetWidth;   // lets the browser see the stop before the restart
      circle.classList.remove('reset');
    });
  }
})();
