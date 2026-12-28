// Shared behaviour for the service and portfolio pages (the home page has its own script).
(() => {
  document.querySelectorAll('[data-year]').forEach((el) => (el.textContent = new Date().getFullYear()));

  const header = document.getElementById('site-header');
  const onScroll = () => header && header.classList.toggle('is-stuck', window.scrollY > 8);
  addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  // Sections fade up as they come into view
  const io = new IntersectionObserver(
    (entries) => entries.forEach((en) => {
      if (en.isIntersecting) {
        en.target.classList.add('is-in');
        io.unobserve(en.target);
      }
    }),
    { rootMargin: '0px 0px -8% 0px' }
  );
  document.querySelectorAll('[data-reveal]').forEach((el) => io.observe(el));

  // Project galleries: a slideshow that moves on every 5 seconds while it's on screen.
  // Pause / play button, previous / next buttons; tabbing into it holds it still.
  // Only the first image comes with the page: each next image is fetched while the current
  // one is showing, so a page with many galleries loads no more than one image per gallery.
  // No autoplay for people who ask for reduced motion or data saving (they can press play).
  const DELAY = 5000;
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches || navigator.connection?.saveData;
  const imgOf = (slide) => (slide.tagName === 'IMG' ? slide : slide.querySelector('img'));
  const fetchSlide = (slide) => {
    const img = imgOf(slide);
    if (img?.dataset.src) {
      img.loading = 'eager';
      img.src = img.dataset.src;
      img.removeAttribute('data-src');
    }
    return img;
  };
  const ready = (img) => !img || (img.complete && img.naturalWidth > 1);

  document.querySelectorAll('[data-gallery]').forEach((gallery) => {
    const slides = [...gallery.querySelectorAll('[data-slide]')];
    if (slides.length < 2) return;
    const counter = gallery.querySelector('[data-counter]');
    const playBtn = gallery.querySelector('[data-play]');
    const timer = gallery.querySelector('[data-timer]');
    const name = playBtn?.getAttribute('aria-label').replace(/^Pause slideshow of /, '') || 'project';
    let index = 0;
    let paused = calm;      // the visitor's choice (button)
    let held = false;       // hover or keyboard focus
    let visible = false;
    let clock;

    const running = () => !paused && !held && visible && !document.hidden;
    const restartBar = () => {
      if (!timer) return;
      timer.classList.remove('is-running');
      void timer.offsetWidth; // restart the CSS animation
      if (running()) timer.classList.add('is-running');
    };
    const schedule = () => {
      clearTimeout(clock);
      gallery.classList.toggle('is-paused', !running());
      if (!running()) return;
      clock = setTimeout(tick, DELAY);
    };
    const show = (i) => {
      index = (i + slides.length) % slides.length;
      fetchSlide(slides[index]);
      slides.forEach((s, n) => s.classList.toggle('is-current', n === index));
      if (counter) counter.textContent = `${index + 1} / ${slides.length}`;
      fetchSlide(slides[(index + 1) % slides.length]); // get the next one ready
      restartBar();
      schedule();
    };
    // Move on only once the next image has arrived; on a slow connection, wait for it
    const tick = () => {
      const next = fetchSlide(slides[(index + 1) % slides.length]);
      if (ready(next)) return show(index + 1);
      const go = () => running() && show(index + 1);
      next.addEventListener('load', go, { once: true });
      next.addEventListener('error', go, { once: true });
    };
    const setPaused = (value) => {
      paused = value;
      playBtn?.setAttribute('aria-label', `${paused ? 'Play' : 'Pause'} slideshow of ${name}`);
      playBtn?.classList.toggle('is-paused', paused);
      restartBar();
      schedule();
    };

    playBtn?.addEventListener('click', () => setPaused(!paused));
    gallery.querySelector('[data-prev]')?.addEventListener('click', () => show(index - 1));
    gallery.querySelector('[data-next]')?.addEventListener('click', () => show(index + 1));
    const hold = (value) => { held = value; restartBar(); schedule(); };
    // Keyboard focus only: a mouse click on next shouldn't leave the slideshow stopped
    gallery.addEventListener('focusin', (e) => { if (e.target.matches(':focus-visible')) hold(true); });
    gallery.addEventListener('focusout', (e) => { if (!gallery.contains(e.relatedTarget)) hold(false); });
    document.addEventListener('visibilitychange', () => { restartBar(); schedule(); });

    new IntersectionObserver(([entry]) => {
      visible = entry.isIntersecting;
      if (visible) fetchSlide(slides[(index + 1) % slides.length]);
      restartBar();
      schedule();
    }, { threshold: 0.5 }).observe(gallery);
    setPaused(paused);
  });

  // Interview clips (About / Design philosophy): one plays at a time, and a clip pauses
  // once it's scrolled well out of view
  const clips = [...document.querySelectorAll('video[data-interview]')];
  clips.forEach((v) => v.addEventListener('play', () => clips.forEach((o) => { if (o !== v) o.pause(); })));
  if (clips.length) {
    const clipIo = new IntersectionObserver((entries) => entries.forEach((en) => {
      if (!en.isIntersecting) en.target.pause();
    }), { threshold: 0 });
    clips.forEach((v) => clipIo.observe(v));
  }

  // Portfolio filter: category and TCI / contracted chips
  const chips = [...document.querySelectorAll('[data-filter]')];
  const projects = [...document.querySelectorAll('[data-project]')];
  const count = document.querySelector('[data-filter-count]');
  const applyFilter = (value) => {
    let shown = 0;
    projects.forEach((p) => {
      const match = value === 'all' || p.dataset.category === value || p.dataset.status === value;
      p.classList.toggle('is-filtered', !match);
      if (match) shown++;
    });
    chips.forEach((c) => c.setAttribute('aria-pressed', String(c.dataset.filter === value)));
    // No total for the unfiltered view: the portfolio is a selection, not a complete list
    if (count) count.textContent = value === 'all' ? '' : `${shown} project${shown === 1 ? '' : 's'}`;
  };
  chips.forEach((chip) => chip.addEventListener('click', () => {
    applyFilter(chip.dataset.filter);
    // Keep the filter in the address so coming back from a project page keeps it
    const hash = chip.dataset.filter === 'all' ? '' : `#${chip.dataset.filter}`;
    history.replaceState(history.state, '', location.pathname + location.search + hash);
  }));
  if (chips.length) {
    const fromHash = location.hash.slice(1);
    applyFilter(chips.some((c) => c.dataset.filter === fromHash) ? fromHash : 'all');
  }

  // Enquiry form (contacts.html). Arriving from a service page (?service=…) pre-selects
  // that service. With a form service endpoint (Formspree) in the action it sends in the
  // background and shows a thank-you; otherwise it opens the visitor's email app with the
  // enquiry written out.
  const form = document.querySelector('[data-enquiry]');
  if (form) {
    const status = form.querySelector('[data-form-status]');
    const done = document.querySelector('[data-form-done]');
    const button = form.querySelector('[type="submit"]');
    const phone = '+61 432 043 608';

    // One question at a time: tapping an answer moves on, Back steps back
    const steps = [...form.querySelectorAll('[data-step]')];
    const stepCount = form.querySelector('[data-step-count]');
    const progress = form.querySelector('[data-progress-bar]');
    const fields = (step) => [...step.querySelectorAll('input, textarea')].filter((el) => !el.closest('[aria-hidden="true"]'));
    const isValid = (step) => fields(step).every((el) => el.checkValidity());
    const report = (step) => fields(step).every((el) => el.checkValidity() || (el.reportValidity(), false));
    let current = 0;
    let autoTimer;
    form.noValidate = true; // each step is checked as you leave it

    const label = (step) => {
      const btn = step.querySelector('[data-next-step][data-skip]');
      if (btn) btn.firstChild.textContent = step.querySelector('input:checked') ? 'Next ' : 'Skip ';
    };
    const show = (i, focus = true) => {
      clearTimeout(autoTimer); // pressing Back right after an answer cancels the move on
      current = Math.max(0, Math.min(steps.length - 1, i));
      steps.forEach((s, n) => s.classList.toggle('is-active', n === current));
      stepCount.textContent = `Step ${current + 1} of ${steps.length}`;
      progress.style.width = `${((current + 1) / steps.length) * 100}%`;
      label(steps[current]);
      if (!focus) return;
      steps[current].focus({ preventScroll: true });
      const top = form.getBoundingClientRect().top;
      if (top < 0 || top > innerHeight * 0.5) form.scrollIntoView({ block: 'start' });
    };
    const next = () => report(steps[current]) && show(current + 1);

    form.addEventListener('click', (e) => {
      if (e.target.closest('[data-next-step]')) next();
      else if (e.target.closest('[data-back]')) show(current - 1);
    });
    // A tap or click on an answer moves straight on; keyboard users pick with the
    // arrow keys and then press Next, so arrowing through options doesn't skip ahead
    let pointerAt = 0;
    form.addEventListener('pointerdown', () => (pointerAt = performance.now()));
    form.addEventListener('change', (e) => {
      const step = steps[current];
      if (e.target.type !== 'radio' || !step.contains(e.target)) return;
      label(step);
      if (step.hasAttribute('data-auto') && performance.now() - pointerAt < 1500) {
        clearTimeout(autoTimer);
        autoTimer = setTimeout(() => show(current + 1), 300);
      }
    });
    form.addEventListener('keydown', (e) => {
      if (e.key === 'Enter' && e.target.matches('input') && current < steps.length - 1) {
        e.preventDefault();
        next();
      }
    });

    // Arriving from a service page (?service=…) answers the first question for you
    const pre = new URLSearchParams(location.search).get('service');
    const preset = pre && form.querySelector(`[data-service="${CSS.escape(pre)}"]`);
    if (preset) preset.checked = true;
    show(preset ? 1 : 0, false);

    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      if (current < steps.length - 1) return void next();
      const missing = steps.findIndex((s) => !isValid(s));
      if (missing !== -1) {
        show(missing);
        report(steps[missing]);
        return;
      }
      const data = new FormData(form);
      if (data.get('_gotcha')) return; // spam bots fill the hidden field
      status.textContent = '';
      const endpoint = form.getAttribute('action') || '';

      if (endpoint.startsWith('https://')) {
        const label = button.innerHTML;
        button.disabled = true;
        button.textContent = 'Sending…';
        try {
          const res = await fetch(endpoint, { method: 'POST', body: data, headers: { Accept: 'application/json' } });
          if (!res.ok) throw new Error(`HTTP ${res.status}`);
          finish();
        } catch {
          status.textContent = `Sorry, your enquiry didn’t send. Please try again, or call ${phone} or email admin@tci.land.`;
          button.disabled = false;
          button.innerHTML = label;
        }
        return;
      }

      // No form service yet: hand the enquiry to the visitor's email app
      const lines = [];
      for (const [key, value] of data) if (!key.startsWith('_') && String(value).trim()) lines.push(`${key}: ${value}`);
      const subject = form.elements._subject?.value || 'Site inspection enquiry';
      const mailto = `mailto:admin@tci.land?subject=${encodeURIComponent(subject)}&body=${encodeURIComponent(lines.join('\n'))}`;
      const again = done.querySelector('[data-mail-again]');
      if (again) again.href = mailto;
      finish(true);
      location.href = mailto;
    });

    // Swap the form for the thank-you panel
    function finish(viaMail = false) {
      const sent = done.querySelector('[data-done-sent]');
      const mail = done.querySelector('[data-done-mail]');
      if (sent) sent.hidden = viaMail;
      if (mail) mail.hidden = !viaMail;
      form.hidden = true;
      done.hidden = false;
      done.focus({ preventScroll: true });
      done.scrollIntoView({ block: 'center', behavior: matchMedia('(prefers-reduced-motion: reduce)').matches ? 'auto' : 'smooth' });
      if (window.gtag) window.gtag('event', 'generate_lead', { form: 'site_inspection', method: viaMail ? 'email_app' : 'form' });
    }
  }
})();
