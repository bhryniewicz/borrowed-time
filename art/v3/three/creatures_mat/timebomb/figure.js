// Tykacz (victim_timebomb): garbaty diabeł z tarczą budzika wrośniętą w pierś i dwoma dzwonami na garbie. Bryły w pozie dawnego sprite'a
// (px obrysu 180×227), ruch z pozy.json. Cyferblat, wskazówki, pęknięcia i żar: mat_hook.py (te same: środek TARCZA, klatka rozbicia 3).
import { stwor } from '../_wspolne/stwor.mjs';
const TARCZA = [84, 66], R = 31;

/** Dzwon budzika: kopuła z płaskim dołem i kołnierzem, (x, y) = środek dołu, kąt w stopniach. */
function dzwon(b, x, y, r, kat, z, ob) {
  const k = kat * Math.PI / 180, p = (u, v) => [x + u * Math.cos(k) - v * Math.sin(k), y + u * Math.sin(k) + v * Math.cos(k)];
  b.rura('bells', 'metal', [[...p(0, -r * 1.02), z, r * .42], [...p(0, -r * .72), z, r * .80], [...p(0, -r * .1), z, r]], ob, { kon: [.5, .1] });
  b.rura('bells', 'metal', [[...p(-r * 1.02, 0), z + 5, 3.6], [...p(0, 0), z + r * .7, 3.8], [...p(r * 1.02, 0), z + 5, 3.6]], ob + '_rant');
}

const S = await stwor(import.meta.url, (b) => {
  // --- ogon
  b.rura('tail', 'tyl', [[64, 138, -34, 7], [56, 158, -34, 6], [38, 175, -34, 5.4], [18, 176, -34, 5], [8, 164, -34, 4.4], [13, 151, -34, 3.6]], 'ogon');
  // --- dzwony na garbie i młoteczek
  dzwon(b, 49, 29, 18, -14, -8, 'dzwonN'); dzwon(b, 86, 23, 19, 4, -14, 'dzwonF');
  b.rura('bells', 'kosc', [[68, 30, -4, 3.4], [66, 10, -4, 3.2]], 'mlotek'); b.kula('bells', 'kosc', [65.5, 9, -2], [7, 6, 6], 'mlotek');
  // --- ręka w głębi: długa, szpony do ziemi
  b.rura('armF', 'tyl', [[136, 54, -20, 15], [147, 74, -20, 13], [149, 96, -20, 9.5]], 'rekaF'); b.rura('armF', 'tyl', [[149, 96, -20, 9.5], [154, 114, -20, 10.5], [161, 133, -20, 7.5]], 'rekaF');
  b.rura('armF', 'tyl', [[161, 132, -20, 8], [167, 146, -20, 10]], 'rekaF');
  for (const p of [[[161, 148, -19, 4.8], [156, 157, -19, 4.2], [158, 167, -19, 1.5]], [[168, 150, -17, 4.8], [167, 162, -17, 4.2], [170, 173, -17, 1.5]], [[174, 146, -20, 4.8], [176, 158, -20, 3.6], [176, 166, -20, 1.5]]]) b.rura('armF', 'a', p, 'szponyF', { kon: [1, .5] });
  // --- nogi: udo, łydka, kopyto
  const noga = (p, mat, ob, uda, lyd, kop, z) => { b.rura(p, mat, uda.map(([x, y, r]) => [x, y, z, r]), ob, { kon: [1, .9] }); b.rura(p, mat, lyd.map(([x, y, r]) => [x, y, z + 2, r]), ob, { kon: [1, .5] }); b.rura(p, 'ciemne', kop.map(([x, y, r, rz]) => [x, y, z + 3, r, rz]), ob + '_kopyto', { kon: [.5, .12] }); };
  noga('legF', 'tyl', 'nogaF', [[113, 130, 17], [124, 152, 15.5], [133, 171, 11]], [[133, 171, 11], [134, 190, 10], [133, 208, 7.2]], [[133, 206, 8.4, 8], [137, 215, 11, 10], [140, 226, 14.5, 11]], -14);
  noga('legN', 'cialo', 'nogaN', [[72, 130, 18], [66, 152, 16.5], [60, 173, 12]], [[60, 173, 12], [50, 192, 11], [40, 208, 7.6]], [[40, 206, 8.8, 8], [38, 215, 11.5, 10], [36, 226, 15, 11]], 8);
  // --- tułów: biodra, beczkowata pierś, garb
  b.rura('torso', 'cialo', [[92, 126, 0, 24, 17], [91, 108, 0, 23, 17], [86, 82, 0, 36, 18], [82, 56, 0, 38, 18], [86, 45, 0, 24, 15]], 'tulow', { kon: [1, .7] });
  b.rura('torso', 'cialo', [[92, 44, 0, 15], [116, 42, 6, 12]], 'tulow'); b.kula('torso', 'cialo', [126, 62, -6], [17, 17, 12], 'tulow');
  // --- przepaska i pas
  b.szmata('cloth', 'szmata', [[92, 118, 16, 23], [94, 155, 15, 24], [95, 201, 14, 23]], 'szmata', { zeby: 2, glebia: 20, wypukle: 7 });
  b.rura('torso', 'metal', [[70, 120, 10, 5.4], [92, 125, 20, 6.4], [114, 118, 10, 5.4]], 'pas');
  // --- budzik w piersi: blacha, tarcza, obręcz i żebra, które ją trzymają
  b.kula('clock', 'e', [...TARCZA, 20], [R + 2, R + 2, 7], 'tarcza');
  b.platy('clock', 'metal', (u, v) => { const a = u * 2 * Math.PI, c = v * 2 * Math.PI, q = R + 3.5 + 4.8 * Math.cos(c); return [TARCZA[0] + q * Math.cos(a), TARCZA[1] + q * Math.sin(a), 23 + 5 * Math.sin(c)]; }, 'obrecz', 72, 14);
  for (const [p, o] of [[[[46, 84, 22, 6], [54, 84, 29, 5.4], [64, 80, 30, 2]], 1], [[[122, 69, 22, 6], [114, 70, 29, 5.4], [104, 69, 30, 2]], 3], [[[118, 88, 22, 6], [110, 86, 29, 5.4], [101, 81, 30, 2]], 4]]) b.rura('clock', 'kosc', p, 'zebro' + o, { kon: [1, .4] });
  // --- głowa: czaszka byka, pysk w prawo w dół, duże rogi
  b.rura('head', 'kosc', [[125, 36, 34, 13.5, 11], [131, 46, 36, 11, 10], [137, 59, 37, 7.6, 8]], 'czaszka', { kon: [1, .45] });
  b.rura('head', 'kosc', [[122, 56, 30, 4.4], [131, 66, 33, 4.4]], 'szczeka'); b.rura('head', 'kosc', [[119, 37, 43, 3], [128, 37.5, 47, 3.6], [136, 44, 45, 2.6]], 'czaszka');
  b.kula('head', 'oczodol', [139.5, 59, 44], [2.4, 3, 2], 'nos', 20);
  b.rura('head', 'a', [[119, 32, 34, 7.4], [106, 31, 35, 6.8], [99, 20, 35, 5], [106, 6, 35, 1.6]], 'rogN'); b.rura('head', 'a', [[134, 31, 30, 6.8], [147, 29, 29, 6.2], [153, 19, 29, 4.6], [148, 6, 29, 1.5]], 'rogF');
  b.kula('head', 'oczodol', [128.5, 44.5, 44.5], [6.4, 4.8, 3], 'oko', 30); b.kula('head', 'oko', [130, 45, 48], [3.6, 1.9, 2], 'oko', 30);
  // --- ręka bliższa: ciężki bark, przedramię, dłoń z trzema szponami
  b.kula('armN', 'cialo', [44, 50, 42], [18, 18, 15], 'rekaN'); b.rura('armN', 'cialo', [[42, 54, 43, 15], [33, 70, 44, 13.5], [27, 86, 45, 11]], 'rekaN');
  b.rura('armN', 'cialo', [[27, 86, 45, 11], [20, 104, 46, 13], [18, 121, 47, 9]], 'rekaN'); b.rura('armN', 'cialo', [[18, 120, 47, 9.4], [16, 134, 48, 12]], 'rekaN');
  for (const p of [[[8, 137, 47, 5.2], [3.5, 148, 47, 3.6], [4, 157, 47, 1.5]], [[16, 140, 50, 5.4], [13, 153, 51, 4.6], [17, 164, 51, 1.5]], [[24, 136, 47, 5.2], [28, 147, 47, 4.4], [26, 157, 47, 1.5]]]) b.rura('armN', 'a', p, 'rekaN', { kon: [1, .5] });
}, { dodatki, poza });
export const { REST, N } = S;
/** Cztery równe stopnie rozpadu (klatki 5–8), wspólne trzy dałyby dwie jednakowe. */
export const build = (t, i) => { const G = S.build(t, i); if (t === 'die' && i > 4) G.q.dis = [.3, .48, .68, .88][i - 5]; return G; };

