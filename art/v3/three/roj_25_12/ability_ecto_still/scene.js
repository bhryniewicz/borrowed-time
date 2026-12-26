// Destylat – 5 taśm: level (słupek w kolbie), cast (wyrzut z łuku rury), pour (strumień do sąsiada), patch (łatanie
// pęknięć), steam (rozruch w kłębie pary). Układ bryły pułapki trap_v3_ecto_still: 1 jednostka = 1 px świata,
// ta sama kamera (pochylenie .24), stopy pułapki w kratce (60, 118). Wyjście: R jasność, G rodzaj/8, B krycie.
import * as THREE from 'three';
const T = .24, CT = Math.cos(T), ST = Math.sin(T), TY = 50.5;
// w,h – klatka w px pliku; px – klocek; ax,ay – kotwica = stopy pułapki (pour: początek strumienia)
const TAPES = [{ name: 'level', w: 24, h: 52, px: 1, n: 6, ax: -22, ay: 72 }, { name: 'cast', w: 192, h: 192, px: 2, n: 10, ax: 96, ay: 180 },
  { name: 'pour', w: 200, h: 96, px: 2, n: 10, ax: 0, ay: 66 }, { name: 'patch', w: 160, h: 176, px: 2, n: 12, ax: 80, ay: 152 },
  { name: 'steam', w: 192, h: 176, px: 2, n: 10, ax: 96, ay: 156 }];
const LIST = TAPES.flatMap((t) => [...Array(t.n).keys()].map((f) => ({ t, f })));
const SS = 6, K = { goo: 1, steam: 2, glow: 3, mask: 4, liquid: 5, glass: 6, bubble: 7 };
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), sm = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const lerp = (a, b, t) => a + (b - a) * t;
const rng = (s) => () => ((s = (s * 16807) % 2147483647) / 2147483647);
const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const VS = `varying vec3 n; varying vec3 p; void main(){ n = normalize(mat3(modelMatrix) * normal); vec4 w = modelMatrix * vec4(position, 1.);
  p = w.xyz; gl_Position = projectionMatrix * viewMatrix * w; }`;
// eat – próg wygryzania (para znika od brzegów i dziurami, stały szum w przestrzeni kłębu)
const FS = `uniform float kind, eat, flat_; uniform vec3 off; varying vec3 n; varying vec3 p;
  float h(vec3 i){ return fract(sin(dot(i, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
  float ns(vec3 x){ vec3 i = floor(x), f = fract(x); f = f*f*(3.-2.*f);
    return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
  void main(){ if (eat > 0. && ns((p - off) / 7.) < eat) discard;
    float l = clamp(dot(normalize(n), normalize(vec3(-.55, .68, .48))) * .5 + .5, 0., 1.);
    gl_FragColor = vec4(flat_ >= 0. ? flat_ : l, kind / 8., 1., 1.); }`;
const mat = (kind, flat = -1, eat = 0, off = [0, 0, 0]) => new THREE.ShaderMaterial({ vertexShader: VS, fragmentShader: FS, 
  uniforms: { kind: { value: kind }, flat_: { value: flat }, eat: { value: eat }, off: { value: new THREE.Vector3(...off) } } });
const GOO = mat(K.goo), SPH = new THREE.SphereGeometry(1, 20, 14);
const ball = (sc, x, y, z, r, m = GOO, sy = 1) => { const o = new THREE.Mesh(SPH, m); o.position.set(x, y, z); o.scale.set(r, r * sy, r); sc.add(o); return o; };
/** Gęsty łańcuch kul = gładki sznur cieczy o zmiennej grubości. at(u) → [x, y, z], rad(u) → promień (≤ 0 = przerwa). */
const rope = (sc, n, at, rad, m = GOO) => { for (let i = 0; i <= n; i++) { const u = i / n, r = rad(u); if (r > .25) ball(sc, ...at(u), r, m); } };
/** Kropla: kula z ogonem przeciwnym do prędkości. */
const drop = (sc, x, y, z, r, vx = 0, vy = 0) => { const v = Math.hypot(vx, vy) || 1; ball(sc, x, y, z, r); for (let i = 1; i < 5; i++) ball(sc, x - vx / v * i * r * .5, y - vy / v * i * r * .5, z, r * (1 - i * .2)); };
/** Kłąb pary: rdzeń i 7 mniejszych płatów – brzeg jak chmura, nie jak kamień. */
const puff = (sc, x, y, z, r, eat) => { if (r < 1.5) return; const m = mat(K.steam, -1, eat, [x, y, z]); ball(sc, x, y, z, r * .78, m);
  for (let i = 0; i < 7; i++) { const a = i * .9 + x * .13, q = r * (.36 + .14 * ((i * 7) % 3)); ball(sc, x + Math.cos(a) * r * .66, y + Math.sin(a) * r * .6, z + (i % 3) * r * .22, q, m); } };

