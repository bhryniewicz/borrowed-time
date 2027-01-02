// Ciężki (victim_heavy): barczysty arcydiabeł z laską. Bryły w pozie dawnego sprite'a (px obrysu 138×216), ruch z pozy.json.
import { stwor } from '../_wspolne/stwor.mjs';

/** laska leżąca: podniesiona tak, żeby sierp i drzewce leżały na posadzce (y = 216) */
const naPodloge = (m) => { const dol = Math.max(...[[119, 21], [139, 21], [131, 182]].map(([x, y]) => m[1][0] * x + m[1][1] * y + m[1][2])) + 4; return [m[0], [m[1][0], m[1][1], m[1][2] - Math.max(0, dol - 214)]]; };
/** bliższa ręka leżącego: wzdłuż tułowia (obrót w barku o 28°), nie w powietrzu */
const naTulow = (m) => { const a = 28 * Math.PI / 180, c = Math.cos(a), d = Math.sin(a), [X, Y] = [33, 56], R = [[c, d, X - c * X - d * Y], [-d, c, Y + d * X - c * Y]]; return m.map((w) => [0, 1, 2].map((q) => w[0] * R[0][q] + w[1] * R[1][q] + (q === 2 ? w[2] : 0))); };

export const { build, REST, N } = await stwor(import.meta.url, (b) => {
  // --- laska: drzewce z zimnej stali, jasna głowica w kształcie sierpa; dłoń trzyma ją w (129, 58)
  b.rura('staff', 'metal', [[129, 34, 6, 4], [129, 110, 6, 4], [129, 180, 6, 3.8]], 'laska', { kon: [.5, .5] });
  b.rura('staff', 'metal', [[129, 168, 6, 5.4], [129, 181, 6, 4.4]], 'okucie', { kon: [.3, .6] });
  b.rura('staff', 'b', [[123, 12, 8, 1.4], [121.6, 22, 8, 3.5], [126, 31, 8, 4.6], [132, 31, 8, 4.6], [136.2, 22, 8, 3.5], [135, 12, 8, 1.4]], 'glowica');
  b.kula('staff', 'metal', [129, 37, 8], [6.4, 4.6, 6], 'mufa');
  // --- ręka dalsza, zgięta w łokciu, pięść na lasce
  b.kula('armF', 'tyl', [97, 53, -14], [15, 14, 12], 'rekaF'); b.rura('armF', 'tyl', [[97, 54, -14, 12.5], [102, 66, -12, 11.5], [108, 75, -8, 10]], 'rekaF');
  b.rura('armF', 'tyl', [[107, 75, -8, 10], [118, 69, 0, 9.6], [127, 61, 6, 7]], 'rekaF');
  b.kula('armF', 'tyl', [129, 57.5, 14], [8, 9, 7], 'piesc');
  // --- nogi: gruba łydka, kopyto
  const noga = (p, mat, ob, uda, lyd, kop, z) => { b.rura(p, mat, uda.map(([x, y, r]) => [x, y, z, r]), ob, { kon: [1, .9] }); b.rura(p, mat, lyd.map(([x, y, r]) => [x, y, z + 2, r]), ob, { kon: [1, .5] }); b.rura(p, 'ciemne', kop.map(([x, y, r, rz]) => [x, y, z + 3, r, rz]), ob + '_kopyto', { kon: [.5, .12] }); };
  noga('legF', 'tyl', 'nogaF', [[85, 122, 17], [91, 144, 16], [95, 165, 11.5]], [[95, 165, 11.5], [97, 182, 11.5], [97, 200, 8.4]], [[97, 197, 9.4, 8], [100, 205, 12, 10], [101, 214, 14.5, 11]], -14);
  noga('legN', 'cialo', 'nogaN', [[58, 120, 18], [53, 143, 17], [48, 166, 12]], [[48, 166, 12], [42, 182, 12], [34, 199, 8.6]], [[34, 197, 9.6, 8], [32, 205, 12.2, 10], [31, 214, 15, 11]], 8);
  // --- tułów: biodra, talia, potężna klatka, kark
  b.rura('torso', 'cialo', [[71, 117, 0, 21, 14], [71, 101, 0, 22, 15], [70, 82, 0, 28, 18], [68, 64, 0, 34, 20], [69, 50, 2, 22, 15]], 'tulow', { kon: [1, .7] });
  b.kula('torso', 'cialo', [82, 69, 13], [17, 12, 10], 'tulow', 8); b.kula('torso', 'cialo', [55, 69, 13], [14, 12, 10], 'tulow', -8);
  // --- przepaska, pas i kościana klamra
  b.szmata('cloth', 'szmata', [[71, 112, 15, 19], [71, 148, 14, 19], [71, 190, 13, 17]], 'szmata', { zeby: 2, glebia: 18, wypukle: 7 });
  b.rura('torso', 'metal', [[49, 109, 8, 6.5], [71, 114, 17, 7.5], [92, 109, 7, 6.5]], 'pas'); b.kula('torso', 'kosc', [72, 112, 26], [9, 9, 5], 'klamra');
  // --- głowa: ciężka czaszka byka, pysk w prawo w dół, rogi szeroko i w górę
  b.rura('head', 'kosc', [[72, 32, 14, 16, 12], [76, 43, 16, 12.5, 11], [80, 57, 17, 9, 9]], 'czaszka', { kon: [1, .45] });
  b.rura('head', 'kosc', [[66, 54, 9, 5], [76, 65, 12, 5]], 'szczeka'); b.rura('head', 'kosc', [[64, 33, 24, 3.4], [74, 34, 28, 4], [84, 40, 25, 3]], 'czaszka');
  b.kula('head', 'oczodol', [82.5, 57, 25], [2.8, 3.4, 2], 'nos', 15);
  b.rura('head', 'a', [[67, 29, 14, 9], [54, 25, 15, 8], [50, 13, 15, 6], [60, 1.8, 15, 1.8]], 'rogN'); b.rura('head', 'a', [[82, 28, 9, 8.4], [94, 24, 8, 7.6], [96, 13, 8, 5.6], [86, 1.8, 8, 1.8]], 'rogF');
  b.kula('head', 'oczodol', [75, 41.5, 26], [7.4, 5.6, 3], 'oko', 28); b.kula('head', 'oko', [76.5, 42, 30], [4.2, 2.3, 2], 'oko', 28);
  // --- ręka bliższa: wielki bark, gruby przedramię, pięść ze szponami
  b.kula('armN', 'cialo', [33, 56, 28], [20, 19, 16], 'rekaN'); b.rura('armN', 'cialo', [[32, 58, 29, 17], [22, 74, 31, 14], [15, 89, 32, 12]], 'rekaN');
  b.rura('armN', 'cialo', [[15, 88, 32, 12], [13.5, 103, 33, 13.5], [15, 121, 34, 9]], 'rekaN'); b.rura('armN', 'cialo', [[15, 120, 34, 9.5], [15, 131, 35, 12]], 'rekaN');
  for (const p of [[[8, 133, 34, 5.4], [5, 142, 34, 4.8], [9, 152, 34, 1.6]], [[16, 136, 37, 5.4], [15, 146, 38, 4.8], [20, 156, 38, 1.6]], [[23, 131, 34, 5.2], [28, 139, 34, 4.6], [27, 149, 34, 1.6]]]) b.rura('armN', 'a', p, 'rekaN', { kon: [1, .5] });
}, { poza: (t, i, K) => (t === 'die' && i >= 4 ? { ...K, legF: K.legF.map(() => K.torso[0]), staff: K.staff.map(naPodloge), armN: K.armN.map(() => naTulow(K.torso.at(-1))) } : K) });      // leżąca noga prosto; laska na posadzce, nie pod nią
