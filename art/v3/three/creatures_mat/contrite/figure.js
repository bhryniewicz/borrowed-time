// Skruszony (victim_contrite): mały, przykucnięty chochlik – popielate ciało, za duża czaszka, długie szpony. Bryły w pozie dawnego sprite'a (px obrysu 101×121), ruch z pozy.json.
import { stwor } from '../_wspolne/stwor.mjs';

// --- poprawki pojedynczych klatek (macierze 2×3)
/** obrót o `kat` stopni (zgodnie z zegarem) wokół punktu sprite'a `p`, który ma trafić w `q` */
const obrot = (kat, p, q) => { const c = Math.cos(kat * Math.PI / 180), s = Math.sin(kat * Math.PI / 180); return [[c, -s, q[0] - c * p[0] + s * p[1]], [s, c, q[1] - s * p[0] - c * p[1]]]; };
const na = (m, [x, y]) => m.map((w) => w[0] * x + w[1] * y + w[2]), po = (A, m) => A.map((w) => [w[0] * m[0][0] + w[1] * m[1][0], w[0] * m[0][1] + w[1] * m[1][1], w[0] * m[0][2] + w[1] * m[1][2] + w[2]]);
function poza(t, i, K) {
  if (t === 'attack' && i === 1) { const l = na(K.armN[0], [11, 52]), R = obrot(-38, l, l); return { ...K, armN: [K.armN[0], po(R, K.armN[1]), po(R, K.armN[2]), ...K.armN.slice(3).map((m) => po(R, m))] }; }     // zamach: przedramię widać, nie chowa się w łokciu
  if (t !== 'die' || i < 4) return K;
  const w = (k, m) => K[k].map(() => m), dol = (m) => po([[1, 0, 0], [0, 1, 14]], m), cialo = K.torso.map(dol);      // leży na brzuchu płasko na posadzce (dawna lalka stała na głowie)
  return { ...K, torso: cialo, cloth: K.cloth.map(dol), head: w('head', obrot(38, [60, 32], [77, 105])), armF: w('armF', obrot(-50, [60, 40], [68, 105])), armN: w('armN', obrot(28, [25, 40], na(cialo.at(-1), [25, 40]))),
    legN: w('legN', obrot(40, [35, 72], na(cialo[0], [35, 72]))), legF: w('legF', obrot(72, [51, 72], na(cialo[0], [48, 74]))) };
}