function level(sc, f) {
  const x = 33, r = 9.4, y0 = 18, y1 = 64, lvl = [0, 27, 35.5, 44, 52.5, 61][f];
  const cyl = (px, pz, a, b, q, m, n = 40) => { const o = new THREE.Mesh(new THREE.CylinderGeometry(q, q, b - a, n), m); o.position.set(px, (a + b) / 2, pz); sc.add(o); };
  const MASK = mat(K.mask, 0), LIQ = mat(K.liquid), GL = mat(K.glass);
  for (const a of [.28, .72, 1.28, 1.72]) cyl(x + Math.cos(a * Math.PI) * (r + 2), Math.sin(a * Math.PI) * (r + 2), y0 - 3, y1 + 1, 1.15, MASK, 12);
  cyl(x, 0, y0 - 3, y0, r + 2.4, MASK); cyl(x, 0, y1, y1 + 2, r + 2.4, MASK); cyl(x, 0, y1 + 2, y1 + 6, r + 4.2, MASK, 12);
  if (!f) { cyl(x, 0, y0, y1, r, GL); return; }
  cyl(x, 0, y0, lvl, r, LIQ); cyl(x, 0, lvl, y1, r, GL);
  [[29.5, 22, 1.5], [36, 30, 2], [31, 39, 1.6], [36.5, 47, 2.2], [31.5, 55, 1.8]].slice(0, f).forEach(([bx, by, q]) => ball(sc, bx, by, 9, q, mat(K.bubble)));
}

