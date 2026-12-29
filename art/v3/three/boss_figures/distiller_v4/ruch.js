// Ruch Głównego destylatora: pose(taśma, chwila w klatkach, także ułamkowa) -> pola POZY dla figure.js. Mniejszy brat Zatora: PEŁZNIE po posadzce.
// Ręce chwytają podłogę na przemian i podciągają cielsko, garb i ogon płaszcza (pozy sprzed `lag` klatek) dojeżdżają falą, kolba jest wleczona.
// Pętle są funkcją fazy (całkowite krotności), jednorazowe – kluczami.
// Ciało: dx, lift (oddech, w górę), lean (przechył w przód), sag (rozlanie), trail (ogon zostaje), wave (fala po grzbiecie), crawl (ile razy na pętlę wędrują zgrubienia
//   przy posadzce), ph/amp (falowanie strzępów), tear (postrzępienie), burst/rip (trafienie), dis (rozpad materii od dołu).
// Głowa: hx, hy (przesunięcie), nod (rad, + zadarta). Ręce: nadgarstek w układzie figury, bo dłoń trzyma się posadzki, nie ciała:
//   nx, ny, na (kąt, + palce w górę), nc (zaciśnięcie) – bliższa; mx, my, ma, mc – dalsza. Łokieć dolicza figure.js.
// Aparatura: fx/fy (kolba), fr (obrót kolby), hose (bujnięcie węża), pulse (0…1 zgrubienie wędruje wężem, <0 brak),
//   flow (struga w kolbie 0…1), level (poziom 0…1), slosh (pochylenie lustra), boil (bąble), stir (kłąb w cieczy), light (światło), crack (pęknięcia).
// Uchodzi: drool (długość nitki wywaru z dzioba), steam (ile pary), vap (faza kłębów), wind (znoszenie w tył), jetv (jak szybko w górę),
//   jet/jetT/jx chlust z dzioba (głowa, ogon, gdzie pada), pudR kałuża po chluście,
//   drops [[x, y, r, sx, sy, z]] (0–16 struga, 17–33 wywar), smear [[x, y, rx, ry, z]] ślad na posadzce (0–3 szlam, 4–6 wywar).
// Śmierć: brk (kolba rozbita), shard [[x, y, kąt]], pour strugi, pud kałuża, fall (o ile spadła materia), tumble/hop (dziób, kołnierz), eat (aparatura osiada na posadzce).
const TAU = 6.28319, S = Math.sin, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }, fr = (x) => x - Math.floor(x);
export const POSE = { a: { ph: .6, amp: .05, dx: 0, lift: 0, lean: 0, sag: 0, trail: 0, wave: 0, crawl: 1, tear: 1, rip: 0, dis: 0, burst: 0, thin: 0, dim: 1, hx: 0, hy: 0, nod: 0,
  nx: 4.6, ny: .80, na: 0, nc: .3, mx: 5.9, my: .98, ma: 0, mc: .3, fx: 0, fy: 0, fr: 0, hose: 0, pulse: -1, flow: 1, level: .30, slosh: .0, boil: .35, stir: .5, light: 1, crack: 0,
  drool: .5, steam: 0, vap: 0, wind: 0, jetv: 1, jet: 0, jetT: 0, jx: 7.5, pudR: 0, brk: 0, pour: 0, pourL: 1, pud: 0, fall: 0, tumble: 0, hop: 0, eat: 0, drops: [], shard: [], smear: [] } };
// n klatek, fps, pętla, klatka zdarzenia, opóźnienie materii w klatkach, kadr w grze [szer., wys., stopy x, stopy y]
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null, lag: 3, box: [512, 348, 260, 328] }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null, lag: 4, box: [544, 348, 272, 328] },
  { name: 'attack', frames: 16, fps: 14, loop: true, hit: 9, lag: 2, box: [544, 400, 272, 380] }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0, lag: 1.4, box: [544, 400, 272, 380] }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 9, lag: 1.5, box: [544, 408, 272, 380] }];
