// Kondensator Strachu: bryła ze starej sceny (roj_25_12/trap_v3_fear_condenser, jedna poza), uproszczona do wyglądu matowego (mat.json).
// Ruch, który stary pack.py malował w 2D, jest tu bryłą: proporzec, łańcuch, wskazówka, płomienie, wyładowania i dym – w tych samych klatkach.
// Poziom strachu w kryształach i błękitny odblask wyładowania: mat_hook.py (pola klatki wypisuje `poza`, ta sama tabela co w hooku).
import * as THREE from 'three';
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const P = .2, Q = 2 * Math.PI, N = { plomien: 11, prad: 12, rdzen: 13, dym: 14, wskazowka: 15 };
/** kratka starej taśmy 120×120 (kolumna, wiersz od góry) na głębokości z → punkt sceny */
const pt = ([c, r], z) => [c - 59.5, 55.48 + (60 - r + z * Math.sin(P)) / Math.cos(P), z];
const HAND = { idle: [[-3, -2], [-3, -2], [-3, -1], [-3, -1], [-3, -2], [-3, -2]], work: [[-3, -2], [-2, -3], [0, -3], [2, -3], [3, -1], [3, 2], [2, -3], [-1, -3]] };
const OGIEN = { idle: [1, 1.05, 1.15, 1.2, 1.12, 1.04], work: [1, 1.1, 1.2, 1.32, 1.45, 1.75, 1.35, 1.1] };
const ZAR = { idle: [1, 1.03, 1.08, 1.12, 1.08, 1.03], work: [1, 1.06, 1.12, 1.2, 1.28, 1.5, 1.3, 1.1] };
const DRUT = [[42, 54, 8], [37, 60, 10], [32, 71, 9], [26, 77, 9], [19, 78.5, 8], [17, 79, 5]];
let root, nowe = [];
function dodaj(g, m, k = 0) { const e = new THREE.Mesh(g); e.userData = { part: 0, m }; e.position.set(0, Math.sin(P) * k, Math.cos(P) * k); root.add(e); nowe.push(e); return e; }
/** wielokąt [x, y] → płaska bryła na głębokości z */
const plyta = (pts, z, d = 1.2) => new THREE.ExtrudeGeometry(new THREE.Shape(pts.map((p) => new THREE.Vector2(p[0], p[1]))), { depth: d, bevelEnabled: false }).translate(0, 0, z);
/** wyładowanie: gruba łamana wstęga zwężona na końcach, błękit z jasnym rdzeniem */
function piorun(kratki, w, z = 16, konce = [.35, .35]) {
  const p = kratki.map((q) => pt(q, z)), n = p.length;
  const wst = (s) => { const L = [], R = []; p.forEach((q, i) => { const a = p[Math.max(0, i - 1)], b = p[Math.min(n - 1, i + 1)], d = [b[0] - a[0], b[1] - a[1]], l = Math.hypot(...d), t = i === 0 ? konce[0] : i === n - 1 ? konce[1] : 1, h = w * 1.45 * s * t; L.push([q[0] - d[1] / l * h, q[1] + d[0] / l * h]); R.unshift([q[0] + d[1] / l * h, q[1] - d[0] / l * h]); }); return [...L, ...R]; };
  dodaj(plyta(wst(1), z), N.prad); dodaj(plyta(wst(.42), z), N.rdzen, 3);
}
/** rozbłysk: gwiazda o grubych ramionach */
function gwiazda([c, r], R, n, z = 18, sp = .6, f = .3) {
  const [x, y] = pt([c, r], z), g = (k) => Array.from({ length: n * 2 }, (_, i) => { const a = f + i * Math.PI / n, q = (i % 2 ? .42 : 1 - .22 * (i % 4 === 0)) * R * k; return [x + Math.cos(a) * q, y + Math.sin(a) * q * sp]; });
  dodaj(plyta(g(1), z), N.prad); dodaj(plyta(g(.56), z), N.rdzen, 3);
}
function drut(s, lo, hi) {
  const c = new THREE.CatmullRomCurve3(DRUT.map(([x, y, z]) => new THREE.Vector3(s * x, y, z)), false, 'centripetal'), q = c.getPoints(80).filter((v) => Math.abs(v.x) >= lo && Math.abs(v.x) <= hi), k = new THREE.CatmullRomCurve3(q.filter((_, i) => i % 6 === 0 || i === q.length - 1));
  dodaj(new THREE.TubeGeometry(k, 24, 2.7, 10), N.prad, 4); dodaj(new THREE.TubeGeometry(k, 24, 1.1, 8), N.rdzen, 8);
}
function wyladowania(t, i) {
  if (t === 'idle') { if (i === 2) gwiazda([15, 57], 4.2, 4, 14, 1); if (i === 5) gwiazda([103.5, 57], 4.2, 4, 14, 1); return; }
  const y = [0, 84, 77, 70][i];
  if (y) for (const s of [-1, 1]) { const c = 59.5 + s * 44, r = y + (s > 0 ? 2 : 0); piorun([[c - 8.5, r + s], [c - 4, r - 2.4], [c - 1, r + 2], [c + 3.5, r - 2], [c + 8.5, r - s]], 1.9, 18); }
  if (i === 3) for (const s of [-1, 1]) { drut(s, 35, 42); const c = 59.5 + s * 43; piorun([[c, 56], [c + s * 4, 53], [c + s * 3, 49.5], [c + s * 7, 46]], 1.5, 18, [1, .2]); }
  if (i === 4) { for (const s of [-1, 1]) drut(s, 18, 33); piorun([[51, 53], [55, 56.5], [59, 51.5], [63, 58], [69, 55]], 1.7); for (const x of [49, 70]) piorun([[x, 80], [x + 1.5, 84], [x - 1, 88]], 1.5, 16, [1, .2]); }
  if (i === 5) {
    piorun([[42, 46], [56, 60], [62.5, 51], [78, 67]], 2.4, 20);
    piorun([[49, 53], [47, 60], [49, 67]], 1.5, 19, [1, .2]); piorun([[70, 58], [73, 52], [71, 46]], 1.5, 19, [1, .2]);
    for (const [x, d] of [[49.5, 1], [69.5, -1]]) { piorun([[x, 78], [x + d * 2.5, 83], [x - d * 1, 86.5], [x + d * 1.5, 92]], 2.1, 19, [.6, 1]); gwiazda([x + d * 1.5, 91], 9, 5, 21, .62); }
    for (const s of [-1, 1]) { const c = 59.5 + s * 46; piorun([[c, 59], [c + s * 4, 57], [c + s * 5, 53.5], [c + s * 9, 50]], 1.7, 18, [1, .2]); piorun([[c, 62], [c + s * 5, 62], [c + s * 6, 66], [c + s * 10, 67]], 1.5, 18, [1, .2]); }
  }
  if (i === 6) { piorun([[47, 49], [51, 53.5], [50, 58]], 1.5, 16, [.2, .6]); piorun([[56.5, 60], [59.5, 52.5], [63, 60]], 1.5, 16, [.2, .2]); piorun([[68, 60], [71, 62.5], [75, 67]], 1.5); for (const x of [50, 69]) gwiazda([x, 91], 3.8, 4, 19, .8); }
  if (i >= 6) { const up = (i - 6) * 9, m = i === 6 ? 1 : .78; for (const [c, r, R] of [[59.5, 76, 6.4], [56.5, 68, 5.2], [62, 62, 4.2]]) { const [x, yy, z] = pt([c, r - up], -4); dodaj(new THREE.SphereGeometry(R * m, 20, 14).translate(x, yy, z), N.dym); } }
}
function klatka(api, t, i) {
  try { globalThis.shoot(); } catch (e) { if (!globalThis.__zlap) throw e; }
  root = globalThis.__zlap[0].children.find((o) => o.isGroup); root.position.y = 1.02;              // kratka w górę, jak stary pack.py
  nowe.forEach((e) => root.remove(e)); nowe = [];
  const ph = Q * i / (t === 'work' ? 8 : 6), am = t === 'work' ? [1.9, 1.3] : [1.4, .9], fala = (k, a, lag) => a * k * (Math.sin(ph + k * lag) - Math.sin(k * lag));
  // proporzec: trzy duże zęby, dół faluje
  const b = []; for (let k = 0; k <= 8; k++) b.push([-56, 90 - k * 2.5]); b.push([-53.8, 65], [-51.6, 69], [-49.2, 62], [-46.6, 69], [-44.4, 66]); for (let k = 8; k >= 0; k--) b.push([-42.5, 90 - k * 2.5]);
  dodaj(plyta(b.map(([x, y]) => [x + fala((90 - y) / 28, am[0], 1.6), y]), 2.2, .8), 5);
  for (let k = 0; k < 3; k++) { const e = dodaj(new THREE.TorusGeometry(2.5, 1.05, 10, 20), 9); e.position.set(48 + fala((k + .7) / 3, am[1], .4), 83.3 - k * 7, 1 + k % 2 * .6); e.scale.set(k % 2 ? .55 : 1, 1.5, 1); }
  // manometr: wskazówka z tabeli starej taśmy
  const [hx, hy] = HAND[t][i], l = Math.hypot(hx, hy), a = Math.atan2(-hy, hx), h = dodaj(plyta([[-1.6, -.95], [5, -.5], [5, .5], [-1.6, .95]], 0, .6), N.wskazowka); h.position.set(0, 90.5, 9.6); h.rotation.z = a; void l;
  // płomienie nad płytą: pięć pełnych języków, niskie pod ostrzami kryształów
  [[-16, 10], [-8.8, 7], [0, 14], [8.8, 6.5], [16, 9]].forEach(([x, w], k) => { const H = w * OGIEN[t][i] * (1 + .16 * (Math.sin(ph + k * 2.2) - Math.sin(k * 2.2))), s = (Math.sin(k * 1.7 - ph) - Math.sin(k * 1.7)) * .9 + (k % 2 ? 1 : -1), c = new THREE.Shape(); c.moveTo(x - 5, 22.4); c.bezierCurveTo(x - 5.4, 22.4 + H * .5, x - 1.4, 22.4 + H * .55, x + s, 22.4 + H); c.bezierCurveTo(x + 2.2, 22.4 + H * .6, x + 5.6, 22.4 + H * .5, x + 5, 22.4); dodaj(new THREE.ExtrudeGeometry(c, { depth: 1, bevelEnabled: false }).translate(0, 0, 3 + k % 2), N.plomien); });
  wyladowania(t, i);
}
const zwoje = new WeakMap();
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_fear_condenser/scene.js', import.meta.url), {
  ...WEJSCIA.fear_condenser, klatka, mat: (m) => m.userData.m, kadr: [120, 236],
  zaokraglij: { 1.6: [1], 1.8: [2], .5: [7] },
  // drobnica w skali gry (1 j. sceny = 1 px ekranu): cztery grube zwoje zamiast sześciu, większe styki, tarcza i zawór
  zmien: (m, mt) => {
    const g = m.geometry, T = g.type, p = m.position; if (nowe.includes(m)) return;
    if (mt === 5 || mt === 9) return false;
    if (mt === 4 && T === 'TorusGeometry' && g.parameters.radius === 4.6) { if (!zwoje.has(m)) zwoje.set(m, Math.round((p.y - 27.2) / 3.5)); const k = zwoje.get(m); if (k > 3) return false; p.y = 28.2 + k * 5.1; m.scale.set(1.08, 1.08, 1.55); }
    if (mt === 4 && T === 'SphereGeometry') m.scale.setScalar(g.parameters.radius < 2 ? 1.6 : 1.15);
    if (T === 'CylinderGeometry' && Math.abs(p.y - 90.5) < .1 && p.x === 0) m.scale.set(1.25, 1, 1.25);
    if (mt === 4 && T === 'TorusGeometry' && g.parameters.radius === 3.2) m.scale.set(1.25, 1.25, 1.6);
  },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
