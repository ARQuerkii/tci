// Header dropdowns (the Services menu). Loaded on every page.
// Mouse: opens on hover, closes shortly after the pointer leaves.
// Touch and click: the button toggles it; tapping anywhere else closes it.
// Keyboard: Enter/Space toggles, Arrow Down opens and moves to the first link,
// Escape closes and returns to the button, tabbing out closes it.
(() => {
  const canHover = matchMedia('(hover: hover) and (pointer: fine)');

  document.querySelectorAll('[data-menu]').forEach((menu) => {
    const button = menu.querySelector('[data-menu-button]');
    const panel = menu.querySelector('[data-menu-panel]');
    const links = () => [...panel.querySelectorAll('a')];
    let closeTimer;
    let hoverOpenedAt = 0;

    const isOpen = () => menu.classList.contains('is-open');
    const set = (open) => {
      clearTimeout(closeTimer);
      menu.classList.toggle('is-open', open);
      button.setAttribute('aria-expanded', String(open));
    };

    menu.addEventListener('mouseenter', () => {
      if (!canHover.matches) return;
      clearTimeout(closeTimer);
      if (!isOpen()) { set(true); hoverOpenedAt = performance.now(); }
    });
    menu.addEventListener('mouseleave', () => {
      if (!canHover.matches || menu.contains(document.activeElement)) return;
      closeTimer = setTimeout(() => set(false), 220);
    });

    button.addEventListener('click', () => {
      // A mouse user who hovers then clicks shouldn't see it snap shut
      if (isOpen() && performance.now() - hoverOpenedAt < 700) return;
      set(!isOpen());
    });
    button.addEventListener('keydown', (e) => {
      if (e.key === 'ArrowDown') {
        e.preventDefault();
        set(true);
        links()[0]?.focus();
      }
    });
    panel.addEventListener('keydown', (e) => {
      const all = links();
      const i = all.indexOf(document.activeElement);
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        e.preventDefault();
        all[(i + (e.key === 'ArrowDown' ? 1 : all.length - 1)) % all.length]?.focus();
      }
    });
    menu.addEventListener('keydown', (e) => {
      if (e.key === 'Escape' && isOpen()) {
        set(false);
        button.focus();
      }
    });
    menu.addEventListener('focusout', (e) => {
      if (e.relatedTarget && !menu.contains(e.relatedTarget)) set(false);
    });
    document.addEventListener('click', (e) => {
      if (isOpen() && !menu.contains(e.target)) set(false);
    });
  });
})();

// Back to where you were. Opening a project from a list (home page, portfolio, a service
// page) remembers that list, its filter and the scroll position. The project page's back
// button then returns there, even after stepping through previous / next projects.
(() => {
  const KEY = 'tci-return';
  const RESTORE = 'tci-restore';
  const read = () => { try { return JSON.parse(sessionStorage.getItem(KEY)); } catch { return null; } };
  const onProject = document.querySelector('[data-project-page]');

  if (!onProject) {
    document.addEventListener('click', (e) => {
      const a = e.target.closest('a[href^="project-"]');
      if (!a) return;
      const file = location.pathname.split('/').pop() || 'index.html';
      const filtered = location.hash && location.hash !== '#all';
      const label = file === 'index.html' ? 'Back to the home page'
        : file === 'portfolio.html' ? (filtered ? 'Back to projects' : 'Back to all projects')
        : `Back to ${document.querySelector('h1')?.textContent.trim() || 'the previous page'}`;
      try { sessionStorage.setItem(KEY, JSON.stringify({ url: location.href, label, y: Math.round(scrollY) })); } catch {}
    });

    // Arriving back via the project page's button: return to the same spot
    const saved = read();
    if (saved && sessionStorage.getItem(RESTORE) && saved.url === location.href) {
      sessionStorage.removeItem(RESTORE);
      const go = () => scrollTo({ top: saved.y, behavior: 'instant' });
      go();
      addEventListener('load', go, { once: true });
    }
    return;
  }

  const saved = read();
  if (!saved) return;
  document.querySelectorAll('[data-back-link]').forEach((link) => {
    link.href = saved.url;
    const label = link.querySelector('[data-back-label]');
    if (label) label.textContent = saved.label;
    link.addEventListener('click', (e) => {
      // Straight back from the list: let the browser restore it exactly as it was
      const from = document.referrer && new URL(document.referrer, location.href);
      const listUrl = new URL(saved.url);
      if (from && from.origin === listUrl.origin && from.pathname === listUrl.pathname && history.length > 1) {
        e.preventDefault();
        history.back();
        return;
      }
      try { sessionStorage.setItem(RESTORE, '1'); } catch {}
    });
  });
})();
