// Komornik z dzwonami (boss losowy 4) w stylu małych demonów hordy: bryła dla aparatu ../../bossy/kit (three.js poza grą).
// Rogata czaszka z zielonym pęknięciem, tablica z kolcami na plecach, trzy dzwony, uniesiona dłoń, łańcuch przy drugiej.
// Liczy się w jednostkach rig.js (postać ok. 2,8), aparat chce ok. 11, stąd SC. Pozy i dzwony: rig.js.
// Materiały: 1 szata, 2 mrok, 3 kość, 4 żelazo, 5 żar pyska, 6 czerwień, 7 skóra, 8 dzwony, 9 narzuta, 12 łańcuch (10 krew i 11 popiół: farba.py).
import * as THREE from 'three';
import { PLAN, pose as bones, rig, HEAD } from './rig.js';
import { N } from './count.js';

const SC = 4, YAW = 0.56, PITCH = 0.14;
const group = ([g, k]) => `float d${g}(vec3 p) { float b = length(p - ${g}_S.xyz) - ${g}_S.w; if (b > .3) return b;
  float d = 9.; for (int i = 0; i < N_${g}; i++) d = ${k > 0 ? `smin(d, cone(p, ${g}_A[i], ${g}_B[i]), ${k.toFixed(3)})` : `min(d, cone(p, ${g}_A[i], ${g}_B[i]))`}; return d; }`;
export const GLSL = `
${Object.entries(N).map(([k, v]) => `#define N_${k} ${v}\nuniform vec4 ${k}_A[${v}], ${k}_B[${v}]; uniform vec4 ${k}_S;`).join('\n')}
uniform vec3 hip, hem, torsoP, headP, banP, bellP[3];
uniform mat3 torsoR, headR, banR, bellR[3];
uniform float phase, wind, skirtTop, glow, sink;
#define HEAD ${HEAD.toFixed(3)}
float cone(vec3 p, vec4 a, vec4 b) { vec3 pa = p - a.xyz, ba = b.xyz - a.xyz;
  float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0., 1.); return length(pa - ba * h) - mix(a.w, b.w, h); }
float box(vec3 p, vec3 b) { vec3 q = abs(p) - b; return length(max(q, 0.)) + min(max(q.x, max(q.y, q.z)), 0.); }
float tri(float x) { return abs(fract(x) - .5) * 2.; }
float jag(float a) { float u = a / 6.2831853; return tri(u * 9. + .2) * .65 + tri(u * 4. + .7) * .45; }
${Object.entries({ ARM: .05, HAND: .02, CLAW: 0, HORN: .03, RAG: .035, LEG: .05, TOE: 0 }).map(group).join('\n')}

