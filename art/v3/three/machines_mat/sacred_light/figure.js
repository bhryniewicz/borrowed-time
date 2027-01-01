// Generator Światła Sakralnego: bryła i pozy ze starej sceny (roj_25_12/trap_v3_sacred_light), uproszczona (mat.json).
// Dobudowane jako bryły to, co dawny pack.py malował w 2D: łuki prądu, snop z błyskiem i fala proporca. Ładunek w szkłach: mat_hook.py.
import * as THREE from 'three';
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z), W = WEJSCIA.sacred_light;
const ZAR = { idle: [.9, .9, .97, 1.05, .97, .9], work: [.95, 1, 1.05, 1.12, 1.25, 1.5, 1.25, 1.05] };
const SNOP = [0, 0, 0, 0, 0, 1, .78, .42], GRUBY = [0, 0, 0, 0, 0, 1, .7, .36];   // długość i grubość snopa; cios = 5
// numery materiałów dobudówek: 20 snop, 21 rdzeń snopa, 22 łuk prądu
const fx = (g, m) => { const o = new THREE.Mesh(g, { uniforms: { id: { value: { x: m / 255 } } }, side: 2 }); o.fx = true; return o; };
const los = (s) => () => { s = (s * 1664525 + 1013904223) % 4294967296; return s / 4294967296; };
/** łamana `p` (punkty w płaszczyźnie ekranu) → błyskawica: gruba w środku, ostra na końcach */
function blyskawica(p, w) {
  const L = [], R = [], n = p.length - 1;
  p.forEach(([x, y], i) => { const a = p[Math.max(i - 1, 0)], b = p[Math.min(i + 1, n)], l = Math.hypot(b[0] - a[0], b[1] - a[1]), k = w * (i === 0 || i === n ? .12 : 1), nx = -(b[1] - a[1]) / l * k, ny = (b[0] - a[0]) / l * k; L.push([x + nx, y + ny]); R.unshift([x - nx, y - ny]); });
  return new THREE.ShapeGeometry(new THREE.Shape([...L, ...R].map((q) => new THREE.Vector2(...q))));
}
function lamana(r, a, b, jag) { const k = 4, l = Math.hypot(b[0] - a[0], b[1] - a[1]), s = r() < .5 ? 1 : -1; return Array.from({ length: k + 1 }, (_, i) => { const t = i / k, o = i && i < k ? (i % 2 ? s : -s) * jag * (.55 + .45 * r()) : 0; return [a[0] + (b[0] - a[0]) * t - (b[1] - a[1]) / l * o, a[1] + (b[1] - a[1]) * t + (b[0] - a[0]) / l * o]; }); }
const gwiazda = (a, b, c) => new THREE.ShapeGeometry(new THREE.Shape(Array.from({ length: 8 }, (_, i) => { const k = i % 2 ? c : i % 4 ? b : a, t = i * Math.PI / 4; return new THREE.Vector2(Math.cos(t) * k, Math.sin(t) * k); })));
let D = null, płotno = null, faza = 0;
function dobuduj(sc, cam) {
  cam.updateMatrixWorld(true);
  const head = new THREE.Group(), ekran = new THREE.Group(); head.quaternion.setFromUnitVectors(V(0, 1, 0), V(.70, .36, .74).normalize()); head.position.set(-7, 74.6, 2);
  ekran.quaternion.copy(cam.quaternion); ekran.position.copy(V(-5, 45, 0).add(V(0, 0, 1).applyQuaternion(cam.quaternion).multiplyScalar(20))); sc.add(head, ekran);
  const obrot = (p) => new THREE.LatheGeometry(p.map((q) => new THREE.Vector2(...q)), 32);
  D = { snop: fx(obrot([[0, 0], [4.6, 0], [6.9, 7], [6.6, 16], [4.6, 34], [2.2, 50], [0, 57]]), 20), rdzen: fx(obrot([[0, 0], [3.4, 0], [3.9, 6], [3.5, 15], [2, 30], [0, 42]]), 21), luki: [0, 1, 2, 3].map(() => fx(new THREE.BufferGeometry(), 22)) };
  D.g1 = fx(gwiazda(15, 11, 4.4), 20); D.g2 = fx(gwiazda(10, 7.5, 3), 21);
  head.add(D.snop, D.rdzen); D.snop.position.y = D.rdzen.position.y = 29; ekran.add(D.g1, D.g2, ...D.luki);
  const nos = ekran.worldToLocal(head.localToWorld(V(0, 31, 0))) ; D.g1.position.set(nos.x, nos.y, nos.z + 6); D.g2.position.set(nos.x, nos.y, nos.z + 7); D.g1.rotation.z = D.g2.rotation.z = 1.815;
}
function poza(t, i) {
  const s = t === 'work' ? SNOP[i] : 0, g = t === 'work' ? GRUBY[i] : 0, cios = t === 'work' && i === 5, r = los(97 + i * 31);
  D.snop.scale.set(g, s, g); D.rdzen.scale.set(g, s, g); D.g1.scale.setScalar(+cios); D.g2.scale.setScalar(+cios);
  const A = [null, null, null, null];
  if (t === 'work' && i <= 5) {                                            // te same klatki co dawniej: lewy, prawy, po cewce, do kondensatora
    A[0] = [[-13, 0], [-20 - 3 * r(), i % 2 ? 7 : -12 - 3 * r()], 3]; if (i) A[1] = [[13, -1], [20 + 2 * r(), i % 2 ? -13 : -9], 3];
    if (i >= 2) A[2] = [[-8 + 5 * (i % 3), -3], [-7 + 6 * ((i + 1) % 3), -23], 3.6]; if (i >= 3) A[3] = [[13, 2], [27, 1], 3.2];
  }
  const w = [1.2, 1.25, 1.35, 1.5, 1.65, 1.8][i] || 1;
  D.luki.forEach((m, k) => { m.geometry = blyskawica(A[k] ? lamana(r, ...A[k]) : lamana(r, [0, 0], [1, 1], .1), A[k] ? w : .1); m.scale.setScalar(A[k] ? 1 : 0); });
  faza = i / (t === 'work' ? 8 : 6);
}
/** proporzec: gęstsza siatka, fala biegnie w dół, klatka 0 = poza spoczynku */
function fala(m) {
  const NX = 6, NY = 14; płotno ||= new THREE.PlaneGeometry(1, 1, NX, NY); const P = płotno.attributes.position, f = (d, x) => Math.sin(2 * Math.PI * faza - d * 3.4 + x) - Math.sin(-d * 3.4 + x);
  for (let y = 0; y <= NY; y++) for (let x = 0; x <= NX; x++) { const u = x / NX, d = y / NY, dol = 21 + 7 * Math.abs(u * 2 - 1); P.setXYZ(y * (NX + 1) + x, -6 + 12 * u + d ** 1.3 * 1.2 * f(d, 0), -d * dol, 1.4 * Math.sin(u * 5 + d * 2) + d * f(d, u * 4) * 1.5); }
  P.needsUpdate = true; płotno.computeVertexNormals(); m.geometry = płotno;
}
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_sacred_light/scene.js', import.meta.url), {
  ...W, kadr: [120, 236],
  klatka: (a, t, i) => { try { W.klatka(a, t, i); } catch (e) { if (!globalThis.__zlap) throw e; } D || dobuduj(...globalThis.__zlap); poza(t, i); },
  zaokraglij: { 1: [1] },
  zmien: (m, mt) => {
    if (m.fx) return true; const g = m.geometry.type;
    if (mt === 8) fala(m);
    if (mt === 4 && g === 'TorusGeometry') m.scale.set(1.03, 1.03, 2);       // zwoje: cztery grube zamiast siedmiu
    if (mt === 12) m.scale.set(1.3, 1, 1.3);
    if ((mt === 3 || mt === 11) && g === 'CylinderGeometry') m.scale.set(1.3, 1, 1.3);
    if (mt === 13 && g === 'BufferGeometry') m.scale.set(2, 1.35, 1);
    return true;
  },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
