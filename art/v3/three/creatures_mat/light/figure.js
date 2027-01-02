// Lekki (victim_light): chudy, zgarbiony demon o długich rękach, z żelazną obręczą w dalszej dłoni. Bryły w pozie dawnego sprite'a (px obrysu 129×185), ruch z pozy.json.
import { stwor } from '../_wspolne/stwor.mjs';

// --- poprawki pojedynczych klatek (kości z pozy.json zostają bez zmian)
const ob = (m, [x, y], st) => { const c = Math.cos(st * Math.PI / 180), s = Math.sin(st * Math.PI / 180), [[a, b, e], [d, f, g]] = m; return [[c * a - s * d, c * b - s * f, c * (e - x) - s * (g - y) + x], [s * a + c * d, s * b + c * f, s * (e - x) + c * (g - y) + y]]; };
const pkt = (m, [x, y]) => m.map((w) => w[0] * x + w[1] * y + w[2]);
function poza(t, i, K) {
  if (t === 'attack' && i >= 2 && i <= 4) { const d = pkt(K.armF[1], [107, 113]), st = [-25, -62, -38][i - 2]; return { ...K, armF: [K.armF[0], K.armF[1], ob(K.armF[2], d, st)] }; }      // obręcz idzie w przód, nie pod posadzkę
  if (t !== 'die' || i < 4) return K;
  const bark = pkt(K.armN[0], [38, 54]), A = K.armN.map((m) => ob(m, bark, -43)), lok = pkt(A[0], [15, 76]);      // bliższa ręka leży na posadzce, nie pod nią
  return { ...K, legF: K.legF.map(() => K.torso[0]), armN: [A[0], ob(A[1], lok, 36), ob(A[2], lok, 36)] };
}

