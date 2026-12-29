// Poza automatu – jeden obiekt. pose(taśma, klatka) składa klatkę: ciało z funkcji `cialo` (ciężar: przechył, podskok, ugięcie), a kapelusz, głowa, szata
// i dźwignia to sprężyny liczone w czasie za ciałem (`sprezyny`), więc spóźniają się i dobujają same.
export const POSE = {
  claw: 0,                    // 0 = czysty automat (dźwignia na skrzyni, puste rękawy), 1 = szpon i pięść z ilustracji
  reel: [0, 0, 0],            // obrót bębnów w symbolach (1 = następny symbol); całkowite = symbol na linii; 3 symbole = pełny wzór
  blur: [0, 0, 0],            // 0..1 rozmazanie bębna w biegu
  lever: 0,                   // kąt dźwigni (rad): 0 = spoczynek, ok. 1.9 = pociągnięta do widza i w dół (mieści się w kadrze)
  hop: 0, tilt: 0, squash: 0, dx: 0,   // podskok całej skrzyni (j.), przechył na krawędzi podstawy (rad), ugięcie sprężyn 0..1, przesunięcie w bok
  cab: 0,                     // dodatkowe kołysanie skrzyni względem podstawy (rad)
  hat: [0, 0, 0, 0],          // kapelusz: dx, dy, obrót, głębia (spóźnia się za skrzynią)
  head: [0, 0],               // głowa z trzema lampami: dx, dy
  eyes: [1, 1, 1],            // trzy zielone lampy (oczy) 0..1
  glow: 1, ember: 1,          // żar bębnów i żar w wypłacie
  lamp: [0, 0, 0],            // lampki w belkach: jasność 0..1, faza biegu (co trzecia świeci), błysk wszystkich
  coins: 0, spread: 1,        // faza krążenia monet, rozrzut
  pour: -1,                   // wypłata: -1 brak, 0..1 – strumień monet z wypłaty na posadzkę
  ph: 0, amp: .05, trail: 0,  // falowanie szaty: faza, siła, odwianie w tył
  out: [[0, 0, 0, 0], [0, 0, 0, 0], [0, 0, 0, 0]],   // awaria: każdy bęben wypada (dx, dy, obrót, 0..1 oderwanie od skrzyni)
  panel: 0,                   // awaria: 0..2 górna belka i ozdoba odpadają
  tear: 1, dis: 0,            // strzępy szaty; rozpad szaty od dołu
  flap: 0, lag: 0,            // szata: unoszenie końców (+ w górę), wleczenie w bok
  crush: 0, fade: 0,          // awaria: brzuch składa się w harmonijkę 0..1; całość w popiół 0..1
  ball: [0, 0, 0], cfall: 0,  // kula dźwigni: x, y, 0..1 oderwanie; monety z powietrza spadają 0..1
};
const PI = Math.PI, TAU = PI * 2, S = Math.sin, C = Math.cos, cl = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), sm = (a, b, x) => { x = cl((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const ring = (x, k, w) => (x < 0 ? 0 : Math.exp(-k * x) * C(w * x)), hill = (x) => (x > 0 && x < 1 ? 4 * x * (1 - x) : 0);
// taśma, klatki, fps, pętla, klatka zdarzenia
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null },
  { name: 'attack', frames: 20, fps: 16, loop: false, hit: 11 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0 }, { name: 'die', frames: 28, fps: 14, loop: false, hit: 15 },
  { name: 'a', frames: 1 }, { name: 'b', frames: 1 }];
/** klucze [[klatka, wartość]] z miękkim przejściem */
const key = (K, t) => { let p = K[0]; for (const k of K) { if (t <= k[0]) return k[0] === p[0] ? k[1] : p[1] + (k[1] - p[1]) * sm(p[0], k[0], t); p = k; } return p[1]; };
/** ciało: ciężka skrzynia; te cztery pola napędzają sprężyny */
const cialo = (n, t) => {
  if (n === 'idle') { const h = t / 24 * TAU; return { squash: .34 - .34 * C(h) + .10 * S(h * 2), hop: 0, tilt: 0, dx: 0, cab: .013 * S(h - .6) }; }
  if (n === 'walk') {                                                      // kolebie się: opiera na krawędzi, przeskakuje, siada z hukiem – raz na lewo, raz na prawo
    const u = (((t % 24) + 24) % 24) / 12, s = u % 1, d = u < 1 ? 1 : -1; const up = sm(.16, .62, s), dn = cl((s - .70) / .30);
    return { squash: .95 * ring(s, 6, 15) + .95 * ring(s + 1, 6, 15) + .42 * hill((s - .34) / .36) - .55 * hill((s - .68) / .32), hop: .30 * hill((s - .66) / .34), tilt: d * .092 * up * (1 - dn * dn), dx: 0, cab: d * -.018 * up * (1 - dn) }; }
  if (n === 'attack') {                                                    // zamach dźwigni -> bieg bębnów w drżeniu -> podskok -> uderzenie o posadzkę (11)
    const run = cl(t - 5) * (1 - cl(t - 8.4)), j = (Math.round(t) % 2 ? 1 : -1) * run;
    return { squash: key([[0, .1], [2.6, -.35], [4.6, .85], [6, .25], [8.6, 1.05], [9.4, -.5], [10.6, -.35]], t) * (t < 11 ? 1 : 0) + (t >= 11 ? 1.25 * ring((t - 11) / 9, 3.6, 13) : 0), hop: t > 8.7 && t < 11 ? .62 * hill((t - 8.7) / 2.3) : t >= 11 ? .13 * hill((t - 12.6) / 2.2) : 0,
      tilt: key([[0, 0], [2.6, .035], [4.6, -.055], [7, 0], [8.8, .02], [10, .045], [10.99, 0]], t) * (t < 11 ? 1 : 0) + .012 * j + (t > 12.6 ? -.02 * hill((t - 12.6) / 2.2) : 0), dx: .05 * j, cab: -.014 * j }; }
  if (n === 'hit') { const x = t / 7.6; return { squash: t < 0 ? .8 * (1 + t) : .95 * ring(x, 3.4, 9) * (1 - sm(.7, 1, x)), hop: .12 * hill((t - .2) / 3.2), tilt: t < 0 ? .085 * (1 + t) : .105 * key([[0, .8], [1.2, 1], [4, -.22], [7.6, 0]], t), dx: t < 0 ? -.16 * (1 + t) : key([[0, -.16], [1, -.26], [7.4, 0]], t), cab: .03 * ring(x, 3, 11) * (t < 0 ? 0 : 1) * (1 - sm(.7, 1, x)) }; }
  // śmierć: maszyna wpada w rozbieg i się trzęsie, wybuch (8), siada w harmonijkę (15)
  const k = Math.round(t), g = .35 + .65 * sm(1, 8, t), sh = t > 1 && t < 9 ? g : t >= 9 && t < 14 ? .35 : 0, a = k % 2 ? 1 : -1;
  return { squash: t < 0 ? 1 + t : t < 9 ? .55 * a * sh + .3 : t < 15 ? -.2 : 1.1 * ring((t - 15) / 7, 3, 12), hop: t > 0 && t < 9 ? .10 * sh * (k % 3 === 1 ? 1 : k % 3 === 2 ? .4 : 0) : t >= 8.6 && t < 11 ? .24 * hill((t - 8.6) / 2.4) : 0,
    tilt: t < 0 ? .08 * (1 + t) : key([[0, .08], [2, -.03], [4, .02], [8, 0], [11, .02], [15, .075], [17, .055], [28, .06]], t) + .030 * a * sh, dx: .07 * a * sh, cab: .02 * a * sh + key([[11, 0], [15, -.05], [28, -.05]], t) };
};
/** kapelusz, głowa, szata, dźwignia – sprężyny za ciałem; pętle: cztery obiegi rozbiegu, jednorazowe: od spokoju tuż przed klatką 0 */
const SPR = { hy: [24, .30, 'v'], hr: [15, .26, 'r'], hx: [20, .4, 'h'], gy: [30, .5, 'v'], fl: [8.5, .30, 'f'], lg: [7.5, .32, 'l'], lv: [21, .14, 'r'] };
const sprezyny = (n, t) => { const T = TAPES.find((x) => x.name === n), N = 24, dt = 1 / T.fps / N, from = T.loop ? -4 * T.frames : -1, P = {}, V = {}; const goal = (c) => ({ v: c.hop - .40 * c.squash, r: c.tilt + c.cab, h: c.dx - (c.tilt + c.cab) * 8, f: c.hop - .22 * c.squash + Math.abs(c.tilt) * 2, l: c.dx - (c.tilt + c.cab) * 6 });
  let G = goal(cialo(n, from)); for (const k in SPR) { P[k] = G[SPR[k][2]]; V[k] = 0; }
  for (let i = 1; i <= Math.round((t - from) * N); i++) { G = goal(cialo(n, from + i / N)); for (const k in SPR) { const [w, z, g] = SPR[k]; V[k] += (w * w * (G[g] - P[k]) - 2 * z * w * V[k]) * dt; P[k] += V[k] * dt; if (k === 'hy' && P[k] < G.v - .07) { P[k] = G.v - .07; V[k] = Math.max(V[k], 0); } } }
  const o = {}; for (const k in SPR) o[k] = P[k] - G[SPR[k][2]]; return o; };
/** bęben: rusza w t0, staje w t1 (z przestrzałem), przewija n symboli; zwraca [obrót, rozmazanie] */
const kreci = (t, t0, t1, n) => { if (t <= t0) return [0, 0]; if (t >= t1) { const x = t - t1; return [n + .13 * Math.exp(-x * .9) * S(x * 2.2 + .0), 0]; } const x = (t - t0) / (t1 - t0), e = x < .25 ? x * x * 2 : .125 + (x - .25) * 1.1667; return [n * Math.min(1, e), x > .12 ? 1 : 0]; };
/** spadek z odbiciami: od wysokości y0 z prędkością v (j./klatkę) do podłogi y1 */
const rzut = (t, y0, v, y1, g = .16, e = .34) => { if (t <= 0) return y0; let T = (v + Math.sqrt(v * v + 2 * g * (y0 - y1))) / g; if (t < T) return y0 + v * t - g * t * t / 2; t -= T; v = Math.abs(v - g * T) * e; for (let i = 0; i < 3; i++) { T = 2 * v / g; if (t < T) return y1 + v * t - g * t * t / 2; t -= T; v *= e; } return y1; };
export function pose(n, t) {
  if (n === 'a') return { ...POSE }; if (n === 'b') return { ...POSE, claw: 1 };
  const T = TAPES.find((x) => x.name === n), h = t / T.frames * TAU, c = cialo(n, t), s = sprezyny(n, t), end = T.loop || n === 'die' ? 1 : 1 - sm(T.frames * .62, T.frames, t + .5), q = { ...POSE, ...c }; for (const k in s) s[k] *= end;
  q.hat = [s.hx * .10, cl(s.hy, -.07, .9), s.hr * 1.5, 0]; q.head = [s.hx * .14, cl(s.gy * .7, -.3, .22)]; q.flap = cl(s.fl * 1.5, -.7, 1.5); q.lag = cl(s.lg * 1.3, -1.3, 1.3); q.lever = -s.lv * 1.6; q.ph = h; q.amp = .055; q.coins = t / T.frames;
  const blink = (a) => 1 - .85 * hill((t - a) / 2.6);
  if (n === 'idle') { const r = kreci(t, 8, 15, 3); q.reel = [0, 0, r[0]]; q.blur = [0, 0, r[1]]; q.lamp = [.75, t / 24 * 2, 0]; q.eyes = [blink(18), blink(18.7), blink(19.4)]; q.amp = .075; q.lever += .035 * S(h) + (t > 15 ? .05 * ring((t - 15) / 5, 1.5, 8) * S((t - 15) * 1.2) : 0); q.glow = 1 + .05 * S(h * 2); q.ember = .88 + .14 * S(h * 3) + .07 * S(h * 5 + 1); }
  if (n === 'walk') { const L = [kreci(t, 0, 5, 1), kreci(t, 12, 17.5, 2)], M = [kreci(t, 12, 16, 3)], R = [kreci(t, 0, 7, 2), kreci(t, 12, 19, 1)]; q.reel = [L[0][0] + L[1][0], M[0][0], R[0][0] + R[1][0]]; q.blur = [L[0][1] + L[1][1], M[0][1], R[0][1] + R[1][1]]; q.lamp = [1, t / 24 * 4, 0]; q.ember = .9 + .15 * S(h * 2 + 2) + .06 * S(h * 5); q.amp = .10; q.spread = 1 + .02 * S(h * 2 - 1); }
  if (n === 'attack') { const r = [kreci(t, 4.3, 8, 6), kreci(t, 4.6, 9.5, 9), kreci(t, 4.9, 11, 12)]; q.reel = r.map((x) => x[0]); q.blur = r.map((x) => x[1]); q.lever += key([[0, 0], [2.6, -.20], [4.4, 1.9], [5.6, 1.82], [8.4, -.10], [9.6, .05], [11, 0]], t); q.lamp = [t > 3 ? 1 : .8, t / 2.5, t >= 11 && t < 15 && Math.round(t) % 2 ? 1 : 0];
    q.pour = t < 11 ? -1 : (t - 10.4) / 8.6 * 1.5; q.glow = t < 11 ? 1 : 1 + .30 * ring((t - 11) / 9, 3, 0); q.ember = key([[0, .9], [4, .7], [10.6, 1.1], [11, 1.5], [19, .95]], t); q.eyes = [0, 1, 2].map((k) => (t > 5 && t < 8 + k * 1.5 ? .35 : 1)); q.spread = 1 + (t > 11 ? .07 * ring((t - 11) / 9, 4, 0) * sm(11, 12.5, t) : 0); }
  if (n === 'hit') { const f = 1 - sm(3, 7.4, t); q.reel = [.42, -.34, .55].map((v, k) => v * C(t * 1.25 + k * .5) * f * Math.exp(-t * .12)); q.blur = t < 1.5 ? [0, 1, 0] : [0, 0, 0]; q.lamp = [1, t / 2, t < 1.5 ? 1 : 0]; q.eyes = t < 3 ? [.3, .3, .3] : [1, 1, 1]; q.spread = 1 + .10 * hill((t + .8) / 8); q.glow = t < 2 ? 1.35 : 1; q.ember = t < 3 ? 1.5 : 1; }
  if (n === 'die') { q.amp = .08; q.lamp = [t < 11 ? 1 : 0, t / 2.2, t < 11 && Math.round(t) % 3 === 0 ? 1 : 0]; q.glow = key([[0, 1.3], [8, 1.25], [9, 1.4], [13, .85], [21, .5]], t); q.ember = key([[0, 1.4], [8, 1.7], [12, 1.0], [19, 0]], t); q.eyes = [t < 11 ? 1 : t < 13 ? .45 : 0, t < 17 ? 1 : t < 19 ? .4 : 0, t < 13 ? 1 : t < 15 ? .45 : 0];
    const sp = t < 9 ? t : 9; q.reel = [sp * .9, sp * 1.15, sp * 1.4].map((v, k) => (t > 9 ? [9, 9, 12][k] + key([[9, 0], [17, 0]], t) : v)); q.blur = t > .6 && t < 9 ? [1, 1, 1] : [0, 0, 0];
    q.pour = t < 5 ? -1 : cl((t - 5) / 14) * .72; q.lever += key([[0, .3], [2, 1.5], [3.5, .2], [5, 1.9], [6.5, .5], [8, 1.9], [10, 1.45], [15, 1.62], [28, 1.6]], t); q.crush = t < 11 ? 0 : t < 15 ? ((t - 11) / 4) ** 2 : 1 - .10 * hill((t - 15) / 3);
    q.panel = t < 8.6 ? 0 : t < 14 ? 2.05 * ((t - 8.6) / 5.4) ** 1.25 : 2.05 - .14 * hill((t - 14) / 2.5);
    const D = [[9, -2.0, .62, -1.45, -3.62, .16], [10.2, .15, .40, .5, -3.72, .13], [11.4, 1.9, .55, 1.25, -3.62, .15]]; q.out = D.map(([a, dx, v, r, fl]) => { const x = t - a; return x <= 0 ? [0, 0, 0, 0] : [dx * (1 - Math.exp(-x * .30)), rzut(x, 0, v, fl, .38), r * (1 - Math.exp(-x * .30)), sm(0, 1.5, x)]; });
    const x = t - 8.3; if (x > 0) q.hat = [-5.1 * (1 - Math.exp(-x * .24)), Math.min(.72, rzut(x, 0, .66, -7.95, .27, .22)), 1.0 * S(cl(x / 8) * PI) * .8 + .16 * sm(5, 11, x) + .10 * S(x * 1.5) * Math.exp(-Math.max(0, x - 13) * .5) * sm(10, 13, x), 2.9 * sm(0, 4, x)]; q.head = [.1 * sm(11, 16, t), -1.05 * sm(12, 18, t) + (t < 12 ? q.head[1] : 0)];
    const y = t - 13; q.ball = [4.5 + 2.9 * (1 - Math.exp(-Math.max(0, y) * .22)), rzut(y, 3.9, .05, .86, .34, .4), sm(0, 1.6, y)]; q.cfall = cl((t - 9) / 7); q.spread = 1; q.coins = t < 9 ? t / 28 : 9 / 28 + .05 * sm(9, 16, t); q.fade = .82 * cl((t - 19.5) / 7.5); }
  return q; }
export const rest = (n) => (n === 'b' ? ['b', 0] : ['a', 0]);
