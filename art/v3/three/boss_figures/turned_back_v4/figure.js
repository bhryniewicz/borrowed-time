// Odwrócony v4 – postać z ilustracji autora (boss_splash_turned_back): stoi tyłem, głowa zwieszona pod płaskim kapeluszem, cztery kolce w plecach.
// Punkty mierzone wprost na ilustracji (px 1672×941): x0 = 850, podłoga y = 885, 79,3 px = 1 jednostka (32 px taśmy).
import { make, M, at } from './parts.js';
import { pose, tape, TAPES, REST } from './ruch.js'; export { TAPES, REST, pose };
const K = 79.3, S = Math.sin, C = Math.cos;
// bryła pleców: y -> [środek, pół szerokości w lewo, w prawo] (px ilustracji)
const BODY = [[285, 893, 34, 44], [305, 880, 68, 76], [335, 872, 110, 130], [385, 868, 148, 158], [450, 864, 172, 176], [540, 856, 188, 196], [640, 848, 206, 226], [740, 843, 246, 240], [820, 840, 290, 262], [885, 838, 334, 306]];
const row = (y) => { y = Math.max(285, Math.min(884, y)); let i = 0; while (y > BODY[i + 1][0]) i++; const a = BODY[i], b = BODY[i + 1], t = (y - a[0]) / (b[0] - a[0]); return a.map((v, k) => v + (b[k] - v) * t); };
const BULGE = 1.25;
const bodyZ = (x, y) => { const [, c, l, r] = row(y), v = Math.min(.97, Math.abs(x - c) / (x < c ? l : r)); return BULGE * Math.sqrt(1 - v * v * .96); };

