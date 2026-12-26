// Rozruch / Overdrive – 4 taśmy: cast (zębatka we wnęce), fly (rozpędzone koło w łuku prądu), hit (kopnięcie
// rozruchowe pod pułapką), spark (dogasające iskry, pętla). Jednostka = 1 logiczny piksel (w pliku 2×2).
// Wyjście: R = jasność, G = materiał / 10 (pack.py składa z tego rampy tokenów).
import * as THREE from 'three';
const SS = 8, V = (x, y, z) => new THREE.Vector3(x, y, z);
const STEAM = 1, STEEL = 2, RED = 3, VOLT = 4, DARK = 5, HOT = 6, HEAT = 7, HALO = 8;
let seed = 7;
const rnd = () => { seed = (seed + 0x6D2B79F5) | 0; let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
  t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd(), clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };

const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const VS = `varying vec3 n, p, l; void main(){ l = position; vec4 w = modelMatrix*vec4(position,1.); p = w.xyz;
  n = mat3(modelMatrix)*normal; gl_Position = projectionMatrix*viewMatrix*w; }`;
const NOISE = `float h(vec3 q){ return fract(sin(dot(q, vec3(12.99,78.23,37.72)))*43758.5453); }
  float ns(vec3 q){ vec3 i=floor(q), f=fract(q); f=f*f*(3.-2.*f);
  return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
   mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }`;
// gain – jasność bazowa, erode 0..1 – ile kłębu zjadł szum, flat – świeci własnym światłem
function mat(id, o = {}) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: VS,
    uniforms: { gain: { value: o.gain ?? 1 }, erode: { value: 0 }, t: { value: 0 } },
    fragmentShader: `varying vec3 n, p, l; uniform float gain, erode, t; ${NOISE}
    void main(){ float a = 1.;
      ${id === STEAM ? 'float q = ns(l*2.3+t); if (q < erode) discard;' : ''}
      vec3 f = ${id === STEEL || id === RED ? 'normalize(cross(dFdx(p), dFdy(p)))' : 'normalize(n)'};
      float s = clamp(dot(f, normalize(vec3(-.5,.62,.6)))*.62+.38, 0., 1.);
      ${id === STEAM ? 's = s*.8 + ns(l*2.+7.+t)*.3 - erode*.25;' : ''}
      ${o.flat ? 's = 1.;' : ''}
      gl_FragColor = vec4(clamp(s*gain, 0., 1.), ${id}.0/10., 0., 1.); }` });
}
// żar / poświata: płaska tarcza, jasność = krycie (pack.py zamienia je w raster)
function glowMat(id) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, depthWrite: false, vertexShader: VS,
    uniforms: { gain: { value: 1 }, r0: { value: 0 }, r1: { value: 1 }, t: { value: 0 } },
    fragmentShader: `varying vec3 n, p, l; uniform float gain, r0, r1, t; ${NOISE}
    void main(){ float r = length(l.xy); float a = atan(l.y, l.x);
      float w = (ns(vec3(cos(a)*3., sin(a)*3., t))-.5)*.22;
      float v = smoothstep(r0-.16, r0, r+w)*(1.-smoothstep(r0, r1, r+w))*gain;
      if (v < .06) discard; gl_FragColor = vec4(v, ${id}.0/10., 0., 1.); }` });
}
const box = new THREE.BoxGeometry(1, 1, 1), ball = new THREE.IcosahedronGeometry(1, 3), disc = new THREE.CircleGeometry(1, 48);

