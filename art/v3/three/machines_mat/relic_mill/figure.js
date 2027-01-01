// Młyn Relikwii: bryła i pozy ze starej sceny (roj_25_12/trap_v3_relic_mill), uproszczona do wyglądu matowego (mat.json).
// Pył i iskry, które pack.py domalowywał w 2D, są tu bryłami dokładanymi do sceny – w tych samych klatkach.
import * as THREE from 'three';
import { maszyna } from '../_wspolne/scena.mjs';
// numer materiału = miejsce na liście + 1 (nazwy ze scene.js; cztery ostatnie dokładamy tutaj)
export const M = ['stone_d', 'iron', 'iron_l', 'rivet', 'ember', 'stone', 'glow', 'stone_l', 'groove', 'steel', 'powder', 'wood', 'mark', 'hopper', 'salt', 'silver', 'herb', 'bone', 'cloth', 'cross', 'steel_d', 'dial', 'chain', 'pyl', 'iskra', 'klamra', 'strozek'];
const ZAR = { idle: [1, 1.05, 1.12, 1.18, 1.12, 1.05], work: [1.05, 1.08, 1.15, 1.25, 1.35, 1.5, 1.35, 1.15] }, HIT = 5;

/** walec o miękkich krawędziach (kamienie żarna) */
function krazek(r, h, e = 1.8) {
  const p = [new THREE.Vector2(0, -h / 2)];
  for (const s of [-1, 1]) for (let i = 0; i <= 5; i++) { const a = i / 5 * Math.PI / 2; p.push(s < 0 ? new THREE.Vector2(r - e + Math.sin(a) * e, -h / 2 + e - Math.cos(a) * e) : new THREE.Vector2(r - e + Math.cos(a) * e, h / 2 - e + Math.sin(a) * e)); }
  p.push(new THREE.Vector2(0, h / 2)); return new THREE.LatheGeometry(p, 48);
}
/** koło z mniejszą liczbą większych zębów; przy 45° na klatkę 10 zębów i 3 ramiona kręcą się we właściwą stronę */
function kolo(r, z, d, dziura, ramiona, h = r * .2 + .6) {
  const s = new THREE.Shape();
  for (let i = 0; i < z; i++) for (const [t, q] of [[0, r - h], [.14, r], [.54, r], [.68, r - h]]) { const a = (i + t) / z * Math.PI * 2; s[i || t ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
  for (let i = 0; i < ramiona; i++) { const a0 = (i + .15) / ramiona * 6.2832, a1 = (i + .85) / ramiona * 6.2832, p = new THREE.Path(); p.absarc(0, 0, r - h - 3, a0, a1, false); p.absarc(0, 0, dziura + 2.2, a1, a0, true); p.closePath(); s.holes.push(p); }
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 10 }).translate(0, 0, -d / 2);
}
const kula = new THREE.SphereGeometry(1, 22, 14), iskra = new THREE.SphereGeometry(1, 9, 7);
/** bryła w miejscu z siatki pack.py (kratka 2 px taśmy, y w dół), przed Maszyną */
function kreska(sc, cam, g, mt, x, y, rx, ry, glebia, obrot = 0) {
  const m = new THREE.Mesh(g), q = new THREE.Vector3(x / 60 - 1, 1 - y / 60, 0).unproject(cam), n = new THREE.Vector3(0, 0, 1).applyQuaternion(cam.quaternion);
  const d = q.sub(cam.position).dot(n); m.position.copy(cam.position).add(q).addScaledVector(n, -d - 250 + glebia);
  m.quaternion.copy(cam.quaternion); m.rotateZ(obrot); m.scale.set(rx * 1.1, ry * 1.1, Math.min(rx, ry) * 1.1); m.userData.mt = mt; sc.add(m);
}
// kłęby: x, y, rx, ry, klatka szczytu, dryf x i y na klatkę (najmocniejsze z DUST w pack.py)
const PYL = [[25, 72, 6.5, 4.6, HIT, -1.5, -1], [95, 76, 6, 4.2, HIT, 1.3, -1.2], [41, 91, 5, 3.2, HIT + 1, -1.3, -.7], [81, 92, 5.5, 3.6, HIT + 1, 1.3, -.9]];
const ROSNIE = { '-1': .5, 0: 1, 1: 1.02, 2: .7, 3: .36 };
function dodatki(t, i) {
  const [sc, cam] = globalThis.__zlap, praca = t === 'work';
  // strużka: trzy zgrubienia jadą w dół, pełna pętla na taśmę
  const faza = praca ? i * 3 / 8 : i / 6;
  for (let k = 0; k < 3; k++) { const u = (k + faza % 1) / 3, m = new THREE.Mesh(kula); m.position.set(2, 33.5 - u * 16, 30.5); m.scale.set(praca ? 3.1 : 2, 2.5, 1.6).multiplyScalar(Math.min(1, u * 7 + .2)); m.userData.mt = 27; sc.add(m); }
  if (!praca) return;
  PYL.forEach(([x, y, rx, ry, top, dx, dy]) => { const a = (i - top + 1 + 8) % 8 - 1, r = ROSNIE[a]; if (r) { const X = x + dx * (a + 1) * 1.2, Y = y + dy * (a + 1) * 1.2; for (const [u, v, q] of [[0, 0, 1], [-.85, .3, .62], [.8, .25, .7], [.25, -.75, .68], [-.45, -.5, .55]]) kreska(sc, cam, kula, 24, X + rx * u * r, Y + ry * v * r, rx * .72 * q * r, rx * .66 * q * r, 62); } });
  // iskry ze szczeliny: kilka dużych, w klatkach 5–7
  const w = i - HIT; if (w >= 0) for (const [a, vx, vy] of [[-.95, -4.2, -2.6], [-.6, -2.2, -4.6], [.1, 1.6, -5], [.55, 3.4, -4.2], [.9, 4.4, -2.2], [-.25, -1.2, 2.6]]) {
    const n = w + 1.1, s = [1.1, .9, .65][w]; kreska(sc, cam, iskra, 25, 60 + a * 33 + vx * n, 66 + 5.5 * Math.sqrt(1 - a * a) + vy * n + .8 * n * n, s * 2.1, s, 75, -Math.atan2(vy + 1.6 * n, vx)); }
}
const podmiana = new Map(), raz = (k, f) => { if (!podmiana.has(k)) podmiana.set(k, f()); return podmiana.get(k).clone(); };
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_relic_mill/scene.js', import.meta.url), {
  kadr: [120, 236],
  klatka: (api, t, i) => { try { globalThis.api.render(t, i, false); } catch (e) { if (!globalThis.__zlap) throw e; } dodatki(t, i); },
  mat(m) {
    if (m.userData.mt) return m.userData.mt; const n = M.indexOf(globalThis.api.parts[m.pid]) + 1;
    return n === 10 && m.geometry.type === 'BoxGeometry' && m.parent.position.y > 45 ? 26 : n;      // klamra kamienia jest tylko w pracy – własny numer, żeby nie przesuwała reszty
  },
  zaokraglij: { 1.3: [1, 12], 1: [2, 3, 16], .6: [10, 13, 26] },
  zmien(m, mt) {
    const g = m.geometry, p = g.parameters || {};
    if (mt === 6) m.geometry = raz('dol', () => krazek(31, 9));
    if (mt === 8) m.geometry = raz('gora', () => krazek(30, 12, 2.4));
    if (mt === 7) m.scale.y = 1.25;
    if (mt === 10 && g.type === 'ExtrudeGeometry') m.geometry = m.position.y === 14 ? raz('wieniec', () => kolo(15, 10, 4, 5, 0).rotateX(Math.PI / 2)) : raz('duze', () => kolo(18, 10, 4.4, 3.6, 3));
    if (mt === 3 && g.type === 'ExtrudeGeometry') m.geometry = raz('male', () => kolo(7.6, 7, 4.6, 2.4, 0, 2.4));
    if (mt === 9 && p.width === 15) m.scale.set(1, 1.6, 2.4);                                          // rowki na kamieniu: trzy szerokie
    if (mt === 26) m.scale.set(1.8, 1.05, .62);
    if ((mt === 15 || mt === 11) && g.type === 'SphereGeometry' && m.geometry !== kula) { g.computeBoundingBox(); const b = g.boundingBox, n = new THREE.SphereGeometry(1, 30, 14, 0, 6.2832, 0, Math.PI / 2); n.scale((b.max.x - b.min.x) / 2, b.max.y, (b.max.z - b.min.z) / 2); m.geometry = n; }
    if (mt === 13) m.scale.set(p.width > 2 ? 1.75 : 1.7, p.width > 2 ? 1.9 : 1.55, 1.3);   // krzyż na skrzynce
    if (mt === 17) m.scale.set(1.5, 1.1, 1.5);
    if (mt === 18 && g.type === 'SphereGeometry') m.scale.setScalar(1.35);
  },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
