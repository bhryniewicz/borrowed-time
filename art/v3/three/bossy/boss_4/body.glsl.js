// Ciało bossa 4 jako jedna funkcja odległości: części zlewają się miękko (smin), więc nie ma szwów ani ciemnych zakładek.
// Układ postaci: +z = przód, +x = prawa strona widza, gdy patrzy na wprost, y = 0 posadzka. Kości ustawia rig.js.
export const N = { ARM: 6, HAND: 24, HORN: 10, RAG: 22, LEG: 8, CHAIN: 6 };
const group = ([g, k]) => `float d${g}(vec3 p) { float b = length(p - ${g}_S.xyz) - ${g}_S.w; if (b > .3) return b;
  float d = 9.; for (int i = 0; i < N_${g}; i++) d = smin(d, cone(p, ${g}_A[i], ${g}_B[i]), ${k}); return d; }`;
export const body = /* glsl */`
precision highp float;
${Object.entries(N).map(([k, v]) => `#define N_${k} ${v}\nuniform vec4 ${k}_A[${v}], ${k}_B[${v}]; uniform vec4 ${k}_S;`).join('\n')}
uniform vec3 hip, hem, torsoP, headP, banP, bellP[3];
uniform mat3 torsoR, headR, banR, bellR[3];
uniform float phase, wind, skirtTop, glow, sink;
uniform vec3 camF, camR, camU;
uniform vec2 view; uniform vec2 mid;
varying vec2 vUv;

float hash(vec3 p) { p = fract(p * .3183099 + .1); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vnoise(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3. - 2. * f);
  return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
    mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z); }
float fbm(vec3 p) { return vnoise(p) * .55 + vnoise(p * 2.1 + 7.) * .3 + vnoise(p * 4.3 + 3.) * .15; }
float smin(float a, float b, float k) { float h = max(k - abs(a - b), 0.) / k; return min(a, b) - h * h * k * .25; }
float cone(vec3 p, vec4 a, vec4 b) { vec3 pa = p - a.xyz, ba = b.xyz - a.xyz;
  float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0., 1.); return length(pa - ba * h) - mix(a.w, b.w, h); }
float ell(vec3 p, vec3 r) { float k0 = length(p / r), k1 = length(p / (r * r)); return k0 * (k0 - 1.) / max(k1, 1e-4); }
float box(vec3 p, vec3 b) { vec3 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }
float tri(float x) { return abs(fract(x) - .5) * 2.; }
// strzępy rąbka: ostre zęby różnej długości wokół kąta
float jag(float a) { float u = a / 6.2831853; return tri(u * 11. + .2) * .6 + tri(u * 23. + .7) * .28 + tri(u * 5.) * .35; }

${Object.entries({ ARM: '.07', HAND: '.022', HORN: '.04', RAG: '.030', LEG: '.07' }).map(group).join('\n')}

