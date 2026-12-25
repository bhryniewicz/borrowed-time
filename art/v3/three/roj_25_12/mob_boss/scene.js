// Boss piętra: rogaty demon-dyrektor na tronie z akt i łańcuchów. 1 jednostka ≈ 1 komórka (2 px w grze), ziemia y = 0,
// przód +z, kamera z lewej – postać zwrócona lekko w PRAWO (kierunek marszu hordy: od schodów po lewej).
// Przebiegi: id (R = materiał + 32 gdy ciało, G = obiekt, B = głębokość), lit (światło białe), glow (żar paleniska).
import * as THREE from 'three';

export const N = 160, S = 4;
export const COUNT = { idle: 6, attack: 8, hit: 4, die: 12, enrage: 6 }, HIT = 5;
const M = { file: 1, paper: 2, iron: 3, steel: 4, brass: 5, cloth: 6, skin: 7, bone: 8, coat: 9, vest: 10, eye: 11, dark: 12, ember: 13, shirt: 14, tie: 15, fur: 16, seal: 17, sign: 18 };
const TAU = Math.PI * 2, V = (...a) => new THREE.Vector3(...a);
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
const lerp = (a, b, t) => a + (b - a) * t;
let parts, oid, P, anchors;

// ---------- pozy ----------
const REST = { lean: 0, roll: 0, breath: 0, pitch: 0, yaw: 0, jaw: .12, hr: [47, 97, 20], sr: [0, 0, 0], hl: [-46, 73, 24], tap: 0, swing: 0, ph: 0, shake: 0, d: 0 };
const at = (keys, i) => ({ ...REST, ...keys[i] });
const POSES = {
  idle: (i) => { const a = i / 6 * TAU, b = [0, 0, 1, 1, 1, 0][i];
    return { ...REST, breath: b, tap: [0, 0, .7, .1, .7, 0][i], swing: Math.sin(a) * 1.4, ph: a, pitch: b * .05, yaw: .05 * Math.sin(a), jaw: .12 + .1 * b, hr: [47, 97, 20] }; },
  attack: (i) => at([
    { },
    { lean: -.10, roll: .05, pitch: -.12, hr: [54, 112, 12], sr: [0, 0, .25], jaw: .2, swing: .6 },
    { lean: -.20, roll: .10, pitch: -.22, hr: [54, 131, 4], sr: [-.4, 0, .5], jaw: .5, swing: 1.2 },
    { lean: -.23, roll: .12, pitch: -.26, hr: [52, 134, 2], sr: [-.5, 0, .55], jaw: .6, swing: .8 },
    { lean: .18, roll: -.04, pitch: .05, hr: [48, 92, 40], sr: [.35, 0, .12], jaw: .7, swing: -1 },
    { lean: .46, roll: -.12, pitch: -.25, hr: [35, 32, 47], sr: [0, 0, 0], jaw: .75, swing: -1.8, shake: 1 },
    { lean: .42, roll: -.10, pitch: -.18, hr: [35, 33, 46], sr: [0, 0, 0], jaw: .5, swing: 1.2 },
    { lean: .16, roll: -.03, pitch: -.02, hr: [46, 80, 36], sr: [0, 0, .06], jaw: .25, swing: -.5 }], i),
  hit: (i) => at([
    { lean: -.16, roll: .10, pitch: -.30, yaw: -.25, jaw: .6, hr: [50, 100, 17], hl: [-46, 80, 20], tap: .8, swing: 1.6 },
    { lean: -.24, roll: .15, pitch: -.42, yaw: -.35, jaw: .8, hr: [52, 102, 15], sr: [0, 0, .12], hl: [-45, 84, 18], tap: 1, swing: -1.5 },
    { lean: -.10, roll: .06, pitch: -.08, yaw: -.15, jaw: .35, hr: [49, 98, 18], hl: [-46, 76, 22], swing: .9 },
    { lean: .04, roll: 0, pitch: .10, jaw: .2, swing: -.4 }], i),
  die: (i) => { const p = [
    { lean: -.18, roll: .10, pitch: -.35, yaw: -.2, jaw: .7, hr: [52, 104, 15], hl: [-46, 84, 18], tap: 1 },
    { lean: -.26, roll: .06, pitch: -.60, jaw: 1, hr: [56, 112, 12], sr: [0, 0, .3], hl: [-52, 98, 16], tap: 1 },
    { lean: -.26, roll: -.03, pitch: -.65, jaw: 1, hr: [58, 110, 12], sr: [0, 0, .4], hl: [-54, 101, 16], tap: 1 },
    { lean: -.10, roll: -.05, pitch: -.35, jaw: .8, hr: [57, 96, 18], sr: [0, 0, .5], hl: [-50, 88, 20], tap: .6 },
    { lean: .15, roll: -.05, pitch: .1, jaw: .5, hr: [54, 80, 24], hl: [-46, 74, 26] },
    { lean: .36, roll: -.06, pitch: .35, jaw: .4, hr: [50, 66, 32], hl: [-42, 66, 30] },
    { lean: .48, roll: -.06, pitch: .45, jaw: .4, hr: [46, 58, 34], hl: [-40, 58, 32] },
    {}, {}, {}, {}, {}][i];
    const q = i > 6 ? { lean: .5, roll: -.06, pitch: .5, jaw: .4, hr: [44, 54, 34], hl: [-38, 54, 32] } : p;
    return { ...REST, ...q, d: Math.max(0, i - 2), f: i, swing: i < 5 ? (i % 2 ? -1.6 : 1.6) : 0 }; },
  enrage: (i) => { const a = i / 6 * TAU, j = [0, 1, 0, -1, 0, 1][i];
    return { ...REST, lean: .13 + .03 * Math.sin(a), roll: .02 * j, pitch: -.16, jaw: .7 + .2 * Math.sin(a), breath: [0, 1, 1, 2, 1, 1][i], hr: [51, 103 + [0, 1, 2, 2, 1, 0][i], 24], sr: [.1, 0, .22],
      hl: [-47, 73, 26], tap: -.3, swing: Math.sin(a * 2) * 2.2, ph: a, rage: 1 }; },
};

