// Główny destylator v4 – postać z ilustracji autora (boss_splash_distiller). Wszystkie punkty w px ilustracji (1 px = 0,013 jednostki,
// środek x = 880, podłoga y = 938). build(taśma, klatka) składa figurę z POZY (ruch.js).
import { make, M, at } from './parts.js';
import { pose, tape, haul, worm, limb, STEP, TAPES, REST, POSE } from './ruch.js'; export { TAPES, REST, POSE, pose };
const TAU2 = 12.56637, K = .013, X = (x) => (x - 880) * K, Y = (y) => (938 - y) * K, S = Math.sin;
export function build(name, i) {
  const q = pose(name, i), LAG = tape(name)?.lag ?? 0, G = make(), { ribbon, bone, ball, poly } = G; G.tear = q.tear; G.q = q;
  // osiadanie: materia spada swobodnie o q.fall i układa się w stertę; części sztywne (dziób, dłonie, kołnierz) lecą w całości i przechylają się
  const D = q.fall, eat = q.eat, heap = (x, y, m) => { const c = y * .2 + (.8 * Math.exp(-((x - .3) ** 2) / 7) + .16 * S(x * 3.1 + y * 2.3)) * Math.min(1, y / 2); return m === M.beak || m === M.hose || m === M.collar || (m === M.dark && G.ctl.piv) ? c + ((m === M.hose ? .15 + .42 * Math.max(0, y - 8) : .22 + .05 * y) - c) * eat : c * (1 - .7 * eat); };
  const fall = (x, y, z, m) => { const yn = y - D, c = heap(x, y, m), e = .15 * Math.min(1, D), yy = .5 * (yn + c + Math.sqrt((yn - c) ** 2 + e)), k = Math.min(1, Math.max(0, (yy - yn) / Math.max(.6, y + .3))); return [x * (1 + .24 * k * Math.max(0, 1 - y / 14) * Math.max(0, 1 - Math.max(0, Math.abs(x) - 3) / 2.6)) + .22 * k * S(y * 2.7), yy, z + .3 * k * S(y * 4)]; };
  if (D > 0) G.ctl.post = (x, y, z, m, v) => { if (!v) return fall(x, y, z, m); const o = fall(v[0], v[1], z, m), a = v[2] * q.tumble, C = Math.cos(a), s = S(a), dx = x - v[0], dy = y - v[1]; return [o[0] + dx * C - dy * s + (v[3] || 0) * q.tumble, o[1] + dx * s + dy * C + q.hop, z + (v[4] || 0) * q.tumble]; };
  const rigid = (v, f) => { G.ctl.piv = v; f(); G.ctl.piv = null; }, OFF = [0, -50, 0];
  const past = (d) => LAG ? pose(name, i - LAG * d) : q;
  const rot = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1], C = Math.cos(a), s = S(a); return [c[0] + x * C - y * s, c[1] + x * s + y * C, ...p.slice(2)]; };
  // Dół PEŁZNIE: podstawa leży na posadzce (tail…front w jednostkach), przez nią idzie fala – przód wysuwa się i przywiera, środek się garbi, tył dociąga;
  // góra (kolba, głowa, ręce) jedzie za podstawą z opóźnieniem i nigdy się nie unosi.
  const clamp = (v) => Math.max(0, Math.min(1, v)), sm = (v) => { v = clamp(v); return v * v * (3 - 2 * v); }, wrap = (v) => v - Math.floor(v);
  const late = (x) => .45 * clamp((5.4 - x) / 10.8);                                                       // o ile faz spóźnia się to miejsce podstawy (przód 0)
  const crawl = (x) => { const f = sm((x + 5) / 10); return q.rear + (q.front - q.rear) * f + q.crawl * haul(q.cv - late(x)); };
  const hump = (x) => { const d = wrap(q.cv - .30 - late(x) + .5) - .5; return q.hump * Math.exp(-((d / .13) ** 2)) + q.heave * Math.exp(-(((x - .4) / 3.2) ** 2)); };
  const bend = (x, y) => { const up = clamp(y / 6), g = past(up), low = 1 - sm((y - .5) / 5.2);
    return [x + (g.dx + g.lean * Math.max(0, y / 11) ** 1.5) * (1 - low) + crawl(x) * low + g.sway * low * (1 - low) * 2 + q.burst * .3 * S(y * 1.9 + x) * (1 - low), y + g.lift * up + hump(x) * sm(y / 1.2) * (1 - sm((y - 1.8) / 2.6))]; };
  // w chodzie pełznie CAŁE ciało: worm (ruch.js) wygina każdy gotowy wierzchołek; dłonie sięgają posadzki (limb liczy kąty i wyciągnięcie ręki)
  const W = q.worm ? (x, y) => worm(q, x, y) : null; G.ctl.worm = W;
  const arm = (A, E, H, a, f, h, side, hold) => { const o = W && hold ? limb(W, A, E, H, [a, f, h], side, hold) : { a: [a, f, h], k: 1 }, [p, e, w] = o.a, ax = (c, d) => { const l = Math.hypot(d[0] - c[0], d[1] - c[1]); return [(d[0] - c[0]) / l, (d[1] - c[1]) / l]; };
    const turn = (c, to, b, u) => (r) => { let x = r[0] - c[0], y = r[1] - c[1]; if (u) { const s = (x * u[0] + y * u[1]) * (o.k - 1); x += s * u[0]; y += s * u[1]; } const C = Math.cos(b), s = S(b); return [to[0] + x * C - y * s, to[1] + x * s + y * C, ...r.slice(2)]; };
    const j1 = turn(A, A, p, ax(A, E)), j2 = turn(E, j1(E), p + e, ax(E, H)); return [j1, j2, turn(H, j2(H), p + e + w, null)]; };
  // szata dochodzi do posadzki i rozkłada się po niej szerzej (elipsa widziana lekko z góry)
  const skirt = (x, y) => { const f = clamp((3 - y) / 3) ** 2, X1 = x * (1 + .30 * f); return bend(X1, y * (1 - .1 * f) - .26 * f * Math.max(0, 1 - (X1 / 6) ** 2) + .06 * f); };
  let raw = false;   // szata: płaty budowane prosto, a wygina się każdy wierzchołek (szeroki dół nie przekręca się na ukos)
  const P = (x, y, z = 0) => [...(raw ? [X(x), Y(y)] : bend(X(x), Y(y))), z], robe = (on) => { raw = on; G.ctl.bend = on ? skirt : null; };
  const R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...P(x, y, z + dz), l * K, w * K]);
  const B = (z, ...r) => r.map(([x, y, w, dz = 0]) => [...P(x, y, z + dz), w * K]);
  const wv = (k, a = 1) => (u, v) => { const s = S(u * 5 - q.ph + k) * q.amp * a * u * u * 2 + q.burst * u * .4 * S(k * 2.4 + v); return [s, s * .2, .05 * S(u * 7 + k - q.ph)]; };
  let sd = 0; const cl = (m, pts, o = {}) => ribbon(m, pts, { bulge: .3, fold: .1, folds: 2, seed: ++sd, tear: .8, wave: wv(sd), ...o });
  // --- kudły na krawędziach: wąskie klapy z nasadą schowaną pod materią, na zewnątrz wystają same postrzępione końce, zwieszone w dół
  const rags = (T, z, m, L) => L.forEach(([x, y, a, len, w], k) => { const p = P(x, y, z + (k % 4) * .012), Q = [], dir = Math.cos(a) < 0 ? 1 : -1, l = len * (1 + .35 * ((k * .618) % 1)), aa = a + .35 * dir * S(k * 2.7) ; let c = [p[0], p[1]], A = aa; for (let j = 0; j <= 6; j++) { const e = j / 6, W = w * K * (1 - e ** 1.5) * (1 + .15 * S(k + j * 2)); Q.push(T([c[0], c[1], p[2], Math.max(.012, W), Math.max(.012, W * .8)])); A += dir * (.13 + .05 * (k % 3)) + .06 * S(q.ph + k) * q.amp * 6; c = [c[0] + Math.cos(A) * l * K / 6, c[1] + S(A) * l * K / 6]; }
    ribbon(k % 3 === 1 ? M.back : m, Q, { bulge: .12, fold: .04, folds: 1, seed: 100 + ++sd, tear: .55, nu: 44, nv: 16 }); }), id = (p) => p;
  /** rząd kudłów wzdłuż łamanej: n sztuk, kąt a0→a1 */
  const row = (pts, n, a0, a1, len, w) => Array.from({ length: n }, (_, k) => { const u = (k + .5) / n, c = at(pts, u); return [c[0], c[1], a0 + (a1 - a0) * u, len, w]; });
  // ================= tył szaty =================
  robe(true); cl(M.back, R(-2.2, [880, 230, 50], [872, 340, 190], [872, 520, 225], [870, 720, 270], [878, 860, 318], [880, 952, 352]), { bulge: .2, folds: 9, fold: .14, tear: .42, nu: 120, nv: 90 }); robe(false);
  const hang = (T, L) => { const c = L[0], n = T(c); return L.map((p) => [p[0] + n[0] - c[0], p[1] + n[1] - c[1], ...p.slice(2)]); };   // nasada jedzie z ręką, reszta zwisa pionowo
  // ================= lewa ręka (uniesiona) =================
  const SL = P(690, 330), EL = P(585, 400), WL = P(503, 292), [t1, t2, t3] = arm(SL, EL, WL, q.armL, q.foreL, q.wristL, 1, q.holdL);
  // zwisający, podarty rękaw
  [[M.back, -.9, [560, 385, 26], [548, 450, 26], [540, 520, 20], [534, 590, 4]], [M.back, -.8, [610, 400, 30], [606, 480, 28], [612, 560, 14], [606, 610, 3]], [M.cloth, -.7, [580, 385, 38], [574, 470, 40], [575, 570, 27], [570, 676, 4]], [M.cloth, -.55, [556, 395, 13], [545, 455, 14], [540, 510, 10], [545, 552, 2]], [M.cape, -.5, [604, 400, 14], [598, 470, 14], [592, 545, 10], [586, 610, 2]]]
    .forEach(([m, z, ...r]) => cl(m, hang(t2, R(z, ...r)), { bulge: .22, tear: 1.05, wave: wv(sd, 1.6) }));
  // `grip`: palce lewej dłoni zaciśnięte na wężu (od góry, czubkami na wierzchu), zmieszane z otwartą dłonią; 4. liczba = wysunięcie do widza
  const grip = (F, H) => F.map((f, k) => f.map((p, j) => [0, 1, 2, 3].map((i) => (p[i] || 0) + (H[k][j][i] - (p[i] || 0)) * q.grip)));
  const hand = (T, C, pal, F, side, tight = 0) => { if (W) { const c = T(pal[0][0] < 0 ? WL : WR), o = W(c[0], c[1]); G.ctl.worm = (x, y) => [x + o[0] - c[0], y + o[1] - c[1]]; }   // dłoń jest sztywna: fala tylko ją niesie
    cl(M.hand, pal.map(T), { bulge: .22, fold: .05, folds: 2, tear: -1, nu: 40, nv: 20 });
    F.forEach((f, k) => { const c0 = P(f[0][0], f[0][1]); bone(M.hand, f.map(([x, y, r, dz = 0], j) => T(rot(c0, side * q.curl * (1 - .85 * tight) * j * .5)([...P(x, y, C + .16 * (k % 2) + .05 * k + dz), r * K]))), { knuckle: .30, seed: 60 + ++sd, tear: -1 });
      const n = f.length, e = f[n - 1], d = f[n - 2], l = Math.hypot(e[0] - d[0], e[1] - d[1]), ux = (e[0] - d[0]) / l, uy = (e[1] - d[1]) / l, cu = rot(c0, side * q.curl * (1 - .85 * tight) * (n - 1) * .5), ez = e[3] || 0, tw = side * .5;   // pazur
      bone(M.claw, [[0, 5.5], [8 - 3 * tight, 4.4], [15 - 7 * tight, .8]].map(([t, r]) => { const bx = e[0] + ux * t - uy * tw * t * t * .045, by = e[1] + uy * t + ux * tw * t * t * .045; return T(cu([...P(bx, by, C + .2 + .16 * (k % 2) + .05 * k + ez), r * K])); }), { seed: 80 + sd, tear: -1, nu: 14 }); }); G.ctl.worm = W; };
  rigid([...t3(P(500, 280)).slice(0, 2), .9], () => hand(t3, .1, R(.1, [512, 304, 14], [500, 284, 17], [488, 262, 22], [476, 240, 23], [470, 226, 18]),
    grip([[[460, 236, 9], [448, 212, 8], [447, 190, 7.5], [455, 172, 6]], [[468, 226, 10], [464, 196, 9], [474, 172, 8], [494, 157, 6]], [[484, 226, 9.5], [488, 204, 8.5], [504, 192, 7.5], [520, 189, 6]], [[494, 262, 11], [518, 254, 9.5], [536, 240, 8.5], [543, 221, 6]]],
      [[[452, 232, 9, .1], [444, 205, 10, .5], [449, 218, 10, .8], [453, 244, 8, .8]], [[472, 226, 9, .1], [467, 195, 10.5, .5], [472, 211, 10.5, .8], [475, 243, 8.5, .8]], [[492, 228, 9, .1], [491, 197, 10.5, .5], [495, 212, 10.5, .8], [497, 244, 8.5, .8]], [[494, 268, 11, .1], [518, 262, 10, .5], [516, 248, 9.5, .8], [500, 255, 8, 1.0]]]), -1, q.grip));
  cl(M.cloth, R(-.1, [622, 432, 6], [606, 416, 27], [585, 396, 36], [556, 360, 33], [530, 325, 26], [514, 303, 20], [505, 290, 8]).map(t2), { bulge: .42, fold: .19, folds: 3.6, tear: .5, wave: undefined });
  rags(t2, -.16, M.cloth, [...row([[588, 410], [556, 378], [528, 340], [510, 308]], 7, 3.7, 3.3, 30, 13), ...row([[604, 384], [576, 344], [546, 306]], 5, -.5, -.2, 24, 11)]);
  cl(M.cape, R(.1, [590, 396, 5], [566, 366, 14], [538, 330, 13], [516, 300, 5]).map(t2), { bulge: .2, tear: .4, wave: undefined });
  cl(M.cloth, R(-.2, [720, 330, 40], [670, 352, 46], [625, 376, 42], [580, 402, 34]).map(t1), { bulge: .5, tear: .4, wave: undefined });
  // ================= prawa ręka (opuszczona) =================
  const SR = P(1050, 380), ER = P(1135, 510), WR = P(1232, 592), [r1, r2, r3] = arm(SR, ER, WR, q.armR, q.foreR, q.wristR, 1, q.holdR);
  [[M.back, -.9, [1120, 540, 34], [1140, 640, 32], [1152, 730, 20], [1160, 800, 3]], [M.cloth, -.8, [1160, 560, 24], [1178, 630, 22], [1172, 700, 13], [1182, 752, 2]], [M.back, -.7, [1195, 588, 14], [1204, 630, 13], [1200, 668, 8], [1206, 694, 2]]]
    .forEach(([m, z, ...r]) => cl(m, hang(r2, R(z, ...r)), { bulge: .2, tear: 1.05, wave: wv(sd, 1.6) }));
  rigid([...r3(P(1240, 590)).slice(0, 2), -.5], () => hand(r3, .15, R(.1, [1218, 580, 14], [1238, 594, 17], [1262, 602, 21], [1284, 606, 17]),
    [[[1248, 612, 11], [1230, 628, 9.5], [1221, 648, 8.5], [1226, 664, 6]], [[1264, 616, 10], [1276, 640, 9], [1272, 662, 8], [1258, 680, 6]], [[1280, 610, 10], [1298, 632, 9], [1306, 656, 8], [1300, 678, 6]], [[1286, 600, 9], [1308, 608, 8], [1320, 626, 7], [1322, 644, 5]]], -1));
  cl(M.cloth, R(-.05, [1105, 470, 40], [1135, 510, 38], [1175, 548, 32], [1212, 576, 25], [1232, 588, 17], [1242, 594, 6]).map(r2), { bulge: .42, fold: .19, folds: 3.4, tear: .6, wave: undefined });
  rags(r2, -.14, M.cloth, [...row([[1130, 490], [1170, 526], [1214, 562]], 6, .05, .1, 26, 12), ...row([[1130, 540], [1170, 570], [1215, 592]], 5, -1.6, -1.4, 34, 12)]);
  cl(M.cape, R(.25, [1098, 452, 4], [1128, 490, 14], [1164, 526, 13], [1206, 560, 5]).map(r2), { bulge: .16, fold: .08, tear: .7, wave: undefined }); cl(M.cloth, R(.2, [1088, 486, 4], [1112, 520, 13], [1146, 556, 11], [1186, 582, 3]).map(r2), { bulge: .12, tear: .9, wave: undefined });
  cl(M.cloth, R(-.15, [1030, 320, 40], [1066, 390, 48], [1100, 450, 46], [1138, 512, 38]).map(r1), { bulge: .5, tear: .4, wave: undefined });
  // ================= poły szaty: na przemian głębokie i jaśniejsze fałdy =================
  robe(true);
  [[M.back, -1.4, [654, 370, 52], [640, 560, 44], [606, 740, 46], [556, 950, 46]], [M.back, -1.4, [1082, 440, 34], [1112, 600, 40], [1136, 760, 46], [1198, 952, 48]],
   [M.cloth, -1.0, [720, 370, 34], [676, 560, 48], [644, 740, 42], [606, 948, 54]], [M.cloth, -1.0, [1068, 420, 34], [1090, 600, 44], [1106, 760, 40], [1146, 950, 54]],
   [M.back, -.7, [860, 640, 60], [850, 780, 62], [846, 935, 66]], [M.back, -.7, [965, 660, 60], [975, 790, 60], [988, 935, 62]],
   [M.cloth, -.5, [905, 690, 20], [914, 800, 38], [912, 936, 48]], [M.cape, -.4, [866, 672, 5], [862, 740, 13], [870, 830, 12], [862, 930, 24]], [M.cape, -.4, [952, 700, 4], [946, 780, 12], [958, 850, 10], [966, 930, 18]],
   [M.cloth, -.2, [806, 440, 30], [772, 600, 46], [752, 780, 40], [730, 935, 56]], [M.cloth, -.05, [842, 316, 14], [782, 400, 30], [722, 520, 32], [690, 680, 26], [672, 830, 30], [652, 930, 26]], [M.cape, .06, [836, 322, 6], [770, 404, 17], [716, 516, 14], [694, 640, 16], [686, 780, 9], [668, 900, 4]],
   [M.cape, .05, [782, 590, 6], [762, 690, 20], [750, 800, 25], [738, 928, 18]], [M.cloth, -.1, [1052, 500, 30], [1040, 640, 40], [1054, 790, 34], [1062, 935, 50]], [M.cape, .05, [1066, 600, 5], [1058, 700, 14], [1070, 800, 12], [1088, 920, 17]]]
    .forEach(([m, z, ...r]) => cl(m, R(z, ...r), { bulge: m === M.cape ? .06 : .12, fold: .2, folds: 3.4, tear: .45, wave: wv(sd, .25) }));
  // odstające łachmany na bokach dołu
  rags(id, -1.6, M.cloth, [...row([[664, 440], [642, 560], [622, 680], [608, 760]], 9, 4.3, 4.1, 62, 21), ...row([[1106, 520], [1118, 600], [1132, 690], [1146, 760]], 8, -1.15, -.95, 54, 20)]);
  cl(M.cloth, R(-1.7, [628, 720, 16], [612, 800, 26], [596, 880, 30], [580, 940, 10]), { bulge: .15, tear: .4, wave: undefined }); robe(false);
  // --- kolba w brzuchu: sama bryła; ciecz, lustro, strugę i odbłyski w środku maluje paint.py w układzie szkła (x, y, −1…1)
  const FC = P(922, 497, .35), TF = (p) => { const o = rot(FC, q.fr)(p); o[0] += q.fx; o[1] += q.fy; return o; }, fc = TF(FC);
  ball(M.dark, D > 1.5 ? OFF : [fc[0], fc[1], .15], [146 * K, 190 * K, .5]); ball(M.glass, q.brk ? OFF : fc, [136 * K, 180 * K, .3]);
  // --- brzegi rozchylonej szaty obejmują szkło, z lewej u dołu zachodzą na nie
  const ed = { bulge: .16, fold: .17, folds: 3, tear: 1.05, wave: undefined };
  rags(id, .68, M.back, [...row([[784, 400], [780, 470], [788, 530]], 4, -1.2, -.9, 34, 13), ...row([[1064, 420], [1066, 500], [1056, 590]], 5, 4.3, 4.0, 34, 13)]);
  cl(M.cloth, R(.72, [990, 304, 6], [1040, 350, 22], [1078, 440, 25], [1082, 550, 28], [1048, 640, 32], [985, 692, 22], [930, 704, 6]), ed);
  cl(M.cloth, R(.72, [842, 316, 8], [794, 372, 22], [764, 460, 26], [764, 550, 32], [806, 624, 38], [880, 684, 30], [960, 706, 10]), ed);
  cl(M.cape, R(.95, [826, 334, 5], [792, 384, 11], [774, 450, 9], [768, 520, 12], [784, 580, 9], [812, 620, 4]), ed); cl(M.cape, R(.95, [826, 636, 4], [872, 668, 12], [930, 690, 11], [990, 686, 5]), ed);
  cl(M.cloth, R(1.05, [752, 500, 7], [786, 540, 26], [830, 576, 28], [872, 606, 18], [896, 642, 5]), { ...ed, tear: 1 }); cl(M.cape, R(1.3, [776, 524, 3], [808, 548, 10], [846, 574, 10], [874, 598, 3]), ed);
  // ================= narzutka na barkach =================
  cl(M.cloth, R(.35, [812, 240, 20, 30], [750, 262, 36], [686, 294, 40], [630, 328, 32], [594, 352, 8]), { bulge: .45, fold: .13, folds: 3, tear: .7 });
  cl(M.cape, R(.75, [838, 286, 8], [780, 288, 24], [716, 306, 24], [654, 322, 13], [616, 338, 3]), { bulge: .22, fold: .14, folds: 2.8, tear: .8 });
  cl(M.cloth, R(.62, [842, 312, 10], [785, 332, 20], [725, 350, 21], [676, 374, 14], [646, 404, 3]), { bulge: .2, fold: .12, tear: 1 });
  cl(M.cloth, R(.35, [930, 236, 14], [990, 274, 36], [1034, 334, 38], [1066, 400, 32], [1092, 466, 8]), { bulge: .45, fold: .13, folds: 3, tear: .7 });
  cl(M.cape, R(.75, [948, 266, 6], [985, 290, 19], [1018, 334, 15], [1044, 394, 4]), { bulge: .2, fold: .1, tear: .85 });
  rags(id, .22, M.cloth, [...row([[790, 236], [720, 262], [660, 296], [608, 334]], 8, 3.5, 3.3, 34, 15), ...row([[978, 256], [1026, 300], [1058, 356], [1090, 440]], 8, -.25, -.4, 32, 15), ...row([[610, 350], [660, 360], [720, 362]], 5, -2.0, -1.7, 38, 15)]);
  // ================= głowa: wysoki kudłaty kaptur, pod nim dziób-wylewka =================
  const HC = P(870, 250), nd = rot(HC, q.nod), hd = (r) => r.map(nd);
  cl(M.cloth, hd(R(.55, [853, 33, 10, 14], [851, 44, 32, 36], [848, 66, 52, 46], [847, 104, 64, 60], [847, 150, 78, 76], [850, 200, 100, 94], [854, 240, 136, 118], [860, 288, 130, 112])), { bulge: .62, fold: .12, folds: 4, tear: .3, nu: 110, nv: 60, wave: undefined });
  cl(M.void, hd(R(1.2, [890, 110, 18, 14], [887, 144, 28, 20], [890, 190, 36, 28], [892, 240, 50, 42], [890, 286, 58, 44])), { bulge: .04, fold: 0, tear: .4, wave: undefined });
  // kaptur z nachodzących na siebie, podartych warstw; fałdy biegną od czubka na barki; brzeg otworu
  [[M.cloth, 1.02, [820, 150, 34, 30], [806, 205, 42, 34], [782, 256, 40, 34], [758, 292, 20]], [M.cloth, 1.10, [838, 88, 36, 28], [828, 140, 40, 26], [820, 186, 36, 26], [812, 226, 18]], [M.cloth, 1.18, [848, 36, 14, 16], [842, 66, 38, 34], [838, 104, 38, 28], [834, 142, 18]],
   [M.cape, 1.24, [826, 58, 3], [806, 98, 9], [798, 128, 3]], [M.cape, 1.2, [800, 140, 3], [788, 178, 10], [772, 214, 9], [752, 244, 3]], [M.cape, 1.34, [862, 150, 2], [852, 186, 7], [848, 222, 8], [836, 262, 7], [820, 292, 2]], [M.cloth, 1.2, [908, 126, 5], [922, 172, 11], [940, 214, 14], [966, 258, 12], [990, 296, 3]]]
    .forEach(([m, z, ...r]) => cl(m, hd(R(z, ...r)), { bulge: .12, fold: .08, folds: 2, tear: .95, nu: 70, nv: 30, wave: undefined }));
  rags(nd, .42, M.cloth, [...row([[822, 48], [802, 80], [790, 118], [780, 160], [762, 204], [734, 236]], 10, 3.5, 3.6, 26, 13), ...row([[874, 46], [896, 74], [906, 104]], 3, -.3, -.4, 20, 11), ...row([[918, 160], [934, 200], [962, 240]], 5, -.4, -.4, 24, 12)]);
  // dziób
  const bp = nd(P(890, 118)); G.ctl.piv = [bp[0], bp[1], -.5, 1.1, 1.2];
  const bk = (z, ...r) => hd(B(z, ...r)); bone(M.beak, bk(1.35, [852, 122, 9], [858, 106, 17], [878, 96, 20], [904, 93, 17], [926, 97, 12], [939, 106, 8], [944, 116, 3]), { seed: 91, tear: -1 });
  cl(M.void, hd(R(1.62, [866, 112, 10, 8], [874, 122, 17, 18], [878, 134, 15, 15], [880, 144, 7])), { bulge: .02, fold: 0, tear: -1, wave: undefined }); bone(M.beak, bk(1.6, [851, 116, 4], [856, 132, 6], [866, 145, 6.5], [880, 150, 7], [893, 144, 6], [900, 130, 5], [902, 116, 3]), { seed: 92, tear: -1 });
  // --- kołnierz kolby, struga z dzioba, wąż od głowy do kołnierza
  const cb = (x, y, z) => TF(P(x, y, z)), cp = cb(890, 305, 1); G.ctl.piv = [cp[0], cp[1], .22, -.6, 1.2]; ball(M.dark, cb(890, 312, .95), [64 * K, 15 * K, .5]); bone(M.beak, [[...cb(872, 329, .95), 7 * K], [...cb(908, 329, .95), 7 * K]], { seed: 93, tear: -1 }); ball(M.collar, cb(888, 294, 1.05), [64 * K, 13 * K, .6]); ball(M.dark, cb(886, 288, 1.5), [30 * K, 5 * K, .3]);
  G.ctl.piv = null;
  const f0 = nd(P(876, 146, 1.75)), f1 = cb(884, 290, 1.9), st = Math.max(.001, q.flow), dry = q.flow < .03; bone(M.stream, [0, .2, .45, .7, .9, 1].map((u, j) => [f0[0] + (f1[0] - f0[0]) * u + .02 * S(u * 9 - q.ph * 2), dry ? -50 : f0[1] + (f1[1] - f0[1]) * u, 1.8, [8, 6.5, 5.5, 6, 8.5, 11][j] * K * st]), { seed: 94, tear: -1 });
  const hz = [[905, 134], [922, 168], [955, 183], [1000, 184], [1036, 202], [1054, 240], [1046, 276], [1016, 302], [976, 312], [940, 308]].map(([x, y], j) => { const u = j / 9, p = j < 2 ? nd(P(x, y)) : cb(x, y); return [p[0] + q.hose * S(u * 3.14) * .5, p[1] + q.hose * S(u * 6.28) * .25, 1.15 + .25 * S(u * 3.1), (8.5 + (q.pulse >= 0 ? 6 * Math.exp(-((u - q.pulse) ** 2) * 90) : 0)) * K]; });
  bone(M.hose, hz, { seed: 95, tear: -1, nu: 180 });
  // ================= to, co z niego uchodzi (układ własny części; ukryte leżą pod kadrem) =================
  const POST = G.ctl.post; G.ctl.post = null;
  // para: kłęby z nieszczelnego węża i spod kołnierza, rosną, rzedną i spóźniają się za ruchem
  const cr0 = at(hz, .42), cr1 = cb(960, 306, 1);
  for (let k = 0; k < 10; k++) { const u = (((q.vap + k / 10) % 1) + 1) % 1, o = k % 2 ? cr1 : cr0, w = Math.max(0, q.steam - 1.05) * (k % 2 ? .8 : 1), r = (.08 + .34 * u ** .7) * w * Math.min(1, u * 9), dn = fall(o[0], o[1], 0, 0);
    G.blob(M.steam, r < .02 ? OFF : [(D > 0 ? dn[0] : o[0]) + (k % 2 ? .75 : .22) * u + .16 * S(u * 7 + k * 1.9) * u - q.wind * u * u, (D > 0 ? dn[1] : o[1]) + (k % 2 ? 1.0 : 1.35) * u * q.jetv, 1.9 + k * .02], [r * 1.12, r, .2], { seed: u, nom: .6 }); }
  [[cr0, 1.75, .13], [cr1, 1.3, .10], [at(hz, .62), 1.2, .09]].forEach(([o, H, w], k) => { const d = D > 0 ? fall(o[0], o[1], 0, 0) : o; bone(M.steam, Array.from({ length: 24 }, (_, j) => { const e = j / 23; return [d[0] + .10 * k + (.06 + .30 * e) * S(e * 7.5 - q.vap * TAU2 + k * 2.1) * Math.min(1, e * 4) - q.wind * e * e, d[1] + H * e * (.75 + .25 * q.steam), 1.9 + .02 * k, w * (.35 + 1.1 * e) * Math.min(1, (1 - e) * 3, e * 8 + .4) * Math.min(1.7, q.steam) * Math.max(0, .42 + .75 * S(e * 8.5 - q.vap * TAU2 * 1.5 + k * 1.7))]; }), { seed: -1, tear: 0, nu: 130 }); });
  // chlust: struga wyrzucona z dzioba łukiem w przód; głowa `jet`, ogon `jetT`
  const J = [f0[0] + .1, f0[1]], E = [q.jx, .35], jp = (s) => [J[0] + (E[0] - J[0]) * s, J[1] + 1.0 * s - (J[1] + 1.0 - E[1]) * s * s], on = q.jet > q.jetT + .02;
  bone(M.stream, Array.from({ length: 15 }, (_, j) => { const w = j / 14, s = q.jetT + (q.jet - q.jetT) * w, p = jp(s), e = Math.min(1, w * 6 + .2, (1 - w) * 5 + .3), l = S(j * 2.4 - q.ph * 5) * .5 + S(j * 1.3 + q.ph * 3) * .5; return on ? [p[0] + .09 * s * S(j * 1.7 + q.ph * 4), p[1] + .10 * s * l, 2.4, (.10 + .07 * s) * (1 + .75 * l) * e] : [j * .01, -50, 0, .012]; }), { seed: 96, tear: 0, nu: 150 });
  bone(M.stream, Array.from({ length: 9 }, (_, j) => { const w = j / 8, s = q.jetT + (q.jet - q.jetT) * (.12 + .8 * w), p = jp(s); return on ? [p[0] + .1, p[1] + .10 + .55 * w * S(w * 3 + 1), 2.35, (.025 + .085 * S(j * 1.9 + q.ph * 2) ** 2) * Math.min(1, w * 4 + .1, (1 - w) * 4 + .1)] : [j * .01, -50, 0, .012]; }), { seed: 97, tear: 0, nu: 90 });
  for (let k = 0; k < 34; k++) { const d = q.drops[k]; G.blob(k < 17 ? M.stream : M.brew, d && d[2] > .02 ? [d[0], d[1], 2.5] : OFF, d ? [d[2] * (d[3] || 1), d[2] * (d[4] || 1), .1] : [.1, .1, .1], { seed: 0, nom: .3 }); }
  // wylany wywar: strugi z brzucha i kałuża
  [[-.55, .9], [.05, 1.15], [.62, .75]].forEach(([x, w], j) => { const t = fall(fc[0] + x, fc[1] - 1.5 + j * .2, 0, 0), r = .30 * w * q.pour; bone(M.brew, Array.from({ length: 13 }, (_, i) => { const e = i / 12; return r > .02 ? [t[0] + x * .8 * e * e + .13 * S(e * 6.5 - q.ph * 4 + j * 2.2), t[1] + (.12 - t[1]) * e * q.pourL, 2.2, r * (.42 + .35 * e + .38 * S(e * 11 - q.ph * 5 + j * 1.7) * (1 - .5 * e) + .8 * Math.max(0, e - .84) * 6)] : [i * .01, -50, 0, .012]; }), { nu: 90, seed: 98 + j, tear: 0 }); });
  G.pool(M.pool, q.pud > .05 ? [fc[0] * .5 + .2, -.02, 2.1] : OFF, q.pud, .085 * q.pud + .05, 1); G.pool(M.stream, q.pudR > .05 ? [q.jx - .1, .16, 2.3] : OFF, q.pudR, .16 * q.pudR + .03, 4);
  // odłamki kolby
  for (let k = 0; k < 16; k++) { const d = q.shard[k], z = .22 + .2 * ((k * .618) % 1), h = (j) => z * (.7 + .5 * ((k * .37 + j * .29) % 1)); poly(M.shard, [[-h(0), -h(1) * .5], [h(2), -h(3) * .7], [h(4) * .6, h(5) * .8], [-h(6) * .4, h(7)]], d ? [d[0], d[1], 2.6] : OFF, { rz: d ? d[2] : 0, th: .04, bev: 0, seed: k }); }
  // ================= podstawa: rozlana po posadzce masa fałd (na końcu listy, żeby numery części góry – i jej farba – zostały jak były) =================
  G.ctl.post = D > 0 ? POST : null; G.ctl.bend = bend; const lay = (m, seed, pts, o = {}) => ribbon(m, pts.map(([x, y, w, z]) => [x, y, z, w, w]), { bulge: .3, fold: .08, folds: 2, tear: .14, seed, ...o });
  lay(M.back, 201, [[-6.0, .16, .06, -1.9], [-5.2, .34, .34, -1.9], [-3, .5, .62, -1.9], [.3, .5, .78, -1.9], [3.6, .5, .62, -1.9], [5.6, .34, .34, -1.9], [6.5, .16, .06, -1.9]], { bulge: .5, folds: 5, nu: 150 });
  // jęzory materii spływają z szaty i wykładają się na posadzkę
  const N = 13; for (let k = 0; k < N; k++) { const e = k / (N - 1) * 2 - 1 + .05 * S(k * 2.7), c = 1 - e * e, r = 1 + .10 * S(k * 4.1), o = k % 2, z = (o ? .16 : .34) - .9 * e * e, ye = .16 - .30 * c, sg = e < 0 ? -1 : 1;
    lay(k % 3 === 1 ? M.back : M.cloth, 210 + k, [[2.9 * e + .3, 3.3 + .5 * S(k * 1.9), .14, -1.5], [3.45 * e + .3, 2.05 + .35 * S(k * 2.9), .34, z - .30], [4.4 * e + .3, .98 + .1 * c + .16 * S(k * 3.7), .42 + .10 * S(k * 5.3), z + .1], [(5.3 * e) * r + .3, .42 - .12 * c, .44, z + .15], [(5.75 * e) * r + .3 + sg * .1 * e * e, ye + .10, .30, z + .15], [(5.95 * e) * r + .3 + sg * .25 * e * e, ye - .04, .07, z + .1]], { bulge: .34, fold: .14, folds: 2.4, tear: .22 });
    if (k % 2 === 0) lay(M.cape, 230 + k, [[3.4 * e + .3, 1.9 + .4 * S(k * 2.1), .03, z + .10], [4.1 * e + .36, 1.2, .13, z + .46], [5.0 * e * r + .36, .56 - .1 * c, .16, z + .52], [5.55 * e * r + .36, .20 - .22 * c, .05, z + .48]], { bulge: .14, tear: .5 }); }
  // wałki zebranej materii na samym brzegu: przylegają do posadzki
  for (let k = 0; k < 9; k++) { const x = -4.9 + k * 1.28, c = Math.max(0, 1 - ((x - .3) / 6.2) ** 2), y = .10 - .34 * c, w = .85 + .25 * S(k * 2.3); lay(k % 2 ? M.back : M.cloth, 250 + k, [[x - w, y + .02, .05, .5 - .8 * (1 - c)], [x - w * .5, y + .05, .19, .55 - .8 * (1 - c)], [x + w * .3, y + .03, .21, .55 - .8 * (1 - c)], [x + w, y + .03, .05, .5 - .8 * (1 - c)]], { bulge: .22, tear: .12 }); }
  // mokry ślad: łaty śluzu przyklejone do posadzki, zostają w tyle i wysychają
  G.ctl.bend = null; G.ctl.post = null; G.ctl.worm = null; for (let k = 0; k < 5; k++) { const u = wrap(q.slu + k / 5), r = q.slime * Math.min(1, (1 - u) * 1.5) * (.62 + .2 * S(k * 2.2)); G.pool(M.pool, r > .05 ? [-4.3 - STEP * u, -.02 - .10 * (k % 2), -2.4] : OFF, r, .13 * r + .02, k); }
  // ================= wąż do ust w lewej dłoni: z dzioba przez pięść i luzem w szatę (ostatnia część, żeby numery reszty zostały) =================
  const wl = t3(WL), go = W ? W(wl[0], wl[1]) : wl, hp = (x, y) => { const p = t3(P(x, y)); return [p[0] + go[0] - wl[0], p[1] + go[1] - wl[1]]; }, wp = (x, y) => { const p = P(x, y); return W ? W(p[0], p[1]) : p.slice(0, 2); };
  const m0 = nd(P(868, 130)), mo = W ? W(m0[0], m0[1]) : m0.slice(0, 2), loose = 1 - q.grip, drop = (p, k) => [p[0] + (mo[0] - 1.2 - p[0]) * loose * .6, p[1] + (mo[1] - 3.4 - k - p[1]) * loose];   // puszczony wąż zwisa z dzioba
  const a0 = drop(hp(530, 234), 0), a1 = drop(hp(484, 226), .4), a2 = drop(hp(438, 232), .8), e0 = wp(660, 490), e1 = wp(604, 480), sag = .62 + .55 * q.hose * .5 + .25 * (1 - Math.min(1, (a0[0] - mo[0]) / -4.4)), sw = .22 * S(q.ph - 1.2) + .3 * q.hose;
  const mid = (u, d) => [mo[0] + (a0[0] - mo[0]) * u, mo[1] + (a0[1] - mo[1]) * u - sag * d];
  const tube = [[...mo, 1.95], [mo[0] - .30, mo[1] - .30, 2.0], [...mid(.28, .95), 1.75], [...mid(.52, 1.12), 1.55], [...mid(.78, .62), 1.2], [...a0, .72], [...a1, .62], [...a2, .45], [a2[0] - .42, a2[1] - .55, -.1], [a2[0] - .42 + sw * .5, a2[1] - 1.5, -.7], [(a2[0] + e1[0]) / 2 - .2 + sw, (a2[1] - 1.5 + e1[1]) / 2 - .75, -1.2], [e1[0], e1[1] - .2, -1.5], [...e0, -1.75]];
  G.ctl.bend = null; G.ctl.worm = null; G.ctl.piv = null; G.ctl.post = POST;
  bone(M.hose, tube.map((p, j) => [...p, (9 + 1.2 * S(j * 2.2 + q.ph * 2) * (q.pulse >= 0 ? 1 : .3)) * K]), { seed: 300, tear: -1, nu: 260 });
  return G;
}
/** oprawa kolby przy pasku życia (kula r = 75 px w środku) i ssawka węża – z tych samych klocków; środek (0, 7) */
export function gadget(name) {
  const G = make(), { ribbon, bone, ball } = G, Y0 = 7, q = POSE.a; G.tear = 1; G.q = q; let k = 0;
  if (name === 'mount') { const rim = (a0, a1, r, w, m, z) => ribbon(m, Array.from({ length: 6 }, (_, i) => { const a = a0 + (a1 - a0) * i / 5, e = Math.min(1, (i + .3) / 1.6, (5.3 - i) / 1.6); return [Math.cos(a) * r, Y0 + S(a) * r, z, w * e, w * e]; }), { bulge: .16, fold: .16, folds: 3, seed: ++k, tear: .75 });
    for (let j = 0; j < 9; j++) { const a = 2.0 + j * .56, p = [Math.cos(a) * 2.3, Y0 + S(a) * 2.3], d = a - .55; ribbon(j % 3 ? M.cloth : M.back, [[...p, .1, .42, .38], [p[0] + Math.cos(d) * .6, p[1] + S(d) * .6, .1, .3, .28], [p[0] + Math.cos(d - .3) * 1.1, p[1] + S(d - .3) * 1.1, .1, .05, .05]], { bulge: .12, seed: 20 + j, tear: .9 }); }
    rim(1.95, 4.75, 2.5, .46, M.cloth, .5); rim(1.15, -1.65, 2.5, .46, M.cloth, .5); rim(2.3, 4.2, 2.62, .16, M.cape, .8); rim(.9, -1.2, 2.62, .14, M.cape, .8); rim(3.9, 6.0, 2.55, .40, M.cloth, .7);
    ball(M.dark, [0, Y0 + 2.42, .9], [1.0, .26, .4]); bone(M.beak, [[-.42, Y0 + 2.7, .9, .14], [.42, Y0 + 2.7, .9, .14]], { seed: 7, tear: -1 }); ball(M.collar, [0, Y0 + 2.95, 1.1], [.98, .22, .5]); ball(M.dark, [0, Y0 + 3.02, 1.6], [.5, .09, .2]);
    bone(M.hose, [[.7, Y0 + 2.75], [1.5, Y0 + 2.95], [2.3, Y0 + 2.7], [2.75, Y0 + 1.9], [2.65, Y0 + 1.2]].map((p) => [...p, .3, .15]), { seed: 8, tear: -1 }); }
  else { bone(M.hose, [[0, Y0 - 1.75, 0, .26], [0, Y0 - .9, 0, .28]], { seed: 1, tear: -1 }); bone(M.beak, [[0, Y0 - 1.0, .2, .30], [0, Y0 - .5, .2, .42], [0, Y0 + .1, .2, .74], [0, Y0 + .55, .2, 1.0]], { seed: 2, tear: -1 }); ball(M.collar, [0, Y0 + .72, .9], [1.18, .34, .4]); ball(M.dark, [0, Y0 + .80, 1.4], [.86, .19, .2]); bone(M.beak, [[-.34, Y0 - .95, .5, .10], [.34, Y0 - .95, .5, .10]], { seed: 3, tear: -1 }); }
  return G;
}