export function build(name, i) {
  const q = pose(name, i), LAG = tape(name)?.lag ?? 0, G = make(), { ribbon, bone, plate, ringp, poly, ball, lathe } = G; G.q = q; G.tear = q.tear;
  const mkP = (t) => { const N = LAG ? 8 : 0, Q = Array.from({ length: N + 1 }, (_, k) => pose(name, t - LAG * k / 8)), o = {};   // im niżej, tym starsza poza: opóźnienie materii
    const old = (d) => { const f = Math.min(d, .999) * N, k = Math.floor(f), w = f - k, a = Q[k], b = Q[Math.min(N, k + 1)]; for (const n of ['dx', 'lean', 'twist', 'trail', 'hunch', 'breath', 'lift']) o[n] = a[n] + (b[n] - a[n]) * w; return o; };
    const bend = (x, y) => { const h = Math.max(0, y) / 7.5, d = Math.max(0, 5 - y) / 5, q = old(Math.max(0, Math.min(1, (6 - y) / 6))); let X = x + q.dx + q.lean * h * h + q.twist * Math.min(1, h) * .4 - q.trail * d * d, Y = y;
      X += q.hunch * .35 * Math.max(0, h - .55); Y -= q.hunch * .55 * Math.max(0, h - .5); Y += q.breath * Math.max(0, h - .4) * .3; return [X, Y + q.lift]; };
    return (px, py, z = 0) => [...bend((px - 850) / K, (885 - py) / K), z]; };
  const P0 = mkP(i);
  // śmierć: pusty płaszcz opada; dół układa się na posadzce i rozjeżdża, barki zachowują kształt i osiadają na wierzchu
  const sink = (p) => { const c = q.fall; if (!c) return p; const y = Math.max(0, p[1]), low = .10 * y + .62 * Math.log(1 + Math.exp((y - 5.6) * 1.5)) / 1.5; const o = [...p]; o[0] += c * ((p[0] - .3) * .16 * (1 - y / 9) + .55 * (y / 8) ** 2); o[1] = y * (1 - c) + c * (low + .10 * S(p[0] * 2.3 + 1)); return o; };
  const P = (px, py, z = 0) => sink(P0(px, py, z)), shiftOf = (px, py) => { const a = P0(px, py), b = sink(a); return [b[0] - a[0], b[1] - a[1]]; }, mv = (d) => (p) => { const o = [...p]; o[0] += d[0]; o[1] += d[1]; return o; };
  const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1], cc = C(a), s = S(a); return [c[0] + x * cc - y * s, c[1] + x * s + y * cc, ...p.slice(2)]; };
  const chain = (...f) => (p) => f.reduceRight((a, g) => g(a), p);
  // płat w px ilustracji: [x, y, lewo, prawo, dz?]; onBody – leży na plecach
  const R = (rows, dz = 0, onBody = true, P_ = P) => rows.map(([x, y, l, r = l, d = 0]) => [...P_(x, y, (onBody ? bodyZ(x, y) : 0) + dz + d), l / K, r / K]);
  const wv = (k, a = 1) => (u, v) => { const s = (S(u * 5 - q.ph + k) - S(k)) * q.amp * a * u * u * 2, st = Math.max(0, (u - .45) / .55), kn = q.step * st * Math.exp(-((v - (q.step > 0 ? -.4 : .45)) ** 2) * 7); return [s + kn * .12, Math.abs(kn) * .10, Math.abs(kn) * .4 + .05 * S(u * 6 + k - q.ph) * q.amp * 6]; };

  // --- obręcz za głową
  const RC = P0(862, 256, -2.4); RC[0] += q.ringDx; RC[1] += q.ringDy; let flat = 1, rr = q.ringRot;
  if (q.t > 6) { const f = Math.min(1, (q.t - 6) / 5) ** 2, b = q.t > 11 && q.t < 14 ? .45 * Math.sin((q.t - 11) / 3 * 3.1416) : 0, ro = Math.max(0, q.t - 10.5), x = -5.0 * (1 - Math.exp(-ro * .30)), top = Math.max(0, Math.min(1, (q.t - 14.5) / 4)) ** 1.6; RC[0] += x; RC[1] += (2.36 - RC[1]) * f + b; rr -= x / 2.36; flat = 1 - .84 * top; RC[1] += (.45 - RC[1]) * top; RC[2] += 5 * top; }
  ringp(M.ring, RC, 185 / K * q.ringK, 172.5 / K * q.ringK, { rz: rr, th: .1, bev: .02, seed: 1, tear: -1 });
  if (flat < 1) { const a = G.L[G.L.length - 1].pos; for (let n = 1; n < a.length; n += 3) a[n] = Math.max(.05, RC[1] + (a[n] - RC[1]) * flat); }

  // --- cztery kolce wbite w plecy: ostrze, mały kołnierz, trzon, duży kołnierz, gruby trzpień
  // tułów -> środek, kąt i długość kolca; w ataku kolec 0 siedzi w dłoni, w śmierci każdy leci sam (REL chwila, LAND kiedy, gdzie i jak ląduje)
  const REL = [3, 5, 4, 6], LAND = [[13, 5.7, 1.35, -1.44, .2], [13.5, -5.3, .42, 3.02, .9], [11.5, -2.9, .36, 3.40, 1.3], [14, 4.0, .44, .16, .8]], GRIP = .34;
  const TIPS = [[803, 13], [641, 183], [577, 309], [1114, 268]], BASES = [[846, 296], [787, 342], [742, 412], [985, 352]];
  const stuck = (k, P_, q_) => { const b = P_(...BASES[k]), t = turn(b, q_.sp[k])(P_(...TIPS[k])), l = Math.hypot(t[0] - b[0], t[1] - b[1]), a = Math.atan2(t[1] - b[1], t[0] - b[0]); return { x: b[0] + C(a) * q_.pull[k], y: b[1] + S(a) * q_.pull[k], a, l }; };
  // prawa ręka: kąty z pozy albo z celu dłoni (dwa człony, łokieć na zewnątrz)
  const PALM = [1164, 716], armR = (P_, q_) => { const sh = P_(1030, 395), el = P_(1098, 565), pa = P_(...PALM); let a = q_.armR, e = q_.elbR; const st = stuck(0, P_, q_), g = [st.x + C(st.a) * st.l * GRIP, st.y + S(st.a) * st.l * GRIP];
    if (q_.ik > 0) { const w = q_.grab, T = [((q_.tx - 850) / K) * (1 - w) + g[0] * w, ((885 - q_.ty) / K) * (1 - w) + g[1] * w], l1 = Math.hypot(el[0] - sh[0], el[1] - sh[1]), l2 = Math.hypot(pa[0] - el[0], pa[1] - el[1]), d = Math.min(l1 + l2 - .02, Math.hypot(T[0] - sh[0], T[1] - sh[1])), c = Math.acos(Math.max(-1, Math.min(1, (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)))), h = Math.atan2(T[1] - sh[1], T[0] - sh[0]) - c;
      const E = [sh[0] + C(h) * l1, sh[1] + S(h) * l1], pos = (x) => ((x + 1) % 6.28319 + 6.28319) % 6.28319 - 1, ai = pos(h - Math.atan2(el[1] - sh[1], el[0] - sh[0])), ei = pos(Math.atan2(T[1] - E[1], T[0] - E[0]) - Math.atan2(pa[1] - el[1], pa[0] - el[0]) - ai); a += (ai - a) * q_.ik; e += (ei - e) * q_.ik; }
    const palm = turn(sh, a)(turn(el, e)(pa)); return { a, e, palm }; };
  const AR0 = armR(P0, q), held = (P_, q_) => { const s = stuck(0, P_, q_), h = q_.hold; if (!h) return s; const p = armR(P_, q_).palm, a = q_.hAng, w = h; const bx = p[0] - C(a) * s.l * GRIP, by = p[1] - S(a) * s.l * GRIP; return { x: s.x + (bx - s.x) * w, y: s.y + (by - s.y) * w, a: s.a + (a - s.a) * w, l: s.l }; };
  const fly = (k) => { const r = REL[k], [T, X, Y, A, H] = LAND[k], P_ = mkP(r), s = stuck(k, P_, pose(name, r)), u = Math.min(1, (q.t - r) / (T - r)), cx = s.x + C(s.a) * s.l / 2, cy = s.y + S(s.a) * s.l / 2, d = q.t - T, b = d > 0 && d < 2.5 && k ? .35 * Math.sin(d / 2.5 * 3.1416) : 0;
    let x = cx + (X - cx) * u, y = cy + (Y - cy) * u * u + H * 4 * u * (1 - u) + b, a = s.a + (A - s.a) * u; if (d > 0 && !k) a += .10 * Math.exp(-d * .5) * S(d * 2.8); return { x: x - C(a) * s.l / 2, y: y - S(a) * s.l / 2, a, l: s.l, z: u }; };
  const spike = (k, tip, base, prof, zt, zb, rot) => { const s = q.t > REL[k] ? fly(k) : k ? stuck(k, P0, q) : held(P0, q), f = s.z !== undefined ? Math.min(1, s.z * 5) : k ? 0 : q.sz, Z = s.z !== undefined ? 3.4 : 2.45; lathe(M.iron, [s.x, s.y, zb + (Z - zb) * f], [s.x + C(s.a) * s.l, s.y + S(s.a) * s.l, zt + (Z - zt) * f], prof.map(([u, r]) => [u, r / K]), { rot, seed: k + 1 }); };
  const long = (s, c = 1) => [[0, 22 * s], [.20, 21 * s], [.215, 31 * s * c], [.25, 32 * s * c], [.27, 24 * s], [.29, 15 * s], [.66, 12.5 * s], [.675, 21 * s], [.705, 22 * s], [.725, 12 * s], [.76, 9.5 * s], [.775, 13 * s], [.79, 9 * s], [.93, 4 * s], [1, .6]];
  spike(0, [803, 13], [846, 296], long(1), -.7, 1.05, .32);
  spike(1, [641, 183], [787, 342], [[0, 24], [.17, 23], [.19, 32], [.25, 32], [.27, 17], [.68, 13], [.70, 18], [.75, 20], [.79, 18], [.90, 15], [.93, 10], [1, 4]], -.5, 1.35, .1);
  spike(2, [577, 309], [742, 412], [[0, 23], [.20, 21], [.22, 31], [.30, 31], [.32, 16], [.50, 13], [.80, 9], [.815, 14], [.85, 14], [.865, 7], [.95, 4], [1, .6]], -.4, 1.25, .12);
  spike(3, [1114, 268], [985, 352], [[0, 25], [.30, 23], [.33, 34], [.41, 35], [.45, 31], [.47, 17], [.58, 15], [.60, 19], [.66, 11], [.90, 5], [1, 1]], -.5, .1, .2);

  // --- strzęp szala za karkiem, wnętrze płaszcza przy podłodze
  ribbon(M.scarf, R([[872, 268, 12], [835, 250, 20], [800, 262, 17], [768, 282, 5]], -.55, false), { bulge: .15, fold: .1, folds: 2, seed: 30, tear: .8, wave: wv(1, .4), nv: 24 });
  ribbon(M.void, R([[846, 700, 200, 210], [842, 800, 262, 244], [840, 880, 300, 280]], -.5, false), { flat: 1, bulge: .1, fold: .05, folds: 6, seed: 31, tear: .7, wave: wv(0, .8) });

  // --- ręce: bark -> łokieć -> nadgarstek -> dłoń; chude, kościste, węźlaste
  const hand = (side, E, W, H, F, T, z, k) => { const P = P0, up = side < 0 ? 0 : q.front * 1.75, sk = mv(side < 0 ? shiftOf(715, 400) : shiftOf(1030, 395)), fz = (f) => (p) => { const o = [...p]; if (o.length > 2) o[2] += up * f + q.fall * 1.2; return o; };
    const aA = side < 0 ? q.armL : AR0.a, TA = chain(sk, turn(T.sh, aA)), TE = chain(fz(1), TA, turn(T.el, side < 0 ? q.elbL : AR0.e)), TH = chain(fz(1), TA), TW = chain(TE, turn(T.wr, side < 0 ? q.wrL : q.wrR)), cu = side < 0 ? q.curlL : -q.curlR, fan = side < 0 ? q.fanL : q.fanR;
    const TS = (f, zs = 1) => (p, n, all) => { const g = all ? n / Math.max(1, all.length - 1) : 1; return fz(zs * (.15 + .75 * g))(sk(turn(T.sh, aA * f)(p))); };       // rękaw: strzępy zwisają, więc obracają się słabiej
    bone(M.skin, E.map(([x, y, r, dz = 0], n) => (n ? TE : TH)([...P(x, y, z + dz), r / K])), { seed: k, tear: -1 });                                    // przedramię
    bone(M.skin, W.map(([x, y, r, dz = 0], n) => (n ? TE : TH)([...P(x, y, z + .12 + dz), r / K])), { seed: k + 1, tear: -1 });                         // ścięgno wzdłuż przedramienia
    H.forEach((m, j) => bone(M.skin, m.map(([x, y, r, dz = 0]) => TW([...P(x, y, z + dz), r / K])), { seed: k + 2 + j, tear: -1 }));    // śródręcze
    F.forEach((f, j) => { const c0 = P(f[0][0], f[0][1]); const pts = f.map((p, n) => TW(turn(c0, fan * (j - 1.5) * .3 + (cu + q.fw * S(q.fp - j * .9) * side) * n * .45)([...P(p[0], p[1], z + .12 + j * .09 + (p[3] || 0) + (side > 0 ? q.hold * .5 : 0)), p[2] / K])));
      bone(M.skin, pts.slice(0, -1), { knuckle: .34, seed: k + 8 + j, tear: -1 }); const a = pts[pts.length - 2], b = pts[pts.length - 1], a1 = [a[0] - (b[0] - a[0]) * .12, a[1] - (b[1] - a[1]) * .12, a[2] + .05, a[3] * .95];
      bone(M.claw, [a1, [(a[0] * .5 + b[0] * .5), (a[1] * .5 + b[1] * .5), a[2] + .05, a[3] * .72], [b[0], b[1], b[2] + .05, .012]], { seed: k + 14 + j, tear: -1 }); }); return { TA, TE, TW, TS }; };
  // lewa (dalsza, mniejsza)
  const SL = { sh: P0(715, 400), el: P0(634, 545), wr: P0(585, 618) };
  const AL = hand(-1, [[668, 505, 19], [634, 550, 18], [606, 590, 15], [585, 618, 12.5], [576, 634, 12]], [[640, 535, 6], [606, 580, 6], [580, 616, 5]],
    [[[584, 616, 10], [571, 636, 10], [562, 656, 9]], [[588, 618, 10, .04], [578, 640, 10, .04], [572, 661, 9, .04]], [[592, 620, 10, .02], [587, 642, 9, .02], [583, 660, 8, .02]], [[592, 618, 8, -.05], [598, 636, 7, -.05]]],
    [[[562, 654, 8.2], [549, 677, 6.8], [547, 700, 5.6], [558, 726, 1.8]], [[572, 660, 8.2], [563, 687, 6.9], [565, 712, 5.7], [579, 739, 1.8]], [[583, 659, 7.6], [581, 685, 6.4], [586, 706, 5.4], [600, 726, 1.8]], [[598, 634, 7.2], [608, 654, 6.1], [610, 672, 5], [604, 694, 1.8]]], SL, -.25, 40);
  // prawa (bliższa): długie przedramię łukiem w dół, dłoń zwisa, palce zagięte do środka
  const SR = { sh: P0(1030, 395), el: P0(1098, 565), wr: P0(1160, 676) };
  const AR = hand(1, [[1072, 530, 23], [1100, 568, 22], [1134, 612, 19], [1156, 652, 15.5], [1162, 682, 14]], [[1098, 552, 7], [1138, 598, 7], [1164, 648, 6], [1170, 684, 5]],
    [[[1162, 676, 12], [1171, 704, 12], [1176, 732, 10]], [[1160, 676, 13, .05], [1163, 706, 12.5, .05], [1164, 737, 10.5, .05]], [[1156, 678, 12, .02], [1154, 706, 11.5, .02], [1151, 733, 9.5, .02]], [[1154, 676, 10, -.05], [1143, 696, 9, -.05], [1136, 710, 8.5, -.05]]],
    [[[1177, 731, 8.8], [1190, 762, 7.4], [1187, 792, 6], [1168, 824, 1.8]], [[1164, 736, 9.4], [1172, 770, 7.8], [1163, 799, 6.4], [1139, 826, 1.8]], [[1151, 732, 8.6], [1150, 762, 7.2], [1138, 786, 6], [1114, 806, 1.8]], [[1136, 709, 8.6], [1121, 730, 7.2], [1114, 749, 6], [1117, 778, 1.8]]], SR, .2, 60);
  const frays = (T, L, z, m, P_ = P) => L.forEach(([x, y, a, l, w], k) => { const c = T(P_(x, y, z)), X = C(a) * l / K, Y = S(a) * l / K, n = [-S(a) * w / K, C(a) * w / K]; ribbon(m, [[c[0], c[1], c[2], w / K, w / K], [c[0] + X * .5, c[1] + Y * .5 - .02, c[2] + .03, w * .8 / K, w * .7 / K], [c[0] + X, c[1] + Y - .06, c[2], .02, .02]], { bulge: .05, fold: .02, folds: 1, seed: 80 + k, tear: .5, nu: 24, nv: 8 }); });
  frays(AR.TE, [[1120, 580, -.35, 26, 8], [1140, 606, -.6, 24, 7], [1160, 640, -.9, 26, 7], [1118, 612, -2.2, 24, 7], [1142, 645, -2.0, 20, 6]], .32, M.cloak, P0); frays(AL.TE, [[622, 552, 2.9, 24, 7], [602, 580, 3.3, 22, 6], [618, 590, -1.3, 26, 7]], -.1, M.cloak, P0);

  // --- rękawy: spodnie strzępy i właściwy rękaw
  const LR = (T, rows, dz) => R(rows, dz, false, P0).map(T);
  ribbon(M.back, LR(AL.TS(.4), [[690, 420, 40], [660, 510, 40], [645, 590, 34], [640, 655, 10]], -.35), { bulge: .15, fold: .12, folds: 3, seed: 32, tear: 1, wave: wv(2, 1.2) });
  ribbon(M.back, LR(AL.TS(.4), [[705, 430, 34], [688, 520, 34], [676, 610, 30], [668, 690, 8]], -.2), { bulge: .15, fold: .12, folds: 3, seed: 33, tear: 1.05, wave: wv(3, 1.2) });
  ribbon(M.cloak, LR(AL.TA, [[752, 352, 26], [716, 400, 46], [676, 470, 48], [642, 535, 42], [618, 582, 26]], .05), { bulge: .5, fold: .22, folds: 4.5, seed: 34, tear: .9, wave: wv(4, .4) });
  ribbon(M.back, LR(AR.TS(.22, .8), [[1048, 440, 40], [1066, 530, 40], [1068, 610, 34], [1058, 680, 8]], -.1), { bulge: .15, fold: .12, folds: 3, seed: 35, tear: 1, wave: wv(5, 1.2) });
  ribbon(M.cloak, LR(AR.TS(1), [[985, 340, 34], [1025, 400, 50], [1056, 470, 50], [1082, 540, 42], [1108, 592, 26]], .25), { bulge: .55, fold: .22, folds: 4.5, seed: 36, tear: 1.2, wave: wv(6, .4) });

  // --- płaszcz: jedna bryła garbatych pleców, fałdy biegną od karku do ziemi
  ribbon(M.cloak, BODY.map(([y, c, l, r]) => [...P(c, y, 0), l / K, r / K]), { flat: 1, bulge: BULGE, fold: .24, folds: 8.5, seed: 37, tear: .34, wave: wv(0), nu: 150, nv: 110 });
  // osobne poły na dole: ciężkie, wleczone po ziemi, różnej długości
  [[700, 560, 640, 720, 570, 830, 512, 884, 46, 1], [760, 520, 715, 690, 672, 800, 640, 880, 50, 0], [800, 600, 782, 720, 770, 810, 756, 884, 44, 1], [985, 560, 1010, 700, 1040, 800, 1075, 884, 48, 1], [945, 640, 955, 740, 968, 820, 985, 880, 42, 0], [1035, 560, 1070, 690, 1105, 800, 1142, 880, 34, 0]].forEach(([a, b, c, d, e, f, g, h, w, m], k) =>
    ribbon(m ? M.cloak : M.back, R([[a, b, w * .04], [(a + c) / 2, (b + d) / 2, w * .4], [c, d, w * .85], [e, f, w], [g, h, w * .75]], .12 + .03 * (k % 3)), { bulge: .16, fold: .13, folds: 2.6, seed: 38 + k, tear: 1, wave: wv(k + 1, 1.1) }));
  // --- jasna, podarta peleryna: narzutka prawego barku, spod niej ukośny pas i zwisające języki (jak na ilustracji)
  const strip = (rows, seed, o = {}) => ribbon(o.m ?? M.cape, R(rows, o.dz ?? .22), { bulge: .12, fold: .15, folds: 2.6, seed, tear: 1.3, wave: wv(seed, .7), nv: 30, ...o });
  strip([[930, 306, 30], [872, 344, 32], [828, 412, 31], [790, 500, 29], [752, 600, 24], [716, 700, 17], [688, 780, 6]], 50);
  strip([[850, 440, 3], [806, 560, 13], [770, 680, 20], [736, 780, 20], [702, 862, 9]], 51, { dz: .09, bulge: .07, m: M.scarf });
  strip([[884, 420, 3], [874, 540, 12], [876, 660, 17], [886, 770, 17], [884, 866, 7]], 52, { dz: .09, bulge: .07, m: M.scarf });
  strip([[742, 384, 6], [712, 440, 17], [676, 520, 19], [648, 590, 14], [632, 640, 4]], 53, { dz: .32, m: M.scarf });
  strip([[925, 330, 20], [900, 385, 19], [886, 430, 12], [880, 474, 4]], 54, { dz: .30 });
  strip([[948, 340, 24], [936, 410, 24], [934, 480, 18], [936, 540, 9], [938, 580, 3]], 56, { dz: .40 });
  strip([[985, 350, 20], [975, 420, 18], [970, 470, 10], [968, 506, 3]], 57, { dz: .46 });
  strip([[936, 290, 34, 30], [950, 325, 50, 58], [974, 372, 62, 60], [992, 418, 66, 52], [1000, 462, 58, 40]], 55, { bulge: .3, folds: 4, fold: .14, dz: .52, nu: 70, nv: 60, tear: 1.15 });
  // łata rękawa schodząca na przedramię, dwa ostre końce
  ribbon(M.cape, LR(AR.TS(.92, 1.05), [[1000, 410, 30, 34], [1032, 470, 46, 44], [1050, 530, 50, 42], [1040, 590, 42, 30], [1018, 640, 14, 12]], .95), { bulge: .25, fold: .14, folds: 3.5, seed: 58, tear: 1.3, wave: wv(7, .6) });
  ribbon(M.cape, LR(AR.TS(.96, 1.05), [[1052, 470, 20], [1080, 535, 24], [1088, 580, 20], [1078, 618, 5]], .92), { bulge: .2, fold: .07, folds: 1.5, seed: 59, tear: .9, wave: wv(8, .6) });
  // --- dziury po kolcach: czarna szpara i postrzępiony kołnierz materiału wokół trzpienia
  [[846, 297, 27, 10, .15], [788, 343, 26, 13, .75], [743, 413, 25, 13, .55]].forEach(([x, y, a, b, rz], k) => { const e = Array.from({ length: 16 }, (_, n) => { const h = n / 16 * 6.28319, r = n % 2 ? 1 : 1.32; return [C(h) * a * r / K, S(h) * b * r / K]; });
    const z = bodyZ(x, y); poly(M.void, e, P(x, y, z + .16), { rz, th: .02, bev: 0, tear: -1, seed: k });
    // wypchnięta tkanina: poszarpany brzeg zachodzi na trzpień, niżej wtapia się w plecy
    const d = [[-.05, 1], [.62, .78], [.80, .60]][k], L = (t, w, dz) => { const X = x + d[0] * t, Y = y + d[1] * t; return [X, Y, w, w, dz]; };
    ribbon(M.cloak, R([L(-16, 34, .60), L(6, 40, .52), L(34, 38, .22), L(66, 26, .02), L(96, 8, -.12)], 0), { bulge: .10, fold: .10, folds: 3, seed: 100 + k, tear: 1.6, nu: 60, nv: 30 }); });

  // --- kołnierz/szal zawinięty wokół karku
  ribbon(M.scarf, R([[838, 282, 12], [872, 266, 17], [912, 268, 19], [950, 284, 18], [984, 308, 10]], .75, false), { bulge: .28, fold: .07, folds: 1.5, seed: 70, tear: .45, wave: wv(3, .1), nv: 24 });
  ribbon(M.scarf, R([[858, 298, 7], [898, 290, 12], [940, 300, 12], [978, 326, 5]], .98, false), { bulge: .15, fold: .05, folds: 1, seed: 71, tear: .6, nv: 20 });
  // --- głowa: zwieszona w prawo, owinięta ciemnym suknem, rozszerza się pod płaskie rondo
  const N = P0(918, 282), ND = shiftOf(918, 300), HT = (p) => { const o = turn(N, q.head)(p); o[0] += q.headDx + ND[0]; o[1] += q.headDy + ND[1]; o[2] += q.fall * .8; return o; }, HP = (x, y, z) => HT(P0(x, y, z));
  const hr = (x, y, l, r, z) => [...HP(x, y, z), l / K, r / K];
  ribbon(M.hat, [hr(912, 304, 70, 58, .30), hr(916, 284, 62, 57, .36), hr(928, 262, 52, 50, .42), hr(941, 238, 45, 46, .45), hr(953, 214, 42, 46, .45), hr(964, 192, 42, 46, .4)], { bulge: .55, fold: .12, folds: 4, seed: 72, tear: -1 });
  // rondo widziane prawie z kantu: ciemny spód, jaśniejszy wierzch, tępe zawinięte końce
  const br = (L, z, m, o = {}) => ribbon(m, L.map(([x, y, a, b]) => hr(x, y, a, b, z)), { bulge: .14, fold: .02, folds: 1, tear: -1, nv: 20, ...o });
  br([[898, 148, 4, 5], [912, 158, 12, 10], [940, 178, 19, 16], [972, 201, 20, 17], [998, 222, 14, 14], [1019, 241, 9, 8]], .95, M.hat, { seed: 73 });
  br([[899, 143, 5, 4], [922, 151, 8, 7], [952, 165, 10, 9], [984, 187, 10, 9], [1008, 212, 8, 8], [1023, 234, 6, 7]], 1.12, M.hatTop, { seed: 74 });
  bone(M.hat, [[...HP(903, 152, 1.3), 2.2 / K], [...HP(945, 172, 1.3), 2.2 / K], [...HP(985, 199, 1.3), 2.2 / K], [...HP(1015, 233, 1.3), 2.2 / K]], { seed: 75, tear: -1 });   // zawinięty brzeg ronda
  // --- drobne strzępy na sylwetce: barki, boki, dół (na ilustracji cały brzeg jest poszarpany)
  const edge = (T, side, ys, m, P_) => frays(T, ys.map((y, k) => { const [, c, l, r] = row(y); return [side < 0 ? c - l * .97 : c + r * .97, y, side < 0 ? 3.5 + .25 * S(y) : -.45 + .3 * S(y), 22 + 5 * (k % 3), 7 + k % 3]; }), .05, m, P_);
  edge(AL.TA, -1, [392, 430, 470, 512], M.cloak, P0); edge(AR.TS(1, .4), 1, [384, 420, 462, 505], M.cloak, P0);
  edge((p) => p, -1, [668, 706, 742, 778, 812, 842], M.cloak); edge((p) => p, 1, [640, 684, 728], M.cloak);
  // --- smuga ostrza (atak): pas między śladem czubka a śladem połowy kolca; bez ruchu schowana
  { const n = 7, dt = .27, pts = Array.from({ length: n }, (_, k) => { const t = i - k * dt, w = 1 - k / (n - 1); if (q.smear <= 0) return null; const s = held(mkP(t), pose(name, t)); return [s.x + C(s.a) * s.l * .90, s.y + S(s.a) * s.l * .90, 2.2, s.l * .07 * q.smear * w ** .8 + .01, s.l * .30 * q.smear * w ** 1.3 + .01]; });
    ribbon(M.smear, pts.map((p) => p ?? [.6, 4, -3, .001, .001]), { bulge: 0, fold: 0, folds: 0, seed: 110, tear: q.smear > 0 ? 1.25 : -1, nu: 60, nv: 14 }); }
  // --- krew z dziur po kolcach
  for (let k = 0; k < 28; k++) { const w = k % 4, h = (n) => { const x = S(k * 12.9898 + n * 78.233) * 43758.5453; return x - Math.floor(x); }, t0 = q.t >= 0 ? REL[w] - 1.2 : q.blood, s = (name === 'rest' ? -1 : i - t0 - h(5) * 2.2), sp = q.t >= 0 ? 1 : name === 'attack' ? .75 : 1.25; let c = [.6, 4, -3], r = .001, d = [0, .001];
    const from = name === 'attack' && w ? -1 : 1, life = name === 'hit' ? 5.5 : 9; if (s > 0 && s < life && from > 0) { const o = P0(...BASES[w]), k0 = { idle: 1, hit: .42 / 1, attack: .75, die: .85 }[name] ?? 1, u = s * k0, a = 1.57 + (h(1) - .5) * 1.9 + [.1, .5, .75, -.8][w], v = (.34 + .62 * h(2)) * sp, vx = C(a) * v, vy = S(a) * v, g = .15; const y = o[1] + vy * u - g * u * u / 2; c = [o[0] + vx * u, Math.max(.07, y), 3.0]; d = y > .07 ? [vx, vy - g * u] : [.12, 0]; r = (.035 + .065 * h(3) ** 2) * (1 - .5 * s / life); }
    const l = Math.hypot(...d) || 1, e = r * (y0(c) ? 2.2 : 2.6); bone(M.blood, [[c[0] - d[0] / l * e, c[1] - d[1] / l * e, c[2], r * .35], [c[0], c[1], c[2], r], [c[0] + d[0] / l * e * .6, c[1] + d[1] / l * e * .6, c[2], r * .8]], { seed: 120 + k, tear: 0, nu: 8, nv: 8 }); }
  return G;
}
const y0 = (c) => c[1] < .08;
