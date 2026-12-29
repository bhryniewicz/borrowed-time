// Ruch Komornika: pose(taśma, klatka) -> pola POZY dla figure.js (kąty w rad, przesunięcia w jednostkach = 32 px taśmy).
// Ciało prowadzą funkcje fazy (pętle) i klucze (jednorazowe); wszystko, co wisi – dzwony, serca, tablica, ogniwa, łańcuch, dół szaty –
// liczy wahadło z przyspieszenia karku (sim), więc ciężar sam się spóźnia i dobija. REST = spoczynek, do niego przyklejona jest farba.
const TAU = 6.28319, S = Math.sin, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }, clamp = (x, a, b) => Math.max(a, Math.min(b, x));
export const POSE = { ph: 0, live: 0, amp: .05, tear: 1, thin: 0, rip: 0, dis: 0, burst: 0, dim: 1, // faza i siła falowania szmat; strzępienie, przerzedzenie, trafienie, rozpad od dołu, zielone światło
  dx: 0, lean: 0, crouch: 0, breath: 0,          // przesunięcie, pochył góry, osiad pod ciężarem (skraca tułów), oddech barków
  legL: 0, legR: 0, upL: 0, upR: 0,              // krok pod szatą: połówki dołu w przód / w górę
  headR: 0, headX: 0, headY: 0,                  // głowa
  armL: 0, foreL: 0, curlL: 0, armR: 0, foreR: 0, curlR: 0, // bark, łokieć, palce (+ = zaciska)
  bell1: 0, bell2: 0, bell3: 0, clap1: 0, clap2: 0, clap3: 0, // wychył kolejnych dzwonów (kąt od pionu, każdy wisi na poprzednim) i serc
  boardR: 0, boardX: 0, boardY: 0, link1: 0, link2: 0,        // tablica na plecach i jej ogniwa
  chain: 0, hem: 0, loin: 0,                     // łańcuch u nadgarstka, dół szaty, czerwony pas
  ring: 0,                                       // głos dzwonów: promień łuków (0 = nie ma)
  blood: -1, fall: 0, slab: 0, slabY: 0,         // krew (klatki od ciosu), zapadanie szaty 0–1, tablica spada sama (1) i jej wysokość
  free1: -1, free2: -1, free3: -1 };             // klatki od urwania dzwonu (−1 = wisi)
// n klatek, fps, pętla, klatka zdarzenia
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null },
  { name: 'attack', frames: 16, fps: 14, loop: false, hit: 9 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0 }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 14 }];
