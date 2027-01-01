// Generator Pieczęci: bryła i pozy ze starej sceny (roj_25_12/trap_v3_seal_generator), uproszczona do wyglądu matowego (mat.json).
// Snopy światła i iskry, które pack.py domalowywał w 2D, są tu bryłami dokładanymi do sceny w tych samych klatkach (work 5–7).
import fs from 'node:fs';
import * as THREE from 'three';
import { maszyna } from '../_wspolne/scena.mjs';
const P = JSON.parse(fs.readFileSync(new URL('../../roj_25_12/trap_v3_seal_generator/frames.json', import.meta.url)));
const KORONA = 20, ISKRA = 21;                                             // własne numery materiałów
const stozek = new THREE.ConeGeometry(1, 1, 14).translate(0, .5, 0), kula = new THREE.SphereGeometry(1, 12, 9);
/** języki błysku: wachlarz po bokach stołu, przed kolumnami; środek wolny, żeby nie zasłonić matrycy */
function blysk(sc) {
  for (const k of [-1, 1]) for (const [x, h, r, obrot] of [[17, 11, 3, .12], [20.5, 20, 3.6, .34], [23, 13, 3.2, .8], [23, 8, 2.6, 1.3]]) {
    const m = new THREE.Mesh(stozek); m.position.set(k * x, 25, 20); m.scale.set(r, h, r); m.rotation.z = -k * obrot; m.userData.mat = KORONA; sc.add(m);
  }
}
/** iskry: te same w kolejnych klatkach po uderzeniu, w = 0, 1, 2 */
function iskry(sc, w) {
  for (const [x, vx, vy] of [[-22, -9, 9], [-20, -3.5, 19], [-23, -10.5, 3], [22, 8, 10], [20, 4, 18], [23, 10, 5]]) {
    const u = w + 1, s = [1.5, 1.3, .95][w], m = new THREE.Mesh(kula), v = vy - 7 * u;
    m.position.set(x + vx * u, 29 + vy * u - 3.5 * u * u, 24); m.scale.set(s * 1.5, s, s); m.rotation.z = Math.atan2(v, vx); m.userData.mat = ISKRA; sc.add(m);
  }
}
/** ośmiokąt dostaje płaskie ścianki: każda w jednym tonie */
const scianki = (m) => { m.geometry = m.geometry.toNonIndexed(); m.geometry.computeVertexNormals(); };
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_seal_generator/scene.js', import.meta.url), {
  kadr: [120, 236],
  klatka: (api, t, i) => {
    try { globalThis.shoot(P[`${t}_${i}`]); } catch (e) { if (!globalThis.__zlap) throw e; }
    if (t === 'work' && i === 5) blysk(globalThis.__zlap[0]);
    if (t === 'work' && i >= 5) iskry(globalThis.__zlap[0], i - 5);
  },
  mat: (m) => m.userData.mat,
  zaokraglij: { 1.2: [2], 1: [1] },
  // drobnica w skali gry (1 j. sceny = 1 px ekranu): większy znak, manometr i okno pieca, trzy grube pręty kraty
  zmien: (m, mt) => {
    const n = m.userData.part, g = m.geometry; if (!n) return;
    if (g.type === 'CylinderGeometry' && g.parameters.radialSegments === 8) scianki(m);
    if (n >= 65 && n <= 68) m.position.z += 2.2;
    if (n === 65) m.scale.set(1.3, 1, 1.3);
    if (n === 66) m.geometry = new THREE.TorusGeometry(6.1, .85, 12, 40);
    if (n === 67) m.scale.set(1.05, 1.5, 1);
    if (n === 68) m.scale.set(1.25, 1.1, 1);
    if (n >= 25 && n <= 28) { m.scale.set(1.6, 1, 1); m.position.x = [-4.6, 0, 4.6, 0][n - 25]; }
    if (n === 24) m.scale.set(.85, 1.1, 1);
    if (n === 99 || n === 100) m.scale.set(1.3, 1, 1.3);
    if (n === 101) m.scale.set(1.7, 1.5, 1);
    if (n === 92) m.scale.set(1.15, 1.15, 1);
    if (n === 107) m.geometry = new THREE.TorusGeometry(4.8, 1.5, 12, 30);
    if (n === 106) m.scale.set(1.4, 1, 1.4);
  },
  zar: (t, i) => { const f = P[`${t}_${i}`] || P.idle_0; return { zar: 1 + .1 * f.heat + .22 * (f.burst || 0), faza: f.turn }; },
});
