// Kompresor Mgły: bryła i pozy ze starej sceny (roj_25_12/trap_v3_mist_compressor), uproszczona do wyglądu matowego (mat.json).
// Stara scena numeruje części; tu materiał bierze się z ich nazw (`NAZWY`), a drobnica wypada w `UKRYJ`.
// Mgła, syk zaworu, wskazówka i falujący proporzec (dawniej malowane w pack.py) są bryłami dokładanymi do złapanej sceny,
// w tych samych klatkach. Poziom mgły w kolbie: mat_hook.py (te same liczby co FRAMES w pack.py).
import { maszyna } from '../_wspolne/scena.mjs';
const THREE = await import('three');
export const NAZWY = ['', 'stone', 'void', 'iron', 'plate', 'ember', 'boiler', 'tin', 'pipe', 'glass', 'bezel', 'dial', 'funnel', 'throat', 'rim', 'blade', 'banner', 'mgla', 'wskazowka', 'pole', 'syk'];
const M = (n) => NAZWY.indexOf(n), { PI, sin, cos, max, min, hypot } = Math;
//             wskazówka [°], żar
const POZY = { idle: [[-65, 0], [-65, .5], [-57, .9], [-50, 1], [-57, .6], [-65, .2]], work: [[-62, 0], [-40, .1], [-14, .3], [14, .5], [44, .8], [86, 1.3], [40, .8], [-20, .3]] };
const HIT = 5, TORY = [[45, 14, 15, 9, 9, 14], [13, 22, 6, 32, 8, 10], [13, 63, 4, 50, 7, 11]];   // start x, y · zgięcie x, y · grubość · liczba kłębów
let api, sc0;
const los = (n) => { const v = sin(n * 127.1) * 43758.5453; return v - Math.floor(v); };

/** Kłęby zasysane do gardzieli: [x, y, promień, w głąb] w kratkach 120×120, początek w środku leja */
function klab(mx, my, ph) {
  const o = []; TORY.forEach(([ax, ay, cx, cy, w, k], n) => { for (let q = 0; q < k; q++) {
    const t = (q / k + ph) % 1, s = t ** 1.45, pas = .5 + .5 * cos(2 * PI * (2 * q / k + n * .37)), a = los(n * 40 + q);
    const r = w * (1 - .6 * s) * (.8 + .3 * a) * min(1, .45 + t * 4) * (.5 + .5 * pas), j = (1 - s) * 2;
    o.push([max(r + 4, (1 - s) ** 2 * ax + 2 * s * (1 - s) * cx + s * s * mx + (a - .5) * j), max(r + 4, (1 - s) ** 2 * ay + 2 * s * (1 - s) * cy + s * s * my), r, 16 - 26 * s ** 2]);
  } }); return o;
}
function syk(k) { const o = []; for (const a of [-1, 1]) for (let m = 0; m < 3; m++) o.push([100 + a * (6 + k * 1.1 + m * 2.5), 15 - m * (1 + k * .4) - k * .9, [2.9, 3.4, 2.5][k] * (.85 + m * .15), 12]); return o; }