function gearGeo(ro, rt, rh, teeth, depth) { // ro – dno zębów, rt – wierzch, rh – otwór
  const s = new THREE.Shape(), st = Math.PI * 2 / teeth;
  for (let i = 0; i < teeth; i++) {
    const a = i * st + Math.PI / 2;
    for (const [r, k] of [[ro, -.5], [ro, -.24], [rt, -.2], [rt, .2], [ro, .24]]) {
      const x = Math.cos(a + k * st) * r, y = Math.sin(a + k * st) * r;
      if (i === 0 && k === -.5) s.moveTo(x, y); else s.lineTo(x, y);
    }
  }
  s.closePath();
  const h = new THREE.Path(); h.absarc(0, 0, rh, 0, Math.PI * 2, true); s.holes.push(h);
  const g = new THREE.ExtrudeGeometry(s, { depth, bevelEnabled: true, bevelSize: .5, bevelThickness: .7, bevelSegments: 1, curveSegments: 24 });
  g.translate(0, 0, -depth / 2); return g;
}
function chevronGeo(w, h, th, d) {
  const s = new THREE.Shape();
  s.moveTo(-w, -h); s.lineTo(0, 0); s.lineTo(w, -h); s.lineTo(w, -h + th); s.lineTo(0, th); s.lineTo(-w, -h + th); s.closePath();
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false });
}
// łamany łuk prądu w przestrzeni (gruby na w)
function bolt(sc, pts, w, id = VOLT, gain = 1) {
  const m = mat(id, { flat: true, gain });
  for (let i = 0; i + 1 < pts.length; i++) {
    const d = pts[i + 1].clone().sub(pts[i]), L = d.length(), b = new THREE.Mesh(box, m);
    b.scale.set(w, L + w * .6, w); b.position.copy(pts[i]).addScaledVector(d, .5);
    b.quaternion.setFromUnitVectors(V(0, 1, 0), d.normalize()); sc.add(b);
  }
}
// iskra: pręcik wzdłuż prędkości
function spark(sc, p, v, len, w, id, gain) {
  const m = new THREE.Mesh(box, mat(id, { flat: true, gain }));
  m.scale.set(w, len, w); m.position.copy(p); m.quaternion.setFromUnitVectors(V(0, 1, 0), v.clone().normalize()); sc.add(m);
}
function puff(sc, p, r, erode, t, gain = 1) {
  if (r <= .3 || erode >= .95) return;
  const m = new THREE.Mesh(ball, mat(STEAM, { gain })); m.material.uniforms.erode.value = erode; m.material.uniforms.t.value = t;
  m.scale.set(r, r * .92, r); m.position.copy(p); sc.add(m);
}
function glow(sc, id, r, gain, r0, r1, t, pos, flat) {
  const m = new THREE.Mesh(disc, glowMat(id)); const u = m.material.uniforms;
  u.gain.value = gain; u.r0.value = r0; u.r1.value = r1; u.t.value = t;
  m.scale.setScalar(r); m.position.copy(pos); if (flat) m.rotation.x = -Math.PI / 2; sc.add(m);
}

// ---- cast 64×64, 14 kl. ------------------------------------------------------------------------------------------
const bigGear = gearGeo(8.6, 11.6, 5.6, 8, 3), chev = chevronGeo(4.4, 3.4, 2.4, 1.6);
const CAST_A = [0, -4, 6, 20, 42, 74, 116, 168, 228, 290, 338, 372, 394, 405]; // kąt: cofnięcie sprężyny i zryw
const cSpark = Array.from({ length: 54 }, () => ({ a: rr(0, 6.28), born: rr(1.6, 9), v: rr(4.4, 8.4), life: rr(1.8, 3.4), hot: rnd(), z: rr(4, 9) }));
const cPuff = Array.from({ length: 26 }, (_, i) => ({ s: i % 2 ? 1 : -1, born: rr(1.5, 8.5), vx: rr(.7, 2), vy: rr(.9, 2.5), r: rr(2.6, 4.6), life: rr(4, 6), t: rr(0, 40) }));
function cast(sc, i) {
  const ang = CAST_A[i] * Math.PI / 180, sp = i ? (CAST_A[i] - CAST_A[i - 1]) / 62 : 0, k = Math.max(0, sp);
  const back = new THREE.Mesh(disc, mat(DARK, { flat: true, gain: .3 }));
  back.scale.setScalar(12.6); back.position.z = -6; sc.add(back);
  if (k > .2) glow(sc, HEAT, 17, k * .95, .55, 1, i * .7, V(0, 0, -5));
  const g = new THREE.Mesh(bigGear, mat(STEEL, { gain: 1.08 })); g.rotation.z = -ang; g.rotation.x = 0; sc.add(g);
  if (k > .3) for (let t = 0; t < 8; t++) { // smuga za zębem – prędkość widać bez rozmycia
    const len = Math.min(.68, k * .62), a = -ang + t * Math.PI / 4 + Math.PI / 2;
    const ring = new THREE.Mesh(new THREE.RingGeometry(9.4, 11.4, 10, 1, a, len), mat(STEEL, { flat: true, gain: .42 })); ring.position.z = 1; sc.add(ring);
    if (t % 2 === 0 && k > .55) { const hot = new THREE.Mesh(new THREE.RingGeometry(11.6, 12.8, 10, 1, a, len * 1.3), mat(HOT, { flat: true, gain: .55 })); hot.position.z = 2; sc.add(hot); }
  }
  for (const [n, y] of [[0, 2.7], [1, -1.4]]) { // strzałki stoją, biegnie po nich żar
    const c = new THREE.Mesh(chev, mat(RED, { flat: true, gain: clamp((n ? .3 : .5) + k * (((i + n) % 2) ? .55 : .3)) }));
    c.position.set(0, y - .6, 3); c.scale.setScalar(.86); sc.add(c);
  }
  if (i >= 4 && i <= 10) for (let b = 0; b < 2; b++) { // łuki prądu po obręczy
    const a0 = i * 2.1 + b * 3.14, pts = [];
    for (let j = 0; j <= 5; j++) { const a = a0 + j * .27, r = 13.4 + ((j * 7 + i * 3 + b) % 3) * 1.5; pts.push(V(Math.cos(a) * r, Math.sin(a) * r, 6)); }
    bolt(sc, pts, 1.05, VOLT, (b + i) % 3 ? .8 : 1);
  }
  for (const s of cSpark) { const u = i - s.born; if (u <= 0 || u > s.life) continue;
    const tx = Math.sin(s.a), ty = -Math.cos(s.a), e = (1 - Math.exp(-.42 * u)) / .42; // stycznie, zgodnie z obrotem
    const vx = tx * s.v + Math.cos(s.a) * s.v * .5, vy = ty * s.v + Math.sin(s.a) * s.v * .5;
    const p = V(Math.cos(s.a) * 11 + vx * e, Math.sin(s.a) * 11 + vy * e - .22 * u * u, s.z);
    spark(sc, p, V(vx, vy - .44 * u, 0), 4.4 * (1 - u / s.life) + 1, 1.05, s.hot < .3 ? VOLT : HOT, 1 - .75 * u / s.life); }
  for (const q of cPuff) { const u = i - q.born; if (u <= 0 || u > q.life) continue; const l = u / q.life;
    puff(sc, V(q.s * (7 + q.vx * u), 7 + q.vy * u, -8), q.r * (.55 + l * 1.2), .15 + l * .75, q.t, .95); }
}

