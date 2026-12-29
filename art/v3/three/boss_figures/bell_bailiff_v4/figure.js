// Komornik z dzwonami v4 – z ilustracji autora (boss_splash_bell_bailiff). Punkty mierzone na wycinku (480,0)-(1420,941) ilustracji; stopy = y 1070.
// build(taśma, klatka) składa figurę z POZY (ruch.js): dół szaty -> tułów -> barki -> ręce, głowa, tablica; dzwony wiszą jeden na drugim.
import { make, M, at } from './parts.js';
import { pose, TAPES, REST, POSE } from './ruch.js'; export { TAPES, REST, POSE, pose };
const K = .01047, CX = 430, FY = 1070;
export function build(name, i) {
  const q = pose(name, i), G = make(), { ribbon, bone, plate, ringp, poly, ball, lathe, link, arc } = G; G.tear = q.tear; G.q = q;
  const bend = (x, y) => { const h = Math.max(0, y) / 8, k = Math.min(1.3, h); const f = q.fall; y = (y - q.crouch * Math.min(1, h * 1.1) + q.breath * Math.max(0, h - .6)) * (1 - .85 * f); return [x * (1 + f * (.34 - .30 * h)) + (q.dx + q.lean * k * k) * (1 - f * .4) + q.burst * .1 * x, y]; };   // fall: szata zapada się i rozlewa
  const P = (px, py, z = 0) => [...bend((px - CX) * K, (FY - py) * K), z];
  const R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...P(x, y, z + dz), l * K, w * K]);           // szerokości w px ilustracji
  const B = (z, ...r) => r.map(([x, y, w, dz = 0]) => [...P(x, y, z + dz), w * K]);
  const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1], C = Math.cos(a), S = Math.sin(a); return [c[0] + x * C - y * S, c[1] + x * S + y * C, ...p.slice(2)]; };
  const id = (p) => p, wv = (k, a = 1, sw = 0, side = 0) => (u) => { const lx = side < 0 ? q.legL : side > 0 ? q.legR : (q.legL + q.legR) * .5, ly = side < 0 ? q.upL : side > 0 ? q.upR : 0, w = u * u * (1 - q.fall); const s = q.live * Math.sin(u * 4.5 - q.ph + k) * q.amp * a * u * 2.2 + sw * u * u + q.burst * u * .5 * Math.sin(k * 2.4 + 1); return [s + lx * w, q.burst * u * .2 + ly * w * w, .05 * Math.sin(u * 6 + k)]; };

  // --- tablica na plecach: żelazna rama, ciemne pole z różową łuną, trzy trzpienie, z prawej drugi słup i dwa ogniwa-uchwyty
  const rigid = (ax, ay, c) => (x, y, z = 0) => [c[0] + (x - ax) * K, c[1] + (ay - y) * K, z];                // bryła sztywna zaczepiona w punkcie ciała
  const BP = P(440, 470); if (q.slab) BP[1] = q.slabY; const PB = rigid(440, 470, BP), TB = (p) => { const o = turn(BP, q.boardR)(p); o[0] += q.boardX; o[1] += q.boardY; return o; }, b = (x, y, z) => TB(PB(x, y, z));
  const quad = (mat, pts, z, o = {}) => { const v = pts.map(([x, y]) => b(x, y, 0)); poly(mat, v.map((p) => [p[0], p[1]]), [0, 0, z], { th: .1, bev: .02, ...o }); };
  quad(M.panel, [[238, 60], [556, 32], [590, 430], [250, 430]], -3.0);
  const nick = (x0, y0, x1, y1, w, n, sd) => { const A = [], Z = [], L = Math.hypot(x1 - x0, y1 - y0), nx = -(y1 - y0) / L, ny = (x1 - x0) / L; for (let j = 0; j <= n; j++) { const u = j / n, f = (s) => w * (1 + .16 * Math.sin(j * 2.7 + sd + s * 3) + .10 * Math.sin(j * 5.1 + sd)); A.push([x0 + (x1 - x0) * u + nx * f(1), y0 + (y1 - y0) * u + ny * f(1)]); Z.push([x0 + (x1 - x0) * u - nx * f(-1), y0 + (y1 - y0) * u - ny * f(-1)]); } return [...A, ...Z.reverse()]; };
  quad(M.iron, [[588, 208], [656, 212], [672, 330], [692, 520], [616, 520], [600, 330]], -3.25, { th: .2, bev: .05 });               // drugi słup
  quad(M.iron, nick(234, 40, 256, 440, 15, 13, 1), -2.85, { bev: .05 }); quad(M.iron, nick(562, 14, 600, 440, 17, 13, 2), -2.85, { bev: .05 }); quad(M.iron, nick(218, 48, 578, 16, 17, 13, 3), -2.75, { bev: .05 });
  [[352, 32, 14], [425, 26, 17], [544, 14, 15]].forEach(([x, y, w]) => { bone(M.iron, [[...b(x, y, -2.7), w * K], [...b(x - 1, y - 22, -2.7), w * K * .92], [...b(x - 2, y - 36, -2.7), w * K * .8]], { nu: 14 }); });
  [[232, 46], [290, 41], [390, 32], [484, 24], [564, 18], [238, 120], [242, 200], [246, 275], [570, 95], [577, 170]].forEach(([x, y]) => ball(M.iron, b(x, y, -2.62), [.062, .062, .07]));
  const big = (x, y, w, h, a, k) => { const c = b(x - w, y - h * .6, -2.95), TT = turn(c, a), p = TT(b(x, y, -2.95)); link(M.iron, p, w * K, h * K, .105, { rz: q.boardR + a + k }); };
  big(618, 164, 27, 50, q.link1, -.03); big(732, 428, 29, 58, q.link2, -.05);
  bone(M.iron, [[...b(668, 372, -3.0), .11], [...b(706, 376, -3.0), .10]], {}); bone(M.iron, [[...b(572, 122, -3.0), .11], [...b(596, 126, -3.0), .10]], {});

  // --- szata: szeroki dzwon materii do ziemi, z ciemnym środkiem
  const hem = q.hem;
  ribbon(M.back, R(-1.2, [430, 330, 120], [430, 560, 130], [440, 780, 228], [448, 960, 326], [450, 1070, 350]), { bulge: .3, fold: .16, folds: 6, seed: 3, tear: .45, wave: wv(0, .6, hem * .6), nu: 120, nv: 70 });
  [[395, 560, 326, 760, 218, 930, 138, 1078, 60, 11], [470, 560, 566, 760, 676, 930, 760, 1078, 62, 12]].forEach(([a, c, d, e, f, g, h, j, w, s], k) =>
    ribbon(M.cloth, R(-.75, [a, c, w * .6], [d, e, w * 1.05], [f, g, w * 1.35], [h, j, w * 1.25]), { bulge: .42, fold: .16, folds: 4, seed: s, tear: .8, wave: wv(k, .6, hem, k ? 1 : -1) }));
  ribbon(M.cloth, R(-.5, [370, 540, 34], [343, 740, 52], [290, 920, 70], [244, 1082, 66]), { bulge: .34, fold: .14, folds: 2.5, seed: 13, tear: .55, wave: wv(2, .6, hem, -1) });
  ribbon(M.cloth, R(-.45, [505, 560, 34], [544, 740, 52], [602, 920, 70], [650, 1084, 66]), { bulge: .34, fold: .14, folds: 2.5, seed: 14, tear: .55, wave: wv(3, .6, hem, 1) });
  ribbon(M.back, R(-.55, [430, 560, 60], [425, 780, 66], [420, 950, 78], [418, 1072, 76]), { bulge: .1, fold: .12, folds: 4, seed: 15, tear: .3, wave: wv(4, .5, hem) });
  ribbon(M.cape, R(-.2, [536, 420, 18], [548, 600, 24], [594, 760, 28], [668, 920, 29], [728, 1060, 17]), { bulge: .24, fold: .09, folds: 1.5, seed: 16, tear: .7, wave: wv(5, .7, hem, 1) });     // jasna fałda od barku do ziemi
  ribbon(M.cloth, R(-.2, [356, 560, 10], [320, 720, 22], [240, 890, 26], [164, 1050, 15]), { bulge: .22, fold: .09, folds: 1.5, seed: 17, tear: .8, wave: wv(6, .7, hem, -1) });
  // --- czerwony, poszarpany pas pod dzwonami
  ribbon(M.red, R(.05, [418, 610, 26], [412, 700, 34], [408, 790, 37], [405, 880, 33], [402, 965, 22]), { bulge: .16, fold: .10, folds: 2, seed: 18, tear: .85, wave: wv(7, .8, q.loin) });
  ribbon(M.back, R(.02, [424, 500, 40], [424, 600, 52], [422, 662, 50], [420, 700, 40]), { bulge: .26, fold: .10, folds: 3, seed: 22, tear: .7 });                 // szmata w pasie zakrywa początek czerwonego pasa
  // --- tułów
  ribbon(M.back, R(-.35, [420, 330, 120], [420, 450, 112], [425, 570, 88], [428, 680, 74]), { bulge: .35, fold: .13, folds: 5, seed: 19, tear: .1 });
  ribbon(M.cloth, R(.02, [360, 380, 44], [368, 480, 42], [378, 580, 32], [386, 690, 14]), { bulge: .26, fold: .12, folds: 2.5, seed: 20, tear: .6 });
  ribbon(M.cloth, R(.02, [520, 370, 44], [518, 480, 42], [508, 590, 32], [500, 700, 14]), { bulge: .26, fold: .12, folds: 2.5, seed: 21, tear: .6 });

  // --- lewa ręka (uniesiona): bark -> łokieć -> szpon; z rękawa zwisają strzępy
  const SL = P(270, 370), EL = P(140, 400), TL = turn(SL, q.armL), FL = (p) => TL(turn(EL, q.foreL)(p)), hangL = (k) => (p, u) => p;
  const strips = (T, S, mat2, z, piv, a) => S.forEach(([x0, y0, x1, y1, x2, y2, w], k) => { const sw = -a * .8; const Q = R(z + (k % 3) * .13, [x0, y0, w * 1.0], [(x0 + x1) / 2, (y0 + y1) / 2, w * 1.15], [x1, y1, w], [x2, y2, w * .34]).map((p, j) => { const o = T(p), o0 = T(P(x0, y0)); return turn(o0, sw * (j ? 1 : 0))(o); }); ribbon(k % 2 ? M.cloth : mat2, Q, { bulge: .2, fold: .11, folds: 2, seed: 30 + k + z * 7, tear: .72, wave: wv(k + 1, 1.2), nu: 70, nv: 24 }); });
  strips(TL, [[118, 390, 100, 500, 95, 590, 19], [140, 395, 124, 590, 120, 715, 26], [185, 400, 176, 600, 178, 765, 32], [225, 400, 214, 540, 214, 645, 27], [262, 395, 254, 545, 252, 660, 24], [296, 400, 288, 520, 276, 610, 24]], M.back, -.1, EL, q.armL);
  const hand = (T, cu, wr, F, rs) => { bone(M.skin, wr.map(T), { knuckle: .12, seed: 1 });
    F.forEach((f, k) => { const c0 = P(f[0][0], f[0][1]); bone(M.skin, f.map((p, j) => T(turn(c0, cu * (f.s || 1) * j * .45)([...P(p[0], p[1], .55 + k * .07), rs[j] * K * (f.w || 1)]))), { knuckle: .34, seed: k + 2 }); }); };
  const F = (a, s = 1, w = 1) => Object.assign(a, { s, w });
  hand(FL, -q.curlL, B(.35, [150, 400, 27], [116, 362, 24], [92, 322, 18], [82, 294, 17], [76, 272, 23], [74, 252, 15]),
    [F([[58, 268], [39, 258], [40, 226], [54, 198], [72, 184]], 1, .9), F([[70, 256], [65, 226], [74, 200], [90, 186], [111, 175]], 1, 1.05), F([[84, 258], [94, 232], [108, 216], [120, 208], [135, 207]], 1, .95), F([[92, 278], [116, 280], [134, 268], [141, 252], [143, 233]], -1, 1)], [12.5, 10, 9, 7, 1.6]);
  ribbon(M.cloth, R(.5, [300, 352, 50], [235, 372, 50], [178, 396, 46], [128, 382, 36], [100, 350, 24]).map((p, j) => j > 2 ? FL(p) : TL(p)), { bulge: .4, fold: .20, folds: 3.5, seed: 40, tear: .8 });      // rękaw
  // --- prawa ręka (opuszczona, ogromny jasny rękaw z garbu barku)
  const SR = P(580, 320), ER = P(705, 500), TR = turn(SR, q.armR), FR = (p) => TR(turn(ER, q.foreR)(p));
  strips(TR, [[600, 390, 610, 540, 604, 660, 30], [636, 440, 644, 600, 640, 700, 26], [664, 470, 672, 640, 672, 752, 24], [700, 520, 700, 610, 700, 668, 15]], M.back, -.25, ER, q.armR);
  hand(FR, q.curlR, B(.3, [728, 520, 30], [752, 572, 27], [778, 626, 20], [790, 660, 19], [794, 690, 27], [794, 712, 19]),
    [F([[768, 690], [744, 716], [734, 744], [742, 772], [757, 797]], -1, 1), F([[784, 712], [788, 752], [796, 786], [792, 822], [776, 850]], 1, .95), F([[800, 712], [816, 758], [826, 798], [822, 838], [806, 880]], 1, 1.1), F([[812, 694], [834, 734], [842, 776], [838, 812], [826, 842]], 1, 1)], [13, 11, 10, 7.5, 1.6]);
  // łańcuch u nadgarstka: ogniwa idą krzywą, odchylają się o q.chain
  { const c0 = FR(P(812, 652, .75)), C = [[812, 652], [837, 674], [853, 702], [859, 733], [865, 765], [869, 798], [872, 831], [872, 865]].map(([x, y], j) => turn(c0, q.chain * (.5 + j * .08) - (q.armR + q.foreR) * Math.min(1, .3 + j * .25))(FR(P(x, y, .75))));
    for (let j = 0; j < C.length - 1; j++) { const a = C[j], c = C[j + 1], h = Math.hypot(c[0] - a[0], c[1] - a[1]), rz = Math.atan2(-(c[0] - a[0]), c[1] - a[1]); link(M.chain, [(a[0] + c[0]) / 2, (a[1] + c[1]) / 2, a[2] + (j % 2) * .06], .105, h * .55, .058, { rz, edge: j % 2 }); }
    bone(M.chain, B(.72, [766, 648, 9], [788, 658, 11], [814, 650, 9]).map(FR), {}); }
  ribbon(M.cape, R(.62, [556, 286, 48, 54], [606, 340, 56, 52], [660, 420, 50, 48], [706, 490, 42, 40], [738, 552, 30, 26], [752, 590, 16, 10]).map((p, j) => j > 3 ? FR(p) : TR(p)), { bulge: .58, fold: .24, folds: 3.5, seed: 41, tear: .8 });
  // --- narzuta: garb barków i dwa pasy kołnierza schodzące się pod brodą
  ribbon(M.back, R(.1, [440, 262, 60], [448, 320, 104], [446, 400, 108], [440, 470, 90]), { bulge: .2, fold: .14, folds: 5, seed: 49, tear: .3 });
  ribbon(M.back, R(-.5, [280, 330, 40], [340, 286, 44], [430, 268, 44], [520, 270, 40], [590, 300, 30]), { bulge: .3, fold: .14, folds: 2, seed: 48, tear: .3 });          // ciemny kark za głową
  ribbon(M.cloth, R(.62, [372, 300, 24], [306, 318, 32], [240, 346, 33], [190, 382, 24]), { bulge: .28, fold: .18, folds: 3.5, seed: 42, tear: .9 });
  [[358, 296, 346, 392, 338, 478, 25], [322, 304, 302, 404, 296, 508, 28], [284, 316, 260, 412, 252, 494, 28], [248, 332, 218, 420, 210, 516, 28], [210, 354, 174, 430, 158, 510, 25]].forEach(([a, c, d, e, f, g, w], k) => ribbon(k % 2 ? M.back : M.cloth, R(.92 + (k % 2) * .08, [a, c, w * .8], [d, e, w * 1.1], [f, g, w * .4]).map((p, j) => k > 2 ? TL(p) : p), { bulge: .22, fold: .10, folds: 2, seed: 50 + k, tear: .95, wave: wv(k, .5), nu: 60, nv: 20 }));
  [[548, 330, 548, 430, 540, 520, 24], [590, 372, 600, 460, 598, 560, 22], [632, 420, 648, 500, 650, 590, 22], [676, 482, 690, 550, 694, 630, 18]].forEach(([a, c, d, e, f, g, w], k) => ribbon(k % 2 ? M.cape : M.cloth, R(.42 + (k % 2) * .06, [a, c, w * .9], [d, e, w * 1.1], [f, g, w * .4]).map((p) => k ? TR(p) : p), { bulge: .2, fold: .10, folds: 2, seed: 56 + k, tear: .95, wave: wv(k + 2, .6), nu: 60, nv: 20 }));
  ribbon(M.cape, R(.55, [410, 280, 30, 30, -.5], [520, 266, 36], [566, 300, 44], [570, 400, 34], [556, 520, 24], [562, 640, 10]).map((p, j) => j && j < 5 ? [p[0] + (TR(p)[0] - p[0]) * .5, p[1] + (TR(p)[1] - p[1]) * .5, ...p.slice(2)] : p), { bulge: .4, fold: .13, folds: 2, seed: 43, tear: .55 });
  ribbon(M.cloth, R(1.12, [300, 296, 10, 10, -.8], [336, 352, 19], [372, 378, 20], [408, 392, 12]), { bulge: .1, fold: .05, folds: 1.5, seed: 44, tear: .8 });
  ribbon(M.cape, R(.98, [580, 262, 8, 8, -.9], [545, 280, 13, 13, -.2], [518, 308, 14], [492, 346, 15], [452, 376, 14], [414, 390, 8]), { bulge: .12, fold: .05, folds: 1.5, seed: 45, tear: .7 });

  // --- głowa: wąska czaszka bydlęca, wielkie rogi, zielone pęknięcie i szpary oczu
  const HP = P(400, 330), PH = rigid(400, 330, HP), RH = (z, ...r) => r.map(([x, y, l, w = l]) => [...PH(x, y, z), l * K, w * K]), TH = (p) => { const o = turn(HP, q.headR)(p); o[0] += q.headX; o[1] += q.headY; return o; }, hR = (z, ...r) => RH(z, ...r).map(TH);
  const gs = (u, v, a, c, s, t) => Math.exp(-(((u - a) / s) ** 2) - ((v - c) / t) ** 2);
  const horn = (P0, W, s) => bone(M.horn, P0.map(([x, y], j) => [...TH(PH(x, y, 1.35 - .02 * j)), W[j] * K]), { seed: s, nu: 90, nv: 20 });
  horn([[372, 246], [342, 252], [314, 238], [308, 212], [323, 190], [327, 172], [321, 157]], [25, 25, 22, 17, 12, 7, 1.2], 1);
  horn([[428, 238], [456, 240], [476, 224], [470, 202], [446, 187], [428, 168], [417, 143]], [25, 25, 22, 17, 12.5, 7.5, 1.2], 2);
  [[[[372, 246], [342, 252], [314, 238], [308, 212], [323, 190], [327, 172], [321, 157]], [25, 25, 22, 17, 12, 7, 1.2]], [[[428, 238], [456, 240], [476, 224], [470, 202], [446, 187], [428, 168], [417, 143]], [25, 25, 22, 17, 12.5, 7.5, 1.2]]].forEach(([H, W], s) => { const Q = H.map(([x, y], j) => [x, y, W[j]]); [.2, .3, .4, .5, .6].forEach((u, k) => { const c = at(Q, u), a = at(Q, u - .02), e = at(Q, u + .02), L = Math.hypot(e[0] - a[0], e[1] - a[1]), nx = -(e[1] - a[1]) / L, ny = (e[0] - a[0]) / L;
    bone(M.horn, [-1, -.5, 0, .5, 1].map((t) => [...TH(PH(c[0] + nx * t * c[2] * .93, c[1] + ny * t * c[2] * .93, 1.34 + c[2] * K * Math.sqrt(1 - t * t * .9))), 2.6 * K]), { seed: 10 + k + s * 6, nu: 16, nv: 8 }); }); });   // karby
  ribbon(M.back, hR(1.0, [400, 222, 34], [398, 262, 56], [398, 306, 54], [402, 352, 34]), { bulge: .2, fold: .05, seed: 46, tear: .25 });                                                                      // cień za czaszką
  const face = (u, v) => [0, 0, .30 * gs(u, v, .22, 0, .30, .16) + .30 * gs(u, Math.abs(v), .42, .60, .07, .34) - .10 * gs(u, Math.abs(v), .22, .55, .12, .25) - .52 * gs(u, Math.abs(v), .53, .52, .085, .26) + .13 * gs(u, Math.abs(v), .66, .62, .10, .22) + .20 * gs(u, v, .72, 0, .25, .22) - .3 * gs(u, Math.abs(v), .90, .5, .05, .2)];
  ribbon(M.skull, hR(1.5, [392, 212, 18], [393, 222, 31], [395, 244, 36], [396, 268, 43], [397, 286, 43], [399, 304, 31], [401, 324, 22], [402, 342, 22], [403, 353, 13]), { bulge: .5, fold: 0, seed: 47, wave: face, nu: 110, nv: 60 });
  const hp = (x, y) => TH(PH(x, y, 0)), gl = (pts, z = 2.62) => poly(M.glow, pts.map(([x, y]) => hp(x, y).slice(0, 2)), [0, 0, z], { th: .03, bev: 0 });
  gl([[397, 292], [391, 276], [386, 262], [383, 246], [389, 262], [395, 277], [401, 283], [406, 274], [416, 262], [411, 276], [408, 292], [412, 306], [410, 322], [412, 338], [402, 344], [394, 338], [396, 318]]);           // pęknięcie od czoła do nosa
  [[[358, 280], [374, 282], [389, 298], [386, 308], [370, 306], [361, 295]], [[412, 288], [420, 277], [430, 276], [431, 290], [424, 303], [413, 306]]].forEach((e) => poly(M.void, e.map(([x, y]) => hp(x, y).slice(0, 2)), [0, 0, 2.5], { th: .03, bev: 0 }));   // oczodoły
  gl([[363, 285], [377, 290], [386, 301], [373, 301]]); gl([[421, 284], [423, 294], [416, 299], [413, 292]]); ball(M.glow, [...hp(419, 291), 2.6], [.06, .055, .05]);
  [[[384, 330], [390, 336], [387, 346]], [[418, 328], [414, 336], [417, 344]]].forEach((L, k) => bone(M.void, L.map(([x, y], j) => [...TH(PH(x, y, 1.98)), [2.2, 1.8, 1.4, .8][j] * K]), { seed: k, nu: 14, nv: 6 }));   // nozdrza
  // --- trzy dzwony, każdy zawieszony na poprzednim
  const PR = [[.02, 0], [.10, -.005], [.24, -.03], [.30, -.09], [.315, -.18], [.33, -.32], [.36, -.46], [.43, -.57], [.50, -.63], [.505, -.69], [.45, -.71]];
  // urwany dzwon: leci od miejsca, w którym wisiał, odbija się i zostaje na posadzce [x, wysokość ucha, obrót]
  const END = [[2.75, .47, 1.72], [-1.75, .47, -1.80], [1.25, .60, .16]], Y0 = [6.55, 5.45, 4.45], X0 = [0, .02, .05];
  const loose = (k, f, ln, h0, a0) => { const t = f / 14, g = 46, [xe, ye, re] = END[k], T1 = Math.sqrt(2 * (Y0[k] - ye) / g), T2 = T1 + .26, T3 = T2 + .13, y = t < T1 ? Y0[k] - g * t * t / 2 : t < T2 ? ye + .62 * 4 * (t - T1) / .26 * (1 - (t - T1) / .26) : t < T3 ? ye + .14 * 4 * (t - T2) / .13 * (1 - (t - T2) / .13) : ye;
    const u = Math.min(1, t / (T3 + .22)), e = 1 - (1 - u) ** 1.8, a = a0 * Math.max(0, 1 - f / 3) + re * (u < .5 ? 1.25 * Math.sin(u * 3.1416) ** 1.5 : 1 + .25 * Math.cos((u - .5) * 6.28) * (1 - u) * 2), w = Math.min(1, f / 3), tx = X0[k] + (xe - X0[k]) * e;
    const h = [tx - ln * Math.sin(a), y + ln * Math.cos(a)]; return { a, hang: [h0[0] + (h[0] - h0[0]) * w, h0[1] + (h[1] - h0[1]) * w] }; };
  G.spots = []; let hang = TH(P(422, 366, 1.5)); hang = [hang[0] * .6 + P(422, 366)[0] * .4, hang[1] * .6 + P(422, 366)[1] * .4, 1.62]; const RC = [hang[0] + .15, hang[1] - 1.7];
  [[q.bell1, q.clap1, .90, .36, .04], [q.bell2, q.clap2, .88, .37, .20], [q.bell3, q.clap3, .82, .37, .11]].forEach(([a, c, s, ln, off], k) => { a += off; const fr = q['free' + (k + 1)]; if (fr >= 0) { const f = loose(k, fr, ln, hang, a); hang = f.hang; a = f.a; off = 0; } const d = (x, y) => [hang[0] + x * Math.cos(a) - y * Math.sin(a), hang[1] + x * Math.sin(a) + y * Math.cos(a)]; const z = 1.62 + k * .06, aa = a - off;
    link(M.bell, [...d(0, -.19), z + .2], .105, .17, .036, { rz: a, seed: k });
    const t = d(0, -ln); G.spots.push([t[0], t[1], aa, s]); const e = (x, y) => [t[0] + x * s * Math.cos(aa) - y * s * Math.sin(aa), t[1] + x * s * Math.sin(aa) + y * s * Math.cos(aa)];
    if (!k) G.first = G.L.length;
    lathe(M.bell, PR.map(([r, y]) => [r * s, y * s]), [...t, z], { rz: aa, tilt: -.34, seed: k });
    lathe(M.bell, [[.335, -.375], [.365, -.39], [.37, -.42], [.35, -.44]].map(([r, y]) => [r * s, y * s]), [...t, z + .005], { rz: aa, tilt: -.34, seed: k + 5 });                                                         // obręcz na płaszczu dzwonu
    lathe(M.void, [[.01, -.69], [.44, -.70]].map(([r, y]) => [r * s, y * s]), [...t, z], { rz: aa, tilt: -.34 });
    const cb = e(Math.sin(c) * .2, -.80); ball(M.iron, [cb[0], cb[1], z + .32], [.085 * s, .095 * s, .08]);                                                                                                                 // serce
    const o = e(0, -.80); hang = [o[0], o[1], z]; });
  // głos dzwonów: krótkie łuki po bokach w chwili uderzenia
  for (const [d, m] of [[0, 1], [3.1416, 1], [0, .74], [3.1416, .74]]) arc(M.toll, [...RC, 3.1], 1, d - .40 * m, d + .40 * m, { w: .035 / m, th: .01, bev: 0, k: q.ring * m });
  // krew: krople po łuku z piersi do tyłu
  for (let k = 0; k < 16; k++) { const g = (n) => ((k * n + 5) % 16) / 15, t = q.blood / 24, h = 1.75 + g(7) * 2.0, V = 5 + g(5) * 11, vx = V * Math.cos(h), c = P(395 + 40 * g(3), 400 + 90 * g(11)), D = (s) => { const u = Math.max(0, s); return [c[0] + vx * u * (1 - u * .6), c[1] + V * Math.sin(h) * u - 26 * u * u, 3]; };
    const a = D(t - .034), e = D(t + .004), on = q.blood >= 0 && e[1] > .1 ? 1 : 0, w = (.040 + .045 * g(9)) * on; bone(M.blood, [[...a, w * .1], [...D(t - .018), w * .6], [...D(t - .004), w * 1.25], [...e, w * .3]], { seed: k, nu: 10, nv: 8 }); }
  if (name === 'dzwon') G.L.forEach((m, k) => { if (k < G.first || k > G.first + 3) m.pos.fill(0); });      // sam pierwszy dzwon: nakładka do gry (dzwon.py)
  if (q.fall) for (const m of G.L) for (let i = 1; i < m.pos.length; i += 3) if (m.pos[i] < -.1) m.pos[i] = -.1 + (m.pos[i] + .1) * .08;   // posadzka
  return G;
}
