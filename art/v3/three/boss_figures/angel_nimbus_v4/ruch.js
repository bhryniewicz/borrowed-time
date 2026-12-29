// Ruch anioła NIMB: pose(taśma, chwila w klatkach, także ułamkowa) -> pola POZY dla figure.js. Jednostka = 32 px taśmy, kąty skrzydeł w stopniach.
// Wszystkim rządzi machnięcie `beat(u)`: u = 0 skrzydła w górze, 0..DN uderzenie w dół (szybkie), DN..1 powrót (wolny, skrzydło złożone, lotki krawędzią).
// Łokieć, nadgarstek i lotki czytają machnięcie coraz później, więc przez skrzydło idzie fala od barku do końcówek. Szata czyta pozę sprzed `lag` klatek,
// łańcuchy liczy wahadło z przyspieszenia miejsca, w którym wiszą (sim).
const TAU = 6.28319, S = Math.sin, C = Math.cos, RD = Math.PI / 180, DN = .42; const cl = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), sm = (x) => { x = cl(x); return x * x * (3 - 2 * x); };
export const POSE = {
  a: { ph: 1.2, amp: .10, lift: 0, lean: 0, trail: .25, dx: 0, tear: 1.1, thin: 0,
    a1: 30, a2: 60, a3: 26, fan: 110, open: 1, bow: 0, asym: -5, brkL: 0, brkR: 0, reach: 1,   // skrzydła, stopnie
    arm: 0, staff: 0, head: 0, bob: 0, halo: .12, gears: 0, chL: 0, chR: 0, chL2: 0, chR2: 0, chS: 0, bolt: .8, bseed: 3, pulse: 1, strike: 0, sseed: 0 },
};
const LAST = { fall: 0, T: -1, cry: 1 };   // śmierć: zapadanie szaty 0..1, czas w klatkach dla urwanych części, światło kryształu i oczu
const EX = { live: 0, rip: 0, burst: 0, dis: 0, dim: 1, aura: 1, ...LAST };
// n klatek, fps, pętla, klatka zdarzenia, opóźnienie szaty w klatkach
export const TAPES = [
  { name: 'idle', frames: 24, fps: 13, loop: true, hit: null, lag: 4 }, { name: 'walk', frames: 24, fps: 18, loop: true, hit: null, lag: 5 },
  { name: 'attack', frames: 20, fps: 16, loop: false, hit: 11, lag: 3 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0, lag: 2 }, { name: 'die', frames: 28, fps: 14, loop: false, hit: 13, lag: 2 }];
