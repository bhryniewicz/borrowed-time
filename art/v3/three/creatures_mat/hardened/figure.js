// Zatwardziały (victim_hardened): Książę w szacie do ziemi – trójkąt szaty, kościany kołnierz, wysokie rogi, czaszka w prawo.
// Bryły w pozie dawnego sprite'a (px obrysu 163×231), ruch z pozy.json.
import { stwor } from '../_wspolne/stwor.mjs';

/** Dłoń: śródręcze i trzy szpony. */
function dlon(b, part, srod, szpony, ob, z) {
  b.rura(part, 'b', srod.map(([x, y, r]) => [x, y, z, r]), ob);
  szpony.forEach((p, i) => b.rura(part, 'b', p.map(([x, y, r]) => [x, y, z + (i === 1 ? 4 : 1), r]), ob, { kon: [1, .5] }));
}

/** Płat kołnierza między górną a dolną krawędzią (łamane o tej samej liczbie punktów), wypukły do widza. */
function plat(b, ob, gora, dol, z, g) {
  const na = (p, u) => { const n = p.length - 1, k = Math.min(n - 1, Math.floor(u * n)), t = u * n - k; return p[k].map((a, i) => a + (p[k + 1][i] - a) * t); };
  b.platy('torso', 'c', (u, v) => { const a = na(gora, u), d = na(dol, u); return [a[0] + (d[0] - a[0]) * v, a[1] + (d[1] - a[1]) * v, z + g * Math.sin(Math.PI * (v * .85 + .15)) * (1 - u * .6)]; }, ob, 36, 14);
}

// --- szata to nie spodnie: w ciosie, trafieniu i padaniu poły idą częściowo za przepaską i nie odrywają się od ziemi; leżące ciało opada na posadzkę
const H = 231, KOL = 0.62, miks = (a, b, t) => a.map((r, i) => r.map((v, j) => v + (b[i][j] - v) * t)), dol = (m, [x, y]) => m[1][0] * x + m[1][1] * y + m[1][2];
const w_dol = (m, d) => [m[0], [m[1][0], m[1][1], m[1][2] + d]], STOPA = { legN: [42, 231], legF: [140, 231] }, BARK = { armN: [54, 72], armF: [133, 82], head: [104, 52] };
function poza(t, i, K) {
  if (t === 'idle' || t === 'walk') return K;
  const R = { ...K };
  if (t !== 'die' || i < 4) {
    for (const n in STOPA) { const L = K[n].map((m, k) => miks(m, K.cloth[k], t === 'die' ? .5 : .35)); R[n] = [L[0], w_dol(L[1], Math.max(0, H - dol(L[1], STOPA[n])))]; }
    return R;
  }
  const T = K.torso[0], plask = (m) => [m[0], [m[1][0] * KOL, m[1][1] * KOL, m[1][2] * KOL + H * (1 - KOL)]];
  R.torso = K.torso.map(plask); R.cloth = K.cloth.map(plask); R.legN = K.legN.map(() => plask(T)); R.legF = K.legF.map(() => plask(T));
  R.armN = K.armN.map(() => K.torso.at(-1));
  for (const n in BARK) { const d = (1 - KOL) * (H - dol(K.torso.at(-1), BARK[n])); R[n] = R[n].map((m) => w_dol(m, d)); }
  return R;
}

