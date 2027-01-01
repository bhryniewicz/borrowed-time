// Projektor Sigili: bryła i pozy ze starej sceny (roj_25_12/trap_v3_sigil_projector), uproszczona do wyglądu matowego (mat.json).
// Stara scena numeruje części, nie materiały: MAT niżej mówi, która część należy do którego materiału; części spoza listy znikają.
// Snop światła i łuki cewki (dawniej malowane w pack.py) są tu bryłami dokładanymi do złapanej sceny, w tych samych klatkach.
import fs from 'node:fs';
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const THREE = await import('three');
const POZY = JSON.parse(fs.readFileSync(new URL('../../roj_25_12/trap_v3_sigil_projector/poses.json', import.meta.url)));
const MAT = { 1: [1, 2, 3, 4, 5, 100], 2: [6, 37], 3: [45, 29, 35, 49, 85, 88, 84, 87, 90, 98, 101, 102, 108, 110], 4: [12, 52, 46, 47], 5: [38], 6: [26, 27, 28], 7: [24, 25, 41, 103],
  8: [30, 31, 32, 33, 34], 9: [36], 10: [91], 11: [50], 12: [53], 13: [77], 14: [78], 15: [79], 16: [104, 105, 106, 107], 17: [109], 18: [124], 19: [139], 20: [140], 21: [138, 120, 121, 122],
  24: [116, 117, 119], 25: [92, 93, 97, 42, 44] };
const NR = {}; for (const [m, l] of Object.entries(MAT)) for (const c of l) NR[c] = +m;
const SNOP = 22, LUK = 23;
// --- snop: [odległość od soczewki w prawo, w poprzek, promień] w jednostkach sceny (1 j. = 2 px taśmy); stożek [od, do, promień od, promień do]
const KLEBY = [[], [], { k: [5, 13, 2.6, 3.8], p: [[5, 0, 2.6], [13, 0, 3.8], [20.5, .6, 1.8]] },
  { k: [5, 25, 3, 6], p: [[5, 0, 3], [25, 0, 6.2], [28, 2.4, 3.6], [34.5, -1.6, 2.6], [39.5, 1.6, 1.6]] },
  { k: [5, 35, 3.6, 10], p: [[5, 0, 3.6], [33.5, 5.4, 5.6], [34.5, -5.2, 5.6], [36, .2, 7.4]] },
  { k: [6, 33, 3, 8.4], p: [[6, 0, 3], [32, 4.4, 5], [32.5, -4, 5], [34, .2, 6], [42, 2.4, 2]] },
  { k: [9, 23, 2.2, 4.4], p: [[9, 0, 2.2], [23, 0, 4.5], [31, 1.8, 3.4], [37.5, -1.4, 2.6], [42, 1.8, 1.6]] },
  { p: [[22, .6, 2], [31, 2, 2.6], [39, .4, 2]] }];