// łuk rury pułapki: od głowicy kolby w górę i w lewo, do zaworu na szczycie (20, 100)
const PIPE = (u) => u < .55 ? [33, lerp(74, 93, u / .55), 1] : u < .8 ? (() => { const a = (u - .55) / .25 * Math.PI / 2; return [26 + Math.cos(a) * 7, 93 + Math.sin(a) * 7, 1]; })() : [lerp(26, 19, (u - .8) / .2), 100, 1];
const SPILL = (() => { const q = rng(77); return [...Array(15)].map((_, i) => { const s = i % 2 ? 1 : -1; return { vx: s * (.6 + q() * 5), vy: 9.5 + q() * 8, r: 2 + q() * 2.2, z: 6 + q() * 10, t0: i % 5 === 0 ? 1 : 0 }; }); })();
function cast(sc, f) {
  // zgrubienie jedzie rurą: ciecz wychodzi szwami jako obręcz wokół rury
  const u = [.05, .45, .85][f];
  if (f < 3) {
    rope(sc, 40, (k) => PIPE(clamp(u - .3 + k * .42)), (k) => (f === 0 ? 5.2 : 6.6) * Math.sin(Math.PI * clamp(k, .06, .97)) ** .6);
    for (let i = 0; i < 4 + f * 2; i++) { const a = i * 2.4 + f, p = PIPE(clamp(u)); ball(sc, p[0] + Math.cos(a) * (9 + i % 3 * 2), p[1] + Math.sin(a) * 8, 8, 1.6); }
  }
  // korona: grube języki w wachlarzu, potem korek cieczy bulgocze na zaworze, dopóki bije strumień (pour)
  const X = 20, Y = 101, L = [0, 0, 7, 27, 36, 0, 0, 0, 0, 0][f], cork = [0, 0, 6, 9, 8.5, 7.4, 7.8, 6.8, 5, 2.6][f];
  if (cork) { ball(sc, X, Y + 1, 8, cork, GOO, .72); ball(sc, X - cork * .7, Y - 1, 9, cork * .5); ball(sc, X + cork * .75, Y - .5, 9, cork * .45); }
  if (L) [[-1.4, .75], [-.95, 1.1], [-.55, .55], [-.2, 1.35], [.18, .7], [.55, 1.2], [1.05, .6], [1.42, 1]].forEach(([a, k], i) => { const r0 = f === 4 ? .45 : .02;
    rope(sc, 26, (u) => { const d = L * k * lerp(r0, 1, u); return [X + Math.sin(a) * d, Y + 2 + Math.cos(a) * d - (f === 4 ? u * u * 6 : 0), 8 + i % 2 * 3]; }, (u) => (f === 4 ? 2.3 * Math.sin(Math.PI * lerp(.12, .8, u)) + (u > .8 ? .8 : 0) : lerp(5, 1.9, u) + (u > .82 ? 1.2 : 0))); });
  if (f >= 3) for (const q of SPILL) { const t = f - 2.6 - q.t0 * .8; if (t < 0) continue; const vy = q.vy - 3.3 * t, y = Y + 12 + q.vy * t - 1.65 * t * t, r = q.r * (1 - sm(3, 7.6, t)); if (r > .9) drop(sc, X + q.vx * t * 1.5, y, q.z, r, q.vx, vy); }
  // co zostało na rurze: spływa i odpada
  if (f >= 3 && f < 9) { const d = (f - 3) * 3.4; for (const [x, l, r0] of [[13, 1, 2.6], [20, .55, 3], [27, 1.25, 2.4]]) rope(sc, 16, (k) => [x, 101 - d * l * k, 9], (k) => r0 * (1 - (f - 3) * .15) * (.55 + .6 * k)); }
  // para z kołnierza kolby: dwa kłęby w prawo i w górę
  for (const [dx, dy, r, t0] of [[9, 5, 8, 2], [14, 12, 9, 3], [6, 13, 7, 4]]) { const t = f - t0; if (t < 0 || t > 5) continue; puff(sc, 36 + dx * sm(0, 4, t + 1), 78 + dy * sm(0, 4, t + 1) + t * 2.4, 14, r * sm(-1, 2, t) * (1 - sm(1.5, 6, t) * .7), t < 3 ? 0 : .3); }
}

function pour(sc, f) {
  // łuk od (0,0) do (200,0), szczyt 48; głowa dolatuje w klatce 3, ogon odrywa się od 6
  const head = [.24, .52, .8, 1.03, 1.03, 1.03, 1.03, 1.03, 1.03, 1.03][f], tail = [-.1, -.1, -.1, -.1, -.1, -.1, .22, .46, .68, .87][f];
  const at = (u) => [200 * u, 50 * 4 * u * (1 - u) + Math.sin(u * 9 - f * 1.9) * 1.1, 0];
  const thin = f < 6 ? 1 : 1 - (f - 5) * .13;
  rope(sc, 260, at, (u) => { if (u > head || u < tail) return 0;
    const pulse = Math.max(0, Math.cos((u * 3.2 - f * .27) * Math.PI * 2)) ** 3;                 // porcje cieczy jadą do sąsiada
    const end = f < 3 ? 3.4 * Math.exp(-(((u - head + .035) / .035) ** 2)) : 0;
    const t0 = f >= 6 ? sm(0, .1, u - tail) : 1;
    return (2.7 + 2.9 * pulse + end) * thin * Math.max(t0, .3); });
  // krople odrywające się od spodu łuku
  const q = rng(41); for (let i = 0; i < 9; i++) { const u = .1 + i * .1 + q() * .04, t = f - head0(u) - 1.4 * q(), r = 1.6 + q() * 1.3; if (t < .4 || t > 4.5) continue; const [x, y] = at(u); drop(sc, x + t * 3, y - 3 - 1.7 * t * t, 3, r * (1 - t * .1), .6, -t); }
  if (f >= 6) for (let i = 0; i < 4; i++) { const u = tail - .05 - i * .055; if (u > .02) drop(sc, ...at(u), 2.2 - i * .35, 1, .6); }
}
const head0 = (u) => u * 3.6;

