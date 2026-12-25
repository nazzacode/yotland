// Bloom — pastel colour field with drifting light blobs and translucent ribbons; the glass-mode `bloom` still, moving.
// Port of glass-mode tools/glasslab/wallgen.py bloom(). Slow by design: one ribbon cycle ≈ minutes.
#define T (iTime * 0.035)
vec3 hex(int h) { return vec3((h >> 16) & 255, (h >> 8) & 255, h & 255) / 255.0; }
float glow(vec2 p, vec2 c, float rx, float ry) { vec2 d = (p - c) / vec2(rx, ry); return exp(-dot(d, d)); }
float waves(float x, float k) { // three sines, phase per ribbon k, drifting
  return 0.08 * sin(1.2 * x + 1.7 * k + T * 1.3) + 0.035 * sin(2.6 * x + 4.1 * k - T * 1.9) + 0.012 * sin(4.9 * x + 2.3 * k + T * 2.7);
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void mainImage(out vec4 o, vec2 fc) {
  float A = iResolution.x / iResolution.y, px = 1.5 / iResolution.y;
  vec2 p = vec2(fc.x, iResolution.y - fc.y) / iResolution.y; // x ∈ [0, A], y top → bottom
  vec3 col = mix(hex(0xf3eeff), hex(0xfff0e8), p.y);
  // colour blobs: (colour, centre, radius, opacity), each on its own slow orbit
  vec3 bc[6] = vec3[6](hex(0xff8a5c), hex(0xff6fa8), hex(0x9a7bff), hex(0x4fb4ff), hex(0x5fdcb4), hex(0xffc85a));
  vec4 b[6] = vec4[6](vec4(.10, .90, .55, .90), vec4(.60, 1.0, .45, .80), vec4(1.0, .30, .60, .85),
                      vec4(.30, .05, .55, .85), vec4(1.45, .95, .45, .70), vec4(1.55, .05, .40, .75));
  for (int i = 0; i < 6; i++) {
    float fi = float(i);
    vec2 c = vec2(b[i].x * A / 1.6, b[i].y) + 0.09 * vec2(sin(T * (0.7 + 0.13 * fi) + fi * 1.9), cos(T * (0.5 + 0.11 * fi) + fi * 2.7));
    col = mix(col, bc[i], glow(p, c, b[i].z, b[i].z * 0.8) * b[i].w);
  }
  // ribbons: tinted sheet below a wavy line, fading downward, with a bright 1px rim
  vec3 rc[4] = vec3[4](vec3(1.0), hex(0x9d7dff), hex(0xff7fae), vec3(1.0));
  vec2 r[4] = vec2[4](vec2(.38, .22), vec2(.55, .22), vec2(.68, .24), vec2(.82, .28));
  for (int i = 0; i < 4; i++) {
    float fi = float(i), s = mod(fi, 2.0) < 1.0 ? 1.0 : -1.0;
    float line = r[i].x + waves(p.x, fi) - 0.12 * (p.x / A - 0.5) * s;
    float d = p.y - line;
    col = mix(col, rc[i], smoothstep(-px, px, d) * r[i].y * (1.0 - smoothstep(0.0, 0.5, d)));
    col = mix(col, vec3(1.0), exp(-pow(d / (1.2 * px), 2.0)) * 0.55);
  }
  col += (hash(fc + fract(iTime)) - 0.5) * (2.4 / 255.0); // grain: no banding
  o = vec4(col, 1.0);
}
