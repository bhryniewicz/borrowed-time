// Ruch Anioła Siarki: pose(taśma, klatka) -> pola POZY dla figure.js (kąty w rad, przesunięcia w jednostkach = 32 px taśmy; opis pól: README).
// Chodzący piec: niosą go biodra i kroki, klapy to miechy – wdech (listwy na sztorc, żar jaśnieje), stąpnięcie = zatrzask i kłąb pary.
// Ciało: funkcje fazy (pętle) i klucze (jednorazowe). Klapy na osiach, łańcuchy, dół szaty, głowa i dłonie: sprężyny z przyspieszenia barków (sim).
const TAU = 6.28319, S = Math.sin, clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), sm = (x) => { x = clamp(x); return x * x * (3 - 2 * x); }, fr = (x) => ((x % 1) + 1) % 1;
const one = () => 1, zero = () => 0; export const LIFE = 24;   // klatek żyje kłąb pary
export const POSE = { dx: 0, bx: 0, by: 0, lean: 0, breath: 0, hem: 0, ph: 0, amp: 0, stepL: 0, stepR: 0, upL: 0, upR: 0, kneeL: 0, kneeR: 0, head: [0, 0], halo: 0, gears: 0,
  armL: 0, foreL: 0, armR: 0, foreR: 0, curlL: 0, curlR: 0, wing: [0, 0, 0, 0], open: [.42, .40, .42, .44], wz: [0, 0, 0, 0], cage: 0, heat: 1, flick: 0, steam: .3, puff: 1, chain: 0, fall: null, sink: 0, dis: 0,
  t: 0, em: one, em2: zero, em3: zero, blast: null };   // para: siła wyrzutu wg chwili narodzin kłębu (barki, zawór przy biodrze, rozsadzona klatka); wyrzut żaru
// n klatek, fps, pętla, klatka zdarzenia. walk: pętla = 70 px świata przy 35 px/s
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null },
  { name: 'attack', frames: 18, fps: 15, loop: true, hit: 10 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0 }, { name: 'die', frames: 28, fps: 14, loop: false, hit: 17 }];