export const { build, REST, N } = await stwor(import.meta.url, (b) => {
  // --- ręka dalsza: cienkie ramię, przedramię, pięść na obręczy
  b.rura('torso', 'tyl', [[74, 54, -20, 10], [90, 63, -20, 8.6]], 'rekaF');          // bark trzyma się tułowia, więc przy uniesionej ręce nie odpada
  b.rura('armF', 'tyl', [[91, 64, -20, 8.6], [95, 77, -19, 7.8], [97, 89, -18, 6.8]], 'rekaF');
  b.rura('armF', 'tyl', [[97, 89, -18, 6.8], [102, 102, -16, 7.8], [108, 116, -14, 5.6]], 'rekaF');
  const kolo = Array.from({ length: 17 }, (_, i) => { const a = i / 16 * 2 * Math.PI - Math.PI / 2; return [113 + 12.5 * Math.cos(a), 146 + 15 * Math.sin(a), -12, 3.6]; });
  b.rura('armF', 'metal', kolo, 'obrecz', { kon: [0, 0], gest: 4 });
  b.kula('armF', 'tyl', [111, 125, -6], [9.4, 10.5, 9], 'rekaF', -15);
  for (const p of [[[105, 128, 0, 4], [109, 136, 2, 3.4]], [[112, 130, 2, 4], [115, 137, 2, 3.4]]]) b.rura('armF', 'a', p, 'dlonF', { kon: [1, .7] });
  // --- nogi: wąskie udo, łydka, kopyto
  const noga = (p, mat, ob, uda, lyd, kop, z) => { b.rura(p, mat, uda.map(([x, y, r]) => [x, y, z, r]), ob, { kon: [1, .9] }); b.rura(p, mat, lyd.map(([x, y, r]) => [x, y, z + 2, r]), ob, { kon: [1, .5] }); b.rura(p, 'ciemne', kop.map(([x, y, r, rz]) => [x, y, z + 3, r, rz]), ob + '_kopyto', { kon: [.5, .12] }); };
  noga('legF', 'tyl', 'nogaF', [[66, 110, 10.5], [75, 124, 10.5], [82, 138, 8]], [[82, 138, 8], [83, 152, 8], [83, 170, 5.6]], [[83, 168, 6.4, 6], [86, 176, 8.6, 8], [88, 184, 11.5, 9]], -14);
  noga('legN', 'cialo', 'nogaN', [[49, 110, 11.5], [46, 127, 11.5], [42, 144, 8.6]], [[42, 144, 8.6], [36, 157, 8.4], [29, 171, 5.8]], [[29, 169, 6.6, 6], [28, 177, 9, 8], [28, 184, 12.5, 9]], 8);
  // --- tułów: wąska talia, wysoki garb, kark wysunięty do przodu
  b.rura('torso', 'cialo', [[57, 108, 0, 13, 11], [57, 92, 0, 10, 9], [59, 74, 0, 14.5, 12], [57, 56, 0, 20, 15], [66, 45, 2, 14, 12], [80, 42, 4, 9, 9]], 'tulow');
  b.kula('torso', 'cialo', [66, 64, 9], [12, 8, 8], 'tulow', 12);
  // --- przepaska i pas
  b.szmata('cloth', 'szmata', [[59, 100, 14, 18], [59, 130, 11.5, 20], [60, 162, 9.5, 19]], 'szmata', { zeby: 2, glebia: 18, wypukle: 6 });
  b.rura('torso', 'metal', [[43, 102, 8, 4.4], [58, 106, 15, 5], [71, 101, 7, 4.4]], 'pas');
  // --- głowa: blada czaszka, pysk w dół, rogi półksiężycem
  b.rura('head', 'kosc', [[91, 31, 12, 13, 11], [93, 42, 14, 10.5, 10], [95, 55, 15, 7.4, 8]], 'czaszka', { kon: [1, .4] });
  b.rura('head', 'kosc', [[83, 47, 8, 4], [90, 60, 10, 4.2]], 'szczeka'); b.rura('head', 'kosc', [[84, 33, 21, 2.8], [92, 34, 25, 3.4], [99, 39, 22, 2.4]], 'czaszka');
  b.kula('head', 'oczodol', [97, 55.5, 22], [2.4, 3, 2], 'nos', 15);
  b.rura('head', 'a', [[84, 28, 12, 7], [73, 24, 13, 6.4], [68.5, 13, 13, 4.8], [75, 1.6, 13, 1.5]], 'rogN');
  b.rura('head', 'a', [[101, 27, 8, 6.4], [111, 24, 7, 5.8], [114, 14, 7, 4.2], [109, 6, 7, 1.5]], 'rogF');
  b.kula('head', 'oczodol', [92, 41, 22.5], [6, 4.6, 3], 'oko', 30); b.kula('head', 'oko', [93.5, 41.5, 26], [3.5, 1.9, 2], 'oko', 30);
  // --- ręka bliższa: bark, zgięty łokieć, przedramię za kolano, trzy długie szpony
  b.kula('armN', 'cialo', [41, 53, 28], [12, 11, 11], 'rekaN'); b.rura('armN', 'cialo', [[39, 54, 29, 10], [26, 65, 31, 8], [15, 77, 32, 7.2]], 'rekaN');
  b.rura('armN', 'cialo', [[15, 77, 32, 7.2], [13, 92, 33, 7.8], [13, 108, 34, 5.6]], 'rekaN'); b.rura('armN', 'cialo', [[13, 107, 34, 6], [13, 119, 35, 8.6]], 'rekaN');
  for (const p of [[[8, 120, 34, 4.2], [4, 129, 34, 3.7], [6, 138, 34, 1.3]], [[13, 123, 37, 4.2], [12, 133, 38, 3.7], [15, 142, 38, 1.3]], [[19, 119, 34, 4], [23.5, 127, 34, 3.5], [22.5, 136, 34, 1.3]]]) b.rura('armN', 'a', p, 'rekaN', { kon: [1, .5] });
}, { poza });
