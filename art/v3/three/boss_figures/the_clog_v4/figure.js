// Zator v4 – zapchana masa z ilustracji autora (boss_splash_the_clog). Punkty mierzone wprost na ilustracji 1672×941.
// build(taśma, klatka) składa figurę z POZY (ruch.js). Jednostka = 32 px taśmy, podłoga y = 0.
import { make, M, at } from './parts.js';
import { pose, TAPES, REST } from './ruch.js'; export { TAPES, REST, pose };
const TAU = 6.28319, S = Math.sin, C = Math.cos, CX = 846, FL = 880, U = .01197, clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
// obrys masy na ilustracji: py -> lewa, prawa krawędź
const OUT = [[62, 835, 862], [80, 800, 885], [110, 780, 902], [150, 762, 915], [200, 712, 960], [250, 650, 1040], [300, 610, 1100], [380, 600, 1165], [470, 590, 1235], [560, 560, 1240], [640, 515, 1245], [720, 462, 1285], [800, 405, 1345], [880, 340, 1405]];
const edge = (py) => { const i = clamp(OUT.findIndex((o) => o[0] >= py), 1, OUT.length - 1), a = OUT[i - 1], b = OUT[i], t = clamp((py - a[0]) / (b[0] - a[0])); return [a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]; };
/** głębia powierzchni masy w punkcie ilustracji */
const surf = (px, py) => { const [l, r] = edge(py), c = (l + r) / 2, w = (r - l) / 2, d = clamp((px - c) / w, -1, 1); return -1.2 + (1.1 + .9 * clamp((py - 60) / 500)) * Math.sqrt(1 - d * d * .97); };
export function build(name, i) {
  const q = pose(name, i), G = make(), { ribbon, bone, ringp, poly, ball } = G; G.tear = 1; G.q = q;
  // odkształcenie całej masy: podłoga trzyma, góra się kołysze, brzuch rozdyma, reszta osiada
  const Z = q.late ?? q, mx = (f, w) => q[f] + (Z[f] - q[f]) * w, foot = (e) => clamp(e) * clamp(e) * (3 - 2 * clamp(e));
  const bend = (x, y) => { const h = clamp(y / 9.8, 0, 1.2), w = clamp(h * 1.3), sag = mx('sag', w), k = (1 + q.press * .20 * Math.exp(-(((h - q.bulb) / .28) ** 2)) + sag * .10 * (1 - h)) * (1 + q.melt * .10 * (1 - h) - q.melt * .12 * h), low = clamp(1 - h * 1.45);
    const X = x * k + mx('dx', w) * (.25 + .75 * clamp(h * 3)) + mx('lean', w * .8) * h * h * 1.6 + (q.front * foot((x + 1) / 6) + q.rear * foot((1 - x) / 6)) * low + q.amp * h * S(q.ph - q.lag * h + y * .5) * 1.6, Y = (y * (1 - sag * .13 + q.press * .05 * h) + q.hood * clamp((h - .72) * 4) + q.amp * .5 * h * S(q.ph * 1 + x * .6));
    return [X, Y]; };
  const GR = [], grp = (i0, root, sx = 1, sy = 1, dy = 0) => GR.push([i0, G.L.length, root, sx, sy, dy]);   // części sztywne: w śmierci opadają z korzeniem zamiast się płaszczyć
  const P = (px, py, z = 0) => [...bend((px - CX) * U, (FL - py) * U), z];
  const on = (px, py, dz = 0) => P(px, py, surf(px, py) + dz);
  const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1]; return [c[0] + x * C(a) - y * S(a), c[1] + x * S(a) + y * C(a), ...p.slice(2)]; };
  /** spływ szlamu: [px, py, szer. lewa, prawa (px ilustracji), dz] po powierzchni masy */
  const flow = (mat, rows, o = {}, T = (p) => p) => ribbon(mat, rows.map(([x, y, l, r = l, dz = 0], j) => { const g = 1 + q.boil * S((j * .30 - q.run) * TAU + x * .021), f = 1 + q.boil * S((j * .30 - q.run) * TAU + x * .021 + 1.3); return [...T(on(x, y, dz)), l * U * g, r * U * f]; }), o);
  // --- rury zatkane w plecach (falista, z kołnierzami) ---
  const pipe = (pts, r, seed, z = -1.9, caps = [1, 1], ro = 0, side = 1) => { const i0 = G.L.length, c0 = P(pts[ro][0], pts[ro][1], z), an = q.pipe * side + q.rattle * .05 * S(q.sph * TAU * 3 + seed), L = pts.map(([x, y]) => { const a = (x - pts[ro][0]) * U, b = (pts[ro][1] - y) * U; return [c0[0] + a * C(an) - b * S(an), c0[1] + a * S(an) + b * C(an), z, r]; }); bone(M.pipe, L, { seed, tear: -1, nu: 90 });
    const n = Math.round(pts.length * .95); for (let k = 0; k <= n; k++) { const u = k / n, c = at(L, u), a = at(L, Math.min(1, u + .02)), b = at(L, Math.max(0, u - .02)), t = Math.atan2(a[1] - b[1], a[0] - b[0]), e = (k === 0 && caps[0]) || (k === n && caps[1]), w = e ? .14 : .06 + .05 * (k % 2), R = r * (e ? 1.42 : 1.2 + .08 * S(k * 2.3 + seed));
      bone(M.pipe, [[c[0] - C(t) * w, c[1] - S(t) * w, z + .02, R], [c[0] + C(t) * w, c[1] + S(t) * w, z + .02, R]], { seed: seed + k, tear: -1, nu: 6 }); } grp(i0, c0); };
  pipe([[905, 200], [918, 145], [950, 102], [1000, 84], [1055, 90], [1092, 125], [1102, 185], [1106, 265]], .235, 100, -1.7, [0, 0], 7, -1);
  pipe([[1085, 330], [1118, 262], [1165, 236], [1204, 262], [1212, 325], [1190, 385]], .20, 120, -1.95, [0, 0], 5, -1);
  pipe([[1165, 440], [1200, 404], [1238, 412], [1250, 445], [1228, 480], [1190, 500]], .165, 140, -1.8, [0, 0], 5, -1);
  pipe([[660, 90], [645, 130], [644, 165], [665, 192], [705, 202], [750, 212]], .15, 160, -1.9, [1, 0], 5, 1);
  // --- masa pod spodem ---
  ribbon(M.back, [66, 105, 150, 200, 260, 330, 420, 520, 620, 720, 800, 872].map((y) => { const [l, r] = edge(y), m = l * .5 + r * .5; return [...P(m, y, -1.25), (r - l) / 2 * U, (r - l) / 2 * U]; }), { bulge: 1.15, fold: .09, folds: 9, seed: 2, tear: .22, nu: 150, nv: 120 });
  // --- ręce: barki i ramiona z tej samej masy, cienkie, ociekające ---
  const PA = (sx, sy) => { const c = P(sx, sy); return (px, py, z = 0) => [c[0] + (px - sx) * U, c[1] + (sy - py) * U, z]; }, PL = PA(610, 400), PR = PA(1180, 480), SL = P(610, 400), TL = turn(SL, q.armL), EL = TL(PL(425, 435)), TFL = (p) => turn(EL, q.foreL)(TL(p)), SR = P(1180, 480), TR = turn(SR, q.armR), ER = TR(PR(1365, 590)), TFR = (p) => turn(ER, q.foreR)(TR(p));
  const SLa = (c, a) => (p, u) => turn(c, a * clamp(u * 1.6))(p);      // bark wyrasta z masy: obrót narasta wzdłuż ramienia
  const limb = (mat, T, rows, o, A, root = 1) => ribbon(mat, rows.map(([x, y, l, r, z = 0], j) => { const a = P(x, y, z), b = A(x, y, z), w = root ? clamp(j / 2) : 1; return [...T([a[0] + (b[0] - a[0]) * w, a[1] + (b[1] - a[1]) * w, z], j / (rows.length - 1)), l * U, r * U]; }), o);
  /** strzęp szlamu zwisający z ręki: zawsze w dół, niezależnie od obrotu ręki */
  const hang = (T, x, y, len, w, seed, z = -.35, mat = M.goo) => { const p = T((T === TL || T === TFL ? PL : PR)(x, y, z)), n = 6, Q = []; for (let k = 0; k <= n; k++) { const e = k / n; Q.push([p[0] + .07 * S(e * 5 + seed + q.ph) * e + q.swing * e ** 1.5 * len * U * .38, p[1] + .30 - e * len * q.drip * U, z, w * U * (1 - e) ** .55 * Math.min(1, .35 + e * 3) * (.8 + .35 * S(e * 9 + seed)) + .02, w * U * (1 - e) ** .55 * Math.min(1, .35 + e * 3) * .9 + .02]); } ribbon(mat, Q, { bulge: .12, fold: .03, folds: 1, seed, tear: .22, nu: 60, nv: 14 }); };
  const hand = (T, F, side, curl, s0, A) => F.forEach((f, k) => { const c0 = A(f[0][0], f[0][1]); bone(M.claw, f.map((p, j) => T(turn(c0, side * curl * j * (.27 + .035 * k))([...A(p[0], p[1], [.20, .14, .08, .05, .02][j] + k * .05), [.19, .135, .11, .078, .02][j]]))), { knuckle: .34, seed: s0 + k, tear: -1 }); });
  const iL = G.L.length;
  [[575, 455, 120, 30, 210], [530, 460, 185, 26, 211], [500, 470, 215, 24, 212], [468, 465, 90, 16, 213], [446, 462, 125, 13, 214], [424, 458, 66, 12, 215]].forEach(([x, y, n, w, s], k) => hang(k > 2 ? TFL : TL, x, y, n, w, s, -.55 + k * .03, k % 2 ? M.back : M.goo));
  hand(TFL, [[[372, 446], [330, 438], [298, 452], [280, 488], [270, 532]], [[362, 456], [322, 470], [299, 500], [296, 540], [306, 578]], [[372, 466], [348, 500], [341, 536], [348, 572], [350, 612]], [[388, 466], [382, 500], [389, 528], [398, 552], [401, 582]]], 1, q.curlL, 30, PL);
  const palm = (T, L, s, A) => bone(M.claw, L.map(([x, y, r, z]) => [...T(A(x, y, z)), r]), { knuckle: .14, seed: s, tear: -1, nu: 50 });
  palm(TFL, [[440, 432, .15, .02], [404, 446, .15, .06], [376, 454, .22, .08], [350, 458, .20, .10], [334, 458, .06, .08]], 36, PL);
  limb(M.goo, SLa(SL, q.armL), [[665, 330, 60, 75, -.75], [595, 362, 52, 70, -.4], [530, 388, 48, 62, -.25], [470, 415, 36, 46, -.2], [425, 435, 27, 32, -.2]], { bulge: .38, fold: .16, folds: 3.5, seed: 5, tear: .5, lump: .12 }, PL);
  limb(M.goo, TFL, [[478, 412, 24, 34, -.12], [428, 434, 26, 30, -.05], [408, 442, 16, 20, 0], [396, 446, 5, 7, 0]], { bulge: .28, fold: .10, folds: 2.2, lump: .14, seed: 6, tear: .2 }, PL, 0);
  grp(iL, SL, 1, 1, q.sink); const iR = G.L.length;
  [[1225, 610, 120, 24, 220], [1258, 610, 135, 20, 221], [1285, 612, 80, 15, 222], [1318, 610, 60, 12, 223]].forEach(([x, y, n, w, s], k) => hang(k > 2 ? TFR : TR, x, y, n, w, s, -.6 + k * .03, k % 2 ? M.back : M.goo));
  hand(TFR, [[[1352, 585], [1328, 610], [1316, 642], [1318, 672], [1326, 706]], [[1385, 618], [1378, 648], [1366, 680], [1364, 706], [1358, 734]], [[1402, 632], [1412, 668], [1406, 700], [1396, 726], [1386, 756]], [[1412, 624], [1436, 650], [1449, 684], [1450, 712], [1444, 740]]], -1, q.curlR, 40, PR);
  palm(TFR, [[1356, 586, .14, .02], [1378, 606, .15, .06], [1394, 624, .21, .08], [1408, 638, .20, .10], [1420, 652, .06, .08]], 46, PR);
  limb(M.goo, SLa(SR, q.armR), [[1130, 420, 60, 80, -.8], [1200, 490, 66, 58, -.45], [1262, 530, 58, 42, -.3], [1322, 562, 46, 32, -.2], [1368, 598, 32, 24, -.2]], { bulge: .38, fold: .16, folds: 3.5, seed: 7, tear: .5, lump: .12 }, PR);
  limb(M.goo, TFR, [[1312, 556, 34, 28, -.12], [1362, 592, 30, 26, -.05], [1374, 602, 22, 18, 0], [1384, 612, 7, 5, 0]], { bulge: .28, fold: .10, folds: 2.2, lump: .14, seed: 8, tear: .2 }, PR, 0);
  grp(iR, SR, 1, 1, q.sink);
  // --- spływy szlamu od kaptura ku podłodze (warstwami, na boki coraz bardziej rozlane)
  const F = [[640, 300, 600, 480, 540, 650, 440, 790, 372, 872, 40], [700, 260, 660, 420, 610, 620, 540, 780, 500, 878, 46], [1090, 330, 1170, 480, 1205, 640, 1280, 780, 1352, 872, 42], [1010, 240, 1120, 380, 1180, 560, 1220, 740, 1262, 880, 44], [670, 440, 630, 580, 590, 720, 575, 820, 590, 884, 42], [735, 480, 720, 620, 695, 740, 690, 830, 690, 888, 46], [1130, 540, 1140, 660, 1150, 770, 1165, 840, 1160, 890, 40], [800, 560, 795, 690, 780, 780, 785, 840, 780, 892, 42], [960, 600, 945, 700, 930, 780, 915, 840, 900, 894, 46], [1020, 640, 1010, 720, 1000, 800, 1010, 850, 1015, 894, 40], [540, 660, 500, 760, 450, 820, 425, 860, 415, 884, 34], [1240, 660, 1280, 760, 1312, 820, 1328, 860, 1330, 884, 30]];
  F.forEach((f, k) => { const w = f[10]; flow(k % 3 === 1 ? M.back : M.goo, [0, 1, 2, 3, 4].map((j) => [f[j * 2], f[j * 2 + 1], w * [.12, .62, .95, 1.2, 1.35][j], w * [.12, .6, .9, 1.25, 1.35][j], [-.25, 0, .04, .06, .04][j] + k * .010]), { bulge: .26, fold: .12, folds: 3.2, seed: 10 + k, tear: .42, lump: .16 }); });
  // cienkie strużki między spływami: gęsta, ściekająca powierzchnia
  const thin = [[690, 330, 640, 470, 600, 610, 9], [760, 300, 720, 390, 690, 500, 11], [590, 560, 545, 690, 485, 800, 10], [650, 600, 625, 730, 600, 850, 9], [700, 560, 670, 700, 650, 860, 12], [770, 640, 745, 750, 735, 870, 10], [830, 720, 820, 790, 830, 868, 11], [905, 700, 890, 780, 868, 880, 12], [965, 690, 975, 760, 965, 860, 9], [1120, 640, 1105, 700, 1112, 760, 9], [1200, 640, 1225, 740, 1235, 850, 12], [1180, 700, 1185, 790, 1205, 880, 10], [1140, 400, 1190, 520, 1215, 640, 9], [1050, 300, 1090, 420, 1120, 520, 10], [980, 240, 1040, 300, 1080, 390, 11], [520, 720, 470, 800, 440, 864, 9], [1260, 730, 1300, 800, 1318, 862, 9], [1130, 770, 1128, 820, 1120, 880, 11], [720, 720, 712, 800, 720, 874, 8], [620, 480, 585, 600, 540, 720, 8], [780, 480, 765, 560, 775, 640, 10], [820, 330, 770, 400, 750, 470, 9]];
  thin.forEach((f, k) => { const w = f[6] * 1.15; flow(k > 14 && k < 19 ? M.flesh : k % 2 ? M.goo : M.back, [[f[0], f[1], w * .2, w * .2, .05], [(f[0] + f[2]) / 2 - 3, (f[1] + f[3]) / 2, w * .9, w * .8, .12], [f[2], f[3], w, w, .16], [(f[2] + f[4]) / 2 + 3, (f[3] + f[5]) / 2, w * .75, w * .8, .16], [f[4], f[5], w * .95, w * .9, .15], [f[4] - 1, f[5] + 12, w * .3, w * .3, .1]], { bulge: .13, fold: .03, folds: 1, seed: 400 + k, tear: -1, lump: .32, nv: 14 }); });
  // --- kaptur: długie płaty od czubka na barki, pusty otwór w prawo, z którego się leje
  const HT = P(865, 190), HD = turn(HT, q.head), hf = (mat, rows, o) => ribbon(mat, rows.map(([x, y, l, r, z]) => [...HD(P(x, y, z)), l * U, r * U]), o);
  flow(M.goo, [[800, 150, 34, 44], [745, 215, 48, 60, .1], [690, 280, 44, 58, .12], [650, 350, 34, 46, .1], [630, 430, 14, 20, .05]], { bulge: .32, fold: .12, folds: 2.5, seed: 50, tear: .4 });
  flow(M.goo, [[905, 180, 30, 26], [965, 235, 46, 36, .1], [1035, 300, 48, 36, .12], [1105, 390, 40, 30, .1], [1150, 480, 18, 14, .05]], { bulge: .32, fold: .12, folds: 2.5, seed: 51, tear: .4 });
  hf(M.goo, [[838, 60, 8, 12, -.1], [838, 78, 38, 40, 0], [838, 110, 56, 60, .1], [832, 150, 70, 74, .12], [822, 200, 88, 84, .1], [812, 255, 100, 90, 0], [805, 320, 90, 90, -.25], [800, 380, 60, 70, -.5]], { bulge: .72, fold: .20, folds: 4.5, seed: 52, tear: .3, nu: 110, nv: 60, lump: .07 });
  [[812, 74, 775, 135, 728, 215, 690, 300, 19], [828, 66, 798, 130, 768, 215, 745, 305, 23], [846, 64, 822, 125, 806, 215, 800, 300, 21], [838, 170, 842, 210, 846, 250, 842, 292, 20], [900, 170, 922, 210, 950, 250, 985, 300, 20], [912, 200, 915, 235, 922, 265, 935, 305, 16]].forEach((f, k) => hf(k === 1 ? M.flesh : M.goo, [0, 1, 2, 3].map((j) => [f[j * 2], f[j * 2 + 1], f[8] * [.3, .9, 1, .35][j], f[8] * [.3, .85, 1, .35][j], [.35, .72, .80, .62][j] - Math.abs(f[j * 2] - 850) * .003 + k * .01]), { bulge: .2, fold: .06, folds: 1.6, seed: 420 + k, tear: .3, lump: .2, nv: 20 }));
  // narzutka czubka zwisa nad otworem
  hf(M.goo, [[842, 60, 6, 6, .5], [866, 68, 14, 18, .95], [894, 92, 16, 20, 1.15], [908, 124, 9, 11, 1.1], [913, 150, 3, 3, 1.0]], { bulge: .22, fold: .10, folds: 3, seed: 430, tear: .2, lump: .15 });
  const o0 = q.open + q.m0, hx = 876, hy = 128;
  /** ujście: kaptur z fałdą, wywinięta warga, czarna dziura z poszarpanym dołem, blade strugi szlamu */
  const mouth = (T, x, y, r, tilt, op, seed, z, main, back = 1) => { const i0 = G.L.length, c = T(P(x, y, z)), rr = r * U * (1 + .10 * (op - 1)), X = turn(c, tilt), E = (h, k, dz = 0) => X([c[0] + C(h) * rr * k * (1 + .05 * S(h * 3 + seed)), c[1] + S(h) * rr * k * 1.02 * (S(h) < 0 ? op : .6 + .4 * op) + .02 * S(h * 5 + seed), z + dz]);
    const loc = (a, b, dz = 0) => { const p = X([c[0] + a * rr, c[1] + b * rr, z + dz]); return p; }, rb = (m, L, o) => ribbon(m, L.map(([a, b, w1, w2, dz]) => [...loc(a, b, dz), w1 * rr, w2 * rr]), { bulge: .2, fold: .05, folds: 2, tear: .3, lump: .14, nu: 60, nv: 24, ...o });
    if (back) rb(M.goo, [[-.1, 1.75, .1, .1, -.8], [-.03, 1.5, .8, .75, -.75], [.02, 1.0, 1.3, 1.25, -.7], [0, .2, 1.55, 1.5, -.7], [0, -.7, 1.5, 1.45, -.72], [0, -1.5, 1.1, 1.05, -.8], [0, -2.3, .4, .4, -.9]], { bulge: .5, folds: 4, fold: .08, seed, nv: 40 });
    // otwór: łuk u góry, u dołu poszarpany
    poly(M.void, Array.from({ length: 48 }, (_, k) => { const h = k / 48 * TAU, sn = S(h), p = X([c[0] + C(h) * rr * (sn > 0 ? .98 : 1.02 - .10 * sn * sn), c[1] + sn * rr * (sn > 0 ? .98 : .85 * op) - (sn < -.2 ? .10 * rr * Math.abs(S(k * 1.9 + seed)) : 0), 0]); return [p[0] - c[0], p[1] - c[1]]; }), [c[0], c[1], z + .02], { th: .01, bev: 0, tear: -1 });
    // draperie po bokach otworu – warga spływa w masę
    rb(M.flesh, [[-.95, .75, .16, .10, .05], [-1.16, .25, .26, .20, .10], [-1.18, -.35, .27, .20, .08], [-1.05, -.95, .20, .20, .02], [-1.0, -1.7 - .4 * S(seed), .04, .05, -.1]], { seed: seed + 3 });
    rb(M.goo, [[.95, .75, .10, .16, .05], [1.15, .25, .18, .25, .10], [1.20, -.3, .18, .26, .08], [1.10, -.85, .18, .20, .02], [1.12, -1.5 + .4 * S(seed), .05, .04, -.1]], { seed: seed + 4 });
    // zwisający okap: trzy nierówne fałdy
    const arc = (a0, a1, k, w, dz, m, s) => bone(m, Array.from({ length: 17 }, (_, j) => { const u = j / 16, h = a0 + (a1 - a0) * u; return [...E(h, k * (1 + .035 * S(j * 1.1 + s)), dz), rr * w * (.35 + .8 * Math.max(0, S(3.1415 * u)) ** .8) * (1 + .20 * S(j * 1.35 + s) + .1 * S(j * 2.9 + s))]; }), { seed: s, tear: -1, nu: 80 });
    arc(.05, 3.05, 1.12, .22, .16, M.flesh, seed); arc(.35, 2.95, 1.42, .17, .02, M.flesh, seed + 1); arc(.7, 2.5, 1.70, .13, -.15, M.goo, seed + 2);
    // sople z okapu i strugi z dna otworu: pasma różnej długości, ze zgrubieniami, które spływają
    const strand = (x0, y0, len, w, zz, k, m) => { const s0 = loc(x0, y0, zz), n = 14, Q = []; for (let j = 0; j <= n; j++) { const e = j / n, L = len * q.drip * (1 + q.boil * .9 * S(q.ph + k * 1.7 + seed)) * rr, blob = .42 * S((e * 2.2 - q.run + k * .27) * TAU), tip = .10 * Math.exp(-(((e - .93) / .06) ** 2)); Q.push([s0[0] + .07 * S(e * 5 + seed + k * 1.3) * e * Math.min(1, len * .4) + q.swing * e * e * Math.min(1.6, len * .5) * rr, Math.max(.05, s0[1] - e * L), s0[2] - e * .05, rr * (w * (1 - e) ** .7 * (1 + blob) + .035 + tip * w * 4), rr * (w * (1 - e) ** .7 * (1 - blob * .6) + .035 + tip * w * 4)]); } ribbon(m, Q, { bulge: .08, fold: .02, folds: 1, seed: seed * 3 + k, tear: -1, nu: 70, nv: 10 }); };
    strand(-.52, .82, .55, .09, .13, 11, M.flesh); strand(.05, .92, .75, .08, .13, 12, M.flesh); strand(.50, .80, .45, .10, .13, 13, M.flesh);
    [[-.70, .55, .13], [.68, .8, .13], [-.42, main * .55, .15], [.42, main * .42, .16], [.12, main * .8, .17], [-.12, main * 1.15, .20]].forEach(([dx, len, w], k) => strand(dx, -(.30 + .48 * op - .55 * dx * dx), len, w, .15 + k * .02, k, M.drip)); grp(i0, c, 1 - .35 * clamp(q.melt), 1 - .62 * clamp(q.melt)); };
  // --- przyłbica nad oknem i lejek, do którego leje się z kaptura
  const W0 = P(962, 487, 1.0), wr = 1 + q.press * .08, W = (h, r, z) => { const g = r > 1.8 ? 1 - .36 * clamp(q.melt) : 1, x = C(h) * r * wr * g, y = S(h) * r * wr * q.wflat * g; return [W0[0] + x * C(q.wrot) - y * S(q.wrot), W0[1] + x * S(q.wrot) + y * C(q.wrot), z]; }; W0[1] += q.wy; W0[0] += q.wx; const iW = G.L.length;
  const hoop = (m, r, w, z, a0, a1, s, wob = .05) => bone(m, Array.from({ length: 33 }, (_, j) => { const u = j / 32, h = a0 + (a1 - a0) * u, full = a1 - a0 > 6; return [...W(h, r * (1 + wob * .6 * S(h * 3 + s)), z), w * (full ? 1 : .35 + .65 * Math.max(0, S(3.1415 * u)) ** .6) * (1 + wob * 2 * S(h * 7 + s))]; }), { seed: s, tear: -1, nu: 200, nv: 20 });
  hoop(M.flesh, 2.36, .24, .50, -.1, 3.45, 60, .10); hoop(M.goo, 2.14, .20, .66, -.4, 3.6, 59, .12); hoop(M.goo, 1.93, .22, .60, -.5, 3.7, 61, .10); hoop(M.goo, 2.02, .30, .55, 3.2, 6.2, 62, .07);
  hoop(M.rim, 1.62, .20, .85, 0, TAU, 63, .025);
  for (let k = 0; k < 10; k++) { const h = k / 10 * TAU + .3; ball(M.rim, W(h, 1.63, 1.05), [.095, .095, .08], { seed: 64 + k }); }
  poly(M.glass, Array.from({ length: 60 }, (_, k) => { const p = W(k / 60 * TAU, 1.50, 0); return [p[0] - W0[0], p[1] - W0[1]]; }), [W0[0], W0[1], .72], { th: .01, bev: 0, tear: -1 });
  // zawór: piasta i sześć wygiętych szprych, jedna urwana i wywinięta na zewnątrz jak na ilustracji
  [105, 33, -22, -86, 190].forEach((d, k) => { const h = d / 57.2958 + q.wheel; bone(M.rim, [[...W(h, .1, .98), .14], [...W(h + .05, .6, .98), .10], [...W(h - .02, 1.1, .96), .10], [...W(h + .02, 1.55, .92), .13]], { knuckle: .12, seed: 80 + k, tear: -1 }); });
  bone(M.rim, [[...W(4.02 + q.wheel, .1, 1), .14], [...W(3.98 + q.wheel, .7, 1), .11], [...W(3.86 + q.wheel, 1.15, 1.02), .11], [...W(3.68 + q.wheel, 1.65, 1.1), .12], [...W(3.50 + q.wheel, 2.12, 1.12), .10]], { knuckle: .12, seed: 86, tear: -1 });
  ball(M.rim, [W0[0], W0[1], 1.0], [.30, .30, .2], { seed: 87 }); ball(M.flesh, [W0[0], W0[1], 1.18], [.13, .13, .08], { seed: 88 });
  grp(iW, W0);
  // --- ujścia z ilustracji
  mouth((p) => p, 640, 280, 33, .05, q.open + q.m1, 201, .55, 3.4); mouth((p) => p, 1116, 332, 27, -.12, q.open + q.m2, 202, .75, 4.0);
  mouth((p) => p, 736, 434, 32, .06, q.open + q.m3, 203, .95, 3.6); mouth((p) => p, 1173, 528, 36, -.06, q.open + q.m4, 204, .85, 4.2);
  mouth((p) => p, 862, 618, 36, .06, q.open + q.m5, 205, 1.25, 3.3); mouth((p) => p, 1070, 752, 44, -.03, q.open + q.m6, 206, 1.15, 1.9);
  mouth(HD, hx, hy, 34, .22, o0, 207, .95, 2.75, 0);
  // struga z kaptura rozlewa się po okapie okna: pręga szlamu i sople z boku
  { const Y = (x) => 262 + Math.abs(x - 888) * .30 + .0022 * (x - 888) ** 2, run = (xs, w, z, m, k) => ribbon(m, xs.map(([x, dy], j) => [...P(x, Y(x) + dy, z), w[j] * U, w[j] * U]), { bulge: .16, fold: .04, folds: 1.6, seed: 90 + k, tear: -1, lump: .22, nu: 60, nv: 16 });
    run([[884, -26], [886, 2], [889, 30], [891, 58], [890, 92]], [11, 15, 19, 12, 7], 1.02, M.drip, 0);
    [[914, 58, 9]].forEach(([x, n, w], k) => run([[888 + (x - 888) * .35, -4], [x, 6], [x + S(k) * 3, n * .5], [x + S(k * 2) * 4, n]], [w * .9, w * 1.25, w, w * .5], .94 - k * .02, M.flesh, 1 + k)); }
  // sople i strugi zwisające z okapu okna
  [[772, 372, 60, 8], [752, 420, 90, 7], [1128, 420, 70, 7], [792, 352, 34, 6], [1092, 366, 40, 6], [1142, 470, 100, 8], [806, 548, 70, 8], [930, 650, 70, 9], [984, 658, 90, 10], [1108, 610, 70, 8]].forEach(([x, y, n, w], k) => ribbon(k % 2 ? M.goo : M.flesh, [[0, .6], [.3, 1.1], [.65, .8], [.88, .95], [1, .25]].map(([e, a]) => [...P(x + 4 * S(e * 5 + k) + q.swing * e * e * n * .8, y + e * n * q.drip * (1 + q.boil * S(q.ph + k * 1.3)), .78 - e * .1), w * a * U, w * a * U]), { bulge: .14, fold: .03, folds: 1.4, seed: 440 + k, tear: -1, lump: .2, nu: 50, nv: 14 }));
  // wyładowania przy rurach: łamane, cienkie
  const zig = (pts, w, seed) => { for (let k = 0; k < pts.length - 1; k++) { const a = pts[k], b = pts[k + 1]; bone(M.glow, [[...a, w * (1 - k / pts.length * .5)], [...b, w * (1 - (k + 1) / pts.length * .5)]], { seed: seed + k, tear: -1, nu: 3, nv: 6 }); } };
  const bolt = (a, b, seed, n = 6, z = -1.5, k0 = q.spark, w = .048) => { const A = P(...a), B = P(...b), l = Math.hypot(B[0] - A[0], B[1] - A[1]) || 1, nx = -(B[1] - A[1]) / l, ny = (B[0] - A[0]) / l; zig(Array.from({ length: n + 1 }, (_, k) => { const e = k / n, j = k > 0 && k < n ? (k % 2 ? 1 : -1) * .16 * (.6 + .5 * S(k * 3.1 + seed + q.sph * TAU)) : 0; return k0 > .02 ? [A[0] + (B[0] - A[0]) * e + nx * j, A[1] + (B[1] - A[1]) * e + ny * j, z] : [90, 90, 0]; }), w * k0, 500 + seed * 10); };
  bolt([634, 246], [612, 168], 1, 6, -1.5, q.spark, .036); bolt([1126, 262], [1150, 186], 2, 6, -1.5, q.spark, .036); bolt([1246, 424], [1312, 368], 4, 6, -1.5, q.spark, .032);
  // błękit przeciekający spod okna na dolne ujście
  bolt([1050, 628], [1068, 684], 5, 4, 1.35, q.dim, .042); bolt([1060, 654], [1040, 672], 6, 2, 1.36, q.dim, .028);
  const pud = G.L.length;
  // --- kałuża przy podłodze: nierówny, niski brzeg
  [[392, 882, 56], [470, 884, 80], [590, 888, 90], [720, 890, 80], [850, 892, 95], [990, 892, 90], [1120, 890, 85], [1235, 886, 80], [1326, 882, 56]].forEach(([x, y, w], k) => ball(k % 2 ? M.goo : M.back, P(x, y - 12 - 14 * q.melt - 5 * q.sag, -.45 + .1 * S(k * 2)), [w * U * (1 + .12 * q.sag + .75 * q.melt * (k > 0 && k < 8 ? 1 : .1)), (.36 + .06 * S(k * 3)) * (1 + .25 * q.sag + .30 * q.melt * (1 + .6 * S(k * 2.1))) * (1 + q.boil * S(q.ph + k * 1.1)), .5 + .5 * q.melt], { seed: 300 + k }));
  [[624, 848], [859, 848], [745, 850], [980, 850]].forEach(([x, y], k) => ball(M.back, P(x, y, -1.0), [.75, .42, .3], { seed: 320 + k }));
  const melted = G.L.length, HID = [90, 90, 0], put = (mat, c, r, vx, vy, len, seed) => { const l = Math.hypot(vx, vy) || 1, X = vx / l, Y = vy / l, L = r * len, y = Math.max(c[1], .10); bone(mat, r > .02 ? [[c[0] + X * r, y + Y * r, c[2], r * .35], [c[0], y, c[2], r], [c[0] - X * L * .5, y - Y * L * .5, c[2] - .05, r * .62], [c[0] - X * L, y - Y * L, c[2] - .1, r * .12]] : [[90, 90, 0, .02], [90, 90.1, 0, .02], [90, 90.2, 0, .02], [90, 90.3, 0, .02]], { seed, tear: -1, nu: 18, nv: 10 }); };
  // krople urywają się ze strug: puchną, spadają coraz szybciej, rozpłaszczają się na podłodze
  [[640, 392], [1116, 440], [736, 548], [1173, 678], [862, 736], [1070, 834], [884, 214]].forEach(([x, y], k) => { const e = (q.dropU + k * .37) % 1, p = P(x, y), g = clamp(e / .4), f = clamp((e - .4) / .34), z = clamp((e - .74) / .1), y0 = p[1] - .05, fl = Math.max(.1, (k % 3 === 0 ? .02 : .10) * y0); put(M.flesh, [p[0] + q.swing * .4, y0 + (fl - y0) * f * f, 1.75], q.dropK * (.035 + .075 * g) * (1 - z), 0, -1, 2.0 + 2.6 * f, 600 + k); });
  // bąble w szlamie: rosną i pękają
  [[560, 800, .34], [820, 800, .30], [1200, 820, .36], [690, 640, .26], [1010, 860, .30], [1140, 610, .24], [470, 850, .26]].forEach(([x, y, r], k) => { const e = (q.dropU * (k % 2 + 1) + k * .29) % 1, g = e < .62 ? S(e / .62 * 1.5708) : e < .68 ? 1.12 : 0, c = on(x, y, .12); ball(M.goo, g > 0 && q.bub > 0 ? c : HID, g > 0 && q.bub > 0 ? [q.bub * r * g * 1.15, q.bub * r * g * .85, q.bub * r * g * .7] : [.02, .02, .02], { seed: 620 + k }); });
  // wyrzut szlamu: struga po łuku od czoła (s = jetA) do ogona (jetB)
  const jet = (c, dx, y1, w, k, n1) => { for (let m = 0; m < n1; m++) { const o = m - (n1 - 1) / 2, A = clamp(q.jetA * (1 - .10 * Math.abs(o)) - .03 * m), B = clamp(q.jetB + .05 * S(m * 2.1 + k)), hot = A - B > .04 && q.jetA > 0, n = 18, Q = []; for (let j = 0; j <= n; j++) { const e = j / n, s = B + (A - B) * e, W1 = w * (.45 + .55 * s) * (.12 + .88 * Math.max(0, S(3.1415 * e ** 1.5)) ** .6) * (1 + .35 * S(e * 11 + k * 2 + m * 2.3 + q.run * TAU)); Q.push(hot ? [c[0] + (dx + o * .5) * s + .10 * S(s * 7 + m * 2), c[1] + (y1 - c[1]) * s * s + (1.1 + o * .4) * s * (1 - s) * 1.3, 1.45 - k * .1 - Math.abs(o) * .06, W1, W1] : [90 + e, 90, 0, .02, .02]); } ribbon(m % 2 ? M.flesh : M.drip, Q, { bulge: .16, fold: .05, folds: 1.6, seed: 640 + k * 5 + m, tear: -1, lump: .28, nu: 90, nv: 16 }); } };
  const J0 = HD(P(884, 142)), J4 = P(1180, 545), J2 = P(1116, 345); jet(J0, 8.6 - J0[0], .30, .36, 0, 4); jet(J4, 8.0 - J4[0], .30, .26, 1, 3); jet(J2, 8.8 - J2[0], .5, .14, 2, 2);
  for (let k = 0; k < 9; k++) { const a = -.2 + k / 8 * 3.5, e = q.splash, v = .9 + .5 * S(k * 2.7), x = 8.35 + C(a) * v * e * 1.35; put(k % 2 ? M.drip : M.flesh, [Math.min(x, 9.1), .1 + S(a) * v * 2.9 * e * (1.15 - e), 1.9], e > 0 && e < 1 ? .17 * (1 - e * .7) * (.7 + .3 * S(k * 4)) : 0, C(a) * 1.35, S(a) * 2.9 * (1.15 - 2 * e), 3, 650 + k); }
  // rozprysk z rany (trafienie) i z pękniętego brzucha (śmierć)
  for (let k = 0; k < 34; k++) { const rnd = (n) => { const f = S(k * 12.99 + n * 78.23) * 437.58; return f - Math.floor(f); }, big = q.burstR > 4, a = rnd(1) * TAU, e = q.burst, v = q.burstR * (.25 + .75 * rnd(2)), o = big ? 2.4 : .9, c = P(900, big ? 460 : 430), g = big ? 9 : 3.4, r = (.035 + .13 * rnd(3) ** 2.2) * (big ? 1.45 : 1.1);
    const x = c[0] + (rnd(4) - .5) * 2 * o + C(a) * v * e, y = c[1] + (rnd(5) - .5) * 2 * o + (S(a) * v + 2.2) * e - g * e * e, on2 = e > 0 && e < 1 && y > .1 && x > -7.1 && x < 9.2; put([M.drip, M.flesh, M.goo][k % 3], [x, y, 2.0], on2 ? Math.max(.03, r * (1.1 - .6 * e)) : 0, C(a) * v, S(a) * v + 2.2 - 2 * g * e, 2.2 + 1.6 * rnd(6), 670 + k); }
  for (const m of G.L) for (let k = 1; k < m.pos.length; k += 3) if (m.pos[k] < -.36) m.pos[k] = -.36;
  // topnienie: co zeszło pod posadzkę, chowa się za brzegiem kałuży
  G.spots = { shoulder: P(640, 284), belly: W0 };   // miejsca efektów (scripts/ui/boss_fx/the_clog.gd)
  if (q.melt > 0) { const k0 = 1 - .87 * clamp(q.melt), fl = .10 * Math.min(1, q.melt * 4), own = new Map(); for (const g of GR) for (let k = g[0]; k < g[1]; k++) own.set(k, g);
    G.L.slice(0, melted).forEach((m, k) => { if (k >= pud && k < pud + 13) return; const g = own.get(k); for (let v = 0; v < m.pos.length; v += 3) { const x = m.pos[v], y = m.pos[v + 1]; if (g) { m.pos[v] = g[2][0] + (x - g[2][0]) * g[3]; m.pos[v + 1] = g[2][1] * k0 + (y - g[2][1]) * g[4] - g[5] * 3.2; } else m.pos[v + 1] = y * k0 + q.melt * .16 * S(x * 1.7 + 1) * clamp(y / 5); if (m.pos[v + 1] < fl) m.pos[v + 1] = fl; } }); }
  return G;
}
