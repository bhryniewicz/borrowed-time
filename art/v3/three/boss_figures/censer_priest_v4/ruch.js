// Ruch Kapelana: pose(taśma, klatka) -> pola POZY dla figure.js (kąty w rad, przesunięcia w jednostkach = 32 px taśmy).
// Kadzielnica: w pętlach i umiejętności wahanie jest policzone wprost (musi się zapętlać i trafić szczytem w klatkę wybicia), w ciosie, trafieniu
// i śmierci – wahadło z przyspieszenia karku (sim), tak jak dół szaty, ogony i łańcuch berła. REST = spoczynek, do niego przyklejona jest farba.
const TAU = 6.28319, S = Math.sin, C = Math.cos, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }, clamp = (x, a, b) => Math.max(a, Math.min(b, x));
export const POSE = { ph: 0, live: 0, amp: .05, tear: 1, thin: 0, rip: 0, dis: 0, burst: 0, heat: 1, flick: 0, // falowanie szmat, trafienie, siła i faza żaru
  dx: 0, lean: 0, crouch: 0, breath: 0, legL: 0, legR: 0, upL: 0, upR: 0, headR: 0, headX: 0, headY: 0,
  armL: 0, foreL: 0, curlL: 0, armR: 0, foreR: 0, // ramiona i łokcie (+ = w górę po prawej)
  staffR: 0, plant: 1, staffY: 0,                 // berło: przechył (+ = głowica w lewo), 1 = stoi na posadzce, wysokość stopki
  wheel: 0,                                       // obrót koła zębatego (pętla = 1/6 obrotu, tyle ma ramion)
  c1: 0, c2: 0, c3: 0,                            // kadzielnica: góra łańcucha, dół łańcucha, czasza
  hem: 0, tail: 0, hang: 0,                       // dół szaty, ogony płaszcza, łańcuch berła
  blood: -1, fall: 0, free: -1, drop: 0, wheelX: 0, wheelY: 0, staffF: 0 }; // śmierć: zapadanie szaty, klatki od urwania kadzielnicy, koło spada samo, berło się przewraca
// charge = 2 s zapowiedzi (pełny krok marszu w tym czasie), vent = od wybicia; obie w marszu, więc nogi idą dalej
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null },
  { name: 'attack', frames: 16, fps: 14, loop: false, hit: 9 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0 }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 14 },
  { name: 'charge', frames: 24, fps: 12, loop: true, hit: null }, { name: 'vent', frames: 16, fps: 16, loop: false, hit: 0 }];
