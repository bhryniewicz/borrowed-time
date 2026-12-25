// Moneta jako bryła 3D: krążek z rantem, rowkiem i wybitą rogatą czaszką (ta sama mapa co art/v3/gen_coin_icons.py).
// 1 jednostka = 1 komórka taśmy, rzut równoległy. Shader oddaje numery, nie barwy: R = ton (TONE), G = numer bryły,
// B = głębokość. Obrys `void` i tokeny – pack.py. Każda taśma jest czystą funkcją klatki.
import * as THREE from 'three';

const TONE = { dark: 1, lo: 2, mid: 3, hi: 4, hot: 5 };  // void, gold-dark, gold, bone-shade, bone
const MARK = ['V.......V', 'V.......V', 'VV.....VV', '.VVVVVVV.', '.VVVVVVV.', '.V..V..V.', '.V..V..V.', '.VVVVVVV.',
  '..VVVVV..', '..V.V.V..'];
const seg = (t, a, b) => Math.min(1, Math.max(0, (t - a) / (b - a)));
const out3 = (u) => 1 - (1 - u) ** 3, smooth = (u) => u * u * (3 - 2 * u), lerp = (a, b, u) => a + (b - a) * u;
function rng(a) {
  return () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

const md = new Uint8Array(17 * 17 * 4);
MARK.forEach((r, j) => [...r].forEach((c, i) => { md[((16 - (j + 3)) * 17 + i + 4) * 4] = c === 'V' ? 255 : 0; }));
const markTex = new THREE.DataTexture(md, 17, 17); markTex.needsUpdate = true;

const VERT = `varying vec3 q; varying vec3 k; varying vec3 rad; varying vec3 wn;
void main(){ q = position; k = normal; vec2 d = length(position.xy) > .001 ? normalize(position.xy) : vec2(0.);
  rad = (modelViewMatrix * vec4(d, 0., 0.)).xyz; wn = normalize(normalMatrix * normal);
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }`;
// lico: q.xy w układzie krążka (promień 1); strefy jak w mapie symbolu (promień 8,35 komórki)
const FRAG = `uniform float id, mark, sweep, hot, shade, reed; uniform sampler2D tex; varying vec3 q, k, rad, wn;
void main(){ float r = length(q.xy) * 8.35, t = 3.; vec3 v = normalize(mat3(1.) * rad);
  float lit = r > .01 ? (-rad.x + rad.y) / max(length(rad), .001) : 0.;
  if (abs(k.z) < .5) {                                   // bok krążka: karbowany rant
    float a = atan(q.y, q.x) / 6.2832 * reed;
    t = wn.x * -.7 + wn.y * .7 > .62 ? 3. : 2.;
    if (reed > 0. && fract(a) < .4) t = t - 1.;
  } else {
    float s = dot(wn.xy, vec2(-1., .6));
    vec2 f = vec2(k.z > 0. ? q.x : -q.x, q.y);
    float g = (f.x - f.y * .8) - sweep;                   // połysk: ukośny pas po licu
    t = s < -.55 || shade > .5 ? 2. : 3.;
    bool rim = r > 7.1, groove = r > 6.1 && !rim;
    if (rim) { t = lit > .75 ? 4. : (lit < -.35 ? 2. : 3.); if (shade > .5) t = max(2., t - 1.); }
    if (groove) t = lit > .5 ? 2. : t;
    if (abs(g) < .20) t = rim || abs(g) < .09 ? 5. : 4.; else if (g > .30 && g < .42) t = 4.;
    if (hot > .5) t = rim || r > 6.1 ? 5. : 4.;
    if (mark > .5 && texture2D(tex, (f * 8.35 + 8.5) / 17.).r > .5) t = 1.;
  }
  if (hot > 1.5) t = 5.;
  gl_FragColor = vec4(t / 255., id / 255., 1. - gl_FragCoord.z, 1.); }`;

const G = {};
function coinGeo(th) {                                    // promień 1, grubość th, oś z
  return G[th] ||= new THREE.CylinderGeometry(1, 1, th, 72, 1).rotateX(Math.PI / 2).toNonIndexed();
}
let scene, n;
function put(geo, p, o = {}) {
  const m = new THREE.Mesh(geo, new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: FRAG, side: THREE.DoubleSide,
    uniforms: { id: { value: ++n }, mark: { value: o.mark ? 1 : 0 }, sweep: { value: o.sweep ?? 9 }, hot: { value: o.hot || 0 },
      shade: { value: o.shade ? 1 : 0 }, reed: { value: o.reed || 0 }, tex: { value: markTex } } }));
  m.position.set(...p); m.scale.setScalar(o.r || 1);
  if (o.rot) m.rotation.set(...o.rot, o.order || 'YXZ');
  if (o.q) m.quaternion.copy(o.q);
  scene.add(m);
  return m;
}
/** Iskra: czteroramienna gwiazda komórkowa o ramieniu `a`, zawsze przodem. */
function spark(x, y, a, z = 60, hot = 2) {
  if (a < .4) return;
  const g = new THREE.BufferGeometry(), c = Math.max(.5, a * .16), v = [];
  for (let i = 0; i < 4; i++) {
    const p = (l, s) => [Math.cos(i * Math.PI / 2 + s) * l, Math.sin(i * Math.PI / 2 + s) * l, 0];
    v.push(...p(a + .5, 0), ...p(c * 1.42, Math.PI / 4), 0, 0, 0, ...p(a + .5, 0), 0, 0, 0, ...p(c * 1.42, -Math.PI / 4));
  }
  g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3));
  g.setAttribute('normal', new THREE.Float32BufferAttribute(v.map((_, i) => (i % 3 === 2 ? 1 : 0)), 3));
  put(g, [x, y, z], { hot });
}
function ring(r, w, z = -30, hot = 0) {
  if (w > .3) put(new THREE.RingGeometry(r - w, r, 72), [0, 0, z], { hot });
}

