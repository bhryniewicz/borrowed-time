// Sala „odlewnia-piec” – piętro 3 (sala `boiler` w data/rooms.json: wejścia n1 i n2 z obudową drzwi, e przy prawym brzegu).
import * as K from './kit.js';
import * as O from './kit_odlewnia.js';
const { V, at, rect } = K;

export function build() {
  K.setSeed(63);
  const N1 = at(412, 258), N2 = at(1000, 258); // progi drzwi w px kadru (drzwi stawia gra)
  // --- ściana: trzy paleniska za kratami, ceglany mur, żeliwne słupy
  const holes = [
    O.hearth(706, 74, 196, { bars: 9, t: 28, r: 560, k: 0.74 }),
    O.hearth(142, 72, 124, { bars: 6, r: 430, k: 0.62 }),
    O.hearth(1236, 72, 132, { bars: 6, r: 430, k: 0.6 }),
  ];
  K.ashlar(-60, 1640, 0, 330, { h: 27, w: [46, 72], gap: 3.5, holes });
  for (const x of [34, 252, 1118, 1362]) O.column(x);
  for (const [a, b] of [[282, 330], [866, 910], [1480, 1640]]) for (let x = a; x < b - 4;) { const w = Math.min(K.rnd(50, 90), b - x); K.face(K.chip(rect(x + 1.5, 0, x + w - 1.5, 22), 4, 0.1), -10, 14, 'ciosy', 4); x += w; }

  // --- przedsionki drzwi
  K.porch(N1); K.porch(N2);

  // --- kominy przy wielkim palenisku
  O.stack(536, 34, 30); O.stack(878, 34, 30);

  // --- rury: magistrala górą, piony, wielkie zawory, manometry
  K.pipe([V(-60, 196, 40), V(1640, 196, 40)], 15, 'rura', { fl: 150 });
  K.pipe([V(-60, 168, 22), V(470, 168, 22)], 6.5, 'zelazo', { fl: 120 });
  K.pipe([V(930, 168, 22), V(1640, 168, 22)], 6.5, 'zelazo', { fl: 120 });
  K.pipe([V(1440, 196, 40), V(1440, -6, 40)], 12, 'rura', { fl: 74 });
  K.valve(252, 118, 46, 27); K.valve(1118, 112, 46, 27); K.valve(1440, 96, 54, 26);
  for (const x of [536, 878]) O.gauge(x, 120, 21, 70);
  O.gauge(291, 112, 22, 22);
  // szyld na progu wielkiego paleniska – widoczny też pod paskiem bossa
  K.plate(706, 10.5, 122, 20, 38);

  // --- kadź na łańcuchu, narzędzia
  O.ladle(1330, 66, 96, 27);
  K.chain(66, 120, 300, 52, { r: 6 }); K.chain(1172, 126, 300, 60, { r: 6, end: 'obrecz' });
  O.pokers(1398, 3);

  // --- kanały odpływowe: pod ścianą, lewym brzegiem i dołem (rama wokół strefy gry)
  const A = at(38, 226), B = at(20, 1034), C = at(1500, 1042), zc = 92;
  const cuts = [[V(600, 0, zc), V(812, 0, zc), 40, [[34, 86], [112, 168]]], [V(62, 0, zc), V(300, 0, zc), 34, [[40, 92]]], [V(1120, 0, zc), V(1420, 0, zc), 34, [[92, 138]]]];
  for (const [a, b, w, glow] of cuts) O.channel(a, b, w, { glow, lids: 0.6, seg: 120 });
  O.channel(V(A.x, 0, zc), V(B.x - 6, 0, B.z), 38, { lids: 0.5 });
  O.channel(V(B.x - 6, 0, B.z), V(C.x, 0, B.z), 40, { lids: 0.42 });

  // --- posadzka z płyt
  O.ironFloor({
    skip: (a, b, z) => z > B.z - 90, // dalej jest już dolny kanał
    z0: 118, x0: -150, d: [150, 168], rib: (x, z) => { const [X, Y] = K.px(V(x, 0, z)); return X > 84 && Y < 985; },
    kinds: (x, z) => { const [X, Y] = K.px(V(x, 0, z)), r = K.rnd(), rim = X > 1330 || Y < 285; return rim ? (r < 0.5 ? 'zebra' : '') : r < 0.08 ? 'lata' : ''; },
  });
  for (let x = B.x - 120; x < 1480; x += 220) O.plateIron(x + 110, B.z + 76, 214, 84);
  // wąskie płyty między ścianą a kanałem
  for (let x = -60; x < 1640;) { const w = K.rnd(120, 190); O.plateIron(x + w / 2, 38, w - 6, 62, { y: 1, nit: 4 }); x += w; }
  for (const [a, b] of [[300, 440], [440, 600], [812, 960], [960, 1120], [1420, 1560]]) O.plateIron((a + b) / 2, 94, b - a - 6, 44, { y: 1, nit: 4 });

  // --- drobiazgi przy brzegach: sztaby, żużel
  const G = at(1352, 232), G2 = at(92, 300); O.ingots(G.x, G.z, 4, 56, { rot: 0.12 }); O.ingots(G2.x - 14, G2.z, 3, 48, { rot: -0.2 });
  for (const [X, Y, n, m] of [[226, 196, 6, 'wegiel'], [590, 214, 6, 'wegiel'], [828, 212, 7, 'wegiel'], [1168, 200, 6, 'wegiel'], [66, 700, 5, 'wegiel'], [1384, 800, 6, 'wegiel'], [620, 1066, 5, 'wegiel'], [1110, 1068, 6, 'wegiel'], [60, 1002, 6, 'wegiel']]) {
    const p = at(X, Y); for (let i = 0; i < n; i++) K.lump(p.x + K.rnd(-28, 28), 2, p.z + K.rnd(-15, 15), K.rnd(4, 10), m);
  }
}
