// The star on the home page in small dots, a slow light going through it. The dots replace the drawn star once they stand; without this file it stays as it was.
(() => {
  const box = document.querySelector('.top .logo'), svg = box?.querySelector('svg'), star = svg?.querySelector('path'); if (!star || !window.Path2D) return
  const shape = new Path2D(star.getAttribute('d')), R = 87, c = document.createElement('canvas'), x = c.getContext('2d'), still = matchMedia('(prefers-reduced-motion: reduce)')
  const hash = (a, b) => { const s = Math.sin(a * 127.1 + b * 311.7) * 43758.5453; return s - Math.floor(s) }, ease = f => f * f * (3 - 2 * f), mix = (a, b, f) => a + (b - a) * f
  const noise = (a, b) => { const i = Math.floor(a), j = Math.floor(b), f = ease(a - i), g = ease(b - j); return mix(mix(hash(i, j), hash(i + 1, j), f), mix(hash(i, j + 1), hash(i + 1, j + 1), f), g) }
  const cloud = (a, b) => .55 * noise(a, b) + .3 * noise(a * 2.1 + 3.7, b * 2.1 + 3.7) + .15 * noise(a * 4.3 + 9.1, b * 4.3 + 9.1)
  let dots = [], seen = true, last = 0
  const set = () => { // which dots stand on the star, and how much of each: from the shape itself, so they are right at every size
    const s = svg.getBoundingClientRect(), b = box.getBoundingClientRect(), z = s.width / svg.viewBox.baseVal.width; if (!z) return
    const w = 2 * R * z, dpr = Math.min(3, devicePixelRatio || 1), step = Math.max(w / 36, Math.min(2.5, 3.5 / dpr))
    c.width = c.height = Math.round(w * dpr); c.style.cssText = `position:absolute;pointer-events:none;width:${w}px;height:${w}px;left:${s.left - b.left + (-R - svg.viewBox.baseVal.x) * z}px;top:${s.top - b.top + (-R - svg.viewBox.baseVal.y) * z}px`
    x.setTransform(1, 0, 0, 1, 0, 0); dots = []
    for (let v = step / 2; v < w; v += step) for (let u = step / 2; u < w; u += step) {
      let n = 0; for (const p of [-.33, 0, .33]) for (const q of [-.33, 0, .33]) n += x.isPointInPath(shape, (u + p * step) / z - R, (v + q * step) / z - R)
      if (n > 2) dots.push([u, v, n / 9 * step / 2]) }
    x.setTransform(dpr, 0, 0, dpr, 0, 0); draw(last)
  }
  const draw = t => { x.clearRect(0, 0, c.width, c.height); x.fillStyle = '#f6f6f6'; x.beginPath()
    for (const [u, v, r] of dots) { const l = r * Math.min(1, .58 + .85 * cloud(u / 26 - t * .22, v / 26 - t * .06)); x.moveTo(u + l, v); x.arc(u, v, l, 0, 6.2832) }
    x.fill() }
  const run = now => { if (!seen || still.matches) return; if (now / 1000 - last > .03) draw(last = now / 1000); requestAnimationFrame(run) }
  if (getComputedStyle(box).position === 'static') box.style.position = 'relative'
  box.append(c); set(); if (!dots.length) return c.remove()
  star.style.visibility = 'hidden'; const pane = box.querySelector('i'); if (pane) pane.style.clipPath = 'inset(0 0 0 18%)' // the glass behind the drawn star
  new ResizeObserver(set).observe(box)
  new IntersectionObserver(([e]) => { const was = seen; seen = e.isIntersecting; if (seen && !was) requestAnimationFrame(run) }).observe(box); still.addEventListener('change', () => requestAnimationFrame(run)); requestAnimationFrame(run)
})()