// --- łuki cewki: łamane od kulki w górę, te same klatki co dawniej, mniej i grubsze
const A = { a: [[-2, 1], [-5, 4], [-4.4, 7], [-8, 10]], b: [[2, 1], [4, 5.5], [6.4, 5.5], [8, 11]], c: [[0, 2], [-1.6, 6.5], [1.4, 8.5], [0, 14]], d: [[-3, 1], [-7, 2.5], [-7.4, 5.5], [-10, 7]], e: [[2, 1], [2.6, 6], [5.6, 8], [4.6, 13]], g: [[3, 0], [7, 2], [7.4, 5.6], [11, 7]] };
const KL = ['', 'a', 'eg', 'dbc', 'dcg', 'ab', 'ge', 'd'];
let snop, luki, kul = [], stozek, odc = [];
function dolacz(sc, cam) {
  const nowa = (g, m) => { const o = new THREE.Mesh(g); o.userData.id = -m; o.userData.m = m; return o; };
  snop = new THREE.Group(); luki = new THREE.Group(); for (const g of [snop, luki]) { g.quaternion.copy(cam.quaternion); sc.add(g); }
  stozek = nowa(new THREE.CylinderGeometry(1, 1, 1, 36, 6), SNOP); snop.add(stozek);
  for (let i = 0; i < 6; i++) { kul.push(nowa(new THREE.SphereGeometry(1, 26 + i, 18), SNOP)); snop.add(kul[i]); }
  for (let i = 0; i < 9; i++) { odc.push(nowa(new THREE.CylinderGeometry(1, 1, 1, 14 + i), LUK)); luki.add(odc[i]); }
}
function efekty(t, i) {
  const [sc, cam] = globalThis.__zlap; if (!snop) dolacz(sc, cam); sc.updateMatrixWorld(true);
  let so, ku; sc.traverse((o) => { if (o.userData.id === 79) so = o; if (o.userData.id === 109) ku = o; });
  const wg = (o, y) => new THREE.Vector3(0, y, 0).applyMatrix4(o.matrixWorld), przod = new THREE.Vector3(0, 0, 1).applyQuaternion(cam.quaternion);
  const praca = t === 'work', S = praca ? KLEBY[i] : {}, u = new THREE.Vector2(.985, .17), at = (s, w, z = 0) => new THREE.Vector3(s * u.x - w * u.y, s * u.y + w * u.x, z);
  snop.position.copy(wg(so, 15)).addScaledVector(przod, 20); luki.position.copy(wg(ku, 0)).addScaledVector(przod, 2);
  for (const o of [stozek, ...kul, ...odc]) o.userData.jest = false;
  if (S.k) { const [a, b, r0, r1] = S.k; const P = stozek.geometry.attributes.position; stozek.userData.wz ||= P.array.slice(); const q = stozek.userData.wz;
    for (let n = 0; n < P.count; n++) { const f = q[n * 3 + 1] + .5, r = r0 + (r1 - r0) * f; P.setXYZ(n, q[n * 3] * r, q[n * 3 + 1] * (b - a), q[n * 3 + 2] * r * .35); } stozek.geometry.computeVertexNormals();
    stozek.position.copy(at((a + b) / 2, 0)); stozek.rotation.z = Math.atan2(u.y, u.x) - Math.PI / 2; stozek.userData.jest = true; }
  (S.p || []).forEach(([s, w, r], n) => { kul[n].position.copy(at(s, w)); kul[n].scale.set(r, r, r * .35); kul[n].userData.jest = true; });
  let n = 0; for (const k of praca ? KL[i] : '') A[k].slice(1).forEach((p, j) => { const q = A[k][j], d = new THREE.Vector3(p[0] - q[0], p[1] - q[1], 0), o = odc[n++], r = [1.25, 1, .7][j];
    o.position.set((p[0] + q[0]) / 2, (p[1] + q[1]) / 2, 0); o.scale.set(r, d.length() + .9, r); o.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize()); o.userData.jest = true; });
}
const ROZMIAR = { 78: [1.12, 1.12, 1.35], 79: [1.2, 1, 1.2], 138: [1.2, 1, 1.2], 139: [1.25, 1.25, 1], 140: [1.5, 1.5, 1], 109: [1.25, 1.25, 1.25] };
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_sigil_projector/scene.js', import.meta.url), {
  kadr: [120, 236],
  klatka: (a, t, i) => { try { WEJSCIA.sigil_projector.klatka(a, t, i); } catch (e) { if (!globalThis.__zlap) throw e; } efekty(t, i); },
  mat: (m) => (m.userData.m ? (m.userData.jest ? m.userData.m : 0) : NR[m.userData.id] || 0),
  zaokraglij: { 1.4: [1, 5, 6], 1: [3] },
  zmien: (m) => { const r = ROZMIAR[m.userData.id]; if (r) m.scale.set(...r); },
  zar: (t, i) => { const p = POZY[t]?.[i] || POZY.idle[0]; return { zar: 1 + p.lamp * (t === 'work' ? 1.9 : .8), faza: i / (t === 'work' ? 8 : 6) }; },
});
