// Sala „archiwum-piwnica aktowa firmy” – piętra 2 i 6 (sala `archive` w data/rooms.json: wejścia w przy lewym brzegu, ne z obudową
// drzwi, s1 klapa na dole). Chłodniejsza, stalowo-zielona; układ jak w kotlownia.js.
import * as K from './kit.js';
import * as A from './kit_archiwum.js';
const { V, at, rect } = K;

export function build() {
  K.setSeed(58);
  const NE = at(1250, 263);
  // --- ściana: wnęki regałów (mur ich unika)
  const B1 = [446, 706], B2 = [1066, 1186], holes = [A.bay(...B1, 166), A.bay(...B2, 166)];
  K.ashlar(-60, 1640, 0, 330, { h: 40, w: [84, 140], holes });
  for (const x of [392, 796, 1012]) K.pillar(x, 54);
  for (const [a, b] of [[244, 354], [836, 972], [1210, 1344]]) for (let x = a; x < b - 4;) { const w = Math.min(K.rnd(60, 110), b - x); K.face(K.chip(rect(x + 1.5, 0, x + w - 1.5, 20), 3, 0.15), -10, 13 + K.rnd(-1, 2), 'ciosy', 4); x += w; }
  A.cage(...B1, 164, { rows: 3 });
  A.cage(...B2, 164, { rows: 3, door: false });

  // --- kartoteki: lewa szafa i ściana szuflad za przedsionkiem
  A.drawers(28, 228, 10, 176, 34, { cols: 5, rows: 5, open: [[1, 3, 26], [3, 1, 18]] });
  A.drawers(1350, 1560, 10, 176, 34, { cols: 5, rows: 5, open: [[0, 2, 20]] });
  K.porch(NE);

  // --- poczta pneumatyczna: magistrala górą i stacja nadawcza
  K.pipe([V(-60, 206, 34), V(1640, 206, 34)], 10, 'rura', { fl: 118 });
  K.pipe([V(-60, 232, 30), V(1640, 232, 30)], 8, 'zelazo', { fl: 170 });
  A.station(751, { y: 66 });

  // --- lampy, szyld, druki, biurko
  A.pendant(306, 142, 46, { r: 440, k: 1.0 });
  A.pendant(904, 158, 50, { r: 430, k: 0.95 });
  A.pendant(1312, 150, 50, { r: 380, k: 0.7 });
  K.plate(306, 50, 104, 29);
  for (const [x, y, r] of [[860, 92, 0.05], [890, 98, -0.07], [946, 90, 0.09]]) { const m = K.plane(24, 32, 'papier', { p: V(x, y, 8), v: -0.2 }); m.rotation.z = r; K.mark('druk', [V(x - 12, y + 16, 8), V(x + 12, y + 16, 8), V(x + 12, y - 16, 8), V(x - 12, y - 16, 8)]); }
  A.desk(904, 18);

  // --- posadzka: równe, ciemne płyty urzędowe
  K.slabs({ z0: 14, d: [104, 122], w: [136, 214], gap: 6, crack: 0.1, half: 0.05, tilt: 0.008 });
  // szyny: tor pod ścianą (do kozła przed przedsionkiem) i tor dolny skręcający w górę prawym brzegiem – strefa gry wolna
  const z0 = 108, S = at(700, 1050), up = at(1374, 330), lo = at(1374, 940), u = (lo.x - up.x) / (lo.z - up.z), R = 150, a = Math.atan(u);
  const ex = (z) => lo.x + (z - lo.z) * u, cz = S.z - R, cx = ex(cz) - R / Math.cos(a); // prosta równoległa do brzegu ekranu, łuk styczny do obu torów
  A.rails([[-120, z0], [1096, z0]]); A.buffer(1100, z0);
  A.rails([[-160, S.z], [cx, S.z], ...A.bend(cx, cz, R, Math.PI / 2, -a).slice(1), [up.x, up.z]]);
  A.cart(150, z0);
  // brzegi: pudła, kartki, blacha, kratka
  A.carton(1020, 0, 44, 46, 34, 40); A.carton(812, 0, 52, 40, 26, 34);
  A.sheets(606, 50, 2, 24); A.sheets(338, 166, 2, 30);
  K.floorGrate(560, 48, 74, 28, { bars: 6, bar: 2.6, rim: 5 });
  for (const [X, Y, w, h, d] of [[34, 372, 50, 38, 46], [24, 434, 42, 30, 40], [30, 850, 50, 36, 46]]) { const p = at(X, Y); A.carton(p.x - w / 2, 0, p.z - d / 2, w, h, d); }
  for (const [X, Y, n] of [[40, 300, 5], [22, 760, 5], [1330, 330, 4], [330, 196, 3]]) { const p = at(X, Y); for (let i = 0; i < n; i++) K.lump(p.x + K.rnd(-24, 24), 2, p.z + K.rnd(-14, 14), K.rnd(3, 7), 'ciosy'); }
}
