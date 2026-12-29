// Żelazny palacz v4 – chodzący piec z ilustracji autora (boss_splash_iron_stoker). Punkty mierzone wprost na ilustracji (px, py; pz = głębia w tych samych px),
// odbite w poziomie, bo w grze taśmy patrzą w prawo. build(taśma, klatka) składa figurę z jednego obiektu POZY.
import * as THREE from 'three'; import { make, M, V, basis, at } from './parts.js';
export const K = .0127, CX = 850, FLOOR = 895;
import { pose, POSE, TAPES, REST } from './ruch.js'; export { pose, POSE, TAPES, REST };   // pola pozy: README
const P = (x, y, z = 0) => V(-(x - CX) * K, (FLOOR - y) * K, z * K), D = (x, y, z) => V(-x, -y, z).normalize(), Q = (r) => r.map(([x, y, z, w]) => [...P(x, y, z).toArray(), w * K]);
const rot = (c, a, ax = V(0, 0, 1)) => new THREE.Matrix4().makeTranslation(c.x, c.y, c.z).multiply(new THREE.Matrix4().makeRotationAxis(ax, a)).multiply(new THREE.Matrix4().makeTranslation(-c.x, -c.y, -c.z));
const mv = (x, y, z = 0) => new THREE.Matrix4().makeTranslation(x, y, z);
export function build(name, i) {
  const q = pose(name, i), G = make(), { group, free, where, isHeld, lathe, tube, torus, rock, slab, plate, box, rivet, rivets, rnd } = G; G.q = q;
  const k = (a) => a.map(([r, h]) => [r * K, h * K]);
  /** płyty i grudy łuszczącego się żelaza na elipsoidzie: kąty w stopniach (az od widza ku prawej ilustracji, el w górę) */
  const crust = (c, r, L, sd, bias = 0) => L.forEach(([az, el, w, h, m = M.dark, th = .05], j) => { const a = az / 57.3, e = el / 57.3, n = [Math.sin(a) * Math.cos(e), -Math.sin(e), Math.cos(a) * Math.cos(e)]; for (let t = 0; t < 3; t++) { const o = sd * 1.3 + j * 7.1 + t * 2.7, x = t ? (rnd(o) - .5) * w * 2.1 : 0, y = t ? (rnd(o + 3) - .5) * h * 2 : 0, g = t ? .42 + .3 * rnd(o + 5) : 1; shard(t ? (t === 1 ? M.dark : m) : m, P(c[0] + n[0] * r[0] + x * Math.cos(a), c[1] + n[1] * r[1] + y * Math.cos(e), c[2] + n[2] * r[2] - x * Math.sin(a)), D(n[0] / r[0], n[1] / r[1], n[2] / r[2]), w * g * .86, h * g * 1.12, sd + j + t * 57, rnd(sd + j * 3.3 + t) * 1.3 - .65, bias, th); } });
  const shard = (m, p, n, w, h, sd, ro = 0, bias = 0, th = .05) => loose(p, sd, () => slab(m, p, n, w * K, h * K, { th, seed: sd, rot: ro, k: 5 + Math.floor(rnd(sd) * 4), jag: .85, lift: .5, bias: bias + (rnd(sd * 1.7) - .5) * .2 }));
  /** śmierć: co trzecia łuska odpada od wstrząsu i spada własnym torem; q.shed = sekundy od uderzenia kotła o posadzkę */
  const loose = (p, sd, fn) => { const t = q.shed == null || rnd(sd * 2.3 + 7) > .36 ? 0 : q.shed - .16 * rnd(sd * 5.1); if (t <= 0 || isHeld()) return fn(); const c = where(p), g = 52, vy = 2 + 9 * rnd(sd * 3.7), T = (vy + Math.sqrt(vy * vy + 2 * g * Math.max(0, c.y))) / g, u = Math.min(t, T);
    const vx = Math.sign(c.x + .01) * (1 + 6.5 * rnd(sd * 1.9 + 2)), X = Math.max(-6.4, Math.min(7.3, c.x + vx * T)) - c.x; free({ x: X * u / T, y: vy * t - g * t * t / 2, r: vx * u * 1.3, rx: 0 }, p, fn); };
  const F_ = q.fall || {}, bxp = q.bx / K, lfp = q.lift / K, drop = q.squat * 46 * K, HIP = P(860, 690);
  // ---------- nogi: pnie z kutego żelaza, bez stóp z palcami – okuty kikut na podeszwie
  const leg = (hip, knee, foot, step, sd, z) => { const [fx, up] = step, F = [foot[0] - fx, foot[1] - up], KN = [knee[0] - fx * .55 - bxp * .45 - q.squat * 14 * Math.sign(CX - foot[0]), knee[1] - up * .75 + q.squat * 24 - lfp * .4], H = [hip[0] - bxp, hip[1] + q.squat * 46 - lfp];
    const seg = (a, b, r0, r1, m, s) => { const c = P((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, z), d = P(a[0], a[1]).sub(P(b[0], b[1])), l = d.length(), ax = basis(V(0, 0, 1), d.clone().normalize()), w = d.clone().normalize(), u = w.clone().cross(V(0, 0, 1)).normalize(); rock(m, c, [r0 * K, l / 2 + r1 * K, r0 * K * .95], { detail: 4, jit: .035, seed: s, ax: [u, w, V(0, 0, 1)] }); return ax; };
    seg(H, KN, 74, 34, M.dark, sd); seg(KN, [F[0], F[1] - 30], 66, 26, M.dark, sd + 1);
    crust([(H[0] + KN[0]) / 2, (H[1] + KN[1]) / 2, z], [72, 92, 70], [[-55, 30, 26, 34], [-10, 38, 34, 28, M.iron], [35, 20, 30, 38], [-30, -8, 34, 30, M.iron], [15, -18, 30, 34], [62, -12, 24, 34], [-70, -20, 22, 30]], sd * 10);
    // kolano: nitowana płyta
    slab(M.plate, P(KN[0] - 4, KN[1] + 4, z + 74), D(-.15, -.25, 1), 40 * K, 46 * K, { th: .08, seed: sd + 60, k: 8 }); [[-22, -20], [18, -22], [20, 22], [-22, 24]].forEach(([x, y]) => rivet(M.trim, P(KN[0] - 4 + x, KN[1] + 4 + y, z + 82), .05));
    crust([F[0], F[1] - 60, z], [66, 62, 64], [[-60, 25, 22, 30], [-20, 5, 28, 34, M.iron], [25, 20, 26, 30], [58, 0, 22, 34, M.iron], [5, -30, 30, 22]], sd * 10 + 40);
    // obręcze ściągające blachy nogi, z nitami i zerwanym końcem
    const hoop = (A, B, t, r, w) => { const c = P(A[0] + (B[0] - A[0]) * t, A[1] + (B[1] - A[1]) * t, z), ax = P(A[0], A[1]).sub(P(B[0], B[1])).normalize(), X = V(0, 0, 1); lathe(M.drum, c, ax, k([[r - 8, -w], [r + 2, -w], [r + 5, 0], [r + 2, w], [r - 8, w]]), { up: X, dent: .025, seed: sd + t * 9, bias: .04 }); rivets(M.trim, c, ax, (r + 5) * K, 12, .05, { up: X }); return c; };
    hoop(H, KN, .42, 76, 9); hoop(KN, F, .40, 69, 9); hoop(KN, F, .72, 71, 6);
    // okucie i podeszwa
    const fc = P(F[0], F[1], z), Y = V(0, 1, .30).normalize();
    lathe(M.dark, fc, Y, k([[0, 3], [76, 3], [79, 6], [78, 18], [70, 24]]), { dent: .03, seed: sd, up: V(0, 0, 1) }); torus(M.trim, P(F[0], F[1] - 46, z), Y, 68 * K, .075, { up: V(0, 0, 1), bias: -.08 });
    for (let j = 0; j < 7; j++) { const a = (-88 + 176 * j / 6) / 57.3, t = rnd(j * 2.3 + sd); shard(j % 3 ? M.dark : M.iron, P(F[0] + Math.sin(a) * 73, F[1] - 24 - 14 * t, z + Math.cos(a) * 72), D(Math.sin(a), -.1, Math.cos(a)), 24 + 9 * t, 25 + 10 * t, sd * 70 + j, t * .5 - .25, 0, .07); } };
  group(mv(q.dx, 0), () => {
    free(F_.legN, P(600, 880, 10), () => leg([745, 660], [640, 706], [588, 895], q.legN, 1, 10)); free(F_.legF, P(1070, 880, -20), () => leg([985, 690], [1050, 750], [1082, 895], q.legF, 2, -20));
    free(F_.body, P(868, 700), () => group(mv(q.bx, q.lift - drop).multiply(rot(HIP, -q.lean)), () => {
      // miednica: ciemna bryła i obręcz pod kotłem
      rock(M.dark, P(868, 705, -10), [150 * K, 62 * K, 110 * K], { detail: 4, jit: .05, seed: 9 }); crust([868, 705, -10], [150, 62, 110], [[-55, 0, 30, 24], [-28, -14, 34, 22, M.iron], [0, -22, 34, 20], [28, -12, 36, 24, M.iron], [58, 0, 30, 26]], 90);
      group(rot(HIP, -q.body), () => body());
    })); });
  function body() {
    const up = D(.045, -1, .02), B0 = P(885, 690);   // oś kotła, lekko odchylona jak na ilustracji
    const prof = [[120, 0], [168, 16], [196, 60], [208, 120], [212, 175], [206, 250], [190, 318], [160, 380], [122, 428], [84, 462], [62, 474]], R = (h) => { for (let j = 1; j < prof.length; j++) if (h <= prof[j][1]) { const [a, x] = prof[j - 1], [b, y] = prof[j]; return a + (b - a) * (h - x) / (y - x); } return 60; };
    const AX = basis(up), on = (h, az, d = 0) => { const a = az / 57.3, r = (R(h) + d) * K; return B0.clone().addScaledVector(up, h * K).add(V(-Math.sin(a) * r, 0, Math.cos(a) * r)); };
    // ---- za plecami: gruba rura łukiem, komin
    tube(M.pipe, Q([[985, 262, -70, 19], [1010, 214, -72, 19], [1050, 200, -74, 19], [1092, 214, -76, 19], [1106, 252, -76, 19], [1107, 300, -74, 19], [1108, 366, -60, 19]]), { heat: .22 });
    [[1026, 206, -73, .5, 1], [1107, 262, -76, 0, 1], [1107, 322, -70, 0, 1]].forEach(([x, y, z, a], j) => torus(M.trim, P(x, y, z), j ? V(0, 1, .25) : D(1, -.35, 0), 21 * K, .075, { up: V(0, 0, 1) }));
    free(F_.chim, P(909, 160), () => group(rot(P(910, 225), -q.chim), () => { const c = P(909, 226, -10), a = D(.10, -1, -.34), hp = (h) => c.clone().addScaledVector(a.clone().normalize(), h * K);
      lathe(M.drum, c, a, k([[66, -6], [66, 12], [58, 18]]), { up: V(0, 0, 1), dent: .012 }); rivets(M.trim, hp(12), a, 60 * K, 12, .05, { up: V(0, 0, 1) });
      lathe(M.drum, c, a, k([[50, 14], [50, 60], [51, 100], [53, 128]]), { up: V(0, 0, 1), dent: .012, seed: 2, heat: (v) => Math.max(0, .75 - (v.y - c.y) / K / 105) * .8 });
      lathe(M.trim, c, a, k([[52.5, 62], [54, 63], [54, 69], [52.5, 70]]), { up: V(0, 0, 1) }); rivets(M.trim, hp(66), a, 54 * K, 12, .036, { up: V(0, 0, 1), off: .2 });
      lathe(M.drum, c, a, k([[53, 122], [64, 126], [65, 140], [64, 148], [50, 148]]), { up: V(0, 0, 1), dent: .015, seed: 5 }); lathe(M.hole, c, a, k([[51, 148.5], [48, 138], [0, 130]]), { up: V(0, 0, 1) });
      // dym: ciemne kłęby odpływają do tyłu
      const T = hp(150); for (let j = 0; j < 12; j++) { const l = ((q.smoke + j / 12) % 1 + 1) % 1, s = (19 + 29 * Math.sin(3.1416 * Math.min(1, l * .95 + .12))) * (1 - .55 * l) * (.8 + .5 * rnd(j)) * K * q.puff; rock(M.smoke, V(T.x + (14 * Math.sin(j * 2.6) * (1 - l) - l ** 1.25 * 235) * K, T.y + (-10 + 62 * Math.min(1, l * 2.6) ** .7 + (l < .2 ? 0 : 11 * Math.sin(j * 4.3)) - 8 * l) * K, -.9 + .5 * rnd(j * 3)), [s * 1.1, s * .9, s * .8], { detail: 3, jit: .09, seed: 30 + j }); }
      for (let j = 0; j < 7; j++) { const l = ((q.spark + j * .37) % 1 + 1) % 1, s = .055 * (1 - l * .5) * Math.min(1, q.puff); rock(M.fire, V(T.x + (Math.sin(j * 5.1) * 34 - l * 110) * K, T.y + (8 + 34 * Math.sin(l * 2.2) + 8 * Math.sin(j * 3)) * K, .2), [s, s, s], { detail: 0, jit: 0, heat: 1 }); } }));
    // ---- kocioł
    lathe(M.iron, B0, up, prof.map(([r, h]) => [r * K, h * K]), { hard: false, dent: .008, nv: 96, up: V(0, 0, 1), heat: (v) => Math.max(0, .55 - Math.hypot(v.x - P(850, 0).x, v.y - P(0, 640).y) / 2.6) });
    lathe(M.iron, B0, up, k([[62, 474], [0, 480]]), { up: V(0, 0, 1) });
    const belt = (h, w, d, m, n, o = {}) => { const f = (x, e) => [(R(x) + e) * K, x * K]; lathe(m, B0, up, [f(h - w, 0), f(h - w, d), f(h, d + 1), f(h + w, d), f(h + w, 0)], { up: V(0, 0, 1), dent: .008, nv: 96, ...o }); if (n) for (let j = 0; j < n; j++) rivet(M.trim, on(h, -84 + 168 * j / (n - 1), d + 2), o.rv || .05); };
    belt(4, 7, 5, M.trim, 0); belt(40, 9, 6, M.drum, 0); belt(292, 9, 6, M.trim, 15); belt(160, 6, 4, M.drum, 17, { rv: .042 }); belt(394, 9, 5, M.drum, 11); belt(456, 6, 5, M.trim, 9, { rv: .04 });
    // pionowe szwy blach po jasnej stronie
    [[22, 300, 390], [58, 300, 390], [40, 402, 450], [70, 210, 286], [46, 60, 120], [74, 60, 200]].forEach(([az, a, b]) => { tube(M.trim, [0, .33, .66, 1].map((t) => [...on(a + (b - a) * t, az, 2).toArray(), .035]), { bias: -.1, nv: 8 }); for (let j = 0; j < 5; j++) rivet(M.trim, on(a + (b - a) * (j + .5) / 5, az + 5, 2), .036); });
    // łaty: jasne, wytarte płaty blachy (prawa strona ilustracji)
    [[34, 345, 30, 20], [12, 372, 34, 16], [50, 372, 24, 20], [62, 330, 24, 22], [30, 425, 30, 14], [66, 250, 24, 26], [56, 175, 22, 30], [80, 150, 20, 34], [64, 100, 28, 22], [6, 332, 26, 14]].forEach(([az, h, w, t], j) => { const p = on(h, az, 1), a = az / 57.3; slab(M.plate, p, V(-Math.sin(a), .35 * (h - 200) / 200, Math.cos(a)), w * K, t * K, { th: .02, seed: 200 + j, jag: .7, lift: .08, k: 9, rot: rnd(j) - .5, bias: (rnd(j * 3 + 1) - .5) * .2 }); });
    // skorupa: ciemne płyty po stronie głowy i nad kratą
    for (let j = 0; j < 46; j++) { const az = -90 + 76 * rnd(j * 1.7 + 4), h = 130 + 285 * rnd(j * 2.9 + 1), a = az / 57.3; loose(on(h, az, 3), 300 + j, () => slab(j % 3 ? M.dark : M.iron, on(h, az, 3), V(-Math.sin(a), .4 * (h - 200) / 200, Math.cos(a)), (13 + 14 * rnd(j)) * K, (15 + 18 * rnd(j + 9)) * K, { th: .06, seed: 300 + j, rot: rnd(j * 5) * 1.4 - .7, jag: .85, lift: .45, k: 5 + j % 4, bias: (rnd(j * 7) - .5) * .2 })); }
    // ---- manometr
    const g = P(1000, 360, 162), gn = D(.36, -.12, 1), gc = (d) => g.clone().addScaledVector(gn, d * K); lathe(M.trim, g, gn, k([[37, -30], [37, 8], [34, 13], [28, 13], [27, 6]]), { heat: .05 }); lathe(M.dial, g, gn, k([[28, 7], [0, 7]])); { const [u, v] = basis(gn); for (let j = 0; j < 8; j++) { const a = j / 8 * 6.28319, d = u.clone().multiplyScalar(Math.cos(a)).addScaledVector(v, Math.sin(a)); box(M.needle, gc(9).addScaledVector(d, 22.5 * K), [d, d.clone().cross(gn), gn], [4 * K, 1.3 * K, .01]); }
      const a = 2.36 - q.needle * 1.9, d = u.clone().multiplyScalar(Math.cos(a)).addScaledVector(v, Math.sin(a)); box(M.needle, gc(10).addScaledVector(d, 7 * K), [d, d.clone().cross(gn), gn], [13 * K, 1.7 * K, .01]); rivet(M.needle, gc(10), .035); rivets(M.trim, gc(12), gn, 33 * K, 8, .035); }
    // ---- palenisko: obręcz, żar, krata na zawiasie
    const FC = P(850, 530, 250), FN = D(-.05, .02, 1), f = (d, x = 0, y = 0) => V(FC.x - x * K, FC.y - y * K, FC.z + d * K);
    lathe(M.dark, FC, FN, k([[156, -110], [150, -50], [146, -12], [136, 0], [126, 4]]), { dent: .012, heat: (v) => Math.max(0, .55 - (v.y - (FC.y - 1.7)) / 3) * .8 }); lathe(M.drum, FC, FN, k([[134, -8], [134, 12], [126, 17], [108, 17], [104, 10], [101, -26]]), { dent: .008, seed: 4, heat: (v) => Math.max(0, 1 - Math.abs(Math.hypot(v.x - FC.x, v.y - FC.y) / K - 101) / 14) * .9 + .1 }); rivets(M.trim, f(15), FN, 118 * K, 18, .06);
    lathe(M.fire, FC, FN, k([[102, -24], [0, -24]]), { heat: (v) => { const x = (v.x - FC.x) / K, y = (v.y - FC.y) / K; return 1; } });
    for (let j = 0; j < 26; j++) { const x = (rnd(j * 2.1) * 2 - 1) * 88, y = 30 + 62 * rnd(j * 3.7), r = 9 + 8 * rnd(j * 1.3); if (Math.hypot(x, y) > 94) { rock(M.coal, f(-60), [.1, .1, .1], { detail: 1 }); continue; } rock(M.coal, f(-16, x, y), [r * K, r * .8 * K, r * .7 * K], { detail: 1, jit: .2, seed: j, heat: .5 + .5 * rnd(j) }); }
    group(rot(f(20, -106), q.door * 1.75, V(0, 1, 0)), () => { const dome = (x, y) => 16 + 34 * (1 - (x * x + y * y) / 10404);
      torus(M.trim, f(20), FN, 96 * K, 6.5 * K, { heat: .25 }); for (let j = -4; j <= 4; j++) { const x = j * 20.5, y = Math.sqrt(Math.max(0, 94 * 94 - x * x)); tube(M.trim, [-1, -.6, 0, .6, 1].map((t) => [...f(dome(x, y * t), x, y * t).toArray(), 4.6 * K]), { heat: .16, bias: -.12, flat: .7 }); }
      for (const y of [-44, 34, 62]) { const x = Math.sqrt(94 * 94 - y * y); tube(M.trim, [-1, -.5, 0, .5, 1].map((t) => [...f(dome(x * t, y) + 5, x * t, y).toArray(), 4.2 * K]), { heat: .12, bias: -.08 }); } });
    box(M.trim, f(24, -112, -36), [V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)], [.13, .17, .16]); box(M.trim, f(24, -112, 40), [V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)], [.13, .17, .16]); box(M.trim, f(24, 112, 4), [V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)], [.16, .1, .14]);
    // spust pod kratą: rynienka z kapiącym żarem
    box(M.trim, f(20, -20, 112), basis(V(0, 0, 1)), [.13, .24, .12], { heat: .5 }); box(M.trim, f(20, 6, 112), basis(V(0, 0, 1)), [.13, .24, .12], { heat: .5 }); lathe(M.trim, f(24, -7, 126), V(0, 0, 1), k([[19, -12], [19, 5], [11, 5]]), { heat: .5 }); tube(M.fire, [[...f(24, -7, 98).toArray(), 8 * K], [...f(30, -7, 114).toArray(), 7 * K], [...f(33, -7, 126).toArray(), 6 * K], [...f(33, -7, 134).toArray(), 2 * K]], { heat: 1 });
    rock(M.fire, f(36, -7, 146 + 26 * ((q.spark * 2) % 1)), [.05, .08, .05], { detail: 1, heat: 1 });
    // ---- barki: garby skorupy, pałąki, rurka od barku do kotła
    rock(M.dark, P(672, 388, 20), [92 * K, 84 * K, 92 * K], { detail: 4, jit: .06, seed: 21 }); crust([672, 388, 20], [92, 84, 92], [[-70, 42, 30, 26], [-30, 58, 34, 24, M.iron, .08], [15, 52, 30, 24], [-52, 12, 34, 32, M.iron, .08], [-10, 20, 38, 32, M.dark, .09], [30, 14, 26, 34, M.iron], [-32, -22, 34, 28], [10, -28, 34, 26, M.iron], [-78, -8, 26, 34], [48, 48, 24, 22]], 400);
    rock(M.dark, P(1092, 400, 0), [84 * K, 86 * K, 86 * K], { detail: 4, jit: .05, seed: 22 }); crust([1092, 400, 0], [84, 86, 86], [[60, 44, 30, 26, M.iron], [20, 56, 32, 24, M.plate, .07], [-20, 40, 26, 24], [50, 10, 32, 32, M.plate, .08], [10, 14, 36, 32, M.iron, .08], [-28, 0, 26, 32], [30, -26, 34, 28, M.iron], [70, -20, 26, 32]], 420);
    const X = V(0, 0, 1); const stub = ([x, y, z, r], j) => lathe(M.trim, P(x, y + r, z), D(.1 * (j % 3 - 1), -1, .1), k([[r + 3, 0], [r + 3, r * .6], [r, r * .7], [r, r * 1.6], [r * .6, r * 1.9], [0, r * 1.9]]), { up: X, nv: 20 });
    [[632, 330, 0, 13], [648, 322, 40, 10], [1050, 296, -20, 16], [1030, 284, 10, 10], [690, 312, 30, 12]].forEach(stub);
    torus(M.pipe, P(566, 372, -20), D(.25, 0, 1), 29 * K, 10 * K, { heat: .12 }); torus(M.pipe, P(1132, 354, -30), D(-.3, 0, 1), 20 * K, 8 * K, { heat: .12 }); tube(M.pipe, Q([[1138, 392, 10, 9], [1172, 404, 14, 9], [1190, 430, 10, 9], [1180, 456, 0, 9], [1158, 466, -10, 9]]), { heat: .1 });
    tube(M.pipe, Q([[642, 470, 40, 12], [636, 512, 52, 12], [652, 546, 60, 12], [688, 556, 70, 12], [712, 552, 74, 12]]), { heat: .3 }); [[641, 484, 44, 0, 1], [692, 556, 71, 1, 0]].forEach(([x, y, z, a, b]) => torus(M.trim, P(x, y, z), D(a, b, .1), 13.5 * K, .06, {}));
    free(F_.head, P(822, 300, 150), () => { head(); stub([774, 224, 190, 9], 4); });
    arm([668, 400], [548, 478], [-.42, .56, .72], [505, 548], [463, 627], [-.28, .70, .66], [462, 716], q.armN, q.elbN, q.whN, 1, 30, q.upN, q.benN, F_.armN);
    arm([1098, 410], [1180, 478], [.40, .60, .69], [1214, 552], [1271, 657], [.32, .68, .66], [1322, 764], q.armF, q.elbF, q.whF, -1, 0, q.upF, q.benF, F_.armF);
  }
  // ---------- głowa: rogaty łeb wtopiony w kocioł, spojrzenie w stronę marszu
  function head() { group(rot(P(830, 320), q.head[0], V(0, 1, 0)).multiply(rot(P(830, 320), -q.head[1])), () => {
    const H = (m, x, y, z, r, s, o = {}) => rock(m, P(x, y, z), r.map((v) => v * K), { detail: 3, jit: .06, seed: s, ...o });
    H(M.dark, 822, 288, 150, [70, 62, 60], 50, { jit: .09 });
    // rogi: łukowe, z okuciem u nasady
    const horn = (r, o) => tube(M.horn, Q(r), { nv: 16, bump: .10, ...o });
    horn([[778, 286, 150, 30], [738, 262, 150, 27], [702, 236, 150, 24], [683, 200, 148, 20], [688, 164, 146, 15], [706, 138, 144, 8], [730, 124, 142, 1.5]], { nu: 60 }); torus(M.trim, P(697, 230, 150), D(-.7, -.75, 0), 25 * K, .10, {}); torus(M.trim, P(748, 268, 150), D(-.85, -.5, 0), 30 * K, .10, {});
    horn([[813, 294, 238, 9], [808, 262, 242, 13], [806, 226, 240, 13], [803, 193, 236, 9], [794, 162, 230, 1.5]]);
    horn([[962, 292, 126, 24], [982, 258, 126, 21], [1000, 230, 124, 16], [1013, 208, 122, 9], [1023, 188, 120, 1.5]]); torus(M.trim, P(974, 272, 126), D(.5, -.85, 0), 24 * K, .09, {});
    // twarz wycięta z blach wg ilustracji: czoło, brew dalsza, listwa policzka, nos, policzek dalszy
    const X = V(0, 0, 1), pl = (m, L, o) => plate(m, L.map((p) => P(...p)), o);
    pl(M.iron, [[897, 232, 178], [872, 218, 184], [848, 214, 192], [820, 219, 206], [816, 248, 226], [823, 298, 246], [838, 284, 238], [866, 265, 226], [890, 257, 204]], { bump: .10, bias: .06 }); pl(M.plate, [[884, 240, 206], [858, 228, 212], [838, 238, 224], [846, 258, 232], [866, 254, 226]], { bump: .05, bias: .02 });
    pl(M.iron, [[812, 222, 210], [788, 228, 204], [768, 246, 188], [766, 276, 192], [785, 286, 212], [801, 294, 232], [812, 298, 240]], { bump: .08, bias: -.04 });
    pl(M.face, [[908, 262, 188], [890, 264, 206], [874, 280, 222], [842, 312, 236], [836, 330, 236], [858, 322, 230], [890, 298, 210], [904, 280, 196]], { bump: .10, bias: .04 }); pl(M.face, [[836, 300, 238], [822, 292, 250], [812, 302, 248], [815, 326, 246], [823, 340, 240], [829, 318, 246]], { bump: .10, bias: .08 }); pl(M.face, [[790, 304, 228], [772, 294, 210], [758, 312, 196], [768, 338, 202], [782, 352, 210], [792, 326, 226]], { bump: .09, bias: -.02 });
    // oczodoły i oczy
    H(M.hole, 850, 292, 206, [30, 17, 12], 60, { jit: 0, ax: [D(.8, -.6, 0), D(-.6, -.8, 0), X] }); H(M.hole, 794, 296, 208, [16, 13, 12], 61, { jit: 0, ax: [D(.7, .7, 0), D(.7, -.7, 0), X] });
    const eye = (r, bias = 0) => plate(M.eye, r.map(([x, y, z]) => P(x, y, z)), { th: .02, bump: .01, heat: 1, bias }); eye([[868, 269, 226], [850, 279, 230], [833, 297, 232], [838, 301, 232], [853, 292, 230]]); eye([[803, 303, 230], [799, 294, 230], [786, 283, 222], [789, 293, 226]]); eye([[861, 303, 233], [848, 312, 238], [852, 314, 238], [862, 307, 234]], -.42);
    H(M.dark, 822, 356, 192, [44, 48, 36], 65, { jit: .14, bias: -.10 }); H(M.hole, 818, 348, 212, [26, 24, 18], 66, { jit: .16 });
    // policzki i szczęka: poszarpane blachy zbiegające w dół w klin
    [[858, 340, 222, 20, 12, .4, .75, M.dark], [842, 362, 226, 15, 15, .3, .9, M.iron], [782, 330, 214, 13, 18, -.6, -.5, M.iron], [792, 354, 220, 12, 17, -.4, -.6, M.dark], [806, 378, 226, 10, 18, -.2, -.2, M.dark], [824, 392, 230, 10, 24, 0, .1, M.iron], [838, 386, 226, 9, 18, .2, .3, M.dark], [812, 352, 236, 9, 13, -.1, 0, M.dark], [828, 356, 236, 9, 14, .1, .2, M.dark], [886, 300, 206, 20, 12, .6, .4, M.dark], [768, 306, 200, 14, 16, -.7, -.4, M.dark]].forEach(([x, y, z, w, h, nx, ro, m], j) => shard(m, P(x, y, z), D(nx, .15, 1), w, h, 520 + j, -ro, -.06, .07));
    [[846, 226, 176, 22, 18, 0], [800, 232, 176, 18, 20, .3], [880, 262, 186, 18, 14, -.3], [770, 236, 160, 16, 20, .4], [756, 292, 160, 18, 22, .2], [736, 300, 130, 20, 22, 0]].forEach(([x, y, z, w, h, ro], j) => shard(j % 2 ? M.dark : M.iron, P(x, y, z), D((x - 822) / 90, -.6, .8), w, h, 540 + j, ro, 0, .07)); }); }
  // ---------- ręka: kute ramię, bęben przekładni, koło zaworu na czopie (zamiast dłoni)
  function arm(sh, el, dA, drum, wh, wA, tip, a, b, spin, s, z, up_, ben, fall) { const zs = z + 20, X_ = V(1, 0, 0), SH = P(sh[0], sh[1], zs); free(fall, P(...el, zs), () => group(rot(SH, a * s).multiply(rot(SH, -up_, X_)), () => {
    const A = P(sh[0], sh[1], zs), E = P(el[0], el[1], zs + 30), d = A.clone().sub(E), w = d.clone().normalize(), u = w.clone().cross(V(0, 0, 1)).normalize(), c = A.clone().add(E).multiplyScalar(.5), v = u.clone().cross(w).negate();
    rock(M.dark, c, [60 * K, d.length() / 2 + 40 * K, 58 * K], { detail: 4, jit: .045, seed: 70 + s, ax: [u, w, v] });
    for (let j = 0; j < 34; j++) { const h = 1 - 2 * j / 33, an = (rnd(j * 1.9 + s) - .5) * 2.9, n = u.clone().multiplyScalar(Math.sin(an)).add(V(0, 0, Math.cos(an))).normalize(), t = rnd(j * 4.1 + s * 3); shard(j % 4 === 0 ? M.iron : j % 9 === 4 ? M.plate : M.dark, c.clone().addScaledVector(w, h * d.length() * .55).addScaledVector(n, (56 - 9 * h * h) * K), n, 12 + 14 * t, 15 + 15 * rnd(j + 3), 600 + j + s * 140, rnd(j) * 1.6 - .8 + .5 * s, 0, .07); }
    group(rot(P(...el), b * s).multiply(rot(P(el[0], el[1], zs + 30), -ben, X_)), () => {
      const ax = D(...dA), up = V(0, 1, 0), C = P(drum[0], drum[1], zs + 60), h = (t) => C.clone().addScaledVector(ax, t * K), hot = (v) => Math.max(0, (v.clone().sub(C).dot(ax) / K - 5) / 60) * .55 + .06;
      lathe(M.drum, C, ax, k([[52, -78], [66, -74], [68, -60], [76, -56], [80, -52], [80, -32], [76, -28], [62, -28]]), { dent: .012, seed: s }); rivets(M.trim, h(-28), ax, 71 * K, 16, .05);
      lathe(M.drum, C, ax, k([[62, -28], [60, -10], [58, 2]]), { dent: .012, heat: hot }); lathe(M.trim, C, ax, k([[58, 2], [66, 4], [66, 14], [58, 16]]), { heat: .2 }); lathe(M.drum, C, ax, k([[58, 16], [54, 26], [55, 40]]), { heat: hot, dent: .015 }); lathe(M.trim, C, ax, k([[55, 38], [61, 40], [61, 50], [54, 53], [34, 58], [0, 60]]), { heat: .35 }); rivets(M.trim, h(53), ax, 46 * K, 10, .045);
      tube(M.pipe, Q([[drum[0] - s * 40, drum[1] - 62, zs + 34, 9], [drum[0] - s * 70, drum[1] - 56, zs + 40, 9], [drum[0] - s * 78, drum[1] - 30, zs + 50, 9], [drum[0] - s * 60, drum[1] - 6, zs + 58, 9]]), { heat: .1 });
      // koło: obręcz, 6 szprych, piasta, czop z kurkiem
      const N = D(...wA), W = P(wh[0], wh[1], zs + 132); tube(M.trim, [[...h(56).toArray(), 20 * K], [...W.toArray(), 17 * K]], { heat: .2, nu: 6 }); const [wu, wv] = basis(N, up);
      group(rot(W, spin, N.clone()), () => { torus(M.wheel, W, N, 85 * K, 11 * K, { up, flat: .85, nu: 72, heat: .04 }); for (let j = 0; j < 6; j++) { const g = j / 6 * 6.28319 + .3, e = wu.clone().multiplyScalar(Math.cos(g)).addScaledVector(wv, Math.sin(g)); tube(M.wheel, [[...W.clone().addScaledVector(e, 22 * K).toArray(), 8 * K], [...W.clone().addScaledVector(e, 50 * K).toArray(), 6 * K], [...W.clone().addScaledVector(e, 80 * K).toArray(), 7.5 * K]], { nv: 10, nu: 8, bias: -.06 }); rivet(M.trim, W.clone().addScaledVector(e, 85 * K).addScaledVector(N, 10 * K), .04); } });
      lathe(M.wheel, W, N, k([[31, -12], [33, 6], [27, 14], [20, 16], [18, 26], [24, 28], [24, 38], [15, 41]]), { up, heat: .05, nv: 28 }); rivets(M.trim, W.clone().addScaledVector(N, 15 * K), N, 24 * K, 6, .04, { up });
      const n0 = W.clone().addScaledVector(N, 38 * K), T = P(tip[0], tip[1], zs + 168), j = n0.clone().lerp(T, .55), dT = T.clone().sub(n0).normalize(); tube(M.trim, [[...n0.toArray(), 13 * K], [...j.toArray(), 12 * K], [...T.toArray(), 9 * K]], { nu: 10 }); lathe(M.wheel, j, dT, k([[12, -8], [20, -6], [20, 8], [12, 10]]), { nv: 18 }); lathe(M.wheel, T, dT, k([[9, -14], [16, -12], [16, -2], [8, 2], [5, 9], [0, 10]]), { nv: 16 });
      if (s < 0) tube(M.pipe, [[...n0.clone().addScaledVector(dT, .1).toArray(), 7 * K], ...Q([[1322, 672, zs + 160, 8], [1346, 684, zs + 160, 8], [1340, 712, zs + 164, 8], [1318, 728, zs + 166, 7]])], { nu: 24 }); else box(M.trim, j, [dT.clone().cross(V(0, 0, 1)).normalize(), dT, V(0, 0, 1)], [.36, .07, .07]);
    }); })); }
  return G;
}