float dSkirt(vec3 p) {
  float t = clamp((skirtTop - p.y) / skirtTop, 0., 1.); vec3 c = mix(hip, hem, t * t * .7 + t * .3); vec2 q = p.xz - c.xz;
  float a = atan(q.x, q.y), r = mix(.29, .60, pow(t, .85));
  r += ((abs(cos(a * 4.5 + sin(p.y * 3. + phase) * .30)) - .6) * .15) * (.25 + t);     // grube fałdy
  q.y *= mix(1.2, 1.35, t);
  float d = (length(q) - r) * .72, low = .13 + sink + jag(a + .25) * .24;
  d = max(max(d, (low - p.y) * .55), p.y - skirtTop - .15) * .9;
  for (int i = 0; i < 8; i += 4) d = smin(d, cone(p, LEG_A[i] + vec4(0, 0, 0, .035), LEG_B[i] + vec4(0, 0, 0, .040)), .12);   // kolano wypycha szatę
  return d;
}
float dTorso(vec3 w) {
  vec3 p = (w - torsoP) * torsoR;
  float d = ell(p - vec3(0, .34, .0), vec3(.32, .50, .27));
  return smin(d, ell(p - vec3(0, .66, -.10), vec3(.36, .24, .25)), .16);
}
float dCape(vec3 w) {
  vec3 p = (w - torsoP) * torsoR; float t = clamp((.90 - p.y) / .75, 0., 1.); vec2 q = p.xz - vec2(0, -.05);
  float a = atan(q.x, q.y); q.y *= 1.35;
  float r = mix(.14, .50, pow(t, .55)) + ((abs(cos(a * 3.5 + .5 + wind * .3)) - .6) * .10) * (.3 + t);
  float low = .22 + jag(a + 1.1) * .34 + .24 * exp(-a * a * 2.2);                       // z przodu wyżej: widać dzwony
  float d = max((length(q) - r) * .7, max(low - p.y, p.y - .94) * .6);
  vec3 k = p - vec3(0, .86, .0); k.yz = rot(.35) * k.yz;                                // wałek kołnierza
  return smin(d, length(vec2(length(k.xz * vec2(1., 1.15)) - .235, k.y)) - .068, .02);
}
vec2 dHead(vec3 w) {
  vec3 p = (w - headP) * headR / HEAD; float b = length(p) - .36; if (b > .25) return vec2(b * HEAD, 3.);
  float ax = abs(p.x); vec3 s = vec3(ax, p.yz);
  float d = ell(p - vec3(0, .06, -.02), vec3(.150, .125, .15));                         // czaszka
  d = smin(d, ell(p - vec3(0, -.10, .085), vec3(.082, .135, .085)), .05);               // pysk
  d = smin(d, ell(s - vec3(.095, -.045, .06), vec3(.045, .038, .06)), .03);             // kości policzkowe
  d = smin(d, cap(s, vec3(.03, .045, .145), vec3(.135, .085, .095), .030, .030), .02);  // łuk brwi
  float eye = ell(s - vec3(.074, .000, .145), vec3(.042, .030, .06));
  float m = 3.; d = smax(d, -eye, .012);
  if (eye < .012) m = 2.;
  // żar: ślepia w oczodołach i pęknięcie od czoła do nosa, rozchodzące się w górze jak na ilustracji
  float ember = ell(s - vec3(.070, -.002, .112), vec3(.028, .017, .02)); if (ember < d) { d = ember; m = 5.; }
  if (p.z > .04 && m > 2.5) {
    float v = abs(ax - max(0., p.y - .03) * .62) - mix(.021, .012, smoothstep(.03, .15, p.y));
    if (max(v, max(p.y - .150, -.165 - p.y)) - max(0., .016 - max(0., p.y + .10) * .3) * step(-.165, p.y) < 0.) m = 5.;
    else if (length((s.xy - vec2(.036, -.178)) * vec2(1., .7)) < .017) m = 2.;           // nozdrza
  }
  return vec2(d * HEAD * .9, m);
}
float dBell(vec3 w, int i) {
  vec3 p = (w - bellP[i]) * bellR[i]; float b = length(p + vec3(0, .12, 0)) - .24; if (b > .3) return b;
  float y = -p.y, t = clamp((y - .05) / .19, 0., 1.);
  float r = .060 + .034 * smoothstep(0., .35, t) + .050 * t * t * t + .018 * smoothstep(.80, .90, t), R = length(p.xz);
  float d = max((R - r) * .7, max(.045 - y, y - .245));
  d = max(d, -(length(vec2(R - .098, y - .165)) - .012));                                // rowek obręczy
  vec3 q = vec3(p.x, y - .012, p.z);
  return min(d, length(vec2(length(q.xy) - .032, q.z)) - .018);
}
float dClap(vec3 w, int i) { vec3 p = (w - bellP[i]) * bellR[i]; return length(p + vec3(0, .265, 0)) - .040; }
float link(vec3 p, float le, float r1, float r2) { vec3 q = vec3(p.x, max(abs(p.y) - le, 0.), p.z); return length(vec2(length(q.xy) - r1, q.z)) - r2; }
float dChain(vec3 p) {
  float b = length(p - CHAIN_S.xyz) - CHAIN_S.w; if (b > .3) return b; float d = 9.;
  vec3 cf = vec3(${Math.sin(YAW).toFixed(4)}, 0., ${(-Math.cos(YAW)).toFixed(4)}), cr = vec3(${Math.cos(YAW).toFixed(4)}, 0., ${Math.sin(YAW).toFixed(4)});
  for (int i = 0; i < N_CHAIN; i++) {
    vec3 ax = normalize(CHAIN_B[i].xyz - CHAIN_A[i].xyz), c = (CHAIN_A[i].xyz + CHAIN_B[i].xyz) * .5;
    vec3 f = i % 2 == 0 ? cf : normalize(cr + cf * .5), s = normalize(cross(ax, f)), g = cross(ax, s), q = p - c;
    d = min(d, link(vec3(dot(q, s), dot(q, ax), dot(q, g)), CHAIN_A[i].w, CHAIN_B[i].w, .021)); }
  return d;
}
float dCuff(vec3 p) { float d = 9.;
  for (int i = 0; i < 2; i++) { vec3 a = CUFF_A[i].xyz, v = CUFF_B[i].xyz - a; float l = length(v), h = dot(p - a, v / l), r = length(p - a - v / l * h);
    d = min(d, max(r - mix(CUFF_A[i].w, CUFF_B[i].w, h / l) - .014 * step(abs(h - l * .5), l * .22), abs(h - l * .5) - l * .5)); }
  return d * .85; }