// ---- fly 72×48, 8 kl., pętla; lot w lewo-górę, ogon w prawo-dół -----------------------------------------------
const smallGear = gearGeo(4.6, 7, 2, 8, 2.6), TAIL = V(.9, -.43, 0), SIDE = V(.43, .9, 0);
const fPuff = Array.from({ length: 20 }, (_, i) => ({ ph: i / 20 * 8, o: rr(-4, 4), r: rr(3.4, 5.4), t: rr(0, 40) }));
const fSpark = Array.from({ length: 20 }, (_, i) => ({ ph: rr(0, 8), o: rr(-6, 6), l: rr(4, 9), hot: rnd() }));
function fly(sc, i) {
  glow(sc, HALO, 13, .8, .3, 1, i * 1.3, V(0, 0, -6));
  const g = new THREE.Mesh(smallGear, mat(STEEL, { gain: 1.15 })); g.rotation.z = -(i * 45 / 8 * 3) * Math.PI / 180; sc.add(g);
  const c = new THREE.Mesh(ball, mat(HOT, { flat: true, gain: 1 })); c.scale.setScalar(1.9); c.position.z = 3; sc.add(c);
  for (const s of [-1, 1]) { // dwa warkocze prądu od koła w ogon
    const pts = []; for (let j = 0; j <= 8; j++) { const w = (((j * 5 + i * 3 + (s > 0 ? 2 : 0)) % 4) - 1.5) * 1.5;
      pts.push(TAIL.clone().multiplyScalar(2 + j * 5).addScaledVector(SIDE, s * (8.4 * Math.exp(-j * .3)) + w).setZ(j < 2 ? -4 : 5)); }
    bolt(sc, pts, 1.15, VOLT, s > 0 ? .8 : .4);
  }
  for (const q of fPuff) { const l = ((i + q.ph) % 8) / 8;
    puff(sc, TAIL.clone().multiplyScalar(5 + l * 40).addScaledVector(SIDE, q.o * (1 + l * .5)).setZ(-10), q.r * (1.15 - l * .35), .12 + l * .7, q.t, .95); }
  for (const q of fSpark) { const l = ((i * 2 + q.ph) % 8) / 8;
    spark(sc, TAIL.clone().multiplyScalar(6 + l * 38).addScaledVector(SIDE, q.o).setZ(4), TAIL, q.l * (1 - l * .6), 1.05, q.hot < .75 ? HOT : VOLT, 1 - l * .7); }
}