// --- spoczynek: 17 klatek, czasy jak reel_idle_blood; kołysanie (1–7), połysk (9–16) -------------------------------
const ROCK = [0, .16, .30, .38, .30, .16, -.10, -.16, 0];
function idle(i) {
  const a = i < 9 ? ROCK[i] : 0;
  const sweep = i >= 9 ? lerp(-1.75, 1.75, (i - 9) / 7) : 9;
  put(coinGeo(.34), [0, 0, 0], { r: 8.35, mark: 1, rot: [0, -a, 0], sweep });
  if (i >= 13 && i <= 15) spark(6, 6, [2, 3, 2][i - 13]);
}

// --- wygrana: 59 klatek, uderzenie w 9 -----------------------------------------------------------------------------
const wr = rng(7), CHIPS = Array.from({ length: 9 }, (_, i) => ({ a: Math.PI * (.02 + .96 * (i + wr() * .6) / 9), v: .62 + wr() * .55,
  s: 5 + wr() * 9, r: 2.6 + wr() * 1.2, t: 9 + (i % 3) }));
const STARS = [[-13, 9, 12], [14, 4, 16], [-11, -9, 21], [12, 12, 27], [-15, 1, 33], [10, -11, 38], [6, 15, 46]];
function win(i) {
  // obrót: naciąg w lewo, wyrzut i 4 pełne obroty z tarciem, w 46 staje na wprost
  const wind = -.5 * Math.sin(Math.PI * .5 * seg(i, 0, 5)) * (1 - seg(i, 5, 7));
  const u = seg(i, 5, 46), ang = wind + Math.PI * 8 * (1 - (1 - u) ** 2.4);
  const k = 1 - .10 * Math.sin(Math.PI * seg(i, 1, 6)) + .55 * out3(seg(i, 5, 9)) - .17 * smooth(seg(i, 10, 20))
    - .38 * smooth(seg(i, 49, 56));
  const y = 3.5 * Math.sin(Math.PI * seg(i, 5, 17)) - 1.2 * Math.sin(Math.PI * seg(i, 1, 5)) + 1.2 * Math.sin(Math.PI * seg(i, 46, 51));
  const c = Math.cos(ang), side = Math.sin(ang) * Math.sign(c);
  // lico łapie światło w obrocie: pas połysku idzie za kątem; pełny błysk tylko w uderzeniu (bez migotania)
  const hot = i === 9 || i === 10 ? 2 : i === 11 ? 1 : 0;
  const sweep = i >= 46 && i <= 53 ? lerp(-1.75, 1.75, (i - 46) / 7) : i > 10 && i < 46 ? 2.6 * side : 9;
  put(coinGeo(.34), [0, y, 0], { r: 8.35 * k, mark: hot < 2, rot: [0, ang, 0], sweep, hot });
  if (i >= 9 && i <= 15) {
    const q = seg(i, 8, 16);
    ring(lerp(13, 22.5, out3(q)), 3.2 * (1 - q), -30, i < 11 ? 2 : 0);
    for (let j = 0; j < 8 && i < 14; j++) {              // promienie błysku
      const a = j * Math.PI / 4 + .39, l0 = lerp(14, 20, q), l1 = l0 + 5.5 * (1 - q);
      const g = new THREE.PlaneGeometry(l1 - l0, 1.3); g.translate((l0 + l1) / 2, 0, 0); g.rotateZ(a);
      put(g, [0, 0, -20], { hot: 2 });
    }
  }
  for (const h of CHIPS) {                                // drobne monety z wyrzutu
    const t = i - h.t; if (t < 0) continue;
    const x = Math.cos(h.a) * (11 + h.v * t), yy = Math.sin(h.a) * (9 + h.v * 1.9 * t) - .075 * t * t;
    if (yy < -21 || Math.abs(x) > 21 || yy > 21) continue;
    put(coinGeo(.5), [x, yy, -16], { r: h.r, rot: [.5 + t * .1, h.s + t * .55, 0] });
  }
  for (const [x, yy, t] of STARS) spark(x, yy, [1, 3, 4, 3, 2, 1][i - t] || 0);
}

