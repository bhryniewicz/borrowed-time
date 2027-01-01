// Rozdzielacz Klątw: bryła i pozy ze starej sceny (roj_25_12/trap_v3_curse_splitter), uproszczona do wyglądu matowego (mat.json).
// ROLA: numer części starej sceny → numer materiału w mat.json; części spoza listy znikają. Dwa duże zegary zamiast trzech, trzy dźwignie zamiast
// sześciu (po jednej na słój), środkowy zegar = węzeł, w którym klątwa się dzieli. Błyskawica i iskry (dawniej w pack.py) są bryłami w tych samych klatkach.
import fs from 'node:fs';
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const THREE = await import('three');
const POZY = JSON.parse(fs.readFileSync(new URL('../../roj_25_12/trap_v3_curse_splitter/frames.json', import.meta.url)));
const ROLA = { 1: [7, 14], 2: [22, 23, 24, 25, 36, 41], 3: [21], 4: [15, 55, 60, 70], 5: [16, 17, 18, 19], 6: [94, 95, 109, 110, 123, 124], 7: [91, 106, 120], 8: [90, 104, 119, 129, 128, 133],
  9: [89, 103, 118, 105, 130, 131, 132, 96, 111, 125, 27], 10: [93, 108, 122], 11: [46, 49, 52], 12: [47, 53], 13: [48, 54], 14: [58, 63, 73], 15: [59, 64, 74], 16: [85, 86, 87, 99, 100, 101, 114, 115, 116],
  17: [88, 102, 117], 18: [42], 19: [43, 44, 45], 20: [136], 22: [37, 38, 39, 40, 134, 135], 23: [50] };
const NR = {}; for (const [m, l] of Object.entries(ROLA)) for (const c of l) NR[c] = +m;
const KLATWA = 21, ZEGAR = { 46: -18.5, 47: -18.5, 48: -18.5, 52: 18.5, 53: 18.5, 54: 18.5 }, DZWIGNIA = [[55, 58, -20], [60, 63, 0], [70, 73, 20]];
// pień od pieczęci do węzła i trzy gałęzie do słojów (komórki 120×120, x w prawo, y w dół)
const PIEN = [[61, 13], [58.5, 20], [63, 27], [61, 36]], IDZ = [[[61, 36], [51, 45], [43, 53], [37, 65], [29, 74], [25, 87]], [[61, 36], [57, 49], [63.5, 61], [58, 74], [61, 87]], [[61, 36], [71, 45], [79, 53], [85, 65], [93, 74], [97, 87]]];
const ISKRY = [[-1, 25, 4.6, -8, 3.2, 1.7], [1, 25, 3, -9.5, 2.6, 1.4], [-1, 61, 3.4, -9, 2.6, 1.4], [1, 61, 4.8, -7, 3.4, 1.7], [-1, 97, 3, -9.5, 2.6, 1.4], [1, 97, 4.6, -8, 3.2, 1.7]];   // strona, x słoja, vx, vy, życie, promień

function efekty(sc, cam, f) {
  const g = new THREE.Group(), at = ([x, y]) => new THREE.Vector3(x + .5 - 60, 60 - y - .5, 0);
  g.quaternion.copy(cam.quaternion); g.position.set(-1.25, 52.5, 0).addScaledVector(new THREE.Vector3(0, 0, 1).applyQuaternion(cam.quaternion), 48); sc.add(g);
  const dodaj = (geo, p) => { const m = new THREE.Mesh(geo); m.position.copy(p); m.userData.rola = KLATWA; g.add(m); return m; };
  const odc = (p, q, r) => { const a = at(p), d = at(q).sub(a), m = dodaj(new THREE.CapsuleGeometry(r, d.length(), 6, 14), a.clone().addScaledVector(d, .5)); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize()); };
  const lin = (l, r0, r1) => l.slice(1).forEach((q, j) => odc(l[j], q, r0 + (r1 - r0) * j / (l.length - 2)));
  if (f.bolt === 'trunk') lin(PIEN, 2.3, 2.3);
  if (f.bolt === 'split') { lin(PIEN, 1.5, 1.9); for (const l of IDZ) lin(l, 2, 1.5); }
  if (f.bolt === 'fade') for (const l of IDZ) l.slice(1).forEach((q, j) => { const p = l[j]; if (q[1] < 70) return; const w = (k) => [p[0] + (q[0] - p[0]) * k, p[1] + (q[1] - p[1]) * k]; odc(w(.3), w(.8), 1.1); });
  const t = (f.sparks || 0) - .4; if (t > 0) for (const [s, x, vx, vy, zycie, r] of ISKRY) if (f.sparks <= zycie) dodaj(new THREE.SphereGeometry(r * (1.15 - .2 * f.sparks), 16, 12), at([x + s * 8 + s * vx * t, 86 + vy * t + 2.6 * t * t]));
}
function popraw(sc, cam, f) {
  const C = {}; sc.traverse((m) => { if (m.isMesh) C[m.userData.part] = m; });
  // cokół: dwa gładkie stopnie na całą głębokość zamiast rzędów bloków
  C[7].scale.set(109 / 107, 1, 52.5 / 39.5); C[7].position.z = 2.25; C[14].scale.set(103 / 101, 1.15, 50 / 37); C[14].position.z = 1;
  for (const [n, x] of Object.entries(ZEGAR)) { const m = C[n], igla = n === '48' || n === '54'; m.position.x = x; m.position.y = 82.6 - (igla ? .6 : 0); m.scale.set(...(igla ? [1.5, 1.4, 1] : [1.36, 1, 1.36])); }
  C[50].position.set(0, 79, 6.4); C[49].position.set(0, 79, 4.6); C[49].scale.set(.86, 1, .86); C[50].scale.set(.66, 1.6, .66);
  C[27].position.set(0, 89, 3.3); C[27].scale.set(.075, 6.5, 1);                                    // przewód od pieczęci do węzła
  for (const [sz, dz, x] of DZWIGNIA) { C[sz].position.x = x; C[sz].position.y = 65.4; C[sz].scale.set(2.1, .98, 1); const l = C[dz].parent; l.position.x = x; l.position.y -= 3.8; l.scale.set(1.65, .93, 1.65); C[dz + 1].scale.set(1, 1.65 / .93, 1); }
  for (const n of [85, 99, 114]) { const w = C[n].parent; w.position.y = 51.6; w.scale.setScalar(1.2); for (const k of [1, 2]) C[n + k].scale.y = 1.25; C[n + 3].scale.set(.95, 1, .95); }
  C[42].scale.set(1.14, 1, 1.14); C[43].scale.set(1.2, 1.2, 1); C[44].scale.set(1.5, 1.1, 1); C[45].scale.set(1.2, 1.7, 1);
  for (const n of [37, 39]) C[n].scale.x = 1.25; for (const n of [38, 40]) C[n].scale.set(1.45, 1.15, 1.45);
  efekty(sc, cam, f);
}
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_curse_splitter/scene.js', import.meta.url), {
  klatka: (a, t, i) => { try { WEJSCIA.curse_splitter.klatka(a, t, i); } catch (e) { if (!globalThis.__zlap) throw e; } popraw(...globalThis.__zlap, POZY[`${t}_${i}`]); },
  mat: (m) => m.userData.rola || NR[m.userData.part] || 0,
  kadr: [120, 236],
  zaokraglij: { 1.6: [1, 2, 5], 1: [8, 22], .5: [9] },
  zar: (t, i) => ({ zar: t === 'work' && i === 5 ? 1.3 : 1, faza: i / (t === 'work' ? 8 : 6) }),
});