// ---------- narzędzia ----------
function put(parent, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: (oid = oid % 250 + 1) };
  parent.add(o); parts.push(o);
  return o;
}
const box = (p, m, x0, x1, y0, y1, z0, z1) => put(p, new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const cyl = (r0, r1, h, n = 24) => new THREE.CylinderGeometry(r1, r0, h, n);
const ell = (p, m, x, y, z, a, b, c, rx = 0, ry = 0, rz = 0) => { const o = put(p, new THREE.SphereGeometry(1, 32, 24), m, x, y, z, rx, ry, rz); o.scale.set(a, b, c); return o; };
/** Zwężająca się rura po krzywej (rogi, ramiona, pazury). */
function taper(p, m, pts, r0, r1, ridge = 0, seg = 40) {
  const c = new THREE.CatmullRomCurve3(pts.map((q) => V(...q))), g = new THREE.TubeGeometry(c, seg, 1, 14), a = g.attributes.position, q = V();
  for (let i = 0; i <= seg; i++) {
    const o = c.getPointAt(i / seg), r = lerp(r0, r1, i / seg) * (1 + ridge * Math.sin(i * 1.55));
    for (let j = 0; j <= 14; j++) { const k = i * 15 + j; q.fromBufferAttribute(a, k).sub(o).multiplyScalar(r).add(o); a.setXYZ(k, q.x, q.y, q.z); }
  }
  g.computeVertexNormals();
  return put(p, g, m);
}
/** Łańcuch zwisający między punktami; `sag` = zwis, `sw` = wychylenie środka. */
function chain(p, a, b, sag, sw = 0, m = 'steel', r = 2.5) {
  const A = V(...a), B = V(...b), mid = A.clone().lerp(B, .5).add(V(sw, -sag * 2 + sag * .1, 1));
  const c = new THREE.QuadraticBezierCurve3(A, mid, B), n = Math.max(3, Math.round(c.getLength() / (r * 1.75)));
  const id = oid + 1;
  for (let i = 0; i <= n; i++) {
    const o = put(p, new THREE.TorusGeometry(r, r * .36, 6, 12), m), t = c.getTangentAt(i / n);
    o.position.copy(c.getPointAt(i / n)); o.scale.set(.72, 1.15, 1);
    o.quaternion.setFromUnitVectors(V(0, 1, 0), t).multiply(new THREE.Quaternion().setFromAxisAngle(V(0, 1, 0), i % 2 ? 1.25 : .25));
  }
  return id;
}
/** Teczka akt: okładka (dół, góra, grzbiet) + kartki + czasem zakładka. Przy śmierci spada i kładzie się na podłodze. */
let fileNo;
function file(p, x, y, z, w, h, dp, ry = 0) {
  const n = ++fileNo, g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = ry; p.add(g);
  const c = hash(n * 1.7) < .22 ? 'cloth' : 'file';
  box(g, 'paper', -w / 2 + .6, w / 2 - .6, .8, h - .8, -dp / 2, dp / 2 - .7);
  box(g, c, -w / 2, w / 2, 0, 1, -dp / 2, dp / 2); box(g, c, -w / 2, w / 2, h - 1, h, -dp / 2, dp / 2);
  if (hash(n * 3.1) < .5) box(g, c, -w / 2, w / 2, 0, h, dp / 2 - 1, dp / 2);
  if (hash(n * 5.3) < .35) box(g, 'sign', -w * .22, -w * .22 + 4, h * .3, h * .3 + 2.2, dp / 2, dp / 2 + .4);
  if (P.d > 0) {
    const t = Math.max(0, P.d - hash(n * 2.9) * 1.6 - (130 - y) / 90) * .9, side = x === 0 ? hash(n) - .5 : Math.sign(x);
    const rest = 1 + hash(n * 7.7) * 9 * Math.max(0, 1 - Math.abs(x) / 60);
    if (y > 14 && t > 0) {
      const fall = Math.max(rest, y - 11 * t * t), k = Math.min(1, (y - fall) / Math.max(1, y - rest));
      g.position.set(THREE.MathUtils.clamp(x + side * k * 12 * hash(n * 4.4), -56, 56), fall, z + k * (8 + 20 * hash(n * 6.1)));
      g.rotation.set((hash(n * 8.8) - .5) * .5 * k, ry + (hash(n * 9.2) - .5) * 2 * k, (hash(n * 1.9) - .5) * (k < 1 ? 1.8 : .4) * k);
    }
  }
}
function stack(p, x, y0, y1, z, w, dp, seed, mn = 5, mx = 9) {
  let y = y0, i = 0;
  while (y < y1 - 1) {
    let h = mn + (mx - mn) * hash(seed + i * 2.3); if (y1 - y - h < mn) h = y1 - y;
    file(p, x + (hash(seed * 3 + i) - .5) * 4, y, z + (hash(seed * 7 + i) - .5) * 3, w + (hash(seed * 5 + i) - .5) * 5, h, dp, (hash(seed + i * 9) - .5) * .22);
    y += h; i++;
  }
}

// ---------- tron ----------
function throne(G) {
  fileNo = 0;
  const d = P.d, fallen = Math.min(1, Math.max(0, d - 1.5) / 4), F = new THREE.Group(); G.add(F);
  // podest: żelazna płyta, paleniska po bokach
  box(G, 'iron', -56, 56, 0, 5, -28, 34); box(G, 'steel', -57, 57, 5, 7, -29, 35);
  for (const x of [-50, -25, 25, 50]) ell(G, 'steel', x, 2.6, 34.4, 1.3, 1.3, 1);
  // siedzisko i podłokietniki z akt
  stack(F, 0, 7, 47, -2, 62, 40, 3); stack(F, -45, 7, 66, 3, 25, 42, 17); stack(F, 45, 7, 66, 3, 25, 42, 29);
  // oparcie: trzy słupy teczek i żelazna rama z ostrym łukiem
  stack(F, -24, 47, 118, -19, 25, 14, 41); stack(F, 24, 47, 118, -19, 25, 14, 53); stack(F, 0, 60, 130, -20, 26, 13, 61);
  const R = new THREE.Group(); R.position.set(0, 7, -20); R.rotation.x = -fallen * 1.25; F.add(R);
  if (fallen < 1) {
    for (const s of [-1, 1]) {
      box(R, 'iron', s * 40 - 3, s * 40 + 3, 0, 122, -4, 5); box(R, 'steel', s * 40 - 4.2, s * 40 + 4.2, 52, 56, -5, 6.5); box(R, 'steel', s * 40 - 4.2, s * 40 + 4.2, 108, 112, -5, 6.5);
      put(R, cyl(4.6, .2, 17, 4), 'iron', s * 40, 130, 0, 0, .78, 0); ell(R, 'brass', s * 40, 121.5, 1, 4, 3, 4);
      const o = box(R, 'iron', -2.6, 2.6, -24, 24, -3, 5); o.position.set(s * 20.5, 121.5, 0); o.rotation.z = s * 1.12;
    }
    put(R, cyl(4.5, .2, 12, 4), 'iron', 0, 136, 0, 0, .78, 0); put(R, new THREE.TorusGeometry(5, 1.5, 8, 24), 'brass', 0, 130, 4);
  }
  // paleniska w podłokietnikach (kratki), rura i manometr
  if (d < 4) for (const s of [-1, 1]) {
    box(G, 'iron', s * 45 - 8.5, s * 45 + 8.5, 9, 28, 22, 28); box(G, 'ember', s * 45 - 5.8, s * 45 + 5.8, 12, 25, 27, 28.6);
    for (const k of [-3.1, 0, 3.1]) box(G, 'iron', s * 45 + k - .6, s * 45 + k + .6, 11.5, 25.5, 28, 29.6);
  }
  // łańcuchy oplatające
  const w = P.swing;
  if (d < 1) {
    chain(G, [-40, 118, -13], [-57, 64, 10], 9, w); chain(G, [40, 118, -13], [57, 64, 10], 9, w);
    chain(G, [-57, 56, 25], [-33, 58, 26], 8, w); chain(G, [33, 58, 26], [57, 56, 25], 8, w);
    chain(G, [-56, 44, 25], [-33, 34, 26], 4, w * .6); chain(G, [56, 44, 25], [33, 34, 26], 4, w * .6);
    chain(G, [-34, 96, -11], [34, 96, -11], 6, 0);
  } else if (d < 9) for (let i = 0; i < 6; i++) { // zerwane: ogniwa lecą
    const s = i % 2 ? 1 : -1, y = Math.max(8, [100, 100, 70, 70, 45, 45][i] - 9 * d * d);
    chain(G, [s * (46 + d + i), y, 26], [s * (40 - i * 2), Math.max(8, y - 10), 34], y > 8 ? -3 : 2, 0);
  }
  // bordowe płótno spod siedziska
  if (d < 3) { const g = new THREE.PlaneGeometry(24, 40, 12, 20), a = g.attributes.position;
    for (let i = 0; i < a.count; i++) { const y = 20 - a.getY(i), k = y / 40; a.setZ(i, 1.4 * k * Math.sin(a.getX(i) * .55 + P.ph + y * .08)); if (y > 38) a.setY(i, a.getY(i) - 4 * Math.abs(Math.sin(a.getX(i) * .8))); }
    g.computeVertexNormals(); put(G, g, 'cloth', 0, 27, 27); box(G, 'sign', -1.2, 1.2, 14, 32, 27.8, 28.6); box(G, 'sign', -5, 5, 25, 27.4, 27.8, 28.6); }
}

// ---------- demon ----------
function limb(p, a, b, l1, l2, pole, cb) { // IK dwóch kości
  const A = V(...a), B = V(...b), D = B.clone().sub(A), L = Math.min(D.length(), l1 + l2 - .3); D.normalize(); B.copy(A).addScaledVector(D, L);
  const x = (l1 * l1 - l2 * l2 + L * L) / (2 * L), h = Math.sqrt(Math.max(0, l1 * l1 - x * x));
  const U = V(...pole).addScaledVector(D, -V(...pole).dot(D)).normalize(); cb(A, A.clone().addScaledVector(D, x).addScaledVector(U, h), B);
}
const arr = (v) => [v.x, v.y, v.z];
function claws(p, H, dir, curl, sgn) { // dłoń z pięcioma pazurami
  ell(p, 'skin', H.x, H.y, H.z, 6, 4.4, 6);
  for (let i = 0; i < 4; i++) { const x = H.x + (i - 1.5) * 3.4, u = curl > 0 ? curl * (i % 2 ? 4 : 1.5) : 0, z = H.z + 5;
    taper(p, 'skin', [[x, H.y + 1, z - 2], [x + (i - 1.5) * .5, H.y + 1.5 + u, z + 3], [x + (i - 1.5) * .8, H.y - 2 + u, z + 6]], 2.2, 1.7, 0, 10);
    taper(p, 'bone', [[x + (i - 1.5) * .8, H.y - 1.5 + u, z + 5.6], [x + (i - 1.5), H.y - 4 + u, z + 7.5], [x + (i - 1.5), H.y - 7.5 + u, z + 7.6]], 1.7, .3, 0, 10); }
  taper(p, 'skin', [[H.x - sgn * 5, H.y, H.z], [H.x - sgn * 8.5, H.y, H.z + 4], [H.x - sgn * 9, H.y - 3, H.z + 7]], 2.3, .8, 0, 10);
}
function stamp(p, x, y, z, r) { // wielka pieczęć: chwyt w dłoni, blok pod spodem
  const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.set(...r); p.add(g);
  ell(g, 'brass', 0, 5, 0, 5, 5, 5); put(g, cyl(3, 2.4, 14), 'brass', 0, -4, 0); put(g, cyl(6, 3.2, 5), 'steel', 0, -12, 0);
  put(g, cyl(13, 11, 8, 8), 'iron', 0, -18.5, 0, 0, .39, 0); put(g, cyl(14, 14, 3, 8), 'brass', 0, -23.5, 0, 0, .39, 0); put(g, cyl(12.4, 12.8, 4, 8), 'seal', 0, -27, 0, 0, .39, 0);
  return g;
}
function horns(p) {
  for (const s of [-1, 1]) taper(p, 'bone', [[s * 7, 8, 0], [s * 17, 15, -3], [s * 31, 14, -2], [s * 42, 21, 1], [s * 43, 32, 4], [s * 36, 40, 7]], 6.6, .5, .07, 60);
}
function demon(G) {
  const f = P.f ?? 0, sink = P.d > 3 ? (P.d - 3) * 5 : 0;
  const B = new THREE.Group(); B.position.y = -sink; G.add(B);
  // nogi: uda do przodu, golenie, kopyta
  for (const s of [-1, 1]) {
    taper(B, 'vest', [[s * 12, 54, 6], [s * 18, 56, 20], [s * 22, 53, 33]], 11.5, 8.5, 0, 16); ell(B, 'vest', s * 22, 52, 34, 8.8, 8.8, 8);
    taper(B, 'fur', [[s * 22, 50, 35], [s * 24, 34, 38], [s * 23, 20, 31], [s * 24, 11, 34]], 8, 5.2, .06, 24);
    const h = put(B, cyl(7.6, 5.2, 9, 14), 'dark', s * 24, 11, 36); h.scale.z = 1.25; box(B, 'fur', s * 24 - .7, s * 24 + .7, 7, 16, 44, 46.4);
    put(B, new THREE.TorusGeometry(6.6, 1.3, 8, 20), 'brass', s * 24, 16.5, 34, Math.PI / 2);
  }
  const T = new THREE.Group(); T.position.set(0, 50, 2); T.rotation.set(P.lean, 0, P.roll); B.add(T);
  const b = P.breath;
  ell(T, 'vest', 0, 14, 5, 23, 19, 17); ell(T, 'coat', -17, 12, 1, 12, 20, 17, 0, 0, .15); ell(T, 'coat', 17, 12, 1, 12, 20, 17, 0, 0, -.15);
  const C = new THREE.Group(); C.position.y = b; T.add(C);
  ell(C, 'vest', 0, 33, 4, 25, 17, 15.5); ell(C, 'coat', 0, 37, -3, 32, 18, 14);
  for (const s of [-1, 1]) { // klapy, naramienniki, guziki
    taper(C, 'coat', [[s * 9, 49, 11], [s * 16, 38, 18], [s * 13, 22, 21], [s * 5, 10, 22]], 6.2, 2.2, 0, 20);
    taper(C, 'brass', [[s * 6, 49, 14], [s * 12, 37, 21.5], [s * 9, 22, 23.6], [s * 3, 11, 23.6]], 1.1, .8, 0, 20);
    ell(C, 'coat', s * 31, 43, 0, 13.5, 11.5, 13); const e = put(C, new THREE.TorusGeometry(11.5, 1.8, 8, 28), 'brass', s * 32, 43.5, 0, Math.PI / 2, s * .35); e.scale.y = .95;
    put(C, cyl(3.4, .3, 12, 8), 'bone', s * 34, 57, -1, 0, 0, -s * .35); put(C, cyl(2.7, .3, 9, 8), 'bone', s * 42, 52, 0, 0, 0, -s * .8);
  }
  for (const y of [8, 15]) ell(C, 'brass', 5, y, 22.2, 1.5, 1.5, 1);
  // kołnierz i krawat
  taper(C, 'shirt', [[-13, 49, 9], [-6, 46, 17], [0, 42, 20]], 4, 2.6, 0, 12); taper(C, 'shirt', [[13, 49, 9], [6, 46, 17], [0, 42, 20]], 4, 2.6, 0, 12);
  ell(C, 'tie', 0, 42, 21, 3.4, 3, 2.4); const t = put(C, cyl(4.8, 2, 20, 4), 'tie', 0, 30, 21.6, -.03, .78, 0); t.scale.z = .4;
  ell(C, 'skin', 0, 49, 5, 12, 10, 10);
  // głowa
  const H = new THREE.Group(); H.position.set(0, 60, 13); H.rotation.set(P.pitch, P.yaw, -P.roll * .6); C.add(H);
  ell(H, 'skin', 0, 2, 0, 12, 13, 11.5); ell(H, 'skin', 0, -5, 7, 8.5, 7, 8.5);
  for (const s of [-1, 1]) {
    taper(H, 'skin', [[s * 12, 9, 7], [s * 7, 6, 11.5], [s * 1.5, 2, 12.8]], 2.6, 2.2, 0, 10); ell(H, 'dark', s * 5.8, .6, 10, 4.4, 3.4, 2.4); ell(H, 'eye', s * 5.6, .7, 11.8, 2.9, 1.9, 1.5, 0, 0, s * .3);
    ell(H, 'skin', s * 9, -4, 6, 4, 3, 4.5); ell(H, 'dark', s * 2.6, -4, 15, 1.2, 1, 1);
    taper(H, 'skin', [[s * 11, 0, 0], [s * 18, 3, -2], [s * 24, 1, -3]], 4, .4, 0, 12);
  }
  put(H, new THREE.TorusGeometry(4.6, .9, 8, 24), 'brass', 5.8, .8, 12.8);
  const J = new THREE.Group(); J.position.set(0, -7, 2); J.rotation.x = P.jaw * .55; H.add(J);
  ell(H, 'dark', 0, -9, 8, 6.8, 4.5, 6); ell(J, 'skin', 0, -4.6, 5, 8, 3.6, 8.4);
  for (const x of [-5, -1.8, 1.8, 5]) put(J, cyl(1.2, .2, 4, 6), 'bone', x, -.6, 12 - Math.abs(x) * .5);
  for (const s of [-1, 1]) put(H, cyl(.2, 1.5, 6, 6), 'bone', s * 5.4, -11, 12);
  taper(J, 'dark', [[0, -7, 10], [0, -13, 12], [1, -19, 10]], 3.8, .4, 0, 12);
  if (f < 7) horns(H);
  G.updateMatrixWorld(true);
  const W = (x, y, z) => C.localToWorld(V(x, y, z));
  anchors.head = H.localToWorld(V(0, 0, 0)); anchors.eyeL = H.localToWorld(V(-5.6, .7, 13)); anchors.eyeR = H.localToWorld(V(5.6, .7, 13));
  // ramiona
  const hr = V(...P.hr), hl = V(...P.hl); hr.y -= sink; hl.y -= sink;
  limb(B, arr(W(32, 41, 1)), arr(hr), 29, 29, [1, -.5, -.2], (a, e, h) => arm(G, a, e, h, 1));
  limb(B, arr(W(-32, 41, 1)), arr(hl), 25, 25, [-1, -.2, -.3], (a, e, h) => { arm(G, a, e, h, -1); claws(G, h, 1, P.tap, -1); });
  B.traverse((o) => { if (o.userData.m) o.userData.body = 1; });
}
function arm(G, a, e, h, s) {
  taper(G, 'coat', [arr(a), arr(a.clone().lerp(e, .5)), arr(e)], 9.5, 7.6, 0, 14).userData.body = 1; ell(G, 'coat', ...arr(e), 7.8, 7.8, 7.8).userData.body = 1;
  const m = e.clone().lerp(h, .45); taper(G, 'coat', [arr(e), arr(m)], 7.6, 7.2, 0, 8).userData.body = 1;
  const c = put(G, new THREE.TorusGeometry(6.6, 2.2, 8, 20), 'shirt', ...arr(m)); c.quaternion.setFromUnitVectors(V(0, 0, 1), h.clone().sub(e).normalize()); c.userData.body = 1;
  taper(G, 'skin', [arr(m), arr(h)], 5.8, 4.4, 0, 8).userData.body = 1;
  if (s > 0) {
    ell(G, 'skin', ...arr(h), 6.4, 5.4, 6.4).userData.body = 1;
    for (let i = 0; i < 4; i++) { const y = h.y + 3.4 - i * 2.6; taper(G, 'skin', [[h.x + 6, y, h.z], [h.x + 3, y, h.z + 6.5], [h.x - 4, y - .5, h.z + 6]], 1.9, 1.5, 0, 10).userData.body = 1; ell(G, 'bone', h.x - 4.6, y - .6, h.z + 6.4, 1.7, 1.2, 1.4).userData.body = 1; }
  }
}
function build() {
  parts = []; oid = 0; anchors = {};
  const G = new THREE.Group(), f = P.f ?? 0;
  throne(G);
  if (f < 10) { const n = parts.length; demon(G); for (const o of parts.slice(n)) o.userData.body = 1; }
  // pieczęć i rogi zostają po rozpadzie
  const hr = V(...P.hr);
  if (f < 4) stamp(G, ...arr(hr), P.sr);
  else { const k = Math.min(1, (f - 3) / 3) ** 2; stamp(G, lerp(57, 50, k), lerp(96, 20, k), lerp(18, 45, k), [lerp(0, 1.2, k), 0, lerp(.5, -1.15, k)]); }
  if (f >= 7) { const k = Math.min(1, (f - 6) / 3) ** 1.5, g = new THREE.Group(); g.position.set(-5 * k, lerp(74, 17, k), lerp(44, 38, k)); g.rotation.set(lerp(.6, .1, k), 0, lerp(-.1, -.16, k)); G.add(g); horns(g);
    ell(g, 'bone', 0, 5, 0, 9, 8, 8); for (const s of [-1, 1]) ell(g, 'dark', s * 3.8, 5, 7, 2.6, 2.4, 2); ell(g, 'bone', 0, -2, 3, 5.4, 5, 5.5); ell(g, 'dark', 0, 0, 8.4, 1.2, 1.6, 1); }
  G.updateMatrixWorld(true);
  anchors.stamp = V(hr.x, 0, hr.z);
  return G;
}

// ---------- render ----------
const NOISE = `float h3(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
 float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);float a=mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);return a;}`;
const idMat = (u) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { a: { value: V((u.m + (u.body ? 32 : 0)) / 255, u.o / 255, 0) } },
  vertexShader: 'varying float z;void main(){vec4 v=modelViewMatrix*vec4(position,1.);z=-v.z;gl_Position=projectionMatrix*v;}',
  fragmentShader: 'uniform vec3 a;varying float z;void main(){gl_FragColor=vec4(a.rg,clamp((z-60.)/180.,0.,1.),1.);}' });
