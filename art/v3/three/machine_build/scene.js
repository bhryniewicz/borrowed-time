// Gniazdo w posadzce z three.js: klapa, szyb, podest na czterech śrubach, kotwy, para, iskry, błysk. Wynik: bufory (normalne, materiał, głębia,
// numer części), farbę kładzie boss_figures/_mat/mat_look.py. Posadzka jest „dziurą” w obrazie: zasłania, ale się nie rysuje (część 0).
import * as T from 'three';
import * as M from './motion.js';
const { h, seg, smooth, HIT } = M;

export const FRAMES = M.FRAMES, W = 300, H = 230, FOOT = [150, 158], S = 1.5, K = 2, PITCH = 30;   // FOOT: środek gniazda w kadrze; S: px pliku na px gry
const U = S / 32;                            // miara mat_look: 32 px taśmy
const MAT = { posadzka: 0, obrecz: 1, szyb: 2, klapa: 3, podest: 4, sruba: 5, kotwa: 6, pas: 7, para: 8, iskra: 9, blysk: 10, krata: 11 };
const ren = new T.WebGLRenderer({ antialias: false });
const rt = new T.WebGLRenderTarget(W * S * K, H * S * K, { type: T.FloatType, minFilter: T.NearestFilter, magFilter: T.NearestFilter });
const cam = new T.OrthographicCamera(-FOOT[0], W - FOOT[0], FOOT[1], FOOT[1] - H, 1, 2000), a = PITCH * Math.PI / 180;
cam.position.set(0, Math.sin(a) * 800, Math.cos(a) * 800); cam.lookAt(0, 0, 0);
const mat = (side = T.DoubleSide) => [
  'gl_FragColor = vec4(normalize(n) * (gl_FrontFacing ? 1. : -1.), m);', 'gl_FragColor = vec4(r * U, d * U, part);'].map((f) => new T.ShaderMaterial({ side,
  uniforms: { m: { value: 0 }, part: { value: 0 }, U: { value: U } },
  vertexShader: 'varying vec3 n; varying vec2 r; varying float d; void main(){ vec4 p = modelViewMatrix * vec4(position, 1.); d = p.z + 800.; n = normalMatrix * normal; r = vec2(position.x, position.y - position.z); gl_Position = projectionMatrix * p; }',
  fragmentShader: `uniform float m, part, U; varying vec3 n; varying vec2 r; varying float d; void main(){ ${f} }` }));
let sc, part;
const add = (geo, m, pos = [0, 0, 0], { id, rot, scale, side } = {}) => {
  const q = new T.Mesh(geo); q.position.set(...pos); if (rot) q.rotation.set(...rot); if (scale) q.scale.set(...scale);
  q.userData = mat(side); const n = m === 'posadzka' ? 0 : id ?? ++part;
  for (const x of q.userData) { x.uniforms.m.value = MAT[m]; x.uniforms.part.value = n; }
  sc.add(q); return q;
};
const cyl = (r, y0, y1, m, x = 0, z = 0, o = {}) => add(new T.CylinderGeometry(o.r1 ?? r, r, y1 - y0, o.n ?? 40, 1, o.open ?? false), m, [x, (y0 + y1) / 2, z], o);
/** Płaska bryła z obrysu w planie (x, z), od y0 do y1. */
const slab = (shape, y0, y1, m, o = {}) => { const g = new T.ExtrudeGeometry(shape, { depth: y1 - y0 - 2, bevelThickness: 1, bevelSize: 1, bevelOffset: -1, bevelSegments: 1, curveSegments: 48 }); g.rotateX(Math.PI / 2); return add(g, m, [o.x ?? 0, y1 - 1, o.z ?? 0], o); };
const circle = (r, hole) => { const s = new T.Shape(); s.absarc(0, 0, r, 0, Math.PI * 2); if (hole) { const q = new T.Path(); q.absarc(0, 0, hole, 0, Math.PI * 2, true); s.holes.push(q); } return s; };
const CORNERS = [[-66, -50], [66, -50], [-66, 50], [66, 50]];

