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
