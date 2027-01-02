// Ruch Inkasenta prądu: pose(taśma, klatka) → pola POZY dla figure.js (kąty w rad, przesunięcia w jednostkach = 32 px taśmy).
// Duch nie ma nóg: wisi nad posadzką, płomienie i strzępy faluje faza `ph` (w pętlach pełne obroty), żelazo na plecach spóźnia się za ciałem.
const TAU = 6.28319, S = Math.sin, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); };
export const POSE = { ph: 0, live: 0, amp: .30, fl: 0, // faza i siła falowania; fl – faza smug na ektoplazmie (0–1 = pętla)
  dx: 0, lean: 0, lift: 0, squash: 0,         // przesunięcie, pochył góry w przód, unoszenie, przysiad
  headR: 0, headX: 0, headY: 0,
  armR: 0, foreR: 0, curlR: 0, armL: 0, foreL: 0, curlL: 0, // bark, łokieć, palce; + = w przód i w górę (prawa), w górę (lewa)
  trail: 0,                                   // dół odpływa w tył
  cond: 0, ringL: 0, ringR: 0,                // wychył przewodnika i obręczy
  flare: 1, eye: 1, glow: 1,                  // długość płomieni, oczy, światło ektoplazmy
  zap: 0, arcs: 0, big: 0, seed: 0,           // iskry z przewodnika, łuki po ciele, wielki piorun w górę (0–1), rysunek piorunów
  rip: 0, burst: 0, dis: 0, fade: 0,          // trafienie, rozrzut, rozpad szaty, gaśnięcie ektoplazmy
  drop: 0, dropY: 0, dropR: 0 };              // żelazo odpadło: 1, droga w dół 0–1, obrót na posadzce
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null },
  { name: 'attack', frames: 16, fps: 14, loop: false, hit: 9 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0 }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 14 },
  { name: 'charge', frames: 12, fps: 16, loop: true, hit: null }, { name: 'vent', frames: 18, fps: 16, loop: false, hit: 1 }];
