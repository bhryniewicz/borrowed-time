// Ruch Głównego destylatora: pose(taśma, chwila w klatkach, także ułamkowa) -> pola POZY dla figure.js. Ciężki, garbaty kształt: ciało prowadzi,
// szata (pozy sprzed `lag` klatek), wąż, kolba i płyn doganiają. Pętle są funkcją fazy (całkowite krotności), jednorazowe – kluczami.
// Ciało: dx, lift (oddech samej góry), lean (przechył góry), sway (kołysanie szaty w pasie), ph/amp (fala materii),
// Podstawa leży na posadzce: crawl/cv (skok pełznięcia i jego faza), hump (garb fali), front/rear (wysunięcie przodu i tyłu), heave (garb pośrodku), slime/slu (ślad śluzu i jego faza),
//   worm (chód: fala przez całe ciało), holdL/holdR (dłoń chwyta posadzkę),
//   tear (postrzępienie), nod (kaptur z dziobem, rad, + w tył), burst/rip (trafienie), dis (rozpad materii od dołu).
// Ręce (rad, + w lewo): armL/armR bark, foreL/foreR łokieć, wristL/wristR dłoń, curl zaciśnięcie palców.
//   grip (lewa dłoń na wężu do ust: 1 trzyma, 0 otwarta i wąż zwisa z dzioba).
// Aparatura: fx/fy (kolba), fr (obrót kolby), hose (bujnięcie węża), pulse (0…1 zgrubienie wędruje wężem, <0 brak),
//   flow (struga 0…1), level (poziom 0…1), slosh (pochylenie lustra), boil (bąble), stir (kłąb w cieczy), light (światło), crack (pęknięcia).
// Uchodzi: steam (ile pary), vap (faza kłębów), wind (znoszenie w tył), jetv (jak szybko w górę); jet/jetT/jx chlust z dzioba (głowa, ogon, gdzie pada),
//   drops [[x, y, r, sx, sy]] (0–16 różowe, 17–33 wywar), pudR kałuża po chluście.
// Śmierć: brk (kolba rozbita), shard [[x, y, kąt]], pour strugi, pud kałuża, fall (o ile spadła materia), tumble/hop (dziób, kołnierz), eat (aparatura osiada na posadzce).
const TAU = 6.28319, S = Math.sin, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); };
export const POSE = { a: { ph: .6, amp: .05, dx: 0, lift: 0, lean: 0, sway: 0, crawl: 0, cv: 0, hump: 0, front: 0, rear: 0, heave: 0, slime: 0, slu: 0, tear: 1, nod: 0, rip: 0, dis: 0, burst: 0, thin: 0, dim: 1,
  armL: 0, foreL: 0, wristL: 0, armR: 0, foreR: 0, wristR: 0, curl: 0, grip: 1, fx: 0, fy: 0, fr: 0, hose: 0, pulse: -1, flow: 1, level: .30, slosh: .0, boil: .35, stir: .5, light: 1, crack: 0,
  steam: 0, vap: 0, wind: 0, jetv: 1, jet: 0, jetT: 0, jx: 6.9, pudR: 0, brk: 0, pour: 0, pourL: 1, pud: 0, fall: 0, tumble: 0, hop: 0, eat: 0, drops: [], shard: [], worm: 0, holdL: null, holdR: null } };
// n klatek, fps, pętla, klatka zdarzenia, opóźnienie materii w klatkach, kadr w grze [szer., wys., stopy x, stopy y]
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null, lag: 3, box: [448, 412, 224, 392] }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null, lag: 4, box: [544, 448, 272, 424] },
  { name: 'attack', frames: 16, fps: 14, loop: true, hit: 9, lag: 2, box: [544, 460, 272, 424] }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0, lag: 1.4, box: [544, 460, 272, 424] }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 9, lag: 1.5, box: [544, 460, 272, 424] }];
