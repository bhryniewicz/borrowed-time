// Ruch palacza: pose(taśma, chwila w klatkach) -> pola POZY dla figure.js. Ciężki piec: najpierw nogi, z opóźnieniem kocioł, na końcu ręce, komin i wskazówka.
// Pętle są funkcją fazy (całkowite krotności, koła o pełny obrót), jednorazowe – kluczami.
const TAU = 6.28319, S = Math.sin, clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), sm = (x) => { x = clamp(x); return x * x * (3 - 2 * x); };
const A = { dx: 0, bx: 0, lift: 0, lean: 0, squat: 0, body: 0, head: [0, 0], chim: 0, armN: 0, armF: 0, upN: 0, upF: 0, elbN: 0, elbF: 0, benN: 0, benF: 0, whN: .2, whF: .5, legN: [0, 0], legF: [0, 0], heat: 1, flick: 0, door: 0, needle: .6, smoke: .15, puff: 1, spark: .2, dis: 0 };
export const POSE = { a: A };
// próbne wychylenie: sprawdza stawy
POSE.proba = { ...A, lean: .07, squat: .5, body: -.04, head: [.12, .05], chim: -.05, armN: .3, armF: .1, upN: 2.4, upF: 1.2, benF: .4, elbN: .25, whN: 1.1, whF: 1.4, legN: [60, 34], legF: [-34, 0], heat: 1.25, flick: .6, door: .9, needle: 1.4, smoke: .5, puff: 1.2, spark: .6 };
export const REST = ['a', 0];
// n klatek, fps, pętla, klatka zdarzenia. walk: pętla = 68 px świata przy 35 px/s. charge i vent prowadzi scripts/ui/boss_fx/iron_stoker.gd (vent: 7 otwarcie, 12 pętla, 3 zamknięcie)
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null }, { name: 'walk', frames: 24, fps: 12.35, loop: true, hit: null },
  { name: 'attack', frames: 16, fps: 14, loop: true, hit: 10 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0 },
  { name: 'charge', frames: 12, fps: 16, loop: true, hit: null }, { name: 'vent', frames: 22, fps: 16, loop: true, hit: 4 }, { name: 'die', frames: 28, fps: 14, loop: false, hit: 11 }];
export const tape = (n) => TAPES.find((t) => t.name === n);
const lin = (a, b, w) => Array.isArray(a) ? a.map((v, i) => v + (b[i] - v) * w) : a + (b - a) * w;
/** klucze [[klatka, pola, zryw?]]: pole przechodzi gładko do następnego klucza, w którym występuje; zryw – przyspiesza do końca (uderzenie) */
const keys = (base, K, t) => { const o = { ...base }; for (const f of new Set(K.flatMap((k) => Object.keys(k[1])))) { let p = [0, base]; for (const k of K) { if (!(f in k[1])) continue; if (t < k[0]) { const u = (t - p[0]) / (k[0] - p[0]); o[f] = lin(p[1][f], k[1][f], k[2] ? u * u : sm(u)); break; } p = k; o[f] = k[1][f]; } } return o; };
/** wstrząs gasnący po chwili t0 (klatki): amplituda 1 */
const jolt = (t, t0, w = 1.9, d = .38) => t < t0 ? 0 : S((t - t0) * w) * Math.exp(-(t - t0) * d);
const idle = (t) => { const u = (t / 24) % 1, h = u * TAU;
  return { ...A, lift: .045 * S(h), squat: .10 - .07 * S(h), body: .012 * S(h - .6), lean: .01 * S(h - .3), head: [.05 * S(h - 1.2), .035 * S(h - 1)], chim: .016 * S(h - 1.5), armN: .035 + .035 * S(h - .9), armF: .035 + .035 * S(h - 1.1), upN: .10 + .07 * S(h - 1.4), upF: .06 + .07 * S(h - 1.8), elbN: .03 * S(h - 1.9), elbF: .03 * S(h - 2.1),
    whN: .2 + .22 * S(h - 1), whF: .5 - .2 * S(h - 1.4), heat: 1 + .16 * S(h * 2 - .5), flick: u, door: .02 + .02 * S(h * 2 + .5), needle: .6 + .12 * S(h - 1) + .05 * S(h * 5), smoke: .15 + u, puff: 1 + .1 * S(h - .4), spark: .2 + u }; };