// ---- hit 96×96, 13 kl. -------------------------------------------------------------------------------------------
const hSpark = Array.from({ length: 96 }, (_, i) => { const big = i < 60;
  return { a: i / 96 * 6.283 * 5 + rr(-.1, .1), born: big ? rr(.7, 2) : rr(2.5, 6.5), out: rr(2, 5.2), tan: rr(1.5, 4.5), up: rr(3.4, big ? 9.4 : 6), life: rr(3.2, 6), hot: rnd() }; });
const hPuff = [];
for (const s of [-1, 1]) for (let i = 0; i < 17; i++) hPuff.push({ x: s * rr(21, 26), z: rr(-6, 8), y: 2, vx: s * rr(.4, 3), vy: rr(1.4, 8.5), born: rr(1, 4), r: rr(3.4, 6), life: rr(5, 8), t: rr(0, 40) });
for (let i = 0; i < 26; i++) hPuff.push({ x: rr(-9, 9), z: -20, y: rr(46, 50), vx: rr(-2.2, 2.2), vy: rr(1.4, 5), born: rr(1.2, 5), r: rr(4, 7), life: rr(5, 7.5), t: rr(0, 40) });
const flames = Array.from({ length: 18 }, (_, i) => ({ a: i / 18 * 6.283 + rr(-.1, .1), h: rr(9, 19), ph: rr(0, 6) }));
const cone = new THREE.ConeGeometry(1, 1, 7); cone.translate(0, .5, 0);
const bigChev = chevronGeo(13, 9, 5.4, 3);
function hit(sc, i) {
  const grow = [.35, .8, 1, 1.08, 1.12, 1.14, 1.15, 1.16, 1.16, 1.16, 1.16, 1.16, 1.16][i];
  const heat = [.55, 1, 1, .95, .85, .72, .6, .5, .4, .32, .24, .16, .1][i];
  glow(sc, HEAT, 30 * grow, heat, .62, 1.12, i * .6, V(0, .2, 0), true);
  if (i >= 1 && i <= 4) { // fala uderzenia po posadzce
    const r = [0, 29, 36, 41, 44][i], w = [0, 3.4, 2.4, 1.6, .9][i];
    const m = new THREE.Mesh(new THREE.RingGeometry(r - w, r, 56), mat(i < 3 ? HOT : VOLT, { flat: true, gain: [0, 1, .85, .9, .6][i] })); m.rotation.x = -Math.PI / 2; m.position.y = .4; sc.add(m);
  }
  const fl = [0, .75, 1, .92, .7, .5, .32, .16, 0, 0, 0, 0, 0][i];
  if (fl) for (const f of flames) { const hgt = f.h * fl * (.72 + .28 * Math.sin(f.ph + i * 2.3));
    for (const [k, gain, id] of [[1, .45, HOT], [.5, .75, HOT]]) { const m = new THREE.Mesh(cone, mat(id, { flat: true, gain }));
      m.scale.set(2.1 * k, hgt * k, 2.1 * k); m.position.set(Math.cos(f.a) * 27, 0, Math.sin(f.a) * 27 + (k < 1 ? .8 : 0)); sc.add(m); } }
  if (i >= 1 && i <= 5) for (let b = 0; b < 4; b++) { // prąd wspina się po bokach pułapki
    const s = b % 2 ? 1 : -1, pts = [], x0 = s * (27 - (b > 1 ? 5 : 0)), top = [0, 14, 30, 40, 44, 46][i], bot = [0, 0, 2, 10, 22, 34][i];
    for (let j = 0; j <= 5; j++) pts.push(V(x0 - s * j * .7 + (j % 2 ? 1 : -1) * (1.6 + ((j * 5 + i * 7 + b * 3) % 4)) * Math.min(1, (top - bot) / 30), bot + (top - bot) * j / 5, 26));
    bolt(sc, pts, 1.15, VOLT, (b + i) % 4 ? .75 : 1);
  }
  if (i >= 3 && i <= 10) for (let n = 0; n < 2; n++) { // strzałki z ikony zaklęcia po bokach (taśma leży pod pułapką)
    const u = i - 3 - n * .8; if (u < 0) continue; const y = 40 + 30 * (1 - Math.exp(-u * .6)) - n * 8;
    const c = new THREE.Mesh(bigChev, mat(RED, { flat: true, gain: clamp((i < 6 ? 1 : 1.25 - (i - 3) * .125) - n * .28) }));
    const thin = i > 8 ? .55 : 1; c.scale.set(.72, .74 * thin, 1); for (const s of [-1, 1]) { const d = c.clone(); d.position.set(s * 36, y - 22, 30); sc.add(d); } }
  for (const s of hSpark) { const u = i - s.born; if (u <= 0 || u > s.life) continue; const G = .85;
    const rx = Math.cos(s.a), rz = Math.sin(s.a), e = (1 - Math.exp(-.3 * u)) / .3, d = Math.exp(-.3 * u);
    const vx = rx * s.out - rz * s.tan, vz = rz * s.out + rx * s.tan, y = s.up * e - G * u * u * .5; if (y < 0) continue;
    spark(sc, V(rx * 27 + vx * e, 1 + y, rz * 27 + vz * e), V(vx * d, s.up * d - G * u, vz * d), 7 * (1 - u / s.life) + 1, .85, s.hot < .25 ? VOLT : HOT, u / s.life < .62 ? 1 : .7); }
  for (const q of hPuff) { const u = i - q.born; if (u <= 0 || u > q.life) continue; const l = u / q.life, e = (1 - Math.exp(-.35 * u)) / .35;
    puff(sc, V(q.x + q.vx * e, q.y + q.vy * e * 1.3, q.z), q.r * (.6 + l * .95), .1 + l * .85, q.t); }
}