export const REST = ['a', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
/** klucze [[klatka, pola…]]: pola przechodzą gładko do następnego klucza, w którym występują */
const keys = (base, K, t) => { const o = { ...base }, F = new Set(K.flatMap((k) => Object.keys(k[1]))); for (const f of F) { const L = K.filter((k) => f in k[1]); let p = [0, { [f]: base[f] }], v = null; for (const k of L) { if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
const rnd = (k, a) => { const x = S(k * 127.1 + a * 311.7) * 43758.5453; return x - Math.floor(x); };
/** krople i odłamki: rzut z (x0, y0), grawitacja, plaśnięcie o posadzkę */
const spray = (n, t, seed, f) => Array.from({ length: n }, (_, k) => { const [x0, y0, vx, vy, r, g = .055] = f(k, (a) => rnd(k + seed, a)); if (t < 0) return null; const x = x0 + vx * t, y = y0 + vy * t - g * t * t;
  if (y > .15) { const w = vy - 2 * g * t, sp = Math.min(.45, Math.hypot(vx, w) * .7); return Math.abs(w) > Math.abs(vx) ? [x, y, r, 1 - sp * .4, 1 + sp * 1.4] : [x, y, r, 1 + sp * 1.4, 1 - sp * .4]; }
  const tl = (vy + Math.sqrt(vy * vy + 4 * g * (y0 - .15))) / (2 * g), a = t - tl; return a > 2.5 ? null : [x0 + vx * tl, .12, r * (1 - a / 3), 1.9, .45]; });
/** droga na pętlę chodu: walk_px_s 35 × 2 s / (0,7552 px ekranu na px taśmy × 32); jeden skok na pętlę, przyklejone miejsce podstawy stoi na posadzce */
export const STEP = 2.897;
export const haul = (v) => { v -= Math.floor(v); return sm((v - .12) / .36) - v; };
/** cos z fazy (szczyt w 0) */
const C = (v) => Math.cos(v * TAU);
/** dłoń trzyma posadzkę od a do b (faza skoku): cel nadgarstka jedzie w kadrze wstecz razem z podłogą; w = ile ręka słucha posadzki, turn = obrót dłoni */
const hold = (v, a, b, x, y, turn, about) => { const m = (a + b) / 2, d = v - m - Math.round(v - m), k = (b - a) / 2, w = 1 - sm((Math.abs(d) - k) / (.5 - k)); return { x: x - STEP * (d + k), y, w, turn, about }; };
/** fala pełznięcia przez całą sylwetkę (chód): rozciągnięcie i skurcz z zachowaniem objętości, pochylenie, garb idący od tyłu ku głowie; kolba odkształca się najmniej */
export const worm = (q, x, y) => { if (y < -10) return [x, y]; const v = q.cv, Y = Math.max(0, y), r = Math.max(0, Math.min(1, (5 - x) / 10));
  const e = -.055 + .105 * C(v - .97 + .17 * r), I = 1.5 * Math.min(Y, 3.2) + .5 * Math.max(0, Math.min(Y, 8.1) - 3.2) + 1.25 * Math.max(0, Y - 8.1);
  const U = (h) => STEP * haul(v - .20 + .09 * sm((h - 5) / 6)) * sm((h - .5) / 5.2) + (.75 + .95 * C(v - .42)) * (Math.max(0, h) / 12) ** 1.4;
  const w = sm(Y / 4), k = (U(Y + .4) - U(Y - .4)) / .8 * w * .8, X = (x - .3) * (1 - .8 * e * w); let o = y + e * I - k * X;
  if (o < -.3) o = -.3 - .03 * Math.min(1, -.3 - o); return [.3 + X + U(Y), o]; };
/** ręka A–E–H z dłonią na posadzce: szuka celu sprzed fali, kąty dwóch kości (łokieć na zewnątrz) i wyciągnięcie, zmieszane ze swobodną pozą */
export const limb = (W, A, E, H, free, side, g) => { let p = [g.x, g.y]; for (let n = 0; n < 40; n++) { const o = W(p[0], p[1]); p = [p[0] + (g.x - o[0]) * .7, p[1] + (g.y - o[1]) * .7]; }
  const an = (a, b) => Math.atan2(b[1] - a[1], b[0] - a[0]), len = (a, b) => Math.hypot(b[0] - a[0], b[1] - a[1]), near = (a) => a - TAU * Math.round((a - g.about) / TAU), l1 = len(A, E), l2 = len(E, H), d = len(A, p), k = Math.min(1.75, Math.max(.74, d / ((l1 + l2) * .965))), a = l1 * k, b = l2 * k;
  const c = Math.acos(Math.max(-1, Math.min(1, (a * a + d * d - b * b) / (2 * a * d)))), t = an(A, p) - side * c, M = [A[0] + Math.cos(t) * a, A[1] + S(t) * a], u = near(t - an(A, E)), f = near(an(M, p) - an(E, H) - u), s = [u, f, g.turn - u - f];
  return { a: free.map((z, i) => z + (s[i] - z) * g.w), k: (1 + (k - 1) * g.w) * (1 - .24 * S(g.w * 3.1416)) }; };
const loop = (name, t) => { const h = (((t % 24) + 24) % 24) / 24 * TAU, u = h / TAU, q = { ...POSE.a }; q.ph = .6 + h; q.vap = u; q.steam = 1;
  if (name === 'idle') return Object.assign(q, { amp: .07, crawl: .14, cv: u, hump: .30, lift: .05 * S(h), lean: .07 * S(h - .4), sway: .10 * S(h - 1), nod: .035 * S(h - .9), armL: .05 * S(h - 1.1), foreL: .06 * S(h - 1.6), wristL: .10 * S(h - 2.1), armR: -.05 * S(h - 1), foreR: .06 * S(h - 1.5), wristR: .09 * S(h - 2.2), curl: .16 * S(h * 2 - 1),
    fy: .03 * S(h - .5), fr: .015 * S(h - 1.4), hose: .10 * S(h - 1.3), pulse: u, flow: .92 + .16 * S(h * 2), slosh: .07 * S(h - 1.8) + .02 * S(h * 2), stir: .5 + .3 * S(h - .6), light: 1 + .14 * S(h - .2), boil: .45, wind: .1 });
  // pełznięcie całym ciałem, jeden długi skok na pętlę (v): 0,12–0,48 wyciąga się i pochyla, przód podstawy i prawa dłoń chwytają posadzkę;
  // lewa ręka cały czas uniesiona, tylko lekko się kołysze (autor, 2.01.2027); ciągnie sama prawa (`holdR`)
  // 0,5–0,95 ciało kurczy się i garbi, kolba dojeżdża, tył płaszcza dociąga i się rozpłaszcza
  const v = u;
  return Object.assign(q, { worm: 1, amp: .10, crawl: STEP, cv: v, hump: .95, slime: 1, slu: u, front: -.75, rear: -.35, dx: -.55, lean: .10, sway: .16 * S(h - 1), nod: -.02 + .15 * C(v - .98), armL: -.06 + .05 * S(h - 1), foreL: -.05 + .07 * S(h - 1.5), wristL: .12 * S(h - 2.1), armR: .10, foreR: .10, wristR: .1, curl: .30 * C(v - .70),
    holdR: hold(v, .44, .88, 6.7, 1.15, -.05, 0),
    fx: .10 * C(v - .30), fy: .09 * C(v * 2 - .1), fr: -.075 * C(v - .62), hose: .42 * C(v - .72) + .12 * C(v * 2), pulse: (u * 2) % 1, flow: .95 + .15 * S(h * 2 - 1), slosh: .26 * C(v - .40) + .12 * C(v * 2 - .2), stir: .6 + .3 * S(h * 2), light: 1 + .14 * C(v - .8), boil: .6, wind: 1.1 }); };
const L0 = ['dx', 'lift', 'lean', 'sway', 'front', 'rear', 'heave', 'hump', 'crawl', 'nod', 'armL', 'foreL', 'grip', 'armR', 'foreR', 'wristL', 'wristR', 'curl', 'fx', 'fy', 'fr', 'hose', 'slosh', 'flow', 'level', 'boil', 'light', 'stir', 'burst', 'rip', 'tear', 'steam'];
export function pose(name, t) {
  if (POSE[name]) return { ...POSE[name] };
  if (name === 'idle' || name === 'walk') return loop(name, t);
  t = Math.max(0, t); const base = { ...loop('idle', 0), lean: .2, pulse: -1 }, back = Object.fromEntries(L0.map((k) => [k, base[k]]));
  if (name === 'attack') { // nabiera wywaru wężem, odchyla się, chlusta z dzioba łukiem przed siebie
    const q = keys(base, [[2, { flow: 0, boil: .7 }], [3, { lean: -.35, nod: .10, dx: -.15, armL: -.12, armR: -.12, hose: .25 }], [7, { lean: -.85, nod: .24, dx: -.4, lift: -.10, front: -.45, rear: .25, heave: .40, armL: -.34, foreL: -.18, armR: -.22, foreR: .15, curl: .35, level: .08, boil: 1, light: 1.45, stir: 1, hose: .5, slosh: .16, fy: .06, steam: 1.2, jet: 0 }],
      [8, { lean: .35, nod: -.08, jet: .42, lift: 0, pudR: 0 }], [9, { lean: 1.15, nod: -.26, dx: .55, jet: 1, armL: .22, foreL: .25, armR: .30, foreR: .10, curl: -.30, hose: -.4, slosh: -.28, front: .55, rear: .15, heave: -.05, pudR: .25, light: .8, boil: .5, burst: .12, steam: 1.6 }], [11.5, { rear: .45, front: .5 }], [10.6, { lean: 1.2, nod: -.24, jetT: .0, slosh: .10, pudR: .9 }], [13, { jetT: 1, pudR: 1.3, hose: .2, slosh: -.10, burst: 0 }], [14, { flow: 0 }], [15.9, { ...back, pudR: 0 }]], t);
    q.jetT = t < 10.6 ? 0 : Math.min(1, ((t - 10.6) / 2.4) ** 1.3); q.pulse = t < 7.6 ? Math.max(0, 1 - t / 7) : -1; q.ph = base.ph + t / 16 * TAU; q.vap = t / 16; q.wind = t < 8 ? -.5 : .8;
    q.drops = [...spray(6, t - 8, 40, (k, r) => [1.1, 9.9, .55 + 1.1 * r(1), .45 + .6 * r(2), .05 + .06 * r(3), .30]), ...spray(11, t - 9, 3, (k, r) => [q.jx - .1, .4, -.70 + .95 * r(1), .40 + .75 * r(2), .05 + .07 * r(3), .19])]; return q; }
  if (name === 'hit') { // odrzut: chlust z kołnierza, płyn staje dęba, wąż strzela, dłonie się zwierają
    const q = keys({ ...base, lean: -.55, nod: .16, dx: -.3, burst: .45, rip: .20, front: -.10, rear: -.35, heave: .28, slosh: .30, fx: -.08, fr: .05, hose: .5, armL: -.16, foreL: -.2, armR: .22, foreR: .12, curl: .45, flow: .35, level: .36, boil: 1, light: 1.5, steam: 1.5, sway: .2 },
      [[1, { rear: -.55, front: -.2, heave: .40, lean: -.95, nod: .22, dx: -.55, burst: .75, rip: .28, slosh: .42, hose: .8, armR: .3 }], [3, { slosh: -.30, hose: -.45, fx: .08, rip: .10, burst: .3 }], [5, { slosh: .16, hose: .22, flow: .5, fx: -.03, rip: 0 }], [7.6, { ...back }]], t);
    q.ph = base.ph - 1.4 + t / 8 * 1.4; q.vap = t / 14; q.jetv = 1.3; q.drops = spray(15, t + 1, 9, (k, r) => [.1 + .8 * (r(5) - .5), 8.4, (-.42 + r(1)) * 1.9, .15 + 1.0 * r(2), .05 + .08 * r(3), .20]); return q; }
  // śmierć: dławi się, wywar kipi, szkło pęka i strzela (klatka 9), brzuch się wylewa, pusty płaszcz opada w stertę i niszczeje; zostaje aparatura w kałuży
  const q = keys({ ...base, lean: -.6, nod: .18, dx: -.35, burst: .5, rip: .15, flow: .4, slosh: .3, hose: .5, curl: .5, crack: .1, boil: 1, light: 1.2 },
    [[1, { lean: -.8, burst: .6, rear: -.35 }], [3, { lean: .1, nod: -.12, flow: 0, burst: .1, rip: 0, slosh: -.2, crack: .28, armL: -.1, armR: .1 }], [8.9, { pour: 0 }], [8, { lean: .35, nod: .26, level: .97, light: 1.9, crack: 1, armL: -.42, foreL: -.3, armR: .34, foreR: .15, curl: -.4, front: .35, rear: -.3, heave: .30, steam: 2.0, slosh: .1, hose: .3 }],
      [8.6, { grip: 1 }], [10.4, { grip: 0 }],
      [9, { lean: -.5, nod: .34, burst: .55, hose: .9, dx: -.5, heave: 0, front: .5, rear: -.5, steam: 2.4, pour: .5 }], [11, { pour: 1, lean: .1, nod: -.1, burst: .15, armL: .3, foreL: .5, armR: -.2, curl: .3 }], [14, { pour: 1, lean: .4, nod: -.3 }], [17, { pour: 0 }], [18, { steam: 1.3 }], [23, { steam: .55 }]], t);
  const j = t > 2 && t < 9 ? (t - 2) / 7 : 0; q.dx += .07 * j * S(t * 4.1); q.fx = .06 * j * S(t * 5.3); q.hose += .3 * j * S(t * 3.7); q.pulse = t < 9 ? (t * .31) % 1 : -1; q.ph = base.ph + t / 24 * TAU * 2; q.vap = t / 13; q.jetv = t < 9 ? 1 : 1.15;
  q.brk = t >= 9 ? 1 : 0; q.pourL = Math.min(1, Math.max(0, (t - 8.5) / 1.5)); q.pud = t < 9.5 ? 0 : 5.6 * (1 - Math.exp(-(t - 9.5) / 3.2)); q.fall = t < 10.5 ? 0 : Math.min(12.5, .26 * (t - 10.5) ** 2); q.tumble = sm((t - 12) / 6);
  q.hop = t > 16.6 && t < 18.8 ? .5 * S((t - 16.6) / 2.2 * 3.14) : t >= 18.8 && t < 20 ? .12 * S((t - 18.8) / 1.2 * 3.14) : 0; q.dis = Math.max(0, (t - 17) / 6) * 1.12; q.eat = sm((t - 17.5) / 4);
  const s = t - 8.2, big = 1 + .6 * Math.max(0, 1 - Math.abs(t - 9.3) / 1.6); q.drops = [...Array(17).fill(null), ...spray(17, s, 21, (k, r) => [.5 + 1.6 * (r(5) - .5), 5.4 + 1.6 * (r(6) - .5), (r(1) - .5) * 2.4, .1 + .95 * r(2), (.06 + .10 * r(3)) * big, .17])];
  q.shard = t < 9 ? [] : Array.from({ length: 16 }, (_, k) => { const a = rnd(k, 1) * TAU, x0 = .55 + 1.3 * Math.cos(a), y0 = 5.7 + 1.8 * S(a), vx = .3 * Math.cos(a) + .7 * (rnd(k, 2) - .5) + (k % 2 ? .3 : -.3), vy = .3 + .7 * rnd(k, 3), g = .17, fl = .05 + .25 * rnd(k, 4), tl = (vy + Math.sqrt(vy * vy + 4 * g * (y0 - fl))) / (2 * g), e = Math.min(s + .4, tl), b = s + .4 - tl, hp = b > 0 && b < 2.4 ? .25 * S(b / 2.4 * 3.14) : 0;
    return [Math.max(-7.6, Math.min(7.6, x0 + vx * (e + Math.min(Math.max(0, b), 2) * .3))), y0 + vy * e - g * e * e + hp, a + (e + Math.min(Math.max(0, b), 2.4) * .4) * (rnd(k, 5) - .5) * 1.6]; });
  return q; }