export const { build, REST, N } = await stwor(import.meta.url, (b) => {
  // --- ręka w głębi, wyciągnięta w przód i w dół: od barku schowanego za klatką do dłoni ze szponami
  b.rura('armF', 'tyl', [[58, 40, -20, 7], [70, 47, -19, 7], [78, 62, -18, 6]], 'rekaF'); b.rura('armF', 'tyl', [[78, 62, -18, 6], [86, 71, -17, 6.4], [90, 79, -16, 5.4]], 'rekaF');
  b.kula('armF', 'tyl', [91, 82, -15], [7.4, 6.4, 6], 'rekaF', 30);
  for (const p of [[[87, 83, -13, 3.2], [84.5, 89, -12, 2.8], [87, 96, -12, 1]], [[92, 85, -12, 3.2], [91.5, 93, -11, 2.8], [92, 101, -11, 1]], [[96, 83, -14, 3.2], [98, 90, -13, 2.8], [96.5, 98, -13, 1]]]) b.rura('armF', 'a', p, 'rekaF', { kon: [1, .5] });
  // --- nogi ugięte w kucki: udo, łydka, kopyto
  const noga = (p, mat, ob, uda, lyd, kop, z) => { b.rura(p, mat, uda.map(([x, y, r]) => [x, y, z, r]), ob, { kon: [1, .9] }); b.rura(p, mat, lyd.map(([x, y, r]) => [x, y, z + 1, r]), ob, { kon: [1, .5] }); b.rura(p, 'ciemne', kop.map(([x, y, r, rz]) => [x, y, z + 2, r, rz]), ob + '_kopyto', { kon: [.5, .12] }); };
  noga('legF', 'tyl', 'nogaF', [[50, 71, 9.5], [58, 80, 9.5], [66, 92, 7]], [[66, 92, 7], [65, 101, 6], [62, 110, 4.8]], [[62, 108, 5.4, 5], [64.5, 114, 7, 6], [66, 120, 9.6, 7]], -10);
  noga('legN', 'cialo', 'nogaN', [[36, 70, 9.5], [32, 81, 9.2], [28, 93, 7]], [[28, 93, 7], [20, 100, 6], [14, 109, 4.8]], [[14, 107, 5.4, 5], [13.5, 114, 7, 6], [13.5, 120, 10, 7]], 5);
  // --- tułów: biodra, wcięta talia, garb pleców, kark w przód
  b.rura('torso', 'cialo', [[42, 67, 0, 10, 9], [43, 56, 0, 9.5, 9], [44, 43, 0, 14.5, 12], [46, 34, 0, 12.5, 11], [56, 30, 1, 8.5, 8]], 'tulow');
  b.rura('torso', 'cialo', [[54, 31, 2, 7.6], [63, 27, 3, 6.4]], 'tulow');
  // --- przepaska i pas
  b.szmata('cloth', 'szmata', [[42, 62, 15, 12], [44, 76, 17, 11.5], [45, 91, 17, 10]], 'szmata', { zeby: 2, glebia: 9, wypukle: 4 });
  b.rura('torso', 'metal', [[32, 62, 6, 3.2], [42, 65, 16, 3.8], [52, 61.5, 5, 3.2]], 'pas');
  // --- głowa: czaszka za duża do ciała, krótki pysk w dół, szerokie rogi
  b.kula('head', 'kosc', [70, 19, 10], [12.5, 11.5, 11], 'czaszka', 12); b.rura('head', 'kosc', [[70, 21, 11, 10.5, 10], [71.5, 30, 12, 7.6, 8], [73, 37, 12, 5.2, 6]], 'czaszka', { kon: [1, .5] });
  b.rura('head', 'kosc', [[62, 32, 7, 3.2], [68, 39, 8, 3]], 'szczeka');
  b.rura('head', 'a', [[62, 14, 11, 5.4], [53, 11.5, 11, 4.8], [47, 7, 11, 3.5], [44.5, 1.3, 11, 1.2]], 'rogN'); b.rura('head', 'a', [[77, 13, 6, 5], [84, 12, 5, 4.4], [87, 7, 5, 3.2], [84, 1.3, 5, 1.1]], 'rogF');
  b.kula('head', 'oczodol', [68.5, 23.5, 19], [5.4, 4.6, 3], 'oko', 25); b.kula('head', 'oko', [69.5, 24, 22], [3.1, 2.1, 2], 'oko', 25);
  b.kula('head', 'oczodol', [75.5, 35, 18], [1.8, 2.4, 2], 'nos', 15);
  // --- ręka bliższa: bark, łokieć odstawiony do tyłu, dłoń ze szponami przy kolanie
  b.kula('armN', 'cialo', [25, 39, 28], [8.8, 8, 8], 'rekaN'); b.rura('armN', 'cialo', [[24, 40, 29, 7.4], [16, 46, 30, 6], [11, 53, 30, 5.8]], 'rekaN');
  b.rura('armN', 'cialo', [[11, 53, 30, 5.8], [12, 61, 31, 6.2], [15, 69, 31, 5]], 'rekaN'); b.kula('armN', 'cialo', [16, 71, 32], [6.8, 5.8, 5.6], 'rekaN', 20);
  for (const p of [[[12, 72, 32, 3.1], [10, 78, 32, 2.7], [13, 84, 32, 1]], [[17, 74, 34, 3.1], [17, 80, 34, 2.7], [20, 86, 34, 1]], [[21, 71, 32, 3], [25, 76, 32, 2.6], [25.5, 82, 32, 1]]]) b.rura('armN', 'a', p, 'rekaN', { kon: [1, .5] });
}, { poza });
