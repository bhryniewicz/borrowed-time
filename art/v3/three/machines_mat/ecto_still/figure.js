// Destylator Ektoplazmy: bryła i pozy ze starej sceny (roj_25_12/trap_v3_ecto_still), uproszczona do wyglądu matowego (mat.json).
// Opary, kropla i jej rozprysk (dawniej malowane w pack.py), proporzec, podest i płomyki są bryłami dokładanymi do złapanej sceny,
// w tych samych klatkach co dawniej. Lustro płynu w kolbach i błysk kotła przy ciosie: mat_hook.py.
import { maszyna } from '../_wspolne/scena.mjs';
const THREE = await import('three');
const { PI, sin, cos, max, min, abs, hypot } = Math;
const N = { opary: 20, kropla: 21, cyna: 22, kolo: 23 }, HIT = 6;       // numery ponad materiały starej sceny (1–18)
const ZAR = { idle: [1, 1.06, 1.12, 1.16, 1.12, 1.06], work: [1.1, 1.15, 1.2, 1.28, 1.36, 1.44, 1.5, 1.25] };
let sc0;

// Tory oparów w kratkach 120×120 (oś y w dół). Kłąb q jedzie w pętli o jeden odstęp, a grubość zależy tylko od miejsca na torze – pętla jest bez skoku.
const bez = (P, t) => [0, 1].map((k) => (1 - t) ** 3 * P[0][k] + 3 * (1 - t) ** 2 * t * P[1][k] + 3 * (1 - t) * t * t * P[2][k] + t ** 3 * P[3][k]);
const OPARY = {   // z – odchył kłębów na boki, żeby brzeg był chmurą, nie wężem
  idle: [{ P: [[46, 57], [56, 42], [32, 36], [46, 12]], n: 7, z: 3.6, r: (t) => 9.2 * min(1, .72 + t * 1.5) * (1 - t) ** .5 }, { P: [[55, 58], [60, 48], [54, 44], [60, 32]], n: 4, z: 1.5, r: (t) => 6 * (1 - t) ** .5 }, { P: [[39, 58], [34, 50], [36, 46], [32, 36]], n: 4, z: 1.2, r: (t) => 6 * (1 - t) ** .5 }],
  work: [{ P: [[45, 57], [30, 24], [62, 48], [67, 31]], n: 9, z: 2, ssie: 1, r: (t) => 9.4 - 5.8 * t ** .8 }, { P: [[54, 58], [52, 54], [56, 50], [55, 46]], n: 3, z: 1, r: (t) => 6 * (1 - t) ** .5 }, { P: [[38, 57], [32, 48], [37, 38], [32, 27]], n: 5, z: 1.6, r: (t) => 6.4 * (1 - t) ** .5 }],
};
// kropla: [x, y środka, promień, wydłużenie]; rozprysk: [x, y, promień]
const KROPLA = { 2: [67, 37, 2.6, 1], 3: [67, 39, 3.6, 1.7], 4: [66.5, 45, 4.4, 2.1], 5: [63, 53, 4.4, 2.3] };
const ROZPRYSK = { 6: [[60, 55, 4.6], [60, 48.5, 2.9], [60, 42.5, 1.9], [51.5, 51, 2.5], [68.5, 51, 2.5], [46.5, 45, 1.7], [73, 45.5, 1.7]], 7: [[53, 54.5, 2], [66, 54.5, 2], [60, 56, 3], [48, 50, 1.6], [70.5, 50.5, 1.6]] };