// --- kopiec: 45 klatek, uderzenie w 21, wylot od 39 -----------------------------------------------------------------
const P = .42, R = 11, TH = .40, GROUND = -26;            // kamera z góry pod kątem P; dół kopca
const r3 = rng(41), jit = (a) => (r3() * 2 - 1) * a;
const SLOTS = [];                                         // {p: miejsce, n: przechył, t: lądowanie, from: skąd}
[[-30, -10, 10, 30], [-22, 0, 22], [-16, 16], [-12, 12]].forEach((xs, j) => xs.forEach((x) =>
  SLOTS.push({ p: [x, 2 + j * 4.3, 12 - 10 * j], tilt: [0, 0], t: -9, kind: 'old' })));
const heapH = (x, z) => Math.max(0, 31 - Math.hypot(x, z * 1.5) * .40);
for (let L = 0; L < 8; L++) {                             // warstwy stożka: heks z rozrzutem, tylko widoczny przód
  const rad = (31 - L * 4.3) / .40;
  for (let z = 44; z >= -8; z -= 14) for (let x = -88; x <= 88; x += 21) {
    const X = x + (Math.round(z / 14) % 2 ? 10 : 0) + jit(4), Z = z + jit(3), d = Math.hypot(X, Z * 1.5);
    if (d > rad || d < rad - 34) continue;                // sama skorupa kopca
    const s = .30 + jit(.16), a = Math.atan2(Z * 1.5, X);
    SLOTS.push({ p: [X, 2 + L * 4.3 + jit(.8), Z], tilt: [Math.sin(a) * s + jit(.12), -Math.cos(a) * s + jit(.12)], L, d });
  }
}
const fresh = SLOTS.filter((s) => s.kind !== 'old').sort((a, b) => a.L * 9 + a.d * .12 - b.L * 9 - b.d * .12 + jit(6));
fresh.forEach((s, i) => {
  const u = i / fresh.length;
  s.kind = u > .52 && u < .80 && s.d > 26 ? 'burst' : r3() < .42 && s.d > 24 ? 'slide' : 'drop';
  s.t = s.kind === 'burst' ? 27 + r3() * 6 : (s.kind === 'slide' ? 19.5 : 12.5) + (s.kind === 'slide' ? 11.5 : 18.5) * u + jit(1);
  if (s.d < 26) s.t = Math.min(s.t, 20 - r3() * 3);       // środek kopca gotowy, zanim siądzie duża moneta
  s.x0 = 28 + r3() * 26;
  s.sp = [r3() * 6, 4 + r3() * 5, r3() < .5 ? 1 : -1];
});
const TOPY = 47, ONE = 18.7;
const flat = (tx, tz) => new THREE.Quaternion().setFromEuler(new THREE.Euler(Math.PI / 2 + tx, 0, 0, 'XYZ'))
  .premultiply(new THREE.Quaternion().setFromEuler(new THREE.Euler(0, 0, tz)));
