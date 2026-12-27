// Hills — seven ridges fading into morning haze, the air between them slowly changing. Own work.
// Drawn front to back: a pixel stops at the first hill that covers it, so most pixels cost one or two ridges, not seven.
#define T (iTime * 0.055)
float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
float h2(vec2 p) { p = fract(p * vec2(.1031, .1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x); }
float n1(float x) { float i = floor(x), f = x - i; return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }
vec3 sky(vec2 p, float px) {
  vec3 c = mix(vec3(.760, .830, .900), vec3(.930, .860, .850), smoothstep(-.05, .32, p.y));
  c = mix(c, vec3(.990, .840, .720), smoothstep(.20, .56, p.y));
  vec2 s = p - vec2(1.18, .375);                                         // a low, matte sun
  c = mix(c, vec3(1.0, .955, .860), smoothstep(px, -px, length(s) - .052) * .85);
  c += vec3(.16, .08, .02) * exp(-dot(s, s) * 9.0);
  float band = n1(p.x * 1.3 + T * 2.0 + 1.2 * sin(p.y * 21.0)) * exp(-pow((p.y - .27) / .09, 2.0));
  return mix(c, vec3(.980, .800, .760), band * .30);
}
void mainImage(out vec4 o, vec2 fc) {
  float px = 1.0 / iResolution.y, open = 1.0; vec2 p = vec2(fc.x, iResolution.y - fc.y) * px;
  vec3 col = vec3(0.0);
  for (int i = 6; i >= 0 && open > .004; i--) {
    float k = float(i), f = k / 6.0, base = .475 + .078 * k;
    if (p.y < base - .17) continue;                                      // above anything this ridge can reach
    float x = p.x * (1.0 + 1.1 * f) + k * 17.3 + T * (.15 + .5 * f);
    float y = base - (.085 + .03 * f) * n1(x * 1.7) - .034 * n1(x * 4.1 + 9.0) - .010 * n1(x * 11.0) * (1.0 - .5 * f) - .0035 * n1(x * 34.0);
    float d = p.y - y; if (d < -px) continue;
    vec3 near = mix(vec3(.850, .680, .690), vec3(.150, .200, .330), pow(f, .72));
    vec3 haze = mix(vec3(.985, .840, .760), vec3(.470, .450, .590), f);
    float mist = smoothstep(0.0, .15, d) * (.50 + .30 * n1(p.x * 1.1 - T * 3.0 + k * 5.0)) * (1.0 - .75 * f);
    float a = smoothstep(-px, px, d);
    col += open * a * mix(near, haze, mist); open *= 1.0 - a;
  }
  if (open > .004) col += open * sky(p, px);
  col += (h2(fc + 61.0 * fract(iTime)) - .5) * (2.4 / 255.0);
  o = vec4(col, 1.0);
}