export const REST = ['a', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
const lin = (a, b, w) => Array.isArray(a) ? a.map((v, i) => v + (b[i] - v) * w) : a + (b - a) * w;
const mix = (a, b, w) => Object.fromEntries(Object.keys(a).map((k) => [k, typeof a[k] === 'number' || Array.isArray(a[k]) ? lin(a[k], b[k], w) : a[k]]));
/** klucze [[klatka, pola, zryw?]]: pole idzie gładko do następnego klucza, w którym występuje; zryw = przyspiesza do końca (uderzenie) */
const keys = (base, K, t) => { const o = { ...base }; for (const f of new Set(K.flatMap((k) => Object.keys(k[1])))) { let p = [0, base]; for (const k of K) { if (!(f in k[1])) continue; if (t < k[0]) { const u = (t - p[0]) / (k[0] - p[0]); o[f] = lin(p[1][f], k[1][f], k[2] ? u * u : sm(u)); break; } p = k; o[f] = k[1][f]; } } return o; };
const jolt = (t, t0, w = 1.9, d = .38) => t < t0 ? 0 : S((t - t0) * w) * Math.exp(-(t - t0) * d);
/** miech klapy: p 0 = zatrzask z odbiciem, potem powolny wdech, na końcu zwolnienie zapadki */
const bellows = (p, lo, hi) => { p = fr(p); return p < .10 ? lo + (hi - lo) * .22 * S(p / .10 * 3.1416) : p < .88 ? lo + (hi - lo) * sm((p - .10) / .66) : lo + (hi - lo) * (1 - ((p - .88) / .12) ** 2); };
const gust = (p) => { p = fr(p); return p < .32 ? 1.1 : p < .50 ? .75 : .45; };                                   // para bucha zaraz po zatrzasku
const tick = (p) => sm(fr(p) / .16);                                                                            // zapadka: ząb przeskakuje w chwili zatrzasku
const W4 = [0, 1, 2, 3], SGN = [-1, -1, -1, 1];                                                               // znak „w górę” dla klap
const idle = (t) => { const u = t / 24, h = u * TAU, c = u - .45, lag = [0, .10, .19, .05];                      // jeden oddech pieca na pętlę; klapy zatrzaskują się jedna po drugiej
  return { ...POSE, t, bx: .07 * S(h - .6), by: -.05 + .10 * S(h + .4), lean: .012 * S(h - .3), breath: .9 * S(h + .1), amp: .035, ph: h, head: [.10 * S(h - 1.2), .03 * S(h - .9)], halo: tick(c) / 11, gears: tick(c) / 4,
    armL: .025 * S(h - 1), foreL: .04 * S(h - 1.7), curlL: .10 + .10 * S(h - 2), armR: .035 * S(h - .8), foreR: .05 * S(h - 1.5), curlR: .10 * S(h * 2 - 1),
    wing: W4.map((j) => SGN[j] * .05 * S(h + .5 - j * .3)), open: W4.map((j) => bellows(c - lag[j], .12, .66)), cage: .04 + .05 * S(h + .2), heat: 1 + .20 * S(h + .3) + .05 * S(h * 3), flick: u, steam: .3 + u, em: (b) => gust(b / 24 - .45), em2: (b) => .55 * gust(b / 24 - .55) }; };
/** stopa pod szatą: podpora cofa się równo z marszem, potem ciężki przenos w przód; p = 0 to stąpnięcie */
const LOOP = 70 / .8 / 32, ST = .60, foot = (p) => { p = fr(p); const R = LOOP * ST / 2; if (p < ST) return [R - LOOP * p, 0, .25 * sm(1 - p / .2)]; const w = (p - ST) / (1 - ST); return [-R + 2 * R * sm(w), S(Math.PI * w ** .8), S(Math.PI * Math.min(1, w * .8 + .1))]; };
const press = (p) => { p = fr(p); return p < .16 ? sm(p / .16) : 1 - sm((p - .16) / .60); };                      // osiad: szybko w dół, powoli w górę
const walk = (t) => { const u = t / 24, h = u * TAU, two = 2 * h, p = fr(2 * u), [xr, yr, kr] = foot(u), [xl, yl, kl] = foot(u + .5), d = Math.max(press(u), press(u + .5));
  return { ...POSE, t, stepR: xr, upR: .62 * yr, kneeR: kr, stepL: xl, upL: .62 * yl, kneeL: kl, bx: .10 + .30 * S(h - .25), by: .20 - .62 * d, lean: .055 + .055 * S(h - .5) + .045 * d, breath: .6 * S(two), amp: .06, ph: h, head: [.12 + .06 * S(h - .9), .02 + .06 * d], halo: (Math.floor(2 * u + 1e-6) + tick(p)) / 11, gears: (Math.floor(2 * u + 1e-6) + tick(p)) / 4,
    armL: .02 - .17 * S(h - .5), foreL: .10 - .12 * S(h - 1.1), curlL: .22 + .12 * S(h - 1.4), armR: -.05 + .10 * S(h - .7), foreR: .04 + .10 * S(h - 1.3), curlR: -.12 + .12 * S(two - 1),
    wing: W4.map((j) => SGN[j] * (.02 + .09 * sm((fr(p - .03 * j) - .15) / .6) * (fr(p - .03 * j) < .88 ? 1 : 0))), open: W4.map((j) => bellows(p - .035 * [0, 1, 2, 0][j], .06, .80)), cage: .05 + .22 * press(p * .9), heat: 1.0 + .38 * (1 - p) ** 2 + .10 * sm(p), flick: u, steam: .3 + u, em: (b) => 1.12 * gust(b / 12), em2: (b) => .95 * gust(b / 24) }; };
const MID = () => ({ ...mix(idle(0), { ...walk(0), stepL: 0, stepR: 0, upL: 0, upR: 0, kneeL: 0, kneeR: 0, by: 0, halo: 0, gears: 0 }, .4), t: 0 }), BACK = (b, ...skip) => Object.fromEntries(Object.keys(b).filter((k) => (typeof b[k] === 'number' || Array.isArray(b[k])) && !['t', 'halo', 'gears', 'flick', 'steam', 'ph', 'amp', 'dx', 'dis', 'sink', ...skip].includes(k)).map((k) => [k, b[k]]));
const run = (q, t) => { q.t = t; q.flick = t / 22; q.steam = .3 + t / LIFE; q.ph = t / 24 * TAU; q.amp = .06; return q; };
const hail = (t, a) => a * (Math.floor(t) % 2 ? 1 : -1) * (.7 + .3 * S(Math.floor(t) * 2.7));
const base = { idle, walk,
  // zamach: klapy zamykają się i kulą, potem szeroki wdech – wszystko na sztorc, kraty się rozchodzą, ręka w górę; cios: klapy zatrzaskują się jak miech, ręka spada, z brzucha bucha żar
  attack: (t) => { const b = MID(), q = keys(b, [[2.5, { by: -.34, bx: -.06, lean: .03, open: [.04, .04, .04, .04], wing: [.10, .14, .12, -.16], cage: 0, heat: .85, armR: -.10, curlR: -.4, head: [0, .10] }],
      [8, { by: .22, bx: -.42, lean: -.13, wing: [-.20, -.36, -.30, .56], open: [1.05, 1, 1, 1.05], cage: .95, heat: 1.6, head: [-.10, -.10], armL: -.34, foreL: -.30, curlL: -.5, armR: .10, foreR: 1.05, curlR: -.45, breath: 2.2, upR: .1, stepR: 0 }],
      [9, { by: .26, bx: -.48, lean: -.15, wing: [-.23, -.40, -.33, .62], cage: 1.05, heat: 1.7, armR: .06, foreR: 1.22, upR: .55, stepR: .45, kneeR: 1 }],
      [10, { by: -.62, bx: .62, lean: .17, wing: [.12, .20, .20, -.26], open: [.02, .02, .02, .02], cage: 1.15, heat: 1.7, head: [.16, .14], armL: .12, foreL: .10, curlL: .4, armR: .74, foreR: -.62, curlR: .35, breath: -1, upR: 0, stepR: .95, kneeR: .5 }, 1],
      [11, { by: -.74, bx: .70, lean: .19, armR: .70, foreR: -.78, curlR: .45 }], [12, { armR: .58, foreR: -.74 }], [12.5, { cage: .55, heat: 1.35, open: [.10, .10, .10, .10] }], [13.5, { by: -.45, lean: .13, bx: .45 }], [17.99, BACK(b)]], t);
    q.halo = (sm((t - 2) / 7) + sm((t - 9) / 1.5)) / 11; q.gears = (sm((t - 2) / 7) + sm((t - 9) / 1.5)) / 4; q.em = (c) => c > 9.2 && c < 12.5 ? 1.45 : c < 0 ? gust(c / 12) : c < 3 ? .8 : .18; q.em2 = (c) => c > 9 && c < 13 ? 1.5 : .15; q.blast = t >= 10 ? { t: t - 10, pow: 1, up: .10 } : null; return run(q, t); },
  // trafienie: cała masa w tył, klapy się zatrzaskują i dzwonią, z klatki sypią się iskry, zawór puszcza parę
  hit: (t) => { const b = MID(), q = keys({ ...b, bx: b.bx - .26, lean: -.09, by: -.10, open: [.05, .05, .05, .05], heat: 1.6, cage: .5, head: [-.2, -.14], armL: -.18, armR: .18, foreR: .2 }, [[1.2, { bx: b.bx - .44, lean: -.15, by: -.22, head: [-.26, -.18], armL: -.30, foreL: -.25, curlL: -.4, armR: .30, foreR: .38, curlR: .35 }], [2.5, { heat: 1.25, cage: .15 }], [3.6, { by: -.30, bx: b.bx - .10, lean: .02 }], [7.6, BACK(b)]], t);
    q.halo = -.35 / 11 * jolt(t, 0, 1.1, .5); q.em = (c) => c > -.5 && c < 2.5 ? 1.3 : gust(c / 12); q.em2 = (c) => c > -.5 && c < 3 ? 1.6 : .2; q.blast = { t: t + .8, pow: .5, up: .5 }; return run(q, t); },
  // śmierć: przeciążenie (klapy łopoczą, kraty pękają, żar bucha 4) → klapy odpadają po kolei (5–12), kolana puszczają → osiada w szacie i wali się na bok (17), aureola odtacza się i kładzie → żar gaśnie, stos się kruszy
  die: (t) => { const b = MID(), dq = (t) => keys({ ...b, bx: b.bx - .3, lean: -.10, by: -.1, heat: 1.6, cage: .4, head: [-.2, -.16], armL: -.2, armR: .2 }, [[3, { by: .16, bx: -.20, lean: -.12, wing: [-.16, -.26, -.24, .42], open: [1, .95, 1, 1], heat: 1.7, cage: .5, head: [-.1, -.30], armL: -.42, foreL: -.35, curlL: -.6, armR: .45, foreR: .55, curlR: .4 }],
      [4, { cage: 1.7, by: -.20, bx: -.42, lean: -.18, open: [.1, .1, .1, .1] }, 1], [6, { armL: -.30, armR: .10, foreR: .1 }], [8, { sink: 1.1, bx: -.1, lean: .03, head: [0, .10], armR: -.42, foreR: -.2, armL: .02, foreL: .1, curlR: -.2 }], [10, { sink: 1.35, heat: 1.45 }], [13.5, { sink: 3.5, lean: .16, head: [.1, .26], heat: 1.1 }, 1], [17, { sink: 4.35, lean: 1.02, bx: .30, head: [.1, .42], heat: .8 }, 1], [18.5, { sink: 4.25, lean: .95 }], [20, { sink: 4.4, lean: 1.04, heat: .45 }], [24, { heat: .05 }], [27, { heat: 0 }]], t), q = dq(t);
    if (t < 4) { q.bx += hail(t, .06); q.open = q.open.map((o, j) => clamp(o + (Math.floor(t + j) % 2 ? .3 : -.45), 0, 1.1)); q.wing = q.wing.map((w, j) => w + hail(t + j, .05)); }
    const drop = (t0, H, x, r, rx, T, z = 0) => { const s = t - t0; if (s <= 0) return null; const u = clamp(s / T), v = clamp((s - T) / 3); const k = dq(t0), g = { dx: k.dx, bx: k.bx, by: k.by, sink: k.sink, lean: k.lean, head: k.head }; return { g, s, x: x * u + x * .14 * sm(v), y: -H * 1.3 * u * u + .4 * S(Math.min(1, s / 3) * Math.PI) * (s < 3 ? 1 : 0), z: z * u, r: r * sm(u) + r * .10 * jolt(s, T, 1.6, .5), rx: rx * sm(u), hop: s > T ? .30 * S(clamp((s - T) / 3) * Math.PI) : 0 }; };
    q.fall = { wing: [drop(11, 11.5, -1.0, .30, -1.05, 4.2, 1), drop(8.5, 9.8, -.5, -.85, -1.0, 4, 1.6), drop(6, 7.8, -1.3, -.55, -1.15, 3.6, 2.2), drop(4.6, 10.2, 1.7, .34, -1.05, 4, 1.4)], armL: drop(14, 5.0, -.8, -.9, 0, 2.6, 1), armR: null, halo: null };
    const ho = t - 13.2; if (ho > 0) { const T = 3.2, u = clamp(ho / T), ro = clamp((ho - T) / 5.5), k = dq(13.2), hx = 3.4 * u + 2.0 * (1 - (1 - ro) ** 2), ly = sm((ho - T - 3) / 3); q.fall.halo = { g: { dx: k.dx, bx: k.bx, by: k.by, sink: k.sink, lean: k.lean, head: k.head }, x: hx, y: -9 * u * u, z: 2.5 * u, r: -hx * .85, rx: -1.25 * ly - .10 * jolt(ho, T + 6, 2, .5), hop: ho > T ? .38 * S(clamp((ho - T) / 2.4) * Math.PI) : 0 }; }
    q.halo = t / 40; q.gears = -t / 30; q.em = (c) => c < 4 ? 1.2 : c < 9 ? 1.5 : c < 15 ? .7 : 0; q.em2 = (c) => c < 10 ? 1.5 : 0; q.em3 = (c) => c > 3.5 && c < 9 ? 1.25 : c > 16 && c < 20 ? .8 : 0; q.puff = 1 - sm((t - 20) / 7); q.blast = t >= 4 && t < 13 ? { t: t - 4, pow: 1.05, up: .55 } : t >= 17 ? { t: t - 17, pow: .5, up: .75 } : null; q.dis = Math.max(0, (t - 21) / 6.4); return run(q, t); } };
// --- sprężyny
const TOP = (q) => q.dx + q.bx + 4.2 * q.lean, soft = (x, m) => m * Math.tanh(x / m), cache = {};
function sim(name) { if (cache[name]) return cache[name]; const T = tape(name), n = T.frames, N = 12, dt = 1 / T.fps / N, B = (i) => base[name](T.loop && name !== 'attack' ? ((i / N) % n + n) % n : Math.max(0, i / N)), loop = T.loop && name !== 'attack', out = [], F = ['w0', 'w1', 'w2', 'w3', 'ch', 'hem', 'hx', 'hy', 'fL', 'fR', 'o'], x = {}, v = {}, a = {}; for (const f of F) x[f] = v[f] = a[f] = 0;
  if (name === 'hit') { v.w0 = 2.6; v.w1 = 3.4; v.w2 = 3.8; v.w3 = -3.6; v.ch = 9; v.hem = 2; } if (name === 'die') { v.w0 = 2; v.w1 = 2.6; v.w2 = 3; v.w3 = -2.8; v.ch = 7; v.hem = 1.5; }
  const fast = name === 'hit' ? 1.7 : 1, osc = (f, w, z, drive) => { w *= fast; a[f] = -w * w * x[f] - 2 * z * w * v[f] + drive; v[f] += a[f] * dt; x[f] += v[f] * dt; }, L = 85;
  const q0 = Array.from({ length: n * N + 2 }, (_, i) => { const q = B(i); return [TOP(q), q.by - q.sink * .4]; }), at = (i) => loop ? q0[((i % (n * N)) + n * N) % (n * N)] : q0[clamp(i, 0, n * N + 1)];
  for (let i = loop ? -n * N * 6 : 0; i < n * N; i++) { if (i >= 0 && i % N === 0) out.push({ ...x }); const d2 = (k) => clamp((at(i + 2)[k] - 2 * at(i)[k] + at(i - 2)[k]) / dt / dt / 4, -L, L), ax = d2(0), ay = d2(1);
    osc('w0', 9.5, .13, ay * .30 + ax * .05); osc('w1', 12, .13, ay * .40 + ax * .16); osc('w2', 13.5, .13, ay * .42 + ax * .22); osc('w3', 11, .13, -ay * .36 + ax * .10);
    osc('ch', 6.5, .10, -ax * 1.3); osc('hem', 6, .32, -ax * .22); osc('hx', 9, .3, -ax * .10); osc('hy', 11, .28, -ay * .10); osc('fL', 7.5, .2, -ax * .16); osc('fR', 9, .2, -ay * .22); osc('o', 22, .10, ay * .9); }
  return cache[name] = out; }
export function pose(name, i) {
  if (!base[name]) return { ...POSE };
  const q = base[name](i), s = { ...sim(name)[Math.round(i)] }, T = tape(name), left = T.frames - i; if ((name === 'attack' || name === 'hit') && left < 3.5) for (const f in s) s[f] *= .2 + .8 * (left - 1) / 2.5;   // koniec schodzi do marszu
  if (q.fall) W4.forEach((j) => { const f = q.fall.wing[j]; if (f) s['w' + j] *= Math.exp(-f.s * .5); });
  q.wing = q.wing.map((w, j) => w + soft(s['w' + j], .26)); q.wz = q.wz.map((w, j) => w + soft(s['w' + j], .3) * .5); q.open = q.open.map((o, j) => clamp(o + soft(s.o, .12) * (j % 2 ? -1 : 1), 0, 1.15));
  q.chain = soft(s.ch, 1.6); q.hem += soft(s.hem, .55); q.head = [q.head[0] + soft(s.hx, .2), q.head[1] + soft(s.hy, .16)]; q.foreL += soft(s.fL, .3); q.foreR += soft(s.fR, .22); return q; }