float dSkirt(vec3 p) {
  float t = clamp((skirtTop - p.y) / skirtTop, 0., 1.);
  vec3 c = mix(hip, hem, t * t * .7 + t * .3);
  vec2 q = p.xz - c.xz;
  float a = atan(q.x, q.y);
  float r = mix(.27, .60, pow(t, .85));
  r += ((abs(cos(a * 4.5 + sin(p.y * 3. + phase) * .35)) - .6) * .115 + cos(a * 17. + 1.3 + p.y * 2.) * .012) * (.2 + t);
  q.y *= mix(1.2, 1.35, t);
  float d = (length(q) - r) * .78;
  float low = .10 + sink + jag(a + .25) * .26;
  d = max(d, (low - p.y) * .55);
  return max(d, p.y - skirtTop - .15) * .92;
}
float dTorso(vec3 w) {
  vec3 p = (w - torsoP) * torsoR;               // y = 0 biodra, 0,75 kark
  float d = ell(p - vec3(0, .34, .0), vec3(.31, .50, .26));
  d = smin(d, ell(p - vec3(-.27, .63, -.04), vec3(.21, .19, .20)), .16);
  d = smin(d, ell(p - vec3(.29, .67, -.04), vec3(.23, .21, .21)), .16);
  return smin(d, ell(p - vec3(0, .66, -.12), vec3(.30, .23, .22)), .16);
}
float dCape(vec3 w) {                           // postrzępiona narzuta na barkach
  vec3 p = (w - torsoP) * torsoR;
  float t = clamp((.86 - p.y) / .75, 0., 1.);
  vec2 q = p.xz - vec2(0, -.05);
  float a = atan(q.x, q.y);
  q.y *= 1.4;
  float r = mix(.10, .47, pow(t, .55)) + ((abs(cos(a * 4. + .5 + wind * .3)) - .6) * .060 + cos(a * 15.) * .010) * (.3 + t);
  float d = (length(q) - r) * .7;
  float low = .20 + jag(a * 1. + 1.1) * .34 + .22 * exp(-a * a * 2.2);   // z przodu wyżej: widać dzwony
  return max(d, max(low - p.y, p.y - .9) * .6);
}
float dHead(vec3 w) {
  vec3 p = (w - headP) * headR;
  float b = length(p) - .36; if (b > .3) return b;
  float d = ell(p - vec3(0, .05, -.02), vec3(.135, .145, .15));
  d = smin(d, ell(p - vec3(0, -.09, .09), vec3(.080, .15, .085)), .07);      // pysk w dół
  d = smin(d, ell(vec3(abs(p.x), p.yz) - vec3(.085, .035, .085), vec3(.05, .032, .05)), .04);   // łuki brwi
  float eye = ell(vec3(abs(p.x), p.yz) - vec3(.062, -.012, .135), vec3(.036, .022, .05));
  return -smin(-d, eye, .02);
}
float dBell(vec3 w, int i) {
  vec3 p = (w - bellP[i]) * bellR[i];
  float b = length(p + vec3(0, .12, 0)) - .22; if (b > .3) return b;
  float y = -p.y;                               // 0 = ucho, w dół
  float t = clamp((y - .05) / .19, 0., 1.);
  float r = .048 + .030 * smoothstep(0., .35, t) + .048 * t * t * t + .012 * smoothstep(.86, .97, t);
  float R = length(p.xz);
  float d = max((R - r) * .75, max(.045 - y, y - .245));
  d = smin(d, length(vec3(p.x, y - .055, p.z)) - .045, .03);
  d = min(d, length(vec3(p.x, y - .26, p.z)) - .028);
  vec3 q = vec3(p.x, y - .015, p.z);
  return min(d, length(vec2(length(q.xy) - .028, q.z)) - .011);
}
float link(vec3 p, float le, float r1, float r2) { vec3 q = vec3(p.x, max(abs(p.y) - le, 0.), p.z);
  return length(vec2(length(q.xy) - r1, q.z)) - r2; }
float dChain(vec3 p) {
  float b = length(p - CHAIN_S.xyz) - CHAIN_S.w; if (b > .3) return b;
  float d = 9.;
  for (int i = 0; i < N_CHAIN; i++) {
    vec3 ax = normalize(CHAIN_B[i].xyz - CHAIN_A[i].xyz), c = (CHAIN_A[i].xyz + CHAIN_B[i].xyz) * .5;
    vec3 f = i % 2 == 0 ? camF : camR, s = normalize(cross(ax, f)), g = cross(ax, s);
    vec3 q = p - c;
    d = min(d, link(vec3(dot(q, s), dot(q, ax), dot(q, g)), CHAIN_A[i].w, CHAIN_B[i].w, CHAIN_B[i].w * .42));
  }
  return d;
}
float dNeck(vec3 p) {                            // łańcuch dzwonów: od karku przez ucha
  vec3 u = headP + headR * vec3(0, -.20, .02);
  float d = cone(p, vec4(u, .016), vec4(bellP[0], .012));
  d = min(d, cone(p, vec4(bellP[0] - bellR[0] * vec3(0, .25, 0), .012), vec4(bellP[1], .012)));
  return min(d, cone(p, vec4(bellP[1] - bellR[1] * vec3(0, .25, 0), .012), vec4(bellP[2], .012)));
}
vec2 banSway(vec3 p) { return vec2(sin(p.y * 3.5 + phase) * .02 * (1. - p.y), 0.); }
float dFrame(vec3 w) {                           // rama sztandaru: y 0 = krzyż, 1,15 = poprzeczka
  vec3 p = (w - banP) * banR;
  float b = box(p - vec3(0, .55, 0), vec3(.62, .85, .14)); if (b > .3) return b;
  float n = (vnoise(p * 22.) - .5) * .03;
  float d = box(vec3(abs(p.x) - .43, p.y - .52, p.z), vec3(.032, .66, .032)) - .012;
  d = min(d, box(p - vec3(0, 1.17, 0), vec3(.50, .040, .042)) - .012);
  d = min(d, box(p - vec3(0, .12, 0), vec3(.46, .03, .035)) - .01);
  float x = p.x + .02;                           // kolce na poprzeczce
  for (int i = -1; i <= 1; i++) d = min(d, cone(p, vec4(float(i) * .40 + .03, 1.2, 0, .045), vec4(float(i) * .41 + .04, 1.37 + (i == 0 ? .05 : 0.), 0, .012)));
  d = min(d, link(p - vec3(.55, .90, 0), .07, .062, .026));   // ogniwa przy ramie
  d = min(d, link(p - vec3(.60, .52, .01), .08, .066, .026));
  return (d + n) * .8;
}
float dCloth(vec3 w) {
  vec3 p = (w - banP) * banR;
  float b = box(p - vec3(0, .55, 0), vec3(.45, .7, .12)); if (b > .3) return b;
  p.z += sin(p.x * 7. + phase) * .02 + sin(p.y * 5. - phase) * .015;
  float low = -.10 + tri(p.x * 3.1 + .3) * .18 + tri(p.x * 7.3) * .07;
  return max(box(p - vec3(0, .5, 0), vec3(.42, .66, .014)), (low - p.y) * .5) * .75;
}
float dTab(vec3 p) {                             // czerwony pas z przodu szaty
  float t = clamp((skirtTop - p.y) / skirtTop, 0., 1.);
  vec3 c = mix(hip, hem, t * t * .7 + t * .3);
  float zf = c.z + mix(.29, .475, pow(t, .85)) + .012;
  vec3 q = p - vec3(c.x + .02 + sin(p.y * 4. + phase) * .012, 0., zf);
  float low = .26 + sink + tri(q.x * 6. + .5) * .16;
  float w = .10 - .015 * t;
  return max(max(abs(q.x) - w, abs(q.z + q.x * q.x * 1.4) - .022), max(low - p.y, p.y - skirtTop + .05) * .6) * .8;
}

