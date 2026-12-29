// the home page: the film's still and button, the line over the website, pieces that move only while they are seen
{
  const one = (s, el = document) => el.querySelector(s), all = (s, el = document) => [...el.querySelectorAll(s)]
  const still = new URLSearchParams(location.search).has('still') || matchMedia('(prefers-reduced-motion:reduce)').matches
  // film: a still until it is pressed, then from the beginning, with the browser's own controls
  const box = one('.player'), film = box && one('video', box)
  if (box) {
    // it plays by itself, without sound, while it is seen; a click stops it and brings the browser's own controls
    film.dataset.hold = ''; film.loop = true; const play = one('.play', box), go = () => { box.classList.add('on'); film.play().catch(() => box.classList.remove('on')) }
    play.onclick = () => { film.controls = true; go(); film.focus() }
    film.onclick = () => { if (!film.controls) { film.controls = true; film.pause() } }
    if (!still) new IntersectionObserver(es => { if (film.controls) return; es.at(-1).isIntersecting ? go() : film.pause() }, { threshold: .4 }).observe(box)
  }
  // something runs only while it is seen, and goes on when it is seen again; a hand on it stops it for `rest` ms
  const loop = (el, tick, at = .4) => { let on = false, last = 0, t = 0; const step = now => { if (!on) return; t += Math.max(0, Math.min(50, now - last)); last = now; tick(t, dt => { t = dt }); requestAnimationFrame(step) }
    new IntersectionObserver(es => { const see = es.at(-1).isIntersecting; if (see && !on) { on = true; last = performance.now(); requestAnimationFrame(step) } else if (!see) on = false }, { threshold: at }).observe(el) }
  const ease = p => p * p * (3 - 2 * p), clamp = v => Math.min(1, Math.max(0, v))
  // the line: glass comes from the left. A website starts nearly done, the last piece finishes by itself, then the next website. The hand can pull it back
  all('.cmp').forEach(c => {
    const r = one('input', c), tabs = all('[role=tab]', c), top = all('.row b', c), adr = one('.adr span', c), site = one('.site', c), LONG = 6500; let mine = 0, at = 0, base = 0, now = 0
    const set = v => { c.style.setProperty('--x', v + '%'); site.classList.toggle('done', v > 99.2); r.value = v }
    const pick = i => { at = i; tabs.forEach((x, k) => { const on = k === i; x.setAttribute('aria-selected', on); x.tabIndex = on ? 0 : -1; x.style.setProperty('--p', 0); one('#' + x.getAttribute('aria-controls'), c).hidden = !on }); top.forEach((x, k) => x.classList.toggle('on', k === i)); adr.textContent = top[i].dataset.url }
    tabs.forEach((t, i) => { t.onclick = () => { pick(i); base = now; mine = 0 }; t.onkeydown = e => { const d = { ArrowRight: 1, ArrowLeft: -1 }[e.key]; if (d) { pick((i + d + tabs.length) % tabs.length); tabs[at].focus(); base = now } } })
    // it follows the page: as the website comes to you it is as it is, in the middle of the screen it is all glass, and going away it is itself again
    const seen = () => { if (mine > performance.now()) return; const b = site.getBoundingClientRect(), off = Math.abs(b.top + b.height / 2 - innerHeight / 2) / innerHeight; set(100 * (1 - ease(clamp((off - .1) / .3)))) }
    r.oninput = () => { mine = performance.now() + 6000; set(+r.value) }; still ? set(100) : (addEventListener('scroll', seen, { passive: true }), addEventListener('resize', seen), seen())
  })
  // three wishes: the words come, then the desktop does it. Each stays done until the round begins again; a name under it goes there
  all('.wish1').forEach(b => { const s = one('.ais', b), names = all('.steps button', b), clock = one('.tmr b', b), LONG = 4600; let base = 0, now = 0
    const show = (k, done) => { if (+s.dataset.say !== k) s.dataset.say = k; const n = k + (done ? 1 : 0); if (+s.dataset.n !== n) s.dataset.n = n; names.forEach((x, i) => x.classList.toggle('on', i === k)) }
    names.forEach((x, k) => x.onclick = () => { base = now - k * LONG; show(k, still) }); show(2, true)
    if (!still) loop(s, t => { now = t; const r = (t - base) % (LONG * 3 + 1400), k = Math.min(2, Math.floor(r / LONG)), in_ = r - k * LONG; show(k, in_ > 1700); const left = 1500 - Math.max(0, Math.floor((in_ - 1700) / 1000)) * (k === 2); clock.textContent = Math.floor(left / 60) + ':' + String(left % 60).padStart(2, '0') })
  })
  // the desk and its small copy: the Glass slider goes to and fro for as long as it is seen
  const sway = (t, long = 9000) => .5 - .42 * Math.cos(t / long * Math.PI * 2)
  const desk = one('.desk'), glass = desk && one('.live input', desk)
  if (desk) {
    const set = v => { desk.style.setProperty('--v', v + '%'); desk.style.setProperty('--k', v / 100); glass.value = v }; let mine = 0, now = 0
    glass.oninput = () => { mine = now + 6000; set(+glass.value) }
    if (!still) loop(desk, t => { now = t; if (t > mine) { const to = 100 * sway(t), v = +desk.style.getPropertyValue('--v').slice(0, -1); set(mine && Math.abs(to - v) > 2 ? v + (to - v) * .06 : to) } })
  }
  all('.shs').forEach(s => still || loop(s, t => s.style.setProperty('--k', sway(t, 7000))))
  // the shell: from part to part; a name under it goes there and stays a while
  all('.shell1').forEach(b => { const s = one('.stg', b), names = all('.steps button', b), LONG = 3200; let at = 0, base = 0, now = 0, hold = LONG
    const go = i => { at = i; s.dataset.step = i; names.forEach((n, k) => { n.classList.toggle('on', k === i); n.style.setProperty('--p', 0) }) }
    names.forEach((n, i) => n.onclick = () => { go(i); base = now; hold = 9000 }); go(still ? 2 : 0); if (still) return
    loop(s, t => { now = t; const p = (t - base) / hold; if (p >= 1) { base = t; hold = LONG; go((at + 1) % names.length) } else names[at].style.setProperty('--p', p) }) })
  // windows: four tabs → one to the side → one under it → tabs again; the keys that do it stand below
  all('.lay').forEach(l => { if (still) return; const T = [[0, 0], [1500, 0, 0], [1850, 1], [2900, 1, 1], [3250, 2], [7600, 2, 2], [7950, 0]]
    l.dataset.step = 0; loop(l, t => { const s = T.findLast(x => x[0] <= t % 8600); l.dataset.step = s[1]; if (s.length > 2) l.dataset.key = s[2]; else if (t % 8600 - s[0] > 500) delete l.dataset.key }) })
  // the stack: it leans back, and comes forward
  all('.stk').forEach(s => { if (still) return; s.dataset.step = 0; loop(s, t => { const v = t % 5200 > 1300 && t % 5200 < 3700 ? '5' : '0'; if (s.dataset.step !== v) s.dataset.step = v }) })
  const run = new IntersectionObserver(es => es.forEach(e => e.target.classList.toggle('run', e.isIntersecting && !still)), { threshold: .35 }); all('.sc').forEach(s => run.observe(s))
}
