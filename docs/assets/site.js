(function () {
  var root = document.documentElement;
  var copied = root.lang === 'ko' ? '복사함' : 'Copied';
  var reduce = matchMedia('(prefers-reduced-motion: reduce)').matches;

  // Remember an explicit language choice.
  document.querySelectorAll('[data-set-lang]').forEach(function (a) {
    a.addEventListener('click', function () {
      try { localStorage.setItem('mpc-lang', a.dataset.setLang); } catch (e) {}
    });
  });

  // Copy buttons.
  document.querySelectorAll('[data-copy]').forEach(function (b) {
    var label = b.textContent;
    b.addEventListener('click', function () {
      navigator.clipboard.writeText(document.getElementById(b.dataset.copy).textContent).then(function () {
        b.textContent = copied; setTimeout(function () { b.textContent = label; }, 1500);
      });
    });
  });

  // Cover style: drives the magnified band and the page's own menu bar.
  var styleButtons = document.querySelectorAll('[data-style]');
  function setCover(style) {
    root.dataset.cover = style;
    styleButtons.forEach(function (b) { b.setAttribute('aria-pressed', String(b.dataset.style === style)); });
    readout();
  }
  styleButtons.forEach(function (b) { b.addEventListener('click', function () { clearTimeout(intro); setCover(b.dataset.style); }); });

  // Print where the page's own pills sit, the way the app reads them.
  var out = document.getElementById('readout');
  function readout() {
    if (!out) return;
    var style = root.dataset.cover;
    var rows = [['live-activity-pill-…AXVisualSupportAgent', 'live'], ['av-module-pill', 'mic']].map(function (r) {
      var el = document.querySelector('.menubar [data-pill="' + r[1] + '"]');
      if (!el || !el.offsetParent) return '';
      var box = el.getBoundingClientRect();
      return r[0] + '  x ' + Math.round(box.left) + '  w ' + Math.round(box.width) + '  → <b>' + style + '</b>';
    }).filter(Boolean);
    out.innerHTML = rows.join('\n');
  }
  addEventListener('resize', readout);
  setCover("off");
  var intro = setTimeout(function () { setCover('black'); }, reduce ? 0 : 1500);

  // Before/after wipe on the real crops.
  var wipe = document.querySelector('.wipe');
  if (wipe) {
    var range = wipe.querySelector('input');
    var after = wipe.querySelector('.after');
    range.addEventListener('input', function () { wipe.style.setProperty('--pos', range.value + '%'); });
    document.querySelectorAll('[data-crop]').forEach(function (b) {
      b.addEventListener('click', function () {
        after.src = b.dataset.crop;
        after.alt = b.dataset.alt;
        document.querySelectorAll('[data-crop]').forEach(function (x) { x.setAttribute('aria-pressed', String(x === b)); });
      });
    });
  }

  // Contact sequence: arm the strip while it is below the fold, play it once it scrolls in.
  var seq = document.querySelector('.sequence');
  if (seq && !reduce && 'IntersectionObserver' in window && seq.getBoundingClientRect().top > innerHeight) {
    seq.classList.add('is-armed');
    var io = new IntersectionObserver(function (entries) {
      if (entries[0].isIntersecting) { seq.classList.remove('is-armed'); io.disconnect(); }
    }, { threshold: 0.45 });
    io.observe(seq);
  }
})();
