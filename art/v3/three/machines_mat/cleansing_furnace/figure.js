// Piec Oczyszczenia: kadr, kamera, wymiary i wahadło kotła ze starej sceny (roj_25_12/trap_v3_cleansing_furnace), bryła złożona na nowo
// z dużych, gładkich części (cegły, nity, klińce i ogniwa starej sceny to ok. 180 drobiazgów). Ogień, buchnięcie, dym i falę proporca,
// które pack.py malował w 2D, robią tu bryły – w tych samych klatkach. 1 j. sceny = 2 px taśmy = ok. 1 px ekranu.
import * as THREE from 'three';
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
import fs from 'node:fs';
const POZY = JSON.parse(fs.readFileSync(new URL('../../roj_25_12/trap_v3_cleansing_furnace/poses.json', import.meta.url)));
export const N = { podest: 1, plyta: 2, stopnie: 3, korpus: 4, komin: 5, obrecz: 6, luk: 7, zwornik: 8, otwor: 9, ogien: 10, wlot: 11, dzwig: 12, okucie: 13,
  lancuch: 14, kociol: 15, wsad: 16, plotno: 17, rura: 18, cyna: 19, tarcza: 20, wskazowka: 21, wegiel: 22, szczelina: 23, dym: 24, iskra: 27, przypora: 28, wlot_zar: 29 };
const FX = 16, FY = 13, Z = 12, TAU = 2 * Math.PI, HIT = 3, V = (x, y, z = 0) => new THREE.Vector3(x, y, z), V2 = (x, y) => new THREE.Vector2(x, y);
const ZAR = { idle: [1, 1.04, 1.1, 1.14, 1.1, 1.04], work: [1, 1.1, 1.28, 1.6, 1.5, 1.3, 1.12, 1.04] };
const OGIEN = { idle: [1, 1.05, 1.12, 1.16, 1.1, 1.04], work: [1, 1.12, 1.3, 1.5, 1.4, 1.25, 1.05, 1] };
const IGLA = { idle: [90, 86, 78, 60, 74, 86], work: [90, 50, 22, -35, -12, 10, 48, 78] };   // stopnie; cios = koniec skali
const siatka = (g, mt, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(g); m.userData.mt = mt; m.position.set(x, y, z); return m; };
const pudlo = (x0, x1, y0, y1, z0, z1, mt) => siatka(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), mt, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
/** bryła obrotowa o gładkim profilu [[y, r] …] */
const toczona = (x, z, prof, mt, n = 22) => siatka(new THREE.LatheGeometry(new THREE.CatmullRomCurve3(prof.map(([y, r]) => V(r, y)), false, 'centripetal').getPoints(n).map((p) => V2(Math.max(p.x, 0), p.y)), 56), mt, x, 0, z);
/** obręcz o miękkich krawędziach, od y0 do y1 */
function pas(x, z, y0, y1, r, mt, e = 1.1) {
  const p = [V2(0, y0)]; for (const s of [0, 1]) for (let i = 0; i <= 5; i++) { const a = (s + i / 5) * Math.PI / 2 - Math.PI / 2; p.push(V2(r - e + Math.cos(a) * e, (s ? y1 - e : y0 + e) + Math.sin(a) * e)); }
  p.push(V2(0, y1)); return siatka(new THREE.LatheGeometry(p, 56), mt, x, 0, z);
}
function belka(a, b, w, mt, d = w) { const A = V(...a), B = V(...b), m = siatka(new THREE.BoxGeometry(w, A.distanceTo(B), d), mt); m.position.copy(A).lerp(B, .5); m.quaternion.setFromUnitVectors(V(0, 1), B.sub(A).normalize()); return m; }
function pret(a, b, r, mt) { const A = V(...a), B = V(...b), m = siatka(new THREE.CylinderGeometry(r, r, A.distanceTo(B), 18), mt); m.position.copy(A).lerp(B, .5); m.quaternion.setFromUnitVectors(V(0, 1), B.sub(A).normalize()); return m; }
const plyta = (pts, d, mt) => siatka(new THREE.ExtrudeGeometry(new THREE.Shape(pts), { depth: d, bevelEnabled: false }), mt);
/** pełny język ognia: podstawa (x, y), pół szerokości, wysokość, odchylenie czubka */
function jezyk(x, y, w, h, s, z, mt) {
  const c = new THREE.Shape(); c.moveTo(x - w * .72, y); c.bezierCurveTo(x - w * 1.5, y + h * .32, x - w * .35, y + h * .58, x + s, y + h);
  c.bezierCurveTo(x + w * .5 + s * .3, y + h * .6, x + w * 1.5, y + h * .36, x + w * .72, y); c.quadraticCurveTo(x, y - Math.min(3, h * .12), x - w * .72, y);
  return siatka(new THREE.ExtrudeGeometry(c, { depth: 1, bevelEnabled: false, curveSegments: 14 }), mt, 0, 0, z);
}
const kula = new THREE.SphereGeometry(1, 22, 14), kropla = new THREE.SphereGeometry(1, 10, 8);

