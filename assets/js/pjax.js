/*
 * Minimal PJAX soft navigation.
 * Replaces only .content-wrapper (and document.title) so that the persistent
 * background-music player (outside .content-wrapper) is never reloaded.
 * Any failure falls back to a normal full page load.
 */
(function () {
  'use strict';
  if (!window.fetch || !window.history || !history.pushState || !window.DOMParser || !window.AbortController) return;

  var SEL = '.content-wrapper';
  var SKIP_EXT = /\.(xml|pdf|zip|png|jpe?g|gif|svg|webp|mp3|mp4|ico|txt|json)$/i;
  // site base path, derived from this script's URL: <base>/assets/js/pjax.js
  var base = new URL('../..', document.currentScript.src).pathname;
  var current = location.pathname + location.search;
  var ctrl = null;

  if ('scrollRestoration' in history) history.scrollRestoration = 'manual';

  function canHandle(a, e) {
    if (!a || !a.href) return false;
    if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return false;
    if (a.target && a.target !== '_self') return false;
    if (a.hasAttribute('download') || a.hasAttribute('data-no-pjax')) return false;
    var u = new URL(a.href, location.href);
    if (u.origin !== location.origin) return false;
    if (u.pathname.indexOf(base) !== 0) return false;
    if (SKIP_EXT.test(u.pathname)) return false;
    // same-page anchor: let the browser handle it
    if (u.pathname + u.search === current && u.hash) return false;
    return true;
  }

  function rerunScripts(root) {
    var olds = root.querySelectorAll('script');
    for (var i = 0; i < olds.length; i++) {
      var old = olds[i], s = document.createElement('script');
      for (var j = 0; j < old.attributes.length; j++) s.setAttribute(old.attributes[j].name, old.attributes[j].value);
      s.text = old.text;
      old.parentNode.replaceChild(s, old);
    }
  }

  function load(url, push, scrollY) {
    if (ctrl) ctrl.abort();
    var my = ctrl = new AbortController();
    fetch(url, { credentials: 'same-origin', signal: my.signal })
      .then(function (r) {
        var ct = r.headers.get('content-type') || '';
        if (!r.ok || ct.indexOf('text/html') < 0) throw new Error('bad response');
        return r.text().then(function (t) { return { text: t, url: r.url }; });
      })
      .then(function (res) {
        var doc = new DOMParser().parseFromString(res.text, 'text/html');
        var next = doc.querySelector(SEL), cur = document.querySelector(SEL);
        if (!next || !cur) throw new Error('no content area');

        var target = new URL(res.url, location.href);
        if (target.origin !== location.origin) throw new Error('cross-origin redirect');
        var hash = new URL(url, location.href).hash;
        if (!target.hash) target.hash = hash;

        // tear down per-page widgets
        if (window.__waline && typeof window.__waline.destroy === 'function') {
          try { window.__waline.destroy(); } catch (e) {}
        }
        window.__waline = null;

        document.title = doc.title;
        if (push) {
          history.replaceState({ scrollY: window.scrollY }, '');
          history.pushState({ scrollY: 0 }, '', target.href);
        }
        current = location.pathname + location.search;

        cur.innerHTML = next.innerHTML;
        rerunScripts(cur);

        if (window.goatcounter && typeof window.goatcounter.count === 'function') {
          window.goatcounter.count({ path: location.pathname + location.search, title: document.title });
        }
        if (window.MathJax && window.MathJax.Hub) {
          window.MathJax.Hub.Queue(['Typeset', window.MathJax.Hub, cur]);
        }

        var el = location.hash && document.getElementById(decodeURIComponent(location.hash.slice(1)));
        if (el) el.scrollIntoView();
        else window.scrollTo(0, push ? 0 : (scrollY || 0));
      })
      .catch(function (err) {
        if (err && err.name === 'AbortError') return;
        location.href = url; // fallback: normal full page load
      });
  }

  document.addEventListener('click', function (e) {
    var a = e.target.closest ? e.target.closest('a') : null;
    if (!canHandle(a, e)) return;
    e.preventDefault();
    load(a.href, true);
  });

  window.addEventListener('popstate', function (e) {
    var key = location.pathname + location.search;
    if (key === current) return; // hash-only change, browser handles it
    load(location.href, false, e.state && e.state.scrollY);
  });
})();
