// Browser-side behaviour for every page: smooth scrolling (Lenis), the one orchestrated
// page-load (GSAP SplitText), the scroll-drawn delivery route on the landing page, and
// motion that answers what the user does (toasts, buttons, counters, confirmations).
// Motion tokens follow the VectorLab rules: 100/150/200/300 ms, ease-out in, ease-in out,
// transform and opacity only, and everything respects prefers-reduced-motion.
import Lenis from 'lenis';
import { gsap } from 'gsap';
import { ScrollTrigger } from 'gsap/ScrollTrigger';
import { SplitText } from 'gsap/SplitText';

gsap.registerPlugin(ScrollTrigger, SplitText);

const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches;
const EASE_OUT = 'expo.out';
const $$ = (sel, root = document) => Array.from(root.querySelectorAll(sel));

// ------------------------------------------------------------------ smooth scrolling
let lenis = null;
if (!reduce) {
  lenis = new Lenis({ lerp: 0.12, smoothWheel: true, anchors: { offset: -90 }, allowNestedScroll: true, stopInertiaOnNavigate: true });
  lenis.on('scroll', ScrollTrigger.update);
  gsap.ticker.add(time => lenis.raf(time * 1000));
  gsap.ticker.lagSmoothing(0);
  window.lenis = lenis;
}

// ------------------------------------------------------------------ the one load sequence
// Headlines marked data-split rise line by line out of a mask, once, when the page opens.
document.fonts.ready.then(() => {
  document.documentElement.classList.add('fonts-ready');
  if (reduce) return;
  $$('[data-split]').forEach((el, i) => {
    const split = SplitText.create(el, { type: 'lines', mask: 'lines', linesClass: 'split-line' });
    gsap.from(split.lines, { yPercent: 110, duration: 0.3, stagger: 0.08, ease: EASE_OUT, delay: 0.05 + i * 0.1 });
  });
  // Supporting elements of the hero follow the headline.
  const after = $$('[data-after-split]');
  if (after.length) gsap.from(after, { opacity: 0, y: 8, duration: 0.3, stagger: 0.06, ease: EASE_OUT, delay: 0.35 });
});

// ------------------------------------------------------------------ landing: the delivery route
// A real sequence (Placed → Assigned → Picked up → Delivered), so the path draws as you scroll
// and each stop lights up when the rider reaches it.
const route = document.querySelector('[data-route]');
if (route) {
  const path = route.querySelector('.route-path');
  const stops = $$('.route-stop', route);
  const rider = route.querySelector('.route-rider');
  const length = path.getTotalLength();
  path.style.strokeDasharray = `${length}`;
  path.style.strokeDashoffset = reduce ? '0' : `${length}`;
  if (reduce) {
    stops.forEach(s => s.classList.add('is-reached'));
  } else {
    const at = p => {
      const pt = path.getPointAtLength(length * p);
      rider.setAttribute('transform', `translate(${pt.x} ${pt.y})`);
      stops.forEach((s, i) => s.classList.toggle('is-reached', p >= i / (stops.length - 1) - 0.02));
    };
    at(0);
    gsap.to(path, {
      strokeDashoffset: 0, ease: 'none',
      scrollTrigger: { trigger: route, start: 'top 70%', end: 'bottom 55%', scrub: 0.6, onUpdate: self => at(self.progress) }
    });
  }
}

// ------------------------------------------------------------------ numbers count up once when seen
const counters = $$('[data-count]');
if (counters.length) {
  const io = new IntersectionObserver(entries => {
    entries.forEach(e => {
      if (!e.isIntersecting) return;
      io.unobserve(e.target);
      const el = e.target;
      const to = Number(el.dataset.count);
      const decimals = Number(el.dataset.decimals || 0);
      const prefix = el.dataset.prefix || '';
      const fmt = v => prefix + v.toLocaleString('en-US', { minimumFractionDigits: decimals, maximumFractionDigits: decimals });
      if (reduce || !Number.isFinite(to)) { el.textContent = fmt(to); return; }
      const obj = { v: 0 };
      const tw = gsap.to(obj, { v: to, duration: 0.8, ease: 'power3.out', onUpdate: () => { el.textContent = fmt(obj.v); }, onComplete: () => { el.textContent = fmt(to); } });
      setTimeout(() => { if (tw.progress() < 1) { tw.kill(); el.textContent = fmt(to); } }, 2500);
    });
  }, { threshold: 0.4 });
  counters.forEach(c => io.observe(c));
}

