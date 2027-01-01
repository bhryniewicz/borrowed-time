// Średni (victim_medium): skrzydlaty diabeł z byczą czaszką. Bryły w pozie dawnego sprite'a (px obrysu 193×216), ruch z pozy.json.
import { stwor } from '../_wspolne/stwor.mjs';
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
/** punkt łamanej wygładzonej Catmullem-Romem */
const krzywa = (p) => (u) => { const n = p.length - 1, k = Math.min(n - 1, Math.floor(u * n)), t = u * n - k, q = (i) => p[Math.max(0, Math.min(n, i))]; return [0, 1].map((e) => { const [a, b, c, d] = [q(k - 1)[e], q(k)[e], q(k + 1)[e], q(k + 2)[e]]; return b + .5 * t * (c - a + t * (2 * a - 5 * b + 4 * c - d + t * (3 * (b - c) + d - a))); }); };

/** Skrzydło: `gora` – krawędź od końca przez szczyt do barku, `konce` – czubki błony od końca do barku. */
function skrzydlo(b, part, gora, konce, palce, z) {
  const G = krzywa(gora), n = konce.length - 1, szczyt = gora[gora.length - 3];
  const D = (u) => { const k = Math.min(n - 1, Math.floor(u * n)), f = u * n - k, p = mix(konce[k], konce[k + 1], f), w = Math.sin(Math.PI * f) ** .8; return [...mix(p, szczyt, .20 * w), w]; };
  b.platy(part, 'blona', (u, v) => { const a = G(u), d = D(u); return [a[0] + (d[0] - a[0]) * v, a[1] + (d[1] - a[1]) * v, z - 9 * d[2] * Math.sin(Math.PI * Math.min(1, v * .6 + .1))]; }, part + '_blona', 72, 16);
  palce.forEach((p) => b.rura(part, 'zebro', p.map(([x, y, r]) => [x, y, z + 2, r]), part + '_blona', { kon: [1, .6] }));
  b.rura(part, 'zebro', gora.slice(0, -2).map(([x, y], i) => [x, y, z + 5, [2.2, 4.6, 5.6, 6, 6, 5][i] ?? 5]), part + '_reka', { kon: [1, 1] });
  b.rura(part, 'zebro', gora.slice(-3).map(([x, y], i) => [x, y, z + 6, [4.2, 6, 8][i]]), part + '_reka');
}