// pęknięcia: łamane na przodzie bryły sąsiada (układ sąsiada: x −50…50, y 0…100)
const CRACKS = [{ p: [[-27, 71], [-20, 66], [-23, 59], [-14, 53], [-17, 45], [-9, 39]], t: 2, b: [[-14, 53], [-7, 57]] }, { p: [[21, 76], [15, 70], [21, 63], [14, 56], [18, 49]], t: 1, b: [[21, 63], [29, 60]] }, { p: [[4, 34], [11, 30], [7, 23], [15, 18], [12, 11]], t: 4, b: [[7, 23], [0, 19]] }];
function poly(sc, p, a, b, r, m, z) {
  const L = p.slice(1).map((q, i) => Math.hypot(q[0] - p[i][0], q[1] - p[i][1])), S = L.reduce((x, y) => x + y, 0);
  rope(sc, 90, (k) => { let d = lerp(a, b, k) * S, i = 0; while (i < L.length - 1 && d > L[i]) d -= L[i++]; const t = d / L[i]; return [lerp(p[i][0], p[i + 1][0], t), lerp(p[i][1], p[i + 1][1], t), z]; }, () => (b > a ? r : 0), m);
}
function patch(sc, f) {
  // uderzenie strumienia w górę bryły: płaska korona
  if (f < 4) { const w = [8, 19, 27, 30][f], sag = [0, 5, 12, 17][f];
    rope(sc, 60, (k) => { const c = k * 2 - 1; return [c * w, 91 - c * c * sag, 14]; }, (k) => { const c = Math.abs(k * 2 - 1); return [8, 6.5, 4.6, 2.6][f] * (1 - c * .45) * (f < 2 ? 1 : .55 + .55 * Math.abs(Math.sin(k * 8.5))); });
    if (f < 2) for (const [a, l] of [[-1.15, 20], [-.6, 13], [-.2, 24], [.35, 14], [.75, 22], [1.3, 16]]) rope(sc, 16, (k) => [Math.sin(a) * l * k * (1 + f * .5), 92 + Math.cos(a) * l * k * (f ? 1.1 : .7), 12], (k) => (f ? 2.6 : 4.4) * (1 - k * .55) + (k > .8 ? .9 : 0)); }
  const q = rng(913); for (let i = 0; i < 12; i++) { const vx = (q() - .5) * 17, vy = 8 + q() * 6, r = 1.7 + q() * 1.6, t = f - .3; if (t < 0 || t > 5.5) continue; drop(sc, vx * t, 90 + vy * t - 1.7 * t * t, 16, r * (1 - t * .1), vx, vy - 3.4 * t); }
  // strugi w dół do pęknięć; każda ma ciężką kroplę na czele, ogon wysycha
  for (const [x0, x1, y1, r, t0] of [[-22, -20, 40, 3.3, 1], [-6, -8, 26, 2.6, 2], [9, 12, 14, 3.1, 1], [23, 18, 47, 2.8, 1], [34, 35, 60, 2.2, 2]]) {
    const t = f - t0; if (t < 0) continue; const hd = sm(-.6, 4.6, t), tl = sm(2.4, 7.4, t); if (tl > .97) continue;
    rope(sc, 60, (k) => { const u = lerp(tl, hd, k); return [lerp(x0, x1, u) + Math.sin(u * 7 + x0) * 1.8, lerp(88, y1, u), 15]; }, (k) => (1.35 + .5 * Math.sin(k * 11 + x0) + (k > .86 ? r * .75 * Math.sin((k - .86) / .14 * Math.PI * .7) : 0)) * (1 - tl * .35)); }
  // szew: najpierw ciecz w rysie (jasna), potem rysa zamyka się od końców; w miejscu zamknięcia błysk
  for (const c of CRACKS) {
    const t = f - c.t; if (t < 0) continue; const open = Math.min(1, .45 + t * .4), cl = sm(2.6, 6.2, t), a = .5 * cl, b = open - .5 * cl;
    if (cl < 1) { poly(sc, c.p, a, b, 1.9, mat(K.goo, .4), 18); poly(sc, c.p, a, b, .8, mat(K.glow, t < 3 ? .95 : .6), 24); if (cl < .3) { poly(sc, c.b, .25, 1, 1.5, mat(K.goo, .4), 18); poly(sc, c.b, .25, .9, .6, mat(K.glow, .6), 24); } }
    const m = c.p[2], g = t - 5; if (g >= 0 && g < 3) star(sc, m[0] + 3, m[1] - 3, [5, 8, 4][g]);
  }
}
/** Błysk: krzyżyk z cienkich kostek (4 ramiona). */
function star(sc, x, y, r) { for (const [w, h] of [[r * 2, 2], [2, r * 2]]) { const o = new THREE.Mesh(new THREE.BoxGeometry(w, h, 1), mat(K.glow, .95)); o.position.set(x, y, 27); sc.add(o); } ball(sc, x, y, 27, Math.min(3, r * .5), mat(K.glow, .95)); }

