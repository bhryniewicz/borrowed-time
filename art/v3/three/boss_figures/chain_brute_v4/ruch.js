// Ruch Naczelnika pieczęci: pose(taśma, klatka) → pola POZY. Ciężka masa: najpierw nogi, z opóźnieniem tułów, na końcu kula, kable i poły.
// hip [x, y] biodra · lean pochylenie tułowia (+ w przód) · head · ball [x, y, z] środek kuli · free [x, y, z] dłoń, gdy kula wypadła · handC · legN/legF [x, y] stopy
// sway kable · coat poły · flare rozdmuch pół · drag wleczenie kabli · mast maszt · sp numer wyładowania · zap siła · stray piorun w górę · heat oczy i żar · dis rozpad
const TAU = 6.28319, S = Math.sin, clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x)), sm = (x) => { x = clamp(x); return x * x * (3 - 2 * x); };
const A = { hip: [0, 4.2], lean: .03, head: 0, ball: [-4.15, 5.7, 1.9], free: null, handC: [3.35, 2.75, 0], legN: [-1.35, 0], legF: [1.35, 0], sway: 0, coat: 0, flare: 0, drag: 0, mast: 0, sp: 0, zap: .7, stray: 0, heat: 1, dis: 0 };
export const REST = ['a', 0];
// attack: zamach kulą w bok i cios w przód. charge: 0–5 unosi pięść, 6–11 pętla drżenia, 12–15 leci w dół. vent: 0 = uderzenie w posadzkę, 0–7 przy ziemi, 8–15 wstaje i rusza.
export const TAPES = [
  { name: 'idle', frames: 24, fps: 10, loop: true, hit: null }, { name: 'walk', frames: 24, fps: 12, loop: true, hit: null },
  { name: 'attack', frames: 16, fps: 14, loop: true, hit: 9 }, { name: 'hit', frames: 8, fps: 24, loop: false, hit: 0 },
  { name: 'charge', frames: 16, fps: 16, loop: true, hit: null }, { name: 'vent', frames: 16, fps: 16, loop: true, hit: 0 }, { name: 'die', frames: 24, fps: 14, loop: false, hit: 14 }];
const lin = (a, b, w) => Array.isArray(a) ? a.map((v, i) => v + (b[i] - v) * w) : a + (b - a) * w;
/** klucze [[klatka, pola, zryw?]]; zryw – przyspiesza do końca */
const keys = (base, K, t) => { const o = { ...base }; for (const f of new Set(K.flatMap((k) => Object.keys(k[1])))) { let p = [0, base]; for (const k of K) { if (!(f in k[1])) continue; if (t < k[0]) { const u = (t - p[0]) / (k[0] - p[0]); o[f] = lin(p[1][f], k[1][f], k[2] ? u * u : sm(u)); break; } p = k; o[f] = k[1][f]; } } return o; };
const jolt = (t, t0, w = 1.9, d = .38) => t < t0 ? 0 : S((t - t0) * w) * Math.exp(-(t - t0) * d);
const shake = (t, a) => a * ((Math.floor(t) % 2 ? 1 : -1) * (.7 + .3 * S(Math.floor(t) * 2.7)));
const add = (v, x, y = 0) => [v[0] + x, v[1] + y, ...v.slice(2)];
const idle = (t) => { const h = t / 24 * TAU; return { ...A, hip: [0, 4.15 + .06 * S(h)], lean: .03 + .018 * S(h - .4), head: .05 * S(h - 1.1), ball: add(A.ball, .05 * S(h - 1.3), .16 * S(h - .9)), handC: add(A.handC, .06 * S(h - 1.5), .12 * S(h - 1)), sway: .5 * S(h - 1.6), coat: .12 * S(h - 1.2), mast: .012 * S(h - 1), sp: Math.floor(t / 2) % 12, zap: .7 + .2 * S(h * 2), heat: 1 + .12 * S(h * 2) }; };
/** podpora cofa się równo z marszem (62% pętli), potem ciężki przenos; 70 px świata na pętlę */
const LOOP = 70 / .9444 / 32, ST = .62, foot = (p) => { p = ((p % 1) + 1) % 1; const R = LOOP * ST / 2; if (p < ST) return [R - LOOP * p, 0]; const w = (p - ST) / (1 - ST); return [-R + 2 * R * sm(w), .85 * S(Math.PI * w ** .85)]; };
const walk = (t) => { const u = t / 24, h = u * TAU, two = 2 * h, down = Math.max(0, S(two + .1)) ** 1.4, a = foot(u), b = foot(u + .5);
  return { ...A, legN: [A.legN[0] + .15 + a[0], a[1]], legF: [A.legF[0] - .1 + b[0], b[1]], hip: [.10 + .22 * S(h - .15), 4.16 + .12 * S(two - 1.9) - .22 * down], lean: .09 + .05 * S(h + .1) + .025 * S(two - .5), head: -.03 + .07 * S(two - 1.6), ball: add(A.ball, .2 + .38 * S(h - .9), .15 + .32 * S(two - 1.9)), handC: add(A.handC, -.05 - .55 * S(h - .7), .2 + .18 * S(two - 2.1)),
    sway: .9 * S(h - 1.3) + .3 * S(two - 2), coat: -.25 + .30 * S(h - 1.1) + .12 * S(two - 1.8), drag: .8 + .3 * S(h - 1), mast: .03 * S(two - 2.2), sp: Math.floor(t / 2) % 12, zap: .75 + .3 * down, heat: 1 + .12 * down }; };