float cloak(vec3 p) {
  float d = smin(dSkirt(p), dLEG(p) , .10);
  d = smin(d, dTorso(p), .14);
  d = smin(d, dCape(p), .05);
  d = smin(d, dRAG(p), .07);
  d = smin(d, dTab(p), .03);
  return smin(d, dARM(p), .06);
}
float map(vec3 p) {
  float n = 0.;
  float d = cloak(p);
  if (d < .12) d += (vnoise(p * 13.) - .5) * .022;
  d = smin(d, dHAND(p), .03);
  float h = smin(dHead(p), dHORN(p), .03);
  d = smin(d, h, .05);
  for (int i = 0; i < 3; i++) d = min(d, dBell(p, i));
  d = min(d, min(dNeck(p), dChain(p)));
  return min(d, min(dFrame(p), dCloth(p)));
}
vec3 normal(vec3 p) { vec2 e = vec2(.006, -.006);
  return normalize(e.xyy * map(p + e.xyy) + e.yyx * map(p + e.yyx) + e.yxy * map(p + e.yxy) + e.xxx * map(p + e.xxx)); }

vec3 lin(float r, float g, float b) { return pow(vec3(r, g, b) / 255., vec3(2.2)); }
void add(inout vec4 s, float d, vec3 c, float k) { float w = exp(-max(d, 0.) * k); s += vec4(c * w, w); }

float faceGlow(vec3 w) {
  vec3 p = (w - headP) * headR;
  if (p.z < .02 || length(p) > .4) return 0.;
  float x = abs(p.x);
  float eye = smoothstep(.040, .012, length((vec2(x, p.y) - vec2(.060, -.004 + (x - .06) * .5)) * vec2(.75, 1.6)));
  float slit = smoothstep(.034, .004, x + max(0., abs(p.y + .085) - .035) * .33) * smoothstep(-.235, -.15, p.y) * smoothstep(.07, .0, p.y);
  float crack = smoothstep(.012, .0, abs(x - .03 - (p.y - .02) * .35)) * smoothstep(.13, .06, p.y) * step(.0, p.y) * .5;
  return clamp(max(eye * 1.15, max(slit, crack)), 0., 1.2);
}