export const REST = ['a', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
const mix = (a, b, w) => Object.fromEntries(Object.keys(a).map((k) => [k, a[k] + ((b[k] ?? a[k]) - a[k]) * w]));
/** klucze [[klatka, pola, łagodność]]: pola przechodzą do następnego klucza, w którym występują */
const keys = (base, K, t) => { const o = { ...base }; for (const f of new Set(K.flatMap((k) => Object.keys(k[1])))) { let p = [0, { [f]: base[f] }], v = null; for (const k of K) { if (!(f in k[1])) continue; if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
/** noga pod szatą: podpora cofa się równo z marszem, przenoszenie w górę i do przodu; p 0–1 */
const leg = (p, A) => { p = ((p % 1) + 1) % 1; return p < .56 ? [A * (1 - 2 * p / .56), 0] : [A * (-1 + 2 * sm((p - .56) / .44)), S((p - .56) / .44 * 3.1416)]; };
/** osiad po postawieniu nogi: szybko w dół, powoli w górę */
const drop = (p) => { p = ((p % 1) + 1) % 1; return p < .22 ? sm(p / .22) : 1 - sm((p - .22) / .6); };
const idle = (t) => { const h = t / 24 * TAU; return { ...POSE, live: 1, thin: .10, amp: .055, ph: h,
  dx: .10 * S(h), lean: .10 + .13 * S(h - .3), crouch: .10 + .09 * S(h * 2 + .6), breath: .055 * S(h * 2 - 1.9), headR: -.02 + .045 * S(h - 1.2), headY: -.03 + .035 * S(h * 2 - .9), headX: .03 * S(h - .8),
  armL: .05 * S(h - .9), foreL: .06 * S(h - 1.6), curlL: .10 + .14 * S(h * 2 - 1), armR: .03 * S(h - 1.4), foreR: .04 * S(h - 2), curlR: .08 + .10 * S(h - 2.4), dim: .95 + .05 * S(h * 3) }; };
const walk = (t) => { const p = t / 24, h = p * TAU, [xl, yl] = leg(p, .72), [xr, yr] = leg(p + .5, .72), d = Math.max(drop(p - .02), .72 * drop(p - .52));
  return { ...POSE, live: 1, thin: .14, amp: .085, ph: h, legL: xl, legR: xr, upL: .5 * yl, upR: .5 * yr,
  dx: .06 + .20 * S(h * 2 - 1.1) + .26 * S(h - .2), lean: .55 + .26 * S(h * 2 - .7) + .20 * S(h - .7), crouch: .12 + .62 * d, breath: .05 * S(h * 2 + 2.2), headR: -.09 - .07 * S(h * 2 - 1.5), headX: .14 + .05 * S(h * 2 - 1.3), headY: -.06 - .10 * d,
  armL: -.10 + .12 * S(h - .6), foreL: .10 * S(h - 1.3), curlL: .16 + .14 * S(h - 2), armR: .16 + .15 * S(h + 2.4), foreR: .10 + .10 * S(h + 1.7), curlR: .14 + .12 * S(h + 1), dim: .95 + .05 * S(h * 3) }; };
const MID = () => mix(idle(0), { ...walk(0), legL: 0, legR: 0, upL: 0, upR: 0, crouch: .2 }, .5), T0 = { legL: 0, legR: 0 };
const BACK = (b, ...f) => Object.fromEntries(f.map((k) => [k, b[k]]));
const base = { idle, walk,
  // zamach: ciężar w tył, ręka z łańcuchem nad głowę; cios: zwala się całą masą w przód, dzwony dobijają i serca uderzają
  attack: (t) => { const b = MID(), q = keys(b, [[2, { crouch: .55, dx: b.dx - .1 }], [6, { dx: -.75, lean: -.62, crouch: .16, armR: 1.42, foreR: .30, curlR: -.25, armL: .30, foreL: .25, curlL: -.2, headR: .12, headX: -.08, headY: .08, legR: .10, upR: .22, breath: .14 }],
      [7.2, { dx: -.85, lean: -.72, armR: 1.52, foreR: .36, upR: .3 }], [8, { armR: 1.1, foreR: .05, upR: .1 }], [9, { dx: .80, lean: 1.42, crouch: 1.32, armR: .30, foreR: -.12, curlR: .45, armL: -.62, foreL: -.35, curlL: .55, headR: -.24, headX: .28, headY: -.18, legR: .75, upR: 0, legL: -.25, breath: -.08 }],
      [10, { dx: .90, lean: 1.50, crouch: 1.45, armR: .16, foreR: -.2 }], [11.5, { dx: .8, lean: 1.3, crouch: 1.2, armR: .2 }],
      [15.99, { ...BACK(b, 'dx', 'lean', 'crouch', 'armR', 'foreR', 'curlR', 'armL', 'foreL', 'curlL', 'headR', 'headX', 'headY', 'breath'), ...T0 }]], t);
    q.ph = b.ph + t / 16 * TAU; q.amp = .09; q.thin = .14; q.ring = t < 9 || t > 11.5 ? 0 : 1.75 + (t - 9) * .75; q.dim = keys({ x: 1 }, [[6, { x: 1 }], [9, { x: 1.25 }], [13, { x: 1 }]], t).x; return q; },
  hit: (t) => { const b = MID(), q = keys({ ...b, dx: b.dx - .25, lean: -.25, headR: .16, armL: .25, armR: .30, rip: .5, burst: .35 }, [[1.4, { dx: b.dx - .62, lean: -.72, crouch: .10, headR: .24, headX: -.16, headY: .10, armL: .46, foreL: .35, curlL: -.35, armR: .62, foreR: .4, curlR: -.35, rip: .55, burst: .6 }], [3.5, { rip: .22, burst: .25 }], [4.2, { crouch: .5 }],
      [7.6, { ...BACK(b, 'dx', 'lean', 'crouch', 'headR', 'headX', 'headY', 'armL', 'foreL', 'curlL', 'armR', 'foreR', 'curlR'), rip: 0, burst: 0 }]], t); q.ph = b.ph - 1.2 + t / 8 * 1.2; q.amp = .10; q.blood = t; return q; },
  // śmierć: wstrząs, dzwony urywają się od dołu i dzwonią o posadzkę, światło gaśnie, szata zapada się pusta, tablica spada i staje za nim jak nagrobek
  die: (t) => { const b = MID(), q = keys({ ...b, dx: b.dx - .3, lean: -.5, headR: .2, armL: .4, armR: .5, rip: .45, burst: .5 }, [[1.5, { dx: b.dx - .55, lean: -.85, headR: .28, armL: .7, foreL: .4, curlL: -.4, armR: .95, foreR: .5, curlR: -.4, rip: .4, burst: .55, crouch: .2 }], [4, { rip: .12, burst: .1 }],
      [6, { dx: b.dx, lean: .1, crouch: 1.1, headR: -.05 }], [7, { fall: .06, armL: .45, armR: .3, curlL: .2, curlR: .3 }], [9, { fall: .30, lean: .45, headR: -.22, crouch: 1.0 }], [12, { fall: .74, crouch: .5, armL: .9, foreL: .35, armR: -.05, foreR: .1 }], [13, { fall: .93, crouch: .1, headR: -.42, headX: .3, headY: -.16 }], [14, { fall: .97 }], [15, { fall: .89 }], [17, { fall: .97 }], [23, { fall: 1, headR: -.52, headY: -.26 }], [8, {}]].sort((a, c) => a[0] - c[0]), t);
    q.ph = b.ph + t / 24 * 5; q.amp = .08 * (1 - sm(t / 18)); q.blood = t < 9 ? t * 1.35 : -1;
    q.dim = t < 4 ? 1 : t < 6 ? .55 : t < 8 ? .9 : t < 9 ? .3 : t < 10 ? .55 : Math.max(0, .4 - (t - 10) * .12);
    for (const [k, t0] of [[3, 2.5], [2, 4.5], [1, 6.5]]) q['free' + k] = t > t0 ? t - t0 : -1;
    if (t > 7.5) { const H = 5.25, G = .5, u = (t - 7.5) / 6.5; q.slab = 1; let y = H + (G - H) * u * u; if (u > 1) { const s = (t - 14) / 2.6; y = G + (s < 1 ? .30 * 4 * s * (1 - s) : 0); } q.slabY = y; }
    return q; } };
// --- wahadła
const BODY = (q) => q.dx + .76 * q.lean, WR = (q) => { const r = (x, y, a) => x * Math.cos(a) - y * S(a); return BODY(q) + r(1.31, -1.88, q.armR) + r(1.12, -1.59, q.armR + q.foreR); };
const soft = (x, m) => m * Math.tanh(x / m), cache = {};
function sim(name) { if (cache[name]) return cache[name]; const T = tape(name), n = T.frames, N = 12, dt = 1 / T.fps / N, B = (i) => base[name](T.loop ? ((i / N) % n + n) % n : Math.max(0, i / N)), out = [], v = {}, x = {}, a = {};
  const F = ['b1', 'b2', 'b3', 'c1', 'c2', 'c3', 'r', 'y', 'l1', 'l2', 'ch', 'hem', 'loin']; for (const f of F) x[f] = v[f] = a[f] = 0;
  if (!T.loop) { x.hem = -.05; if (name === 'hit') { v.b1 = 4; v.b2 = 4.5; v.b3 = 5; v.r = .5; v.ch = 5; v.l1 = v.l2 = 3; v.loin = 2.5; v.hem = 1.6; } if (name === 'die') { v.b1 = 3; v.b2 = 4; v.b3 = 5; v.r = .5; v.ch = 4; v.l1 = v.l2 = 3; v.loin = 2; } }
  const fast = name === 'hit' ? 1.9 : 1, push = name === 'attack' ? 2.3 : 1, still = name === 'idle' ? .42 : .10, LIM = name === 'attack' ? 170 : 90;                     // trafienie krótkie: dzwony zdążą wrócić; cios szarpie mocniej
  const osc = (f, w, z, drive, to = 0) => { w *= fast; a[f] = -w * w * (x[f] - to) - 2 * z * w * v[f] + drive; v[f] += a[f] * dt; x[f] += v[f] * dt; };
  for (let i = T.loop ? -n * N * 6 : 0; i < n * N; i++) { if (i >= 0 && i % N === 0) out.push({ ...x });
    const p = B(i - 1), q = B(i), r = B(i + 1), d2 = (g) => clamp((g(r) - 2 * g(q) + g(p)) / dt / dt, -LIM, LIM), ax = d2(BODY) * push, own = name === 'idle' ? 1.9 * S(i / N / n * TAU * 2) : 0, ay = -d2((k) => k.crouch), aw = d2(WR);
    osc('b1', 5.2, name === 'idle' ? .2 : .11, -ax * .26 + own); osc('b2', 5.0, still, -ax * .20 - a.b1 * .22, x.b1 * .55); osc('b3', 4.8, still, -ax * .16 - (a.b1 + a.b2) * .20, x.b2 * .55);
    for (const k of [1, 2, 3]) { osc('c' + k, 7.5, .10, -a['b' + k] * .8); if (Math.abs(x['c' + k]) > .95) { x['c' + k] = .95 * Math.sign(x['c' + k]); v['c' + k] *= -.4; } }
    osc('r', 8.5, .16, ax * .030, -.045 * q.lean); osc('y', 11, .22, -ay * .10); osc('l1', 7.5, .08, -ax * .22 - ay * .05); osc('l2', 6.6, .08, -ax * .22 + ay * .06 + own * .5);
    osc('ch', 6.2, .12, -aw * .14 + own * .6); osc('hem', 6.5, .30, -ax * .16, -.14 * q.lean); osc('loin', 5.6, .16, -ax * .16 + own * .3, -.10 * q.lean); }
  return cache[name] = out; }
export function pose(name, i) {
  if (name === 'a' || name === 'dzwon') return { ...POSE };
  const q = base[name](i), s = { ...sim(name)[Math.round(i)] }, T = tape(name), left = T.frames - i; if (!T.loop && name !== 'die' && left < 3.5) for (const f in s) s[f] *= .25 + .75 * (left - 1) / 2.5;   // koniec taśmy schodzi do marszu
  Object.assign(q, { bell1: soft(s.b1, .9), bell2: soft(s.b2, 1.15), bell3: soft(s.b3, 1.4), clap1: s.c1, clap2: s.c2, clap3: s.c3, boardR: soft(s.r, .2), boardY: soft(s.y, .3), link1: soft(s.l1, .9), link2: soft(s.l2, .9), chain: soft(s.ch, 1.3), hem: soft(s.hem, .8), loin: soft(s.loin, .8) });
  if (q.slab) { const t = i - 14, w = t < 0 ? 0 : 1 - Math.exp(-t * .55) * Math.cos(t * 1.5); q.boardR = q.boardR * (t < 0 ? 1 : 0) - .24 * w; q.boardY = 0; q.boardX = .25 * sm((i - 7.5) / 6); q.link1 = t < 0 ? -.3 * sm((i - 7.5) / 3) : .5 * Math.exp(-t * .3) * Math.cos(t * 1.9) - .1; q.link2 = -q.link1; }
  return q; }
