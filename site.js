// The page itself: the wallpaper of the section in view, films that rest off screen, copy buttons.
const $ = (s, el = document) => el.querySelector(s), $$ = (s, el = document) => [...el.querySelectorAll(s)]
const calm = matchMedia('(prefers-reduced-motion:reduce)').matches

// ---- wallpapers. The next one is fetched while the one before it shows
const grounds = Object.fromEntries($$('.grounds>*').map(i => [i.dataset.name, i])), sections = $$('[data-ground]')
const fetched = i => { if (i?.dataset.src) { i.srcset = i.dataset.srcset; i.src = i.dataset.src; i.removeAttribute('data-src') } return i }
const show = name => { fetched(grounds[name]); Object.values(grounds).forEach(i => { const on = i.dataset.name === name; i.classList.toggle('on', on); if (i.play) on && !calm ? i.play().catch(() => {}) : i.pause() }) }
let shown = ''
const settle = () => {
  const mid = innerHeight * .55, i = Math.max(0, sections.findLastIndex(s => s.getBoundingClientRect().top < mid)), name = sections[i]?.dataset.ground
  if (name && name !== shown) { show(shown = name); setTimeout(() => fetched(grounds[sections[i + 1]?.dataset.ground]), 600) }
}
let due = 0
const fade = () => $('.bar')?.classList.toggle('off', scrollY > 24); fade(); addEventListener('scroll', fade, { passive: true }) // the bar gets its fade once the page moves
addEventListener('scroll', () => { due ||= requestAnimationFrame(() => { due = 0; settle() }) }, { passive: true })
settle()

// ---- films: play in view, rest outside; with reduced motion they wait for a click
const films = new IntersectionObserver(es => es.forEach(({ target: v, isIntersecting: on }) => on && !calm ? v.play().catch(() => {}) : v.pause()), { rootMargin: '80px' })
$$('video').forEach(v => { if ('boot' in v.dataset && !calm && !matchMedia('(max-width:760px)').matches) return; if (calm && !('quiet' in v.dataset)) { v.autoplay = false; v.controls = true } if (!('hold' in v.dataset)) films.observe(v) })

document.addEventListener('click', e => {
  const b = e.target.closest('[data-copy]'); if (!b) return
  const c = $('code', b.parentNode)
  navigator.clipboard.writeText(c.textContent).then(() => b.classList.add('ok'), () => getSelection().selectAllChildren(c)).then(() => setTimeout(() => b.classList.remove('ok'), 1500))
})


// ---- the design sheet turns once from light to dark
const once = new IntersectionObserver(es => es.forEach(e => { if (e.isIntersecting) { once.unobserve(e.target); setTimeout(() => e.target.dataset.mode = 'dark', calm ? 0 : 1100) } }), { rootMargin: '-45% 0px -45%' })
$$('[data-once]').forEach(s => once.observe(s))

// ---- the laptop: closed at the top of the page, open one and a half screens further down; then the machine starts
const mac = $('.hero[data-frames]'), small = matchMedia('(max-width:760px)').matches
if (mac && calm) $('video', mac).poster = 'shot/lake.webp' // nothing moves: show the desktop, not a login that never ends
if (mac && !calm && !small) {
  mac.classList.add('turns')
  const n = +mac.dataset.frames, base = $('.still', mac).src.replace(/\d+\.webp$/, ''), c = $('canvas', mac), x = c.getContext('2d'), film = $('video', mac), say = $('.say', mac), box = $('.mac', mac), shows = $('.shows', mac), pics = []
  let at = -1, now = 0, run = false
  const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), ease = v => v * v * (3 - 2 * v)
  const load = i => pics[i] ? pics[i].done : (pics[i] = Object.assign(new Image(), { src: `${base}${String(i).padStart(2, '0')}.webp` }), pics[i].done = pics[i].decode().then(() => { pics[i].ok = true; draw(true) }, () => {}))
  const nearest = i => { for (let d = 0; d < n; d++) for (const k of [i - d, i + d]) if (pics[k]?.ok) return k; return -1 }
  const draw = again => { const k = nearest(Math.round(clamp((now - .08) / .8) * (n - 1))); if (k < 0 || k === at && !again) return; at = k; x.clearRect(0, 0, c.width, c.height); x.drawImage(pics[k], 0, 0) }
  // the film's box lies on whole pixels of the screen; the laptop is placed so that its own screen fits that box exactly. Otherwise the picture jumps when the film starts
  const fit = () => {
    const d = devicePixelRatio || 1; box.style.width = box.style.marginLeft = ''
    const full = box.parentNode.clientWidth * d, W = Math.round(box.getBoundingClientRect().width * d), H = Math.round(W * 1113 / 1600), l = Math.round(.08765 * W), t = Math.round(.06022 * H), w = W - 2 * l, h = Math.round(.66688 * H), px = v => v / d + 'px'
    box.style.width = px(W); box.style.marginLeft = px(Math.round((full - W) / 2) - full / 2); Object.assign(shows.style, { left: px(l), top: px(t), width: px(w), height: px(h), right: 'auto' })
    const dw = w / .8247, dh = h / .66688; Object.assign(c.style, { width: '1600px', height: '1113px', transformOrigin: '0 0', transform: `matrix(${dw / 1600 / d},0,0,${dh / 1113 / d},${(l - .08765 * dw) / d},${(t - .06022 * dh) / d})` })
  }
  const place = () => {
    const H = innerHeight, h = box.offsetHeight, t = ease(clamp((now - .05) / .8)), low = -h * .985, high = h > H * .95 ? -H * .97 - h * .045 : -(H + h) / 2 // closed: its shadow at the lower edge. open: the lid just under the upper edge
    const d = devicePixelRatio || 1; box.style.transform = `translateY(${Math.round((low + (high - low) * t) * d) / d}px)`
    const s = clamp(now / .3); say.style.opacity = 1 - s; say.style.transform = `translateY(${-s * 12}vh)`; say.style.visibility = s === 1 ? 'hidden' : ''
    const open = now > .9; if (open !== mac.classList.contains('open')) { mac.classList.toggle('open', open); if (open) { film.currentTime = 0; film.play().catch(() => {}) } else film.pause() }
    draw()
  }
  const goal = () => clamp(-mac.getBoundingClientRect().top / (mac.offsetHeight - innerHeight))
  const tick = () => { const g = goal(); now += (g - now) * .22; if (Math.abs(g - now) < .0006) { now = g; run = false } else requestAnimationFrame(tick); place() }
  const wake = () => { if (!run) { run = true; requestAnimationFrame(tick) } }
  fit(); now = goal(); load(0).then(() => { place(); setTimeout(() => mac.classList.add('live'), 60); const rest = async () => { for (const i of [n - 1, ...Array(n).keys()]) await load(i) }; document.readyState === 'complete' ? rest() : addEventListener('load', rest) })
  addEventListener('scroll', wake, { passive: true }); addEventListener('resize', () => { fit(); now = goal(); place() }); place()
}

// docs on a phone: the list of pages starts closed, the text comes first
if (matchMedia('(max-width:760px)').matches) $$('.side details').forEach(d => d.open = false)
