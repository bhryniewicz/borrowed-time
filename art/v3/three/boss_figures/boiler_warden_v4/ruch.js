// Ruch Dozorcy: pose(taśma, chwila w klatkach, także ułamkowa) -> pola POZY dla figure.js. Dół ciała czyta pozę sprzed `lag` klatek (figure.js),
// więc materia sama ciągnie się za ruchem. Pętle są funkcją fazy (całkowite krotności), jednorazowe – kluczami. Latarnia jest ciężka: `lamp` spóźnia się za ręką.
const TAU = 6.28319, S = Math.sin, sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); };
export const POSE = {
  a: { ph: .6, amp: .07, lift: 0, lean: 0, trail: 0, dx: 0, tear: 1.15, armL: 0, armR: 0, curl: 0, lamp: 0, wheel: 0, mach: 0, needle: .28, fl: .8 },
  b: { ph: 2.4, amp: .17, lift: .22, lean: .32, trail: 1.25, dx: .15, tear: 1.55, armL: -.12, armR: .10, curl: -.12, lamp: -.13, wheel: .35, mach: .06, needle: .68, fl: 1.0 },
};
// n klatek, fps, pętla, klatka zdarzenia, opóźnienie materii w klatkach
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null, lag: 5 }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null, lag: 5 },
  { name: 'attack', frames: 16, fps: 14, loop: true, hit: 9, lag: 3 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0, lag: 1.6 }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 15, lag: 3 }];
export const LAMP_OFF = 10, WHEEL_OFF = 7, MACH_OFF = 9, CRADLE_OFF = 12;                                               // śmierć: garść puszcza latarnię, koło zaworu odpada z pleców, za nim cała maszyneria
export const REST = ['b', 0]; export const tape = (n) => TAPES.find((t) => t.name === n);
const EX = { live: 0, thin: 0, rip: 0, burst: 0, dis: 0, dim: 1, life: 0, flame: 1, cf: 1, lf: 1, smear: 0, spread: 1 };
const mix = (a, b, w) => Object.fromEntries(Object.keys(a).map((k) => [k, a[k] + ((b[k] ?? a[k]) - a[k]) * w]));
/** klucze [[klatka, pola…]]: pola przechodzą gładko do następnego klucza, w którym występują */
const keys = (base, K, t) => { const o = { ...base }, F = new Set(K.flatMap((k) => Object.keys(k[1]))); for (const f of F) { let p = [0, { [f]: base[f] }], v = null; for (const k of K.filter((k) => f in k[1])) { if (t <= k[0]) { v = p[1][f] + (k[1][f] - p[1][f]) * (k[0] === p[0] ? 1 : sm((t - p[0]) / (k[0] - p[0]))); break; } p = k; } o[f] = v ?? p[1][f]; } return o; };
/** koło zaworu pracuje skokami: obrót z zapadką, pełny obrót na pętlę (n skoków) */
const ratchet = (u, n) => { const s = u * n, i = Math.floor(s), f = s - i; return (i + (f < .55 ? sm(f / .55) * 1.12 : 1.12 - .12 * sm((f - .55) / .25))) / n * TAU; };
const loop = (name, t) => { const n = 24, u = ((t % n) + n) % n, h = u / n * TAU, walk = name === 'walk', q = { ...mix(POSE.a, POSE.b, .7), ...EX, live: 1, thin: walk ? .28 : .22, life: u / n };
  q.ph = 2.4 + h; q.amp = walk ? .22 : .15; q.tear = (walk ? 1.6 : 1.45) + .1 * S(h + 1.9);
  q.lift = walk ? .10 + .30 * S(h + .4) : .12 + .28 * S(h); q.dx = walk ? .42 + .18 * S(h - .6) : .1 + .15 * S(h - 1.2);
  q.lean = walk ? 1.15 + .26 * S(h - .2) : .2 + .11 * S(h - .9); q.trail = walk ? 3.2 + .75 * S(h + 1.2) : .95 + .42 * S(h + 1.1);
  q.armL = walk ? -.24 + .11 * S(h - 1.3) : -.08 + .10 * S(h - 1.3); q.armR = walk ? .14 + .09 * S(h - .6) : .06 + .06 * S(h - .6); q.lamp = walk ? -.16 + .21 * S(h - 1.7) : -.06 + .13 * S(h - 1.5); q.curl = -.08 + .14 * S(h - 2.4);
  q.wheel = .35 - (walk ? ratchet(u / n, 6) : ratchet(u / n, 3)); q.mach = (walk ? .08 : .04) + .035 * S(h - 1.6) + (walk ? .012 : .008) * S(h * 6);          // maszyneria drży od pracy
  q.needle = .62 + .20 * S(h * 2 + .5) + .06 * S(h * 7); q.fl = 1 + h * 3; q.flame = 1 + .10 * S(h * 4) + .05 * S(h * 7 + 1); return q; };