function pile(i) {
  const go = seg(i, 38, 44), pull = go ** 1.6;            // wylot: wszystko zapada się w punkt (stamtąd lecą żetony)
  const mid = [0, 14, 0];
  const kick = i >= 21 ? 1.8 * Math.exp(-(i - 21) * .55) * Math.cos((i - 21) * 1.5) : 0;
  SLOTS.forEach((s, j) => {
    let [x, y, z] = s.p; const side = x < 0 ? -1 : 1;   // nad środkiem stoi duża moneta – deszcz ją omija
    let rot = flat(s.tilt[0], s.tilt[1]), tum = 0;
    const d = s.t - i;
    if (s.kind === 'drop' && d > 0) {                     // z góry, z rozpędu
      if (d > 14) return;
      y += .62 * d * d + 3.0 * d; x += side * Math.max(0, s.x0 - Math.abs(x)) * Math.min(1, d / 4) + s.sp[2] * d * .3; tum = d;
    } else if (s.kind === 'slide') {                      // spada bliżej szczytu, potem zjeżdża po zboczu
      const T0 = s.t - 7, k = .42, x0 = side * Math.max(s.x0, Math.abs(x) * .55), z0 = z * k, y0 = heapH(x0, z0) * seg(i, -6, 26) + 5;
      if (i < T0) { const e = T0 - i; if (e > 14) return; x = x0; z = z0; y = y0 + .62 * e * e + 3 * e; tum = e; }
      else if (d > 0) { const w = 1 - (d / 7) ** 1.7; x = lerp(x0, x, w); z = lerp(z0, z, w); y = lerp(y0, y, w) + 1.5 * Math.abs(Math.sin(w * 9)) * (1 - w); tum = (1 - w) * 2; }
    } else if (s.kind === 'burst' && d > 0) {             // rozprysk spod dużej monety w chwili uderzenia
      if (i < 21) return;
      const w = 1 - d / (s.t - 21 + .001), h = 12 + 12 * (s.sp[1] - 4) / 5;
      x = lerp(side * (26 + Math.abs(x) * .3), x, w); z = lerp(z * .5, z, w); y = lerp(26, y, w) + 4 * h * w * (1 - w); tum = d;
    } else if (d > -4 && s.t > 0) y += [0, 2.2, 2.6, 1.2][Math.floor(-d)] || 0;  // odbicie
    if (s.t < 21 && i >= 21 && i < 27) y += Math.max(0, kick) * (1 - s.L / 9 || 1);
    if (tum) rot = new THREE.Quaternion().setFromEuler(new THREE.Euler(tum * .42 * s.sp[2], tum * .23, tum * .1)).multiply(rot);
    let r = R;
    if (go > 0) {
      const g = Math.min(1, pull * (1.0 + .5 * ((j * 37) % 10) / 10)); if (g >= 1) return;
      const sw = g * 1.6, X = lerp(x, 0, g), Z = lerp(z, 0, g);
      x = X * Math.cos(sw) - Z * Math.sin(sw); z = X * Math.sin(sw) + Z * Math.cos(sw); y = lerp(y, 26, g) + 22 * Math.sin(Math.PI * g);
      rot = new THREE.Quaternion().setFromEuler(new THREE.Euler(g * 5, g * 3 * s.sp?.[2] || g * 3, 0)).multiply(rot);
      r = R * (1 - .55 * g);
    }
    const deep = s.p[0] > 30 + s.p[1] * .5 && (j * 7) % 3 !== 0;   // strona od światła odwrócona
    put(coinGeo(TH), [x, y, z], { r, q: rot, shade: deep && !tum, reed: r > 9 ? 26 : 0, 
      sweep: tum ? (tum * .55 + j * .7) % 4 - 1.6 : !tum && go === 0 && (i + j * 5) % 23 < 4 && i > 6 ? -1.2 + .8 * ((i + j * 5) % 23) : 9 });
  });
  // duża moneta: chwieje się pod deszczem, wyskakuje z obrotem i siada na szczycie nowego kopca
  const j0 = seg(i, 10, 21), y0 = 33, base = lerp(y0, TOPY + 7, j0 >= 1 ? 1 : smooth(j0));
  const hop = 34 * 4 * j0 * (1 - j0) * (j0 < 1 ? 1 : 0), wob = i < 10 ? .10 * Math.sin(i * 1.5) * seg(i, 0, 3) : 0;
  const crouch = i >= 7 && i <= 10 ? -[1, 2.5, 3.5, 1.5][i - 7] : 0;
  const ang = Math.PI * 4 * (j0 < 1 ? out3(j0) * .96 + j0 * .04 : 1) + (i > 21 ? .5 * Math.exp(-(i - 21) * .22) * Math.sin((i - 21) * .9) : 0);
  if (pull < .8) {
    const side = Math.sin(ang) * Math.sign(Math.cos(ang));
    const m = put(coinGeo(.30), [0, 0, 0], { r: ONE * (1 - .75 * pull), mark: i !== 21 && i !== 22, hot: i === 21 || i === 22 ? 2 : i === 23 ? 1 : 0,
      sweep: i >= 29 && i <= 37 ? lerp(-1.8, 1.8, (i - 29) / 8) : j0 > 0 && j0 < 1 ? 2.6 * side : i <= 6 ? lerp(-1.75, 1.75, (i - .5) / 6) : 9 });
    const tilt = new THREE.Euler(-P, 0, 0);               // stoi przodem do kamery
    m.quaternion.setFromEuler(tilt).multiply(new THREE.Quaternion().setFromEuler(new THREE.Euler(0, ang + pull * 6, wob)));
    m.position.set(0, base + hop + crouch + kick - 14 * pull, 2 - 14 * (1 - j0) + 6 * j0);
  }
  if (i >= 21 && i <= 27) {
    const q = seg(i, 20, 28);
    const g = new THREE.RingGeometry(lerp(24, 84, out3(q)) - 5 * (1 - q), lerp(24, 84, out3(q)), 96); g.rotateX(-Math.PI / 2 + .25);
    put(g, [0, 20, -30], { hot: i < 24 ? 2 : 0 });
  }
  STAR3.forEach(([x, y, t]) => overlay.push([x, y, [2, 5, 7, 5, 3, 1][i - t] || 0]));
  if (go > .6) overlay.push([0, 8, i === 44 ? 5 : i === 43 ? 10 : 7]);
}
const STAR3 = [[-20, 24, 3], [22, 30, 21], [-26, 34, 23], [17, 38, 28], [-46, -10, 30], [40, -18, 33], [-34, 8, 35]];
let overlay = [];