export const REST = ['a', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
/** klucze [[klatka, pola…]]: pola przechodzą gładko do następnego klucza, w którym występują */
const keys = (base, K, t) => { const o = { ...base }, F = new Set(K.flatMap((k) => Object.keys(k[1]))); for (const f of F) { const L = K.filter((k) => f in k[1]); let p = [0, { [f]: base[f] }], v = null; for (const k of L) { if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
const rnd = (k, a) => { const x = S(k * 127.1 + a * 311.7) * 43758.5453; return x - Math.floor(x); };
/** krople i odłamki: rzut z (x0, y0), grawitacja, plaśnięcie o posadzkę */
const spray = (n, t, seed, f) => Array.from({ length: n }, (_, k) => { const [x0, y0, vx, vy, r, g = .055] = f(k, (a) => rnd(k + seed, a)); if (t < 0) return null; const x = x0 + vx * t, y = y0 + vy * t - g * t * t;
  if (y > .15) { const w = vy - 2 * g * t, sp = Math.min(.45, Math.hypot(vx, w) * .7); return Math.abs(w) > Math.abs(vx) ? [x, y, r, 1 - sp * .4, 1 + sp * 1.4] : [x, y, r, 1 + sp * 1.4, 1 - sp * .4]; }
  const tl = (vy + Math.sqrt(vy * vy + 4 * g * (y0 - .15))) / (2 * g), a = t - tl; return a > 2.5 ? null : [x0 + vx * tl, .12, r * (1 - a / 3), 1.9, .45]; });
/** droga na pętlę chodu w jednostkach: walk_px_s 45 × 2 s / (0,7552 px ekranu na px taśmy × 32) – dłoń na posadzce się nie ślizga */
export const STEP = 3.724, HOLD = .60;
/** ręka w pełznięciu: u 0…HOLD trzyma posadzkę (stoi, więc względem ciała jedzie w tył), potem unosi się i sięga w przód */
const grip = (u, xf, y0) => { u = fr(u); if (u < HOLD) { const g = u / HOLD, hook = sm(g / .22), off = sm((g - .84) / .16); return [xf - STEP * u, y0 + .10 * hook * (1 - off) + .10 * off, .02 - .10 * hook + .22 * off, -.05 + .62 * hook - .30 * off]; }
  const g = (u - HOLD) / (1 - HOLD), e = sm(g), up = S(Math.PI * g ** .85); return [xf - STEP * HOLD * (1 - e), y0 + .10 * (1 - g) + 1.15 * up, .24 * (1 - g) - .30 * S(Math.PI * 2 * g) * .8 + .02 * g, .27 * (1 - g) + .35 * up - .32 * g]; };
/** szarpnięcia: po każdym zaczepieniu ciało rusza, potem zostaje w tyle */
const haul = (v) => { v = fr(v); return sm((v - .12) / .52) - v; };
/** kropla z dzioba: spada w (x0, y0), rozpryskuje się i zostaje w tyle na posadzce */
const drip = (v, x0, y0, r, go) => { const T = .26; if (v < T) { const e = v / T; return [x0, y0 + (.14 - y0) * e * e, r, .85, 1.3 + .5 * e]; } const a = (v - T) / (1 - T); return [x0 - go * (v - T), .10, r * (1 - a ** 2), 2.1, .5, .28]; };
const loop = (name, t) => { const u = fr(t / 24), h = u * TAU, q = { ...POSE.a }; q.ph = .6 + h; q.vap = u; q.steam = 1;
  if (name === 'idle') { // leży i ciężko dyszy; palce skubią posadzkę, wywar bulgocze i ścieka z dzioba
    const pick = (v) => { v = fr(v); return v < .34 ? S(v / .34 * Math.PI) ** 2 : 0; }, n = pick(u * 2 + .1), m = pick(u * 2 - .42), grow = u < .72 ? sm(u / .72) : 1 - sm((u - .72) / .07);
    return Object.assign(q, { amp: .06, lift: .08 + .20 * S(h), sag: .55 - .45 * S(h), lean: .05 * S(h - .4), wave: .09, crawl: 1, hx: .06 * S(h - .9), hy: .10 * S(h - .7), nod: .045 * S(h - 1.1),
      nx: 4.6 - .16 * n, ny: .80 + .10 * n, na: -.10 * n, nc: .22 + .42 * n, mx: 5.9 - .14 * m, my: .98 + .10 * m, ma: -.10 * m, mc: .22 + .42 * m,
      fy: .05 * S(h - .5), fr: .022 * S(h - 1.4), hose: .12 * S(h - 1.3), pulse: 1 - u, flow: .92 + .16 * S(h * 2), slosh: .07 * S(h - 1.8) + .02 * S(h * 2), stir: .5 + .3 * S(h - .6), light: 1 + .14 * S(h - .2), boil: .45, wind: .1,
      drool: .25 + 1.35 * grow, drops: u > .74 ? [drip((u - .74) / .30, 4.1, 1.9, .13, 0)] : [] }); }
  // pełznięcie: bliższa ręka zaczepia w u = 0, dalsza w u = 0,5; każde zaczepienie to jedno szarpnięcie
  const v = u * 2, hv = v * TAU, N = grip(u, 5.75, .80), F = grip(u + .5, 6.4, .98), pull = S(hv - 1.2);
  const slime = (k, n, x0, r, y) => { const e = fr(u + k / n), x = x0 - STEP * e; return [x, y, r * (.55 + .45 * S(k * 2.4) ** 2) * (1 - .75 * e), .07 * (1 - .5 * e)]; };
  const wet = (k) => { const e = (u + k) / 3; return [1.4 - STEP * 3 * e, -.07 - .05 * (k % 2), (.62 + .16 * S(k * 2.6)) * Math.min(1, e * 7) * (1 - .72 * e), .075 * (1 - .45 * e), 2.6]; };   // mokra smuga spod kolby
  return Object.assign(q, { amp: .07, dx: 1.05 * haul(v) + .22, lift: .10 + .20 * pull, sag: .45 - .55 * pull, lean: .22 + .26 * S(hv - 1.0) + .10 * S(h - .6), trail: .25 + .30 * S(hv - 1.6), wave: .26, crawl: -2,
    hx: .10 + .22 * S(hv - .6), hy: -.02 + .16 * S(hv - 1.5) + .10 * S(h - .4), nod: .02 + .085 * S(hv - 2.0) + .05 * S(h - .8), nx: N[0], ny: N[1], na: N[2], nc: N[3], mx: F[0], my: F[1], ma: F[2], mc: F[3],
    fx: -.10 * S(hv - .8), fy: .05 + .07 * S(hv - 1.7), fr: .07 * S(hv - 2.1) + .05 * S(h - 1.0), hose: .22 * S(hv - 1.6) + .10 * S(h - 1), pulse: 1 - fr(v), flow: .95 + .15 * S(hv - 1), slosh: .15 * S(hv - 2.6) + .07 * S(h - 1.8), stir: .6 + .3 * S(hv), light: 1 + .12 * S(hv - .4), boil: .5, wind: 1.0,
    drool: .55 + .35 * S(hv - .5), drops: [drip(fr(u + .15), 4.2, 2.2, .13, STEP), drip(fr(u + .62), 4.4, 2.2, .11, STEP)], smear: [slime(0, 4, -4.45, 1.0, .10), slime(1, 4, -4.45, .8, .02), slime(2, 4, -4.45, 1.0, .14), slime(3, 4, -4.45, .85, .05), wet(0), wet(1), wet(2)] }); };
const L0 = ['dx', 'lift', 'lean', 'sag', 'trail', 'wave', 'hx', 'hy', 'nod', 'nx', 'ny', 'na', 'nc', 'mx', 'my', 'ma', 'mc', 'fx', 'fy', 'fr', 'hose', 'slosh', 'flow', 'level', 'boil', 'light', 'stir', 'burst', 'rip', 'tear', 'steam', 'drool'];
export function pose(name, t) {
  if (POSE[name]) return { ...POSE[name] };
  if (name === 'idle' || name === 'walk') return loop(name, t);
  t = Math.max(0, t); const base = { ...loop('idle', 0), pulse: -1, drops: [] }, back = Object.fromEntries(L0.map((k) => [k, base[k]]));
  if (name === 'attack') { // cofa się po posadzce i nabiera wywaru wężem, zadziera łeb, wypada w przód, grzmoci łapą i chlusta z dzioba
    const q = keys(base, [[2, { flow: 0, boil: .7, drool: 0 }], [3, { dx: -.35, nod: .22, hy: .35, hose: .25, nx: 4.2, ny: .82, nc: .5 }], [7, { dx: -.95, lean: -.45, lift: .42, sag: -.3, nod: .78, hx: -.35, hy: 1.05, nx: 3.6, ny: 2.5, na: .55, nc: -.25, mx: 5.2, mc: .75, level: .08, boil: 1, light: 1.45, stir: 1, hose: .5, slosh: .16, fr: .10, trail: -.2, steam: 1.2, jet: 0 }],
      [8, { nod: .55, jet: .42, dx: -.2, hy: .7, nx: 4.9, ny: 1.9, na: .1, pudR: 0 }], [9, { dx: .7, lean: .55, lift: -.05, sag: .9, nod: .30, hx: .25, hy: .35, jet: 1, nx: 5.5, ny: .74, na: -.05, nc: .15, mc: .3, hose: -.4, slosh: -.28, fr: -.08, trail: .1, pudR: .25, light: .8, boil: .5, burst: .12, steam: 1.6 }],
      [10.6, { dx: .75, lean: .6, jetT: 0, nod: .20, nx: 5.5, nc: .55, slosh: .10, pudR: .8 }], [13, { jetT: 1, pudR: .95, nx: 5.1, ny: .84, hose: .2, slosh: -.10, burst: 0 }], [14, { flow: 0 }], [15.9, { ...back, pudR: 0 }]], t);
    q.jetT = t < 10.6 ? 0 : Math.min(1, ((t - 10.6) / 2.4) ** 1.3); q.pulse = t < 7.6 ? Math.min(1, t / 7) : -1; q.ph = base.ph + t / 16 * TAU; q.vap = t / 16; q.wind = t < 8 ? -.5 : .8;
    q.drops = [...spray(6, t - 8, 40, (k, r) => [4.0, 4.2, .30 + .5 * r(1), .25 + .5 * r(2), .05 + .06 * r(3), .26]), ...spray(11, t - 9, 3, (k, r) => [q.jx - .1, .3, -.65 + .75 * r(1), .30 + .60 * r(2), .05 + .07 * r(3), .19])]; return q; }
  if (name === 'hit') { // odrzut: łeb w górę, pazury ryją posadzkę w tył, chlust z kołnierza, płyn staje dęba
    const q = keys({ ...base, dx: -.45, lean: -.25, nod: .42, hx: -.15, hy: .45, burst: .40, rip: .16, lift: .10, sag: .2, slosh: .30, fx: -.08, fr: .09, hose: .5, nx: 4.0, nc: .75, mx: 5.2, mc: .75, flow: .35, level: .36, boil: 1, light: 1.5, steam: 1.5, drool: 0 },
      [[1, { dx: -.75, lean: -.40, nod: .60, hy: .7, burst: .65, rip: .22, slosh: .42, hose: .8, nx: 3.7, mx: 4.95 }], [3, { slosh: -.30, hose: -.45, fx: .08, rip: .08, burst: .25, sag: .9, nod: .1, hy: 0 }], [5, { slosh: .16, hose: .22, flow: .5, fx: -.03, rip: 0 }], [7.6, { ...back }]], t);
    q.ph = base.ph - 1.4 + t / 8 * 1.4; q.vap = t / 14; q.jetv = 1.3; q.drops = spray(15, t + 1, 9, (k, r) => [-1.1 + .8 * (r(5) - .5), 4.9, (-.42 + r(1)) * 1.7, .15 + .95 * r(2), .05 + .08 * r(3), .20]); return q; }
  // śmierć: dławi się i dźwiga łeb, wywar kipi, szkło pęka i strzela (klatka 9), pusty płaszcz opada w stertę i niszczeje; zostaje aparatura w kałuży
  const q = keys({ ...base, dx: -.4, lean: -.2, nod: .35, hy: .3, burst: .4, rip: .12, flow: .4, slosh: .3, hose: .5, nc: .6, mc: .6, crack: .1, boil: 1, light: 1.2, drool: 0 },
    [[1, { lean: -.3, burst: .5 }], [3, { lean: .1, nod: -.05, hy: -.1, flow: 0, burst: .1, rip: 0, slosh: -.2, crack: .28, sag: .6 }], [8, { lean: -.15, nod: .85, hy: 1.1, hx: -.2, level: .97, light: 1.9, crack: 1, nx: 5.2, ny: 1.7, na: .5, nc: -.4, mx: 6.0, mc: .8, lift: .45, sag: -.6, steam: 2.0, slosh: .1, hose: .3 }], [8.9, { pour: 0 }],
      [9, { lean: -.3, nod: .95, burst: .5, hose: .9, dx: -.6, steam: 2.4, pour: .5 }], [11, { pour: 1, lean: .1, nod: .2, hy: .1, burst: .15, nx: 5.0, ny: .78, na: 0, nc: .5, sag: .8, lift: -.1 }], [14, { pour: 1, lean: .3, nod: -.1, hy: -.4, nc: .1, mc: .1 }], [17, { pour: 0 }], [18, { steam: 1.3 }], [23, { steam: .55 }]], t);
  const j = t > 2 && t < 9 ? (t - 2) / 7 : 0; q.dx += .07 * j * S(t * 4.1); q.fx = .06 * j * S(t * 5.3); q.hose += .3 * j * S(t * 3.7); q.pulse = t < 9 ? 1 - (t * .31) % 1 : -1; q.ph = base.ph + t / 24 * TAU * 2; q.vap = t / 13; q.jetv = t < 9 ? 1 : 1.15;
  q.brk = t >= 9 ? 1 : 0; q.pourL = Math.min(1, Math.max(0, (t - 8.5) / 1.2)); q.pud = t < 9.5 ? 0 : 5.6 * (1 - Math.exp(-(t - 9.5) / 3.2)); q.fall = t < 10 ? 0 : Math.min(8, .15 * (t - 10) ** 2); q.tumble = sm((t - 11.5) / 6);
  q.hop = t > 16.6 && t < 18.8 ? .4 * S((t - 16.6) / 2.2 * 3.14) : t >= 18.8 && t < 20 ? .12 * S((t - 18.8) / 1.2 * 3.14) : 0; q.dis = Math.max(0, (t - 16) / 7) * 1.0; q.eat = sm((t - 17.5) / 4);
  const s = t - 8.2, big = 1 + .6 * Math.max(0, 1 - Math.abs(t - 9.3) / 1.6); q.drops = [...Array(17).fill(null), ...spray(17, s, 21, (k, r) => [-1.85 + 1.6 * (r(5) - .5), 2.8 + 1.4 * (r(6) - .5), (r(1) - .5) * 2.2, .25 + 1.0 * r(2), (.06 + .10 * r(3)) * big, .17])];
  q.shard = t < 9 ? [] : Array.from({ length: 16 }, (_, k) => { const a = rnd(k, 1) * TAU, x0 = -1.85 + 1.2 * Math.cos(a), y0 = 2.7 + 1.5 * S(a), vx = .3 * Math.cos(a) + .7 * (rnd(k, 2) - .5) + (k % 2 ? .3 : -.3), vy = .45 + .75 * rnd(k, 3), g = .17, fl = .05 + .25 * rnd(k, 4), tl = (vy + Math.sqrt(vy * vy + 4 * g * (y0 - fl))) / (2 * g), e = Math.min(s + .4, tl), b = s + .4 - tl, hp = b > 0 && b < 2.4 ? .25 * S(b / 2.4 * 3.14) : 0;
    return [Math.max(-7.6, Math.min(7.6, x0 + vx * (e + Math.min(Math.max(0, b), 2) * .3))), y0 + vy * e - g * e * e + hp, a + (e + Math.min(Math.max(0, b), 2.4) * .4) * (rnd(k, 5) - .5) * 1.6]; });
  return q; }