function floor() {                           // posadzka zasłania wszystko pod sobą poza otworem i uszami kotew
  const s = new T.Shape([[-400, -400], [400, -400], [400, 400], [-400, 400]].map((p) => new T.Vector2(...p))), q = new T.Path();
  q.absarc(0, 0, M.HOLE + 6, 0, Math.PI * 2, true); s.holes.push(q);   // brzeg pod obręczą, nie na jej krawędzi
  for (const [x, z] of CORNERS) { const e = new T.Path(); e.absarc(x, z, 8, 0, Math.PI * 2, true); s.holes.push(e); }
  const g = new T.ShapeGeometry(s, 64); g.rotateX(-Math.PI / 2); g.scale(1, 1, -1); add(g, 'posadzka');
}
function anchorAt(f, i) {
  const [x, z] = CORNERS[i], y = M.anchor(f, i), e = { n: 32 };
  if (y < -14 && f > 20) return;
  cyl(4.2, y - 60, y + 4, 'sruba', x, z, e);
  cyl(10.5, y + 3, y + 13, 'kotwa', x, z, { ...e, r1: 9 });
  cyl(8.5, y + 13, y + 19, 'pas', x, z, { ...e, r1: 6.5 });
  add(new T.ConeGeometry(4.2, 12, 24), 'sruba', [x, y - 2, z], { rot: [Math.PI, 0, 0] });
}
/** Kłąb pary: kilka kul w jednym obrysie; puchnie szybko, potem się rozpada. */
function puff(i, age, life, x, y, z, r, to, id) {
  const u = age / life; if (u <= 0 || u >= 1) return;
  const e = 1 - (1 - u) ** 2.2, k = Math.min(1, u * 4.5) ** 0.6 * (1 - u ** 2.6);
  for (let j = 0; j < 4; j++) {
    const g = h(i, j) * 6.28, q = r * (0.55 + 0.45 * h(i, j + 9)) * k * (1 - 0.25 * (j % 2) * u), w = r * (0.5 + 0.55 * e);
    if (q > 1.5) add(new T.SphereGeometry(q, 20, 14), 'para', [x + to[0] * e + Math.cos(g) * w * 0.8, y + to[1] * e + (h(i, j + 4) - 0.3) * w * 0.7, z + to[2] * e + Math.sin(g) * w * 0.4], { id });
  }
}
function spark(x, y, z, v, age, life, r) {
  const u = age / life; if (u <= 0 || u >= 1) return;
  const g = 330, vy = v[1] - g * age, at = new T.Vector3(x + v[0] * age, Math.max(1, y + v[1] * age - g * age * age / 2), z + v[2] * age);
  const d = new T.Vector3(v[0], vy, v[2]), L = Math.min(13, 4 + d.length() * 0.05) * (1 - u * 0.6);
  const m = add(new T.OctahedronGeometry(1), 'iskra', at.toArray(), { id: 900, scale: [r * (1 - u * 0.5), L, r * (1 - u * 0.5)] });
  m.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), d.normalize());
}
function flash(f, front) {                   // biały obrys obręczy: od uderzenia rozchodzi się i cieńczeje
  const u = (f - HIT) / 5; if (u < 0 || u >= 1) return;
  const r = 84 + 26 * (1 - (1 - u) ** 2), w = 4.6 * (1 - u) ** 0.8;
  const g = new T.TorusGeometry(r, w, 8, 60, Math.PI + 0.1); g.rotateZ(-0.05); g.rotateX(front ? Math.PI / 2 : -Math.PI / 2); g.scale(1, 0.5, 1); add(g, 'blysk', [0, 2, 0], { id: 950 });
}