// ------------------------------------------------------------------ messages (toasts)
// Success and info messages leave by themselves after 6 seconds (a thin bar shows the time);
// errors stay until the user closes them, because they explain what to fix.
$$('.flash').forEach(f => {
  const close = () => { f.classList.add('is-leaving'); setTimeout(() => f.remove(), 150); };
  f.querySelector('[data-dismiss]')?.addEventListener('click', close);
  if (!f.classList.contains('flash-error')) {
    let timer = setTimeout(close, 6000);
    f.addEventListener('mouseenter', () => { clearTimeout(timer); f.classList.add('is-paused'); });
    f.addEventListener('mouseleave', () => { f.classList.remove('is-paused'); timer = setTimeout(close, 2500); });
  }
});

// ------------------------------------------------------------------ confirmations
// Actions that cannot be undone (forms with data-confirm) ask first and say what will happen.
const dialog = document.getElementById('confirm');
let pending = null;
// "{customer_id}" in a confirmation is replaced by the label the user picked in that field,
// so the dialog names the exact record ("Youssef Amin will be blacklisted…").
function fillPicked(text, form) {
  return text.replace(/\{(\w+)\}/g, (m, name) => {
    const f = form.elements[name];
    if (!f) return m;
    const label = f.tagName === 'SELECT' ? f.options[f.selectedIndex]?.text : f.value;
    return (label || '').replace(/\s*\(@.*$/, '').trim();
  });
}
function openConfirm(form) {
  pending = form;
  dialog.querySelector('#confirm-text').textContent = fillPicked(form.getAttribute('data-confirm'), form);
  dialog.querySelector('#confirm-title span').textContent = fillPicked(form.getAttribute('data-confirm-title') || 'Are you sure?', form);
  dialog.querySelector('[data-ok]').textContent = form.getAttribute('data-confirm-ok') || 'Yes, continue';
  dialog.showModal();
  lenis?.stop();
}
function closeConfirm() { dialog.close(); lenis?.start(); }
if (dialog) {
  dialog.querySelector('[data-cancel]').addEventListener('click', () => { pending = null; closeConfirm(); });
  dialog.addEventListener('cancel', () => { pending = null; lenis?.start(); });
  dialog.querySelector('[data-ok]').addEventListener('click', () => {
    if (!pending) return;
    const form = pending;
    form.dataset.confirmed = '1';
    closeConfirm();
    form.requestSubmit ? form.requestSubmit() : form.submit();
  });
}

document.addEventListener('submit', e => {
  const form = e.target;
  if (form.hasAttribute('data-confirm') && form.dataset.confirmed !== '1') {
    if (!form.checkValidity()) return;
    e.preventDefault();
    openConfirm(form);
    return;
  }
  // The pressed button shows that the request is on its way (and cannot be sent twice).
  if (form.method && form.method.toLowerCase() === 'post') {
    const btn = e.submitter || form.querySelector('button[type=submit], button:not([type])');
    if (btn) { btn.classList.add('is-busy'); setTimeout(() => { btn.disabled = true; }, 0); }
  }
}, true);

// Coming back with the browser's Back button restores the page from memory: make its buttons usable again.
window.addEventListener('pageshow', e => {
  if (!e.persisted) return;
  $$('.btn.is-busy').forEach(b => { b.classList.remove('is-busy'); b.disabled = false; });
  $$('form[data-confirmed]').forEach(f => delete f.dataset.confirmed);
  document.querySelector('.receipt')?.classList.remove('is-updating');
});

// ------------------------------------------------------------------ small helpers kept from before
document.addEventListener('click', e => {
  if (e.target.closest('[data-toggle-nav]')) document.body.classList.toggle('nav-open');
  else if (document.body.classList.contains('nav-open') && !e.target.closest('.rail')) document.body.classList.remove('nav-open');
});

// Sections that depend on a choice: <div data-show-when="field=value|value2">.
function sync() {
  $$('[data-show-when]').forEach(el => {
    const [name, values] = el.getAttribute('data-show-when').split('=');
    const form = el.closest('form') || document;
    const input = form.querySelector(`[name="${name}"]:checked`) || form.querySelector(`select[name="${name}"], input[name="${name}"]:not([type=radio])`);
    const on = !!input && values.split('|').includes(input.value);
    el.classList.toggle('hidden', !on);
    $$('input, select, textarea', el).forEach(f => {
      if (f.dataset.req === undefined) f.dataset.req = f.required ? '1' : '0';
      f.required = on && f.dataset.req === '1';
      f.disabled = !on;
    });
  });
}
document.addEventListener('change', sync);
sync();

// Forms that refresh their page when a choice changes (the checkout preview).
document.addEventListener('change', e => {
  const f = e.target.closest('form[data-auto]');
  if (f) { document.querySelector('.receipt')?.classList.add('is-updating'); f.submit(); }
});

// ------------------------------------------------------------------ field errors (VectorLab forms)
// A field is checked when the user leaves it; its message clears as soon as they edit it again.
function labelOf(f) {
  const l = f.id && document.querySelector(`label[for="${f.id}"]`);
  return l ? l.childNodes[0].textContent.trim() : 'This field';
}
function messageFor(f) {
  const v = f.validity;
  if (v.valueMissing) return f.tagName === 'SELECT' ? `Choose ${labelOf(f).toLowerCase()}.` : `${labelOf(f)} is required.`;
  if (f.dataset.digits && (v.patternMismatch || v.tooShort)) return `Enter exactly ${f.dataset.digits} digits.`;
  if (v.typeMismatch && f.type === 'email') return 'Enter an email like name@mail.com.';
  if (v.rangeUnderflow) return `${labelOf(f)} must be at least ${f.min}.`;
  if (v.rangeOverflow) return `${labelOf(f)} must be at most ${f.max}.`;
  if (v.stepMismatch) return `${labelOf(f)} must be a whole number${f.step && f.step !== '1' ? ' or have at most 2 decimals' : ''}.`;
  return f.validationMessage;
}
function errorEl(f) {
  let m = f.parentElement.querySelector(`.field-error[data-for="${f.name}"]`);
  if (!m) {
    m = document.createElement('span');
    m.className = 'field-error';
    m.dataset.for = f.name;
    m.id = `err-${f.id || f.name}`;
    m.setAttribute('role', 'alert');
    f.insertAdjacentElement('afterend', m);
  }
  return m;
}
function checkField(f) {
  if (!f.willValidate || f.type === 'hidden') return;
  if (f.checkValidity()) return clearField(f);
  const m = errorEl(f);
  m.textContent = messageFor(f);
  f.setAttribute('aria-invalid', 'true');
  f.setAttribute('aria-describedby', m.id);
}
function clearField(f) {
  const m = f.parentElement && f.parentElement.querySelector(`.field-error[data-for="${f.name}"]`);
  if (m) m.remove();
  f.removeAttribute('aria-invalid');
}
document.addEventListener('focusout', e => {
  const f = e.target;
  if (f.matches && f.matches('.field input, .field select, .field textarea') && (f.value !== '' || f.dataset.visited)) checkField(f);
});
document.addEventListener('focusin', e => { if (e.target.matches && e.target.matches('.field input, .field textarea')) e.target.dataset.visited = '1'; });
document.addEventListener('input', e => { if (e.target.getAttribute && e.target.getAttribute('aria-invalid')) clearField(e.target); });
document.addEventListener('invalid', e => checkField(e.target), true);

// ------------------------------------------------------------------ start page: "I'm here to …"
// Picking a sentence shows the login form of that account type (click, or arrow keys).
const roleBox = document.querySelector('[data-roles]');
if (roleBox) {
  roleBox.classList.add('js-roles');
  const tabs = $$('.role-say', roleBox);
  const panels = $$('.role-panel', roleBox);
  const pick = key => {
    tabs.forEach(t => { const on = t.dataset.role === key; t.setAttribute('aria-selected', String(on)); t.tabIndex = on ? 0 : -1; });
    panels.forEach(p => {
      const on = p.id === `panel-${key}`;
      if (on && !p.classList.contains('is-current')) {
        p.classList.add('is-current');
        if (!reduce) gsap.fromTo(p, { opacity: 0, y: 14 }, { opacity: 1, y: 0, duration: 0.35, ease: EASE_OUT });
      } else if (!on) {
        p.classList.remove('is-current');
      }
    });
  };
  tabs.forEach((t, i) => {
    t.tabIndex = i === 0 ? 0 : -1;
    t.addEventListener('click', () => pick(t.dataset.role));
    t.addEventListener('keydown', e => {
      const step = e.key === 'ArrowDown' || e.key === 'ArrowRight' ? 1 : e.key === 'ArrowUp' || e.key === 'ArrowLeft' ? -1 : 0;
      if (!step) return;
      e.preventDefault();
      const next = tabs[(i + step + tabs.length) % tabs.length];
      next.focus();
      pick(next.dataset.role);
    });
  });
}

// Show or hide a password while typing it.
document.addEventListener('click', e => {
  const b = e.target.closest('[data-pw]');
  if (!b) return;
  const input = document.getElementById(b.getAttribute('aria-controls'));
  if (!input) return;
  const show = input.type === 'password';
  input.type = show ? 'text' : 'password';
  b.textContent = show ? 'Hide' : 'Show';
  b.setAttribute('aria-pressed', String(show));
  input.focus();
});

// Digits only for phone and card fields.
document.addEventListener('input', e => {
  if (e.target.matches('[data-digits]')) e.target.value = e.target.value.replace(/\D/g, '').slice(0, Number(e.target.dataset.digits));
});

// ------------------------------------------------------------------ landing: doors follow the pointer
// A soft light follows the pointer across the four account doors (pointer devices only).
if (!reduce && window.matchMedia('(hover: hover)').matches) {
  $$('[data-spotlight]').forEach(el => {
    el.addEventListener('pointermove', e => {
      const r = el.getBoundingClientRect();
      el.style.setProperty('--mx', `${e.clientX - r.left}px`);
      el.style.setProperty('--my', `${e.clientY - r.top}px`);
    });
  });
  // Primary hero buttons lean slightly toward the pointer.
  $$('[data-magnetic]').forEach(el => {
    const xTo = gsap.quickTo(el, 'x', { duration: 0.3, ease: EASE_OUT });
    const yTo = gsap.quickTo(el, 'y', { duration: 0.3, ease: EASE_OUT });
    el.addEventListener('pointermove', e => {
      const r = el.getBoundingClientRect();
      xTo((e.clientX - r.left - r.width / 2) * 0.18);
      yTo((e.clientY - r.top - r.height / 2) * 0.3);
    });
    el.addEventListener('pointerleave', () => { xTo(0); yTo(0); });
  });
}

// Open the order the page was asked to show (#order-12) and scroll to it smoothly.
if (location.hash && /^#order-\d+$/.test(location.hash)) {
  const target = document.querySelector(location.hash);
  if (target) { target.open = true; setTimeout(() => (lenis ? lenis.scrollTo(target, { offset: -90 }) : target.scrollIntoView()), 50); }
}

// ================================================================== motion layer (GSAP + Lenis)
// Everything below is skipped for people who ask their system for reduced motion.
if (!reduce) {
  // ---- the menu highlight slides to the link under the pointer, and back to the current page
  const nav = document.querySelector('.nav');
  if (nav) {
    const bar = document.createElement('div');
    bar.className = 'nav-indicator';
    nav.prepend(bar);
    nav.classList.add('has-indicator');
    const active = nav.querySelector('a.active');
    const moveTo = (a, instant) => {
      if (!a) { gsap.to(bar, { opacity: 0, duration: 0.2 }); return; }
      gsap.to(bar, { y: a.offsetTop, height: a.offsetHeight, opacity: 1, duration: instant ? 0 : 0.3, ease: EASE_OUT });
    };
    moveTo(active, true);
    $$('a', nav).forEach(a => a.addEventListener('pointerenter', () => moveTo(a)));
    nav.addEventListener('pointerleave', () => moveTo(active));
  }

  // ---- content rises into place as it scrolls into view (cards, rows, menu items, orders)
  const risers = $$([
    '.content > .page-head', '.content .card', '.content .kpi', '.content details.order', '.content .notice',
    '.listing-item', '.menu-item', '.table tbody tr', '.part', '.route', '.route-stop', '.door', '.section-head'
  ].join(',')).filter(el => !el.closest('.receipt, .toasts, dialog'));
  if (risers.length) {
    gsap.set(risers, { opacity: 0, y: 18 });
    ScrollTrigger.batch(risers, {
      start: 'top 92%', once: true,
      onEnter: els => gsap.to(els, { opacity: 1, y: 0, duration: 0.6, ease: EASE_OUT, stagger: 0.05, overwrite: true })
    });
    // Safety net: content must never stay invisible. Whatever is on screen (or above it) and still
    // hidden after 1.5 s — a slow machine, a background tab, a closed panel — is simply shown.
    setTimeout(() => risers.forEach(el => {
      if (Number(getComputedStyle(el).opacity) < 1 && el.getBoundingClientRect().top < innerHeight) {
        gsap.killTweensOf(el);
        gsap.set(el, { opacity: 1, y: 0 });
      }
    }), 1500);
  }

  // ---- bars grow when they come into view
  $$('.bar > span').forEach(s => {
    gsap.from(s, { scaleX: 0, duration: 0.9, ease: EASE_OUT, scrollTrigger: { trigger: s, start: 'top 95%', once: true } });
  });

  // ---- every figure counts up (money keeps its "EGP" and two decimals)
  $$('.kpi .value:not([data-count]), .sum .line.total span:last-child').forEach(el => {
    const m = el.textContent.trim().match(/^(EGP\s)?([\d,]+)(\.\d+)?$/);
    if (!m) return;
    const to = Number((m[2] + (m[3] || '')).replace(/,/g, ''));
    const decimals = m[3] ? m[3].length - 1 : 0;
    const finalText = el.textContent;
    const obj = { v: 0 };
    const tween = gsap.to(obj, {
      v: to, duration: 1, ease: 'power3.out', scrollTrigger: { trigger: el, start: 'top 95%', once: true },
      onUpdate: () => { el.textContent = (m[1] || '') + obj.v.toLocaleString('en-US', { minimumFractionDigits: decimals, maximumFractionDigits: decimals }); },
      onComplete: () => { el.textContent = finalText; }
    });
    // A number must never be left half-counted (e.g. animation paused in a background tab).
    setTimeout(() => { if (tween.progress() > 0 && tween.progress() < 1) { tween.kill(); el.textContent = finalText; } }, 2500);
  });

  if (window.matchMedia('(hover: hover)').matches) {
    // ---- a soft light follows the pointer across panels
    $$('.content .card, .content .kpi, .content details.order, .door').forEach(el => {
      el.classList.add('glow');
      el.addEventListener('pointermove', e => {
        const r = el.getBoundingClientRect();
        el.style.setProperty('--gx', `${e.clientX - r.left}px`);
        el.style.setProperty('--gy', `${e.clientY - r.top}px`);
      });
    });
    // ---- small 3D tilt on figures, doors and the shop seal
    $$('.kpi, .door, .monogram.lg').forEach(el => {
      gsap.set(el, { transformPerspective: 800 });
      const rx = gsap.quickTo(el, 'rotationX', { duration: 0.4, ease: EASE_OUT });
      const ry = gsap.quickTo(el, 'rotationY', { duration: 0.4, ease: EASE_OUT });
      el.addEventListener('pointermove', e => {
        const r = el.getBoundingClientRect();
        ry(((e.clientX - r.left) / r.width - 0.5) * 8);
        rx(-((e.clientY - r.top) / r.height - 0.5) * 8);
      });
      el.addEventListener('pointerleave', () => { rx(0); ry(0); });
    });
    // ---- main buttons on the bands lean toward the pointer
    $$('.dusk .btn, .hero .btn').forEach(el => {
      if (el.hasAttribute('data-magnetic')) return;
      const xTo = gsap.quickTo(el, 'x', { duration: 0.3, ease: EASE_OUT });
      const yTo = gsap.quickTo(el, 'y', { duration: 0.3, ease: EASE_OUT });
      el.addEventListener('pointermove', e => {
        const r = el.getBoundingClientRect();
        xTo((e.clientX - r.left - r.width / 2) * 0.15);
        yTo((e.clientY - r.top - r.height / 2) * 0.25);
      });
      el.addEventListener('pointerleave', () => { xTo(0); yTo(0); });
    });
  }

  // ---- start page: endless marquee of zones and cuisines, and parallax on the hero
  $$('[data-marquee]').forEach(track => {
    track.insertAdjacentHTML('beforeend', track.innerHTML);
    const half = track.scrollWidth / 2;
    gsap.to(track, { x: -half, duration: half / 40, ease: 'none', repeat: -1 });
  });
  const hero = document.querySelector('.hero');
  if (hero) {
    gsap.to(hero.querySelector('.hero-inner'), { y: 120, opacity: 0.2, ease: 'none', scrollTrigger: { trigger: hero, start: 'top top', end: 'bottom top', scrub: true } });
    ScrollTrigger.create({
      trigger: hero, start: 'top top', end: 'bottom top', scrub: true,
      onUpdate: self => { const l = hero.querySelector('.gradient-layer'); if (l) l.style.transform = `scale(${1 + self.progress * 0.15})`; }
    });
  }

  // ---- order placed: a short burst of confetti in the platform colours
  const placed = $$('.flash-success').find(f => /was placed/.test(f.textContent));
  if (placed) {
    const burst = document.createElement('div');
    burst.className = 'burst';
    document.body.appendChild(burst);
    const colours = ['#F5B13D', '#FF6E9A', '#9D8CFF', '#3DD6B5', '#72AEFF'];
    for (let i = 0; i < 90; i++) {
      const p = document.createElement('i');
      p.style.background = colours[i % colours.length];
      burst.appendChild(p);
      gsap.fromTo(p, { x: innerWidth / 2, y: innerHeight * 0.55, rotation: 0, opacity: 1 }, {
        x: innerWidth / 2 + gsap.utils.random(-innerWidth * 0.45, innerWidth * 0.45),
        y: gsap.utils.random(-40, innerHeight * 0.3), rotation: gsap.utils.random(-540, 540),
        duration: gsap.utils.random(0.8, 1.3), ease: 'power3.out'
      });
      gsap.to(p, { y: '+=' + innerHeight, opacity: 0, duration: 1.6, delay: 1, ease: 'power2.in' });
    }
    setTimeout(() => burst.parentNode && burst.parentNode.removeChild(burst), 3200);
  }
}
