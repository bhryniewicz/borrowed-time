// Matowe odpowiedniki shaderów pokazów Ektoplazmy i Czasu (presety mat_b* z ../../demon_capsule/). Ta sama mechanika i uniformy co wersje
// lśniące, ale płaskie tony, bez odblasków. Barwy podajemy tak, jak mają wyjść na ekranie: `ia` odwraca tonowanie ACES z kit.js.
import { toneGLSL, f } from '/mat_presets.js';
import * as FLUID from '/matte_fluid.js';
export const IA = 'vec3 ia(vec3 y){ y = clamp(y, 0., .92); vec3 A = 2.51 - 2.43 * y, B = .03 - .59 * y; return (-B + sqrt(B * B + 4. * A * .14 * y)) / (2. * A); }\n';
const sub = (s, a, b) => { if (!s.includes(a)) throw new Error(`matte.js: brak wzorca „${a}”`); return s.replace(a, b); };

// --- zbiornik: ciecz kapsuły, w środku duszek zamiast demona (bez pomarańczowych oczu) ---
export const wall = (P, N, SURF) => {
  let s = FLUID.wall(P, N, SURF); const a = s.indexOf('for (int s = -1; s <= 1; s += 2)'), b = s.indexOf('\n', a);
  if (a < 0) throw new Error('matte.js: oczy demona');
  s = s.slice(0, a) + s.slice(b);
  return sub(sub(s, 'mix(d.rgb, c, .05 + .16 * foam)', 'mix(ia(d.rgb), c, .03 + .10 * foam)'), 'void main(){', `${IA} void main(){`);
};
/** Krople w układzie zbiornika `org` (x, y, skala, obrót). */
export const drop = (P, N, SEG) => sub(sub(FLUID.drop(P, N, SEG), 'varying vec2 p;', `uniform vec4 org; varying vec2 p; vec2 PP;
  vec2 local(){ vec2 o = p - org.xy; float c = cos(-org.w), s = sin(-org.w); return mat2(c, s, -s, c) * o / org.z; }
#define p PP
`), 'void main(){', 'void main(){ PP = local();');
export const ooze = (P, N, edge) => `${N}${toneGLSL(P)} uniform float t, b, top, glow, flash; varying vec3 p; void main(){ ${edge}
    if (e < 0.) discard; float in1 = smoothstep(.004, .034, e), n = vn(vec2(a * 4., p.y * 3. + t));
    vec3 c = fluid(clamp(.30 + .42 * in1 + .22 * (n - .5) - .20 * smoothstep(-.2, .9, a) + .12 * flash, 0., .9)); c = mix(c * .16, c, smoothstep(.007, .013, e));
    c *= mix(.5, 1., smoothstep(0., .5, sqrt(max(0., 1. - p.x * p.x / .452)))); gl_FragColor = vec4(c, smoothstep(0., .005, e)); }`;

// --- ssawka ---
export const mouth = (P, N) => `${N}${toneGLSL(P)} uniform float t, run, flash; varying vec3 p; void main(){ float r = length(p.xz) / .57, th = atan(p.z, p.x), s = vn(vec2(cos(th + r * 5. + t * 26.), sin(th + r * 5. + t * 26.)) * 2.6 + r);
    vec3 dark = mix(vec3(.004, .0045, .006), vec3(.030, .024, .020), smoothstep(.80, .86, r)); float v = .20 + .75 * smoothstep(.45, .55, s) * smoothstep(1.02, .5, r) + .25 * exp(-r * r * 9.);
    gl_FragColor = vec4(mix(dark, fluid(clamp(v, 0., .85)), clamp(run + flash, 0., 1.) * smoothstep(1., .94, r)), 1.); }`;
export const cone = (P, N) => `${N}${toneGLSL(P)} uniform vec2 N, ax; uniform float t, run, pull; varying vec2 p; void main(){ if (run <= 0.) discard; vec2 d = p - N; float a = dot(d, ax), b = dot(d, vec2(-ax.y, ax.x)), L = 1.52; if (a < -.05 || a > L) discard;
  float rad = .36 + .27 * a, r = b / rad; if (abs(r) > 1.12) discard; vec3 c = vec3(0.); float A = 0., fade = smoothstep(L, L * .45, a) * smoothstep(-.05, .06, a), th = asin(clamp(r, -1., 1.));
  for (int k = 1; k >= 0; k--) { float s = k == 0 ? 1. : -1., q = th * s + (k == 0 ? 0. : 3.1416) + a * 1.9 + t * 15.; vec2 cq = vec2(cos(q), sin(q)); float w = vn(cq * 2.4 + vec2(a * .7, t * .6));
    float m = smoothstep(.60, .64, w) * smoothstep(1.02, .92, abs(r)) * (k == 0 ? .46 : .22); vec3 k3 = fluid(k == 0 ? mix(.62, .95, smoothstep(.72, .75, w)) : .40); c = c * (1. - m) + k3 * m; A = A * (1. - m) + m; }
  float lane = floor(r * 6.), h1 = h21(vec2(lane, 3.)), u = fract(a / 1.7 + t * (1.5 + h1) + h1 * 7.), m = smoothstep(.16, .13, u) * smoothstep(0., .02, u) * smoothstep(.12, .06, abs(fract(r * 6.) - .5)) * step(.6, h1) * .5;  // nieliczne drobiny
  c = c * (1. - m) + FOAM * m; A = A * (1. - m) + m; gl_FragColor = vec4(c, A) * fade * min(1., run * (.85 + .15 * pull)); }`;