const TAPES = { idle: [28, 28, 17, idle, 0], win: [48, 48, 59, win, 0], pile: [220, 160, 45, pile, P] };
const SS = 5, rr = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rr.setClearColor(0, 0);
document.body.appendChild(rr.domElement);
window.api = {
  tapes: Object.fromEntries(Object.entries(TAPES).map(([k, v]) => [k, v.slice(0, 3)])),
  render(kind, i) {
    const [w, h, , f, pitch] = TAPES[kind];
    rr.setSize(w * SS, h * SS, false);
    scene = new THREE.Scene(); n = 0; overlay = [];
    f(i);
    // symbol stoi pół komórki w lewo i w górę od środka płótna (17 komórek w 28)
    const o = kind === 'pile' ? 0 : .5, cam = new THREE.OrthographicCamera(-w / 2 + o, w / 2 + o, h / 2 - o, -h / 2 - o, 1, 500);
    if (pitch) { cam.position.set(0, Math.sin(pitch) * 250, Math.cos(pitch) * 250); cam.lookAt(0, 0, 0);
      cam.position.addScaledVector(new THREE.Vector3(0, 1, 0).applyQuaternion(cam.quaternion), -GROUND); }
    else cam.position.z = 250;
    rr.autoClear = true; rr.render(scene, cam);
    if (overlay.length) {
      scene = new THREE.Scene(); overlay.forEach(([x, y, a]) => spark(x, y, a, 0));
      const c2 = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 500); c2.position.z = 10;
      rr.autoClear = false; rr.clearDepth(); rr.render(scene, c2);
    }
    return rr.domElement.toDataURL('image/png');
  },
};
window.ready = true;
