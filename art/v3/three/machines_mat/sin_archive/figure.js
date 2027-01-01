// Archiwum Grzechów: kadr i pozy (frames.json) ze starej sceny roj_25_12/trap_v3_sin_archive, bryły złożone od nowa z mniejszej liczby dużych części.
// Zamiast 9 szufladek – 4, zamiast 24 kart w kartotece – 6, zamiast 16 kart na kole – 12 (obrót 90° na cykl = 3 karty, więc pętla się domyka).
// Wymiary i osie obrotu te same (1 j. sceny = ok. 1,74 px taśmy). Smuga, błysk i iskry z dawnego pack.py to bryły w tych samych klatkach.
import fs from 'node:fs';
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const THREE = await import('three');
const KL = JSON.parse(fs.readFileSync(new URL('../../roj_25_12/trap_v3_sin_archive/frames.json', import.meta.url)));
const poza = (t, i) => ({ ...KL.base, ...(KL[t] || KL.idle)[i] });
const M = { kamien: 1, korpus: 2, rama: 3, gzyms: 4, szuflada: 5, cyna: 6, karteczka: 7, karta: 8, koscana: 9, zakladka: 10, wneka: 11, ksiegaR: 12, ksiegaB: 13, tarcza: 14, znak: 15, szklo: 16,
  plotno: 17, kartaKola: 18, kartaNowa: 19, ostrze: 20, tarczaKola: 21, pierscien: 22, zebatka: 23, zebatka2: 24, korba: 25, raczka: 26, zsuwnia: 27, piec: 28, zar: 29, lot: 30, lotZnak: 31, smuga: 32, blysk: 33, iskraS: 34, iskraZ: 35, stojak: 36, grzbiet: 37 };
const RAD = Math.PI / 180, PI = Math.PI;

