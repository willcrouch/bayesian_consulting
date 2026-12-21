/* ===== Bayesian Consulting — interactions ===== */

(function () {
  'use strict';

  // ---------- Hex grid in the hero ----------
  function buildHexField() {
    const svg = document.querySelector('.hex-field');
    if (!svg) return;

    const rect = svg.getBoundingClientRect();
    const width = rect.width || window.innerWidth;
    const height = rect.height || 600;

    const size = 30;                    // hex "radius" (center to corner)
    const hexW = Math.sqrt(3) * size;   // pointy-top hex width
    const rowSpacing = 1.5 * size;      // vertical center-to-center

    const cols = Math.ceil(width / hexW) + 2;
    const rows = Math.ceil(height / rowSpacing) + 2;

    svg.setAttribute('viewBox', `0 0 ${width} ${height}`);

    // A few "accent" hexes — picked once for stable layout
    const accentTargets = new Set([
      `${Math.floor(cols * 0.68)}_${Math.floor(rows * 0.32)}`,
      `${Math.floor(cols * 0.78)}_${Math.floor(rows * 0.5)}`,
      `${Math.floor(cols * 0.6)}_${Math.floor(rows * 0.6)}`
    ]);
    const filledTargets = new Set([
      `${Math.floor(cols * 0.72)}_${Math.floor(rows * 0.4)}`
    ]);

    let html = '';
    for (let row = -1; row < rows; row++) {
      for (let col = -1; col < cols; col++) {
        const cx = col * hexW + (row % 2 === 0 ? 0 : hexW / 2);
        const cy = row * rowSpacing;
        const half = hexW / 2;
        const points = [
          [cx, cy - size],
          [cx + half, cy - size / 2],
          [cx + half, cy + size / 2],
          [cx, cy + size],
          [cx - half, cy + size / 2],
          [cx - half, cy - size / 2]
        ].map(p => `${p[0].toFixed(2)},${p[1].toFixed(2)}`).join(' ');

        const key = `${col}_${row}`;
        let cls = '';
        if (filledTargets.has(key)) cls = ' class="filled"';
        else if (accentTargets.has(key)) cls = ' class="accent"';

        html += `<polygon points="${points}"${cls}/>`;
      }
    }
    svg.innerHTML = html;
  }

  // ---------- Sticky header shadow on scroll ----------
  function watchHeader() {
    const header = document.querySelector('.site-header');
    if (!header) return;
    const onScroll = () => {
      if (window.scrollY > 8) header.classList.add('scrolled');
      else header.classList.remove('scrolled');
    };
    onScroll();
    window.addEventListener('scroll', onScroll, { passive: true });
  }

  // ---------- Mobile nav toggle ----------
  function setupMobileNav() {
    const toggle = document.querySelector('.nav-toggle');
    const menu = document.getElementById('mobile-nav');
    if (!toggle || !menu) return;

    const close = () => {
      toggle.setAttribute('aria-expanded', 'false');
      menu.classList.remove('open');
    };
    const open = () => {
      toggle.setAttribute('aria-expanded', 'true');
      menu.classList.add('open');
    };

    toggle.addEventListener('click', () => {
      const isOpen = toggle.getAttribute('aria-expanded') === 'true';
      isOpen ? close() : open();
    });

    menu.querySelectorAll('a').forEach(a => {
      a.addEventListener('click', close);
    });

    // Escape closes the menu and puts focus back on the button that opened it.
    document.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && toggle.getAttribute('aria-expanded') === 'true') {
        close();
        toggle.focus();
      }
    });
  }

  // ---------- Reveal-on-scroll for the cards, the figures illustration, the headshot and the About chart ----------
  // A block is hidden only here, so everything stays visible when this script
  // does not run. Cards and figures are hidden only if they start below the
  // screen.
  function setupReveal() {
    if (!('IntersectionObserver' in window)) return;
    if (window.matchMedia('(prefers-reduced-motion: reduce)').matches) return;

    const show = (entries, observer) => {
      entries.forEach(entry => {
        if (entry.isIntersecting) {
          entry.target.classList.add('in-view');
          observer.unobserve(entry.target);
        }
      });
    };

    const io = new IntersectionObserver(show, { threshold: 0.15, rootMargin: '0px 0px -40px 0px' });
    document.querySelectorAll('.card, .settle').forEach(block => {
      if (block.getBoundingClientRect().top < window.innerHeight) return;
      block.classList.add('reveal');
      io.observe(block);
    });

    // The headshot and the About chart play wherever the page was opened,
    // like the hero chart. The headshot waits until it is on screen and clear
    // of the bottom edge, so its entrance is seen. The threshold is 0.9, not
    // 1: a small scaled element can measure a hair under 1 and never fire.
    const photo = document.querySelector('.headshot');
    if (photo) {
      photo.classList.add('reveal');
      new IntersectionObserver(show, { threshold: 0.9, rootMargin: '0px 0px -10% 0px' }).observe(photo);
    }

    // The About chart plays in steps, so it waits until most of it is on screen.
    const chart = document.querySelector('.fit-chart');
    if (chart) {
      chart.classList.add('reveal');
      new IntersectionObserver(show, { threshold: 0.6 }).observe(chart);
    }
  }

  // ---------- Mark the section being read in the header nav ----------
  // The current section is the one that crosses a line 40% of the way down
  // the screen. In the hero no link is marked.
  function watchSections() {
    if (!('IntersectionObserver' in window)) return;
    const links = Array.from(document.querySelectorAll('.primary-nav a[href^="#"], .mobile-nav a[href^="#"]'));
    const sections = Array.from(document.querySelectorAll('main > section[id]'));
    if (!links.length || !sections.length) return;

    const io = new IntersectionObserver((entries) => {
      entries.forEach(entry => {
        if (!entry.isIntersecting) return;
        const here = '#' + entry.target.id;
        links.forEach(a => {
          if (a.getAttribute('href') === here) a.setAttribute('aria-current', 'location');
          else a.removeAttribute('aria-current');
        });
      });
    }, { rootMargin: '-40% 0px -60% 0px', threshold: 0 });

    sections.forEach(s => io.observe(s));
  }

  // ---------- Footer year ----------
  function setYear() {
    const el = document.getElementById('year');
    if (el) el.textContent = String(new Date().getFullYear());
  }

  // ---------- Re-build hex field on resize (debounced) ----------
  function watchResize() {
    let t;
    window.addEventListener('resize', () => {
      clearTimeout(t);
      t = setTimeout(buildHexField, 150);
    });
  }

  // ---------- Boot ----------
  function init() {
    buildHexField();
    watchHeader();
    setupMobileNav();
    setupReveal();
    watchSections();
    setYear();
    watchResize();
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
