// Mockup chrome only: theme switch (System / Light / Dark). No network, no storage required.
(function () {
  var root = document.documentElement;
  var saved = null;
  try { saved = localStorage.getItem('tt-mockup-theme'); } catch (e) {}
  var param = new URLSearchParams(location.search).get('theme');
  var initial = param || saved || 'system';
  function apply(mode) {
    if (mode === 'system') root.removeAttribute('data-theme'); else root.setAttribute('data-theme', mode);
    document.querySelectorAll('.mk-theme button').forEach(function (b) {
      b.setAttribute('aria-pressed', String(b.dataset.mode === mode));
    });
    try { localStorage.setItem('tt-mockup-theme', mode); } catch (e) {}
  }
  document.addEventListener('DOMContentLoaded', function () {
    document.querySelectorAll('.mk-theme button').forEach(function (b) {
      b.addEventListener('click', function () { apply(b.dataset.mode); });
    });
    apply(initial);
  });
})();