export const REST = ['a', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
const mix = (a, b, w) => Object.fromEntries(Object.keys(a).map((k) => [k, a[k] + ((b[k] ?? a[k]) - a[k]) * w]));
/** klucze [[klatka, pola]]: pola przechodzą do następnego klucza, w którym występują */
const keys = (base, K, t) => { const o = { ...base }; for (const f of new Set(K.flatMap((k) => Object.keys(k[1])))) { let p = [0, { [f]: base[f] }], v = null; for (const k of K) { if (!(f in k[1])) continue; if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
const leg = (p, A) => { p = ((p % 1) + 1) % 1; return p < .56 ? [A * (1 - 2 * p / .56), 0] : [A * (-1 + 2 * sm((p - .56) / .44)), S((p - .56) / .44 * 3.1416)]; };
const drop = (p) => { p = ((p % 1) + 1) % 1; return p < .22 ? sm(p / .22) : 1 - sm((p - .22) / .6); };
/** wahanie o rozmachu A w fazie h: dół łańcucha i czasza spóźniają się za górą */
const sway = (A, h) => ({ c1: A * S(h), c2: A * 1.12 * S(h - .28), c3: A * 1.25 * S(h - .6) });
const idle = (t) => { const h = t / 24 * TAU; return { ...POSE, live: 1, thin: .10, amp: .06, ph: h, flick: t / 24, wheel: t / 24 * TAU / 6,
  dx: .07 * S(h), lean: .04 + .09 * S(h - .3), crouch: .06 + .07 * S(h * 2 + .6), breath: .05 * S(h * 2 - 1.9), headR: -.02 - .05 * S(h - .9), headX: .04 * S(h - .6), headY: -.02 + .03 * S(h * 2 - .9),
  armL: .05 * S(h - 1.2), foreL: .07 * S(h - 1.8), curlL: .10 + .14 * S(h * 2 - 1), armR: .015 * S(h), staffR: -.012 * S(h - .4), heat: 1 + .07 * S(h * 3), hem: .05 * S(h - 1.6), tail: .16 * S(h - 2), hang: .12 * S(h - 1.4), ...sway(.20, h) }; };
/** marsz z rozmachem kadzielnicy `A(t)`, `n` wahnięć na krok, `o` przesunięcie fazy */
const march = (t, A, n, o) => { const p = t / 24, h = p * TAU, [xl, yl] = leg(p, .66), [xr, yr] = leg(p + .5, .66), d = Math.max(drop(p - .02), .72 * drop(p - .52));
  return { ...POSE, live: 1, thin: .14, amp: .085, ph: h, flick: p, wheel: p * TAU / 6, legL: xl, legR: xr, upL: .5 * yl, upR: .5 * yr,
  dx: .05 + .08 * S(h * 2 - 1.1) + .16 * S(h - .2), lean: .42 + .13 * S(h * 2 - .7) + .14 * S(h - .7), crouch: .08 + .34 * d, breath: .05 * S(h * 2 + 2.2), headR: -.07 - .05 * S(h * 2 - 1.5), headX: .09 + .04 * S(h * 2 - 1.3), headY: -.05 - .06 * d,
  armL: -.06 + .12 * S(h - .6), foreL: .10 * S(h - 1.3), curlL: .16 + .14 * S(h - 2), armR: .05 * S(h + 2.4), staffR: -.07 - .05 * S(h + 1.2), staffY: .34 * Math.max(0, S(h + 1.9)) ** 1.5, heat: 1 + .07 * S(h * 3),
  hem: -.07 + .06 * S(h * 2 - 2), tail: -.16 + .20 * S(h - 1.4), hang: .22 * S(h * 2 - 1.4), ...sway(A, h * n + o) }; };
const walk = (t) => march(t, .36, 1, .9);
// zapowiedź: dwa coraz szersze wahnięcia, wybicie w prawym szczycie (czasza nad berłem); wolna ręka idzie w górę, żar się rozpala
const charge = (t) => { const u = t / 24, q = march(t, .36 + .62 * sm(u * 1.05), 2, .9), e = sm(u * 1.5); q.lean -= .34 * e; q.headR += -.04 * e; q.armL -= .95 * e; q.foreL -= .55 * e; q.curlL -= .30 * e; q.dx -= .12 * S(t / 24 * TAU * 2 + .9) * e; q.heat = 1 + .5 * sm(u); q.amp += .03 * e; return q; };
const vent = (t) => { const q = { ...march(t * .75, .36, 1, .9) }, e = 1 - sm((t - 3) / 12), h = .9 + t / 16 * TAU * 1.5, A = .36 + .62 * (1 - sm(t / 15)); q.lean -= .34 * e - .55 * S(Math.min(1, t / 5) * 3.1416) * e; q.armL -= .95 * e + .25 * S(Math.min(1, t / 6) * 3.1416); q.foreL -= .55 * e; q.curlL -= .5 * e; q.headR -= .04 * e;
  q.heat = 1 + .5 * (1 - sm(t / 10)) + .5 * Math.exp(-t * .5); q.amp += .05 * e; q.burst = .5 * Math.exp(-t * .45); return Object.assign(q, sway(A, h)); };
const MID = () => mix(idle(0), { ...walk(0), legL: 0, legR: 0, upL: 0, upR: 0, crouch: .15, staffY: 0 }, .5), T0 = { legL: 0, legR: 0 };
const BACK = (b, ...f) => Object.fromEntries(f.map((k) => [k, b[k]]));
const base = { idle, walk, charge, vent,
  // cios: berło idzie w górę i do tyłu, potem spada głowicą w przód jak młot
  attack: (t) => { const b = MID(), q = keys(b, [[2, { crouch: .45, dx: b.dx - .1, plant: 1 }], [2.01, { plant: 0 }], [6, { dx: -.55, lean: -.55, crouch: .12, armR: .92, foreR: .55, staffR: .62, armL: -.55, foreL: -.3, curlL: -.3, headR: .10, headX: -.06, headY: .06, legR: .1, upR: .2, breath: .12 }],
      [7.2, { dx: -.65, lean: -.64, armR: 1.0, foreR: .62, staffR: .74, upR: .3 }], [8, { armR: .72, foreR: .3, staffR: .05 }], [9, { dx: .65, lean: 1.15, crouch: 1.05, armR: .16, foreR: .1, staffR: -1.42, armL: .35, foreL: .3, curlL: .5, headR: -.20, headX: .24, headY: -.15, legR: .7, upR: 0, legL: -.25, breath: -.08 }],
      [10, { dx: .74, lean: 1.22, crouch: 1.18, staffR: -1.52 }], [11.5, { dx: .65, lean: 1.05, crouch: 1.0, staffR: -1.40, armR: .18 }], [13.6, { staffR: -.5, armR: .25 }],
      [15.99, { ...BACK(b, 'dx', 'lean', 'crouch', 'armR', 'foreR', 'staffR', 'armL', 'foreL', 'curlL', 'headR', 'headX', 'headY', 'breath'), ...T0 }]], t);
    q.ph = b.ph + t / 16 * TAU; q.flick = t / 16; q.wheel = t / 16 * TAU / 6; q.amp = .09; q.thin = .14; q.heat = keys({ x: 1 }, [[6, { x: 1 }], [9, { x: 1.35 }], [13, { x: 1 }]], t).x; return q; },
  hit: (t) => { const b = MID(), q = keys({ ...b, dx: b.dx - .22, lean: -.22, headR: .14, armL: -.3, rip: .5, burst: .35 }, [[1.4, { dx: b.dx - .52, lean: -.62, crouch: .10, headR: .22, headX: -.14, headY: .08, armL: -.55, foreL: -.4, curlL: -.35, armR: .12, staffR: .10, rip: .55, burst: .55 }], [3.5, { rip: .22, burst: .25 }], [4.2, { crouch: .42 }],
      [7.6, { ...BACK(b, 'dx', 'lean', 'crouch', 'headR', 'headX', 'headY', 'armL', 'foreL', 'curlL', 'armR', 'staffR'), rip: 0, burst: 0 }]], t); q.ph = b.ph - 1.2 + t / 8 * 1.2; q.flick = t / 8; q.amp = .10; q.heat = 1 + .5 * Math.exp(-t); q.blood = t; return q; },
  // śmierć: łańcuch pęka i kadzielnica spada (14 = o posadzkę), żar gaśnie, szata zapada się pusta, koło zębate spada i staje oparte za nią, berło się przewraca
  die: (t) => { const b = MID(), q = keys({ ...b, dx: b.dx - .25, lean: -.45, headR: .2, armL: -.4, rip: .45, burst: .5 }, [[1.5, { dx: b.dx - .5, lean: -.78, headR: .26, armL: -.8, foreL: -.5, curlL: -.4, armR: .25, rip: .4, burst: .55, crouch: .2 }], [4, { rip: .12, burst: .1 }],
      [6, { dx: b.dx, lean: .1, crouch: .9, headR: -.05 }], [7, { fall: .06, armL: -.2, foreL: 0, curlL: .2, armR: 0 }], [9, { fall: .30, lean: .4, headR: -.2, crouch: .9 }], [12, { fall: .74, crouch: .45, armL: .5, foreL: .2 }], [13, { fall: .93, crouch: .1, headR: -.40, headX: .25, headY: -.14 }], [14, { fall: .97 }], [15, { fall: .89 }], [17, { fall: .97 }], [23, { fall: 1, headR: -.5, headY: -.24 }]], t);
    q.ph = b.ph + t / 24 * 5; q.flick = t / 24 * 2; q.amp = .08 * (1 - sm(t / 18)); q.blood = t < 9 ? t * 1.35 : -1; q.wheel = t < 8 ? t * t * .035 : 2.24 + .30 * sm((t - 8) / 9) * 2;
    q.heat = t < 4 ? 1 : t < 6 ? .6 : t < 8 ? .95 : t < 14 ? .6 : t < 15.5 ? 1.3 : Math.max(0, .8 - (t - 15.5) * .13); q.free = t > 7 ? t - 7 : -1;
    if (t > 8) { const u = (t - 8) / 6, H = 9.5, G = 1.66; q.drop = 1; let y = H + (G - H) * u * u; if (u > 1) { const s = (t - 14) / 2.6; y = G + (s < 1 ? .34 * 4 * s * (1 - s) : 0); } q.wheelY = y; q.wheelX = -.16 - 1.0 * sm((t - 8) / 12); }
    { const u = clamp((t - 8.5) / 7.5, 0, 1), k = (t - 16) / 2; q.staffF = 1.5 * u * u * u - (k > 0 && k < 1 ? .05 * 4 * k * (1 - k) : 0); }
    return q; } };
// --- wahadła taśm jednorazowych
const BODY = (q) => q.dx + .76 * q.lean, soft = (x, m) => m * Math.tanh(x / m), cache = {};
function sim(name) { if (cache[name]) return cache[name]; const T = tape(name), n = T.frames, N = 12, dt = 1 / T.fps / N, B = (i) => base[name](Math.max(0, i / N)), out = [], v = {}, x = {}, F = ['c1', 'c2', 'c3', 'hem', 'tail', 'hang']; for (const f of F) x[f] = v[f] = 0;
  Object.assign(x, sway(.28, .45)); if (name !== 'attack') { v.c1 = 2.6; v.c2 = 3.2; v.c3 = 4; v.tail = -3; v.hem = 1.4; v.hang = 3; }
  const fast = name === 'hit' ? 1.8 : 1, push = name === 'attack' ? 1.7 : 1, LIM = 120, osc = (f, w, z, drive, to = 0) => { w *= fast; v[f] += (-w * w * (x[f] - to) - 2 * z * w * v[f] + drive) * dt; x[f] += v[f] * dt; };
  for (let i = 0; i < n * N; i++) { if (i % N === 0) out.push({ ...x }); const ax = clamp((BODY(B(i + 1)) - 2 * BODY(B(i)) + BODY(B(i - 1))) / dt / dt, -LIM, LIM) * push;
    osc('c1', 4.6, .10, -ax * .20); osc('c2', 5.4, .12, -ax * .10, x.c1); osc('c3', 6.5, .14, -ax * .06, x.c2); osc('hem', 6.5, .3, -ax * .14, -.1 * B(i).lean); osc('tail', 5, .2, -ax * .22, -.2 * B(i).lean); osc('hang', 7, .12, -ax * .2); }
  return cache[name] = out; }
export function pose(name, i) { if (name === 'a') return { ...POSE }; const q = base[name](i), T = tape(name); if (['idle', 'walk', 'charge', 'vent'].includes(name)) return q;
  const s = { ...sim(name)[Math.round(i)] }, left = T.frames - i; if (name !== 'die' && left < 3.5) for (const f in s) s[f] *= .4 + .6 * (left - 1) / 2.5;
  return Object.assign(q, { c1: soft(s.c1, 1.05), c2: soft(s.c2, 1.25), c3: soft(s.c3, 1.4), hem: soft(s.hem, .7), tail: soft(s.tail, .9), hang: soft(s.hang, 1) }); }
