// Ruch widma: pose(taśma, chwila w klatkach, także ułamkowa) -> pola POZY dla figure.js. Dół ciała czyta pozę sprzed `lag` klatek (figure.js),
// więc materia sama ciągnie się za ruchem. Pętle są funkcją fazy (całkowite krotności), jednorazowe – kluczami.
const TAU = 6.28319, S = Math.sin, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); };
export const POSE = {
  a: { ph: .6, amp: .07, lift: 0, lean: 0, trail: .55, tear: 1.12, pend: 0, hour: 283, min: 121, sec: 0, spin: 0, spread: 1, armL: 0, armR: 0, drift: 0, dx: 0 },
  b: { ph: 2.4, amp: .20, lift: .15, lean: .34, trail: 3.0, tear: 1.6, pend: -.16, hour: 283, min: 121, sec: 0, spin: .35, spread: 1.06, armL: -.20, armR: .42, drift: 1, dx: .3 },
};
// n klatek, fps, pętla, klatka zdarzenia, opóźnienie materii w klatkach
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null, lag: 5 }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null, lag: 5 },
  { name: 'attack', frames: 16, fps: 14, loop: false, hit: 9, lag: 3 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0, lag: 1.6 }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 17, lag: 3 }];
export const REST = ['b', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
const EX = { live: 1, thin: .16, curl: 0, minLen: 1, smear: 0, rip: 0, burst: 0, dis: 0, dim: 1, cx: 0, cy: 0, cr: 0, fx: 0, fy: 0, fr: 0, gfall: -9, life: 0 };
const mix = (a, b, w) => Object.fromEntries(Object.keys(a).map((k) => [k, a[k] + ((b[k] ?? a[k]) - a[k]) * w]));
/** klucze [[klatka, pola…]]: pola przechodzą gładko do następnego klucza, w którym występują */
const keys = (base, K, t) => { const o = { ...base }, F = new Set(K.flatMap((k) => Object.keys(k[1]))); for (const f of F) { const L = K.filter((k) => f in k[1]); let p = [0, { [f]: base[f] }]; let v = null; for (const k of L) { if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
/** tyknięcie: 5 skoków po 30° z przestrzałem, potem wskazówka cofa się – nadgodziny nie mijają */
const tick = (t, n) => { const s = t / n * 6, i = Math.floor(s), f = s - i, step = 30; if (i >= 5) return step * 5 * (1 - sm(f * 1.15)); return step * (i + (f < .25 ? sm(f * 4) * 1.25 : f < .5 ? 1.25 - .25 * sm((f - .25) * 4) : 1)) ; };
const loop = (name, t) => { const n = 24, u = ((t % n) + n) % n, h = u / n * TAU, walk = name === 'walk';
  const q = { ...mix(POSE.a, POSE.b, walk ? 1.12 : .6), ...EX }, k = tick(u, n);
  q.ph = 2.4 + h; q.life = u / n; q.amp = walk ? .25 : .17;
  q.lift = walk ? .02 + .24 * S(h + .4) : -.05 + .30 * S(h); q.dx = walk ? .80 + .22 * S(h - .6) : .2 + .16 * S(h - 1.2);
  q.lean = walk ? .62 + .16 * S(h - .2) : .22 + .12 * S(h - .9); q.trail = walk ? 3.5 + .55 * S(h + 1.2) : 1.75 + .5 * S(h + 1.1);
  q.tear = walk ? 1.62 + .12 * S(h + 2) : 1.45 + .13 * S(h + 1.8); q.thin = walk ? .30 : .26;
  q.pend = (walk ? -.10 : 0) + (walk ? .17 : .20) * S(h * 2 - .8); q.sec = k; q.min = 121 + 3 * S(h * 6) * (u % 4 < 1.5 ? 1 : 0); q.hour = 283 - k * .06;
  q.spin = .35 + k * .0035 + .12 * S(h - 1); q.spread = 1.05 + .035 * S(h - .5); q.armL = (walk ? -.26 : -.12) + .10 * S(h - 1.3); q.armR = (walk ? .34 : .22) + .11 * S(h - 1.8); q.curl = .10 * S(h - 2.6);
  return q; };
const MID = () => { const a = loop('idle', 0), b = loop('walk', 0); return mix(a, b, .55); };
export function pose(name, t) {
  if (POSE[name]) return { ...EX, live: 0, thin: 0, ...POSE[name] };
  if (name === 'idle' || name === 'walk') return loop(name, t);
  t = Math.max(0, t); const base = MID(), T = tape(name);
  if (name === 'attack') { const q = keys(base, [[3, { dx: -.55, lean: -.15, trail: 1.2, armL: .22, spread: .96 }], [4, { armR: 1.0, min: -10, minLen: 1.7, curl: -.25, lift: .18 }], [7, { smear: 0, dx: -1.0, lean: -.45, trail: .5, armL: .35, armR: 1.25, min: -58, minLen: 3.0, tear: 1.35, spread: .92, pend: .35, lift: .22, curl: -.3 }],
      [8, { dx: .7, lean: .55, armR: .55, min: 25, minLen: 3.5, smear: .45, lift: .0 }], [9, { dx: 1.9, lean: 1.15, trail: 4.6, armR: -.12, armL: -.55, min: 104, minLen: 3.5, smear: 1, tear: 1.9, pend: -.5, spread: 1.16, curl: .3, lift: -.2 }], [10, { dx: 2.05, smear: .5, min: 112, trail: 5.0, lean: 1.1 }], [11, { smear: 0, dx: 1.8, armR: -.18, minLen: 3.0, tear: 1.85 }],
      [15.999, Object.fromEntries(['dx', 'lean', 'trail', 'armL', 'armR', 'min', 'minLen', 'tear', 'spread', 'pend', 'lift', 'curl'].map((k) => [k, base[k]]))]], t); q.ph = base.ph + t / T.frames * TAU; q.life = t / T.frames; q.amp = .2; q.sec = t < 8 ? -t * 40 : -320 + (t - 8) * 40; return q; }
  if (name === 'hit') { const b = { ...base, rip: .75, burst: .7, dx: base.dx - .35, lean: -.25, tear: 1.9, spread: 1.14, min: 40, hour: 330, armL: .12, armR: .85, curl: -.3, pend: .5 };
    const q = keys(b, [[1, { rip: 1, burst: 1, dx: base.dx - .75, lean: -.45, tear: 2.05, spread: 1.2, min: 250, armR: 1.0 }], [2.5, { rip: .8, burst: .72, pend: -.35, min: 330 }], [5, { rip: .3, burst: .22, tear: 1.75 }], [7.5, { rip: 0, burst: 0, dx: base.dx, lean: base.lean, tear: base.tear, spread: base.spread, min: 481, hour: 283, armL: base.armL, armR: base.armR, curl: 0, pend: base.pend }]], t); q.ph = base.ph - 1.6 + t / 8 * 1.6; q.sec = t * 77; q.life = t / 24; return q; }
  // śmierć: wstrząs, wskazówki stają (klatka 4), rozwianie od dołu, wahadło i zegar spadają, światło gaśnie
  const q = keys({ ...base, rip: .8, burst: .6, lean: -.4, tear: 2.0, spread: 1.15 }, [[1, { rip: .9, burst: .7, dx: base.dx - .6 }], [4, { rip: .18, burst: .15, min: 360, hour: 360, sec: 360, dx: base.dx - .3, tear: 1.7, spread: 1.05 }], [9, { rip: .22, trail: 1.5, armL: -.3, armR: .95, curl: -.35, lean: -.1, lift: .2, pend: 0 }], [17.5, { armR: 1.25, tear: 2.0 }], [17, { dim: 1 }], [23, { dim: 0 }]], t);
  q.dis = Math.max(0, (t - 3) / 15.5) * 1.8; q.ph = base.ph + t / 24 * TAU * .9; q.life = t / 24; q.gfall = t; q.amp = .22;
  const fall = (t0, t1, H, b1, d1, b2, d2) => { if (t <= t0) return 0; if (t <= t1) return -H * ((t - t0) / (t1 - t0)) ** 2; let s = (t - t1) / d1; if (s < 1) return -H + b1 * 4 * s * (1 - s); s = (t - t1 - d1) / d2; return s < 1 ? -H + b2 * 4 * s * (1 - s) : -H; };
  q.cy = fall(11.5, 17, 1, .13, 3.4, .03, 2); q.cx = .9 * sm((t - 14) / 9); q.cr = -.42 * sm((t - 13.5) / 9.5) ; q.fy = fall(7, 11.5, 1, .22, 3, .06, 2); q.fx = -1.7 * sm((t - 9) / 9); q.fr = 1.36 * sm((t - 8) / 7);
  return q; }