const mats = {};
function lam(m) {
  if (mats[m]) return mats[m];
  const o = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide }), sc = { [M.fur]: 1.1, [M.skin]: .8, [M.coat]: .5 }[m] ?? .6, am = { [M.fur]: .7, [M.skin]: .25, [M.coat]: .3, [M.bone]: .2, [M.shirt]: .1 }[m] ?? .4;
  o.onBeforeCompile = (s) => {
    s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position*vec3(length(modelMatrix[0].xyz),length(modelMatrix[1].xyz),length(modelMatrix[2].xyz));');
    s.fragmentShader = `varying vec3 vq;${NOISE}\n` + s.fragmentShader.replace('#include <color_fragment>', `#include <color_fragment>
      diffuseColor.rgb*=1.-${am.toFixed(2)}*.5+${am.toFixed(2)}*vn(vq*${sc.toFixed(2)}+vec3(7.));
      ${m === M.paper ? 'diffuseColor.rgb*=.72+.4*step(.5,fract(vq.y*.5+.25*vn(vq*.2)));' : ''}`);
  };
  o.customProgramCacheKey = () => 'm' + m;
  return mats[m] = o;
}
let r;
export function render(strip, i) {
  P = POSES[strip](i);
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.setSize(N * S, N * S); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  }
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 400), yaw = -.3, pit = .19, look = V(1, 71.5, 0);
  cam.position.set(Math.sin(yaw) * Math.cos(pit), Math.sin(pit), Math.cos(yaw) * Math.cos(pit)).multiplyScalar(150).add(look);
  cam.lookAt(look); cam.zoom = .95; cam.updateProjectionMatrix(); cam.updateMatrixWorld();
  const G = build(), out = {}, sc = new THREE.Scene(); sc.add(G);
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const p of parts) p.material = idMat(p.userData);
  snap('id');
  for (const p of parts) { p.material.dispose(); p.material = lam(p.userData.m); p.castShadow = p.receiveShadow = true; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.4); sun.position.set(-95, 150, 120); sun.target.position.set(0, 60, 0);
  Object.assign(sun.shadow.camera, { left: -110, right: 110, top: 110, bottom: -110, near: 1, far: 450 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .6; sun.castShadow = true;
  const sky = new THREE.HemisphereLight(0xffffff, 0x333333, .85);
  sc.add(sun, sun.target, sky); snap('lit'); sc.remove(sun, sky);
  for (const s of [-1, 1]) { const l = new THREE.PointLight(0xffffff, 420, 60, 2); l.position.set(s * 40, 20, 44); sc.add(l); }
  const rim = new THREE.DirectionalLight(0xffffff, 1.1); rim.position.set(120, 40, -60); sc.add(rim); snap('glow');
  out.meta = {}; for (const [k, v] of Object.entries(anchors)) { const q = v.clone().project(cam); out.meta[k] = [(q.x + 1) / 2 * N, (1 - q.y) / 2 * N]; }
  sun.dispose(); G.traverse((o) => o.geometry?.dispose());
  return out;
}