void main() {
  vec2 s = (vUv - .5) * view + mid;
  vec3 ro = camR * s.x + camU * s.y - camF * 3., p = ro;
  float t = 0., d = 1.;
  bool hit = false;
  for (int i = 0; i < 130; i++) { p = ro + camF * t; d = map(p); if (d < .0025) { hit = true; break; } t += max(d * .8, .0015); if (t > 6.) break; }
  if (!hit) { gl_FragColor = vec4(0); return; }
  vec3 n = normal(p);
  float fg = faceGlow(p) * glow;
  float big = fbm(p * 5.), fine = fbm(p * vec3(26., 9., 26.));
  float dk = dSkirt(p);
  vec4 c = vec4(0);
  add(c, min(dk, dLEG(p)), mix(lin(27., 22., 37.), lin(60., 46., 70.), smoothstep(.3, .75, big)), 55.);
  add(c, min(dTorso(p) + .03, dCape(p)), mix(lin(40., 31., 49.), lin(82., 62., 88.), smoothstep(.35, .75, big)), 55.);
  add(c, dRAG(p), lin(42., 32., 50.), 55.);
  add(c, dTab(p) - .01, mix(lin(66., 30., 46.), lin(108., 46., 64.), smoothstep(.3, .7, fine)), 160.);
  add(c, dARM(p) - .012, mix(lin(56., 42., 62.), lin(108., 80., 108.), smoothstep(.3, .7, fine)), 55.);
  add(c, dHAND(p) - .02, mix(lin(52., 40., 58.), lin(94., 72., 92.), smoothstep(.3, .7, fine)), 55.);
  add(c, dHead(p) - .02, mix(lin(62., 48., 66.), lin(108., 86., 104.), smoothstep(.3, .7, fine)), 55.);
  add(c, dHORN(p) - .01, lin(50., 38., 56.), 55.);
  for (int i = 0; i < 3; i++) add(c, dBell(p, i) - .01, mix(lin(84., 66., 80.), lin(138., 98., 92.), smoothstep(.45, .75, fine)), 160.);
  add(c, min(dNeck(p), dChain(p)) - .01, lin(84., 66., 86.), 160.);
  add(c, dFrame(p) - .02, lin(48., 36., 54.), 55.);
  vec3 bp = (p - banP) * banR;
  float redm = exp(-dot((bp.xy - vec2(0., .72)) * vec2(2.4, 1.9), (bp.xy - vec2(0., .72)) * vec2(2.4, 1.9)));
  float stain = smoothstep(.35, .7, fbm(bp * vec3(9., 3., 1.)));
  add(c, dCloth(p) - .03, mix(lin(46., 34., 52.), lin(122., 56., 76.), clamp(redm * (.55 + stain * .6), 0., 1.)), 55.);
  vec3 alb = c.rgb / c.a;
  alb *= .72 + .56 * fine;
  // światło: z góry (lewa), odbicie od tyłu fioletowo-czerwone, zielone od pyska
  vec3 k1 = normalize(-camR * .55 + vec3(0, 1.0, 0) - camF * .55), k2 = normalize(camR * .9 + vec3(0, .55, 0) + camF * .15);
  float key = pow(clamp(dot(n, k1) * .62 + .38, 0., 1.), 1.7);
  float side = pow(clamp(dot(n, k2) * .6 + .3, 0., 1.), 2.);
  float rim = pow(1. - clamp(-dot(n, camF), 0., 1.), 2.6);
  float ao = clamp(map(p + n * .09) / .09, 0., 1.) * .45 + .55;
  vec3 L = vec3(1.0, .93, 1.12) * key * 1.9 + vec3(.95, .55, .80) * side * 1.0 + vec3(.34, .28, .44);
  float yf = smoothstep(-.1, 1.5, p.y);
  L *= mix(.55, 1.12, yf) * ao;
  vec3 col = alb * L + vec3(.16, .085, .16) * rim * (.35 + .65 * yf) * .55;
  vec3 fp = headP + headR * vec3(0, -.10, .30), v = fp - p;
  float gl2 = clamp(dot(n, normalize(v)) * .7 + .3, 0., 1.) / (1. + dot(v, v) * 42.);
  col += alb * vec3(.55, 1.4, .40) * gl2 * 2.6 * glow;
  col = mix(col, vec3(.36, .70, .16) * 1.1, clamp(fg, 0., 1.));
  col += vec3(.25, .28, .1) * max(fg - .8, 0.);
  gl_FragColor = vec4(pow(clamp(col, 0., 1.), vec3(1. / 2.2)), 1. - .5 * clamp(fg, 0., 1.));   // żar w kanale alfa: 255 = ciało, 128 = pełny żar
}`;