export const REST = ['a', 0];
/** klucze [[klatka, pola]]: pole przechodzi miękko do następnego klucza, w którym występuje */
const keys = (base, K, t) => { const o = { ...base }; for (const f of new Set(K.flatMap((k) => Object.keys(k[1])))) { let p = [0, { [f]: base[f] }], v = null; for (const k of K) { if (!(f in k[1])) continue; if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
const idle = (t) => { const h = t / 24 * TAU; return { ...POSE, live: 1, ph: h, fl: t / 24, dx: .10 * S(h), lean: .10 + .12 * S(h - .4), lift: .10 + .16 * S(h * 2 - .6) * .6 + .08 * S(h), headR: .05 * S(h - 1), headY: .05 * S(h * 2 - 1.2),
  armR: .07 * S(h - .8), foreR: .10 * S(h - 1.5), curlR: .16 * S(h - 2.1), armL: .07 * S(h + 1.6), foreL: .12 * S(h + .9), curlL: .16 * S(h + .2), trail: .15 + .12 * S(h - 1.4),
  cond: .035 * S(h - 1.1), ringL: .09 * S(h - 1.7), ringR: .08 * S(h - 2), glow: 1 + .05 * S(h * 2), flare: 1 + .07 * S(h * 2 + 1), zap: [5, 6, 7, 16, 17].includes(t) ? .55 : 0, seed: t }; };
const walk = (t) => { const h = t / 24 * TAU; return { ...POSE, live: 1, amp: .36, ph: h, fl: t / 24, dx: .22 + .16 * S(h * 2), lean: .78 + .16 * S(h * 2 - .6), lift: .16 + .20 * S(h * 2 - 1.1), headR: -.06 + .05 * S(h * 2 - 1.4), headX: .1, headY: -.04,
  armR: .20 + .18 * S(h - .6), foreR: .12 + .16 * S(h - 1.3), curlR: .2 * S(h - 1.9), armL: -.12 + .18 * S(h + 2.4), foreL: -.06 + .16 * S(h + 1.7), curlL: .2 * S(h + 1), trail: .95 + .22 * S(h * 2 - 1.5),
  cond: .05 + .05 * S(h * 2 - 1.6), ringL: .10 * S(h * 2 - 2), ringR: .10 * S(h * 2 - 2.4), glow: 1 + .05 * S(h * 2), flare: 1.06 + .07 * S(h * 2), zap: [3, 4, 14, 15, 16].includes(t) ? .55 : 0, seed: t + 3 }; };
const MID = () => { const a = idle(0), b = walk(0); return Object.fromEntries(Object.keys(a).map((k) => [k, (a[k] + b[k]) / 2])); };
const back = (b, ...x) => Object.fromEntries(Object.keys(POSE).filter((k) => !['ph', 'fl', 'live', 'amp', 'seed', 'zap', 'arcs', 'big', 'dis', 'fade', 'drop', 'dropY', 'dropR', ...x].includes(k)).map((k) => [k, b[k]]));
const CH = (t) => { const h = t / 12 * TAU, b = MID(); return { ...b, amp: .24, ph: h, fl: t / 12, dx: -.15 + .05 * S(h * 3), lean: .05 + .05 * S(h), lift: -.10 + .05 * S(h * 2), squash: .55 + .07 * S(h * 2), trail: 0, headR: -.14, headX: -.05, headY: -.10 + .03 * S(h * 3),
  armR: 1.00 + .05 * S(h * 2), foreR: 1.15 + .07 * S(h * 2 - 1), curlR: .45 + .12 * S(h * 3), armL: .80 + .05 * S(h * 2 + .6), foreL: .95 + .07 * S(h * 2), curlL: .45 + .12 * S(h * 3 + 1), cond: .03 * S(h * 3), ringL: .07 * S(h * 3 + 1), ringR: .07 * S(h * 3 + 2), glow: 1.15 + .08 * S(h * 2), eye: 1.3, flare: .92 + .06 * S(h * 2), zap: 1, arcs: 1, seed: 40 + (t >> 1) }; };
const base = { idle, walk, charge: CH,
  // cios: ręka w tył i w górę, potem bat z ektoplazmy w przód
  attack: (t) => { const b = MID(), q = keys(b, [[5.5, { dx: -.55, lean: -.50, lift: .30, armR: 1.22, foreR: .55, curlR: -.4, armL: .25, foreL: .2, headR: .10, trail: .2, cond: -.06, glow: 1.1, flare: 1.15 }], [7, { dx: -.65, lean: -.58, armR: 1.34, foreR: .62 }],
      [9, { dx: .55, lean: 1.55, lift: -.05, squash: .35, armR: .16, foreR: -.10, curlR: -.3, armL: -.35, foreL: -.2, headR: -.14, headX: .2, trail: 1.3, cond: .10, glow: 1.25, flare: .95 }], [11, { dx: .6, lean: 1.5, armR: -.06, foreR: -.25, curlR: .3 }], [15.9, { ...back(b) }]], t);
    q.ph = b.ph + t / 16 * TAU; q.fl = t / 16; q.zap = t >= 5 && t < 9 ? .6 : 0; q.arcs = t >= 8.5 && t < 12 ? 1 : 0; q.seed = 60 + t; return q; },
  hit: (t) => { const b = MID(), q = keys({ ...b, dx: b.dx - .35, lean: -.3, headR: .16, rip: .5, burst: .6, glow: 1.3 }, [[1.4, { dx: b.dx - .65, lean: -.62, headR: .22, armR: .55, foreR: .5, armL: .5, foreL: .4, curlR: -.4, curlL: -.4, burst: .9, rip: .5, flare: 1.25, cond: -.10, ringL: -.25, ringR: -.25 }], [4, { rip: .2, burst: .3 }], [7.6, { ...back(b) }]], t);
    q.ph = b.ph + t / 8 * 1.4; q.fl = t / 24; q.zap = t < 4 ? .7 : 0; q.seed = 80 + t; return q; },
  // rozładowanie: klatka 0 = uderzenie; wyprost, ręce w górę na boki, słup pioruna; potem opada i zbiera się do lotu
  vent: (t) => { const b = MID(), c = CH(0), q = keys({ ...c, lift: .30, squash: -.15, armR: 1.25, foreR: .25, curlR: -.5, armL: 1.05, foreL: .15, curlL: -.5, headR: .18, glow: 1.28, flare: 1.45, burst: .35, eye: 1.5 }, [[3, { lift: .35, squash: -.2, armR: 1.35, armL: 1.15, lean: -.15, burst: .25, glow: 1.22 }], [7, { lift: .2, glow: 1.0, flare: 1.0, armR: .55, foreR: .2, armL: .5, foreL: .2, squash: .2, eye: 1, headR: 0, burst: 0, curlR: .2, curlL: .2 }], [10, { lean: .55, squash: .35, lift: -.05, glow: .85, flare: .85 }], [17, { ...back(b) }]], t);
    q.ph = t / 18 * TAU; q.fl = t / 18; q.big = t < 4 ? 1 - .12 * t : 0; q.arcs = t < 6 ? 1 : 0; q.zap = t < 8 ? 1 - .06 * t : 0; q.seed = 100 + t; return q; },
  // śmierć: przeciążenie rozrywa go od środka, ektoplazma gaśnie od dołu, żelazo spada na posadzkę (14) na pustą szatę
  die: (t) => { const b = MID(), q = keys({ ...b, dx: b.dx - .3, lean: -.35, rip: .4, burst: .5, glow: 1.3 }, [[2, { dx: -.35, lean: -.7, headR: .28, armR: .9, foreR: .6, curlR: -.5, armL: .9, foreL: .5, curlL: -.5, burst: 1, flare: 1.35, glow: 1.3, lift: .5, trail: 0 }], [5, { lift: .6, burst: .7, rip: .25, glow: 1.25, flare: 1.4 }], [8, { lift: .2, glow: 1, fade: .18, dis: .10, headR: .1, flare: .9, burst: .3 }], [12, { fade: .52, dis: .42, squash: 2.6, lift: -.3, lean: .3, armR: -.2, foreR: -.3, armL: -.2, foreL: -.2, headR: -.3, burst: 0, glow: .75, eye: .6 }], [16, { fade: .84, dis: .78, squash: 5.2, headR: -.45, eye: 0 }], [20, { fade: 1, dis: .95, squash: 6.2, glow: .6 }]], t);
    q.ph = b.ph + t / 24 * TAU * 1.4; q.fl = t / 24; q.zap = t < 8 ? 1 : t < 12 ? .5 : [14, 15].includes(t) ? .6 : 0; q.arcs = t < 7 ? 1 : 0; q.big = [1, 2, 4].includes(t) ? .6 : 0; q.seed = 120 + t;
    if (t > 7) { const u = Math.min(1, (t - 7) / 7), s = (t - 14) / 3; q.drop = 1; q.dropY = u * u - (s > 0 && s < 1 ? .10 * 4 * s * (1 - s) : 0); q.dropR = sm((t - 8) / 7); } return q; } };
export const pose = (name, i) => base[name] ? base[name](i) : { ...POSE };
