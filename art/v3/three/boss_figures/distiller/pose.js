// Pozy bossa 5: jednostka = 100 px ilustracji, y w górę, x w prawo (w grze: kierunek marszu). Fazy 0–1.
const S = Math.sin, C = Math.cos, TAU = Math.PI * 2;
const mix = (a, b, t) => a + (b - a) * t, v = (...a) => a;
const mv = (a, b, t) => a.map((x, i) => mix(x, b[i], t));
export const COUNT = { idle: 8, walk: 16, attack: 9, hit: 4, die: 12 };
const STEP = 0.76, STANCE = 0.62, LIFT = 0.36;  // zasięg stopy, część cyklu na posadzce
export const LOOP_UNITS = 2 * STEP / STANCE;

function base() {
  return { root: v(0, 0, 0), bend: 0, yaw: 0.36, squash: 1, spread: 0, hem: v(0, 0), hood: v(0, 0, 0),
    L: [v(-1.55, 5.55, 0.1), v(-2.75, 4.75, 0.45), v(-3.35, 6.1, 0.9), v(-3.4, 7.05, 1.1)],
    R: [v(1.65, 5.3, -0.2), v(2.65, 3.95, 0.1), v(3.35, 3.0, 0.65), v(3.85, 2.2, 0.95)],
    curl: v(0.26, 0.45), sleeve: v(-2.95, 2.55, 0.3), foot: [v(-0.75, 0, 0), v(0.75, 0, 0)], glass: v(0.28, 0, 0.8, 0), t: 0 };
}
// barki i kaptur jadą z tułowiem
function carry(p, dx, dy, tilt = 0) {
  p.root[0] += dx; p.root[1] += dy; p.root[2] += tilt;
  for (const k of ['L', 'R']) p[k] = p[k].map((a) => {
    const c = C(tilt), s = S(tilt); return v(a[0] * c + a[1] * s + dx, -a[0] * s + a[1] * c + dy, a[2]); });
  const c = C(tilt), s = S(tilt), a = p.sleeve; p.sleeve = v(a[0] * c + a[1] * s + dx, a[1] * c - a[0] * s * 0.3 + dy, a[2]);
}
const POSE = {
  idle(u) {
    const p = base(), a = u * TAU;
    p.squash = 1 + 0.008 * S(a);
    carry(p, 0.05 * S(a), 0.05 * S(a));
    p.hood = v(0.05 * S(a - 0.7), 0.03 * S(a - 0.7), 0.03 * S(a - 0.7));
    p.L[3][0] += 0.12 * S(a - 1.2); p.L[2][1] += 0.08 * S(a - 0.6); p.R[3][1] += 0.1 * S(a - 1);
    p.curl = v(0.26 + 0.12 * S(a - 1), 0.45 + 0.12 * S(a + 0.6));
    p.glass = v(0.28, 0.05 * S(a - 1), 0.82 + 0.12 * S(a), 0);
    p.sleeve[0] += 0.08 * S(a - 1.4); p.hem = v(0.03 * S(a - 1), a);
    return p;
  },
  // ciężki, kołyszący chód: ciało opada przy podparciu, przenosi się nad stopę, płyn w kolbie spóźnia się o ćwierć kroku
  walk(u) {
    const p = base(), a = u * TAU;
    p.foot = [0, 0.5].map((o) => {
      const f = (u + o) % 1;
      if (f < STANCE) { const k = f / STANCE; return v(mix(STEP, -STEP, k), 0, k < 0.12 ? 0.3 * (1 - k / 0.12) : k > 0.82 ? -0.5 * (k - 0.82) / 0.18 : 0); }
      const k = (f - STANCE) / (1 - STANCE), e = k * k * (3 - 2 * k);
      return v(mix(-STEP, STEP, e), LIFT * S(Math.PI * k), mix(-0.5, 0.3, e));
    });
    const drop = -0.13 * C(2 * (a - 0.45)), side = S(a + 0.7);
    carry(p, 0.12 * S(2 * a - 0.6), drop - 0.05, 0.05 + 0.035 * side);
    p.bend = 0.28 + 0.1 * S(2 * a - 0.5);
    p.yaw = 0.42 + 0.1 * S(a);
    p.hood = v(0.12 + 0.05 * S(2 * a - 1.6), -0.06 + 0.05 * C(2 * a - 1.2), 0.07 + 0.05 * S(2 * a - 1.8));
    const sw = S(a - 0.4);
    p.R[1][0] += 0.22 * sw; p.R[2][0] += 0.5 * sw; p.R[2][1] += 0.12 * Math.abs(sw); p.R[3][0] += 0.62 * S(a - 0.8); p.R[3][1] += 0.16 * S(a - 1.2);
    p.L[1][1] += 0.1 * S(2 * a - 0.8); p.L[2][0] += 0.2 * S(a - 0.9); p.L[2][1] += 0.16 * S(2 * a - 1.1); p.L[3][0] += 0.34 * S(a - 1.3); p.L[3][1] += 0.18 * S(2 * a - 1.5);
    p.curl = v(0.26 + 0.1 * S(2 * a), 0.45);
    p.sleeve[0] += -0.3 + 0.3 * S(a - 1.6); p.sleeve[1] += 0.12 * S(2 * a - 2);
    p.hem = v(-0.28 - 0.16 * S(2 * a - 0.3), a);
    p.glass = v(0.28 + 0.03 * S(2 * a), 0.2 * S(2 * a - 1.9) , 0.8 + 0.1 * S(2 * a), 0);
    return p;
  },
  // zamach: cofa się i zbiera blask, potem uniesiona dłoń spada po łuku w stronę celu, kolba chlusta światłem
  attack(u, i) {
    const p = base();
    //          0    1     2     3     4(hit) 5    6     7    8
    const lean = [0, -0.05, -0.1, -0.12, 0.17, 0.2, 0.15, 0.08, 0.02][i], dx = [0, -0.15, -0.35, -0.42, 0.6, 0.7, 0.55, 0.3, 0.08][i];
    const dy = [0, 0.03, 0.1, 0.12, -0.35, -0.42, -0.3, -0.14, -0.03][i], gl = [0.8, 0.95, 1.2, 1.45, 1.7, 1.35, 1.05, 0.9, 0.82][i];
    const EL = [[-2.75, 4.75, 0.45], [-2.8, 5.1, 0.5], [-2.7, 6.2, 0.6], [-2.4, 6.7, 0.7], [1.1, 6.0, 1.9], [1.3, 5.2, 1.9], [0.9, 5.0, 1.9], [-1.6, 4.7, 1.3], [-2.6, 4.7, 0.6]][i];
    const WR = [[-3.35, 6.1, 0.9], [-3.4, 6.5, 0.9], [-3.1, 7.7, 0.9], [-2.7, 8.3, 1.0], [2.9, 5.5, 2.2], [3.1, 4.2, 2.1], [2.6, 4.0, 2.1], [-1.4, 5.0, 2.0], [-3.1, 5.9, 1.1]][i];
    const TI = [[-3.4, 7.05, 1.1], [-3.5, 7.5, 1.1], [-3.4, 8.7, 1.1], [-3.0, 9.3, 1.2], [3.9, 4.9, 2.3], [3.9, 3.3, 2.2], [3.3, 3.1, 2.2], [-0.7, 5.6, 2.2], [-3.1, 6.9, 1.3]][i];
    p.L = [v(...[[-1.55, 5.55, 0.1], [-1.55, 5.6, 0.1], [-1.5, 5.8, 0.2], [-1.35, 5.95, 0.3], [-0.5, 5.6, 0.9], [-0.5, 5.4, 0.9], [-0.7, 5.4, 0.8], [-1.2, 5.5, 0.4], [-1.5, 5.55, 0.1]][i]), v(...EL), v(...WR), v(...TI)];
    if (i > 3 && i < 7) p.L.forEach((a) => { a[2] += 0.75; });  // ramię przed kołnierzem kolby, nie przez niego
    const back = [0, 0.1, 0.35, 0.45, -0.5, -0.6, -0.4, -0.2, 0][i];
    p.R[1][0] += back * 0.3; p.R[2][0] += back * 0.6; p.R[2][1] += Math.abs(back) * 0.5; p.R[3][0] += back * 0.8; p.R[3][1] += Math.abs(back) * 0.7;
    p.sleeve = v(mix(EL[0], WR[0], 0.3) - [0, 0.1, 0.3, 0.5, 1.5, 0.6, 0, -0.2, 0.1][i], EL[1] - [2.2, 2.2, 2.2, 2.1, 1.3, 1.9, 2.1, 2.2, 2.2][i], EL[2]);
    p.curl = v([0.26, 0.2, 0.12, 0.08, 0.3, 0.7, 0.7, 0.5, 0.32][i], 0.48);
    p.foot = [v(-0.85, 0, 0), v(0.75 + [0, 0, 0.05, 0.15, 0.55, 0.55, 0.45, 0.25, 0.05][i], [0, 0, 0.1, 0.32, 0, 0, 0, 0.06, 0][i], i === 3 ? 0.25 : 0)];
    p.bend = lean * 3; p.hood = v(lean * 1.4, -Math.abs(lean) * 0.5, lean * 1.6);
    p.hem = v([0, 0.05, 0.1, 0.12, -0.45, -0.2, 0, 0.05, 0][i], i * 0.5);
    p.glass = v(0.28, [0, 0.1, 0.22, 0.25, -0.42, -0.2, 0.2, 0.1, 0][i], gl, 0);
    p.yaw = [0.36, 0.3, 0.2, 0.15, 0.62, 0.66, 0.6, 0.48, 0.38][i];
    carry(p, dx, dy, lean * 0.6);
    return p;
  },
  hit(u, i) {
    const p = base(), k = [1, 0.75, 0.35, 0.1][i];
    p.L[2] = mv(p.L[2], v(-2.6, 5.9, 1.5), k); p.L[3] = mv(p.L[3], v(-1.8, 6.4, 1.8), k);
    p.R[2] = mv(p.R[2], v(2.6, 3.2, 1.6), k); p.R[3] = mv(p.R[3], v(1.9, 3.5, 2.1), k);
    p.bend = -0.45 * k; p.hood = v(-0.35 * k, -0.05 * k, -0.24 * k); p.hem = v(0.25 * k, 0);
    p.glass = v(0.28, [0.38, -0.25, 0.14, -0.05][i], 0.8 + 0.7 * k, 0); p.curl = v(0.26 - 0.16 * k, 0.45 - 0.3 * k);
    carry(p, -0.35 * k, -0.12 * k, -0.06 * k);
    return p;
  },
  // kolba pęka (4), płyn wylewa się, płaszcz bez wsparcia siada w stertę i rozchodzi się w mgłę (maluj.py)
  die(u, i) {
    const p = base();
    const cr = [0.3, 0.55, 0.8, 0.95, 1, 1, 1, 1, 1, 1, 1, 1][i];
    const sq = [1, 0.99, 0.97, 0.95, 0.88, 0.74, 0.58, 0.46, 0.39, 0.36, 0.35, 0.34][i], lean = [-0.05, -0.08, -0.06, 0.02, 0.08, 0.1, 0.12, 0.13, 0.13, 0.13, 0.13, 0.13][i];
    const k = Math.min(1, i / 3), f = Math.max(0, Math.min(1, (i - 3) / 5));
    // obie dłonie łapią kolbę, potem opadają
    const gL = [v(-1.55, 5.55, 0.1), v(-2.5, 4.4, 1.0), v(-1.2, 4.0, 2.6), v(-0.5, 4.3, 2.8)], gR = [v(1.65, 5.3, -0.2), v(2.7, 4.2, 0.9), v(2.0, 3.5, 2.3), v(1.4, 3.9, 2.6)];
    p.L = p.L.map((a, j) => mv(a, gL[j], k)); p.R = p.R.map((a, j) => mv(a, gR[j], k));
    const dL = [v(-1.5, 5.4, 0.2), v(-2.7, 3.2, 0.9), v(-3.2, 1.6, 1.4), v(-3.9, 1.0, 1.5)], dR = [v(1.6, 5.2, 0.1), v(2.7, 3.0, 0.9), v(3.4, 1.5, 1.4), v(4.1, 0.9, 1.5)];
    p.L = p.L.map((a, j) => mv(a, dL[j], f)); p.R = p.R.map((a, j) => mv(a, dR[j], f));
    const fy = (a, j) => v(a[0] * (1 + 0.1 * f), Math.max(0.3, a[1] * sq + (j > 1 ? 0.1 : 0)), a[2]);
    p.L = p.L.map(fy); p.R = p.R.map(fy); p.sleeve = v(p.L[1][0] - 0.2, Math.max(0.3, p.L[1][1] - 2 * sq), 0.6);
    p.squash = sq; p.spread = 0.95 * f; p.bend = lean * (2 + 5 * f); p.hood = v(0.5 * f, -2.3 * f, 0.1 * k + 0.5 * f);
    p.root = v(0, 0, 0); p.glass = v([0.28, 0.25, 0.15, -0.05, -0.5, -0.9, -1, -1, -1, -1, -1, -1][i], [0.2, -0.2, 0.15, -0.1, 0, 0, 0, 0, 0, 0, 0, 0][i], [1, 1.2, 1.5, 1.8, 1, 0, 0, 0, 0, 0, 0, 0][i], cr);
    p.curl = v(0.6, 0.6);
    return p;
  },
};
export function pose(state, i) {
  const p = POSE[state](i / COUNT[state], i);
  p.t = i / COUNT[state];
  p.foot = p.foot.map((f) => v(f[0], f[1] + 0.9 * Math.max(0, S(-f[2])), f[2]));  // pięta w górze, czubek zostaje na posadzce
  const hipY = 3.3 + p.root[1];
  p.knee = p.foot.map((f, j) => { const hx = p.root[0] + (j ? 0.35 : -0.35), ax = f[0], ay = f[1] + 0.4;
    const mx = (hx + ax) / 2, my = (hipY + ay) / 2, dx = ax - hx, L = Math.hypot(dx, hipY - ay), b = Math.sqrt(Math.max(0, 1.72 ** 2 - (L / 2) ** 2));
    return v(mx + b * (hipY - ay) / L * 0.9, (my + b * dx / L) * p.squash, j ? 0.9 : 0.1); });
  return p;
}