float dNeck(vec3 p) {                                                                    // łańcuch dzwonów
  float d = cone(p, vec4(headP + headR * vec3(0, -.24, .02), .024), vec4(bellP[0], .022));
  d = min(d, cone(p, vec4(bellP[0] - bellR[0] * vec3(0, .25, 0), .022), vec4(bellP[1], .022)));
  return min(d, cone(p, vec4(bellP[1] - bellR[1] * vec3(0, .25, 0), .022), vec4(bellP[2], .022)));
}
vec2 dFrame(vec3 w) {                                                                    // tablica: rama, kolce, ogniwa z boku
  vec3 p = (w - banP) * banR; float b = box(p - vec3(0, .55, 0), vec3(.68, .87, .14)); if (b > .3) return vec2(b, 4.);
  float d = box(vec3(abs(p.x) - .43, p.y - .52, p.z), vec3(.040, .68, .040)) - .012;
  d = min(d, box(p - vec3(0, 1.17, 0), vec3(.51, .050, .050)) - .012); d = min(d, box(p - vec3(0, -.10, 0), vec3(.46, .04, .035)) - .01);
  d = min(d, box(vec3(abs(p.x) - .43, p.y - 1.17, p.z), vec3(.066, .076, .062)) - .012);  // okute narożniki
  d = min(d, link(p - vec3(.55, .88, 0), .07, .066, .030)); d = min(d, link(p - vec3(.58, .52, .01), .08, .070, .030));
  float x = clamp(floor((p.x - .03) / .40 + .5), -1., 1.); vec2 r = vec2(d, 4.);
  float s = cone(p, vec4(x * .40 + .03, 1.21, 0, .062), vec4(x * .41 + .04, 1.385 + (x == 0. ? .03 : 0.), 0, .014));
  float n = min(length(p - vec3(clamp(floor(p.x / .21 + .5), -2., 2.) * .21, 1.17, .064)) - .024,
                length(vec3(abs(p.x) - .43, p.y - clamp(floor(p.y / .24 + .5), 0., 4.) * .24, p.z - .054)) - .024);   // nity
  s = min(s, n); return s < d ? vec2(s, 3.) : r;
}
vec2 dCloth(vec3 w) {
  vec3 p = (w - banP) * banR; float b = box(p - vec3(0, .5, 0), vec3(.45, .75, .12)); if (b > .3) return vec2(b, 6.);
  p.z += sin(p.x * 13. + phase) * .022 + sin(p.y * 5. - phase) * .012;
  float d = box(p - vec3(0, .5, 0), vec3(.42, .66, .016)) * .7;
  float slit = max(abs(p.x - .20 - (p.y - .86) * .25) - .020 * (1. - abs(p.y - .90) / .13), abs(p.y - .90) - .13);     // rozdarcie
  return vec2(d, slit < 0. || abs(p.x) > .345 || p.y > 1.075 ? 2. : 6.);
}
vec2 dTab(vec3 p) {                                                                      // czerwony pas z przodu szaty z jasnym lamowaniem
  float t = clamp((skirtTop - p.y) / skirtTop, 0., 1.); vec3 c = mix(hip, hem, t * t * .7 + t * .3);
  float zf = c.z + mix(.31, .485, pow(t, .85)) + .02; vec3 q = p - vec3(c.x + .02 + sin(p.y * 4. + phase) * .012, 0., zf);
  float low = .17 + sink + tri(q.x * 4.2 + .5) * .17, w = .150 - .02 * t;
  float d = max(max(abs(q.x) - w, abs(q.z + q.x * q.x * 1.3) - .034), max(low - p.y, p.y - skirtTop + .02) * .6) * .75;
  return vec2(d, 6.);
}
vec2 body(vec3 p) {
  float far = box(p - vec3(0, 1.4, 0), vec3(1.35, 1.6, .85)); if (far > .4) return vec2(far, 1.);   // daleko od postaci: jeden krok zamiast całej bryły
  vec2 r = vec2(dSkirt(p), 1.);
  r = U(r, vec2(dTorso(p), 1.)); r = U(r, vec2(smin(dCape(p), dRAG(p), .03), 9.));
  r = U(r, vec2(min(dLEG(p), smin(dARM(p), dHAND(p), .02)), 7.)); r = U(r, vec2(min(min(dCLAW(p), dTOE(p)), dHORN(p)), 3.));
  r = U(r, dTab(p)); r = U(r, dHead(p));
  for (int i = 0; i < 3; i++) { r = U(r, vec2(dBell(p, i), 8.)); r = U(r, vec2(dClap(p, i), 4.)); }
  r = U(r, vec2(min(dNeck(p), dCuff(p)), 4.)); r = U(r, vec2(dChain(p), 12.));
  return U(U(r, dFrame(p)), dCloth(p));
}
const mat2 YR = mat2(${Math.cos(YAW).toFixed(5)}, ${Math.sin(YAW).toFixed(5)}, ${(-Math.sin(YAW)).toFixed(5)}, ${Math.cos(YAW).toFixed(5)});   // widok 3/4: przód postaci w prawo
vec3 own(vec3 p) { p /= ${SC}.; p.xz = YR * p.xz; return p; }
vec2 map(vec3 p) { vec2 r = body(own(p)); return vec2(r.x * ${SC}., r.y); }
vec2 emit(vec3 w, float m) { if (m != 5.) return vec2(0);
  vec3 p = (own(w) - headP) * headR / HEAD; float ax = abs(p.x);
  float core = 1. - smoothstep(.0, .024, abs(ax - max(0., p.y - .03) * .62)); if (ax > .042 && p.y < .03) core = .75;
  return vec2(clamp((.45 + .55 * core) * glow * .92, 0., .99), 0.); }
