// Sala „kotłownia-loch firmy” – piętro 1 (sala `cellar` w data/rooms.json: wejścia nw i n namalowane, e zza prawego brzegu).
import * as K from './kit.js';
const { V, at, rect } = K;

export function build() {
  K.setSeed(21);
  // --- ściana: otwory najpierw (mur ich unika)
  const holes = [];
  const Z = 152, N = at(705, 268); // środki wejść w px kadru: Zsyp (nw) i właz (n)
  holes.push(K.arch(Z, 42, 128, 118, { t: 26, d: 80 }));
  for (const x of [562, 1068]) { holes.push(K.arch(x, 14, 86, 148, { t: 24, d: 50 })); K.niche(x, 0, 86, 148, -46); }
  K.ashlar(-60, 1640, 0, 330, { h: 44, w: [66, 124], holes });
  for (const x of [404, 860, 1262, 1520]) K.pillar(x, 60);
  // cokół między filarami
  for (const [a, b] of [[236, 362], [446, 470], [654, 818], [902, 976], [1160, 1220], [1304, 1478]]) for (let x = a; x < b - 4;) { const w = Math.min(K.rnd(60, 110), b - x); K.face(K.chip(rect(x + 1.5, 0, x + w - 1.5, 24), 4, 0.15), -10, 15 + K.rnd(-1, 2), 'ciosy', 4); x += w; }

  // --- Zsyp: schody do posadzki, brona, ektoplazma w głębi
  K.plane(190, 300, 'zielen', { p: V(Z, 150, -78), soft: true, cast: false });
  for (let i = 0; i < 6; i++) { const y = 42 + i * 15; K.box(Z - 66, y, -78, Z + 66, y + 15, -6 - i * 13, 'stopnie', 2); }
  for (let i = 0; i < 4; i++) { const y1 = 42 - i * 10.5, z = 42 + i * 31, w = 74 + i * 5; K.flat(K.chip(rect(Z - w, -8, Z + w, z), 5, 0.3), y1 - 10.5, y1, 'stopnie', 3); }
  K.portcullis(Z, 158, 240, 116, -8, { n: 6, r: 3.6 });
  K.light(V(Z, 92, 24), 250, 0.62, '#4f9a72');
  K.light(V(Z, 30, 130), 260, 0.34, '#4f9a72');
  for (const s of [-1, 1]) K.chain(Z + s * 78, 96, 300, 24, { r: 5, end: 'obrecz' });

  // --- paleniska w niszach
  for (const x of [562, 1068]) {
    K.box(x - 73, 0, -46, x + 73, 190, -26, 'rura', 3, { v: -0.6 });
    K.furnace(x, 74, 36, -24);
    K.box(x - 46, 2, -26, x + 46, 22, 20, 'zelazo', 3, { v: -0.2 });
    for (let i = 0; i < 7; i++) K.lump(x + K.rnd(-36, 36), 24 + K.rnd(0, 4), K.rnd(-10, 12), K.rnd(5, 9));
  }
  // --- rury: dwie magistrale górą, piony, zawory
  K.pipe([V(236, 186, 34), V(1640, 186, 34)].map((p) => p), 11, 'rura', { fl: 128 });
  K.pipe([V(300, 214, 26), V(1640, 214, 26)], 7, 'zelazo', { fl: 190 });
  K.pipe([V(740, 186, 34), V(740, 70, 34), V(798, 70, 34), V(798, -6, 34)], 9, 'rura', { fl: 90 });
  K.pipe([V(1206, 186, 34), V(1206, -6, 34)], 9, 'rura', { fl: 74 });
  K.pipe([V(466, 214, 26), V(466, -4, 26)], 6, 'zelazo', { fl: 90 });
  K.valve(740, 112, 46, 20); K.valve(1206, 92, 46, 18);
  // manometry
  for (const [x, y] of [[690, 128], [958, 120]]) { K.rod(V(x, y, 0), V(x, y, 14), 17, 'zelazo', { v: 0.2 }); K.rod(V(x, y, 14), V(x, y, 15), 13, 'papier', { v: -0.6 }); K.mark('zegar', [V(x, y, 15), V(x + 13, y, 15)]); }

  // --- lampy, szyld, łańcuchy, druki
  K.lamp(322, 124, 40, { r: 430, k: 1.05 });
  K.lamp(796 - 20, 128, 54, { r: 400, k: 0.9 });
  K.lamp(1330, 120, 40, { r: 430, k: 1.0 });
  K.plate(303, 48, 116, 30);
  for (const [x, y] of [[925, 90], [1398, 120]]) { K.chain(x, y, 300, 40, { r: 6.5 }); }
  K.chain(1440, 118, 300, 30, { r: 6.5, end: 'obrecz' });
  for (const [x, y, r] of [[938, 66, 0.05], [1362, 76, -0.06], [1386, 70, 0.1]]) { const m = K.plane(24, 32, 'papier', { p: V(x, y, 8), v: -0.2 }); m.rotation.z = r; K.mark('druk', [V(x - 12, y + 16, 8), V(x + 12, y + 16, 8), V(x + 12, y - 16, 8), V(x - 12, y - 16, 8)]); }

  // --- posadzka
  K.slabs({ z0: 14 });
  // właz (n)
  K.floorGrate(N.x, N.z, 156, 92, { bars: 9, bar: 3.6, rim: 9, stone: 20 });
  K.light(V(N.x, 30, N.z), 170, 0.3, '#8c3a30');
  // rynna pod ścianą: kratki tylko w pasie przy murze, poza miejscem gry
  for (const x of [980, 1150]) K.floorGrate(x, 84, 74, 30, { bars: 6, bar: 2.6, rim: 5 });
  // lewy brzeg: rura po posadzce z kołnierzami
  const L = at(6, 330), L2 = at(-12, 1075);
  K.pipe([V(20, 250, 34), V(20, 14, 34), V(L.x + 6, 14, L.z), V(L2.x - 6, 14, L2.z + 60)], 12, 'rura', { fl: 170 });
  K.valve(20, 118, 50, 18);
  // prawy górny róg: beczki, węgiel
  const B = at(1316, 208), C = at(1366, 252);
  K.barrel(B.x, B.z, 31, 64); K.barrel(C.x + 6, C.z, 28, 56);
  for (let i = 0; i < 34; i++) { const a = K.rnd(0, 6.28), q = Math.sqrt(K.rnd()); K.lump(1424 + Math.cos(a) * q * 74, 4 + (1 - q) * 34, 84 + Math.sin(a) * q * 44, K.rnd(8, 15)); }
  // gruz przy brzegach (poza drogami i gniazdami)
  for (const [X, Y, n] of [[262, 192, 5], [44, 300, 6], [30, 640, 6], [1380, 690, 6], [1386, 1052, 5], [236, 1062, 6], [880, 1068, 5], [1180, 190, 3]]) {
    const p = at(X, Y); for (let i = 0; i < n; i++) K.lump(p.x + K.rnd(-26, 26), 2, p.z + K.rnd(-16, 16), K.rnd(3, 8.5), 'ciosy');
  }
  // dolny prawy róg: krata odpływu i łańcuch na ziemi
  const D = at(1290, 1030); K.floorGrate(D.x, D.z, 104, 58, { bars: 7, bar: 3, rim: 7, stone: 12 });
}
