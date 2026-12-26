// Ładunek sąsiadów (umiejętność Projektora Sigili). 1 jednostka = 1 komórka (2 px gry), +z do widza.
import * as THREE from 'three';
const S = 6, TAU = Math.PI * 2;
export const TAPES = {                      // w, h w komórkach; fx, fy = komórka początku układu; el = pochylenie kadru
  cast: { w: 96, h: 80, fx: 48, fy: 60, n: 9, el: .4 }, line: { w: 100, h: 16, fx: 0, fy: 8, n: 12, el: 0 },
  lamp: { w: 24, h: 24, fx: 12, fy: 12, n: 8, el: .24 },
};
const rnd = (i, n) => { const s = Math.sin(i * 127.1 + n * 311.7 + 7.3) * 43758.5453; return s - Math.floor(s); };
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
let parts, pairs, next, scene;
const idMat = (id) => new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(id / 255, 0, 0, THREE.LinearSRGBColorSpace), side: THREE.DoubleSide, toneMapped: false });
function add(geo, mat, at) {                 // części z tego samego materiału mają wspólny numer
  let id = Object.keys(parts).find((k) => parts[k] === mat); if (!id) { id = next++; parts[id] = mat; }
  const m = new THREE.Mesh(geo, lit); pairs.push([m, idMat(+id)]); scene.add(m); if (at) m.position.copy(at); return m;
}
function rod(a, b, r, mat, r2 = r) {
  const d = b.clone().sub(a), m = add(new THREE.CylinderGeometry(r2, r, d.length(), 8), mat, a.clone().addScaledVector(d, .5));
  m.quaternion.setFromUnitVectors(V(0, 1), d.normalize()); return m;
}
const ball = (p, r, mat) => add(new THREE.SphereGeometry(r, 16, 12), mat, p);
function path(pts, r, mat) { for (let i = 1; i < pts.length; i++) rod(pts[i - 1], pts[i], r, mat); pts.slice(1, -1).forEach((p) => ball(p, r, mat)); }
function bolt(a, b, n, amp, seed, r, mat) {   // łamany łuk prądu
  const d = b.clone().sub(a), s = V(-d.y, d.x).normalize(), p = [a];
  for (let i = 1; i < n; i++) p.push(a.clone().addScaledVector(d, i / n).addScaledVector(s, (rnd(i, seed) - .5) * 2 * amp));
  path([...p, b], r, mat);
}
function star(c, r, mat, rot = 0, n = 4, w = .9) {
  for (let i = 0; i < n; i++) { const a = rot + i / n * TAU; rod(c, c.clone().add(V(Math.cos(a) * r, Math.sin(a) * r)), w, mat, .25); }
}
// ── odpalenie: pierścienie wspinają się po cewce → łuk do soczewki → krąg spływa na posadzkę
const COIL = V(-25, 26, 8), LENS = V(5, 48.5, 12);
function floorRing(r, w, mat, from = 0, len = TAU) {
  const cut = (a, l, m) => { if (l > .01) { const g = add(new THREE.RingGeometry(r - w, r, 96, 1, a, l), m, V(0, .2)); g.rotation.x = -Math.PI / 2; } };
  cut(from, len, mat);
}
function half(r, w, mat) { floorRing(r, w, `${mat}_back`, 0, Math.PI); floorRing(r, w, mat, Math.PI, Math.PI); }
function cast(k) {
  if (k < 6) for (let i = 0; i < 3; i++) {   // pierścienie cewki: idą w górę, u szczytu się zaciskają
    const u = (k + 1.2 - i * 1.3) / 3.2; if (u < 0 || u > 1.15) continue;
    const t = add(new THREE.TorusGeometry(8.4 - u * 3.4, .75, 8, 40), i % 2 ? 'mid' : 'core', V(COIL.x, 8 + u * 17, COIL.z)); t.rotation.x = Math.PI / 2;
  }
  if (k >= 1 && k <= 4) star(COIL, [0, 4, 6.5, 7, 4][k], 'core', k * .4, 5);
  if (k >= 1 && k <= 4) {
    const top = V(COIL.x, 28.5, 14), end = V(LENS.x, 49.3, 14), stop = k === 1 ? top.clone().lerp(end, .55) : end;
    bolt(top, stop, k === 1 ? 4 : 7, k === 4 ? 4 : 3, k + 20, .75, k === 4 ? 'mid' : 'core');
    if (k > 1 && k < 4) bolt(top, end, 6, 6, k + 40, .5, 'mid');
  }
  if (k >= 2 && k <= 7) {                     // soczewka: krąg w układzie leja, z promieniami sigilu w chwili uderzenia
    const r = [0, 0, 5, 8.5, 9.5, 10.5, 11.5, 12.5][k], t = add(new THREE.TorusGeometry(r, k < 5 ? .85 : .5, 8, 48), k < 5 ? 'core' : k < 7 ? 'mid' : 'low', LENS); t.scale.x = .82;
    if (k < 5) add(new THREE.CircleGeometry([0, 0, 4, 6, 3][k], 32), k === 3 ? 'white' : 'core', LENS).scale.x = .82;
    if (k > 2 && k < 7) for (let i = 0; i < 8; i++) {
      const a = i / 8 * TAU, p = (q) => LENS.clone().add(V(Math.cos(a) * q * .82, Math.sin(a) * q)), l = [0, 0, 0, 5, 4, 3, 2][k];
      rod(p(r + 1.6), p(r + 1.6 + l * (i % 2 ? .6 : 1)), .6, k < 5 ? 'core' : 'mid');
    }
  }
  if (k >= 3) {                               // krąg na posadzce: rozchodzi się, gubi grubość, potem pęka na kreski
    const q = k - 3, r = [20, 28, 34, 38.5, 41.5, 43.5, 44.5][q], m = ['core', 'core', 'mid', 'mid', 'mid', 'low', 'low'][q];
    if (q < 4) { half(r, [2.6, 2.2, 1.9, 1.5][q], m); if (q) half(r - 6, 1.1, 'low'); }
    else for (let i = 0; i < 16; i++) { const a = i / 16 * TAU, back = a < Math.PI; floorRing(r, 3, back ? `${m}_back` : m, a + .05, [.28, .2, .2][q - 4]); }
    if (q < 4) for (let i = 0; i < 12; i++) { // znaki sigilu: kreski do środka
      const a = (i + .5) / 12 * TAU, p = (z) => V(Math.cos(a) * z, .3, -Math.sin(a) * z);
      rod(p(r - 2), p(r - (i % 3 ? 5 : 8)), .7, a < Math.PI ? 'mid_back' : 'mid');
    }
    for (const s of [-1, 1]) if (q < 4) star(V(s * r, .5, 1), [6, 5, 4, 2.5][q], 'core', q * .5, 4, 1);   // tu wychodzą linie do sąsiadów
  }
}
// ── linia po posadzce: równe ścieżki jak wytrawiony obwód (nie piorun), impulsy biegną w prawo
const TR = [
  [[0, 0], [100, 0]],
  [[0, 2.5], [9, 2.5], [12, 5], [38, 5], [41, 3], [57, 3], [60, 5.5], [84, 5.5], [87, 2.5], [100, 2.5]],
  [[0, -2.5], [15, -2.5], [18, -5.5], [31, -5.5], [34, -3], [64, -3], [67, -5], [80, -5], [83, -2.5], [100, -2.5]],
];
function cutPath(p, a, b) {                   // fragment ścieżki dla x od a do b
  const at = (x) => { for (let i = 1; i < p.length; i++) if (x <= p[i][0]) { const u = (x - p[i - 1][0]) / (p[i][0] - p[i - 1][0]); return V(x, p[i - 1][1] + u * (p[i][1] - p[i - 1][1])); } return V(...p[p.length - 1]); };
  a = Math.max(0, a); b = Math.min(100, b); if (b - a < .5) return [];
  return [at(a), ...p.filter(([x]) => x > a && x < b).map((q) => V(...q)), at(b)];
}
function line(k) {
  const head = [22, 50, 78, 100][Math.min(k, 3)], tail = k < 8 ? 0 : [18, 46, 72, 90][k - 8];
  TR.forEach((p, i) => {
    const a = tail + (tail ? (i ? 5 : 0) : 0), b = head - (k < 3 && i ? 7 : 0);
    path(cutPath(p, a, b), i ? .5 : .95, k > 8 ? 'low' : i ? 'low' : 'mid');
    for (let j = 0; j < 4; j++) {             // impulsy: co 25 komórek, krok 25/3 → równy bieg
      const x = ((j * 25 + i * 9 + k * 25 / 3) % 100), c = cutPath(p, Math.max(a, x), Math.min(b, x + (i ? 6 : 10)));
      if (c.length) path(c, i ? .6 : 1, i ? 'mid' : 'core');
    }
  });
  [[12, 5, 1], [60, 5.5, 1], [87, 2.5, 1], [34, -3, 2], [67, -5, 2]].forEach(([x, y]) => { if (x > tail + 5 && x < head - 7) add(new THREE.BoxGeometry(2.6, 2.6, 1), 'mid', V(x, y, .8)); });
  if (k < 4) { star(V(Math.min(head, 97), 0, 2), [5, 5.5, 5.5, 5.5][k], 'core', k * .8, 5); ball(V(Math.min(head, 97), 0, 2), 1.7, 'white'); }
  if (k === 4) star(V(97, 0, 2), 4, 'mid', .4, 5);
}
// ── kontrolka na obudowie: iskra → błysk → lampka w żelaznej oprawie; wstecz = zgaśnięcie
function lamp(k) {
  if (k < 2) { star(V(0, 1, 8), [4, 8][k], 'core', k * .78, 4, 1.1); ball(V(0, 1, 8), [1.4, 2.6][k], 'white'); return; }
  scene.scale.setScalar(.82);
  add(new THREE.CylinderGeometry(4.6, 5.4, 2.6, 8), 'iron', V(0, -5.6));
  add(new THREE.CylinderGeometry(5.4, 5.4, 1.1, 24), 'iron', V(0, -3.9));
  add(new THREE.CylinderGeometry(3.3, 3.5, 4.4, 24), k < 5 ? 'glasshot' : 'glass', V(0, -1.4));
  add(new THREE.SphereGeometry(3.3, 24, 16, 0, TAU, 0, Math.PI / 2), k < 5 ? 'glasshot' : 'glass', V(0, .8));
  for (const s of [-1, 1]) rod(V(s * 4.5, -4, 1), V(s * 4.5, 1.4, 1), .55, 'iron');
  add(new THREE.TorusGeometry(4.5, .55, 8, 24, Math.PI), 'iron', V(0, 1.4, 1));
  ball(V(0, 6.6, 1), 1, 'iron');
  const c = V(0, 0, -8), l = [0, 0, 11, 11, 11, 0, 0, 0][k];
  if (l) for (let i = 0; i < 8; i++) { const a = (i + (k % 2) / 2) / 8 * TAU, d = V(Math.cos(a), Math.sin(a)); rod(d.clone().multiplyScalar(k === 2 ? 5 : k + 4).add(c), d.clone().multiplyScalar(l * (i % 2 ? .85 : 1)).add(c), .7, k === 2 ? 'core' : 'mid'); }
}
const ren = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true }); ren.outputColorSpace = THREE.LinearSRGBColorSpace;
window.api = { TAPES, render(tape, k) {
  const c = TAPES[tape]; parts = {}; pairs = []; next = 1; scene = new THREE.Scene();
  ({ cast, line, lamp })[tape](k);
  const l = new THREE.DirectionalLight(0xffffff, 2.7); l.position.set(-5, 7, 5); scene.add(l, new THREE.AmbientLight(0xffffff, .42));
  const cam = new THREE.OrthographicCamera(-c.fx, c.w - c.fx, c.fy, c.fy - c.h, 1, 400);
  cam.position.set(0, Math.sin(c.el) * 150, Math.cos(c.el) * 150); cam.lookAt(0, 0, 0);
  ren.setPixelRatio(1); ren.setSize(c.w * S, c.h * S); ren.setClearColor(0, 0);
  const o = {}; ren.render(scene, cam); o.lit = ren.domElement.toDataURL();
  for (const [m, id] of pairs) m.material = id; ren.render(scene, cam); o.id = ren.domElement.toDataURL();
  return [o, parts];
} };
window.ready = true;