function efekty(t, i) {
  const [sc, cam] = globalThis.__zlap; if (sc === sc0) return; sc0 = sc; cam.updateMatrixWorld(true); sc.updateMatrixWorld(true);
  const praca = t === 'work', ph = i / (praca ? 8 : 6), P = api.data().parts, wg = {};
  sc.traverse((m) => { if (m.isMesh) (wg[P[m.userData.id]] ||= []).push(m); });
  const nowa = (g, n, to) => { const o = new THREE.Mesh(g); o.userData = { nazwa: n }; to.add(o); return o; };
  // podest: dwie gładkie płyty zamiast dziewięciu kamieni
  nowa(new THREE.BoxGeometry(103, 5.6, 47), 'stone', sc).position.set(65, 2.6, 2); nowa(new THREE.BoxGeometry(95, 4.4, 41), 'stone', sc).position.set(65, 7, 2);
  // wskazówka i czerwone pole manometru
  const g = wg.dial[0].parent, ig = new THREE.BoxGeometry(1.5, 7.2, .6); ig.translate(0, 2.5, 0); const ws = nowa(ig, 'wskazowka', g); ws.position.z = 3.4; ws.rotation.z = -POZY[t][i][0] * PI / 180;
  nowa(new THREE.RingGeometry(4.4, 7, 14, 1, -40 * PI / 180, 75 * PI / 180), 'pole', g).position.z = 2.7;
  // proporzec: prosty płat z dwoma ogonami, fala rośnie ku dołowi
  const f = new THREE.Shape(), w = 5.4, H = 23, n = 8; f.moveTo(-w, 0); f.lineTo(w, 0); for (let q = 1; q <= n; q++) f.lineTo(w, -H * q / n); f.lineTo(0, -H + 5); for (let q = n; q > 0; q--) f.lineTo(-w, -H * q / n);
  const bg = new THREE.ExtrudeGeometry(f, { depth: .8, bevelEnabled: false }), B = bg.attributes.position, amp = praca ? 1.9 : 1.4;
  for (let q = 0; q < B.count; q++) { const u = max(0, (-B.getY(q) - 3) / (H - 3)); B.setX(q, B.getX(q) + amp * u * (sin(2 * PI * ph - u * 2.2) - sin(-u * 2.2))); }
  const ban = nowa(bg, 'banner', sc); ban.position.copy(wg.banner[0].position); wg.banner[0].userData.nazwa = '-';
  // mgła: płaszczyzna ekranu w środku gardzieli
  const srodek = wg.funnel[0].parent.getWorldPosition(new THREE.Vector3()), e = srodek.clone().project(cam), mx = (e.x + 1) * 60, my = (1 - e.y) * 60;
  const G = new THREE.Group(); G.position.copy(srodek); G.quaternion.copy(cam.quaternion); sc.add(G);
  const kule = (l, nazwa) => l.forEach(([x, y, r, z], q) => { if (r < .7) return; const o = nowa(new THREE.SphereGeometry(1, 20 + q, 14), nazwa, G); o.position.set(x - mx, my - y, z); o.scale.set(r, r, r * .6); });
  if (praca) kule(klab(mx, my, ph), 'mgla'); if (praca && i >= HIT) kule(syk(i - HIT), 'syk');
}
// numery części starej sceny, które wypadają: kamienie, słupki, śruby, pręty i pierścień kolby, co druga łopata, drobne kołnierze
const UKRYJ = new Set(), nazwa = (m) => m.userData.nazwa || api.data().parts[m.userData.id];
function ukryj() { const P = api.data().parts; P.forEach((n, q) => { if (['stone', 'rivet'].includes(n)) UKRYJ.add(q); });
  const k = (n) => P.flatMap((v, q) => (v === n ? [q] : [])), L = k('blade'); [1, 3, 5].forEach((q) => UKRYJ.add(L[q])); return k; }
let K;
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_mist_compressor/scene.js', import.meta.url), {
  kadr: [120, 236],
  klatka: (a, t, i) => { api ||= a.make(); try { api.render(+(t === 'work'), t === 'idle' ? .1 + i * PI / 9 : .55 + i * PI / 4, true); } catch (e) { if (!globalThis.__zlap) throw e; } K ||= ukryj(); efekty(t, i); },
  mat: (m) => (m.userData.nazwa ? M(m.userData.nazwa) : UKRYJ.has(m.userData.id) ? 0 : M(nazwa(m))) * 1 || 0,
  zaokraglij: { 1.8: [M('stone')], 1.2: [M('plate'), M('iron')] },
  zmien: (m) => POPRAWKI(m),
  zar: (t, i) => ({ zar: 1 + (POZY[t]?.[i]?.[1] || 0) * .3 + (t === 'work' ? .12 : 0), faza: i / (t === 'work' ? 8 : 6) }),
});
function POPRAWKI(m) { const n = nazwa(m); if (n === '-') return false; const p = m.position, near = (x, y) => hypot(p.x - x, p.y - y) < 1.2, usun = (...l) => l.some(([x, y]) => near(x, y));
  if (n === 'blade') m.scale.set(1.12, 1.7, 2);
  if (n === 'iron' && m.geometry.type === 'BoxGeometry') { if (usun([41, 16.5], [90, 16.5], [53, 16], [63, 16])) return false; if (near(58, 16)) m.scale.x = 1.5; if (near(21, 16.5) || near(111, 16.5)) m.scale.x = 1.5; if (near(75, 16.5)) { p.x = 86; m.scale.x = 1.4; } }
  if (n === 'iron' && m.geometry.type === 'CylinderGeometry') { if (usun([88.6, 54], [111.4, 54], [100, 53.9])) return false; if (near(29, 49)) m.scale.set(1.35, 1, 1.35); if (near(100, 110)) m.scale.set(1.8, 1.1, 1.8); if (near(100, 103.5)) m.scale.set(1.2, 1, 1.2); }
  if (n === 'tin' && usun([100, 106], [115, 45.2], [0, -24])) return false;
  if (n === 'pipe' && m.geometry.boundingBox === null) { m.geometry.computeBoundingBox(); } if (n === 'pipe' && m.geometry.boundingBox.min.y < 20) p.x = -2;
  if (n === 'rim') m.scale.set(1, 1, 1.5); }