export const { build, REST, N } = await stwor(import.meta.url, (b) => {
  // --- szata: podszewka w głębi, dwie poły rozchodzące się do ziemi, przedni pas
  b.rura('cloth', 'ciemne', [[99, 112, -22, 22, 6], [98, 165, -22, 34, 7], [97, 222, -22, 46, 8]], 'podszewka', { kon: [1, .05] });
  b.rura('legF', 'tyl', [[112, 106, -8, 17, 13], [122, 150, -8, 18, 15], [132, 196, -8, 21, 17], [139, 233, -8, 24, 18]], 'polaF', { kon: [1, .03] });
  b.rura('legN', 'cialo', [[85, 106, 4, 19, 15], [72, 150, 5, 23, 18], [56, 196, 6, 29, 20], [43, 233, 6, 36, 21]], 'polaN', { kon: [1, .03] });
  b.szmata('cloth', 'cialo', [[101, 112, 14, 15], [102, 165, 16, 18], [103, 226, 19, 20]], 'pas', { zeby: 2, glebia: 18, wypukle: 7 });
  // --- tułów
  b.rura('torso', 'cialo', [[100, 116, 2, 24, 17], [99, 98, 2, 23, 17], [97, 78, 1, 32, 19], [97, 64, 0, 31, 17]], 'tulow', { kon: [.3, .4] });
  b.rura('torso', 'c', [[78, 112, 14, 5], [100, 115, 21, 5.6], [122, 109, 13, 5]], 'rzemien');
  b.kula('torso', 'c', [101, 114, 27], [9.5, 10.5, 5], 'klamra'); b.kula('torso', 'oczodol', [101, 114, 32], [3.6, 4.4, 2], 'klamra');
  // --- kołnierz: dwa szerokie płaty schodzące ostro na pierś, stójka za głową
  b.rura('torso', 'c', [[72, 47, -16, 9, 5], [99, 52, -18, 15, 6], [126, 47, -16, 9, 5]], 'stojka');
  plat(b, 'kolN', [[95, 52], [77, 40], [57, 47], [40, 65]], [[93, 100], [77, 85], [62, 73], [40, 65]], 44, 9);
  plat(b, 'kolF', [[111, 52], [126, 42], [136, 54], [141, 71]], [[112, 99], [124, 88], [133, 79], [141, 71]], 18, 9);
  // --- głowa: wąska czaszka, żuchwa, wysokie rogi
  b.rura('head', 'kosc', [[103, 41, 46, 13, 12], [108, 50, 47, 10.5, 10], [113, 62, 48, 6.2, 7]], 'czaszka', { kon: [1, .5] });
  b.rura('head', 'kosc', [[98, 55, 42, 4.6], [108, 67, 45, 4.4]], 'szczeka');
  b.kula('head', 'oczodol', [115.5, 60, 55], [2.2, 3, 2], 'nos', 20);
  b.rura('head', 'a', [[98, 36, 48, 8], [85, 29, 47, 7.4], [78, 15, 46, 5.2], [72, 1.6, 46, 1.5]], 'rogN');
  b.rura('head', 'a', [[111, 35, 42, 7.2], [125, 28, 41, 6.6], [132, 15, 41, 4.8], [139, 1.6, 41, 1.5]], 'rogF');
  b.kula('head', 'oczodol', [107, 46, 57], [6, 4.8, 3], 'oko', 25); b.kula('head', 'oko', [108, 46.5, 60], [3.6, 2, 2], 'oko', 25);
  // --- ręka bliższa: rękaw rozszerzony jak dzwon, w środku ciemno, blada dłoń
  b.rura('armN', 'cialo', [[58, 69, 28, 15], [47, 92, 30, 14], [39, 112, 31, 17], [32, 130, 32, 21]], 'rekawN', { kon: [1, .05] });
  b.rura('armN', 'ciemne', [[32, 128, 31, 17], [30, 135, 31, 18]], 'wlotN', { kon: [.1, .2] });
  dlon(b, 'armN', [[31, 126, 8], [24, 148, 10.5]], [[[16, 150, 5], [6, 164, 4.6], [9, 180, 1.6]], [[23, 154, 5.2], [18, 171, 4.8], [22, 186, 1.6]], [[31, 148, 5], [36, 160, 4.6], [32, 172, 1.6]]], 'dlonN', 36);
  // --- ręka dalsza
  b.rura('armF', 'tyl', [[130, 74, -20, 13], [138, 96, -20, 12], [143, 116, -20, 13], [146, 136, -20, 16]], 'rekawF', { kon: [1, .05] });
  b.rura('armF', 'ciemne', [[146, 134, -21, 13], [147, 140, -21, 14]], 'wlotF', { kon: [.1, .2] });
  dlon(b, 'armF', [[146, 132, 7], [150, 152, 8.5]], [[[144, 155, 4.6], [140, 167, 4.2], [144, 178, 1.5]], [[150, 157, 4.8], [151, 171, 4.4], [148, 183, 1.5]], [[156, 153, 4.6], [160, 166, 4], [156, 177, 1.4]]], 'dlonF', -17);
}, { poza });
