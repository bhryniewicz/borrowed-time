// Główny destylator v4 – postać z ilustracji autora (boss_splash_distiller), od 29.12.2026 PEŁZNIE: płaszcz rozlany po posadzce, kolba leży pod
// garbem i jest wleczona, głowa z dziobem nisko z przodu, dwie ręce na posadzce. Jednostka = 32 px taśmy, podłoga y = 0, przód w prawo.
// Głowa rysowana w px ilustracji (1 px = 0,013 jednostki) i obrócona w przód. build(taśma, klatka) składa figurę z POZY (ruch.js).
import { make, M, at } from './parts.js';
import { pose, tape, TAPES, REST, POSE } from './ruch.js'; export { TAPES, REST, POSE, pose };
const TAU2 = 12.56637, K = .013, S = Math.sin, C = Math.cos, cl01 = (x) => Math.max(0, Math.min(1, x));
export const FLASK = [-1.15, 2.42], RX = 1.56, RY = 2.06, TILT = -.40;   // środek kolby, promienie, przechył szyjki w przód
const SET = .75;   // o tyle cielsko cofa się za ręce (ogon zostaje), żeby ramiona było widać
const SPINE = [[-7.3, .12], [-6.2, .62], [-5.0, 1.75], [-3.9, 3.45], [-2.7, 5.15], [-1.3, 6.15], [.1, 6.15], [1.3, 5.25], [2.5, 3.95], [3.5, 2.5], [4.0, 1.2]];
/** wysokość grzbietu nad punktem x */
const back = (x) => { for (let k = 1; k < SPINE.length; k++) if (x <= SPINE[k][0]) { const a = SPINE[k - 1], b = SPINE[k], t = cl01((x - a[0]) / (b[0] - a[0])); return a[1] + (b[1] - a[1]) * t; } return SPINE.at(-1)[1]; };
export function build(name, i) {
  const q0 = pose(name, i), LAG = tape(name)?.lag ?? 0, G = make(), { ribbon, bone, ball, poly } = G; G.tear = q0.tear;
  // lustro wywaru trzyma poziom, choć kolba leży na ukos
  const q = { ...q0, slosh: q0.slosh - Math.tan(TILT + q0.fr) * .7556 }; G.q = q;
  // osiadanie: materia spada swobodnie o q.fall i układa się w stertę; części sztywne (dziób, dłonie, kołnierz) lecą w całości i przechylają się
  const D = q.fall, eat = q.eat, heap = (x, y, m) => { const c = y * .22 + (.75 * Math.exp(-((x + 1) ** 2) / 12) + .14 * S(x * 3.1 + y * 2.3)) * Math.min(1, y / 2); return m === M.beak || m === M.hose || m === M.collar || (m === M.dark && G.ctl.piv) ? c + ((m === M.hose ? .15 + .42 * Math.max(0, y - 5.4) : .20 + .05 * y) - c) * eat : c * (1 - .7 * eat); };
  const fall = (x, y, z, m) => { const yn = y - D, c = heap(x, y, m), e = .15 * Math.min(1, D), yy = .5 * (yn + c + Math.sqrt((yn - c) ** 2 + e)), k = cl01((yy - yn) / (y + .3)); return [x + .22 * k * S(y * 2.7), D > 0 && y > 0 ? yy : y, z + .3 * k * S(y * 4)]; };
  if (D > 0) G.ctl.post = (x, y, z, m, v) => { if (!v) return fall(x, y, z, m); const o = fall(v[0], v[1], z, m), a = v[2] * q.tumble, c = C(a), s = S(a), dx = x - v[0], dy = y - v[1]; return [o[0] + dx * c - dy * s + (v[3] || 0) * q.tumble, o[1] + dx * s + dy * c + q.hop, z + (v[4] || 0) * q.tumble]; };
  const rigid = (v, f) => { G.ctl.piv = v; f(); G.ctl.piv = null; }, OFF = [0, -50, 0];
  const memo = new Map(), past = (d) => { if (!LAG) return q; const k = Math.round(d * 40); if (!memo.has(k)) memo.set(k, pose(name, i - LAG * k / 40)); return memo.get(k); };
  const rot = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1], co = C(a), s = S(a); return [c[0] + x * co - y * s, c[1] + x * s + y * co, ...p.slice(2)]; };
  // całe ciało: przód (barki) prowadzi, garb i ogon płaszcza czytają pozę sprzed LAG klatek; po grzbiecie idzie fala
  const bend = (x, y) => { const d = cl01((2.4 - x) / 9), g = past(d), h = Math.max(0, y), up = Math.min(1, h / 4);
    return [x - SET * cl01((x + 7.4) / 3.4) + g.dx * (1 - .55 * cl01((-x - 3.5) / 3)) + g.lean * (h / 6) ** 1.4 - g.trail * d * d * 1.2 + q.burst * .25 * S(y * 1.9 + x), y > 0 ? y * (1 - .13 * g.sag) + g.lift * up + g.wave * Math.min(1, h / 2.2) * S(q.ph - d * 6.5 + .8) : y]; };
  const P = (x, y, z = 0) => [...bend(x, y), z];
  let raw = false; const robe = (on) => { raw = on; G.ctl.bend = on ? bend : null; }, R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...(raw ? [x, y] : bend(x, y)), z + dz, l, w]);
  const wv = (k, a = 1) => (u, v) => { const s = S(u * 5 - q.ph + k) * q.amp * a * u * u * 1.6 + q.burst * u * .4 * S(k * 2.4 + v); return [s, Math.abs(s) * .25, .05 * S(u * 7 + k - q.ph)]; };
  let sd = 0; const cl = (m, pts, o = {}) => ribbon(m, pts, { bulge: .3, fold: .1, folds: 2, seed: ++sd, tear: .8, wave: wv(sd), ...o });
  // --- kudły na krawędziach: wąskie klapy z nasadą schowaną pod materią, na zewnątrz wystają same postrzępione końce, zwieszone w dół
  const rags = (T, z, m, L) => L.forEach(([x, y, a, len, w], k) => { const p = T([x, y, z + (k % 4) * .012]), Q = [], dir = C(a) < 0 ? 1 : -1, l = len * (1 + .35 * ((k * .618) % 1)); let c = [p[0], p[1]], A = a + .35 * dir * S(k * 2.7); for (let j = 0; j <= 6; j++) { const e = j / 6, W = w * (1 - e ** 1.5) * (1 + .15 * S(k + j * 2)); Q.push([c[0], Math.max(.06, c[1]), p[2], Math.max(.012, W), Math.max(.012, W * .8)]); A += dir * (.13 + .05 * (k % 3)) + .06 * S(q.ph + k) * q.amp * 6; c = [c[0] + C(A) * l / 6, c[1] + S(A) * l / 6]; }
    ribbon(k % 3 === 1 ? M.back : m, Q, { bulge: .12, fold: .04, folds: 1, seed: 100 + ++sd, tear: .55, nu: 44, nv: 16 }); }), body = (p) => P(...p);
  /** rząd kudłów wzdłuż łamanej: n sztuk, kąt a0→a1 */
  const row = (pts, n, a0, a1, len, w) => Array.from({ length: n }, (_, k) => { const u = (k + .5) / n, c = at(pts, u); return [c[0], c[1], a0 + (a1 - a0) * u, len, w]; });

  // ================= ręce: dłoń stoi tam, gdzie każe poza (posadzka), łokieć dolicza się sam i sterczy w górę =================
  const HS = 1.16;
  const hand = (T, z, curl, side) => { const pt = (x, y, dz = 0) => T([x * HS, y * HS, z + dz]);
    cl(M.hand, [[-.18, .02, .13], [.10, .05, .17], [.36, .06, .24], [.58, .04, .25], [.72, 0, .16]].map(([x, y, w]) => [...pt(x, y), w * HS, w * HS]), { bulge: .24, fold: .05, folds: 2, tear: -1, nu: 40, nv: 20, wave: undefined });
    [[[.50, .16, .125], [.86, .40, .115], [1.20, .34, .10], [1.42, .06, .08]], [[.58, .08, .13], [.98, .24, .115], [1.34, .12, .10], [1.52, -.20, .08]], [[.52, -.04, .125], [.88, .06, .11], [1.14, -.10, .10], [1.24, -.38, .08]], [[.22, -.06, .12], [.46, -.18, .11], [.70, -.28, .09], [.82, -.46, .07]]].forEach((f, k) => { const c0 = f[0], cu = (j) => rot(c0, -curl * j * .42), n = f.length, e = f[n - 1], d = f[n - 2], l = Math.hypot(e[0] - d[0], e[1] - d[1]), ux = (e[0] - d[0]) / l, uy = (e[1] - d[1]) / l, dz = .10 + (k === 1 ? .12 : k === 2 ? .22 : k === 3 ? .30 : 0);
      bone(M.hand, f.map(([x, y, r], j) => { const p = cu(j)([x, y]); return [...pt(p[0], p[1], dz), r * HS]; }), { knuckle: .32, seed: 60 + ++sd, tear: -1 });
      bone(M.claw, [[0, .075], [.13, .062], [.27, .012]].map(([t, r]) => { const p = cu(n - 1)([e[0] + ux * t - .3 * t * t * -uy, e[1] + uy * t - .5 * t * t]); return [...pt(p[0], p[1], dz + .06), r * HS]; }), { seed: 80 + sd, tear: -1, nu: 14 }); }); };
  /** ręka: bark [x, y], nadgarstek z pozy, z – głębia */
  const arm = (sh, wx, wy, wa, curl, z, W) => { const s0 = P(sh[0], sh[1]), L1 = 2.65, L2 = 2.85, dx = wx - s0[0], dy = wy - s0[1], r0 = Math.hypot(dx, dy) || 1, r = Math.min(r0, L1 + L2 - .06), e = [s0[0] + dx / r0 * r, s0[1] + dy / r0 * r], a = Math.atan2(dy, dx), b = Math.acos(Math.max(-1, Math.min(1, (L1 * L1 + r * r - L2 * L2) / (2 * L1 * r)))), el = [s0[0] + C(a + b) * L1, s0[1] + S(a + b) * L1], fa = Math.atan2(e[1] - el[1], e[0] - el[0]);
    const T = (p) => { const c = C(wa), s = S(wa); return [e[0] + p[0] * c - p[1] * s, e[1] + p[0] * s + p[1] * c, ...p.slice(2)]; }, mid = (A, B, u, k = 0) => [A[0] + (B[0] - A[0]) * u - (B[1] - A[1]) * k, A[1] + (B[1] - A[1]) * u + (B[0] - A[0]) * k];
    // zwisający, podarty rękaw: nasada jedzie z ręką, reszta wisi pionowo i ciągnie się po posadzce
    const hang = (p, l, w, dz, m, k) => { const n = 6, Q = []; for (let j = 0; j <= n; j++) { const u = j / n, y = Math.max(.07, p[1] - u * l), low = Math.max(0, u * l - p[1] + .07); Q.push([p[0] - .10 * u * u * l - low * .8 + q.amp * 1.2 * u * S(q.ph + k), y, z + dz, w * (1 - u ** 2.2) + .02, w * (1 - u ** 2.2) * .9 + .02]); } cl(m, Q, { bulge: .2, tear: 1, nu: 60, nv: 20, wave: undefined }); };
    [[s0, el, .55, 2.3, .40, M.back], [s0, el, .85, 1.9, .36, M.cloth], [el, e, .12, 2.2, .38, M.back], [el, e, .34, 1.7, .32, M.cloth], [el, e, .58, 1.2, .24, M.back], [el, e, .80, .75, .16, M.cloth]].forEach(([A, B, u, l, w, m], k) => hang(mid(A, B, u), l * W, w * W, -.35 - .03 * k, m, k * 1.7 + z));
    rigid([e[0], e[1], z > 0 ? .12 : .30], () => hand(T, z + .12, curl, 1));
    const lim = (m, dz, L, o) => cl(m, L.map(([p, w, v = w]) => [p[0], p[1], z + dz, w * W, v * W]), { bulge: .45, fold: .18, folds: 3.4, tear: .4, wave: undefined, ...o });
    lim(M.cloth, -.05, [[mid(s0, el, -.12), .62], [mid(s0, el, .3, .04), .66], [mid(s0, el, .72, .03), .56], [el, .50], [mid(el, e, .14), .34]], {});
    lim(M.cloth, .04, [[mid(el, e, -.10), .30], [mid(el, e, .06, .04), .52], [mid(el, e, .36, .02), .44], [mid(el, e, .70), .32], [mid(el, e, .93), .24], [mid(el, e, 1.03), .09]], { folds: 3.6, tear: .55 });
    lim(M.cape, .32, [[mid(s0, el, .35, .10), .05], [mid(s0, el, .8, .13), .17], [mid(el, e, .12, .13), .20], [mid(el, e, .45, .10), .14], [mid(el, e, .8, .05), .04]], { bulge: .16, fold: .1, tear: .7 });
    rags((p) => p, z - .16, M.cloth, [...row([mid(s0, el, .4, .16), mid(s0, el, .8, .18), el, mid(el, e, .4, .12), mid(el, e, .8, .08)], 7, 2.6 + a * .3, 2.0 + a * .3, .34, .17), ...row([mid(el, e, .3, -.10), mid(el, e, .6, -.08), mid(el, e, .9, -.05)], 4, -1.9, -1.7, .42, .16)]); };
  arm([2.75, 3.1], q.mx, q.my, q.ma, q.mc, -1.55, .84);

  // ================= garb i rozlany płaszcz =================
  robe(true);
  cl(M.back, R(-1.9, ...SPINE.map(([x, y]) => [x, y * .5 + .02, y * .5 + .02])), { bulge: .3, folds: 9, fold: .16, tear: .26, nu: 150, nv: 90, wave: undefined });
  // poły spływają z grzbietu w tył i kładą się na posadzce; im bliżej tyłu, tym dłużej leżą
  const drape = (m, z, x, w, sw, top = 1, o = {}) => { const y = back(x) * top; cl(m, R(z, [x + .25, y, w * .45], [x - .05 * sw, y * .78, w * .85, w * .85, .10], [x - .45 * sw, y * .46, w * 1.05, w * 1.05, .16], [x - 1.05 * sw, y * .17 + .12, w * 1.0, w * 1.0, .18], [x - 1.8 * sw, .20, w * .75, w * .75, .16], [x - 2.7 * sw, .07, w * .4, w * .4, .10]), { bulge: m === M.cape ? .08 : .18, fold: .2, folds: 3.4, tear: 1, wave: wv(sd, .8), ...o }); };
  [[M.back, -1.5, -4.6, .62, .95], [M.back, -1.45, -2.4, .72, 1.05], [M.back, -1.4, -.4, .8, 1.0], [M.back, -1.35, 1.0, .8, .75], [M.back, -1.3, 2.2, .72, .5],
   [M.cloth, -1.1, -5.4, .52, .65], [M.cloth, -1.05, -4.7, .56, .85], [M.cloth, -.95, -3.9, .58, 1.0], [M.cape, -.8, -4.3, .22, .9], [M.cloth, -.7, -3.2, .60, 1.12], [M.cape, -.55, -3.55, .24, 1.08], [M.back, -.45, -2.85, .30, 1.1]].forEach(([m, z, x, w, sw]) => drape(m, z, x, w, sw));
  // pierś między kolbą a rękami
  [[M.back, -.9, 3.3, .62, .25], [M.cloth, -.75, 3.55, .5, -.25], [M.cloth, -.6, 2.9, .62, .62], [M.cloth, -.3, 2.1, .58, .72], [M.cape, -.1, 2.6, .20, .7], [M.cape, -.05, 3.3, .17, .5], [M.back, .0, 1.7, .26, .55]].forEach(([m, z, x, w, sw]) => drape(m, z, x, w, sw, .86));
  // wał rozlanej materii przy posadzce: zgrubienia wędrują w tył
  const roll = (m, z, x0, x1, y, w, k) => cl(m, Array.from({ length: 12 }, (_, j) => { const u = j / 11, x = x0 + (x1 - x0) * u, l = 1 + .30 * S(x * 2.1 + k + q.ph * q.crawl) + .16 * S(x * 4.7 + k * 2 + q.ph * q.crawl), e = Math.min(1, u * 5 + .15, (1 - u) * 5 + .15); return [x, y * (.45 + .55 * l * e), z, w * l * e, w * l * e * .95]; }), { bulge: .34, fold: .14, folds: 2.4, tear: .5, nu: 150, nv: 26, wave: undefined });
  roll(M.back, -.42, 4.1, -7.2, .30, .40, 1); roll(M.cloth, -.2, 3.7, -6.2, .22, .30, 2.4); roll(M.cape, .25, 3.2, -2.2, .10, .15, 4);
  robe(false);
  rags(body, -1.2, M.cloth, [...row(SPINE.slice(1, 6), 13, 2.9, 2.5, .72, .24), ...row([[-7.0, .22], [-6.2, .30], [-5.2, .42], [-4.4, .6]], 9, 3.2, 3.5, 1.0, .22), ...row([[2.9, 1.2], [3.7, .7], [4.1, .3]], 4, -.5, -.15, .55, .22)]);

  // ================= kolba: sama bryła; ciecz, lustro i odbłyski w środku maluje paint.py w układzie szkła (x, y, −1…1) =================
  const FC = P(FLASK[0], FLASK[1], .35), TF = (p) => { const o = rot(FC, TILT + q.fr)(p); o[0] += q.fx; o[1] += q.fy; return o; }, fc = TF(FC);
  const egg = (mat, r, z, off) => { const g = G.sphere(); const pos = [], a = []; for (let k = 0; k < g.p.length; k += 3) { const p = TF([FC[0] + g.p[k] * r[0], FC[1] + g.p[k + 1] * r[1], z + g.p[k + 2] * r[2]]); pos.push(...(off ? OFF : p)); a.push(0, 0, g.p[k] * 1.768, g.p[k + 1] * 2.34); } G.push(pos, g.i, a, mat, {}); };
  egg(M.dark, [RX * 1.075, RY * 1.055, .5], .15, D > 1.5); egg(M.glass, [RX, RY, .3], .35, q.brk);
  /** punkt przy brzegu szkła: kąt (układ kolby, 0 = w prawo, π/2 = szyjka), k – ile promieni od środka */
  const E = (h, k) => TF([FC[0] + C(h) * RX * k, FC[1] + S(h) * RY * k]), rim = (m, z, h0, h1, k, w, o = {}) => cl(m, Array.from({ length: 7 }, (_, j) => { const u = j / 6, h = h0 + (h1 - h0) * u, p = E(h, k + .05 * S(j * 2.2 + sd)), e = Math.max(.14, S(3.1416 * Math.min(.94, Math.max(.05, u))) ** .7); return [p[0], Math.max(.10, p[1]), z, w * e, w * e]; }), { bulge: .18, fold: .17, folds: 3, tear: 1.0, wave: undefined, ...o });
  const edge = (h0, h1, n, off, len, w) => Array.from({ length: n }, (_, k) => { const h = h0 + (h1 - h0) * (k + .5) / n, p = E(h, 1.14); return [p[0], p[1], h + TILT + off, len, w]; });
  rags((p) => p, .68, M.back, [...edge(2.1, 3.3, 5, 2.7, .42, .17), ...edge(.9, -.6, 5, 3.4, .42, .17)]);
  rim(M.cloth, .72, 1.95, 4.1, 1.13, .44); rim(M.cloth, .74, 1.15, -1.25, 1.14, .40); rim(M.cape, .98, 2.15, 3.6, 1.17, .15); rim(M.cape, .98, .85, -.75, 1.18, .13);
  // z dołu kolba tonie w rozlanej materii
  cl(M.cloth, R(1.02, [-3.5, .52, .10], [-2.7, .50, .42, .40], [-1.7, .42, .50, .36], [-.7, .38, .42, .34], [.3, .42, .46, .36], [1.1, .40, .10]), { bulge: .30, fold: .2, folds: 3, tear: .9, wave: undefined });
  cl(M.cape, R(1.36, [-2.9, .80, .05], [-2.2, .76, .15], [-1.4, .66, .13], [-.5, .60, .05]), { bulge: .1, tear: .9, wave: undefined }); cl(M.cape, R(1.34, [-.2, .58, .04], [.3, .66, .12], [.9, .56, .04]), { bulge: .1, tear: .9, wave: undefined });
  cl(M.cloth, R(1.2, [-3.0, 1.75, .06], [-2.55, 1.35, .30], [-1.95, .98, .32], [-1.25, .72, .18], [-.8, .55, .05]), { bulge: .16, fold: .17, folds: 3, tear: 1, wave: undefined });

  // ================= narzutka: gruba warstwa przez garb i barki =================
  cl(M.cloth, R(.30, [-4.2, 2.55, .12, .20], [-3.35, 3.95, .55, .62], [-2.35, 5.15, .66, .72], [-1.2, 5.72, .62, .60], [.1, 5.62, .62, .52], [1.2, 4.80, .80, .56], [2.3, 3.75, .80, .55], [3.2, 2.7, .2]), { bulge: .55, fold: .16, folds: 4, tear: .5, nu: 140, nv: 56 });
  cl(M.cape, R(.80, [-3.7, 3.65, .06], [-2.8, 4.95, .26], [-1.7, 5.72, .30], [-.5, 5.98, .24], [.5, 5.92, .06]), { bulge: .22, fold: .14, folds: 2.8, tear: .8 });
  cl(M.cloth, R(.70, [.2, 5.40, .10], [1.0, 4.60, .42], [1.5, 3.65, .50], [1.65, 2.75, .40], [1.5, 1.9, .10]), { bulge: .24, fold: .15, folds: 3, tear: 1 });
  cl(M.cape, R(.95, [.9, 5.0, .06], [1.5, 4.3, .24], [1.9, 3.5, .20], [2.0, 2.7, .05]), { bulge: .18, fold: .1, tear: .9 });
  cl(M.cloth, R(.62, [-2.0, 5.3, .10], [-2.75, 4.5, .36], [-3.25, 3.45, .40], [-3.55, 2.35, .28], [-3.9, 1.4, .06]), { bulge: .22, fold: .15, folds: 3, tear: 1 }); cl(M.cape, R(.86, [-2.9, 4.55, .05], [-3.35, 3.6, .17], [-3.7, 2.6, .13], [-4.05, 1.7, .04]), { bulge: .14, fold: .08, tear: .9 });
  rags(body, .22, M.cloth, [...row([[-4.0, 3.2], [-3.0, 4.7], [-1.9, 5.8], [-.6, 6.3], [.8, 6.15]], 13, 2.9, 2.3, .50, .22), ...row([[-1.9, 5.05], [-1.2, 5.15], [-.7, 5.2]], 3, -2.2, -1.9, .42, .17)]);

  // ================= bliższa ręka: sięga przed kolbą, zaczepia i podciąga =================
  arm([1.85, 3.35], q.nx, q.ny, q.na, q.nc, 1.25, 1);
  cl(M.cloth, R(1.75, [1.0, 4.6, .10], [1.6, 4.15, .46], [2.25, 3.7, .52], [2.8, 3.25, .16]), { bulge: .34, fold: .16, folds: 3, tear: .9 });

  // ================= głowa: ten sam kudłaty kaptur z dziobem, wysunięty nisko w przód =================
  const H0 = P(2.95, 3.55), HR = -1.02 + q.nod, HZ = .98, hq = (p) => { const x = (p[0] - 870) * K * HZ, y = (250 - p[1]) * K * HZ, c = C(HR), s = S(HR); return [H0[0] + q.hx + x * c - y * s, H0[1] + q.hy + x * s + y * c, ...p.slice(2)]; };
  const ZH = 1.5, hd = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => hq([x, y, ZH + z + dz, l * K * HZ, w * K * HZ]));
  cl(M.cloth, hd(.55, [853, 33, 10, 14], [851, 44, 32, 36], [848, 66, 52, 46], [847, 104, 64, 60], [847, 150, 78, 76], [850, 200, 92, 90], [854, 240, 104, 96], [860, 288, 84, 76], [862, 330, 30]), { bulge: .62, fold: .12, folds: 4, tear: .3, nu: 110, nv: 60, wave: undefined });
  cl(M.void, hd(1.2, [890, 110, 18, 14], [887, 144, 28, 20], [890, 190, 36, 28], [892, 236, 40, 30], [890, 270, 22, 16]), { bulge: .04, fold: 0, tear: .4, wave: undefined });
  // kaptur z nachodzących na siebie, podartych warstw; fałdy biegną od czubka na barki; brzeg otworu
  [[M.cloth, 1.02, [820, 150, 34, 30], [806, 205, 42, 34], [786, 256, 40, 34], [770, 292, 20]], [M.cloth, 1.10, [838, 88, 36, 28], [828, 140, 40, 26], [820, 186, 36, 26], [812, 226, 18]], [M.cloth, 1.18, [848, 36, 14, 16], [842, 66, 38, 34], [838, 104, 38, 28], [834, 142, 18]],
   [M.cape, 1.24, [826, 58, 3], [806, 98, 9], [798, 128, 3]], [M.cape, 1.2, [800, 140, 3], [788, 178, 10], [776, 214, 9], [764, 244, 3]], [M.cape, 1.34, [862, 150, 2], [852, 186, 7], [848, 222, 8], [836, 262, 7], [820, 292, 2]], [M.cloth, 1.2, [908, 126, 5], [922, 172, 11], [936, 214, 14], [944, 252, 12], [940, 286, 3]]]
    .forEach(([m, z, ...r]) => cl(m, hd(z, ...r), { bulge: .12, fold: .08, folds: 2, tear: .95, nu: 70, nv: 30, wave: undefined }));
  const hr = (L) => L.map(([x, y, a, len, w]) => [x, y, a + HR, len * K * HZ, w * K * HZ]), hT = (p) => hq([p[0], p[1], ZH + p[2]]);
  rags(hT, .42, M.cloth, hr([...row([[822, 48], [802, 80], [790, 118], [780, 160], [768, 204], [760, 236]], 10, 3.5, 3.6, 26, 13), ...row([[874, 46], [896, 74], [906, 104]], 3, -.3, -.4, 20, 11), ...row([[918, 160], [930, 200], [938, 240]], 4, -.4, -.4, 22, 12)]));
  // dziób
  const bp = hq([890, 118]); G.ctl.piv = [bp[0], bp[1], .35, .5, .6];
  const bk = (z, ...r) => r.map(([x, y, w]) => hq([x, y, ZH + z, w * K * HZ])); bone(M.beak, bk(1.35, [852, 120, 10], [858, 104, 20], [880, 92, 23], [910, 88, 20], [936, 94, 14], [951, 107, 9], [956, 122, 3]), { seed: 91, tear: -1 });
  cl(M.void, hd(1.62, [866, 112, 10, 8], [874, 122, 17, 18], [878, 134, 15, 15], [880, 144, 7]), { bulge: .02, fold: 0, tear: -1, wave: undefined }); bone(M.beak, bk(1.6, [851, 116, 4], [856, 132, 6], [866, 145, 6.5], [880, 150, 7], [893, 144, 6], [900, 130, 5], [902, 116, 3]), { seed: 92, tear: -1 });
  // --- kołnierz kolby i wąż: z szyjki łukiem nad garbem do kaptura
  const cb = (x, y, z) => { const p = TF([FC[0] + x, FC[1] + RY + y]); return [p[0], p[1], z]; }, cp = cb(0, .3, 1), disc = (m, y, z, rx, ry, rz) => { const g = G.sphere(), pos = [], a = []; for (let k = 0; k < g.p.length; k += 3) { const p = cb(g.p[k] * rx, y + g.p[k + 1] * ry, z + g.p[k + 2] * rz); pos.push(...p); a.push(0, 0, g.p[k] * rx, g.p[k + 1] * ry); } G.push(pos, g.i, a, m, {}); };
  G.ctl.piv = [cp[0], cp[1], .5, .5, 1.2]; disc(M.dark, .10, .95, .80, .19, .5); bone(M.beak, [[...cb(-.24, -.08, .95), .09], [...cb(.24, -.08, .95), .09]], { seed: 93, tear: -1 }); disc(M.collar, .32, 1.35, .80, .17, .6); disc(M.dark, .40, 1.9, .38, .07, .3); G.ctl.piv = null;
  const h1 = hq([806, 168]), c1 = cb(0, .42, 1.95), c2 = cb(.02, 1.0, 1.95), hz = [[c1[0], c1[1]], [c2[0], c2[1]], [c2[0] - .05, c2[1] + .75], [c2[0] + .45, c2[1] + 1.35], [c2[0] + 1.25, c2[1] + 1.40], [h1[0] - .55, h1[1] + .95], [h1[0], h1[1] + .1]].map(([x, y], j) => { const u = j / 6; return [x + q.hose * S(u * 3.14) * .45, y + q.hose * S(u * 6.28) * .22, j === 6 ? 2.2 : 2.35, (.125 + (q.pulse >= 0 ? .085 * Math.exp(-((u - q.pulse) ** 2) * 90) : 0))]; });
  bone(M.hose, hz, { seed: 95, tear: -1, nu: 180 });

  // ================= to, co z niego uchodzi (układ własny części; ukryte leżą pod kadrem) =================
  G.ctl.post = null; const ZF = 4.2;
  // ślina z wywaru: nitka z dzioba, puchnie i urywa się
  const f0 = hq([884, 150]), dl = Math.min(f0[1] - .12, Math.max(0, q.drool)), dry = dl < .06 || D > .3;
  bone(M.stream, [0, .2, .45, .7, .9, 1].map((u, j) => [f0[0] + .05 * S(u * 6 - q.ph * 2) - q.wind * .10 * u * u * dl, dry ? -50 : f0[1] - dl * u, ZF, [.10, .075, .055, .05, .08, .12][j] * Math.max(.05, q.flow)]), { seed: 94, tear: -1 });
  // para: kłęby z nieszczelnego węża i spod kołnierza
  const cr0 = at(hz, .45), cr1 = cb(.7, .3, 1);
  for (let k = 0; k < 10; k++) { const u = (((q.vap + k / 10) % 1) + 1) % 1, o = k % 2 ? cr1 : cr0, w = Math.max(0, q.steam - 1.05) * (k % 2 ? .8 : 1), r = (.08 + .34 * u ** .7) * w * Math.min(1, u * 9), dn = fall(o[0], o[1], 0, 0);
    G.blob(M.steam, r < .02 ? OFF : [(D > 0 ? dn[0] : o[0]) + (k % 2 ? .35 : .22) * u + .16 * S(u * 7 + k * 1.9) * u - q.wind * u * u, (D > 0 ? dn[1] : o[1]) + (k % 2 ? 1.0 : 1.35) * u * q.jetv, ZF + k * .02], [r * 1.12, r, .2], { seed: u, nom: .6 }); }
  [[cr0, 1.6, .13], [at(hz, .16), 1.2, .10], [at(hz, .72), 1.2, .09]].forEach(([o, H, w], k) => { const d = D > 0 ? fall(o[0], o[1], 0, 0) : o; bone(M.steam, Array.from({ length: 24 }, (_, j) => { const e = j / 23; return [d[0] + (.06 + .30 * e) * S(e * 7.5 - q.vap * TAU2 + k * 2.1) * Math.min(1, e * 4) - q.wind * e * e, d[1] + H * e * (.75 + .25 * q.steam), ZF + .02 * k, w * (.35 + 1.1 * e) * Math.min(1, (1 - e) * 3, e * 8 + .4) * Math.min(1.7, q.steam) * Math.max(0, .42 + .75 * S(e * 8.5 - q.vap * TAU2 * 1.5 + k * 1.7))]; }), { seed: -1, tear: 0, nu: 130 }); });
  // chlust: struga wyrzucona z dzioba łukiem w przód; głowa `jet`, ogon `jetT`
  const J = [f0[0] + .1, f0[1]], Z = [q.jx, .25], jp = (s) => [J[0] + (Z[0] - J[0]) * s, J[1] + 1.9 * s - (J[1] + 1.9 - Z[1]) * s * s], on = q.jet > q.jetT + .02;
  bone(M.stream, Array.from({ length: 15 }, (_, j) => { const w = j / 14, s = q.jetT + (q.jet - q.jetT) * w, p = jp(s), e = Math.min(1, w * 6 + .2, (1 - w) * 5 + .3), l = S(j * 2.4 - q.ph * 5) * .5 + S(j * 1.3 + q.ph * 3) * .5; return on ? [p[0] + .09 * s * S(j * 1.7 + q.ph * 4), p[1] + .10 * s * l, ZF, (.11 + .08 * s) * (1 + .75 * l) * e] : [j * .01, -50, 0, .012]; }), { seed: 96, tear: 0, nu: 150 });
  bone(M.stream, Array.from({ length: 9 }, (_, j) => { const w = j / 8, s = q.jetT + (q.jet - q.jetT) * (.12 + .8 * w), p = jp(s); return on ? [p[0] + .1, p[1] + .10 + .55 * w * S(w * 3 + 1), ZF - .05, (.025 + .085 * S(j * 1.9 + q.ph * 2) ** 2) * Math.min(1, w * 4 + .1, (1 - w) * 4 + .1)] : [j * .01, -50, 0, .012]; }), { seed: 97, tear: 0, nu: 90 });
  for (let k = 0; k < 34; k++) { const d = q.drops[k]; G.blob(k < 17 ? M.stream : M.brew, d && d[2] > .02 ? [d[0], d[1], d[5] ?? ZF + .1] : OFF, d ? [d[2] * (d[3] || 1), d[2] * (d[4] || 1), .1] : [.1, .1, .1], { seed: 0, nom: .3 }); }
  // ślad na posadzce: smugi szlamu i wywaru zostają w miejscu, więc względem ciała uciekają w tył
  for (let k = 0; k < 7; k++) { const d = q.smear[k]; G.pool(k < 4 ? M.dark : M.pool, d ? [d[0], d[1], d[4] ?? -2.2 + k * .02] : OFF, d ? d[2] : .3, d ? d[3] : .05, k * 1.7); }
  // wylany wywar: strugi z brzucha i kałuża
  [[-.55, .9], [.05, 1.15], [.62, .75]].forEach(([x, w], j) => { const t = fall(fc[0] + x, fc[1] - .8 + j * .2, 0, 0), r = .30 * w * q.pour; bone(M.brew, Array.from({ length: 13 }, (_, n) => { const e = n / 12; return r > .02 ? [t[0] + x * .8 * e * e + .13 * S(e * 6.5 - q.ph * 4 + j * 2.2), t[1] + (.12 - t[1]) * e * q.pourL, ZF - .3, r * (.42 + .35 * e + .38 * S(e * 11 - q.ph * 5 + j * 1.7) * (1 - .5 * e) + .8 * Math.max(0, e - .84) * 6)] : [n * .01, -50, 0, .012]; }), { nu: 90, seed: 98 + j, tear: 0 }); });
  G.pool(M.pool, q.pud > .05 ? [fc[0] * .5 - .2, -.02, ZF - .4] : OFF, q.pud, .085 * q.pud + .05, 1); G.pool(M.stream, q.pudR > .05 ? [q.jx - .1, .12, ZF - .2] : OFF, q.pudR, .14 * q.pudR + .03, 4);
  // odłamki kolby
  for (let k = 0; k < 16; k++) { const d = q.shard[k], z = .22 + .2 * ((k * .618) % 1), h = (j) => z * (.7 + .5 * ((k * .37 + j * .29) % 1)); poly(M.shard, [[-h(0), -h(1) * .5], [h(2), -h(3) * .7], [h(4) * .6, h(5) * .8], [-h(6) * .4, h(7)]], d ? [d[0], d[1], ZF + .2] : OFF, { rz: d ? d[2] : 0, th: .04, bev: 0, seed: k }); }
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
