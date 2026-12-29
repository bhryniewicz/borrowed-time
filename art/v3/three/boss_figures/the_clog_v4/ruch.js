// Ruch Zatora: pose(taśma, chwila w klatkach, także ułamkowa) -> pola POZY dla figure.js. Góra masy czyta pozę sprzed `lag` klatek (q.late),
// więc kaptur dogania brzuch. Pętle są funkcją fazy (całkowite krotności), jednorazowe – kluczami.
const TAU = 6.28319, S = Math.sin, cl = (x) => Math.max(0, Math.min(1, x)), sm = (x) => { x = cl(x); return x * x * (3 - 2 * x); };
export const POSE = { rest: {
  ph: .6, amp: .05, lag: 0,          // faza i siła powolnego kołysania masy, lag = o ile góra się spóźnia (faza)
  dx: 0, lean: 0, sag: 0,            // przesunięcie, przechył góry, osiadanie (0..1: niżej i szerzej)
  front: 0, rear: 0,                 // przód i tył masy przy podłodze: pełznięcie
  press: 0, bulb: .55,               // ciśnienie: rozdęcie (0..1) i wysokość pęcherza (0 dół..1 kaptur)
  head: 0, hood: 0,                  // pochylenie kaptura, uniesienie kaptura
  open: 1, m1: 0, m2: 0, m3: 0, m4: 0, m5: 0, m6: 0, m0: 0,   // rozwarcie ujść: wspólne i dodatek każdego (0 = kaptur)
  drip: 1, run: .25, boil: 0, swing: 0,   // długość strug, faza zgrubień (0..1, pętla), siła bulgotu, wychylenie zwisów
  dropU: 0, dropK: 0, bub: 0,        // krople i bąble: faza pętli, wielkość (0 = brak)
  jetA: 0, jetB: 0, splash: 0, burst: 0, burstR: 3,   // wyrzut szlamu (czoło, ogon), jego rozbryzg, rozprysk masy i zasięg
  wheel: 0, wflat: .95, wrot: 0, wx: 0, wy: 0,        // obrót zaworu; okno: spłaszczenie (leży), przechył, przesunięcie
  armL: 0, armR: 0, foreL: 0, foreR: 0, curlL: 0, curlR: 0,   // barki, łokcie (L: − w górę, R: + w górę), zaciśnięcie palców
  gripL: null, gripR: null, rock: 0, // chód: dłoń trzyma posadzkę [x, y, kąt dłoni, wysunięcie w głąb]; kołysanie twarzy (rad)
  pipe: 0, rattle: 0,                // przechył rur, ich drżenie
  spark: 1, sph: 0, dim: 1,          // wyładowania (0 = brak), ich kształt, światło szyby
  melt: 0, sink: 0, dis: 0, rip: 0 } };       // topnienie w kałużę, tonięcie rąk, rozpad od dołu, rozdarcie
// n klatek, fps, pętla, klatka zdarzenia, opóźnienie góry w klatkach
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null, lag: 3 }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null, lag: 3.5 },
  { name: 'attack', frames: 16, fps: 14, loop: false, hit: 10, lag: .9 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0, lag: .8 }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 16, lag: 1.2 }];