function kolo(r, zeby, d, otwory, ro, rr) {
  const s = new THREE.Shape(), h = r * .24;
  for (let i = 0; i < zeby; i++) for (const [t, q] of [[0, r - h], [.14, r], [.5, r], [.64, r - h]]) { const a = (i + t) / zeby * 2 * PI; s[i || t ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
  for (let i = 0; i < otwory; i++) { const a = (i + .5) / otwory * 2 * PI, p = new THREE.Path(); p.absarc(Math.cos(a) * rr, Math.sin(a) * rr, ro, 0, 2 * PI, true); s.holes.push(p); }
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 14 }).translate(0, 0, -d / 2);
}
/** proporzec: fala jak w pack.py (wiersze przesunięte tym mocniej, im niżej), ale ciągła */
function proporzec(t, i) {
  const s = new THREE.Shape(), n = t === 'work' ? 8 : 6, amp = (KL.cloth_amp[t] || 1.6) * 1.15, w = 2 * PI * i / n, L = 33;
  const f = (x, y) => { const d = -y / L; return [x + amp * d * (Math.sin(w - 2.2 * d) + Math.sin(2.2 * d)), y]; };
  s.moveTo(...f(-5.6, 0)); s.lineTo(...f(5.6, 0));
  for (let k = 1; k <= 12; k++) s.lineTo(...f(5.6, -L * k / 12)); s.lineTo(...f(0, -25)); for (let k = 12; k >= 0; k--) s.lineTo(...f(-5.6, -L * k / 12));
  return new THREE.ExtrudeGeometry(s, { depth: 1.2, bevelEnabled: false });
}
function bryla(p, tasma, nr) {
  const root = new THREE.Group();
  const add = (g, m, x = 0, y = 0, z = 0, k = root) => { const o = new THREE.Mesh(g); o.userData.id = m; o.position.set(x, y, z); k.add(o); return o; };
  const box = (x, y, z, w, h, d, m, k) => add(new THREE.BoxGeometry(w, h, d), m, x, y, z, k), cyl = (x, y, z, r0, r1, h, m, k, n = 32) => add(new THREE.CylinderGeometry(r1, r0, h, n), m, x, y, z, k);
  const wal = (x, y, z, r, d, m, k) => add(new THREE.CylinderGeometry(r, r, d, 36).rotateX(PI / 2), m, x, y, z, k);
  const grp = (x, y, z, k = root) => { const g = new THREE.Group(); g.position.set(x, y, z); k.add(g); return g; };
  const X = -13, F = 14;
  // cokół: dwa stopnie z dużych ciosów
  for (let i = 0; i < 4; i++) box(-41.2 + i * 27.4, 3, 0, 27, 6.4, 48, M.kamien);
  box(0, 8.6, -2, 94, 5.4, 38, M.kamien);
  // szafa
  box(X, 50, 0, 52, 78, 26, M.korpus);
  for (const s of [-1, 1]) { box(X + s * 26.4, 51, 10.5, 7, 80, 9, M.rama); box(X + s * 26.4, 14.6, 11.5, 9.6, 6.6, 11, M.gzyms); box(X + s * 27, 97.6, 9, 4.6, 9, 4.6, M.gzyms); cyl(X + s * 27, 104.6, 9, 3.3, .3, 6.6, M.gzyms, root, 20); }
  box(X, 91, 0, 65, 7, 37, M.rama);
  // cztery duże szuflady
  [[-1, 0, 0], [1, 0, 2.6], [-1, 1, 2.2], [1, 1, 0]].forEach(([s, r, o]) => {
    const x = X + s * 11.5, y = 22.4 + r * 16.6; box(x, y, F + o / 2, 21.6, 15.2, 4 + o, M.szuflada);
    box(x, y + 2.6, F + o + 2.2, 12.5, 6, 1.2, M.karteczka); box(x, y - 3.9, F + o + 3, 6, 3, 3, M.cyna);
  });
  // wnęka z księgami
  box(X, 75.5, F - .8, 46, 24, 1, M.wneka); box(X, 63, F + 1, 48, 3, 8, M.rama);
  let bx = X - 22.4;
  for (const [w, h, m] of [[8.4, 20, M.ksiegaR], [7.6, 16.5, M.ksiegaB], [6.4, 19, M.koscana], [8, 17.5, M.ksiegaB]]) { box(bx + w / 2, 64.2 + h / 2, F + 1.5, w - .3, h, 6, m); if (m !== M.koscana) box(bx + w / 2, 64.2 + h * .78, F + 1.9, w, 2.4, 6, M.grzbiet); bx += w; }
  box(bx + 5.6, 73, F + 1.5, 8, 18.5, 6, M.ksiegaR).rotation.z = .2;
  // kartoteka na całą szerokość: dwa rzędy po trzy karty, rozchodzą się, gdy szuflada wyjeżdża
  const e = p.e, dr = grp(X, 55, F + e);
  box(0, 0, 0, 47, 12.4, 3.6, M.szuflada, dr); box(0, 0, -e / 2 - 1, 46, 10, e + 1, M.korpus, dr); box(0, 6, .2, 48.6, 3, 4.6, M.gzyms, dr);
  box(0, .2, 2.4, 17, 6, 1.2, M.karteczka, dr); box(0, -4.6, 3.2, 10, 2.6, 3, M.cyna, dr);
  for (let r = 0; r < 2; r++) for (let s = -1; s <= 1; s++) {
    const up = [[1, 2.6, .4], [4.2, 5.8, 7]][r][s + 1] + ((r ? s === 0 : s === 1) ? p.bob * .9 : 0), x = s * 14.4, z = -4.6 - r * (e - 6) * .62;
    box(x, 2.4 + up, z, 13.6, 12, 2.2, (r + s) % 2 ? M.koscana : M.karta, dr).rotation.x = -.12;
    if (r ? s !== 0 : s === -1) box(x + (r ? -3 * s : 2.6), 9.4 + up, z - .9, 5.4, 4, 2.4, M.zakladka, dr);
  }
  // szczyt: naczółek, pieczęć, lampa
  const gs = new THREE.Shape(); [[-21, 0], [21, 0], [12, 6], [8.6, 14], [-8.6, 14], [-12, 6]].forEach(([x, y], i) => gs[i ? 'lineTo' : 'moveTo'](x, y));
  add(new THREE.ExtrudeGeometry(gs, { depth: 9, bevelEnabled: false }), M.rama, X, 94.4, 4);
  wal(X, 101.4, 13.4, 8.6, 2.6, M.tarcza); add(new THREE.TorusGeometry(6.1, .8, 10, 36), M.znak, X, 101.4, 15.2); box(X, 101.4, 15.2, 1.6, 11, 1, M.znak); box(X, 101.4, 15.2, 11, 1.6, 1, M.znak);
  cyl(X, 109.6, 6, 10, 9.4, 3.6, M.gzyms); cyl(X, 117, 6, 7.2, 7.2, 12.6, M.szklo); cyl(X, 125.2, 6, 10.4, 3, 5.4, M.gzyms); cyl(X, 128.8, 6, 2.2, .6, 4.6, M.gzyms);
  // ramię z proporcem
  box(-52, 83, 4, 28, 4, 4, M.rama); box(-65.2, 83, 4, 4.4, 6.4, 6, M.gzyms); add(proporzec(tasma, nr), M.plotno, -56.4, 81.4, 6.4);
  // sorter: stojak i koło kart (oś do widza)
  const cx = 38, cy = 65, ph = p.wh * RAD;
  for (const z of [-6, 13]) for (const s of [-1, 1]) box(cx + s * 8, 33, z, 6, 44, 5, M.stojak).rotation.z = s * .28;
  box(cx, 13.6, 5, 35, 6, 31, M.rama);
  const dm = grp(cx, cy, 5); dm.rotation.z = ph; wal(0, 0, 0, 9.4, 15, M.tarczaKola, dm);
  for (let i = 0; i < 12; i++) {
    const nowa = i === 1; if (nowa && p.slot === null) continue;             // karta, która poleciała do szafy
    const w = grp(0, 0, 0, dm), dx = nowa ? Math.max(p.slot || 0, -7) : 0; w.rotation.z = (i * 30 + 15) * RAD;
    box(14.6 + dx, 0, 0, 12.6, 5.6, 12, nowa ? M.kartaNowa : M.kartaKola, w); if (i % 3 === 0) box(20.4, 0, .4, 3.6, 6, 12.2, M.ostrze, w);
  }
  add(new THREE.TorusGeometry(10.4, 2, 14, 44), M.pierscien, 0, 0, 8.4, dm);
  for (let i = 0; i < 2; i++) box(0, 0, 8.6, 20, 3.4, 2.4, M.rama, dm).rotation.z = i * PI / 2; wal(0, 0, 10.4, 4.6, 5, M.pierscien, dm);
  // przekładnia i korba
  const g1 = grp(cx - 3, 37, 19); g1.rotation.z = p.g * RAD; add(kolo(13, 8, 4, 4, 1.9, 6.2), M.zebatka, 0, 0, 0, g1); wal(0, 0, 3, 3.3, 3, M.korba, g1);
  const g2 = grp(cx + 14.6, 28.4, 19); g2.rotation.z = -p.g * 1.5 * RAD + .3; add(kolo(8, 8, 4, 0), M.zebatka2, 0, 0, 0, g2);
  const ck = grp(cx + 14.6, 28.4, 23.4); ck.rotation.z = p.ck; box(0, 7, 0, 4.4, 18, 3.2, M.korba, ck); wal(0, 14.6, 4.6, 3, 9, M.raczka, ck); wal(0, 0, 1, 3.6, 3.6, M.korba, ck);
  // zsuwnia i palenisko
  box(17, 75.6, 9, 16, 4.6, 14, M.zsuwnia).rotation.z = .42;
  box(cx - 12, 21.4, 22, 13.6, 13, 8, M.piec); box(cx - 12, 28.4, 22, 15.4, 3, 9.6, M.gzyms); box(cx - 12, 21, 26.2, 8, 7, 1, M.zar);
  // karta grzechu w locie i jej smuga
  if (p.card) {
    const [x, y, z, a, b] = p.card, fl = grp(x, y, z); fl.rotation.set(-.15, b, a);
    box(0, 0, 0, 17, 13, 1.8, M.lot, fl); box(0, 2, 1, 9.4, 2.8, 1.4, M.lotZnak, fl); box(0, -.4, 1, 2.8, 8.6, 1.4, M.lotZnak, fl);
    const od = { 3: [45, 82, 14], 4: [27, 103, 26] }[nr];
    if (od) { const A = new THREE.Vector3(...od), B = new THREE.Vector3(x, y, z - 8), d = B.clone().sub(A), q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.clone().negate().normalize());
      for (const [o, k] of [[3, 1], [-3.4, .74]]) { const m = add(new THREE.ConeGeometry(3.4, 1, 18).translate(0, .5, 0), M.smuga, B.x + o * .6, B.y + o, B.z); m.quaternion.copy(q); m.scale.y = d.length() * k; } }
  }
  // iskry przekładni (klatki 2–4), błysk w szufladzie (5, 6) i iskry po uderzeniu (5, 6, 7)
  if (tasma === 'work' && nr >= 2 && nr <= 4) for (const [x, y, vx, vy] of [[46, 30, 4, 4], [48, 36, 6, 1], [44, 25, 2, -3], [41, 23, -3, -4]]) { const k = nr - 2; add(new THREE.SphereGeometry([1.1, 1.6, 1.1][k], 12, 9), M.iskraZ, x + vx * (k + .5), y + vy * (k + .5) - k * .5, 27); }
  if (p.flash) for (const [x, h, r, ob] of [[-20, 9, 3.4, .9], [-15, 17, 4.4, .42], [-7, 22, 5, .14], [3, 24, 5.2, -.06], [12, 18, 4.6, -.38], [20, 10, 3.6, -.85]]) { const k = .35 + .65 * p.flash, m = add(new THREE.ConeGeometry(r, h * k * 1.25, 18).translate(0, h * k * .625, 0), M.blysk, X + x, 60.5, 26); m.rotation.z = ob; }
  if (tasma === 'work' && nr >= 5) for (const [x, vx, vy] of [[-18, -8, 10], [-10, -4, 17], [6, 3.5, 18], [17, 8, 11]]) { const u = nr - 4, s = [1.5, 1.35, .95][nr - 5], m = add(new THREE.SphereGeometry(1, 12, 9), M.iskraS, X + x + vx * u, 68 + vy * u - 3.5 * u * u, 40); m.scale.set(s * 1.4, s, s); m.rotation.z = Math.atan2(vy - 7 * u, vx); }
  return root;
}
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_sin_archive/scene.js', import.meta.url), {
  kadr: [120, 236], mat: (m) => m.userData.id,
  klatka: (a, t, i) => { try { WEJSCIA.sin_archive.klatka(a, t, i); } catch (e) { if (!globalThis.__zlap) throw e; } const sc = globalThis.__zlap[0]; sc.clear(); sc.add(bryla(poza(t, i), t, i)); },
  zaokraglij: { 1.6: [M.kamien, M.gzyms, M.rama, M.piec, M.stojak], 1.3: [M.szuflada, M.ksiegaR, M.ksiegaB, M.cyna, M.zsuwnia, M.korba, M.kartaKola, M.kartaNowa, M.ostrze], 1: [M.karta, M.koscana, M.zakladka, M.grzbiet, M.karteczka], .8: [M.lot] },
  zar: (t, i) => { const p = poza(t, i); return { zar: 1 + .6 * p.lamp + .2 * p.ember, faza: i / (t === 'work' ? 8 : 6) }; },
});