function back(f) {
  const y = M.lift(f), turn = y * 0.16;
  slab(circle(M.RIM, M.HOLE), -4, 5, 'obrecz');
  for (const [x, z] of CORNERS) cyl(13, -3, 6, 'obrecz', x, z, { id: 1, n: 32 });
  cyl(M.HOLE, -230, -14, 'szyb', 0, 0, { open: true, side: T.BackSide, n: 64 });
  for (const q of [-30, -62]) { const g = new T.TorusGeometry(M.HOLE - 1, 3, 10, 64); g.rotateX(Math.PI / 2); add(g, 'szyb', [0, q, 0]); }
  cyl(M.HOLE, -232, -230, 'szyb');
  const dx = M.lidOpen(f), dy = -M.lidDrop(f);
  if (dx < 71) for (const s of [-1, 1]) {    // połówki klapy z żebrem i uchwytem
    const q = new T.Shape(); q.absarc(0, 0, M.HOLE - 3.5, s > 0 ? -Math.PI / 2 : Math.PI / 2, s > 0 ? Math.PI / 2 : Math.PI * 1.5); q.closePath();
    slab(q, dy - 6, dy + 1, 'klapa', { x: s * (dx + 0.6) });
    const b = new T.Shape([[9, -46], [17, -46], [17, 46], [9, 46]].map(([p, r]) => new T.Vector2(s * p, r))); slab(b, dy, dy + 5, 'pas', { x: s * dx });
    for (const z of [-16, 16]) { const w = new T.Shape([[30, z - 4], [50, z - 4], [50, z + 4], [30, z + 4]].map(([p, r]) => new T.Vector2(s * p, r))); slab(w, dy, dy + 4, 'krata', { x: s * dx }); }
  }
  if (y > -125) {
    slab(circle(M.HOLE - 3), y - 9, y - 1, 'podest');
    slab(circle(M.HOLE - 12, M.HOLE - 19), y - 3, y + 1, 'pas');
    for (let i = -2; i <= 2; i++) { const q = new T.Shape([[i * 15 - 3, -24], [i * 15 + 3, -24], [i * 15 + 3, 24], [i * 15 - 3, 24]].map((p) => new T.Vector2(...p))); slab(q, y - 3, y + 0.6, 'krata'); }
    const low = 16 * smooth(seg(f, 20, 24));   // śruby: podest wspina się po gwincie, na końcu chowają się pod płytę
    for (const [x, z] of [[-40, -36], [40, -36], [-52, 12], [52, 12]]) {
      const top = -2 - low; if (top <= y + 1) continue;
      cyl(4.4, y - 2, top, 'sruba', x, z, { n: 24 });
      for (let q = Math.ceil((y + turn) / 8) * 8 - turn; q < top - 2; q += 8) if (q > y + 2) { const g = new T.TorusGeometry(5, 1.9, 8, 24); g.rotateX(Math.PI / 2); g.rotateZ(0.28); add(g, 'sruba', [x, q, z]); }
      cyl(8.5, y - 1, y + 5, 'kotwa', x, z, { n: 6 });
    }
  }
  for (const i of [0, 1]) anchorAt(f, i);
  const t = f / M.FPS;
  for (let i = 0; i < 7; i++) puff(i, f - 3 - i * 0.9, 12 + 4 * h(i, 1), (h(i, 2) - 0.5) * 92, -8, -26 + 20 * h(i, 3), 13 + 6 * h(i, 5), [(h(i, 6) - 0.5) * 60, 52 + 34 * h(i, 7), -10], 800);
  for (let i = 0; i < 5; i++) puff(20 + i, f - HIT + 0.5 - (i % 2), 10 + 2 * h(i, 21), -84 + 42 * i, 4, -44, 11 + 4 * h(i, 22), [(-84 + 42 * i) * 0.45, 20 + 10 * h(i, 23), -16], 801);
  for (let i = 0; i < 12; i++) spark(CORNERS[i % 2][0], 8, -50, [(h(i, 31) - 0.5) * 190, 90 + 110 * h(i, 32), -30], t - (HIT - 0.7) / M.FPS, 0.24 + 0.14 * h(i, 33), 2.4);
  flash(f, false);
}
function front(f) {
  for (const i of [2, 3]) anchorAt(f, i);
  const t = f / M.FPS;
  for (let i = 0; i < 6; i++) { const s = i % 2 ? 1 : -1, n = Math.floor(i / 2); puff(40 + i, f - HIT + 0.5 - n * 0.7, 9 + 3 * h(i, 41), s * (78 - n * 30), 2, 46 + n * 8, 10 + 4 * h(i, 42), [s * (34 - 12 * n), 10 + 9 * h(i, 43), 16], 810 + (s > 0)); }
  for (let i = 0; i < 20; i++) { const s = i % 2 ? 1 : -1; spark(66 * s, 8, 50, [s * (20 + 130 * h(i, 51)) * (h(i, 54) < 0.3 ? -0.8 : 1), 70 + 140 * h(i, 52), 60 * h(i, 53)], t - (HIT - 0.7) / M.FPS, 0.24 + 0.2 * h(i, 55), 2.6); }
  for (let i = 0; i < 9; i++) { const s = i % 2 ? 1 : -1; spark(52 * s, -4, 20, [-s * 60 * h(i, 61), 80 + 60 * h(i, 62), 20], t - (9.5 + i) / M.FPS, 0.2, 2.1); }   // gwint sypie iskrami w czasie jazdy
  flash(f, true);
}

/** Klatka `f` warstwy `back` | `front` → dwa bufory f32 (base64), wiersze od dołu. */
export function frame(layer, f) {
  sc = new T.Scene(); part = 0; floor(); (layer === 'back' ? back : front)(f);
  ren.setRenderTarget(rt); ren.setClearColor(0, 0);
  const out = [0, 1].map((p) => {
    sc.traverse((q) => { if (q.isMesh) q.material = q.userData[p]; });
    ren.clear(); ren.render(sc, cam);
    const buf = new Float32Array(rt.width * rt.height * 4); ren.readRenderTargetPixels(rt, 0, 0, rt.width, rt.height, buf);
    const b = new Uint8Array(buf.buffer); let s = ''; for (let i = 0; i < b.length; i += 32768) s += String.fromCharCode(...b.subarray(i, i + 32768)); return btoa(s);
  });
  sc.traverse((q) => { if (q.isMesh) { q.geometry.dispose(); q.userData.forEach((x) => x.dispose()); } });
  return out;
}
export const meta = () => ({ w: W * S, h: H * S, k: K, s: S, foot: FOOT.map((v) => v * S), frames: FRAMES, fps: M.FPS, hit: HIT, hole: M.HOLE, mat: MAT, lift: Array.from({ length: FRAMES }, (_, f) => Math.round(M.lift(f) * Math.cos(a) * 10) / 10) });