function dodaj(t, i) {
  const [sc, cam] = globalThis.__zlap; if (sc === sc0) return; sc0 = sc; cam.updateMatrixWorld(true);
  const praca = t === 'work', ph = i / (praca ? 8 : 6);
  const nowa = (g, id, x, y, z, to = sc) => { const o = new THREE.Mesh(g); o.userData = { id, moja: true }; o.position.set(x, y, z); to.add(o); return o; };
  nowa(new THREE.BoxGeometry(115, 7, 33), 1, 0, 2.5, 2);                   // podest: jedna gładka płyta zamiast sześciu bloków
  const E = new THREE.Group(); E.position.set(0, 50.5, 0); E.quaternion.copy(cam.quaternion); sc.add(E);   // płaszczyzna ekranu
  const kula = (x, y, r, z, id, seg) => { if (r > (id === N.opary ? 1.6 : .7)) nowa(new THREE.SphereGeometry(r, seg, 14), id, x - 60, 60 - y, z, E).scale.z = .55; };
  let nr = 0;
  for (const s of OPARY[t]) for (let q = 0; q < s.n; q++) { const u = (q + ph) / s.n, [x, y] = bez(s.P, u), bok = s.z * sin(u * s.n * 2.4) * (1 - u); kula(x + bok, y, max(0, s.r(u)) * (s.ssie ? 1 : min(1, (1 - u) * s.n * .9)), 1 - 5 * u, N.opary, 20 + nr++); }
  if (praca && KROPLA[i]) { const [x, y, r, d] = KROPLA[i]; nowa(new THREE.SphereGeometry(r, 26, 18), N.kropla, x - 60, 60 - y, 12, E);   // kula i stożek styczny do niej = kropla
    if (d > 1) { const h = r * d, sa = r / h, ca = (1 - sa * sa) ** .5; nowa(new THREE.ConeGeometry(r * ca, h - r * sa, 26, 1, true), N.kropla, x - 60, 60 - y + (h + r * sa) / 2, 12, E); } }
  if (praca && ROZPRYSK[i]) ROZPRYSK[i].forEach(([x, y, r], k) => kula(x, y, r, 12, N.kropla, 70 + k));
  // płomyki pod kotłem
  for (const [k, x, h] of [[0, -19, 5], [1, -12, 7.5], [2, -5, 5.5]]) { const H = h * (1 + .22 * sin(2 * PI * ph + k * 2.1)) * (praca ? 1.25 : 1); nowa(new THREE.ConeGeometry(3.4, H, 16 + k), 14, x + .7 * sin(2 * PI * ph + k), 11 + H / 2, 17); }
  // proporzec: prosty płat z dwoma ogonami, fala rośnie ku dołowi
  const f = new THREE.Shape(), w = 5.2, H = 34, n = 8; f.moveTo(-w, 0); f.lineTo(w, .6); for (let q = 1; q <= n; q++) f.lineTo(w, -H * q / n); f.lineTo(0, -H + 6); for (let q = n; q > 0; q--) f.lineTo(-w, -H * q / n);
  const bg = new THREE.ExtrudeGeometry(f, { depth: .8, bevelEnabled: false }), B = bg.attributes.position, amp = praca ? 1.7 : 1.3;
  for (let q = 0; q < B.count; q++) { const u = max(0, (-B.getY(q) - 3) / (H - 3)); B.setX(q, B.getX(q) + amp * u * (sin(2 * PI * ph - u * 1.6) - sin(-u * 1.6))); }
  nowa(bg, 12, 50.8, 89.4, 0);
}

const rola = (m) => {
  const id = m.userData.id, p = m.position, g = m.geometry, R = g.parameters || {};
  if (m.userData.moja) return id;
  if (id === 1 || id === 2 || id === 15 || id === 16 || id === 12) return 0;   // stare bloki, krzyż i proporzec – zastąpione
  if (id === 4 && g.type === 'SphereGeometry' && R.radius < 2) return 0;       // nity
  if (id === 11 && R.width === 1) return 0;                                    // kreski zegara
  if (process.env.ECTO_KOLBA && p.x > 0) { if (id === 9) return 0; if (id === 7) return 8; }   // kolba.py: ciecz i bąble dużej kolby maluje wtedy mat_hook.py
  if (id === 9) return R.radius < 1.15 ? 0 : 9;
  if (id === 6 && hypot(p.x - 14.5, p.y - 31) < 1) return N.cyna;              // obręcz zegara
  if (id === 6 && (g.type === 'TorusGeometry' || g.type === 'TubeGeometry')) return N.kolo;   // koło zaworu: barwne, bo na tle szarej rury szprychy ginęły
  if (p.x === 20 && p.y === 100) return 0;                                     // kołnierz i piasta za kołem
  if (id === 4 && hypot(p.x - 14.5, p.y - 31) < 1) return 3;
  return id;
};
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_ecto_still/scene.js', import.meta.url), {
  kadr: [120, 236],
  klatka: (a, t, i) => { try { window.api.render(t === 'work', i, t === 'work' ? 8 : 6); } catch (e) { if (!globalThis.__zlap) throw e; } dodaj(t, i); },
  mat: rola,
  zaokraglij: { 1.6: [1], 1.2: [3] },
  // drobnica w skali gry (1 j. sceny = 1 px ekranu)
  zmien: (m, mt, t) => {
    if (m.userData.moja) return; const p = m.position, R = m.geometry.parameters || {}, T = m.geometry.type;
    if (R.radiusTop === 1.15) { const L = p.x < 0, cx = L ? -45 : 33, r = L ? 6.2 : 9.4; if (p.z < (L ? 2 : 0)) return false; p.x = cx + Math.sign(p.x - cx) * (r + 1.6); p.z = L ? 2 : 0; m.scale.set(1.6, 1, 1.6); }   // dwa grubsze pręty po bokach kolby
    if (mt === N.kolo) { const s = 1.65; m.scale.setScalar(s); if (T === 'TubeGeometry') p.set(20 * (1 - s), 100 * (1 - s), 8 * (1 - s)); }
    if (mt === 11) m.scale.set(1.25, 1.5, 1);
    if (mt === 9) { const s = max(1.2, 2 / R.radius), lustro = p.x > 0 ? (t === 'work' ? 51 : 46) : t === 'work' ? 40 : 37; m.scale.setScalar(s); p.y = min(p.y, lustro - R.radius * s - 1.6); }
    if (mt === 14) m.scale.setScalar(1.45);
    if (mt === 6 && R.height < 4) m.scale.y = max(1, 3 / R.height);                 // kołnierze szersze
  },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