/** noga: podpora = cofa się równo z marszem (60% pętli), potem ciężki przenos z uniesieniem */
const LOOP = 68 / .7849 / .4064, ST = .62, foot = (p) => { p = ((p % 1) + 1) % 1; const R = LOOP * ST / 2; if (p < ST) return [R - LOOP * p, 0]; const w = (p - ST) / (1 - ST); return [-R + 2 * R * sm(w), 46 * S(Math.PI * w ** .85)]; };
const walk = (t) => { const u = (t / 24) % 1, h = u * TAU, two = 2 * h, hitDown = Math.max(0, S(two + .1)) ** 1.4;      // dwa stąpnięcia na pętlę
  return { ...A, legN: foot(u), legF: foot(u + .5), bx: .26 * S(h - .15) + .10, lift: -.06 + .10 * S(two - 1.9), squat: .10 + .40 * hitDown, lean: .055 + .045 * S(h + .1) + .02 * S(two - .4), body: .035 * S(two - 1.1) + .03 * S(h - .5), head: [.07 * S(h - .9), .03 + .06 * S(two - 1.7)],
    chim: -.05 + .05 * S(two - 2.0) + .025 * S(h - 1), armN: .07 + .05 * S(two - 1.4), armF: .05 + .05 * S(two - 1.6), upN: .16 - .42 * S(h - .75), upF: .16 + .40 * S(h - .9), elbN: .06 * S(two - 2.1), elbF: .06 * S(two - 2.3), benN: .22 - .14 * S(h - 1.2), benF: .20 + .14 * S(h - 1.3),
    whN: .2 - h, whF: .5 + h, heat: 1.0 + .28 * S(two - .1), flick: u, door: .03 + .05 * Math.max(0, S(two - .3)), needle: .65 + .22 * S(two - .8), smoke: .15 + u, puff: 1.05 + .16 * S(two - .9), spark: .2 + u }; };
const shake = (t, a) => a * ((Math.floor(t) % 2 ? 1 : -1) * (.7 + .3 * S(Math.floor(t) * 2.7)));
const charge = (t) => { const u = (t / 12) % 1, h = u * TAU;                                                             // ciśnienie rośnie: przysiad, koła do brzucha, wszystko drży
  return { ...A, squat: .62 + .05 * S(h), bx: shake(t, .045), lean: .07, body: .02 * S(h * 2) + shake(t + 1, .006), head: [.04 * S(h), .10 + .03 * S(h * 2)], chim: shake(t, .018), armN: -.36 + shake(t, .012), armF: -.34 + shake(t + 1, .012), upN: .50 + .05 * S(h * 2), upF: .46 + .05 * S(h * 2 - .6), benN: .45, benF: .45, elbN: -.10, elbF: -.10,
    whN: .2 - h, whF: .5 + h, legN: [14, 0], legF: [-16, 0], heat: 1.22 + .16 * S(h * 2), flick: u, door: .05 + .04 * (t % 2 ? 1 : 0), needle: 1.75 + shake(t, .09), smoke: .15 + u, puff: 1.18 + .06 * S(h * 2), spark: .2 + u }; };
const ventLoop = (u) => { const h = u * TAU; return { ...A, squat: .34 + .05 * S(h - .5), lift: .03 * S(h * 2), bx: -.02 + .03 * S(h * 3), lean: -.055 + .018 * S(h), body: .016 * S(h * 2 - .7), head: [-.04 + .05 * S(h - 1), -.10 + .04 * S(h * 2 - 1.2)], chim: .03 * S(h * 2 - 1.6), armN: .30 + .04 * S(h - .8), armF: -.02 + .03 * S(h - 1), upN: .30 + .06 * S(h - 1.2), upF: .46 + .06 * S(h - 1.5),
    benN: .15, benF: .15, elbN: .08 + .04 * S(h * 2 - 2), elbF: .02 + .04 * S(h * 2 - 2.2), whN: .2 - h, whF: .5 + h, legN: [18, 0], legF: [-20, 0], heat: 1.32 + .14 * S(h * 3), flick: u, door: .96 + .035 * S(h * 2 - .8), needle: .35 + .10 * S(h * 2), smoke: .15 + u, puff: .85 + .08 * S(h * 2), spark: .2 + u }; };