function bryla(t, i) {
  const praca = t === 'work', n = praca ? 8 : 6, f = TAU * i / n, g = new THREE.Group(), dodaj = (...m) => g.add(...m);
  // podest, trzy stopnie, słup rury
  dodaj(pudlo(-38, 48, 0, FY - 3, -20, 37, N.podest), pudlo(-40.5, 50.5, FY - 4, FY, -22, 39, N.plyta));
  for (let k = 0; k < 3; k++) dodaj(pudlo(-27 - k * 2, -9 + k * 2, 0, 9.6 - k * 3.2, 38 + k * 5, 44 + k * 5, N.stopnie));
  dodaj(pudlo(46, 58.5, 0, 9.5, -12, 12, N.podest), pudlo(44.5, 59.5, 9, 12.5, -13, 13, N.plyta));
  // korpus: walec, kopuła, szyja, komin i cztery obręcze
  dodaj(toczona(FX, 0, [[FY, 29.5], [22, 29.5], [32, 29]], N.korpus), toczona(FX, 0, [[32, 28.6], [39, 27.4], [46, 24.2], [52, 19.6], [56, 16.6]], N.korpus));
  dodaj(pas(FX, 0, 30, 34, 31, N.obrecz), pas(FX, 0, 54, 58.4, 20, N.obrecz), toczona(FX, 0, [[58, 16.6], [63, 15.6], [68, 15.2]], N.korpus), pas(FX, 0, 67, 71.6, 18.6, N.obrecz));
  dodaj(toczona(FX, 0, [[71, 12.4], [75, 10.4], [84, 9.6], [97, 9.2]], N.komin));
  // wieniec komina: otwarty pierścień, w środku czerń albo żar (praca)
  const w = []; for (let k = 0; k <= 20; k++) { const a = k / 20 * TAU; w.push(V2(10.2 + Math.cos(a) * 2.2, 99 + Math.sign(Math.sin(a)) * Math.abs(Math.sin(a)) ** .6 * 3.2)); }
  dodaj(siatka(new THREE.LatheGeometry(w, 56), N.obrecz, FX), siatka(new THREE.CylinderGeometry(9, 9, .4, 40), praca && i >= 2 && i <= 6 ? N.wlot_zar : N.wlot, FX, 99.6));
  // przypory
  for (const s of [-1, 1]) dodaj(pudlo(FX + s * 25.5 - 4.5, FX + s * 25.5 + 4.5, FY, 33, 8, 21, N.przypora), pudlo(FX + s * 25.5 - 6, FX + s * 25.5 + 6, 32, 36.5, 6.5, 22.5, N.plyta));
  // łuk paleniska: jedna gruba podkowa i zwornik
  const R = 11, R1 = 16.4, Y0 = 26, o = new THREE.Shape(); o.moveTo(-R1, FY - Y0); o.lineTo(-R1, 0); o.absarc(0, 0, R1, Math.PI, 0, true); o.lineTo(R1, FY - Y0); o.lineTo(R, FY - Y0); o.lineTo(R, 0); o.absarc(0, 0, R, 0, Math.PI, false); o.lineTo(-R, FY - Y0);
  dodaj(siatka(new THREE.ExtrudeGeometry(o, { depth: 12, bevelEnabled: true, bevelSize: .6, bevelThickness: .8, bevelSegments: 3, curveSegments: 32 }), N.luk, FX, Y0, 21));
  dodaj(plyta([V2(-3, 0), V2(3, 0), V2(4.4, 8.6), V2(-4.4, 8.6)], 15, N.zwornik)); g.children.at(-1).position.set(FX, Y0 + R - .8, 21);
  const q = new THREE.Shape(); q.moveTo(-R - .5, FY - Y0); q.lineTo(R + .5, FY - Y0); q.lineTo(R + .5, 0); q.absarc(0, 0, R + .5, 0, Math.PI); dodaj(siatka(new THREE.ExtrudeGeometry(q, { depth: 1, bevelEnabled: false, curveSegments: 32 }), N.otwor, FX, Y0, 28));
  dodaj(pudlo(FX - 15, FX + 15, FY - .4, FY + 2.8, 33, 39, N.okucie));
  // ogień w palenisku: trzy pełne języki, wysokość i przechył w pętli
  [[-6.2, 4.4, 11.5, .4], [6.4, 4.2, 10, -.4], [0, 6.4, 16.5, .2]].forEach(([x, sz, h, s], k) => dodaj(jezyk(FX + x, FY + 2.4, sz, Math.min(h * OGIEN[t][i] * (1 + .12 * (Math.sin(f + k * 2.2) - Math.sin(k * 2.2))), k < 2 ? 15 : 21), s + 1.5 * (Math.sin(f - k * 1.9) + Math.sin(k * 1.9) * .4), 30 + k * .4, N.ogien)));
  // szczeliny z żarem w kopule
  for (const a of [-.66, .66]) for (const [b, h, d, r, mt] of [[7.4, 10.4, 1.6, 25.4, N.okucie], [3.8, 6.6, 1.2, 26.3, N.szczelina]]) { const m = siatka(new THREE.BoxGeometry(b, h, d), mt, FX + Math.sin(a) * r, 43, Math.cos(a) * r); m.rotation.set(-.38, a, 0, 'YXZ'); dodaj(m); }
  // żuraw
  dodaj(belka([-49, 97, Z], [8, 73.5, Z], 5.6, N.dzwig), pudlo(-25.4, -18.6, FY, 84, Z - 3.4, Z + 3.4, N.dzwig), belka([-22, 64, Z], [-38, 91, Z], 4.2, N.dzwig, 3.6));
  dodaj(pudlo(-28, -16, FY - .4, FY + 5, Z - 6, Z + 6, N.okucie), pudlo(-27.4, -16.6, 80.5, 91, Z - 4.6, Z + 4.6, N.okucie), pudlo(-54, -45.4, 92, 101.5, Z - 4.6, Z + 4.6, N.okucie));
  // kocioł: wahadło ze starej sceny (dwa stawy), cztery grube ogniwa, dwa cięgna
  const P = POZY[`p${t[0]}${i}`].pose, p = new THREE.Group(), k = new THREE.Group(); p.position.set(-48.6, 93, Z); k.position.y = -22; k.scale.setScalar(.92);
  for (let e = 0; e < 4; e++) { const m = siatka(new THREE.TorusGeometry(2, .95, 12, 22), N.lancuch, 0, -3.2 - e * 4.6, e % 2 * .4); m.scale.set(e % 2 ? .5 : 1, 1.5, 1); p.add(m); }
  p.add(siatka(kula, N.okucie, 0, -21.6, 0)); p.children.at(-1).scale.setScalar(2.9);
  for (const s of [-1, 1]) k.add(pret([s * 1, -1, 1.5], [s * 8.4, -13.5, 2], .95, N.lancuch));
  k.add(toczona(0, 0, [[-27.5, 0], [-26.8, 4.2], [-23.6, 8], [-19, 9.6], [-14.5, 9.2]], N.kociol), pas(0, 0, -16, -12.4, 10.6, N.obrecz, 1.2));
  const zar = siatka(new THREE.SphereGeometry(8.6, 30, 10, 0, TAU, 0, Math.PI / 2), N.wsad, 0, -12.9, 0); zar.scale.y = .42; k.add(zar);
  p.add(k); p.rotation.z = P[0]; k.rotation.z = P[1]; k.rotation.x = P[2]; dodaj(p);
  // proporzec: trzy duże zęby, fala narasta ku dołowi, klatka 0 prosta
  const amp = praca ? 2.4 : 1.5, fala = (y) => { const d = -y / 34; return amp * d * (Math.sin(f - 2.6 * d) - Math.sin(-2.6 * d)); }, c = [], dol = [[5.6, -27], [3.4, -33], [1.7, -27], [-.4, -35], [-2.4, -27.5], [-4, -32], [-5.6, -26]];
  for (let y = 0; y > -26; y -= 3) c.push([5.6, y]); c.push(...dol); for (let y = -24; y <= 0; y += 3) c.push([-5.6, y]);
  const pl = plyta(c.map(([x, y]) => V2(x + fala(y), y)), .8, N.plotno); pl.position.set(-9.5, 77.5, Z + 5); dodaj(pl, pret([-17.5, 78, Z + 5.4], [-1, 78, Z + 5.4], 1.5, N.okucie));
  // rura z kołnierzami, zaworem i manometrem
  const kr = new THREE.CatmullRomCurve3([V(34, 48), V(43, 48), V(48.4, 46.8), V(51.4, 42.6), V(52, 36), V(52, 12)], false, 'centripetal');
  dodaj(siatka(new THREE.TubeGeometry(kr, 40, 3.8, 20), N.rura), pret([38.5, 48, 0], [42, 48, 0], 5.6, N.obrecz), pas(52, 0, 35.4, 39, 5.6, N.obrecz), pas(52, 0, 12, 16, 6.2, N.obrecz));
  dodaj(pret([45, 48, 0], [45, 58, 0], 1.5, N.cyna), siatka(new THREE.TorusGeometry(4.4, 1.5, 12, 28), N.obrecz, 45, 60.5, 2), pret([45, 56, 2], [45, 65, 2], 1.3, N.obrecz));
  const ob = siatka(new THREE.CylinderGeometry(6.6, 6.6, 2.4, 36), N.cyna, 51.6, 26.5, 5); ob.rotation.x = Math.PI / 2; const ta = siatka(new THREE.CylinderGeometry(4.9, 4.9, .6, 36), N.tarcza, 51.6, 26.5, 6.4); ta.rotation.x = Math.PI / 2;
  const ig = plyta([V2(-1.4, -1), V2(4.2, -.6), V2(4.2, .6), V2(-1.4, 1)], .5, N.wskazowka); ig.position.set(51.6, 26.5, 7); ig.rotation.z = IGLA[t][i] * Math.PI / 180; dodaj(ob, ta, ig);
  // hałda węgla
  [[37, 1.6, 31, 4.2], [44, 1.6, 30, 3.8], [40.5, 5.6, 28, 3.8]].forEach(([x, y, z, r], e) => { const m = siatka(new THREE.DodecahedronGeometry(r), N.wegiel, x, FY + y, z); m.rotation.set(e, e * 2, 0); dodaj(m); });
  return g;
}