const PUFFS = (() => { const q = rng(5150), o = []; for (let i = 0; i < 34; i++) { const s = i % 2 ? 1 : -1, low = i < 18; o.push({ x0: s * q() * 26, x1: low ? s * (10 + q() * 56) : s * q() * 38, y0: 6 + q() * 10, y1: low ? 6 + q() * 24 : 34 + q() * 66, r: low ? 11 + q() * 6 : 11 + q() * 7, t0: low ? q() * 1.2 : .5 + q() * 2, z: 10 + q() * 22, die: 6.4 + q() * 4.6 }); } return o; })();
function steam(sc, f) {
  // zielony zapłon pod bryłą, potem para bucha bokami i do góry, rzednie dziurami
  if (f < 4) { const w = [16, 34, 40, 38][f]; rope(sc, 60, (k) => [lerp(-w, w, k), 5 + Math.abs(Math.sin(k * 13 + f)) * [6, 9, 6, 3][f], 38], (k) => [5, 5.4, 4, 2.4][f] * (.55 + .5 * Math.abs(Math.cos(k * 10 + f * 2)))); }
  for (const p of PUFFS) { const t = f + 1 - p.t0; if (t <= 0) continue; const m = 1 - Math.exp(-t * .62), left = 1 - sm(p.die - 3.4, p.die, f);
    puff(sc, lerp(p.x0, p.x1, m), lerp(p.y0, p.y1, m) + t * 2, p.z, p.r * sm(-.4, 2.6, t) * left, left < .75 ? .3 : 0); }
  const q = rng(88); if (f > 0) for (let i = 0; i < 10; i++) { const s = i % 2 ? 1 : -1, vx = s * (4 + q() * 9), vy = 9 + q() * 10, r = 1.8 + q() * 1.2, t = f - .4; const y = 8 + vy * t - 1.6 * t * t; if (t > 6 || y < 0 || r * (1 - t * .1) < .9) continue; drop(sc, vx * t, y, 40, r * (1 - t * .1), vx, vy - 3.2 * t); }
}

const DRAW = { level, cast, pour, patch, steam };
window.api = { frames: LIST.length, render(i) {
  const { t, f } = LIST[i], sc = new THREE.Scene(); DRAW[t.name](sc, f);
  const s = SS / t.px; R.setSize(t.w * s, t.h * s, false);
  const cam = new THREE.OrthographicCamera(-t.ax, t.w - t.ax, 0, 0, 1, 900);
  // stopy pułapki leżą 58 px pod środkiem kamery bryły; pour liczy od własnego zera
  const base = t.name === 'pour' ? -TY * CT : -58; cam.top = base + t.ay; cam.bottom = base + t.ay - t.h;
  cam.position.set(0, TY + ST * 300, CT * 300); cam.lookAt(0, TY, 0); cam.updateProjectionMatrix(); R.render(sc, cam);
  return R.domElement.toDataURL('image/png'); } };
window.ready = true;
