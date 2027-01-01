// Sala „zdesakralizowana kaplica-krypta” – piętro 5 (sala `chapel`: drzwi u góry nw i ne, klapa s2 w posadzce na dole stawia gra).
import * as K from './kit.js';
import * as C from './kit_kaplica.js';
const { V, at, rect } = K;

export function build() {
  K.setSeed(57);
  const NW = at(152, 263), NE = at(1250, 263), X0 = 702;
  // --- ściana: ołtarzowa wnęka i dwie zamurowane nisze (otwory przed murem)
  const holes = [C.ogive(X0, 0, 84, 138, { t: 24, n: 6 })];
  C.brickIn(X0, 0, 84, 138, -24, { gaps: [[676, 96, 20, 22]] });
  for (const [x, gaps] of [[496, [[510, 74, 22, 19]]], [908, [[890, 46, 17, 12]]]]) { holes.push(C.ogive(x, 18, 92, 94, { t: 20 })); C.brickIn(x, 18, 92, 94, -16, { gaps }); }
  C.skull(509, 69, -30, 11, { turn: -0.25 });
  K.ashlar(-60, 1640, 0, 330, { h: 40, w: [60, 112], holes });
  for (const x of [396, 594, 810, 1010, 1372, 1540]) C.cluster(x);
  for (const [a, b] of [[246, 350], [442, 548], [856, 964], [1056, 1126], [1418, 1494]]) for (let x = a; x < b - 4;) { const w = Math.min(K.rnd(50, 90), b - x); K.face(K.chip(rect(x + 1.5, 0, x + w - 1.5, 18), 4, 0.15), -10, 24 + K.rnd(-1, 2), 'ciosy', 4); x += w; }
  // gzyms
  for (let x = -60; x < 1640;) { const w = K.rnd(80, 130); K.face(K.chip(rect(x + 1, 184, x + w - 1, 197), 3, 0.1), -10, 20 + K.rnd(-1, 1), 'ciosy', 4); x += w; }

  // --- obudowy drzwi
  K.porch(NW); K.porch(NE);

  // --- ołtarz z godłem, zgaszone świeczniki, ogarki
  C.altar(X0);
  for (const [dx, h, r] of [[-66, 15, 5], [-54, 9, 6], [52, 18, 5], [64, 8, 5.5], [40, 6, 5]]) C.candle(X0 + dx, 73, 40 + K.rnd(-8, 8), h, r);
  C.candelabrum(584, 70, 92); C.candelabrum(820, 70, 92);
  for (const x of [470, 482, 528, 884, 922, 936]) C.candle(x, 18, 10, K.rnd(7, 17), 4.5);
  for (const [X, Y] of [[300, 196], [312, 203], [1066, 200], [1080, 194], [1092, 202]]) { const p = at(X, Y); C.candle(p.x, 0, p.z, K.rnd(6, 18), 5.5); }

  // --- szyld, lampy firmy (jedyne światło), łańcuchy, epitafia
  K.plate(306, 46, 100, 28);
  K.lamp(322, 120, 40, { r: 430, k: 0.8 });
  K.lamp(1076, 118, 40, { r: 420, k: 0.76 });
  C.epitaph(1092, 56, 40, 54);
  K.chain(274, 116, 300, 26, { r: 5.5, end: 'obrecz' }); K.chain(1046, 74, 300, 30, { r: 6, end: 'obrecz' }); K.chain(1120, 112, 300, 26, { r: 5.5 });
  for (const [x, y] of [[452, 104], [552, 120], [862, 112], [956, 98]]) K.chain(x, y, 300, 30, { r: 5.5, end: x > 900 || x < 460 ? 'obrecz' : 'hak' });
  K.light(V(X0, 120, 120), 330, 0.42, '#a8563c');

  // --- posadzka: rząd przy ścianie, mozaika przed ołtarzem, dalej rzędy zwykłe i nagrobne na przemian
  C.bed();
  const m0 = 90, m1 = 224, mw = 178;
  C.course(-60, 1640, 14, m0 - 4);
  C.course(-60, X0 - mw - 12, m0 - 4, m1 + 4, [140, 200]); C.course(X0 + mw + 12, 1640, m0 - 4, m1 + 4, [140, 200]);
  K.flat(rect(X0 - mw - 9, m0 - 1, X0 + mw + 9, m1 + 1), -14, -2, 'ciosy', 3, { v: 0 });
  C.mosaic(X0 - mw, m0 + 3, X0 + mw, m1 - 3, C.emblem(mw, (m1 - m0) / 2 - 3), { s: 5.2, gap: 0.9 });
  // płyty nagrobne długie i wąskie (ok. 2:3 na ekranie) i rzadkie – kwadratowe wyglądały jak wolne miejsca na Maszyny
  let z = m1 + 4; const W = 112;
  for (const g of [0, { 104: 'krzyz', 1168: 'miecz' }, 0, { 392: 'czaszka', 846: 'klepsydra' }, 0, { 70: 'miecz', 560: 'krzyz' }]) {
    const d = g ? 296 : 116 + K.rnd(-6, 8); let x = -60; const a = z + d * K.rnd(0.3, 0.36), b = z + d * K.rnd(0.64, 0.7);
    for (const [k, kind] of [...Object.entries(g || {}), [1640, '']]) {
      const c = Number(k); for (const [p, q] of g ? [[z, a], [a, b], [b, z + d]] : [[z, z + d]]) C.course(x, c, p, q);
      if (kind) C.grave(c + W / 2, z + d / 2, W - 7, d - 7, kind);
      x = c + W;
    }
    z += d;
  }
  C.course(-60, 1640, z, z + 130);

  // --- brzegi: lewy murek z ossuarium, gruz, kości, ogarki; prawy dół – zakuta płyta
  for (let Y = 300; Y < 1070;) { const p = at(8, Y), l = K.rnd(60, 110), q = at(8, Y + l * 0.62); K.box(p.x - 60, 0, p.z, p.x + 26, 26 + K.rnd(-2, 3), q.z - 3, 'mur', 5); Y += l * 0.62; }
  for (const [Y, t] of [[352, 0.5], [392, 0.9], [640, 0.6], [905, 0.7]]) { const p = at(17, Y); C.skull(p.x + 2, 38, p.z + 4, 11, { turn: t }); }
  for (const Y of [420, 600, 672, 934]) { const p = at(20, Y); C.candle(p.x, 27, p.z, K.rnd(7, 16), 5); }
  for (const [X, Y, n] of [[262, 200, 5], [60, 296, 5], [1364, 300, 6], [1384, 700, 6], [1390, 1040, 5], [250, 1066, 6], [560, 1070, 5], [1150, 210, 3]]) {
    const p = at(X, Y); for (let i = 0; i < n; i++) K.lump(p.x + K.rnd(-26, 26), 2, p.z + K.rnd(-16, 16), K.rnd(3, 8.5), 'ciosy');
  }
  // zakuta płyta: ramka, uchwyty, łańcuch na krzyż
  const D = at(1284, 1018), a = 84, b = 52, id = K.group();
  K.flat(K.chip(rect(D.x - a - 13, D.z - b - 13, D.x + a + 13, D.z + b + 13), 5, 0.1), -6, 5, 'ciosy', 4, { v: 0.2 });
  K.flat(K.chip(rect(D.x - a, D.z - b, D.x + a, D.z + b), 5, 0.1), 0, 13, 'mur', 5, { v: 0.4 });
  for (const sg of [-1, 1]) {
    const n = 15; for (let i = 0; i <= n; i++) { const t = i / n * 2 - 1, g = new K.T.TorusGeometry(7, 2.1, 8, 18); g.scale(1.35, 1, 1); K.add(g, 'zelazo', { id: id + 0, v: 0.2, p: V(D.x + t * (a + 6), 17 + (Math.abs(t) > 0.95 ? -6 : 0), D.z + sg * t * (b + 2)), r: [i % 2 ? 1.45 : 0.5, 0, 0] }); }
  }
  K.box(D.x - 14, 15, D.z - 8, D.x + 14, 42, D.z + 6, 'mosiadz', 3, { v: 0 }); K.ball(V(D.x, 29, D.z + 6), 3.6, 'czern', { v: 0 });
}
