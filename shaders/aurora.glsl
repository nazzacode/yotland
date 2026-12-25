// Aurora — indigo night, green → violet curtains rippling slowly over dark layered ridges, faint stars.
// Port of glass-mode tools/glasslab/wallgen.py aurora() (no lake: reflections cost a second pass).
#define T (iTime * 0.04)
vec3 hex(int h) { return vec3((h >> 16) & 255, (h >> 8) & 255, h & 255) / 255.0; }
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
vec3 sky(float y) { return y < 0.3 ? mix(hex(0x03041a), hex(0x08113a), y / 0.3) : y < 0.55 ? mix(hex(0x08113a), hex(0x0f2552), (y - 0.3) / 0.25) : mix(hex(0x0f2552), hex(0x16345e), clamp((y - 0.55) / 0.13, 0.0, 1.0)); }
vec3 curtain(float t) { // hem → top: mint, green, blue, violet
  return t < 0.5 ? mix(hex(0x5dffb0), hex(0x22d890), t / 0.5) : t < 1.1 ? mix(hex(0x22d890), hex(0x3f6cff), (t - 0.5) / 0.6) : mix(hex(0x3f6cff), hex(0xb04dff), clamp((t - 1.1) / 0.7, 0.0, 1.0));
}
float ridge(float x, float base, float rough, float k) {
  return base + rough * (0.045 * sin(1.3 * x + k) + 0.03 * sin(3.1 * x + 2.0 * k) + 0.014 * sin(7.7 * x + 3.0 * k) + 0.006 * sin(17.0 * x + 5.0 * k) + 0.0025 * sin(41.0 * x + k));
}
void mainImage(out vec4 o, vec2 fc) {
  float px = 1.5 / iResolution.y;
  vec2 p = vec2(fc.x, iResolution.y - fc.y) / iResolution.y;
  vec3 col = sky(p.y);
  vec2 cell = floor(fc / 2.0);
  float star = step(0.9982, hash(cell)) * (0.4 + 0.6 * hash(cell + 7.0)) * (1.0 - smoothstep(0.15, 0.6, p.y));
  col += star * (0.75 + 0.25 * sin(iTime * 0.7 + hash(cell) * 40.0)) * 0.9;
  vec3 L[3] = vec3[3](vec3(.44, .24, 1.0), vec3(.52, .14, .85), vec3(.36, .20, .55)); // hem base, height, strength
  for (int i = 0; i < 3; i++) {
    float fi = float(i), h = L[i].y;
    float hem = L[i].x + 0.09 * sin(1.3 * p.x + fi * 2.1 + T * 0.9) + 0.045 * sin(3.1 * p.x + fi * 4.0 - T * 1.3) + 0.018 * sin(7.0 * p.x + fi + T * 2.1) + 0.005 * sin(15.0 * p.x + fi * 3.0 - T * 3.0);
    float d = hem - p.y;
    float prof = d > 0.0 ? exp(-d / h) : exp(-pow(d / 0.012, 2.0));
    float rays = 0.62 + 0.38 * clamp(0.5 + 0.15 * sin(23.0 * p.x + fi * 5.0 + T * 2.0) + 0.12 * sin(57.0 * p.x - fi * 3.0 - T * 3.1) + 0.1 * sin(111.0 * p.x + fi + T * 1.7) + 0.08 * sin(157.0 * p.x - T * 2.4), 0.0, 1.0);
    float patch = 0.15 + 0.85 * smoothstep(-0.3, 0.7, sin(1.6 * p.x + fi * 1.7 + T * 0.6) + 0.6 * sin(3.7 * p.x + fi * 2.5 - T * 0.8));
    col += curtain(d / h) * prof * rays * patch * L[i].z * 0.9;
    col += hex(0x2bffa0) * exp(-pow(d / 0.03, 2.0)) * patch * L[i].z * 0.12;
  }
  float far = ridge(p.x, 0.66, 1.0, 1.0), near = ridge(p.x, 0.76, 1.5, 4.0);
  col = mix(col, mix(hex(0x1d3358), hex(0x0b1530), clamp((p.y - far) / 0.15, 0.0, 1.0)), smoothstep(-px, px, p.y - far));
  col = mix(col, mix(hex(0x0b1428), hex(0x050913), clamp((p.y - near) / 0.12, 0.0, 1.0)), smoothstep(-px, px, p.y - near));
  col += (hash(fc + fract(iTime)) - 0.5) * (2.4 / 255.0);
  o = vec4(col, 1.0);
}