// uniesiona pięść: kula nad głową, drugi łokieć podparty, kabel pnie się za ręką
const UP = { hip: [-.25, 4.05], lean: -.16, head: -.16, ball: [-2.0, 11.35, 1.9], handC: [3.55, 3.5, .2], legN: [-1.75, 0], legF: [1.55, 0], sway: -.7, coat: .3, mast: -.02, zap: 1.3, stray: 1, heat: 1.3 };
const DOWN = { hip: [.75, 2.95], lean: .52, head: .05, ball: [3.35, 1.42, 2.2], handC: [4.6, 2.1, -.2], legN: [-1.75, 0], legF: [1.85, 0], sway: 1.2, coat: -.9, flare: .8, mast: .05, zap: 1.4, stray: 1.2, heat: 1.5 };
const FIELDS = ['hip', 'lean', 'head', 'ball', 'handC', 'legN', 'legF', 'sway', 'coat', 'flare', 'mast', 'zap', 'stray', 'heat', 'drag'], pick = (o) => Object.fromEntries(FIELDS.map((k) => [k, o[k]]));
export function pose(name, t) {
  if (name === 'a') return { ...A }; if (name === 'idle') return idle(t); if (name === 'walk') return walk(t);
  const b = idle(0), run = (q) => { q.sp = Math.floor(t / 2) + 20; return q; };
  if (name === 'charge') { const u = { ...A, ...UP };
    if (t < 6) return run(keys(b, [[2, { hip: [-.1, 3.55], lean: .10, ball: [-4.3, 4.3, 1.9], head: .06, zap: .9 }], [4, { ball: [-4.6, 8.4, 1.9], handC: [3.5, 3.0, .1] }], [6, { ...pick({ ...u }) }]], t));
    if (t < 12) { const h = (t - 6) / 6 * TAU, q = { ...u, hip: [UP.hip[0] + shake(t, .03), 4.05 + .05 * S(h)], lean: UP.lean + .02 * S(h), head: UP.head + .03 * S(h * 2), ball: add(UP.ball, shake(t, .07), .14 * S(h)), handC: add(UP.handC, 0, .06 * S(h - .6)), sway: -.7 + .35 * S(h), zap: 1.3 + .1 * S(h * 2) }; q.sp = Math.floor(t); return q; }
    const q = keys(u, [[2, { hip: [-.3, 4.3], lean: -.24, ball: [-2.3, 11.55, 1.9], head: -.2, stray: 1.2 }], [3, { lean: .10, hip: [.3, 3.9], ball: [1.3, 10.1, 2.2], sway: -1.6, coat: .9 }], [4, { ...pick({ ...u, ...DOWN }) }, 1]], t - 12); return Object.assign(run(q), { sp: t }); }
  if (name === 'vent') { // kl. 0 = pięść w posadzce. Boss w świecie rusza od razu (boss losowy: 45 px/s), więc figura cofa się o tyle w kadrze i nadgania krokiem.
    const d = { ...A, ...DOWN }, w = walk(0), back = (k) => -45 / 16 / .9444 / 32 * k, q = keys(d, [[1.5, { hip: [.80, 2.75], flare: 1, coat: -1.1 }], [3, { hip: [.72, 2.95] }], [6.5, { lean: .48, stray: .7, zap: 1.1, flare: .3, head: .12, coat: -.3, sway: .2 }], [8, { ball: [3.0, 1.55, 2.2], handC: [4.3, 2.3, -.1] }], [11.5, { lean: .14, hip: [.25, 3.75], ball: [-1.6, 3.0, 2.5] }], [16, { ...pick({ ...w }) }]], t);
    const j = jolt(t, 0, 2.2, .5), off = t < 8 ? back(t) : back(8) * (1 - sm((t - 8) / 6)); q.lean += .05 * j; q.head += .16 * j; q.mast += .08 * j; for (const f of ['hip', 'ball', 'handC']) q[f] = add(q[f], off);
    const step = (f, a, z, t0, t1) => { const u = clamp((t - t0) / (t1 - t0)); return [t < 8 ? f[0] + back(t) : t < t0 ? f[0] + back(t) : lin(f[0] + back(t0), z[0], sm(u)), .7 * S(Math.PI * u) * (u < 1 ? 1 : 0) + z[1] * (u >= 1 ? 1 : 0)]; }; q.legN = step(DOWN.legN, 0, w.legN, 8, 11.5); q.legF = step(DOWN.legF, 0, w.legF, 11.5, 15); return run(q); }
  if (name === 'attack') { // ciężar w tył, kula daleko za plecy, potem szeroki cios w przód na wysokości Maszyny
    const q = keys(b, [[3, { hip: [-.25, 3.9], lean: -.05, ball: [-5.1, 5.3, 1.6] }], [7, { hip: [-.55, 4.1], lean: -.20, head: -.10, ball: [-5.2, 8.9, 1.5], handC: [3.9, 4.0, .2], sway: -1, coat: .5, zap: 1.2, stray: .5, legF: [1.6, 0], heat: 1.25 }], [9, { hip: [.75, 3.55], lean: .30, head: .02, ball: [4.75, 3.6, 2.5], handC: [1.9, 3.4, -.6], sway: 1.3, coat: -.9, zap: 1.4, stray: 1, legN: [-1.5, 0], legF: [2.1, 0] }, 1], [10.5, { hip: [.85, 3.4], lean: .34, ball: [4.8, 3.2, 2.5] }], [12.5, { lean: .18, ball: [-.6, 2.6, 2.7], hip: [.35, 3.8], stray: 0, sway: .3, coat: .2 }], [16, pick(b)]], t);
    const j = jolt(t, 9); q.head += .10 * j; q.mast += .07 * j; q.sway += .6 * j; return run(q); }
  if (name === 'hit') { const q = keys({ ...b, hip: [-.35, 4.0], lean: -.14, head: -.20, sway: -1, coat: .5, zap: 1.3 }, [[1, { hip: [-.50, 3.85], lean: -.20, head: -.12, ball: [-4.6, 6.5, 1.9], handC: [3.9, 3.5, .1] }], [3, { lean: -.06, head: .12, sway: .9, coat: -.3, ball: [-4.3, 5.2, 1.9], mast: .05 }], [7.5, pick(b)]], t); return run(q); }
  // ŚMIERĆ: wyładowanie wraca w niego (0–5) → kula wypada z pięści, kolana puszczają (5–10) → pada na twarz (14) → światło gaśnie, rozpad (16–23)
  const q = keys({ ...b, hip: [-.3, 4.0], lean: -.12, zap: 1.4, stray: 1, head: -.1 }, [[4, { hip: [-.4, 4.1], lean: -.24, head: -.26, ball: [-4.2, 8.0, 1.9], handC: [4.3, 5.4, .3], stray: 1.4, sway: -1, heat: 1.6 }], [6, { ball: [-4.3, 7.0, 1.9] }], [9.5, { hip: [-.2, 2.3], lean: .22, head: .14, handC: [3.6, 1.6, .2], legN: [-1.9, 0], legF: [1.7, 0], ball: [-4.9, 1.38, 1.9], stray: .5, zap: .9, sway: .8 }, 1], [11.5, { lean: .30 }],
    [14, { hip: [.1, 1.75], lean: 1.12, head: -.35, handC: [5.9, .8, .2], coat: -.6, ball: [-5.3, 1.38, 1.9], stray: 0, zap: .5, flare: .5 }, 1], [16, { lean: 1.07, flare: 0 }], [18, { lean: 1.14, hip: [.15, 1.6], zap: 0, heat: .8 }], [21, { heat: 0 }]], t);
  if (t < 5) { q.hip = add(q.hip, shake(t, .06)); q.mast += shake(t, .02); }
  if (t > 6) q.free = lin([-3.5, 7.2, 1.6], [1.6, .85, 2.0], sm((t - 6) / 8)); q.ball = add(q.ball, 0, .35 * Math.max(0, S(clamp((t - 9.5) / 2.5) * Math.PI))); q.head += .12 * jolt(t, 14, 1.8, .5); q.dis = Math.max(0, (t - 16.5) / 6.9); return run(q);
}