export function pose(name, t) {
  if (POSE[name]) return { ...POSE[name] };
  if (name === 'idle') return idle(t); if (name === 'walk') return walk(t); if (name === 'charge') return charge(t);
  t = Math.max(0, t); const b = idle(0), n = tape(name).frames, run = (q) => { q.flick = t / 18; q.smoke = .15 + t / 24; q.spark = .2 + t / 16; return q; };
  if (name === 'attack') { // cofnięcie i oba koła nad głowę, żar rośnie; łupnięcie w dół i w przód; wstrząs przez cały kocioł
    const q = keys(b, [[3, { squat: .42, bx: -.12, lean: -.03, legN: [0, 0], armN: .10, armF: .06, upN: -.25, upF: -.2, benN: .2, benF: .2, heat: 1.05 }],
      [5, { armF: -.16, benF: .6 }], [6, { armF: .45 }],
      [8, { squat: .16, lift: .02, bx: -.30, lean: -.13, body: -.04, head: [-.10, -.12], chim: .07, armN: .06, armF: .78, upN: 2.00, upF: 2.10, benN: .45, benF: .40, elbN: .12, elbF: .05, heat: 1.36, needle: 1.7, puff: 1.2, door: .03, legN: [30, 26] }], [9, { upN: 2.10, upF: 2.24, bx: -.32, lean: -.15, legN: [46, 30] }],
      [10, { squat: 1.0, lift: -.05, bx: .42, lean: .17, body: .07, head: [.10, .20], chim: -.10, armN: .30, armF: .02, upN: .34, upF: .55, benN: .05, benF: .1, elbN: .16, elbF: -.06, heat: 1.55, door: .22, legN: [58, 0] }, 1], [11, { squat: 1.1, chim: .10, needle: .4, puff: 1.35, upN: .26, upF: .46, door: .30 }], [12.5, { squat: .62, chim: -.05, door: .06, heat: 1.25 }],
      [15.999, Object.fromEntries(Object.keys(b).filter((k) => !['flick', 'smoke', 'spark', 'whN', 'whF', 'dis', 'dx'].includes(k)).map((k) => [k, b[k]]))]], t);
    const j = jolt(t, 10); q.head = [q.head[0], q.head[1] + .06 * j]; q.elbN += .08 * j; q.elbF -= .06 * j; q.needle += .5 * jolt(t, 10, 2.6, .5); q.whN = .2 - TAU * sm(t / 9) - TAU * sm((t - 9) / 6); q.whF = .5 + TAU * sm(t / 9) + TAU * sm((t - 9) / 6); return run(q); }
  if (name === 'hit') { // cios wchodzi w kocioł: cała masa w tył, krata dzwoni, żar bucha, ręce i komin dolatują później
    const q = keys({ ...b, bx: -.20, lean: -.09, armF: -.06, benF: .35, squat: .30, body: -.06, heat: 1.6, door: .34, needle: 1.9, head: [-.12, -.14], puff: 1.25, chim: -.02 }, [[1, { bx: -.26, lean: -.12, squat: .42, body: -.06, door: .42, armN: .24, armF: -.12, upN: .42, upF: .50, chim: .10 }], [3, { bx: -.24, lean: -.05, heat: 1.35, door: .10, head: [.05, .08], armN: .30, upN: .34, needle: .2, chim: -.07 }], [5, { door: .16, needle: 1.0, body: .02, chim: .03 }], [7.5, Object.fromEntries(['bx', 'lean', 'squat', 'body', 'heat', 'door', 'needle', 'head', 'puff', 'chim', 'armN', 'armF', 'upN', 'upF', 'benF'].map((k) => [k, b[k]]))]], t);
    q.whN = .2 - TAU * sm(t / 7.5); q.whF = .5 + TAU * sm(t / 7.5); return run(q); }
  if (name === 'vent') { if (t >= 7 && t < 19) return ventLoop((t - 7) / 12); const c = charge(0), v = ventLoop(0);
    if (t < 7) { const q = keys({ ...c, door: .10, heat: 1.4, whN: v.whN, whF: v.whF }, [[2, { squat: .72, door: .16, lean: .09, heat: 1.5, needle: 1.9 }], [4, { squat: .25, door: 1.10, lean: -.10, bx: -.14, body: -.04, head: [-.1, -.2], armN: .40, armF: -.02, upN: .22, upF: .6, benN: .1, benF: .3, heat: 1.6, needle: .9, chim: .07, legN: [18, 0], legF: [-20, 0], puff: 1.0 }], [5, { door: .90 }], [6.99, Object.fromEntries(Object.keys(v).filter((k) => !['flick', 'smoke', 'spark'].includes(k)).map((k) => [k, v[k]]))]], t); q.flick = ((t - 7) / 12 + 1) % 1; q.smoke = .15 + (t - 7) / 12; q.spark = .2 + (t - 7) / 12; return q; }
    const q = keys(v, [[2, { door: .10, heat: 1.15, lean: .03, bx: .10, squat: .30, armN: .12, armF: .06, body: .03 }], [2.6, { door: 0 }], [3, { heat: 1.05 }]], t - 19); q.door = [.62, .14, .04][Math.floor(t - 19)]; q.flick = (t - 19) / 12; q.smoke = .15 + (t - 19) / 12; q.spark = .2 + (t - 19) / 12; return q; }
  // ŚMIERĆ: przegrzanie (0–5) → wybuch przez kratę, kolana puszczają (5–10) → kocioł o posadzkę (11): komin, ręce i nogi odpadają, łuski lecą → żar gaśnie → popiół (20–27)
  const q = keys({ ...b, squat: .30, bx: -.1, armF: -.04, benF: .4, upF: .3, heat: 1.35, door: .25, needle: 2.0 }, [[4, { squat: .15, lift: .10, lean: -.03, heat: 1.6, door: .10, needle: 2.4, armN: .34, armF: -.02, upN: .2, upF: .55, head: [0, -.12], puff: 1.35, chim: .03 }], [6, { door: 1.18, lean: -.11, bx: -.20, body: -.04, heat: 1.7, head: [-.1, -.28], squat: .5, armN: .50, armF: -.06, upF: .7 }], [9, { squat: 1.25, lean: .02, bx: -.1, legN: [34, 0], legF: [-30, 0], door: .95, chim: .06 }], [11, { lean: .05, body: .03, head: [.08, .16], heat: 1.5, needle: .3, puff: .9 }], [14, { door: 1.05 }], [15, { heat: .95, puff: .5 }], [22, { heat: .12, puff: 0, needle: 0 }], [27, { heat: 0 }]], t);
  if (t < 6) { q.bx += shake(t, .05); q.chim += shake(t, .02); q.needle += shake(t, .1); }
  const d = t - 9, fall = {}; if (d > 0) { const y = -.90 * clamp(d / 2) ** 2 + .16 * Math.max(0, S(clamp((t - 11) / 3) * Math.PI)) * (t > 11 ? 1 : 0);          // reszta drogi kotła do posadzki (po squat) + jedno odbicie
    fall.body = { x: .1 * sm(d / 4), y, r: -.09 * sm((t - 11) / 4) + .05 * jolt(t, 11, 1.5, .5), raw: true };
    fall.legN = { x: .55 * sm(d / 2.5), y: 0, r: -1.18 * clamp(d / 3) ** 1.6 }; fall.legF = { x: -.35 * sm(d / 2.5), y: 0, r: 1.12 * clamp(d / 3) ** 1.6 }; }
  const drop = (t0, x, r, T, z = 0) => { const s = t - t0; if (s <= 0) return null; const u = clamp(s / T), v = clamp((s - T) / 2.6); return { x: x * u + x * .18 * sm(v), y: -.17 * s * s * 1.6 + .6 * Math.min(s, 3) * .5, z, r: r * u + r * .12 * sm(v), hop: .28 * S(v * Math.PI) }; };
  const pl = (n, f) => { if (f) fall[n] = f; }; pl('armN', drop(10, .75, .42, 3.2, 1.2)); pl('armF', drop(10.6, .75, -.12, 3.4, 1.2)); pl('chim', drop(11, -3.3, 1.75, 5.5, 1.6)); pl('head', drop(12, .55, -.62, 4.5, 1.6));
  q.fall = fall; q.shed = t > 11 ? (t - 11) / 14 : null; q.dis = Math.max(0, (t - 19.5) / 9.3); q.whN = .2 - .9 * t * .3; q.whF = .5 + .8 * t * .3; return run(q); }
