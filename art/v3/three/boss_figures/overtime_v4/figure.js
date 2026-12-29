// Pan Nadgodzina v4 – widmo z ilustracji autora (boss_splash_overtime). Punkty mierzone na wycinku ilustracji (×1,5; 100 px = 1 jednostka).
// build(taśma, klatka) składa figurę z POZY (ruch.js). Im niżej, tym starszą pozę czyta ciało (lag) – stąd opóźnienie materii.
import { make, M, at } from './parts.js';
import { pose, tape, TAPES, REST, POSE } from './ruch.js'; export { TAPES, REST, POSE, pose };
const TAU = 6.28319, fract = (x) => x - Math.floor(x);
export function build(name, i) {
  const q = pose(name, i), LAG = tape(name)?.lag ?? 0, G = make(), { ribbon, bone, gear, arc, ringp, poly, ball } = G; G.tear = q.tear; G.q = q;
  const blow = Math.max(0, Math.min(1.5, (q.trail - .55) / 2.45));                       // 0 = zwarty (a), 1 = rozwiany (b)
  const past = (d) => LAG ? pose(name, i - LAG * d) : q;
  // pochylenie góry i odpływ dołu w tył (lewo) – wspólne dla wszystkich części
  const bend = (x, y, solid = 0) => { const d = Math.max(0, 5.2 - y) / 5.2, up = Math.max(0, y - 5.2) / 5, g = past(d + .12 * up);
    let X = x - g.trail * d * d * 1.15 + q.lean * up * up + q.lean * .5 * up + g.dx, Y = y + g.lift + blow * .22 * d * d * d * Math.max(0, 1.5 - x);
    X += q.live * q.amp * (.18 + 1.1 * d) * Math.sin(y * .95 + q.ph + x * .25);                                   // całe widmo faluje jak dym
    if (!solid) { X += q.burst * (.42 * Math.sin(y * 1.9 + 1 + x * .5) * (1 - .8 * Math.min(1, up)) + x * .09); const k = Math.max(0, q.dis - y / 11); Y += k * .75 + k * k * 1.1 * Math.max(.2, 1 - y / 12); X += k * (.75 * Math.sin(y * 1.3 + k * 5 + x * 1.7) - .7 * k); }
    return [X, Y]; };
  const P = (px, py, z = 0) => [...bend((px - 850) * .0089, (1165 - py) * .01), z];
  const PS = (px, py, z = 0) => [...bend((px - 850) * .0089, (1165 - py) * .01, 1), z];
  const R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...P(x, y, z + dz), l, w]);
  const wv = (k, a = 1) => (u, v) => { const s = (Math.sin(u * 5.2 - q.ph + k) + q.live * .45 * Math.sin(u * 9 - q.ph * 2 + k * 2.3)) * q.amp * a * u * u * 2.2; const b = q.burst * u * (.55 * Math.sin(k * 2.4 + 1) + .35 * v); return [s + b, s * .25 + q.burst * u * .25 * Math.sin(k * 4.1), .06 * Math.sin(u * 7 + k - q.ph)]; };
  const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1], C = Math.cos(a), S = Math.sin(a); return [c[0] + x * C - y * S, c[1] + x * S + y * C, ...p.slice(2)]; };
  // --- odłamane koła i zębatki krążące za plecami
  const D = (px, py, k = 1, j = 0) => { const g = past(.35 + .12 * j), p = [(px - 850) * .0089 + g.dx * .7 - g.trail * .12, (1165 - py) * .01 + g.lift * .7 - (j === 1 ? .22 : 0) * q.live], a = P(900, 420); if (q.live) { p[0] += .13 * Math.sin(q.ph + j * 1.9); p[1] += .15 * Math.sin(q.ph + 1.3 + j * 2.7); } return [a[0] + (p[0] - a[0]) * (1 + (q.spread - 1) * k), a[1] + (p[1] - a[1]) * (1 + (q.spread - 1) * k * .5), -2.2]; };
  arc(M.steel, D(795, 305, 1, 1), 1.5, .75 + q.spin, 2.75 + q.spin, { w: .17, teeth: 0, tear: -1 });                              // wielki łuk nad kapturem
  arc(M.steel, D(720, 235, 1, 2), 1.35, 2.35 + q.spin * .6, 4.55 + q.spin * .6, { w: .34, teeth: 16, tear: -1 });                 // ułamane koło za lewym barkiem
  arc(M.steel, D(960, 330, 1, 3), 1.32, -.95 - q.spin * .5, 1.15 - q.spin * .5, { w: .30, teeth: 16, tear: -1 });                 // i za prawym
  arc(M.steel, D(1130, 520, 1, 4), 1.62, -.85 - q.spin * .5, 1.35 - q.spin * .5, { w: .24, teeth: 18, tear: -1 });
  [[395, 270, .66, 9, 4], [560, 335, .34, 7, 3], [238, 512, .27, 6, 3], [1135, 462, .36, 8, 3], [1165, 620, .50, 10, 4], [1395, 352, .50, 9, 4], [622, 893, .42, 9, 3]].forEach(([x, y, r, t, s], k) => { const c = D(x, y, 1, k), T = q.gfall - 5 - k * .9, h = c[1] - r - .05; let roll = 0;
    if (T > 0) { const e = T * T * .16, over = e - h; c[1] = Math.max(r + .05, over < 0 ? c[1] - e : r + .05 + Math.max(0, .5 * Math.sin(Math.min(3.14, (T - Math.sqrt(h / .16)) * 1.1)))); roll = Math.min(1.4, T * .12) * (k % 2 ? 1 : -1); c[0] -= roll * r; }
    gear(M.steel, c, r, { teeth: t, spokes: s, rz: roll + (k % 2 ? -1 : 1) * (q.spin * 2 + q.live * .22 * Math.sin(q.ph + k)) + k * .4, ry: (k % 3 - 1) * .35, seed: k }); });
  // --- wnętrze płaszcza: pustka zamiast ciała
  ribbon(M.void, R(-1.1, [880, 330, .5], [890, 480, 1.0], [890, 680, 1.12], [880, 860, 1.05], [870, 1010, .8], [850, 1110, .4]), { bulge: .1, fold: .05, folds: 4, seed: 3, tear: 1.0, wave: wv(0, .8) });
  // --- tylne płaty dołu: ogon widma rwie się na smugi
  [[760, 760, 700, 960, 610, 1130, .55, 11], [830, 800, 800, 980, 770, 1150, .50, 12], [930, 820, 930, 980, 900, 1125, .48, 13], [1010, 780, 1045, 950, 1030, 1120, .45, 14]].forEach(([a, b, c, d, e, f, w, s], k) =>
    ribbon(M.back, R(-.95 + k * .03, [a, b, w * .8], [c, d, w], [(c + e) / 2, (d + f) / 2, w * .7], [e, f, w * .35]), { bulge: .15, fold: .10, folds: 3, seed: s, tear: 1.2, wave: wv(k, 1.4) }));
  // --- lewa ręka: rękaw, zwisające strzępy, koścista dłoń
  const EL = P(600, 520), TL = turn(EL, q.armL), l = (z, ...r) => R(z, ...r).map(TL);
  [[610, 520, 525, 770, 430, 930, 372, 1090, .56, 21], [520, 560, 430, 760, 300, 920, 120, 1055, .46, 22], [430, 590, 360, 760, 290, 900, 262, 1030, .34, 23], [670, 520, 605, 760, 545, 900, 492, 1050, .40, 24]].forEach(([a, b, c, d, e, f, g, h, w, s], k) =>
    ribbon(k % 2 ? M.cloth : M.back, l(-.45 + (k % 2) * .22, [a, b, w * .75], [c, d, w], [e, f, w * .75], [g, h, w * .22]), { bulge: .2, fold: .12, folds: 3, seed: s, tear: 1.05, wave: wv(k + 1, 1.5) }));
  const hand = (T, wr, F, side) => { bone(M.bone, wr.map(T), { knuckle: .25, seed: 1, tear: -1 });
    F.forEach((f, k) => { const c0 = P(f[0][0], f[0][1]), cu = side * (q.curl + q.live * .07 * Math.sin(q.ph * 1 + k * .8)); bone(M.claw, f.map((p, j) => T(turn(c0, cu * j * .5)([...P(p[0], p[1], .1 + k * .07), [.12, .092, .082, .066, .015][j]]))), { knuckle: .42, seed: k + 2, tear: -1 }); }); };
  hand(TL, [[...P(500, 600, -.1), .16], [...P(400, 645, -.1), .13], [...P(330, 668, 0), .12], [...P(265, 690, .05), .15], [...P(215, 708, .05), .21], [...P(180, 722, .05), .12]],
    [[[205, 700], [140, 708], [85, 735], [55, 780], [36, 832]], [[195, 712], [140, 740], [100, 775], [88, 830], [98, 893]], [[205, 722], [165, 765], [140, 800], [140, 835], [165, 872]], [[235, 722], [222, 765], [205, 795], [205, 825], [214, 858]]], 1);
  ribbon(M.cloth, l(.12, [740, 420, .55], [640, 480, .66], [530, 560, .60], [430, 612, .50], [335, 655, .30]), { bulge: .42, fold: .10, folds: 2, seed: 5, tear: .75, wave: wv(2, .3) });
  ribbon(M.cape, l(.05, [600, 520, .34], [520, 470, .26], [462, 440, .17], [432, 392, .03]), { bulge: .2, fold: .06, folds: 1.5, seed: 6, tear: .7 });                 // zadarty strzęp barku
  ribbon(M.cape, l(.42, [560, 540, .30], [440, 575, .26], [340, 580, .15], [278, 592, .03]), { bulge: .2, fold: .05, folds: 1.5, seed: 26, tear: .9, wave: wv(5, .7) });
  // --- prawa ręka
  const ER = P(1080, 560), TR = turn(ER, q.armR), rr = (z, ...r) => R(z, ...r).map(TR);
  [[1110, 620, 1160, 820, 1190, 970, 1245, 1120, .42, 31], [1200, 730, 1218, 860, 1195, 970, 1215, 1075, .28, 32], [1070, 560, 1090, 780, 1130, 930, 1115, 1060, .38, 33]].forEach(([a, b, c, d, e, f, g, h, w, s], k) =>
    ribbon(k % 2 ? M.cloth : M.back, rr(-.5 + (k % 2) * .2, [a, b, w * .8], [c, d, w], [e, f, w * .7], [g, h, w * .2]), { bulge: .2, fold: .11, folds: 3, seed: s, tear: 1.05, wave: wv(k + 3, 1.4) }));
  hand(TR, [[...P(1170, 750, -.2), .15], [...P(1240, 802, -.1), .13], [...P(1300, 832, 0), .12], [...P(1345, 846, .05), .22], [...P(1385, 852, .05), .13]],
    [[[1360, 838], [1420, 836], [1470, 858], [1502, 895], [1518, 945]], [[1370, 850], [1425, 862], [1465, 905], [1478, 965], [1460, 1032]], [[1350, 858], [1392, 885], [1418, 920], [1420, 960], [1398, 1000]], [[1330, 855], [1345, 890], [1362, 912], [1378, 925], [1392, 928]]], -1);
  ribbon(M.cloth, rr(-.05, [1010, 430, .45], [1085, 570, .55], [1140, 700, .52], [1215, 780, .46], [1305, 832, .28]), { bulge: .4, fold: .10, folds: 2, seed: 7, tear: .75, wave: wv(4, .3) });
  // --- poły płaszcza po obu stronach zegara (przez szczeliny widać tło)
  ribbon(M.cloth, R(-.1, [770, 400, .50], [730, 560, .72], [715, 720, .62], [690, 900, .55], [640, 1040, .40], [560, 1140, .12]), { bulge: .36, fold: .15, folds: 3, seed: 8, tear: 1.15, wave: wv(1) });
  ribbon(M.cape, R(.22, [790, 400, .30], [765, 560, .36], [768, 760, .32], [755, 930, .30], [735, 1090, .10]), { bulge: .28, fold: .12, folds: 2, seed: 9, tear: 1.05, wave: wv(2) });
  ribbon(M.cloth, R(-.1, [1000, 390, .40], [1055, 540, .46], [1050, 740, .50], [1065, 920, .48], [1090, 1060, .32], [1085, 1150, .08]), { bulge: .34, fold: .14, folds: 3, seed: 10, tear: 1.15, wave: wv(3) });
  // --- smugi: wąskie, długie strzępy odrywające się od dołu i rękawów (px, py, kąt, długość, zawinięcie, szer.)
  const long = 1 + .35 * blow, wisp = (T, z) => ([x, y, a, len, c, w], k) => { let p = P(x, y), A = a - .35 * blow; len *= 1 + q.live * .16 * Math.sin(q.ph + k * 2.1); const N = 7, Q = []; for (let i = 0; i <= N; i++) { const e = i / N; Q.push(T([p[0], p[1], z + .02 * k, w * Math.sin(3.05 * e ** .62 + .06) * 1.1, w * Math.sin(3.05 * e ** .62 + .06) * .75])); A += c / N * (.4 + 1.3 * e) + Math.sin(e * 7 + (q.live ? -q.ph : q.ph) + k) * (.07 + .16 * q.live * e); p = [p[0] + Math.cos(A) * len * long / N, p[1] + Math.sin(A) * len * long / N]; } ribbon(k % 3 ? M.back : M.cloth, Q, { bulge: .08, fold: .03, folds: 1, seed: 40 + k, tear: .55, wave: wv(k, 1.2), nu: 60, nv: 12 }); };
  [[640, 900, -2.3, 2.9, -.9, .17], [680, 940, -2.1, 2.4, .9, .14], [735, 950, -1.9, 2.3, -1.0, .18], [800, 960, -1.8, 2.1, .8, .13], [900, 940, -1.75, 2.3, -.9, .16], [985, 920, -1.6, 2.4, .7, .13], [1070, 880, -1.5, 2.8, -.8, .16]].forEach(wisp((p) => p, -.75));
  [[380, 800, -2.4, 2.6, .8, .13], [470, 850, -2.1, 2.4, -.8, .12]].forEach(wisp(TL, -.3)); [[1175, 860, -1.3, 2.4, -.7, .11], [1115, 850, -1.6, 2.4, .7, .11]].forEach(wisp(TR, -.4));
  // --- oderwane płatki: rodzą się na brzegu szaty, odpływają w tył i ku górze, maleją do zera (koło życia, więc pętla się domyka)
  const fl = [[560, 1085, .16], [690, 1120, .12], [470, 1040, .11], [1010, 1125, .13], [1110, 1115, .10], [330, 1010, .10], [830, 1150, .10], [1190, 1090, .09], [420, 960, .13], [620, 1010, .15], [760, 1090, .14], [930, 1100, .12], [250, 1000, .10], [520, 900, .12], [1060, 1040, .11], [380, 860, .10], [640, 1130, .12], [880, 1060, .12]];
  fl.forEach(([x, y, s], k) => { const c = P(x, y, -.6), d = q.drift; let g = 1; if (q.live) { const l = fract(q.life + k * .381); c[0] -= l * (.7 + .55 * q.trail) + .15 * Math.sin(l * 6 + k); c[1] += l * (.5 + .9 * fract(k * .618)) - .25; g = 1.35 * Math.sin(3.1415 * Math.min(1, l * 1.05 + .06)) ** .7; c[1] = Math.max(.12, c[1]); g *= Math.max(0, Math.min(1, (c[0] + 8.1) / 1.2)); } else { c[0] -= d * .35 * (k % 3); c[1] += .1 * Math.sin(q.ph + k); g = k < 8 ? 1 : .02; }
    if (g < .2) { c[0] = 90; g = .2; } poly(k % 2 ? M.cloth : M.cape, [[-s * 1.5, -s * .3], [-s * .2, s * .5], [s * 1.3, s * .35], [s * .5, -s * .2], [-s * .3, -s * .7]], c, { rz: .7 + k * .6 + (q.live ? 1.6 * Math.sin(fract(q.life + k * .381) * 3.1 + k) : Math.sin(q.ph) * .25), ry: .4, th: .02, bev: 0, tear: -1, k: g }); });
  // --- smuga: długie strzępy oderwane od szaty, płyną w tył i rzedną
  [[600, 700, 0], [520, 980, .2], [700, 1060, .4], [420, 820, .6], [820, 1110, .8]].forEach(([x, y, o], k) => { const l = fract(q.life + o), on = q.live, c = P(x, y), go = l * (1.0 + 1.0 * q.trail), w = on * .15 * Math.sin(3.1416 * l) ** .8, L = (.7 + .5 * q.trail) * (.6 + .6 * l), Q = [];
    for (let j = 0; j <= 7; j++) { const e = j / 7; const X = c[0] - .3 - go - L * e, eg = Math.max(0, Math.min(1, (X + 8.2) / 1.6)), W = w * eg * Math.sin(3.1416 * e ** .7); Q.push([X, c[1] - .1 + l * .7 + .20 * Math.sin(e * 5 - q.ph + k * 1.7) * (.4 + e) + e * .25, -1.3 - k * .02, Math.max(.004, W), Math.max(.004, W * .8)]); }
    ribbon(k % 2 ? M.back : M.cloth, Q, { bulge: .08, fold: .03, folds: 1, seed: 70 + k, tear: .3, nu: 60, nv: 12 }); });
  // --- frędzle narzutki na obu barkach
  [[690, 470, 640, 560, 610, 660, .17], [745, 500, 712, 600, 700, 720, .19], [640, 480, 575, 590, 520, 700, .20], [590, 480, 520, 560, 455, 640, .17], [1040, 470, 1062, 570, 1065, 690, .15], [1072, 480, 1112, 580, 1135, 680, .15], [1010, 500, 1022, 620, 1015, 730, .14]].forEach(([a, b, c, d, e, f, w], k) =>
    ribbon(k % 2 ? M.cloth : M.cape, R(.42 + k * .02, [a, b, w * .9], [c, d, w * 1.5], [e, f, w * .5]), { bulge: .14, fold: .05, folds: 1.5, seed: 60 + k, tear: .9, wave: wv(k, .6), nu: 50, nv: 16 }));
  // --- narzutka na barkach i kaptur
  ribbon(M.cape, R(.30, [850, 345, .42], [735, 375, .62], [640, 455, .66], [590, 560, .50], [560, 690, .16]), { bulge: .45, fold: .13, folds: 2.5, seed: 15, tear: .95, wave: wv(2, .5) });
  ribbon(M.cape, R(.28, [900, 350, .34], [990, 385, .40], [1050, 460, .36], [1080, 560, .26], [1095, 650, .06]), { bulge: .35, fold: .10, folds: 2, seed: 16, tear: 1.0, wave: wv(3, .5) });
  ribbon(M.cape, R(.35, [906, 151, .13, .11], [897, 180, .42, .38], [878, 238, .74, .66], [857, 305, 1.02, .86], [842, 366, 1.24, .92], [838, 412, 1.3, .98]), { bulge: .42, fold: .05, folds: 2.5, seed: 17, tear: .16 });
  const hole = R(.98, [902, 188, .16, .12], [891, 222, .36, .30], [873, 278, .54, .46], [860, 330, .72, .58], [858, 372, .74, .58], [866, 404, .30]);
  ribbon(M.void, hole, { bulge: .06, fold: 0, seed: 18, tear: -1 });
  const rim = (s) => Array.from({ length: 13 }, (_, k) => { const u = k / 12, c = at(hole, u), c2 = at(hole, Math.min(1, u + .02)), c1 = at(hole, Math.max(0, u - .02)), L = Math.hypot(c2[0] - c1[0], c2[1] - c1[1]), w = s < 0 ? c[3] : c[4]; return [c[0] - (c2[1] - c1[1]) / L * w * s, c[1] + (c2[0] - c1[0]) / L * w * s, 1.0, .085 - .02 * s]; });
  bone(M.cape, rim(-1), { seed: 19, tear: -1 }); bone(M.cape, rim(1), { seed: 20, tear: -1 });
  // --- szafka zegara: prowadnice, wahadło
  const Z = 1.02, C0 = PS(900, 512, Z), C = [C0[0] + q.cx, C0[1] + q.cy * (C0[1] - 1.36), Z], CT = (dx, dy, z) => [C[0] + dx * Math.cos(q.cr) - dy * Math.sin(q.cr), C[1] + dx * Math.sin(q.cr) + dy * Math.cos(q.cr), z], rail = (x, m, r) => bone(m, [[...P(x, 610, .55), r], [...P(x - 1, 720, .55), r], [...P(x - 2, 838, .55), r * .8]], { tear: -1 });
  rail(812, M.silver, .055); rail(842, M.steel, .05); rail(950, M.steel, .05); rail(980, M.silver, .055);
  const PV = PS(897, 560), B0 = turn(PV, q.pend)([PV[0] - 7 * .0089, PV[1] - 3.3]), FY = q.fy * (B0[1] - .98), TF = turn(B0, q.fr), TP = (p) => { const o = TF(turn(PV, q.pend)(p)); o[0] += q.fx; o[1] += FY; return o; }, pp = (x, y, z) => TP([PV[0] + (x - 897) * .0089, PV[1] + (560 - y) * .01, z]);
  bone(M.steel, [[...pp(896, 640, .62), .13], [...pp(895, 720, .62), .11], [...pp(894, 785, .62), .11]], {}); bone(M.silver, [[...pp(866, 690, .7), .05], [...pp(926, 690, .7), .05]], {});
  poly(M.steel, [[-.24, -.24], [.24, -.24], [.24, .06], [.13, .06], [.13, .26], [-.13, .26], [-.13, .06], [-.24, .06]], pp(894, 795, .66), { rz: q.pend + q.fr });
  const B = pp(890, 890, .7); ball(M.orb, B, [.70, .70, .3]); ringp(M.glow, [B[0], B[1], 1.02], .84, .73, { th: .1 }); ringp(M.silver, [B[0], B[1], .98], .95, .85, { th: .06, bev: .01 });
  // --- zegar: szkieletowa tarcza jak na ilustracji
  ringp(M.glass, [C[0], C[1], Z - .1], 1.22, 0, { th: .02, bev: 0 });
  gear(M.dark, CT(-.27, .30, Z - .06), .50, { teeth: 11, spokes: 4, th: .03, bev: .01, rz: q.spin }); gear(M.dark, CT(.40, -.05, Z - .02), .38, { teeth: 9, spokes: 3, th: .03, bev: .01, rz: -q.spin + .3 }); gear(M.dark, CT(-.12, -.46, Z), .36, { teeth: 9, spokes: 3, th: .03, bev: .01, rz: q.spin + .8 });
  ringp(M.steel, [C[0], C[1], Z + .03], .80, .75, { th: .03, bev: .01 });
  for (let k = 0; k < 12; k++) { const a = k / 12 * TAU, m = k % 3 === 0, w = m ? .055 : .032, r0 = m ? .80 : .88; poly(M.silver, [[-w, r0], [w, r0], [w * 1.5, 1.08], [-w * 1.5, 1.08]], [C[0], C[1], Z + .03], { rz: q.cr - a, th: .03, bev: 0 }); }
  gear(M.steel, [C[0], C[1], Z - .20], 1.31, { teeth: 36, spokes: 0, th: .04, bev: .01, rz: q.cr });
  ringp(M.silver, [C[0], C[1], Z + .04], 1.28, 1.10, { th: .10, bev: .035, rz: q.cr });
  const hnd = (deg, len, w, z) => poly(M.glow, [[-w, -.18], [w, -.18], [w * .8, len * .52], [w * 2.6, len * .66], [w * .7, len * .80], [0, len], [-w * .7, len * .80], [-w * 2.6, len * .66], [-w * .8, len * .52]], [C[0], C[1], z], { rz: q.cr - deg / 360 * TAU, th: .03, bev: 0 });
  hnd(q.hour, .98, .042, Z + .12); hnd(q.min, 1.10 * q.minLen, .036 * (1 + .75 * (q.minLen - 1)), Z + .16 + (q.minLen > 1.05 ? .5 : 0)); hnd(q.sec, .98, .034, Z + .20); ringp(M.glow, [C[0], C[1], Z + .24], .13, .055, { th: .02, bev: 0 });
  // --- ślad cięcia wskazówką (tylko w ciosie; poza nim poza kadrem)
  const a1 = (90 - q.min) / 360 * TAU + .04, sp = Math.max(.05, 1.5 * q.smear); arc(M.smear, q.smear > .02 ? [C[0], C[1], Z + .55] : [90, 90, 0], 3.0, a1, a1 + sp, { w: .34 * Math.max(.2, q.smear), th: .02, bev: 0 }); arc(M.smear, q.smear > .02 ? [C[0], C[1], Z + .5] : [90, 90, 0], 2.55, a1, a1 + sp * .8, { w: .3 * Math.max(.2, q.smear), th: .02, bev: 0 });
  return G;
}