export const REST = ['rest', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
const mix = (a, b, w) => Object.fromEntries(Object.keys(a).map((k) => [k, typeof a[k] === 'number' ? a[k] + ((b[k] ?? a[k]) - a[k]) * w : a[k]]));
/** klucze [[klatka, pola…]]: pola przechodzą gładko do następnego klucza, w którym występują */
const keys = (base, K, t) => { const o = { ...base }, F = new Set(K.flatMap((k) => Object.keys(k[1]))); for (const f of F) { const L = K.filter((k) => f in k[1]); let p = [0, { [f]: base[f] }], v = null; for (const k of L) { if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
const wrap = (u) => u - Math.floor(u), hump = (u, a, b, c) => { u = wrap(u - a); b -= a; c -= a; return u < b ? sm(u / b) : u < c ? 1 - sm((u - b) / (c - b)) : 0; };   // szczyt w b, zero w a i c
/** skok pełznięcia: krótkie pchnięcie do przodu, potem masa zostaje w tyle za marszem */
const haul = (u) => { u = wrap(u); return sm((u - .12) / .36) - u - .02; };
/** droga na pętlę chodu: walk_px_s 45 × 2 s / (0,807 px ekranu na px taśmy × 32) – dłoń na posadzce się nie ślizga */
const STEP = 3.485, HOLD = .60;
/** ręka: u 0…HOLD trzyma posadzkę (względem masy jedzie w tył), potem odrywa się i sięga w przód -> [x, y, kąt, palce] */
const grip = (u, xf, y0) => { u = wrap(u); if (u < HOLD) { const g = u / HOLD, hook = sm(g / .2), off = sm((g - .84) / .16); return [xf - STEP * u, y0 - .06 * hook * (1 - off) + .10 * off, -.10 * hook + .10 * off, .04 + .34 * hook - .14 * off]; }
  const g = (u - HOLD) / (1 - HOLD), e = sm(g), up = S(Math.PI * g ** .85); return [xf - STEP * HOLD * (1 - e), y0 + .10 * (1 - g) + 1.35 * up, .22 * up, .24 * (1 - g) - .42 * up + .04 * g]; };
const loop = (name, t) => { const u = wrap(t / 24), h = u * TAU, q = { ...POSE.rest }, walk = name === 'walk';
  q.ph = .6 + h; q.run = .25 + u; q.dropU = u; q.dropK = 1; q.bub = 1; q.sph = Math.floor(u * 12) * .31; q.spark = .55 + .45 * S(Math.floor(u * 12) * 2.4); q.boil = .10; q.amp = walk ? .035 : .06;
  if (!walk) {   // ciśnienie rośnie od dołu, dochodzi do kaptura i uchodzi ujściami
    const p = hump(u, .06, .62, .86), out = hump(u, .56, .74, 1.02); q.press = .72 * p; q.bulb = .12 + .78 * sm((u - .06) / .64); q.sag = .10 + .30 * out - .08 * p + .12 * S(h - 2.2) ;
    q.hood = .05 + .28 * hump(u, .42, .68, .98); q.head = .05 * S(h - 2.4) - .07 * out; q.lean = .13 * S(h - 1); q.open = 1 - .16 * hump(u, .1, .5, .7) + .34 * out; q.m0 = .30 * out; [1, 2, 3, 4, 5, 6].forEach((k) => { q['m' + k] = .16 * S(h * 2 + k * 1.9) * .5 + .30 * hump(u - [0, .10, .08, .02, -.02, -.08, -.14][k], .5, .62, .8); });
    q.drip = 1 + .22 * out - .10 * p; q.swing = .16 * S(h - 1.6); q.wheel = .62 * sm((u - .1) / .5) * (1 - sm((u - .64) / .12)) + (u > .7 ? .14 * S((u - .7) * 42) * Math.exp(-(u - .7) * 14) : 0); q.dim = 1 + .22 * p - .22 * out;
    q.armL = .09 * S(h - 1.4) - .07 * p; q.armR = -.09 * S(h - 1.7) + .07 * p; q.foreL = .10 * S(h - 2.2); q.foreR = -.10 * S(h - 2.5); q.curlL = .16 * S(h - 2.8); q.curlR = .16 * S(h - 3.1); q.rattle = .5 * p; q.pipe = .025 * S(h - 2); return q; }
  // pełznięcie: ręce na przemian sięgają, wbijają palce w posadzkę i ciągną; po każdym zaczepieniu masa rusza, brzuch faluje, tył i kaptur doganiają
  const v = wrap(u * 2), hv = v * TAU, A = 1.35, pull = hump(v, .06, .34, .66), land = hump(v, .46, .72, 1.04);
  q.front = A * haul(v) + .30; q.dx = A * haul(v - .12) + .30; q.rear = A * 1.05 * haul(v - .30) + .05; q.lean = .34 + .36 * S(hv - 1.1) + .10 * S(h - .6); q.sag = .10 + .62 * land - .18 * pull; q.press = .70 * pull + .10 * land; q.bulb = .06 + .70 * sm((v - .06) / .62);
  q.hood = .06 + .16 * S(hv - 2.2); q.head = -.05 + .10 * S(hv - 2.7) + .05 * S(h - 1); q.open = 1 + .24 * land - .12 * pull; [1, 2, 3, 4, 5, 6, 0].forEach((k) => { q['m' + k] = .15 * S(h * 2 + k * 1.7); }); q.rock = .13; q.drip = 1 + .16 * land; q.swing = -.18 + .50 * S(hv - 2.2);
  q.wheel = .40 * S(h - .6) + .16 * S(hv - 1.2); q.dim = 1 + .14 * pull; q.pipe = .055 * S(hv - 2.6); q.rattle = .4 * land;
  const R = grip(u, 8.45, 1.92), L = grip(u + .5, -3.55, 1.86); q.gripR = [R[0], R[1], -.12 + R[2], .5]; q.curlR = R[3]; q.gripL = [L[0], L[1], .52 + L[2], 1.9]; q.curlL = L[3]; return q; };
/** poza między staniem a dawnym chodem (28.12.2026): od niej liczone są cios, trafienie i śmierć – zmiana chodu ich nie rusza */
const WAS = {amp: 0.035, dx: 0.57, lean: 0.1537, sag: 0.06, front: 0.21, rear: 0.48, bulb: 0.18, head: -0.1019, hood: -0.0808, open: 1, m1: 0.1289, m2: -0.0332, m3: -0.1204, m4: 0.0642, m5: 0.1038, m6: -0.091, m0: 0, drip: 1, swing: -0.5019, wheel: -0.2852, armL: -0.0294, armR: 0.1591, foreL: 0.0374, foreR: -0.1055, curlL: 0.1511, curlR: -0.3492, pipe: -0.0258, dim: 1};
const MID = () => ({ ...mix(loop('idle', 0), WAS, .5), ph: .6, run: .25, dropU: 0, sph: 0 });
const back = (o, base) => Object.fromEntries(Object.keys(o).map((k) => [k, base[k]]));
function raw(name, t) {
  if (POSE[name]) return POSE[name]; if (name === 'idle' || name === 'walk') return loop(name, t);
  t = Math.max(0, t); const T = tape(name), base = MID(), u = t / T.frames, k2 = Math.floor(t);
  const live = (q) => { q.ph = base.ph + u * TAU; q.run = base.run + u; q.dropU = u; q.sph = k2 * .37; return q; };
  if (name === 'attack') { const m = { dx: 0, lean: 0, sag: 0, front: 0, rear: 0, press: 0, hood: 0, head: 0, open: 0, m0: 0, m2: 0, m4: 0, armL: 0, armR: 0, foreL: 0, foreR: 0, curlL: 0, curlR: 0, swing: 0, drip: 0, dim: 0, pipe: 0, wheel: 0, rattle: 0, spark: 0 };
    const q = keys(base, [[3, { sag: .75, lean: -.05, press: .35, bulb: .12, open: .70, dx: -.15, armR: -.12, curlR: .5, wheel: -.35, swing: .1 }],
      [7, { sag: .05, lean: -.80, press: 1.05, bulb: .50, dx: -.40, front: -.30, open: .55, hood: .12, head: .16, armR: .55, foreR: .35, curlR: -.45, armL: .34, foreL: .30, curlL: .35, wheel: 1.1, dim: 1.45, swing: -.35, drip: .7, rattle: 1.6, pipe: .05, spark: 1.4 }], [9, { bulb: .93, press: 1.15, lean: -.42, hood: .42, m0: .3, rear: 0, m2: 0, m4: 0, armR: .60, wheel: 1.6 }],
      [10, { lean: 1.95, dx: 1.25, front: 1.35, rear: .45, press: .40, sag: .30, hood: .10, head: -.26, open: 1.45, m0: .55, m2: .3, m4: .5, armR: -.10, foreR: -.25, curlR: .1, armL: .30, foreL: .25, curlL: .3, wheel: -.5, dim: .75, swing: .5, drip: 1.2, pipe: -.10, rattle: 1 }],
      [12, { lean: 1.75, sag: .66, press: .1, dx: 1.30, front: 1.45, rear: .8, armR: -.28, curlR: .45, swing: -.45, wheel: .25, dim: .8, pipe: .05 }], [15.999, { ...back(m, base), bulb: base.bulb }]], t);
    q.bub = 1; q.jetA = t < 9.2 ? 0 : cl((t - 9.2) / 1.25); q.jetB = t < 11 ? 0 : cl((t - 11) / 2.9) ** 1.1; q.splash = t < 10.1 ? 0 : cl((t - 10.3) / 4.4); return live(q); }
  if (name === 'hit') { const b = { ...base, dx: base.dx - .30, lean: -.45, press: .55, bulb: .62, open: 1.35, rip: .70, hood: -.10, head: .20, armL: .22, armR: .40, foreL: .25, foreR: .3, curlL: .3, curlR: -.4, swing: .5, dim: 1.5, wheel: .6, rattle: 2, pipe: .08, sag: 0 };
    const q = keys(b, [[1, { dx: base.dx - .38, lean: -.75, rip: .85, press: .75, swing: .9, open: 1.5, armR: .5 }], [3, { rip: .55, press: .1, sag: .55, dim: .5, swing: -.4, wheel: -.3, pipe: -.05, lean: -.1 }], [5, { rip: 0, open: 1.05, dx: base.dx + .12, lean: base.lean + .12 }], [7.5, { ...back({ dx: 0, lean: 0, press: 0, bulb: 0, open: 0, hood: 0, head: 0, armL: 0, armR: 0, foreL: 0, foreR: 0, curlL: 0, curlR: 0, swing: 0, dim: 0, wheel: 0, rattle: 0, pipe: 0, sag: 0 }, base) }]], t);
    q.burst = cl(.16 + t / 7.2) * (t > 6.4 ? 0 : 1); q.burstR = 3.2; live(q); q.ph = base.ph - 1.2 * (1 - u); q.run = base.run - .3 * (1 - u); q.dropU = wrap(1 - .2 * (1 - u)); return q; }
  // śmierć: zatkany zawór nie puszcza, ciśnienie rozdyma masę, brzuch pęka (klatka 8), wszystko spływa w kałużę, zawór pada na wierzch
  const q = keys({ ...base, lean: -.4, press: .4, bulb: .3, swing: .5, rip: .22, dim: 1.4, open: 1.2 }, [[2, { rip: 0, lean: .1, sag: .5, open: .6, press: .3, bulb: .2, wheel: -.4, dim: .7 }], [5, { sag: 0, press: 1.15, bulb: .42, wheel: 1.6, rattle: 2.5, dim: 1.35, spark: 1.3, armL: -.3, armR: .3, curlL: -.4, curlR: -.4 }],
    [7, { press: 1.65, bulb: .55, hood: .5, head: .12, open: .45, wheel: 3.4, rattle: 4, dim: 1.7, spark: 1.6, armL: -.55, armR: .42, foreL: -.3, foreR: .5, drip: .6, swing: 0, lean: -.1, melt: 0 }],
    [8, { press: .9, rip: .95, open: 2.0, m0: .5, dim: .9, drip: 1.3, swing: .8 }], [10, { press: 0, rip: .85, hood: -.2, spark: 0, dim: .8, swing: -.3, melt: .20, wheel: 3.9 }], [15, { melt: .84, rip: .45, open: 1.0, lean: .25, armL: -.95, armR: .95, foreL: -.5, foreR: .5, pipe: .25, rattle: 0, dim: .6, curlL: -.2, curlR: -.2 }],
    [19, { melt: .97, rip: 0, open: .7, pipe: .62, armL: -1.25, armR: 1.25, curlL: 1.0, curlR: 1.0, wheel: 4.2 }], [17, { sink: 0 }], [22.6, { melt: 1, sink: 1, dim: 0, armL: -1.35, armR: 1.35, foreL: -.2, foreR: .2, pipe: .80, drip: .5 }]], t);
  q.burst = t < 7.6 ? 0 : cl(.05 + (t - 7.6) / 6.5); q.burstR = 6.2; const f = sm((t - 10) / 6); q.wflat = .95 - .47 * f; q.wrot = -.10 * f; q.wy = .12 * f + (t > 15.6 && t < 19 ? .30 * 4 * ((t - 15.6) / 3.4) * (1 - (t - 15.6) / 3.4) : 0); q.dropK = 1 - f; q.bub = 1 - f; q.amp = base.amp * (1 - f); return live(q); }
export function pose(name, t) { const q = { ...raw(name, t) }, T = tape(name); if (T) q.late = raw(name, t - T.lag); return q; }
