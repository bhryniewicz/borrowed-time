// Inkasent prądu v4 – zielony duch z ilustracji autora (boss_splash_storm_wraith). Punkty w px ilustracji 1672×941; stopy = y 822, środek x 800.
// build(taśma, klatka) składa figurę z POZY (ruch.js): ciemna szata, na niej ektoplazma (smugi zlane w jedną bryłę: `razem` w mat.json), kaptur z oczami,
// żelazo na plecach (cylinder-przewodnik, dwie obręcze) i pioruny. Liczba części i wierzchołków jest stała: czego nie ma, stoi poza kadrem.
import { make, M } from './parts.js';
import { pose, TAPES, REST, POSE } from './ruch.js'; export { TAPES, REST, POSE, pose };
const K = .0146, CX = 815, FY = 822, fract = (x) => x - Math.floor(x), rnd = (k) => fract(Math.sin(k * 12.9898) * 43758.5453), C = Math.cos, S = Math.sin, TAU = 6.28319;
const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1]; return [c[0] + x * C(a) - y * S(a), c[1] + x * S(a) + y * C(a), ...p.slice(2)]; };
export function build(name, i) {
  const q = pose(name, i), G = make(), { ribbon, bone, ringp, ball, zig, lathe } = G; G.tear = 1; G.q = q;
  const bend = (x, y) => { const h = Math.max(0, y) / 9.5, k = Math.min(1.25, h), low = Math.max(0, 1 - h) ** 1.5, sq = Math.max(.08, 1 - q.squash / 8.5); return [x * (1 + .05 * q.squash * (1 - h * .5) + q.burst * .05) + q.dx + q.lean * k * k - q.trail * low, y * sq + q.lift * Math.min(1, .35 + h)]; };
  const P = (px, py, z) => { const o = bend((px - CX) * K, (FY - py) * K); return z === undefined ? o : [...o, z]; };
  const R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...P(x, y, z + dz), l * K, w * K]);
  const wv = (k, a = 1) => (u) => [q.live * S(u * 4.2 - q.ph + k) * q.amp * a * u * .6 - q.trail * .25 * u * u, q.burst * u * .2, .05 * S(u * 6 + k)];
  /** smuga ektoplazmy: r = [x, y, pół szerokości, dz]; koniec faluje, `fade` gasi ją od dołu; T – obrót (ręka) */
  const dim = (y) => Math.max(0, Math.min(1, 1 - q.fade * 1.9 + .9 * Math.max(0, Math.min(1, (FY - y) / 750))));
  const gone = (ys) => q.fade > 0 && Math.max(...ys.map(dim)) < .30 ? 90 : 0;
  function ecto(z, r, sd, { a = 1, T = (p) => p, k = 1, nv = 12, free = 0 } = {}) { const n = r.length - 1, far = gone(r.map((p) => p[1])); bone(M.ecto, r.map(([x, y, w, dz = 0], j) => { const u = j / n, p = T(P(x, y, z + dz)), s = q.amp * a * (free ? 1 : u) * u * q.live; const e = dim(y); 
      return [p[0] + far + s * S(q.ph - u * 3.1 + sd * 1.7) + q.burst * .10 * u * (x - CX) * K * .5, p[1] + s * .55 * S(q.ph * 2 - u * 2.6 + sd) + q.fade * u * .6, p[2], w * K * k * e]; }), { seed: sd, nv }); }
  const off = (p) => [p[0] + 90, p[1]];

  // --- szata: ciemny, podarty płaszcz odchylony w tył; z przodu i na dole strzępy jak pazury
  ribbon(M.back, R(-1.1, [800, 230, 70], [770, 380, 120], [745, 540, 150], [735, 680, 150], [730, 770, 110]), { bulge: .35, folds: 5, fold: .14, seed: 3, tear: .9, wave: wv(0, .7), nu: 110, nv: 60 });
  ribbon(M.cloth, R(-.35, [800, 250, 62], [790, 380, 92], [790, 520, 92], [765, 640, 70], [700, 760, 26]), { bulge: .5, folds: 4, fold: .14, seed: 5, tear: .55, wave: wv(1, .8), nu: 110, nv: 50 });
  ribbon(M.cloth, R(-.2, [868, 420, 34], [884, 540, 46], [850, 650, 40], [760, 730, 20], [672, 790, 4]), { bulge: .3, folds: 2, fold: .10, seed: 6, tear: .35, wave: wv(2, .8), nu: 80, nv: 30 });
  ribbon(M.back, R(-.25, [770, 420, 30], [740, 560, 40], [690, 660, 32], [622, 716, 5]), { bulge: .3, folds: 2, fold: .10, seed: 7, tear: .35, wave: wv(3, .8), nu: 80, nv: 30 });
  ribbon(M.cloth, R(-.15, [905, 470, 24], [935, 600, 36], [925, 710, 26], [890, 800, 4]), { bulge: .3, folds: 2, fold: .10, seed: 8, tear: .35, wave: wv(4, .8), nu: 80, nv: 30 });

  // --- żelazo na plecach: łapa, cylinder-przewodnik z kołnierzami i dwie obręcze-kajdany; odpada w całości (drop)
  const A0 = P(775, 268), fly = (c0, x1, y1, rz) => (p) => { if (!q.drop) return p; const u = q.dropY, c = [c0[0] + (x1 - c0[0]) * u, c0[1] + (y1 - c0[1]) * u], o = turn(c0, rz * q.dropR)(p); return [o[0] - c0[0] + c[0], o[1] - c0[1] + c[1], ...p.slice(2)]; };
  const TC = (p) => fly(A0, -1.5, .62, 1.18)(turn(A0, q.cond - .0)(p)), I = (x, y) => { const d = turn([0, 0], .22)([(x) * K, y * K]); return [A0[0] + d[0], A0[1] + d[1]]; };
  const seg = (mat, y0, y1, r0, r1, z = -.15) => bone(mat, [0, .5, 1].map((u) => [...TC([...I(0, y0 + (y1 - y0) * u), z]), (r0 + (r1 - r0) * u) * K]), { nu: 8, nv: 20 });
  seg(M.ironlo, -20, 34, 27, 27); seg(M.iron, 30, 46, 38, 38, -.05); seg(M.coil, 46, 96, 21, 21); seg(M.iron, 62, 70, 26, 26, 0); seg(M.iron, 80, 88, 26, 26, 0); seg(M.iron, 94, 112, 36, 38, -.05); seg(M.ironlo, 112, 120, 24, 20, 0); ball(M.iron, [...TC([...I(0, 128), .05]), ].slice(0, 3), [.24, .24, .24]);
  const tip = TC([...I(0, 140), .3]); G.tip = tip;
  const shackle = (x, y, r, ax, ay, a, z, F) => { const o = P(ax, ay), c = F(turn(o, a)([...P(x, y), z])); const n = 26; bone(M.iron, Array.from({ length: n + 1 }, (_, j) => { const h = j / n * TAU + .3; const e = F(turn(o, a)([P(x, y)[0] + C(h) * r * K, P(x, y)[1] + S(h) * r * K, z + .25 * S(h * .5)])); return [...e, 12.5 * K]; }), { nu: 78, nv: 12 }); return c; };
  const OL = P(740, 262), FL = fly(OL, -3.4, 1.62, 1.5), FR = fly(P(950, 330), 3.1, 1.5, -1.4);
  shackle(690, 236, 54, 742, 262, q.ringL, -.55, FL); ball(M.ironlo, FL(turn(OL, q.ringL)([...P(736, 262), -.35])), [.36, .36, .3]);
  bone(M.ironlo, [[...FL([...P(690, 300), -.6]), .2], [...FL([...P(735, 280), -.5]), .24], [...FL([...P(790, 262), -.45]), .26]], {});
  shackle(950, 338, 52, 905, 330, q.ringR, -.5, FR);

  // --- ektoplazma: tylne smugi, płaszcz płomieni na piersi, spódnica, korona
  const f = q.flare;
  ecto(-1.3, [[760, 420, 40], [690, 500, 46], [620, 560, 34], [540, 585, 22], [470, 590 - 20 * f, 4]], 1, { a: 1.1 });
  ecto(-1.3, [[740, 560, 46], [680, 650, 48], [620, 710, 36], [560, 745, 20], [505, 750, 4]], 2, { a: 1.1 });
  ecto(-1.35, [[780, 640, 56], [750, 730, 56], [720, 775, 40], [680, 800, 14]], 3, { a: .8 });
  ecto(-1.3, [[930, 600, 60], [950, 700, 50], [965, 770, 24], [960, 806, 4]], 4, { a: .8 });
  ecto(.25, [[886, 300, 36], [918, 400, 32], [962, 500, 34], [1000, 590, 30], [1012, 680, 17], [1000, 760, 3]], 5, { a: .9 });
  ecto(.45, [[866, 290, 36], [880, 360, 27], [906, 430, 22], [918, 520, 21], [898, 610, 15], [862, 690, 3]], 6, { a: .9 });
  ecto(.2, [[800, 276, 32], [764, 340, 24], [744, 420, 17], [752, 500, 13], [772, 560, 9], [764, 620, 2]], 7, { a: .8 });
  ecto(.1, [[738, 500, 11], [726, 570, 15], [690, 640, 13], [640, 672, 2]], 8, { a: .8 });
  ecto(.3, [[930, 350, 28], [975, 430, 26], [1030, 510, 20], [1066, 590, 12], [1072, 660, 2]], 9, { a: 1 });
  ecto(.5, [[905, 410, 14], [862, 470, 12], [842, 540, 8], [850, 600, 2]], 10, { a: 1 });
  ecto(.4, [[985, 540, 16], [962, 620, 14], [940, 690, 9], [948, 750, 2]], 11, { a: 1 });

  // --- ręce: smugi ektoplazmy od barku, na końcu długie, cienkie palce
  const SR = P(915, 330), ER = P(1040, 470), WR = P(1130, 545), TR = turn(SR, q.armR), T2 = (p) => TR(turn(ER, q.foreR)(p)), T3 = (p) => T2(turn(WR, q.curlR * .6)(p));
  const mixT = (A, B) => { let j = -1; return A.map((t, n) => t); };
  const limb = (z, pts, Ts, sd) => bone(M.ecto, pts.map(([x, y, w, dz = 0], j) => { const p = Ts[j](P(x, y, z + dz)); return [p[0] + gone(pts.map((p) => p[1])), p[1] + .05 * S(q.ph + j) * q.live, p[2], w * K * dim(y)]; }), { seed: sd, nv: 14 });
  const id = (p) => p;
  limb(.5, [[880, 320, 40], [950, 370, 40], [1040, 470, 32], [1085, 515, 24], [1135, 550, 21], [1160, 566, 16]], [id, TR, TR, T2, T2, T3], 20);
  const finger = (z, pts, c, a, T, sd) => bone(M.ecto, pts.map(([x, y, w], j) => { const p = T(turn(P(...c), a * j * .35)(P(x, y, z))); p[0] += gone(pts.map((p) => p[1] + 120)); return [...p, w * K * dim(y)]; }), { seed: sd, nv: 10, nu: 30 });
  [[[1150, 552, 11], [1195, 556, 9], [1222, 585, 7], [1226, 622, 1.5]], [[1150, 562, 11], [1186, 588, 9], [1200, 626, 7], [1188, 664, 1.5]], [[1142, 568, 11], [1158, 610, 9], [1158, 650, 7], [1140, 680, 1.5]], [[1130, 560, 10], [1122, 596, 8], [1108, 622, 1.5]]].forEach((p, k) => finger(.6 + k * .06, p, p[0], -q.curlR, T3, 21 + k));
  ecto(.4, [[1040, 470, 26], [1040, 530, 22], [1062, 590, 14], [1058, 650, 2]], 25, { T: TR, a: 1 });
  const SL = P(770, 320), EL = P(630, 395), WL = P(515, 420), L1 = turn(SL, -q.armL), L2 = (p) => L1(turn(EL, -q.foreL)(p)), L3 = (p) => L2(turn(WL, -q.curlL * .6)(p));
  limb(-.15, [[800, 310, 36], [730, 340, 34], [630, 395, 26], [570, 410, 20], [510, 420, 17], [488, 426, 14]], [id, L1, L1, L2, L2, L3], 30);
  [[[496, 418, 10], [448, 410, 8], [414, 432, 7], [402, 468, 1.5]], [[498, 426, 10], [458, 446, 8], [438, 482, 7], [446, 516, 1.5]], [[504, 430, 10], [486, 470, 8], [482, 506, 7], [498, 534, 1.5]], [[514, 428, 9], [520, 462, 7], [532, 486, 1.5]]].forEach((p, k) => finger(.0 + k * .06, p, p[0], q.curlL, L3, 31 + k));
  ecto(-.2, [[640, 392, 20], [620, 450, 20], [576, 500, 15], [560, 560, 2]], 35, { T: L1, a: 1 });
  ecto(-.3, [[740, 320, 22], [650, 318, 18], [570, 322, 12], [524, 350, 2]], 36, { a: .9 });

  // --- głowa: kaptur z płomieni wokół ciemnej twarzy, dwa świecące oczy; korona bije w górę i w tył
  const NK = P(872, 300), HD = (p) => { const o = turn(NK, q.headR)(p); o[0] += q.headX; o[1] += q.headY; return o; }, hr = { T: HD, free: 0 };
  ecto(.1, [[866, 300, 40], [858, 240, 50], [866, 185, 50], [878, 150, 30]], 40, { T: HD, a: .15 });
  [[[850, 180, 34], [826, 140, 27], [788, 122, 15], [752, 140, 2]], [[866, 160, 34], [860, 116, 28], [838, 84 - 8 * f, 14], [806, 74 - 16 * f, 2]], [[884, 150, 32], [896, 108, 24], [890, 76 - 6 * f, 12], [862, 46 - 20 * f, 2]], [[904, 160, 27], [926, 126, 19], [940, 104, 10], [936, 74 - 10 * f, 2]], [[918, 190, 20], [952, 166, 14], [984, 160, 8], [1012, 138, 1.5]], [[840, 225, 32], [798, 210, 22], [764, 212, 12], [728, 192, 2]]].forEach((p, k) => ecto(.2 + (k % 2) * .12, p, 41 + k, { T: HD, a: .55 }));
  ecto(1.0, [[844, 268, 13], [836, 220, 13], [846, 176, 13], [874, 148, 12], [906, 156, 10], [924, 186, 8], [928, 214, 5]], 48, { T: HD, a: .05 });
  ecto(1.0, [[848, 262, 15], [872, 296, 17], [900, 292, 12], [918, 262, 8], [928, 226, 5]], 49, { T: HD, a: .05 });
  { const v = q.fade > .78 ? 0 : 1 - q.fade * .7, c = HD([...P(886, 226), 1.1]); if (!v) c[0] += 90; ball(M.void, c, [.56 * Math.max(v, .1), 1.06 * Math.max(v, .1), .30]); }
  const eye = (pts, k) => bone(M.eye, pts.map(([x, y, w]) => { const c = HD([...P(x, y), 1.75]); if (q.eye < .15) c[0] += 90; return [...c, w * K * (.55 + .45 * q.eye)]; }), { seed: k, nv: 12, nu: 16 });   // skośne szpary, groźne
  eye([[868, 193, 3], [878, 201, 8.5], [892, 212, 7.5], [897, 219, 3]], 1); eye([[925, 201, 2], [919, 206, 6.5], [910, 215, 6], [906, 220, 2.5]], 2);
  ecto(1.45, [[838, 176, 9], [862, 180, 12], [884, 194, 9], [901, 212, 3]], 50, { T: HD, a: .03 }); ecto(1.45, [[934, 180, 6], [924, 188, 8], [912, 200, 6], [903, 212, 2]], 51, { T: HD, a: .03 });   // brwi kaptura

  // --- iskry z przewodnika, łuki po ciele, słup pioruna; nowy rysunek co klatkę (seed)
  const jag = (a, b, n, amp, sd) => Array.from({ length: n + 1 }, (_, j) => { const u = j / n, L = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, d = j && j < n ? (rnd(sd * 7.3 + j * 3.1) - .5) * 2 * amp * (j % 2 ? 1 : -.8) : 0; return [a[0] + (b[0] - a[0]) * u - (b[1] - a[1]) / L * d, a[1] + (b[1] - a[1]) * u + (b[0] - a[0]) / L * d]; });
  const bolt = (on, a, b, n, amp, sd, w) => zig(M.bolt, on ? jag(a, b, n, amp, sd) : jag([90, 1], [91, 3], n, .1, 1), 2.4, w, w * .22);
  for (let k = 0; k < 4; k++) { const sd = q.seed * 5 + k, h = 1.95 + (k - 1.5) * .62 + (rnd(sd) - .5) * .5, l = (k < 2 ? 1.5 : 1.15) * q.zap * (.8 + .5 * rnd(sd + 9)); bolt(q.zap > 0 && (k < 2 || q.zap > .65), tip, [tip[0] + C(h) * l, tip[1] + S(h) * l], 5, .17, sd, .085); }
  const on = q.arcs > 0, w1 = T3(P(1150, 560)), w0 = L3(P(500, 424)), n0 = HD(P(885, 300));
  bolt(on, tip, w0, 8, .32, q.seed * 3 + 1, .09); bolt(on, tip, n0, 6, .25, q.seed * 3 + 2, .08); bolt(on, n0, w1, 8, .30, q.seed * 3 + 3, .09); bolt(on && name === 'charge', w1, [tip[0] + .4, tip[1]], 9, .34, q.seed * 3 + 4, .08);
  const top = [tip[0] - .5, 12.15]; bolt(q.big > 0, tip, top, 7, .40, q.seed * 3 + 5, .26 * q.big + .02); bolt(q.big > 0, [tip[0] - .1, tip[1] + .5], [tip[0] - 2.2, tip[1] + 1.7], 5, .25, q.seed * 3 + 6, .12); bolt(q.big > 0, [tip[0], tip[1] + .6], [tip[0] + 1.9, tip[1] + 1.8], 5, .25, q.seed * 3 + 7, .12);

  // --- oderwane płomyki: odpływają w górę i w tył, w śmierci unoszą się jako ostatnie
  [[520, 690, 13], [610, 480, 11], [1075, 700, 12], [1000, 260, 10], [700, 170, 9], [455, 560, 9], [880, 770, 12]].forEach(([x, y, r], k) => { const l = fract(q.fl * (q.drop ? 2 : 1) + k * .381), p = P(x, y), g = q.live * S(3.1416 * l) * (q.fade > .95 ? .0 : 1) * (.8 + .5 * q.burst);
    const c = [p[0] - l * (.6 + .5 * q.trail) + .1 * S(q.ph + k), p[1] + l * 1.3 - .4]; const z = g < .25 ? off(c) : c, s = Math.max(.25, g) * r * K; bone(M.ecto, [[z[0] + .1, z[1] - s * 1.1, .2, s * .5], [z[0], z[1], .2, s], [z[0] - .1, z[1] + s * 1.5, .2, s * .45], [z[0] + .05, z[1] + s * 2.6, .2, .012]], { seed: 60 + k, nv: 10 }); });
  return G;
}