/** kula w miejscu z siatki pack.py (kratka = 2 px taśmy, y w dół), przed albo za Maszyną */
function kratka(sc, cam, g, mt, x, y, rx, ry, glebia, obrot = 0) {
  const m = siatka(g, mt), q = V(x / 60 - 1, 1 - y / 60, 0).unproject(cam), n = V(0, 0, 1).applyQuaternion(cam.quaternion), d = q.sub(cam.position).dot(n);
  m.position.copy(cam.position).add(q).addScaledVector(n, -d - 200 + glebia); m.quaternion.copy(cam.quaternion); m.rotateZ(obrot); m.scale.set(rx, ry, Math.min(rx, ry)); sc.add(m);
}
function dym(sc, cam, a, szer, duzy) {          // a = 0…1 życia kłębu: z komina w prawo, tor z pack.py
  const x = 82 + 31 * a * szer, y = 6.4 + 6 * a ** 1.4, r = (3.4 + 1.8 * a ** .8) * (a > .62 ? Math.max(0, 1 - (a - .62) / .5) : 1) * duzy; if (r < .9) return;
  for (const [u, v, s] of [[0, 0, 1], [-.95, .25, .68], [1, .2, .74], [.35, -.55, .7]]) kratka(sc, cam, kula, N.dym, x + u * r, y + v * r * .8, r * s, r * s * .9, -60);
}
// buchnięcie: języki przed łukiem [x, pół szerokości, wysokość, przechył]; w HIT+1 wyższe i węższe, w HIT+2 oderwany, gasnący płomień
const BUCH = {
  2: [3, [[-3.5, 4, 11, -1], [3.5, 4, 9, 1], [0, 5, 14, .5]]],
  3: [0, [[-12.5, 5.2, 17, -4.5], [12.5, 5.2, 19, 4.5], [-6.5, 6.4, 28, -2.5], [7, 6.4, 25, 3], [0, 8, 35, 1]]],
  4: [1, [[-9.5, 4.8, 20, -2], [9.5, 4.6, 16, 3.5], [-4, 5.8, 31, 2], [4, 6.2, 38, -1.5]]],
  5: [13, [[-5, 3.6, 13, 1.5], [4.5, 3.8, 11, -1], [0, 5, 21, 2]]],
};
function efekty(t, i) {
  const [sc, cam] = globalThis.__zlap; cam.updateMatrixWorld(true);
  if (t === 'idle') { if (i) dym(sc, cam, (i - .5) / 5 * .95, .8, .9); return; }
  for (const s of [0, HIT, 6]) dym(sc, cam, ((i - s + 8) % 8 + .6) / 8, 1, 1);
  const b = BUCH[i]; if (b) b[1].forEach(([x, w, h, s], k) => sc.add(jezyk(FX + x, FY + 1 + b[0], w, h, s, 41 + k * .5, N.ogien)));
  // iskry z otworu: cztery duże, klatki 3–5, lecą szeroko na boki
  const a = i - HIT; if (a >= 0 && a < 3) for (const [vx, vy] of [[-7.6, -4.4], [7.2, -5.4], [-8.8, -1.2], [9, -1.8]]) { const u = 2.3 + a * 1.05, s = [1.5, 1.25, .9][a]; kratka(sc, cam, kropla, N.iskra, 76 + vx * u, 81 + vy * u + .95 * (a + 1) ** 2, s * 1.5, s, 90, -Math.atan2(vy + 1.9 * (a + 1), vx)); }
}
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_cleansing_furnace/scene.js', import.meta.url), {
  ...WEJSCIA.cleansing_furnace, kadr: [120, 236],
  klatka(api, t, i) {
    try { WEJSCIA.cleansing_furnace.klatka(api, t, i); } catch (e) { if (!globalThis.__zlap) throw e; }
    const [sc] = globalThis.__zlap; sc.clear(); sc.add(bryla(t, i)); efekty(t, i);
  },
  mat: (m) => m.userData.mt,
  zaokraglij: { 1.4: [N.podest, N.plyta, N.stopnie, N.przypora], .9: [N.okucie, N.dzwig], .6: [N.szczelina] },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