export const REST = ['a', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
/** machnięcie: 1 = w górze, -1 = w dole; v – prędkość (ujemna w uderzeniu) */
const beat = (u) => { u = ((u % 1) + 1) % 1; return C(u < DN ? Math.PI * u / DN : Math.PI * (1 + (u - DN) / (1 - DN))); }, vel = (u) => (beat(u + .01) - beat(u - .01)) / .02 / 7.5;
/** skrzydła i unoszenie z chwili machnięcia u i siły k */
const flap = (u, k = 1) => { const f1 = beat(u), f2 = beat(u - .07), f3 = beat(u - .17), v = vel(u - .10), dn = cl(-v), up = cl(v * 1.35);
  return { a1: 25 + 21 * k * f1, a2: 38 + 32 * k * f2 + 10 * up, a3: 12 + 44 * k * f3 - 12 * up, fan: 104 + 10 * dn - 26 * up, open: 1 - .55 * up, bow: 20 * k * -vel(u - .2), reach: 1 - .10 * up + .03 * dn, lift: .56 + .42 * k * S(TAU * (u - .30)), asym: -4 + 2 * S(TAU * (u - .1)) }; };
/** klucze [[klatka, pola]]: pole przechodzi łagodnie do następnego klucza, w którym występuje */
const keys = (base, K, t) => { const o = { ...base }; for (const f of new Set(K.flatMap((k) => Object.keys(k[1])))) { let p = [0, base[f]], v = null; for (const k of K) { if (!(f in k[1])) continue; if (t <= k[0]) { v = p[1] + (k[1][f] - p[1]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = [k[0], k[1][f]]; } o[f] = v ?? p[1]; } return o; };
const line = (K, t) => { for (let i = 1; i < K.length; i++) if (t <= K[i][0]) return K[i - 1][1] + (K[i][1] - K[i - 1][1]) * cl((t - K[i - 1][0]) / (K[i][0] - K[i - 1][0])); return K[K.length - 1][1]; };
const crackle = (i, b = .55) => [.25, .8, .55, 0, .7, 1, .3, 0, .6, .9, .4, 0][((i % 12) + 12) % 12] * b / .55;
const base = {
  idle: (t) => { const u = t / 24, h = u * TAU, i = Math.floor(t / 2); return { ...EX, ...POSE.a, ...flap(u), live: 1, ph: 1.2 + h, amp: .16, dx: .10 * S(h - .6), lean: .10 * S(h - 1.2), trail: .30 + .16 * S(h + .6),
    halo: .12 + h / 6, gears: u, head: .03 * S(h - 2), bob: .07 * S(h - 3.1), arm: .07 * S(h - 2.6), staff: .06 * S(h - 3.4), bseed: i, bolt: crackle(i), pulse: 1 + .28 * S(h * 2 - .8) }; },
  walk: (t) => { const u = t / 24, h = u * TAU, i = Math.floor(t / 2), b = flap(u, 1.18); return { ...EX, ...POSE.a, ...b, lift: b.lift + .10, live: 1, ph: 1.2 + h, amp: .22, dx: .30 + .34 * S(h - .5), lean: 1.55 + .30 * S(h - .6), trail: 1.55 + .45 * S(h - .2), asym: 3,
    halo: .12 - h / 6 * 2, gears: 2 * u, head: -.08 + .05 * S(h - 1.8), bob: .10 * S(h - 3), arm: -.10 + .12 * S(h - 2.4), staff: .16 + .10 * S(h - 3.2), bseed: i, bolt: crackle(i + 3), pulse: 1 + .28 * S(h * 2 - .8) }; },
  // laska w górę razem ze skrzydłami, zawis z ładującym się piorunem, uderzenie skrzydeł i laski w przód-dół; piorun bije w posadzkę
  attack: (t) => { const u = line([[0, -.30], [5.5, -.02], [7.5, .05], [11, .40], [13, .50], [20, 1.0]], t), h = u * TAU, b = flap(u, 1.25), i = Math.floor(t), m = base.idle(0);
    const q = keys({ ...m, arm: 0, staff: 0, dx: 0, lean: .1, trail: .3, head: 0, bob: 0, up: 0 }, [[5.5, { arm: 1.12, staff: .42, dx: -.55, lean: -.75, trail: -.15, head: .10, bob: .08, up: .22 }], [7.8, { arm: 1.22, staff: .55, dx: -.70, lean: -.90, up: .28 }], [11, { arm: .12, staff: -.24, dx: .85, lean: 1.55, trail: .9, head: -.16, bob: -.10, up: -.38 }],
      [13, { arm: .04, staff: -.26, dx: .95, lean: 1.60, trail: 1.3, up: -.42 }], [19.99, { arm: 0, staff: 0, dx: 0, lean: .1, trail: .3, head: 0, bob: 0, up: 0 }]], t);
    Object.assign(q, b, { lift: b.lift + q.up, ph: 1.2 + h, amp: .15, gears: line([[0, 0], [8, .8], [11, 1.6], [20, 2]], t), halo: .12 + line([[0, 0], [8, .7], [11, 1.5], [20, 2]], t) * TAU / 6, bseed: 20 + i, bolt: t < 3 ? .5 : t < 8 ? .6 + .16 * (t - 3) : t < 10.5 ? 1.5 : t < 14 ? .9 : crackle(i),
      strike: t < 10.5 ? 0 : t < 11.5 ? 1 : t < 12.5 ? .9 : t < 13.5 ? .7 : t < 14.5 ? .4 : 0, sseed: i, pulse: line([[0, 1], [8, 1.7], [11, 2], [14, 1.4], [20, 1]], t), aura: line([[0, 1], [8, 1.18], [10, 1.2], [11, 1.5], [13, 1.25], [18, 1]], t) }); return q; },
  // odrzut w tył, skrzydła rozchlapane i zaraz łapią powietrze
  hit: (t) => { const u = line([[0, .30], [2, .52], [8, 1.0]], t), b = flap(u, 1), m = base.idle(0), q = keys({ ...m, dx: -.35, lean: -.5, trail: .1, head: .12, bob: .10, arm: .25, staff: .3, up: .05, rip: .42, burst: .30, w: 9 }, [[1.4, { dx: -.95, lean: -1.25, trail: -.7, head: .24, bob: .2, arm: .48, staff: .55, up: .22, rip: .48, burst: .55, w: 20 }], [3.6, { rip: .15, burst: .22, w: 5 }], [7.8, { dx: 0, lean: 0, trail: .3, head: 0, bob: 0, arm: 0, staff: 0, up: 0, rip: 0, burst: 0, w: 0 }]], t);
    Object.assign(q, b, { a1: b.a1 + q.w * .5, a2: b.a2 + q.w, a3: b.a3 + q.w * 1.7, asym: -4 - q.w * .5, fan: b.fan + q.w * .8, lift: b.lift + q.up, ph: 1.2 + u * TAU, amp: .18, gears: -.4 * sm(t / 3) + .4 * sm((t - 3) / 5), halo: .12 - .35 * sm(t / 2) + .35 * sm((t - 2) / 6), bseed: 40 + Math.floor(t), bolt: t < 1 ? 1.3 : t < 3 ? 0 : .6, pulse: t < 1 ? 1.7 : t < 2.5 ? .55 : 1, dim: t >= 1 && t < 2.5 ? .6 : 1, aura: t < 1 ? 1.35 : t < 3 ? .55 : .55 + .45 * sm((t - 3) / 4) }); return q; },
  // wstrząs, lewe skrzydło pęka, rozpaczliwe machnięcie prawym, spada i zapada się w szatę; aureola toczy się po posadzce, światło gaśnie
  die: (t) => { const u = line([[0, .30], [2, .10], [4, .02], [7.5, .42], [11, .9]], t), b = flap(u, 1.1), m = base.idle(0), q = keys({ ...m, dx: -.4, lean: -.6, trail: .1, head: .15, bob: .1, arm: .3, staff: .3, lift: .75, rip: .42, burst: .4, brkL: 0, brkR: 0, fall: 0, w: 5, amp: .16 },
      [[1.5, { dx: -.95, lean: -1.4, trail: -.6, head: .26, bob: .25, arm: .75, staff: .5, lift: .62, rip: .45, burst: .6, w: -4 }], [3, { brkL: 0 }], [4.2, { rip: .10, burst: .12, w: 0 }], [5.5, { brkL: 1.12 }], [6.5, { brkL: .86, lift: 1.35, lean: -.9, head: -.10, arm: .5, dx: -.7 }], [7.5, { trail: .2, brkL: .95 }], [9, { brkR: 0, lift: 1.0, lean: .3 }], [10, { fall: 0 }],
        [11, { brkR: .55, arm: .35 }], [13, { lift: 0, trail: -.5, dx: -.35, fall: .92, brkR: .8, brkL: .92, head: -.30, bob: -.25, arm: -.55, staff: 0, lean: .5, rip: .05, burst: .5 }], [14.5, { fall: 1.10, burst: .25, head: -.42 }], [16.5, { fall: .93, brkR: .72, brkL: .84, trail: .1, burst: .08, rip: 0, head: -.34 }], [20, { fall: 1.03, brkR: .84, brkL: .92, head: -.44, amp: .03 }], [27, { fall: 1.08, amp: 0, head: -.48, brkR: .87, brkL: .94, burst: .05 }]], t);
    Object.assign(q, { a1: b.a1 + q.w * .5, a2: b.a2 + q.w, a3: b.a3 + q.w * 1.6, asym: -4, fan: b.fan, open: b.open, bow: b.bow, reach: b.reach });
    const d = sm((t - 10) / 3.5); for (const [f, v] of [['a1', 16], ['a2', 40], ['a3', 26], ['fan', 92], ['open', .9], ['bow', 0], ['reach', .96]]) q[f] += (v - q[f]) * d;
    q.T = t; q.ph = 1.2 + 4.2 * (1 - Math.exp(-t / 9)); q.gears = .9 * (1 - Math.exp(-t / 4)); q.halo = .12 + .8 * (1 - Math.exp(-t / 5)); q.bseed = 60 + Math.floor(t); q.bolt = t < 2 ? 1.5 : t < 3 ? 0 : t < 4 ? .9 : t < 5 ? 0 : t < 6 ? 1.1 : 0;
    const L = [1.7, 1.4, .7, 1, .45, .9, .35, .8, .7, .3, .6, .5, .25, .9, .55, .2, .4, .15, .08, .2, 0]; q.cry = Math.min(1, L[cl(Math.floor(t), 0, 20)]); q.dim = q.cry; q.pulse = .7 + .4 * L[cl(Math.floor(t), 0, 20)]; q.aura = [1.45, .9, .5, .9, .4, .75, .3, .6, .45, .2, .4, .25, .12, .5, .2, .08, 0][cl(Math.floor(t), 0, 16)]; q.dis = .30 * sm((t - 17) / 10); return q; } };
// --- łańcuchy: wahadło zaczepione na skrzydle (dwa człony), przyspieszenie zaczepu z pozy
const pin = (q, s) => { const br = s < 0 ? q.brkL : q.brkR, a = [q.a1 - 25 * br, q.a2 - 75 * br, q.a3 - 95 * br - 50], l = s < 0 ? [1.75, .9, 2.2] : [1.75, 2.0, 3.6]; let x = q.dx + q.lean * .4, y = q.lift - q.fall * 5; a.forEach((d, k) => { x += s * l[k] * C(d * RD); y += l[k] * S(d * RD); }); return [x, y]; };
const hand = (q) => [q.dx + q.lean * .3 + 5 * C(q.arm - .5) + 3 * C(q.arm + q.staff - .43), q.lift + 5 * S(q.arm - .5) + 3 * S(q.arm + q.staff - .43)], cache = {};
function sim(name) { if (cache[name]) return cache[name]; const T = tape(name), n = T.frames, N = 16, dt = 1 / T.fps / N, B = (i) => base[name](T.loop ? ((i / N) % n + n) % n : cl(i / N, 0, n - 1)), out = [], X = { L: [0, 0], R: [0, 0], S: [0, 0] }, V = { L: [0, 0], R: [0, 0], S: [0, 0] };
  if (name === 'hit' || name === 'die') { V.L[0] = V.R[0] = 5; V.S[0] = 4; }
  for (let i = T.loop ? -n * N * 5 : 0; i < n * N; i++) { if (i >= 0 && i % N === 0) out.push(JSON.parse(JSON.stringify(X))); const p = B(i - 2), q = B(i), r = B(i + 2);
    for (const [k, f] of [['L', (z) => pin(z, -1)], ['R', (z) => pin(z, 1)], ['S', hand]]) { const [a, b, c] = [f(p), f(q), f(r)], ax = cl((c[0] - 2 * b[0] + a[0]) / 4 / dt / dt, -70, 70), ay = cl((c[1] - 2 * b[1] + a[1]) / 4 / dt / dt, -45, 60), w = k === 'S' ? 80 : 40, l = k === 'S' ? .7 : 1.6;
      const x = X[k], v = V[k], A = -(w + ay / l) * S(x[0]) - ax / l * C(x[0]) - 3.2 * v[0]; v[0] += A * dt; x[0] = cl(x[0] + v[0] * dt, -1.4, 1.4); const A2 = -(w * 1.5) * S(x[1] - x[0] * .4) - A * .45 - 3.4 * v[1]; v[1] += A2 * dt; x[1] = cl(x[1] + v[1] * dt, -1.6, 1.6); } }
  return cache[name] = out; }
export function pose(name, t) {
  if (POSE[name]) return { ...EX, ...POSE[name] };
  const q = base[name](t), n = tape(name).frames, i = Math.floor(t), s = sim(name), w = tape(name).loop ? s[((i % n) + n) % n] : s[cl(i, 0, n - 1)]; let k = 1; if (name === 'attack' || name === 'hit') k = cl((n - t) / 3, .3, 1);
  return Object.assign(q, { chL: w.L[0] * k, chL2: w.L[1] * k, chR: w.R[0] * k, chR2: w.R[1] * k, chS: w.S[0] * k }); }
