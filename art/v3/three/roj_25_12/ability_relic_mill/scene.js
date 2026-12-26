// Pancerz z opiłków (umiejętność Młyna Relikwii). 1 jednostka = 1 komórka (2 px gry), y = 0 to posadzka, +z do widza.
import * as THREE from 'three';
const S = 6, TAU = Math.PI * 2;
export const TAPES = {                      // w, h w komórkach; fx, fy = komórka, w której leży początek układu
  cast: { w: 96, h: 80, fx: 48, fy: 72, n: 10 }, fly: { w: 32, h: 24, fx: 16, fy: 12, n: 6 },
  armor: { w: 80, h: 72, fx: 40, fy: 65, n: 10 }, shed: { w: 80, h: 72, fx: 40, fy: 65, n: 9 },
};
const rnd = (i, n) => { const s = Math.sin(i * 127.1 + n * 311.7 + 7.3) * 43758.5453; return s - Math.floor(s); };
const sm = (u) => { u = Math.min(1, Math.max(0, u)); return u * u * (3 - 2 * u); };
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide, flatShading: true });
let parts, pairs, next, scene;
const idMat = (id) => new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB((id & 255) / 255, (id >> 8) / 255, 0, THREE.LinearSRGBColorSpace), side: THREE.DoubleSide, toneMapped: false });
function add(geo, mat, id = 0) {
  if (!id) { id = next++; parts[id] = mat; }
  const m = new THREE.Mesh(geo, lit); pairs.push([m, idMat(id)]); scene.add(m); m.pid = id; return m;
}
// łuska: tarczka zaostrzona u dołu, z grzbietem przez środek (dwie płaszczyzny: jasna i ciemna)
function scaleGeo(w, h) {
  const o = [[-.5, .5], [.5, .5], [.5, -.12], [0, -.62], [-.5, -.12]].map(([x, y]) => [x * w, y * h, 0]);
  const c = [[0, .5 * h, 1.1], [0, -.38 * h, 1.7]], v = [], t = (...p) => p.forEach((q) => v.push(...q));
  t(o[0], o[4], c[0]); t(o[4], c[1], c[0]); t(o[4], o[3], c[1]); t(o[1], c[0], o[2]); t(o[2], c[0], c[1]); t(o[2], c[1], o[3]);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.computeVertexNormals(); return g;
}
// opiłek: wydłużony, skręcony odłamek
function chipGeo(i, k = 1) {
  const L = (3 + rnd(i, 1) * 3.2) * k, W = (1.3 + rnd(i, 2) * 1.3) * k;
  return new THREE.OctahedronGeometry(1, 0).scale(L / 2 + .5, W / 2 + .3, .5 * k);
}
const SC = [];                              // układ łusek: półwalec przed pułapką, wysoki po bokach, niski na środku
{
  const RX = 27, RZ = 14, COL = 9;
  for (let r = 3; r >= 0; r--) for (let c = 0; c < COL + (r % 2); c++) {
    const a = (c + (r % 2 ? 0 : .5)) / COL * Math.PI, x = -Math.cos(a), side = Math.abs(x);
    if (r > 1 + Math.round(2.3 * side ** 2.4)) continue;
    SC.push({ r, c, x: x * (RX - r * .5), z: Math.sin(a) * (RZ - r * .4), y: 7.6 + r * 6.6, yaw: Math.atan2(x * RZ, Math.sin(a) * RX), spike: (c + r) % 2 === 1 || r === 1 + Math.round(2.3 * side ** 2.4) });
  }
}
const eul = (x, y, z) => new THREE.Euler(x, y, z, 'YXZ');
function plate(s, i, pos, rot, k, mat) {
  if (k <= .06) { next += 2; return; }      // numery części stałe między klatkami
  const q = new THREE.Quaternion().setFromEuler(rot), b = add(scaleGeo(10.4, 10.6), mat);
  b.quaternion.copy(q); b.position.copy(pos); b.scale.setScalar(k);
  if (!s.spike) { next++; return; }
  const cone = new THREE.ConeGeometry(2.1, 9.5, 4).translate(0, 4.75, 0).rotateX(Math.PI / 2 - .95), sp = add(cone, mat === 'hot' ? 'hot' : 'spike');
  sp.quaternion.copy(q); sp.position.copy(pos).add(new THREE.Vector3(0, .6, 1).applyQuaternion(q).multiplyScalar(k)); sp.scale.setScalar(k);
}
function armor(k) {
  SC.forEach((s, i) => {
    const land = 1.6 + s.r * .75 + rnd(i, 3) * 1.3, u = (k + 1 - (land - 1.9)) / 1.9;      // 2 klatki lotu, siada do klatki 6
    const end = new THREE.Vector3(s.x, s.y, s.z), rot = eul(-.16, s.yaw, 0);
    if (u >= 1) return plate(s, i, end, rot, 1, u < 1.5 ? 'fresh' : 'steel');
    if (u <= 0) return plate(s, i, end, rot, 0);
    const e = sm(u), a = rnd(i, 4) * TAU, from = new THREE.Vector3(Math.cos(a) * 15 + s.x * .35, 31 + Math.sin(a) * 11, 17);
    plate(s, i, from.lerp(end, e), eul(-.16 + (1 - e) * 2.4 * (rnd(i, 5) - .5), s.yaw + (1 - e) * 3 * (rnd(i, 6) - .5), (1 - e) * 4 * (rnd(i, 7) - .5)), .45 + .45 * e, 'steel');
  });
}
function shed(k) {
  SC.forEach((s, i) => {
    const t = k - (k ? .2 + (3 - s.r) * .55 + rnd(i, 3) * 1.1 : 9), pos = new THREE.Vector3(s.x, s.y, s.z);
    if (t <= 0) return plate(s, i, pos, eul(-.16, s.yaw, 0), 1, 'steel');
    const vx = (s.x / 27) * (1.3 + rnd(i, 8) * 1.2) + (rnd(i, 9) - .5) * .8, g = 1.5, vy = 1.2 + rnd(i, 10) * 1.6;
    const tf = (vy + Math.sqrt(vy * vy + 2 * g * Math.max(0, s.y - 1))) / g, tt = Math.min(t, tf);  // na posadzce leży i niknie
    pos.x += vx * (tt + Math.max(0, t - tf) * .35); pos.y += vy * tt - g * tt * tt / 2; pos.z += 1.2 * tt;
    const w = tt * (rnd(i, 11) - .5), k2 = t < tf ? 1 - .1 * tt : (1 - .1 * tf) * (1 - (t - tf) / 2.6);
    plate(s, i, pos, eul(t < tf ? -.16 - tt * .5 : -1.15, s.yaw + w, w * 1.6), k2, 'steel');
  });
}
function cast(k) {
  const occ = add(new THREE.CylinderGeometry(15, 15.5, 11, 32), 'mask'); occ.position.set(0, 27, 0);   // kamień młyna zasłania to, co za nim
  const o2 = add(new THREE.BoxGeometry(30, 20, 18), 'mask'); o2.position.set(0, 10, 0);
  const HIT = 3, N = 46, spin = [0, .7, 1.75, 3.1][Math.min(k, 3)];
  for (let i = 0; i < N; i++) {
    const born = Math.floor(rnd(i, 1) * 3), a0 = i / N * TAU * 3 + rnd(i, 2), m = add(chipGeo(i), i % 9 === 4 ? 'hot' : 'chip');
    const R = (q) => 17.5 + q * 1.6 + rnd(i, 3) * (3 + q * 2.4), H = (q) => 25 + (rnd(i, 4) - .35) * (4 + q * 5);
    if (k < born) { m.visible = false; continue; }
    if (k <= HIT) {
      const a = a0 + spin; m.position.set(Math.cos(a) * R(k), H(k), Math.sin(a) * R(k) * .85);
      m.rotation.set(rnd(i, 5) * .8, -a + Math.PI / 2, (rnd(i, 6) - .5) * .6); m.scale.set(1 + k * .22, 1, 1); continue;
    }
    const t = k - HIT, side = i % 2 ? 1 : -1, vx = side * (3.4 + rnd(i, 7) * 4.2), vy = 5.2 + rnd(i, 8) * 4.6, g = 1.75, a = a0 + 3.1;
    const x0 = Math.cos(a) * R(3) * .5 + side * 8, y0 = H(3), dx = vx, dy = vy - g * t;            // lot po łuku w obie strony
    m.position.set(x0 + vx * t, y0 + vy * t - g * t * t / 2, 14);
    if (m.position.y < 1) { m.visible = false; continue; }
    m.rotation.set(t * 1.3 + rnd(i, 9) * 3, 0, Math.atan2(dy, dx), 'ZXY');
    const q = 1.15 - t * .13 - rnd(i, 10) * .15; if (q < .35) { m.visible = false; continue; } m.scale.set(q * 1.25, q, q);
  }
  // smugi rozpędu: płaskie łuki dookoła kamienia
  for (let i = 0; i < 5; i++) {
    const len = [.35, .9, 1.5, 2.1, 1.1, 0][Math.min(k, 5)]; if (len === 0) { next++; continue; }
    const r = 18.5 + i * 2.1 + Math.min(k, 3) * .8, g = new THREE.RingGeometry(r, r + .95, 40, 1, 0, len * (.8 + rnd(i, 1) * .4)).rotateX(-Math.PI / 2);
    const m = add(g, i === 2 ? 'streak_r' : 'streak'); m.position.y = 21.5 + i * 2.7; m.rotation.y = -(spin * 1.25 + i * 2.35 + k * .1);
  }
}
function fly(k) {                           // rój lecący w prawo: czoło gęste, ogon rzednie; pełny obrót na 6 klatek
  const T = k / 6;
  for (let i = 0; i < 15; i++) {
    const m = add(chipGeo(i + 60, i < 5 ? .95 : .7), i === 7 ? 'hot' : 'chip'), a = rnd(i, 1) * TAU + T * TAU * (i % 2 ? 1 : -1), r = 2 + (i % 5) * 1.75;
    m.position.set(9 - (i % 5) * 1.2 - rnd(i, 3) * 9 + Math.sin(a) * 1.2, Math.cos(a) * r, Math.sin(a) * r);
    m.rotation.set(a * 1 + i, 0, (rnd(i, 4) - .5) * 2.4 + Math.sin(a) * .9);
  }
  for (let i = 0; i < 9; i++) {
    const u = (T + i / 9) % 1, m = add(chipGeo(i + 90, .75), i === 5 ? 'hot' : 'chip');
    m.position.set(1 - u * 14, (rnd(i, 5) - .5) * 15 * (1 - u * .35), 0); m.rotation.set(u * 5 + i, 0, (rnd(i, 6) - .5) * .4); m.scale.set(1.5 - u * .6, 1 - u * .5, 1);
  }
}
const ren = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true }); ren.outputColorSpace = THREE.LinearSRGBColorSpace;
window.api = { TAPES, render(tape, k) {
  const c = TAPES[tape], el = tape === 'fly' ? 0 : .4;                                          // to samo pochylenie kadru co pułapki
  parts = {}; pairs = []; next = 1; scene = new THREE.Scene();
  ({ cast, fly, armor, shed })[tape](k);
  const l = new THREE.DirectionalLight(0xffffff, 2.7); l.position.set(-5, 7, 5); scene.add(l, new THREE.AmbientLight(0xffffff, .42));
  const cam = new THREE.OrthographicCamera(-c.fx, c.w - c.fx, c.fy, c.fy - c.h, 1, 400);
  cam.position.set(0, Math.sin(el) * 150, Math.cos(el) * 150); cam.lookAt(0, 0, 0);
  ren.setPixelRatio(1); ren.setSize(c.w * S, c.h * S); ren.setClearColor(0, 0);
  const o = {}; ren.render(scene, cam); o.lit = ren.domElement.toDataURL();
  for (const [m, id] of pairs) m.material = id; ren.render(scene, cam); o.id = ren.domElement.toDataURL();
  return [o, parts];
} };
window.ready = true;
