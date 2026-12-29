// Pan 777 v4 – żywy automat z ilustracji autora (boss_splash_triple_seven): beczkowata skrzynia z trzema bębnami, wypłata, dźwignia z czerwoną kulą,
// nad skrzynią ciemna głowa z trzema zielonymi lampami pod krzywym kapeluszem, na skrzyni podarta szata. build(taśma, klatka) składa figurę z POZY.
import { make, M, at, lerp } from './parts.js';
import { pose, TAPES, rest } from './ruch.js'; export { TAPES, rest };
const TAU = 6.28319, fr = (x) => x - Math.floor(x), sm = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const rot = (p, c, a) => { const x = p[0] - c[0], y = p[1] - c[1], C = Math.cos(a), S = Math.sin(a); return [c[0] + x * C - y * S, c[1] + x * S + y * C, p[2]]; };
export function build(name, i) {
  const q = pose(name, i), G = make(), { surf, box, beam, ribbon, bone, poly, ball, coin } = G; G.q = q;
  // ---- układy: całość (podskok, przechył na krawędzi), skrzynia (skręt w prawo, wypukły przód, patrzymy lekko z dołu), kapelusz
  const YW = .27, cy = Math.cos(YW), sy = Math.sin(YW), edge = [q.tilt < 0 ? 2.6 : -2.6, 0, 0];
  const w0 = (p) => { const y = p[1] * (1 - .05 * q.squash * sm(0, 3, p[1])); const r = rot([p[0], y, p[2]], edge, q.tilt); return [r[0] + q.dx, r[1] + q.hop, r[2]]; };
  // awaria: brzuch składa się w harmonijkę (crush), góra opada; w0 = to samo bez składania (części, które odpadły)
  const world = (p) => w0([p[0], p[1] < 4 ? p[1] * (1 - .55 * q.crush) : p[1] - 2.2 * q.crush, p[2]]), mix3 = (a, b, w) => a.map((v, i) => lerp(v, b[i], w));
  const cabS = (p) => { const z = p[2] - .040 * p[0] * p[0], k = .30 * sm(.6, 5.2, p[1]); p = [p[0] * 1.07, p[1] * .985, p[2]]; let r = [p[0] * cy + z * sy, p[1] + k * (-p[0] * sy + z * cy), -p[0] * sy + z * cy]; r = rot(r, [0, 1, 0], q.cab - .022 * sm(1, 6, p[1])); return r; }, cab = (p) => world(cabS([p[0] + q.crush * .20 * Math.sin(p[1] * 3.6) * sm(0, .6, p[1]) * (1 - sm(3.6, 4.4, p[1])), p[1], p[2]])), cab0 = (p) => w0(cabS(p));
  const X = (f, g) => { const o = G.xf; G.xf = f; g(); G.xf = o; };
  // ---- dźwignia (za skrzynią, po prawej): gniazdo z zębatką, trzon, kula
  const LV = [3.62, 4.75, -.55];
  const lev = (p) => { const y = p[1] - LV[1], z = p[2] - LV[2], C = Math.cos(q.lever), S = Math.sin(q.lever); return world([p[0] + .5 * S, LV[1] + y * C - z * S, LV[2] + z * C + y * S]); };   // ciągnięta do widza i w dół
  X(world, () => { if (!q.claw) { bone(M.iron, [[2.2, 4.75, -.9, .52], [3.0, 4.75, -.8, .50], [3.25, 4.75, -.75, .40]], {}); ball(M.frame, [LV[0], LV[1], -.75], [.62, .62, .25]); ball(M.iron, [LV[0], LV[1], -.55], [.44, .44, .22]);
    for (let k = 0; k < 8; k++) { const a = k / 8 * TAU + .2 - q.lever * .5; ball(M.frame, [LV[0] + Math.cos(a) * .53, LV[1] + Math.sin(a) * .53, -.52], [.075, .075, .06]); } }
    else for (let k = 0; k < 11; k++) ball(M.iron, [90, 90, 0], [.1, .1, .1]); });
  X(lev, () => { const b = [4.12, 9.05]; bone(M.steel, [[3.66, 4.9, -.4, .17], [3.78, 6.0, -.4, .19], [3.9, 7.1, -.4, .16], [4.02, 8.2, -.4, .14]], {}); [[3.70, 5.35, .25], [3.725, 5.55, .21], [4.0, 8.12, .27], [4.02, 8.28, .22]].forEach(([x, y, r]) => ball(M.frame, [x, y, -.4], [r, .10, r]));
    const fb = q.ball; X((p) => mix3(lev(p), [p[0] - b[0] + fb[0], p[1] - b[1] + fb[1], p[2] + 2], fb[2]), () => ball(M.ball, [b[0], b[1], -.4], [.80, .80, .80])); });
  // ---- skrzynia
  X(cab, () => {
    box(M.iron, -2.45, 2.45, 7.0, 7.9, -1.9, .12); box(M.iron, -2.35, 2.35, .7, 4.2, -1.9, .05);                    // góra i brzuch
    box(M.iron, -2.45, -2.02, 4.1, 7.1, -1.9, .1); box(M.iron, 2.02, 2.45, 4.1, 7.1, -1.9, .1); box(M.dark, -2.1, 2.1, 4.1, 7.1, -1.9, -1.7);
    // zdobione boczne płyciny brzucha i nity
    for (const s of [-1, 1]) { const f = (z, m, d) => box(m, Math.min(s * 1.28, s * 2.12) + d, Math.max(s * 1.28, s * 2.12) - d, 1.45 + d, 3.45 - d, .05, z); f(.13, M.frame, 0); f(.15, M.dark, .10); for (const d of [-1, 1]) { const S = []; for (let k = 0; k <= 14; k++) { const e = k / 14, a = -1.57 * d + d * e * 6.6, R = .27 * (1 - .72 * e); S.push([s * (1.70 + R * Math.cos(a) * s * d), 2.45 + d * (.62 - .0) - d * .27 + Math.sin(a) * R + d * .0, .17, .055 - .025 * e]); } bone(M.frame, S, { nu: 60, nv: 8 }); } poly(M.frame, [[0, -.17], [.11, 0], [0, .17], [-.11, 0]], [s * 1.7, 2.45, .14], { th: .06, bev: .02 }); }
    // bębny: pełne walce o osi poziomej; symbole maluje farba z (s, q)
    [-1.34, 0, 1.34].forEach((x, k) => { const [ox, oy, oz, of] = q.out[k], R = 1.43, W = .57, off = of > 0, C = [x, 5.6, -.72], T = (p) => rot(p, C, oz);
      const V = (u, v) => { const a = lerp(-1.75, off ? 4.5 : 1.75, u), w = lerp(-W, W, v), p = T([C[0] + w, C[1] + Math.sin(a) * R, C[2] + Math.cos(a) * R]); return [...p, a * R / 1.2836 + q.reel[k], w, q.blur[k]]; };
      X((p) => { const c = cabS(p); return mix3(cab(p), [c[0] + ox, c[1] + oy, c[2] + 1.9 + k * .15], of); }, () => { surf(M.reel, V, 90, 12, { live: 1, seed: k }); for (const s of [-1, 1]) surf(M.steel, (u, v) => { const a = u * TAU, r = R * lerp(.25, 1.03, v); return [...T([C[0] + s * (W + .01), C[1] + Math.sin(a) * r, C[2] + Math.cos(a) * r]), a, r]; }, 40, 6, {}); }); });
    // słupki między bębnami (gną się po beczce) i miedziane listwy boczne
    const post = (m, x, w, R, d) => surf(m, (u, v) => { const a = lerp(-1.12, 1.12, u), n = [-1, -.8, 0, .8, 1], e = [-.5, 0, .06, 0, -.5], f = Math.min(v * 4, 3.9999), j = Math.floor(f), t = f - j; return [x + lerp(n[j], n[j + 1], t) * w, 5.6 + Math.sin(a) * R, -.72 + Math.cos(a) * (R + d + lerp(e[j], e[j + 1], t)), a, lerp(n[j], n[j + 1], t) * w]; }, 40, 12);
    post(M.dark, -.67, .115, 1.5, .02); post(M.dark, .67, .115, 1.5, .02); post(M.iron, -2.12, .24, 1.5, .02); post(M.iron, 2.12, .24, 1.5, .02); post(M.frame, -1.95, .075, 1.55, .05); post(M.frame, 1.95, .075, 1.55, .05); post(M.frame, -2.40, .09, 1.5, .06); post(M.frame, 2.40, .09, 1.5, .06);
  });
  const fall = (p) => (q.panel ? rot([p[0] + q.panel * .5, p[1] - q.panel * q.panel * 1.1, p[2] + q.panel * .6], [0, 6, 0], -.35 * q.panel) : p);
  const PR = [[-.5, .0], [-.5, .75], [-.30, .85], [-.24, .62], [.12, .72], [.18, 1.0], [.42, 1.0], [.5, .8], [.5, 0]];
  const horn = (x, up) => { const e = Math.max(0, Math.abs(x) - 2.3); return up * (e * e * 1.1 + e * .10); };
  X((p) => cab0(fall(p)), () => {
    beam(M.frame, (u) => { const x = lerp(-3.02, 3.02, u), e = 1 - .72 * sm(2.55, 3.02, Math.abs(x)); return [x, 7.32 + horn(x, 1), .0, .56 * e, .98]; }, PR);
    box(M.dark, -2.3, 2.3, 7.6, 7.72, -.1, .72); 
    // ozdoba nad oknem: kartusz i liściaste zawijasy
    poly(M.frame, [[-.42, -.1], [-.36, .34], [-.2, .42], [-.12, .66], [0, .86], [.12, .66], [.2, .42], [.36, .34], [.42, -.1]], [0, 7.65, .62], { th: .12, bev: .05 }); ball(M.ball, [0, 7.98, .82], [.17, .20, .1]);
    for (const s of [-1, 1]) { bone(M.frame, [[s * .35, 7.72, .70, .13], [s * .85, 8.05, .70, .14], [s * 1.35, 7.95, .68, .12], [s * 1.42, 7.70, .68, .09], [s * 1.18, 7.72, .72, .07], [s * 1.2, 7.84, .74, .04]], {}); bone(M.frame, [[s * 1.35, 7.68, .60, .10], [s * 1.8, 7.92, .60, .13], [s * 2.25, 7.82, .58, .09], [s * (s < 0 ? 2.55 : 2.35), s < 0 ? 7.96 : 7.70, .56, .03]], {}); bone(M.frame, [[s * .7, 7.85, .60, .09], [s * .88, 8.28, .60, .08], [s * 1.12, 8.42, .60, .03]], {}); } });
  X(cab, () => {
    beam(M.frame, (u) => { const x = lerp(-3.02, 3.02, u), e = 1 - .66 * sm(2.55, 3.02, Math.abs(x)); return [x, 4.02 - horn(x, .8), .0, .56 * e, .98]; }, PR.map(([a, b]) => [-a, b]).reverse());
    for (const [y, z] of [[7.27, .74], [4.06, .74]]) for (let k = 0; k < 9; k++) { const on = Math.max(q.lamp[2], q.lamp[0]) * (q.lamp[2] ? 1 : Math.abs(fr((k + (y > 5 ? 0 : 1)) / 3 + q.lamp[1]) * 3) < .99 ? 1 : .15); X((p) => (y > 5 ? cab0(fall(p)) : cab(p)), () => ball(M.lamp, [-2.3 + k * .575, y + horn(-2.3 + k * .575, y > 5 ? 1 : -.8), z], [.085, .085, .07], { seed: on })); }
    // wypłata: nisza z żarem, kolumienki, gzyms, misa
    box(M.dark, -1.16, 1.16, 2.25, 3.62, -.4, .12); surf(M.ember, (u, v) => { const x = lerp(-.92, .92, u), y = lerp(2.42, 3.42, v); return [x, y, .16, x, y - 2.9]; }, 12, 12);
    for (const s of [-1, 1]) { bone(M.frame, [[s * 1.04, 2.3, .28, .17], [s * 1.04, 2.5, .28, .10], [s * 1.04, 3.3, .28, .10], [s * 1.04, 3.55, .28, .17]], {}); bone(M.frame, [[s * .74, 2.35, .24, .07], [s * .74, 3.45, .24, .07]], {}); }
    [[-.40, 2.52, .30, .5], [.28, 2.50, .32, -.4], [-.02, 2.72, .30, .2], [.52, 2.66, .24, .9], [-.62, 2.44, .22, -.7]].forEach(([x, y, r, a], k) => coin([x, y, .32 + k * .03], r, .05, a, .5 - k * .3, { seed: k }));
    beam(M.frame, (u) => { const x = lerp(-1.32, 1.32, u); return [x, 2.24 + .10 * sm(.9, 1.32, Math.abs(x)), 0, .30, 1.05 - .25 * Math.abs(x) / 1.32]; }, PR);
    // noga wypłaty z zawijasem (jak na ilustracji) i ciężka stopniowana podstawa
    poly(M.frame, [[-.62, .9], [-.34, .5], [-.30, .2], [-.66, -.06], [-.56, -.24], [.56, -.24], [.66, -.06], [.30, .2], [.34, .5], [.62, .9]], [0, 1.22, .35], { th: .2, bev: .06 }); ball(M.ember, [0, 1.62, .62], [.12, .16, .08]);
    for (const s of [-1, 1]) bone(M.frame, [[s * .4, 1.98, .5, .10], [s * .95, 1.78, .45, .11], [s * 1.02, 1.42, .42, .09], [s * .78, 1.38, .46, .07], [s * .78, 1.56, .48, .04]], {});
    beam(M.frame, (u) => [lerp(-2.65, 2.65, u), .92, .0, .30, .62], PR); box(M.iron, -2.7, 2.7, .28, .80, -2.0, .42); beam(M.iron, (u) => [lerp(-3.0, 3.0, u), .17, .0, .36, .85], PR);
    for (let k = 0; k < 7; k++) ball(M.frame, [-2.4 + k * .8, .55, .44], [.075, .075, .05]); });
  // ---- szata: płaty zwisające ze skrzyni, dół rozlewa się jak na ilustracji
  const wv = (k, a = 1) => (u) => [Math.sin(u * 5 - q.ph + k) * q.amp * a * u * 2 - q.trail * u * u * .8, 0];
  const cloth = (p) => { const w = sm(2.0, 5.2, Math.abs(p[0])) * sm(9.4, 2.5, p[1]) , f = q.flap * w; const o = world([p[0] + Math.sign(p[0]) * f * .55 + q.lag * w, p[1] + Math.max(f, -.45 * p[1]), p[2]]), m = Math.min(p[1], .02); if (o[1] < m + .22) o[1] = m + .22 * Math.exp((o[1] - m - .22) / .22); return o; };   // materia spóźnia się za skrzynią i kładzie na posadzce
  X(cloth, () => {
    const r = (P) => P.map(([x, y, l, z = 0, w = l]) => [x, y, z, l, w]);
    [[M.back, [[-2.5, 7.4, .7, -1.8], [-3.4, 5.2, 1.0, -1.8], [-4.2, 2.8, 1.15, -1.8], [-5.6, .5, .8, -1.8], [-6.1, .1, .3, -1.8]], 1], [M.back, [[2.3, 7.4, .7, -1.8], [3.3, 5.0, .9, -1.8], [4.1, 2.6, 1.1, -1.8], [5.3, .5, .8, -1.8], [5.9, .1, .3, -1.8]], 2],
      [M.back, [[-2.4, 5.0, .7, -1.6], [-3.1, 2.8, .9, -1.6], [-3.9, .9, .9, -1.6], [-4.5, .1, .5, -1.6]], 3], [M.back, [[2.5, 4.6, .6, -1.6], [3.2, 2.6, .8, -1.6], [3.8, .9, .9, -1.6], [4.4, .1, .5, -1.6]], 4],
      [M.cloth, [[-2.7, 7.7, .45, -.7], [-3.15, 6.0, .55, -.6], [-3.2, 4.0, .60, -.5], [-3.5, 2.0, .75, -.4], [-4.1, .5, .65, -.4], [-4.4, .08, .3, -.4]], 5], [M.cape, [[-2.95, 6.9, .10, -.35], [-3.0, 5.0, .34, -.3], [-3.0, 3.0, .42, -.2], [-3.35, 1.1, .50, -.1], [-3.7, .1, .22, -.1]], 6],
      [M.cloth, [[2.75, 7.4, .4, -1.0], [3.0, 5.6, .42, -1.0], [2.95, 3.8, .55, -.9], [3.3, 1.9, .7, -.7], [3.9, .5, .6, -.6], [4.2, .08, .3, -.6]], 7], [M.cape, [[2.95, 5.3, .08, -.6], [3.0, 3.7, .32, -.5], [3.05, 2.1, .42, -.3], [3.4, .8, .46, -.2], [3.7, .1, .2, -.2]], 8],
    ].forEach(([m, P, s]) => ribbon(m, r(P), { bulge: .35, fold: .15, folds: 3, seed: s, tear: 1.0, wave: wv(s) }));
    // rozlane strzępy przy posadzce
    [[-3.6, 1.5, -5.4, .5, -6.9, .12, .34], [-3.2, .9, -4.6, .35, -5.7, .08, .30], [3.4, 1.4, 4.9, .5, 6.4, .12, .32], [3.0, .8, 4.2, .3, 5.3, .08, .28], [-3.9, 2.6, -5.3, 1.5, -6.2, .7, .26], [3.8, 2.6, 5.0, 1.5, 5.8, .8, .24]].forEach(([a, b, c, d, e, f, w], k) => ribbon(k % 2 ? M.cape : M.cloth, r([[a, b, w * .25], [(a + c) / 2, (b + d) / 2 + .1, w * .9], [c, d, w], [e, f, w * .22]].map((p) => [...p, -1.25 + k * .05])), { bulge: .2, fold: .08, folds: 2, seed: 20 + k, tear: .9, wave: wv(k, .6), nu: 50, nv: 18 }));
    // lewy rękaw: pusty i podarty (a) albo ze szponem (b)
    if (!q.claw) { ribbon(M.cloth, r([[-2.7, 7.6, .55, .1], [-3.75, 6.5, .72, .1], [-4.45, 5.0, .70, .1], [-4.75, 3.6, .62, .1], [-4.9, 2.5, .25, .1]]), { bulge: .45, fold: .13, folds: 2.5, seed: 9, tear: .9, wave: wv(2, 1.6) }); [[-4.2, 5.2, -4.7, 3.6, -4.9, 1.7, .26], [-4.7, 5.2, -5.4, 3.9, -5.6, 2.6, .24], [-3.8, 5.4, -4.1, 3.8, -4.2, 2.3, .28]].forEach(([a, b, c, d, e, f, w], k) => ribbon(k % 2 ? M.cape : M.back, r([[a, b, w], [c, d, w * 1.2], [e, f, w * .3]].map((p) => [...p, .12 + k * .05])), { bulge: .2, fold: .08, folds: 2, seed: 30 + k, tear: .9, wave: wv(k + 3, 1.8), nu: 50, nv: 18 })); }
    else { ribbon(M.cloth, r([[-2.7, 7.6, .6, .1], [-3.9, 6.9, .75, .1], [-5.0, 6.1, .74, .1], [-5.8, 5.2, .62, .1], [-6.3, 4.6, .3, .1]]), { bulge: .5, fold: .13, folds: 2.5, seed: 9, tear: .8 }); [[-3.6, 6.4, -3.9, 4.6, -4.1, 2.6, .5], [-4.6, 6.0, -4.9, 4.6, -5.1, 3.2, .42], [-4.7, 6.8, -5.6, 6.9, -6.2, 6.2, .22]].forEach(([a, b, c, d, e, f, w], k) => ribbon(k % 2 ? M.cape : M.back, r([[a, b, w], [c, d, w * 1.1], [e, f, w * .3]].map((p) => [...p, -.1 + k * .1])), { bulge: .2, fold: .08, folds: 2, seed: 30 + k, tear: .9, wave: wv(k + 3, 1.2), nu: 50, nv: 18 })); }
    const cl = (P) => bone(M.claw, P.map((p) => (q.claw ? p : [90, 90, 0, .1])), { knuckle: .35 });
    cl([[-4.9, 6.0, -.3, .24], [-5.9, 5.0, .1, .26], [-6.4, 4.5, .4, .42], [-6.6, 4.2, .4, .3]]);
    [[[-6.6, 4.5], [-7.2, 4.4], [-7.6, 3.9], [-7.7, 3.2]], [[-6.7, 4.3], [-7.1, 3.9], [-7.2, 3.3], [-6.95, 2.6]], [[-6.4, 4.2], [-6.5, 3.7], [-6.4, 3.2], [-6.15, 2.8]], [[-6.1, 4.3], [-5.8, 3.9], [-5.6, 3.5], [-5.3, 3.3]]].forEach((f, k) => cl(f.map(([x, y], j) => [x, y, .5 + k * .05, [.17, .15, .12, .02][j]])));
    ribbon(M.cloth, r([[3.95, 6.35, .42, -.2], [4.05, 5.6, .62, -.2], [3.95, 4.7, .75, -.2], [3.7, 3.7, .62, -.2], [3.6, 2.7, .2, -.2]].map((p) => (q.claw ? p : [90 + p[0], p[1], p[2], p[3]]))), { bulge: .5, fold: .13, folds: 2.5, seed: 10, tear: .8 });
    [0, 1, 2, 3].forEach((k) => cl([[3.52, 7.02 - k * .23, .0, .12], [3.72, 7.06 - k * .23, .22, .15], [4.05, 7.02 - k * .23, .22, .15], [4.28, 6.92 - k * .23, .0, .12]]));
    // prawy rękaw w wersji a: płat zwisający za dźwignią
    ribbon(M.cape, r([[2.7, 7.5, .5, -1.2], [3.6, 6.4, .55, -1.2], [4.35, 4.9, .62, -1.2], [4.6, 3.5, .5, -1.2], [4.8, 2.3, .2, -1.2]].map((p) => (q.claw ? [90 + p[0], p[1], p[2], p[3]] : p))), { bulge: .35, fold: .13, folds: 2.5, seed: 11, tear: 1.0, wave: wv(5, 1.6) });
    // frędzle: poszarpany brzeg barków i płatów po obu stronach
    [[-3.2, 7.2, -3.9, 6.3, -4.25, 5.3, .24], [-2.9, 7.0, -3.35, 6.0, -3.5, 4.9, .24], [-3.5, 6.7, -4.5, 6.2, -5.3, 5.3, .26], [-3.3, 5.6, -3.7, 4.4, -3.75, 3.2, .26], [-3.0, 4.6, -3.3, 3.3, -3.45, 2.1, .24], [-3.6, 3.2, -4.4, 2.0, -5.2, 1.2, .26], [-3.2, 2.4, -3.8, 1.2, -4.6, .5, .26],
      [2.9, 7.0, 3.25, 6.1, 3.3, 5.3, .20], [3.2, 6.9, 3.8, 6.0, 4.25, 5.0, .20], [3.1, 4.0, 3.5, 2.8, 3.6, 1.7, .24], [3.5, 3.2, 4.3, 2.0, 4.9, 1.1, .26], [3.1, 2.2, 3.7, 1.1, 4.4, .45, .24]].forEach(([a, b, c, d, e, f, w], k) => ribbon([M.cape, M.cloth, M.back][k % 3], r([[a, b, w * .15], [(a + c) / 2, (b + d) / 2, w * .9], [c, d, w * 1.2], [e, f, w * .25]].map((p) => [...p, (k > 6 ? -.45 : .45) + (k % 7) * .04 - (d < 3 ? .8 : 0)])), { bulge: .05, fold: .07, folds: 1.6, seed: 50 + k, tear: 1.15, wave: wv(k, 1.3), nu: 50, nv: 16 }));
    [[-3.0, 7.5, -3.9, 7.35, -4.6, 6.7, .20, -.2], [-4.4, 5.2, -5.2, 4.5, -5.7, 3.5, .22, .3], [-4.5, 4.2, -5.0, 3.0, -5.3, 2.0, .20, .3], [3.1, 7.2, 3.9, 6.9, 4.5, 6.2, .18, -1.1], [4.3, 5.2, 4.9, 4.3, 5.2, 3.3, .20, -1.0], [4.3, 4.0, 4.7, 2.9, 4.9, 1.9, .20, -1.0]].forEach(([a, b, c, d, e, f, w, z], k) => ribbon([M.cape, M.cloth][k % 2], r([[a, b, w * .5], [c, d, w * 1.2], [e, f, w * .2]].map((p) => [...p, z])), { bulge: .16, fold: .07, folds: 1.6, seed: 70 + k, tear: .95, wave: wv(k + 2, 1.3), nu: 50, nv: 16 }));
    // jasna lamówka poły po lewej stronie skrzyni (jak na ilustracji) i krótsza po prawej
    ribbon(M.trim, r([[-2.35, 8.2, .06, .55], [-2.95, 7.6, .13, .62], [-3.12, 6.5, .12, .62], [-2.98, 5.2, .13, .5], [-3.10, 3.7, .11, .4], [-3.0, 2.5, .05, .3]]), { bulge: .12, fold: .02, folds: 1, seed: 80, tear: .22, wave: wv(5, .4), nv: 12 }); ribbon(M.trim, r([[2.6, 7.9, .05, .2], [3.05, 7.2, .11, .3], [3.12, 6.2, .10, .2], [3.05, 5.4, .04, .1]]), { bulge: .1, fold: .02, folds: 1, seed: 81, tear: .22, wave: wv(6, .4), nv: 12 });
    // barki i kołnierz
    const HD = q.head;
    ribbon(M.cape, r([[-.9, 8.75, .5, -.3], [-1.9, 8.35, .55, -.2], [-2.75, 7.75, .56, .0], [-3.3, 6.9, .45, .1], [-3.55, 6.1, .15, .1]]), { bulge: .45, fold: .12, folds: 2.5, seed: 12, tear: .85, wave: wv(1, .5) }); ribbon(M.cape, r([[1.2, 8.5, .45, -.3], [2.0, 8.1, .50, -.2], [2.75, 7.45, .48, -.1], [3.2, 6.6, .36, 0], [3.35, 5.9, .12, 0]]), { bulge: .4, fold: .12, folds: 2.5, seed: 13, tear: .85, wave: wv(4, .5) });
    X((p) => world([p[0] + HD[0], p[1] + HD[1], p[2]]), () => {
      ribbon(M.back, r([[.1, 9.7, 1.1, -.8], [.1, 9.0, 1.3, -.8], [.05, 8.3, 1.55, -.8], [.0, 7.7, 1.7, -.8]]), { bulge: .5, fold: .10, seed: 14, tear: .8 }); ribbon(M.void, r([[.15, 9.7, 1.05, -.15], [.12, 9.1, 1.12, -.1], [.1, 8.5, 1.15, -.1], [.1, 8.0, .8, -.1]]), { bulge: .35, fold: .03, seed: 15, tear: .3 });
      ribbon(M.cloth, r([[-1.75, 9.15, .10, .1], [-1.45, 8.72, .36, .25], [-.85, 8.36, .36, .35], [-.1, 8.12, .28, .4], [.5, 8.0, .1, .4]]), { bulge: .3, fold: .08, folds: 2, seed: 16, tear: .6 }); ribbon(M.cape, r([[1.85, 8.75, .08, .1], [1.6, 8.40, .28, .25], [1.1, 8.14, .30, .4], [.45, 7.98, .20, .45], [-.1, 7.95, .06, .45]]), { bulge: .3, fold: .08, folds: 2, seed: 17, tear: .6 });
      [[-.50, 9.16], [.12, 8.98], [.70, 8.80]].forEach(([x, y], k) => poly(M.eye, [[0, -.38], [.13, -.12], [.15, .10], [.07, .30], [0, .36], [-.09, .26], [-.15, .06], [-.11, -.14]], [x, y, .9], { rz: -.10, th: .06, bev: .02, seed: q.eyes[k] })); }); });
  // ---- kapelusz: krzywe rondo z zadartym lewym czubkiem, wgnieciona główka, taśma
  const HC = [.28, 9.47, 0], hat = (p) => w0([...((a) => [a[0] + q.hat[0] + q.head[0], a[1] + q.hat[1] + q.head[1], p[2] + .25 + q.hat[3]])(rot([p[0] + HC[0], p[1] + HC[1], 0], HC, -.27 + q.hat[2]))]);
  const lobe = (x) => .55 * Math.max(0, -x - 1.35) ** 2 + .14 * Math.max(0, x - 1.5);
  X(hat, () => { surf(M.hat, (u, v) => { const a = u * TAU, R = Math.max(.02, v), cx = Math.cos(a), sz = Math.sin(a), n = 1 + v * (.022 * Math.sin(a * 5) + .016 * Math.sin(a * 11 + 1) + .012 * Math.sin(a * 23)), x = cx * 2.45 * R * n, z = sz * 1.25 * R; return [x, lobe(x) + .28 * z + (v > .93 ? .09 : 0) - .06 * v, z, a, R]; }, 110, 24, { seed: 1 });
    const pr = [[0, 1.0, 1], [.22, 1.0, 1], [.6, .95, 1], [.95, .92, 1], [1.2, .80, 1], [1.28, .5, .3], [1.12, .0, 0]]; surf(M.hat, (u, v) => { const a = u * TAU, f = Math.min(v * 6, 5.99999), j = Math.floor(f), t = f - j, y = lerp(pr[j][0], pr[j + 1][0], t), R = lerp(pr[j][1], pr[j + 1][1], t), cx = Math.cos(a), sz = Math.sin(a), n = 1 + .035 * Math.sin(a * 3 + 1) + .02 * Math.sin(a * 9 + y * 5); return [cx * 1.24 * R * n + .10 * y, y - .30 * sm(.6, 1.25, y) * Math.exp(-((cx - .25) ** 2) * 10) + .16 * sm(.5, 1.2, y) * Math.exp(-((cx + .35) ** 2) * 14) + .05 * Math.sin(a * 7) * sm(.6, 1.2, y), sz * .85 * R * n, a, y]; }, 80, 36, { seed: 3 });
    surf(M.dark, (u, v) => { const a = u * TAU; return [Math.cos(a) * 1.29 + .01, .10 + v * .30 + .02 * Math.sin(a * 4), Math.sin(a) * .92, a, v]; }, 60, 4, {}); });
  // ---- monety w powietrzu (miejsca z ilustracji) i strumień wypłaty
  X((p) => [p[0] + q.dx, p[1], p[2]], () => { [[-4.4, 8.2, .34, .5, .8], [-2.35, 9.9, .20, .1, .3], [3.1, 10.15, .24, 1.5, .85], [-6.2, 1.9, .36, .7, .7], [-5.9, 3.5, .20, -.9, .9], [5.6, 3.6, .22, 1.2, .9], [6.3, 2.0, .40, .9, .6], [5.4, 6.2, .24, .2, .5], [-5.9, 6.6, .26, 1.1, 1.0]].forEach(([x, y, r, a, t], k) => { const h = TAU * q.coins + k * 1.7; { const F = q.cfall * q.cfall, yy = y + .22 * (Math.cos(h) - Math.cos(k * 1.7)); coin([(x + .18 * (Math.sin(h) - Math.sin(k * 1.7))) * q.spread, lerp(yy, Math.max(.2, r * .5), Math.min(1, F * (1.6 - .06 * k))), k === 2 ? -1.6 : .5], r, .06, a + (Math.sin(h) - Math.sin(k * 1.7)) * .5, t + TAU * q.coins * (k % 2 ? 1 : -1), { seed: 10 + k }); } });
    for (let k = 0; k < 14; k++) { const l = q.pour * 1.7 - k * .05, on = q.pour >= 0 && l > 0, t = Math.min(1, l), x = .2 + (fr(k * .618) - .4) * 6.6 * t, y = Math.max(.16, 2.6 + 3.6 * t - 6.1 * t * t); coin(on ? [x, y, 1.6 + k * .02] : [90, 90, 0], .30 * Math.max(.01, 1 - Math.max(0, l - 1.25 - .02 * k) * 4), .055, k + t * 5, t < 1 ? k * .7 + t * 9 : 1.2, { seed: 30 + k }); } });
  return G;
}