export function pose(name, t) {
  if (POSE[name]) return { ...EX, ...POSE[name] };
  if (name === 'lamp') return { ...EX, ...POSE.a, lamp: -.115, lf: 0, dim: 0 };                                    // sama zgaszona latarnia, prosto w dół
  if (name === 'idle' || name === 'walk') return loop(name, t);
  t = Math.max(0, t); const base = mix(loop('idle', 0), loop('walk', 0), .45), T = tape(name); base.wheel = .35; base.life = 0;
  const back = (...f) => Object.fromEntries(f.map((k) => [k, base[k]]));
  if (name === 'attack') { const q = keys(base, [[3, { dx: -.35, lean: -.05, trail: .9, armL: .10, armR: .55, lamp: .22, lift: .25 }],
      [6.5, { dx: -.75, lean: -.45, trail: .3, armL: .34, armR: .86, lamp: -.50, lift: .40, tear: 1.3, curl: -.3, mach: -.10, needle: 1.0, flame: .8, spread: .97 }], [7.3, { smear: 0, armR: .90, lamp: -.62, flame: .85 }],
      [8, { dx: -.1, lean: .4, armR: .55, lamp: -.50, smear: 0 }], [9, { dx: .55, lean: 1.15, trail: 3.6, armL: -.55, armR: -.34, lamp: .42, lift: -.10, tear: 1.85, curl: .3, mach: .20, spread: 1.10, flame: 1.18, smear: 1 }],
      [10, { dx: .45, lean: 1.2, trail: 4.0, armR: -.42, lamp: .46, smear: .75, mach: .22 }], [11, { smear: 0 }], [12, { lamp: .02, armR: -.20, dx: .5, flame: 1.12, needle: .35 }], [14, { lamp: -.26 }],
      [15.999, back('dx', 'lean', 'trail', 'armL', 'armR', 'lift', 'tear', 'curl', 'mach', 'needle', 'flame', 'spread', 'lamp')]], t);
    q.ph = base.ph + t / T.frames * TAU; q.life = t / T.frames; q.fl = base.fl + t / T.frames * TAU * 3; q.wheel = .35 + (t < 7 ? sm(t / 7) * 1.4 : 1.4 - (1.4 + TAU) * sm((t - 7) / 7)); return q; }
  if (name === 'hit') { const b = { ...base, rip: .75, burst: .7, dx: base.dx - .4, lean: -.2, tear: 1.85, spread: 1.10, mach: -.12, needle: 1.05, armL: .14, armR: .34, lamp: .30, curl: -.3, flame: .6 };
    const q = keys(b, [[1, { rip: 1, burst: 1, dx: base.dx - .8, lean: -.4, tear: 2.0, spread: 1.16, mach: -.18, lamp: .48, armR: .42, flame: .5 }], [2.5, { rip: .8, burst: .7, needle: .1 }], [4, { lamp: -.34, flame: 1.15 }], [5, { rip: .3, burst: .22, tear: 1.7, needle: .9 }],
      [7.5, { rip: 0, burst: 0, ...back('dx', 'lean', 'tear', 'spread', 'mach', 'needle', 'armL', 'armR', 'lamp', 'curl', 'flame') }]], t); q.ph = base.ph - 1.6 + t / 8 * 1.6; q.fl = base.fl + t * .8; q.wheel = .35 - TAU + sm(t / 7.5) * TAU; q.life = t / 24; return q; }
  // śmierć: wstrząs, ciśnienie spada (wskazówki do zera), koło zaworu odpada, szata rozwiewa się od dołu, latarnia spada, przewraca się i gaśnie
  const q = keys({ ...base, rip: .8, burst: .6, lean: -.35, tear: 1.95, spread: 1.12, lamp: .35, needle: 1.05 }, [[1, { rip: .95, burst: .75, dx: base.dx - .7, spread: 1.16 }], [4, { rip: .2, burst: .15, tear: 1.7, spread: 1.05, lamp: -.30, mach: -.1 }], [7, { lamp: .16, needle: 0 }],
    [9, { rip: .25, lean: -.25, trail: .8, lift: .35, armL: -.45, armR: .34, curl: -.45, lamp: -.10, mach: -.25 }], [10, { cf: 1 }], [13.5, { cf: 0 }], [14, { flame: 1 }], [15.5, { flame: 1.2, lf: 1 }], [17, { tear: 2.0, armR: .9, armL: -.8, dim: 1 }], [21.5, { flame: .25, lf: 0 }], [22.5, { dim: 0 }]], t);
  if (t > 9 && t < 14) q.cf *= .82 + .18 * S(t * 4.4); q.dis = Math.max(0, (t - 3) / 17) * 1.8; q.ph = base.ph + t / 24 * TAU * .9; q.fl = base.fl + t * .8; q.life = t / 24; q.amp = .22; q.wheel = .35 - 1.2 * sm(t / 5); return q; }