export const arc = (P, NS) => `${toneGLSL(P)} uniform vec4 a[${NS}]; uniform float w[${NS}]; uniform int n; varying vec2 p; void main(){ if (n == 0) discard; float m = 0.; for (int i = 0; i < ${NS}; i++) { if (i >= n) break; vec2 B = a[i].zw - a[i].xy, v = p - a[i].xy; float h = clamp(dot(v, B) / (dot(B, B) + 1e-6), 0., 1.); m = max(m, smoothstep(.0135, .0105, length(v - B * h)) * step(.12, w[i])); } gl_FragColor = vec4(FOAM * m, m); }`;

// --- płaskie tekstury (tabliczka, tarcza manometru, duszek) ---
export const flatTex = (THREE, map) => new THREE.ShaderMaterial({ uniforms: { m: { value: map } }, vertexShader: 'varying vec2 u; void main(){ u = uv; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: `${IA} uniform sampler2D m; varying vec2 u; void main(){ gl_FragColor = vec4(ia(texture2D(m, u).rgb), 1.); }` });

// --- zegarek ---
/** Zwraca shader tarczy: `hands` – funkcje wskazówek z wersji lśniącej (rozmycie ruchu zostaje). */
export const dial = (hands) => `${IA} uniform sampler2D m; uniform vec2 h[12], tilt; uniform float lit, litK, flash, glow, speed, shade; varying vec2 p; ${hands}
  void main(){ float R = length(p) / .80; vec3 tx = texture2D(m, p / 1.60 + .5).rgb, c = tx; float a = 0., b = 0., sh = 0.;
    for (int i = 0; i < 12; i++) { a += smoothstep(.003, -.003, minH(rot(p, h[i].x)) - .006); b += smoothstep(.003, -.003, hourH(rot(p, h[i].y)) - .006);
      vec2 o = vec2(-.020, .026) + tilt * vec2(.05, -.05); sh += max(smoothstep(.004, -.004, minH(rot(p + o, h[i].x))), smoothstep(.004, -.004, hourH(rot(p + o, h[i].y)))); }
    a /= 12.; b /= 12.; sh /= 12.;
    float th = fract(atan(p.x, p.y) / 6.28318 + 1.), on = lit < 0. ? 0. : smoothstep(lit + .004, lit - .03, th), ink = smoothstep(.40, .22, dot(tx, vec3(.33))) * smoothstep(.56, .60, R);
    c = mix(c, vec3(.50, .055, .022), ink * on * min(1., litK * 1.6));                                       // cyfry zapalają się czerwienią
    float cres = smoothstep(.70, .715, length(p - vec2(.055, -.075)) + .012 * sin(th * 44.));                // jeden malarski cień od koperty
    c *= mix(vec3(1.), vec3(.60, .54, .60), cres) * mix(1., .22, shade) * (1. - .34 * sh);
    c = mix(c, vec3(.92, .84, .66), .35 * flash * (1. - ink));
    c = mix(c, vec3(.010, .009, .013), max(a, b)); float d = length(p) - .048; c = mix(c, vec3(.010, .009, .013), smoothstep(.016, .010, d)); c = mix(c, vec3(.34, .030, .028), smoothstep(.003, -.003, d));
    gl_FragColor = vec4(ia(c), 1.); }`;
export const lens = (P) => `uniform vec2 tilt; varying vec2 p; void main(){ float R = length(p) / .805; vec2 q = p + tilt * vec2(.55, .4); float u = dot(q, normalize(vec2(.75, .66)));
    gl_FragColor = vec4(vec3(1., .95, .88) * smoothstep(-.50, -.48, u) * smoothstep(-.27, -.29, u) * smoothstep(.93, .90, R) * ${f(P.glass.band * 0.18)}, 0.); }`;
export const sand = (NG) => `${IA} uniform vec4 g[${NG}], s[${NG}], C, star; uniform int n; varying vec2 p; void main(){ vec2 q = (p - C.xy) / C.z; vec3 c = vec3(0.); float A = 0.;
  for (int i = 0; i < ${NG}; i++) { if (i >= n) break; vec2 d = q - g[i].xy, B = s[i].xy * .5; float h = clamp(-dot(d, B) / (dot(B, B) + 1e-7), 0., 1.), e = length(d + B * h), r = g[i].z * 1.35 * (1. - .7 * h), m = smoothstep(r, r * .75, e);
    c = mix(c, ia(g[i].w > .5 ? vec3(.62, .42, .17) : vec3(.36, .22, .075)), m); A = max(A, m); }
  gl_FragColor = vec4(c * A, A); }`;
