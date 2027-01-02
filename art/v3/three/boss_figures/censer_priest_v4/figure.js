// Kapelan zakładowy v4 – z ilustracji autora (boss_splash_censer_priest). Punkty mierzone na ilustracji 1672×941; stopy = y 890, oś ciała x = 850.
// build(taśma, klatka) składa figurę z POZY (ruch.js): koło zębate → płaszcz z ogonami → czarna szata → ręce, berło → kołnierz, kaptur → kadzielnica.
import { make, M } from './parts.js';
import { pose, TAPES, REST, POSE } from './ruch.js'; export { TAPES, REST, POSE, pose };
const K = .01357, CX = 850, FY = 890;
export function build(name, i) {
  const q = pose(name, i), G = make(), { ribbon, bone, ringp, poly, ball, lathe, link } = G; G.tear = q.tear; G.q = q;
  const bend = (x, y) => { const h = Math.max(0, y) / 8, k = Math.min(1.3, h), f = q.fall; y = (y - q.crouch * Math.min(1, h * 1.1) + q.breath * Math.max(0, h - .6)) * (1 - .86 * f); return [x * (1 + f * (.16 - .20 * h)) + (q.dx + q.lean * k * k) * (1 - f * .4) + q.burst * .08 * x, y]; };
  const P = (px, py, z = 0) => [...bend((px - CX) * K, (FY - py) * K), z];
  const R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...P(x, y, z + dz), l * K, w * K]), B = (z, ...r) => r.map(([x, y, w, dz = 0]) => [...P(x, y, z + dz), w * K]);
  const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1], C = Math.cos(a), S = Math.sin(a); return [c[0] + x * C - y * S, c[1] + x * S + y * C, ...p.slice(2)]; };
  const wv = (k, a = 1, sw = 0, side = 0) => (u) => { const lx = side < 0 ? q.legL : side > 0 ? q.legR : (q.legL + q.legR) * .5, ly = side < 0 ? q.upL : side > 0 ? q.upR : 0, w = u * u * (1 - q.fall), s = q.live * Math.sin(u * 4.5 - q.ph + k) * q.amp * a * u * 2.2 + sw * u * u + q.burst * u * .5 * Math.sin(k * 2.4 + 1); return [s + lx * w, q.burst * u * .2 + ly * w * w, .05 * Math.sin(u * 6 + k)]; };
  const tl = (k, a) => (u) => [q.tail * u * u * .5 * a, (q.live * Math.sin(u * 5 - q.ph + k) * .16 * u + q.tail * u * u * .5 * a + q.burst * u * .5) * (1 - q.fall), 0];

  // --- koło zębate za głową: obręcz z zębami i sześć cienkich ramion; w śmierci spada samo i staje oparte za szatą
  const WC = q.drop ? [q.wheelX, q.wheelY, -2.6] : P(842, 196, -2.6), WR = 1.60;
  ringp(M.wheel, WC, WR, WR - .34, { th: .16, bev: .05, rz: q.wheel });
  const spin = (r, h, z) => [WC[0] + Math.cos(h + q.wheel) * r, WC[1] + Math.sin(h + q.wheel) * r, WC[2] + z];
  for (let k = 0; k < 12; k++) { const h = (k + .5) / 12 * 6.28319; bone(M.wheel, [[...spin(WR - .12, h, .08), .15], [...spin(WR + .12, h, .08), .15], [...spin(WR + .27, h, .08), .12]], { nu: 10, seed: k }); }
  for (let k = 0; k < 6; k++) { const h = k / 6 * 6.28319; bone(M.wheel, [[...spin(.2, h, 0), .085], [...spin(WR * .5, h, 0), .075], [...spin(WR - .2, h, 0), .085]], { nu: 14, seed: k }); }
  ringp(M.wheel, [WC[0], WC[1], WC[2] + .12], .34, .12, { th: .1, bev: .04 });
  // obręcz na lewym barku
  link(M.iron, P(712, 262, -1.9), 27 * K, 40 * K, .12, { rz: .12 + q.tail * .15 });

  // --- płaszcz: ciemny tył, wielki płat w lewo i ogony odwiane do tyłu, prawy płat z ogonem
  const hem = q.hem;
  ribbon(M.back, R(-1.7, [850, 300, 100], [842, 520, 150], [820, 720, 235], [812, 884, 285]), { bulge: .3, fold: .16, folds: 6, seed: 3, tear: .45, wave: wv(0, .6, hem * .6), nu: 120, nv: 70 });
  ribbon(M.cape, R(-1.5, [650, 560, 46], [560, 655, 50], [470, 690, 40], [400, 672, 25], [352, 628, 7]), { bulge: .34, fold: .12, folds: 2.5, seed: 6, tear: .55, wave: tl(0, 1.2) });
  ribbon(M.back, R(-1.55, [640, 690, 44], [560, 770, 44], [480, 812, 32], [412, 812, 10]), { bulge: .3, fold: .12, folds: 2, seed: 7, tear: .55, wave: tl(1.3, 1) });
  ribbon(M.cape, R(-1.1, [765, 320, 58], [712, 480, 88], [645, 680, 120], [575, 880, 122]), { bulge: .46, fold: .20, folds: 4, seed: 11, tear: .7, wave: wv(1, .7, hem, -1) });
  ribbon(M.cape, R(-1.3, [1040, 610, 34], [1100, 700, 36], [1160, 770, 26], [1206, 832, 7]), { bulge: .3, fold: .10, folds: 2, seed: 8, tear: .5, wave: tl(2.1, -.6) });
  ribbon(M.cape, R(-1.0, [940, 330, 50], [985, 500, 68], [1030, 690, 84], [1072, 880, 78]), { bulge: .42, fold: .18, folds: 3.5, seed: 12, tear: .65, wave: wv(2, .7, hem, 1) });
  // --- czarna szata w środku i dwa winne pasy od kołnierza do ziemi
  ribbon(M.robe, R(-.7, [858, 320, 84], [858, 500, 92], [850, 700, 138], [845, 886, 176]), { bulge: .42, fold: .16, folds: 5, seed: 15, tear: .3, wave: wv(3, .5, hem), nu: 120, nv: 70 });
  ribbon(M.robe, R(-.35, [842, 470, 20], [828, 640, 38], [812, 780, 50], [802, 884, 46]), { bulge: .26, fold: .10, folds: 1.5, seed: 16, tear: .5, wave: wv(4, .6, hem, -1) });
  ribbon(M.robe, R(-.35, [905, 520, 18], [918, 660, 34], [930, 790, 42], [940, 886, 38]), { bulge: .24, fold: .10, folds: 1.5, seed: 17, tear: .5, wave: wv(5, .6, hem, 1) });
  ribbon(M.cape, R(-.15, [800, 318, 30], [782, 470, 36], [735, 660, 42], [668, 882, 44]), { bulge: .30, fold: .11, folds: 1.5, seed: 18, tear: .55, wave: wv(6, .7, hem, -1) });
  ribbon(M.cape, R(-.15, [922, 330, 26], [950, 490, 30], [985, 680, 36], [1012, 884, 38]), { bulge: .28, fold: .11, folds: 1.5, seed: 19, tear: .55, wave: wv(7, .7, hem, 1) });

  // --- lewa ręka: szeroki rękaw ze strzępami i szpony
  const SL = P(752, 352), EL = P(640, 462), TL = turn(SL, q.armL), FL = (p) => TL(turn(EL, q.foreL)(p));
  [[640, 430, 622, 540, 606, 640, 30], [590, 470, 566, 560, 548, 628, 24], [692, 420, 678, 560, 664, 690, 32]].forEach(([x0, y0, x1, y1, x2, y2, w], k) => { const o0 = TL(P(x0, y0)); ribbon(k === 1 ? M.cape : M.back, R(-.05 + k * .1, [x0, y0, w], [x1, y1, w * 1.1], [x2, y2, w * .35]).map((p) => turn(o0, -q.armL * .8)(TL(p))), { bulge: .2, fold: .11, folds: 2, seed: 30 + k, tear: .7, wave: wv(k + 1, 1.2), nu: 70, nv: 24 }); });
  bone(M.skin, B(.45, [600, 496, 25], [552, 516, 22], [512, 514, 24], [484, 508, 17]).map(FL), { knuckle: .12, seed: 1 });
  [[[[500, 500], [466, 494], [438, 510], [420, 546]], 1], [[[492, 512], [462, 520], [442, 546], [438, 584]], 1.05], [[[500, 524], [480, 544], [470, 574], [474, 606]], .95], [[[524, 528], [520, 556], [504, 578], [484, 586]], .9]].forEach(([f, w], k) => { const c0 = P(...f[0]); bone(M.skin, f.map((p, j) => FL(turn(c0, q.curlL * j * .4)([...P(p[0], p[1], .6 + k * .08), [13, 11, 9, 1.8][j] * K * w]))), { knuckle: .32, seed: k + 2 }); });
  ribbon(M.cape, R(.5, [772, 340, 50], [706, 392, 58], [640, 448, 60], [585, 492, 52], [548, 516, 38]).map((p, j) => j > 2 ? FL(p) : TL(p)), { bulge: .48, fold: .20, folds: 3.5, seed: 40, tear: .7 });

  // --- prawa ręka trzyma berło
  const SR = P(962, 360), ER = P(1020, 470), TR = turn(SR, q.armR), FR = (p) => TR(turn(ER, q.foreR)(p)), H = FR(P(1068, 540, 0));
  ribbon(M.back, R(-.1, [1000, 440, 32], [1012, 560, 34], [1008, 690, 12]).map(TR), { bulge: .2, fold: .11, folds: 2, seed: 34, tear: .7, wave: wv(3, 1.1), nu: 70, nv: 24 });
  let sr = q.staffR, SO = [H[0], H[1]]; const foot = (880 - 540) * K; if (q.plant > .5) SO[1] = .12 + q.staffY + foot * Math.cos(sr);
  if (q.staffF) { const f = [2.75 + .9 * q.staffF, .30]; sr = q.staffF; SO = [f[0] - foot * Math.sin(sr), f[1] + foot * Math.cos(sr)]; }
  const s = (x, y, z = .9) => { const a = (x - 1066) * K, b = (540 - y) * K; return [SO[0] + a * Math.cos(sr) - b * Math.sin(sr), SO[1] + a * Math.sin(sr) + b * Math.cos(sr), q.staffF ? 2.4 + z * .3 : z]; }, sb = (...p) => p.map(([x, y, w]) => [...s(x, y), w * K]);
  bone(M.iron, sb([1066, 880, 7], [1066, 860, 13], [1066, 640, 13], [1066, 430, 14], [1066, 260, 14], [1066, 222, 12]), { nu: 60 });
  bone(M.iron, sb([1066, 232, 9], [1066, 214, 19], [1066, 192, 12], [1066, 162, 1.5]), { nu: 30 });                                   // grot
  const sl = (x, y, rx, ry, r, o = 0, z = .78) => link(M.iron, s(x, y, z), rx * K, ry * K, r * K, { rz: sr + o });
  sl(1066, 266, 46, 46, 9); sl(1106, 372, 30, 38, 8.5); sl(992, 350, 17, 52, 8, 0, .1);   // lewa obręcz za rękawem
  bone(M.iron, sb([980, 300, 12], [1020, 297, 13], [1066, 297, 15], [1112, 304, 11]), { nu: 30 }); bone(M.iron, sb([1034, 418, 12], [1066, 416, 18], [1100, 412, 11]), { nu: 24 }); bone(M.iron, sb([990, 400, 9], [1026, 404, 10], [1066, 412, 11]), { nu: 24 });
  { const top = s(1082, 452, .8), C0 = [[1082, 452], [1104, 480], [1120, 516], [1124, 556], [1112, 592], [1092, 614]].map(([x, y]) => turn(top, q.hang * .6 - sr * .6)(s(x, y, .8)));                // łańcuch berła
    for (let j = 0; j < C0.length - 1; j++) { const a = C0[j], c = C0[j + 1]; link(M.chain, [(a[0] + c[0]) / 2, (a[1] + c[1]) / 2, a[2] + (j % 2) * .05], .10, Math.hypot(c[0] - a[0], c[1] - a[1]) * .52, .058, { rz: Math.atan2(-(c[0] - a[0]), c[1] - a[1]), edge: j % 2 }); } }
  const hd = (x, y, z) => { const a = (x - 1066) * K, b = (540 - y) * K, k = q.staffF ? 0 : 1; return [H[0] + a * Math.cos(sr * k) - b * Math.sin(sr * k), H[1] + a * Math.sin(sr * k) + b * Math.cos(sr * k), z]; };
  bone(M.skin, [[...FR(P(1012, 500, .7)), 24 * K], [...FR(P(1044, 526, .8)), 25 * K], [...hd(1052, 540, .85), 23 * K]], { seed: 9, nu: 30 });
  [-22, -7, 8, 22].forEach((d, k) => bone(M.skin, [[...hd(1044, 538 + d, 1.0), 9 * K], [...hd(1062, 534 + d, 1.28), 9.5 * K], [...hd(1082, 539 + d, 1.16), 8 * K], [...hd(1088, 544 + d, .95), 5 * K]], { seed: 10 + k, nu: 24 }));
  ribbon(M.cape, R(.62, [945, 342, 46], [985, 392, 54], [1014, 452, 52], [1034, 506, 42], [1046, 540, 26]).map((p, j) => j > 2 ? FR(p) : TR(p)), { bulge: .5, fold: .20, folds: 3, seed: 41, tear: .6 });

  // --- barki, kołnierz-łańcuch
  ribbon(M.back, R(.3, [862, 276, 62], [860, 330, 100], [860, 400, 96], [858, 460, 70]), { bulge: .2, fold: .12, folds: 4, seed: 49, tear: .35 });
  ribbon(M.cape, R(.75, [868, 272, 24], [806, 292, 42], [752, 330, 46], [706, 384, 30]).map((p, j) => j > 2 ? TL(p) : p), { bulge: .36, fold: .16, folds: 2.5, seed: 42, tear: .6 });
  ribbon(M.cape, R(.72, [872, 280, 22], [926, 300, 38], [968, 340, 42], [1000, 394, 26]).map((p, j) => j > 2 ? TR(p) : p), { bulge: .34, fold: .16, folds: 2.5, seed: 43, tear: .6 });
  bone(M.collar, B(1.15, [758, 276, 15, -.5], [780, 306, 18], [830, 338, 20, .25], [888, 352, 21, .35], [936, 334, 19, .1], [968, 300, 15, -.5]), { knuckle: .22, seed: 5, nu: 90 });

  // --- kaptur: wysoki szpic, ciemna szpara i żar oczu
  const HP = P(866, 318), kh = 1.14, th = (x, y, z) => { const o = turn(HP, q.headR)([HP[0] + (x - 866) * K * kh, HP[1] + (318 - y) * K * kh, z]); o[0] += q.headX; o[1] += q.headY; return o; }, hr = (z, ...r) => r.map(([x, y, l, w = l]) => [...th(x, y, z), l * K * kh, w * K * kh]);
  ribbon(M.hood, hr(1.25, [884, 116, 3], [874, 158, 20], [864, 204, 36], [860, 250, 45], [862, 300, 54], [864, 326, 44]), { bulge: .62, fold: .05, folds: 1.5, seed: 47, tear: .12, nu: 110, nv: 60 });
  const pl = (mat, pts, z, o = {}) => poly(mat, pts.map(([x, y]) => th(x, y, 0).slice(0, 2)), [0, 0, z], { th: .03, bev: 0, ...o });
  pl(M.void, [[838, 206], [858, 196], [884, 198], [900, 210], [902, 238], [892, 268], [874, 292], [856, 272], [842, 240]], 1.98);
  ribbon(M.hood, hr(1.5, [836, 204, 8], [866, 190, 10], [906, 206, 8]), { bulge: .42, fold: 0, seed: 48, nu: 40, nv: 16 });      // daszek nad oczami
  pl(M.eyes, [[843, 215], [856, 219], [869, 227], [868, 233], [854, 229], [844, 222]], 2.08); pl(M.eyes, [[876, 227], [887, 220], [899, 217], [898, 224], [888, 230], [877, 233]], 2.08);

  // --- kadzielnica na łańcuchu z kołnierza: dwa odcinki, czasza wisi na końcu
  const dir = (p, a, l) => [p[0] + Math.sin(a) * l, p[1] - Math.cos(a) * l], top = P(888, 354), L1 = 1.0, L2 = .85;
  let a1 = q.c1, a2 = q.c2, a3 = q.c3, m1 = dir(top, a1, L1), c = dir(m1, a2, L2);
  if (q.free >= 0) { const t = q.free / 14, T = .5, y0 = c[1], ye = 1.05, u = t / T, y = u < 1 ? y0 + (ye - y0) * u * u : ye + (t < T + .2 ? .5 * 4 * (t - T) / .2 * (1 - (t - T) / .2) : t < T + .32 ? .12 * 4 * (t - T - .2) / .12 * (1 - (t - T - .2) / .12) : 0), e = Math.min(1, t / .95), w = 1 - (1 - e) ** 2;   // spada, odbija się, leży na boku
    c = [c[0] + (2.75 - c[0]) * w, y]; a3 = a3 * (1 - Math.min(1, u)) + 1.42 * Math.min(1, u * u) + (u > 1 ? .22 * Math.exp(-(t - T) * 7) * Math.sin((t - T) * 22) : 0); c[1] = Math.max(c[1], 2.98 * Math.max(0, Math.cos(a3)) + .95 * Math.abs(Math.sin(a3)) + .05); a1 = q.c1 * Math.exp(-t * 2); m1 = dir(top, a1, L1 * .8); }
  const pts = q.free >= 0 ? [[top, m1], [dir(c, a3 + 3.0, .9), c]] : [[top, m1], [m1, c]];
  for (const [p, e] of pts) for (let j = 0; j < 4; j++) { const f = (v) => [p[0] + (e[0] - p[0]) * v, p[1] + (e[1] - p[1]) * v], a = f(j / 4), b = f((j + 1) / 4), l = Math.hypot(b[0] - a[0], b[1] - a[1]); link(M.chain, [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2, (p === top ? 2.0 - 1.3 * q.fall : 2.0) + (j % 2) * .06], .085, l * .56, .055, { rz: Math.atan2(-(b[0] - a[0]), b[1] - a[1]), edge: j % 2 }); }
  const cz = 2.2, cs = .98, d = (x, y) => [c[0] + (x * Math.cos(a3) - y * Math.sin(a3)) * cs, c[1] + (x * Math.sin(a3) + y * Math.cos(a3)) * cs], LT = (mat, prof, o = {}) => lathe(mat, prof.map(([r, y]) => [r * cs, y * cs]), [...c, cz], { rz: a3, tilt: -.10, ...o });
  link(M.censer, [...d(0, -.06), cz + .05], .10, .13, .05, { rz: a3 });
  LT(M.censer, [[.02, -.14], [.15, -.18], [.22, -.28], [.16, -.38], [.30, -.46], [.40, -.56], [.33, -.64], [.44, -.74], [.58, -.90], [.68, -1.04], [.70, -1.12], [.5, -1.14]]);      // pokrywa w trzech stopniach
  LT(M.ember, [[.10, -1.08], [.56, -1.12], [.62, -1.40], [.58, -1.70], [.10, -1.72]]);                                                                                          // żar
  for (const h of [-.95, -.32, .32, .95]) bone(M.censer, [[...d(.68 * Math.sin(h), -1.06), cz + .72 * Math.cos(h), .075], [...d(.72 * Math.sin(h), -1.40), cz + .76 * Math.cos(h), .075], [...d(.74 * Math.sin(h), -1.74), cz + .78 * Math.cos(h), .075]], { nu: 12 });
  LT(M.censer, [[.5, -1.64], [.84, -1.66], [.94, -1.74], [.92, -1.84], [.80, -1.88], [.80, -2.06], [.68, -2.28], [.44, -2.48], [.20, -2.58], [.16, -2.66], [.25, -2.76], [.14, -2.90], [.02, -3.12]]);     // czasza
  const eye = d(0, -1.40), mouth = d(0, -.62); G.spots = [eye[0], eye[1], a3, mouth[0], mouth[1]];
  // krew: krople po łuku z piersi do tyłu
  for (let k = 0; k < 14; k++) { const g = (n) => ((k * n + 5) % 14) / 13, t = q.blood / 24, h = 1.75 + g(5) * 2.0, V = 5 + g(3) * 11, vx = V * Math.cos(h), c0 = P(810 + 50 * g(3), 400 + 100 * g(9)), D = (x) => { const u = Math.max(0, x); return [c0[0] + vx * u * (1 - u * .6), c0[1] + V * Math.sin(h) * u - 26 * u * u, 3.4]; };
    const a = D(t - .034), e = D(t + .004), w = (.040 + .045 * g(9)) * (q.blood >= 0 && e[1] > .1 ? 1 : 0); bone(M.blood, [[...a, w * .1], [...D(t - .018), w * .6], [...D(t - .004), w * 1.25], [...e, w * .3]], { seed: k, nu: 10, nv: 8 }); }
  if (q.fall) for (const m of G.L) for (let i = 1; i < m.pos.length; i += 3) if (m.pos[i] < -.1) m.pos[i] = -.1 + (m.pos[i] + .1) * .08;   // posadzka
  return G;
}
