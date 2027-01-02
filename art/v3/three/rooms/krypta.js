// Sala „krypta założycieli” – piętra 4 i 7 (sala `crypt` w data/rooms.json: drzwi n; brzeg w i klapa s2 – pusta posadzka).
import * as K from './kit.js';
import * as C from './kit_kaplica.js';
import * as G from './kit_krypta.js';
const { V, at, rect } = K;

export function build() {
  K.setSeed(41);
  const N = at(705, 293);
  // --- ściana: arkady z sarkofagami założycieli, między nimi nisze z kośćmi w dwóch piętrach (otwory przed murem)
  const holes = [], ARK = [150, 470, 936, 1230], LOC = [[345, 62], [596, 46], [810, 46], [1083, 62], [1400, 60]];
  for (const x of ARK) { holes.push(K.arch(x, 0, 74, 176, { t: 22, n: 11 })); K.niche(x, 0, 74, 176, -74); }
  for (const [x, w] of LOC) for (const [a, b] of [[24, 66], [104, 146]]) holes.push(G.loculus(x, a, b, w));
  K.ashlar(-60, 1640, 0, 330, { h: 34, w: [56, 100], holes });
  for (const [x, w] of LOC) for (const y of [24, 104]) if (!(x === 345 && y === 104)) G.ossuary(x, y, w - 4, 4, 9.5);
  for (const x of ARK) G.coffin(x, -8, { w: 142, h: 34, d: 56, arches: 4 });
  for (const x of [44, 256, 1016, 1324, 1500]) { // wąskie filary
    K.face(K.chip(rect(x - 24, 0, x + 24, 18), 4, 0.1), -10, 34, 'ciosy', 4);
    for (let y = 18; y < 300;) { const h = K.rnd(40, 54); K.face(K.chip(rect(x - 16, y + 1, x + 16, y + h - 1), 4, 0.12), -10, 24 + K.rnd(-1, 1), 'ciosy', 4); y += h; }
  }
  for (let x = -60; x < 1640;) { const w = K.rnd(80, 130); K.face(K.chip(rect(x + 1, 186, x + w - 1, 199), 3, 0.1), -10, 22 + K.rnd(-1, 1), 'ciosy', 4); x += w; }

  K.porch(N);
  C.skull(N.x, 153, N.z + 6, 13, { horns: true }); // godło nad wejściem

  // --- szyld w miejscu górnej niszy, chłodne lampy, ogarki, łańcuchy
  K.box(304, 98, -20, 388, 156, 9, 'ciosy', 4, { v: 0.1 }); K.plate(346, 126, 92, 28, 16);
  K.lamp(256, 120, 52, { r: 430, k: 0.72, hex: '#8a84b8' }); K.lamp(1016, 120, 52, { r: 430, k: 0.66, hex: '#8a84b8' }); K.lamp(1324, 120, 52, { r: 380, k: 0.6, hex: '#8a84b8' });
  for (const [x, z] of [[62, 42], [74, 50], [244, 46], [374, 46], [388, 40], [560, 44], [848, 46], [1028, 48], [1148, 44], [1316, 46]]) (z > 44 ? G.wisp : C.candle)(x, 0, z + 14, K.rnd(9, 20), 5);
  K.light(V(470, 40, 90), 240, 0.3, '#8288b8'); K.light(V(936, 40, 90), 240, 0.3, '#8288b8');
  for (const [x, y] of [[204, 130], [420, 142], [1180, 134], [884, 140]]) K.chain(x, y, 300, 30, { r: 5.5, end: x > 800 ? 'hak' : 'obrecz' });

  // --- posadzka: wąski fryz pod ścianą, dalej długie płyty w rzędach
  C.bed();
  C.course(-60, 1640, 14, 74, [70, 120]); C.course(-60, 1640, 74, 104, [44, 66]);
  let z = 104; for (const d of [122, 134, 118, 138, 126, 132, 120, 136, 128, 130, 126]) { C.course(-60, 1640, z, z + d, [150, 250]); z += d; }

  // --- wolno stojące sarkofagi przy brzegach (obrócone wzdłuż sali), kości, ogarki
  const S = (X, Y, a, o) => { const p = at(X, Y); K.spin(() => G.coffin(p.x, p.z, { w: 158, h: 40, d: 66, ...o }), p, a); };
  S(1362, 372, -Math.PI / 2 + 0.03, {}); S(1366, 915, -Math.PI / 2 - 0.04, {});
  S(34, 312, Math.PI / 2 - 0.05, { ajar: 0.16, figure: false });
  S(24, 752, Math.PI / 2, {});
  for (const [X, Y, n, s] of [[100, 350, 4, 11], [86, 236, 3, 0], [1290, 262, 4, 11], [1340, 1040, 5, 12], [1372, 540, 4, 11], [70, 905, 4, 0], [250, 1052, 5, 12], [640, 1062, 4, 0], [1060, 1058, 4, 11], [560, 212, 2, 0]]) G.litter(at(X, Y), n, 26, { skull: s });
  for (const [X, Y] of [[1292, 420], [1304, 434], [62, 586], [74, 598], [1300, 850], [1180, 1052], [1196, 1060]]) { const p = at(X, Y); (K.rnd() < 0.6 ? G.wisp : C.candle)(p.x, 0, p.z, K.rnd(8, 18), 5.5); }
  for (const [X, Y] of [[1322, 426], [74, 598]]) { const p = at(X, Y); K.light(V(p.x, 40, p.z + 10), 190, 0.42, '#8288b8'); }
  for (const [X, Y, n] of [[1160, 212, 4], [330, 206, 4], [1390, 760, 5], [420, 1066, 4], [880, 1068, 4]]) { const p = at(X, Y); for (let i = 0; i < n; i++) K.lump(p.x + K.rnd(-24, 24), 2, p.z + K.rnd(-14, 14), K.rnd(3, 8), 'ciosy'); }
}
