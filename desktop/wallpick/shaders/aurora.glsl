// Aurora — folded curtains over far mountains, mirrored in a still lake. Own work. One pass, no raymarching: a pixel is sky or water,
// never both, so the lake costs nothing extra. Slow by design: a fold takes minutes to cross.
#define T (iTime * 0.032)
const float SHORE = 0.735;
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n1(float x) { float i = floor(x), f = x - i; return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }
vec3 sky(float y) { // y top → bottom
  vec3 c = mix(vec3(.028, .030, .075), vec3(.050, .085, .165), smoothstep(0.0, .55, y));
  return mix(c, vec3(.150, .185, .255), smoothstep(.45, SHORE, y) * .8);
}
// one curtain: hem line folds back on itself; rays bunch where it turns towards you
vec3 curtain(vec2 p, float k, float base, float tall, float power) {
  float x = p.x + (base - p.y) * (p.x - .9) * .22;                    // rays lean outwards with height
  float fold = .11 * sin(1.9 * x + 2.1 * k + T * 1.1) + .045 * sin(4.3 * x - 1.3 * k - T * 1.7);
  float hem = base + fold + .016 * sin(9.0 * x + 3.0 * k + T * 2.3) + .006 * sin(21.0 * x - T * 3.1);
  float d = hem - p.y;
  if (d < -.04 || d > tall * 3.6) return vec3(0.0);
  float u = x + .16 * sin(2.6 * x + 1.7 * k + T * 1.3);               // folded coordinate
  float turn = 1.0 / (.62 + .55 * abs(1.0 + .42 * cos(2.6 * x + 1.7 * k + T * 1.3)));
  float broad = n1(u * 7.0 + 13.0 * k + T * .9), fine = n1(u * 34.0 + 7.0 * k - T * 1.6), hair = n1(u * 120.0 + T * 2.2);
  float h = tall * (.45 + .9 * broad);                                // every ray its own height: a torn upper edge
  float e = max(d, 0.0) / h;
  float ray = mix(.45 + .55 * broad, (.5 + .5 * broad) * (.55 + .45 * fine) * (.86 + .14 * hair) * 1.25, exp(-e * .9));
  float patchy = .25 + .75 * smoothstep(.25, .75, n1(x * 1.1 + 5.0 * k + T * .7));
  float lit = d > 0.0 ? exp(-1.45 * e) * (1.0 - .35 * exp(-d * 90.0)) : exp(-d * d * 5200.0) * .65;
  vec3 c = mix(vec3(.42, .80, .62), vec3(.16, .60, .55), smoothstep(0.0, .35, e));  // mint hem → teal
  c = mix(c, vec3(.30, .36, .72), smoothstep(.3, .95, e));                          // → blue
  c = mix(c, vec3(.66, .32, .56), smoothstep(.75, 1.7, e));                          // → rose at the very top
  return c * lit * ray * turn * patchy * power;
}
float ridge(float x, float s) { // sharp peaks: folded noise, four sizes
  float y = 0.0, a = .5; x += s;
  for (int i = 0; i < 4; i++) { y += a * (1.0 - abs(2.0 * n1(x) - 1.0)); x = x * 2.13 + 4.7; a *= .46; }
  return y;
}
void mainImage(out vec4 o, vec2 fc) {
  float px = 1.0 / iResolution.y;
  vec2 p = vec2(fc.x, iResolution.y - fc.y) * px;
  bool lake = p.y > SHORE; float depth = (p.y - SHORE) / (1.0 - SHORE);
  vec2 q = p;
  if (lake) { // mirror the sky about the shore, stretched and stirred by a slow swell
    float z = 1.0 / (depth + .06);
    float swell = sin(z * 5.0 + 6.0 * p.x + T * 9.0) + .6 * sin(z * 9.0 - 11.0 * p.x - T * 12.0);
    q.y = SHORE - (p.y - SHORE) * 1.9 + swell * .0035 * (0.4 + depth * 3.0); q.x += swell * .0016;
  }
  float far = 9.0, mid = 9.0, w = lake ? .004 : px;                      // ridges first: what they hide is never drawn
  if (q.y > SHORE - .24) far = SHORE - .010 - .215 * pow(ridge(q.x * 1.15, 3.1), 1.6);
  if (q.y > SHORE - .09) mid = SHORE + .004 - .080 * pow(ridge(q.x * 1.9, 21.7), 1.8);
  vec3 col = vec3(0.0);
  if (q.y < min(far, mid) + w) {
    col = sky(q.y);
    if (!lake && q.y < .66) {
      vec2 g = p * 46.0, c = floor(g), j = vec2(h2(c + 5.0), h2(c + 11.0));   // one star per cell, thrown anywhere in it
      float r = h2(c), m = h2(c + 9.0), d = length((g - c - .12 - .76 * j) / 46.0) / px; // distance in pixels
      float size = (.55 + .75 * m * m * m) * iResolution.y / 1440.0;
      float star = step(.62, r) * exp(-d * d / (size * size)) * (.18 + .82 * m * m * m);
      col += star * mix(vec3(.72, .80, 1.0), vec3(1.0, .90, .78), j.x) * (.88 + .12 * sin(iTime * .5 + r * 900.0)) * smoothstep(.66, .25, q.y);
    }
    col += curtain(q, 1.0, .34, .21, .80) + curtain(q, 2.0, .47, .30, 1.55) + curtain(q, 3.0, .58, .16, .62);
    col += vec3(.10, .26, .22) * .30 * smoothstep(.10, .62, q.y);         // green air near the horizon
  }
  col = mix(col, mix(vec3(.092, .132, .190), vec3(.170, .232, .285), clamp((q.y - far) / .16, 0., 1.)), smoothstep(-w, w, q.y - far));
  col = mix(col, mix(vec3(.050, .078, .115), vec3(.085, .125, .165), clamp((q.y - mid) / .08, 0., 1.)), smoothstep(-w, w, q.y - mid));
  if (lake) {
    col = mix(col * vec3(.78, .84, .88), vec3(.018, .030, .052), .06 + .50 * smoothstep(.1, 1.1, depth));
    col += vec3(.13, .19, .22) * exp(-(p.y - SHORE) / .010) * .55;      // thin mist on the shore
  }
  col = col / (1.0 + .28 * col);                                        // matte: nothing burns out
  col += (h2(fc + 61.0 * fract(iTime)) - .5) * (2.4 / 255.0);
  o = vec4(col, 1.0);
}
