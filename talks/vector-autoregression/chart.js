/* ===== Core PCE and M2 chart =====
   Points along the chart to read both values for that month. The values come
   from the two lines themselves: see the note above the chart in index.html. */

(function () {
  'use strict';

  function setupChart() {
    const plot = document.querySelector('.plot');
    const note = document.querySelector('.chart-note');
    if (!plot || !note) return;

    const cursor = plot.querySelector('.cursor');
    const m2 = plot.querySelector('.line-m2').points;
    const pce = plot.querySelector('.line-pce').points;
    const last = m2.numberOfItems - 1;
    const resting = note.textContent;
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

    const percent = (line, i) => {
      const v = (300 - line.getItem(i).y) / 10;
      return `${v < 0 ? '−' : ''}${Math.abs(v).toFixed(1)}%`;
    };

    plot.addEventListener('pointermove', (e) => {
      const box = plot.getBoundingClientRect();
      const share = (e.clientX - box.left) / box.width;
      const i = Math.round(Math.min(Math.max(share, 0), 1) * last);
      cursor.style.setProperty('--x', `${100 * i / last}%`);
      cursor.hidden = false;
      note.textContent = `${months[i % 12]} ${1970 + Math.floor(i / 12)}: M2 ${percent(m2, i)}, Core PCE ${percent(pce, i)}`;
    });
    plot.addEventListener('pointerleave', () => {
      cursor.hidden = true;
      note.textContent = resting;
    });
  }

  setupChart();
})();