export const { build, REST, N } = await stwor(import.meta.url, (b) => {
  // --- skrzydła
  skrzydlo(b, 'wingN', [[6, 153], [4, 98], [18, 54], [42, 20], [71, 4], [65, 34], [84, 58]], [[6, 155], [34, 108], [58, 88], [82, 66]], [[[66, 20, 3.4], [44, 56, 3.2], [34, 106, 1.6]], [[66, 26, 3.4], [60, 56, 3], [58, 87, 1.6]]], -34);
  skrzydlo(b, 'wingF', [[187, 153], [189, 98], [175, 54], [155, 20], [132, 4], [140, 34], [124, 60]], [[187, 155], [161, 106], [140, 90], [124, 68]], [[[140, 20, 3.4], [157, 56, 3.2], [161, 104, 1.6]], [[139, 26, 3.4], [141, 56, 3], [140, 89, 1.6]]], -40);
  // --- ręka w głębi, zgięta przy biodrze
  b.rura('torso', 'tyl', [[117, 62, -18, 10], [126, 76, -18, 9], [128, 88, -14, 8]], 'rekaF'); b.rura('torso', 'tyl', [[128, 88, -14, 8], [123, 99, -6, 7.5], [115, 106, 0, 7]], 'rekaF');
  // --- noga dalsza i bliższa: udo, łydka, kopyto
  const noga = (p, mat, ob, uda, lyd, kop, z) => { b.rura(p, mat, uda.map(([x, y, r]) => [x, y, z, r]), ob, { kon: [1, .9] }); b.rura(p, mat, lyd.map(([x, y, r]) => [x, y, z + 2, r]), ob, { kon: [1, .5] }); b.rura(p, 'ciemne', kop.map(([x, y, r, rz]) => [x, y, z + 3, r, rz]), ob + '_kopyto', { kon: [.5, .12] }); };
  noga('legF', 'tyl', 'nogaF', [[112, 122, 15], [126, 142, 13.5], [137, 161, 9.5]], [[137, 161, 9.5], [141, 178, 9], [138, 199, 6.4]], [[138, 198, 7.4, 7], [141, 207, 10, 9], [143, 214.5, 12.5, 10]], -14);
  noga('legN', 'cialo', 'nogaN', [[90, 120, 15.5], [82, 142, 14.5], [73, 164, 10]], [[73, 164, 10], [67, 181, 9.4], [59, 198, 6.6]], [[59, 197, 7.6, 7], [60, 207, 10.5, 9], [61, 214.5, 13, 10]], 8);
  // --- tułów: biodra, talia, klatka, kark
  b.rura('torso', 'cialo', [[101, 118, 0, 16, 13], [102, 101, 0, 13.5, 12], [102, 82, 0, 20, 16], [101, 65, 0, 23, 17], [106, 53, 2, 13, 11]], 'tulow');
  b.rura('torso', 'cialo', [[104, 56, 2, 12], [113, 46, 4, 10]], 'tulow');
  b.kula('torso', 'cialo', [109, 72, 11], [13, 10, 9], 'tulow', 14);
  // --- przepaska i pas
  b.szmata('cloth', 'szmata', [[103, 110, 14, 20], [102, 145, 13, 21], [101, 184, 12, 20]], 'szmata', { zeby: 2, glebia: 20, wypukle: 7 });
  b.rura('torso', 'metal', [[85, 113, 8, 5], [103, 117, 15, 6], [120, 110, 7, 5]], 'pas');
  // --- głowa: czaszka byka, pysk w prawo w dół, duże rogi
  b.rura('head', 'kosc', [[112, 41, 12, 13.5, 11], [118, 51, 14, 11, 10], [124, 64, 15, 7.6, 8]], 'czaszka', { kon: [1, .45] });
  b.rura('head', 'kosc', [[109, 61, 8, 4.4], [118, 71, 11, 4.4]], 'szczeka'); b.rura('head', 'kosc', [[106, 42, 21, 3], [115, 42.5, 25, 3.6], [123, 49, 23, 2.6]], 'czaszka');
  b.kula('head', 'oczodol', [126.5, 64, 22], [2.4, 3, 2], 'nos', 20);
  b.rura('head', 'a', [[106, 37, 12, 7.4], [92, 36, 13, 6.8], [86, 24, 13, 5], [92, 9, 13, 1.6]], 'rogN'); b.rura('head', 'a', [[121, 36, 8, 6.8], [134, 34, 7, 6.2], [141, 23, 7, 4.6], [136, 8, 7, 1.5]], 'rogF');
  b.kula('head', 'oczodol', [115.5, 49.5, 22.5], [6.4, 4.8, 3], 'oko', 30); b.kula('head', 'oko', [117, 50, 26], [3.6, 1.9, 2], 'oko', 30);
  // --- ręka bliższa: bark, przedramię, dłoń z trzema szponami
  b.kula('armN', 'cialo', [85, 63, 28], [14, 13.5, 13], 'rekaN'); b.rura('armN', 'cialo', [[84, 65, 29, 12], [78, 80, 31, 10.5], [74, 93, 32, 9.5]], 'rekaN');
  b.rura('armN', 'cialo', [[74, 93, 32, 9.5], [72, 107, 33, 11], [74, 123, 34, 7.6]], 'rekaN'); b.rura('armN', 'cialo', [[74, 122, 34, 8], [71, 137, 35, 10.5]], 'rekaN');
  for (const p of [[[65, 139, 34, 4.8], [59, 150, 34, 4.2], [62, 161, 34, 1.4]], [[71, 142, 37, 4.8], [68, 155, 38, 4.2], [72, 166, 38, 1.4]], [[78, 138, 34, 4.6], [82, 149, 34, 4], [80, 159, 34, 1.4]]]) b.rura('armN', 'a', p, 'rekaN', { kon: [1, .5] });
}, { poza: (t, i, K) => (t === 'die' && i >= 4 ? { ...K, legF: K.legF.map(() => K.torso[0]) } : K) });      // leżąca noga prosto, nie w górze