/** Leżąca ręka w głębi i kałuża wystawałyby za kadr taśmy: upadek kończy się trochę bliżej środka. */
function poza(t, i, K) {
  if (t === 'idle') return { ...K, bells: [[[1, 0, 0], [0, 1, 1]]] };                          // kadr stania kończy się tuż nad dzwonami: garb oddycha pod nimi
  const d = t !== 'die' ? 0 : i === 3 ? -14 : i > 3 ? -34 : 0; if (!d) return K;
  return Object.fromEntries(Object.entries(K).map(([p, ms]) => [p, ms.map(([a, b]) => [[a[0], a[1], a[2] + d], b])]));
}

/** attack: ziarna czasu łukiem ze szponów do tarczy; die: odłamki tarczy i blaszki obręczy rozlatują się i spadają. */
function dodatki(t, i, { los, punkt, wh }) {
  const r = los(12), L = [];
  if (t === 'attack' && i >= 3) { const a = punkt(t, i, 'armN', 17, 150), c = punkt(t, i, 'clock', ...TARCZA); for (let k = 0; k < 8; k++) { const s = (i - 2) * .42 - k * .11, off = (r() - .5) * 12, d = 5 + 1.8 * r(); if (s < 0 || s > 1) continue; L.push({ m: k % 3 ? 'b' : 'c', at: [a[0] + (c[0] - a[0]) * s + off * .5, a[1] + (c[1] - a[1]) * s - 34 * Math.sin(Math.PI * s) + off, 92], r: [d * 1.15, d * .85, d * .85], kat: 40 * k }); } }
  if (t === 'die' && i >= 3) { const c = punkt(t, 3, 'clock', ...TARCZA), s = (i - 3) / 5; for (let k = 0; k < 15; k++) { const a = k / 15 * 2 * Math.PI + r() * .3, v = .35 + .75 * r(), d = 26 + v * (30 + 62 * Math.min(1, s * 1.6)), w = (6 + 3.4 * r()) * (1 - .3 * s), m = k % 5 === 4 ? 'c' : k % 5 === 2 ? 'd' : 'b';
      L.push({ m, at: [c[0] + Math.cos(a) * d, Math.min(wh[1] - 4 - 5 * v, c[1] + Math.sin(a) * d * .75 + 190 * s * s), 90], r: [w * 1.35, w * .72, w * .7], kat: a * 57.3 + (r() - .5) * 150 + Math.min(s, .6) * 500, lza: .75 }); } }
  return L;
}