`;
export const VIEW = { px: 32, pitch: PITCH, reach: [2.6, 1], body: 11 };

// kadr = kadr taśmy z data/assets.json (px taśmy: szerokość, wysokość, stopy) z zapasem, żeby pack_same.py widział ucięcia
const box = (w, h, x, y, m = 16) => [-(x + m) / 32, -(h - y + m) / 32, (w - x + m) / 32, (y + m) / 32];
const FRAME = { idle: box(292, 388, 136, 372), walk: box(304, 392, 136, 376), attack: box(332, 388, 148, 372), hit: box(324, 388, 148, 372), die: box(348, 388, 168, 364) };
export const TAPES = Object.keys(PLAN).map((name) => ({ name, frames: PLAN[name], view: FRAME[name], info: Array.from({ length: PLAN[name] }, () => ({ glow: [1, 1] })) }));
export const uniforms = () => Object.fromEntries(Object.entries(rig(bones('idle', 0))).map(([k, value]) => [k, { value }]));
export function pose(U, name, phase, i) {
  const u = rig(bones(name, i)); for (const k in u) U[k].value = u[k];
  const f = new THREE.Vector3(0, -0.08, 0.42).applyMatrix3(u.headR).add(u.headP);   // skąd zielony żar świeci na dzwony i dłoń
  U.uLightA.value.set(Math.cos(YAW) * f.x + Math.sin(YAW) * f.z, f.y, -Math.sin(YAW) * f.x + Math.cos(YAW) * f.z).multiplyScalar(SC);
  U.uLightB.value.set(0, -50, 0);
}