// ---- spark 88×48, 10 kl., pętla (~0,7 s) ----------------------------------------------------------------------------
const pSpark = Array.from({ length: 34 }, (_, i) => { const at = [[-24, 8], [22, 12], [4, 18], [-10, 14]][i % 4], b = [0, 3, 6, 8][i % 4];
  return { x: at[0], z: at[1], born: b + rr(0, 1.2), vx: rr(-2.6, 2.6) + Math.sign(at[0]) * 1.2, vy: rr(2.4, 6), life: rr(2.6, 4.4), hot: rnd() }; });
const pPuff = Array.from({ length: 12 }, (_, i) => ({ s: i % 2 ? 1 : -1, ph: i / 12 * 10, vx: rr(.2, .8), vy: rr(1.4, 2.4), r: rr(2.4, 3.8), t: rr(0, 40) }));
function sparkT(sc, i) {
  glow(sc, HEAT, 32, .46 + .16 * Math.cos(i / 10 * 6.283), .66, 1.05, Math.cos(i / 10 * 6.283) * .5, V(0, .2, 0), true);
  for (const s of pSpark) { const u = (i - s.born + 20) % 10; if (u <= 0 || u > s.life) continue; const y = s.vy * u - .8 * u * u; if (y < 0) continue;
    spark(sc, V(s.x + s.vx * u, 2 + y, s.z), V(s.vx, s.vy - 1.6 * u, 0), 4.2 * (1 - u / s.life) + 1.1, 1.1, s.hot < .4 ? VOLT : HOT, u / s.life < .6 ? 1 : .7); }
  for (const [n, x] of [[0, -24], [3, 22], [6, 4], [8, -10]]) { const u = (i - n + 10) % 10; if (u > 1) continue; // zwarcie w chwili strzału
    const pts = [0, 1, 2, 3].map((j) => V(x + (j % 2 ? 2.4 : -2) + n % 3, 1 + j * (u ? 2 : 3.6), 24)); bolt(sc, pts, 1.1, VOLT, u ? .4 : .8); }
  for (const q of pPuff) { const l = ((i + q.ph) % 10) / 10;
    puff(sc, V(q.s * (25 + q.vx * l * 10), 2 + q.vy * l * 10, -6), q.r * (.5 + l), .2 + l * .75, q.t, .9); }
}

const TILT = Math.asin(.36);
const TAPES = { cast: [cast, 64, 64, 32, 32, 14, 0], fly: [fly, 72, 48, 20, 32, 8, 0], hit: [hit, 96, 96, 48, 18, 13, TILT], spark: [sparkT, 88, 48, 44, 14, 10, TILT] };
window.api = { list: Object.entries(TAPES).map(([k, v]) => [k, v[5]]), render(name, i) { // [w, h, kotwica x, kotwica y od dołu]
  const [fn, w, h, ax, ay, , tilt] = TAPES[name], sc = new THREE.Scene();
  R.setSize(w * SS, h * SS, false);
  const cam = new THREE.OrthographicCamera(-ax, w - ax, h - ay, -ay, -400, 400);
  cam.position.set(0, 100 * Math.sin(tilt), 100 * Math.cos(tilt)); cam.lookAt(0, 0, 0); cam.updateMatrixWorld();
  fn(sc, i); R.render(sc, cam); const u = R.domElement.toDataURL('image/png');
  sc.traverse((o) => { if (o.material) o.material.dispose(); }); return u;
} };
window.ready = true;
