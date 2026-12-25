// Tide — Big-Sur-like stacked waves sweeping diagonally, teal → ultramarine → violet, lit crests; slow swell.
// Port of glass-mode tools/glasslab/wallgen.py tide().
#define T (iTime * 0.03)
vec3 hex(int h) { return vec3((h >> 16) & 255, (h >> 8) & 255, h & 255) / 255.0; }
float glow(vec2 p, vec2 c, float rx, float ry) { vec2 d = (p - c) / vec2(rx, ry); return exp(-dot(d, d)); }
vec3 sky(float t) { // ramp: peach → pink → lavender → indigo
  vec3 a = hex(0xffd6a8), b = hex(0xff9fae), c = hex(0x8e7cf0), d = hex(0x2f3fb8);
  return t < 0.15 ? mix(a, b, smoothstep(-0.25, 0.15, t)) : t < 0.4 ? mix(b, c, (t - 0.15) / 0.25) : mix(c, d, clamp((t - 0.4) / 0.35, 0.0, 1.0));
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void mainImage(out vec4 o, vec2 fc) {
  float A = iResolution.x / iResolution.y, px = 1.5 / iResolution.y;
  vec2 p = vec2(fc.x, iResolution.y - fc.y) / iResolution.y;
  vec3 col = sky(p.y - 0.25 * p.x / A);
  col += hex(0xfff0c0) * glow(p, vec2(A * 0.78, 0.05), 0.45, 0.2) * 0.45;
  vec3 cs[6] = vec3[6](hex(0x5fd6e6), hex(0x2fb0d8), hex(0x2f7fe0), hex(0x3d4fd0), hex(0x4a2fb0), hex(0x2a1a78));
  for (int i = 0; i < 6; i++) {
    float fi = float(i);
    float line = 0.28 + fi * 0.13 + 0.22 * (p.x / A - 0.5)
      + 0.05 * sin(2.2 * p.x + fi * 1.3 + T * (1.0 + 0.1 * fi)) + 0.02 * sin(4.1 * p.x + fi * 2.9 - T * 1.6) + 0.006 * sin(9.0 * p.x + fi * 0.7 + T * 2.3);
    float d = p.y - line, below = smoothstep(-px, px, d);
    vec3 shade = mix(cs[i], hex(0x120c40), clamp(d / 0.16, 0.0, 1.0)) * 0.35 + cs[i] * 0.65;
    col = mix(col, shade, below);
    col = mix(col, hex(0xe8fbff), exp(-pow(d / (1.4 * px), 2.0)) * 0.6);
    col += vec3(1.0) * exp(-max(d, 0.0) / 0.012) * below * 0.10;
  }
  col += (hash(fc + fract(iTime)) - 0.5) * (2.4 / 255.0);
  o = vec4(col, 1.0);
}
