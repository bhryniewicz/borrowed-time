// Anioł NIMB v4 – figura z ilustracji autora (ilustracja_autora.png). Punkty ciała w px ilustracji: (893, 905) = środek na posadzce, 68 px = 1 jednostka = 32 px taśmy.
// build(taśma, klatka) składa figurę z POZY (ruch.js). Im niżej, tym starszą pozę czyta szata (lag).
import * as THREE from 'three';
import { make, M, at, lerp } from './parts.js';
import { pose, tape, TAPES, REST, POSE } from './ruch.js'; export { TAPES, REST, POSE, pose };
const TAU = 6.28319, U = 1 / 68, S = Math.sin, C = Math.cos, RD = Math.PI / 180;
const rnd = (n) => { const x = S(n * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
const mkbend = (name, t) => { const q = pose(name, t), LAG = tape(name)?.lag ?? 0, past = (d) => LAG ? pose(name, t - LAG * d) : q;
  return (x, y, solid = 0) => { const d = Math.max(0, 7 - y) / 7, up = Math.max(0, y - 7) / 5, g = past(d + .1 * up);
    let X = x - g.trail * d * d * 1.3 + g.lean * (up * .8 - d * .25) + g.dx, Y = y + g.lift;
    if (!solid) { X += g.amp * d * 1.6 * S(y * .9 + q.ph + x * .3) + q.burst * (.4 * S(y * 1.9 + 1 + x * .5) * (1 - .8 * Math.min(1, up)) + x * .09); const k = Math.max(0, q.dis - y / 12); Y += k * .6; X += k * (.7 * S(y * 1.3 + k * 5 + x * 1.7) - .5 * k); }
    if (q.fall) { const f = q.fall, cx = q.dx; X = cx + (X - cx) * (1 + .30 * f * Math.max(0, 1 - y / 11)); Y = Y * (1 - .60 * f) + .25 * f; }
    return [X, Y]; }; };
const raw = (px, py) => [(px - 893) * U, (905 - py) * U];
const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1]; return [c[0] + x * C(a) - y * S(a), c[1] + x * S(a) + y * C(a), ...p.slice(2)]; };
// Urwane części w śmierci: [środek, kąt, spłaszczenie] po tt klatkach. Lotka spada wolno, kołysząc się; koło i laska ciężko, z odbiciem; na końcu kładą się na posadzce.
const FL = -.35;
function drop(kind, c, a, tt, sd, R = .3, vx0 = null) { let [x, y] = c, rot = a, vx = vx0 ?? (rnd(sd) - .5) * .5, vy = kind === 'lotka' ? .05 : .16, sq = 1, hit = 0; const f = rnd(sd + 4) * 6, gy = kind === 'lotka' ? FL + rnd(sd + 9) * .7 : FL + R;
  const lie = Math.round(a / Math.PI) * Math.PI + (rnd(sd + 2) - .5) * .4;
  for (let t = 0; t < tt; t += .25) { if (kind === 'lotka') { if (y > gy) { vy = Math.max(-.86, vy - .055); x += (vx + .16 * C(t * .5 + f)) * .25; y += vy * .25 * (1 + .35 * S(t * 1.0 + f)); rot = a + .75 * S(t * .5 + f) - .75 * S(f) + (lie - a) * Math.min(1, t / 16); } else { y = gy; rot += (lie - rot) * .12; } }
    else { vy -= .05; y += vy * .25; x += vx * .25; if (kind !== 'laska') rot -= vx * .25 / R; if (y < gy) { y = gy; hit++; if (vy < -.12) vy *= -.36; else vy = 0; vx *= .90; } if (kind === 'laska') rot += (.13 - rot) * (hit ? .16 : .04); else if (hit > 6 && Math.abs(vx) < .22) { sq += (.30 - sq) * .07; y = Math.min(y, FL + R * (.35 + .65 * (sq - .3) / .7)); } } }
  return [[x, y], rot, sq]; }
export function build(name, i) {
  const q = pose(name, i), G = make(), { ribbon, bone, gear, poly, ball, feather, gem, zig } = G; G.tear = q.tear; G.q = q; G.env.floor = q.T >= 0 ? -.35 : null; const bend = mkbend(name, i);
  const geoAt = {};   // skrzydła z chwili urwania
  /** loose(rodzaj, teraz [środek, kąt], funkcja t → to samo w chwili t, t0, …): fn rysuje część na miejscu, a po t0 w locie */
  const loose = (kind, now, rel, t0, sd, fn, { R, vx, dz = 0 } = {}) => { const tt = q.T - t0; if (t0 === undefined || q.T < 0 || tt <= 0) return fn(); const [c0, a0] = rel(t0), [c, a, sq] = drop(kind, c0, a0, tt, sd, R, vx), m = new THREE.Matrix4(), T = (x, y, z) => new THREE.Matrix4().makeTranslation(x, y, z);
    m.multiply(T(c[0], c[1], dz * Math.min(1, tt / 5))).multiply(new THREE.Matrix4().makeScale(1, sq, 1)).multiply(new THREE.Matrix4().makeRotationZ(a - now[1])).multiply(T(-now[0][0], -now[0][1], 0)); G.within(m, fn); };
  const P = (px, py, z = 0) => [...bend(...raw(px, py)), z], PS = (px, py, z = 0) => [...bend(...raw(px, py), 1), z];
  const R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...P(x, y, z + dz), l, w]);
  const wv = (k, a = 1) => (u, v) => { const s = (S(u * 5.2 - q.ph + k) + q.live * .4 * S(u * 9 - q.ph * 2 + k * 2.3)) * q.amp * a * u * u * 2.2, b = q.burst * u * (.55 * S(k * 2.4 + 1) + .35 * v); return [s + b, s * .3 + q.burst * u * .25 * S(k * 4.1), .06 * S(u * 7 + k - q.ph)]; };
  const link = (a, b, z, r = .13, w = .045, m = M.steel, flat = 0) => { const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy) || 1, tx = dx / l, ty = dy / l, k = flat ? .22 : 1; bone(m, Array.from({ length: 13 }, (_, j) => { const h = j / 12 * TAU, y = -C(h) * (l / 2 + w * 1.4), x = S(h) * r * k; return [(a[0] + b[0]) / 2 + tx * y - ty * x, (a[1] + b[1]) / 2 + ty * y + tx * x, z + (flat ? .06 : 0), w]; }), { nu: 40, nv: 8 }); };
  /** łańcuch: n ogniw z punktu p, każde dalsze bardziej spóźnione; na końcu kolec */
  const chain = (p, n, z, a, a2, step = .34) => { let c = p, A = 0; for (let k = 0; k < n; k++) { A = -Math.PI / 2 + lerp(a, a2, Math.min(1, k / 3)); const e = [c[0] + C(A) * step, c[1] + S(A) * step]; link(c, e, z, .15, .055, k % 2 ? M.steel : M.silver, k % 2); c = e; }
    poly(M.steel, [[0, .02], [.10, -.10], [.07, -.40], [0, -.86], [-.07, -.40], [-.10, -.10]], [c[0], c[1], z], { rz: A + Math.PI / 2, th: .06, bev: .02 }); };

  // ===== SKRZYDŁA: s = -1 lewe (bliższe), 1 prawe. Bark → łokieć → nadgarstek → dłoń; lotki wachlarzem od przedniej krawędzi do dołu, na nich dwa rzędy pokryw, rama, zębatki
  const LEN = [[4.9, .24], [6.1, .28], [6.5, .31], [6.3, .33], [5.6, .34], [5.2, .34], [4.75, .34], [4.4, .34]], SEC = [3.9, 3.75, 3.55, 3.4, 3.2, 3.0, 2.75, 2.5, 2.2], mix = (a, b, t) => [lerp(a[0], b[0], t), lerp(a[1], b[1], t)], fz = (e) => -2.9 + .55 * e;
  const wingGeo = (s, K0, q, bend) => { const K = K0 * q.reach, brk = s < 0 ? q.brkL : q.brkR, as = q.asym * s, dir = (a) => [s * C(a * RD), S(a * RD)], go = (p, a, l) => { const d = dir(a); return [p[0] + d[0] * l, p[1] + d[1] * l]; };
    const A1 = q.a1 + as - brk * 25, A2 = q.a2 + as * 1.2 - brk * 75, A3 = q.a3 + as * 1.3 - brk * 95, sh = bend(...raw(893 + s * 88, 312), 1), E = go(sh, A1, 1.75 * K), W = go(E, A2, 2.25 * K), T = go(W, A3 + 8, .95 * K), end = A3 - q.fan, spots = {};
    // oś lotki: łuk wypukły ku górze; bow – ugięcie od powietrza
    const axis = (p, a, l, z, crv = 26) => { let c = p, o = [[...c, z]]; const n = 6, b = crv - q.bow; for (let k = 0; k < n; k++) { c = go(c, a + b * (.55 - (k + .5) / n), l / n); o.push([...c, z]); } return o; };
    LEN.forEach(([l], k) => { const e = k / 7, p = e < .45 ? mix(T, W, e / .45) : mix(W, E, (e - .45) * .35), a = lerp(A3 + 4, end + 34, e ** .92); spots[k] = { ax: axis(p, a, l * K, fz(e * .5), 30 - 8 * e), a }; });
    SEC.forEach((l, k) => { const e = (k + 1) / 9, p = e < .6 ? mix(W, E, .1 + e * 1.45) : mix(E, sh, (e - .6) * 2), a = lerp(end + 28, Math.max(-104, end - 14), e); spots['s' + k] = { ax: axis(p, a, l * K * (.93 + .14 * rnd(k + 3)), fz(.5 + .5 * e), 14), a }; });
    return { K, A3, sh, E, W, T, end, axis, spots }; };
  // chwile urwania w śmierci (klatki): lotki, koła
  const OFF = { '-1': { 1: 3, 4: 4.5, 2: 6, s2: 5, 6: 7.5, s5: 9, 3: 11, s7: 12, W: 12.6, on4: 5.2, on3: 7, small: 4.2 }, 1: { 0: 6, 3: 8.5, s3: 9.5, 5: 10.5, 2: 12, s6: 12.5, 7: 12.8, W: 13.2, on4: 9, on3: 11, small: 10 } };
  const wing = (s, K0) => { const id = s < 0 ? 0 : 200, { K, A3, sh, E, W, T, end, axis, spots } = wingGeo(s, K0, q, bend), off = OFF[s], then = (t) => geoAt[s + ':' + t] ??= wingGeo(s, K0, pose(name, t), mkbend(name, t));
    const ang = (ax) => Math.atan2(ax[4][1] - ax[1][1], ax[4][0] - ax[1][0]), lot = (k, fn) => loose('lotka', [spots[k].ax[3], ang(spots[k].ax)], (t) => { const x = then(t).spots[k].ax; return [x[3], ang(x)]; }, off[k], id + 7 + (k[0] === 's' ? 50 + +k[1] : +k) * 3, fn, { dz: rnd(id + (k[0] === 's' ? 9 + +k[1] : +k)) > .45 ? 4 : 0 });
    // lotki pierwszego rzędu
    const lone = (k) => q.T >= 0 && q.T > (off[k] ?? 99);
    LEN.forEach(([l, w], k) => lot(String(k), () => feather(M.feather, spots[k].ax, w * K * (lone(k) ? 1.3 : 1), { open: lone(k) ? 1 : q.open, side: -s, seed: id + k * 1.7, n: 4.6, notch: .42, tip: .13 })));
    // lotki drugiego rzędu i przybarkowe: zwisają z ramienia
    SEC.forEach((l, k) => lot('s' + k, () => feather(M.feather, spots['s' + k].ax, .33 * K * (lone('s' + k) ? 1.25 : 1), { open: lone('s' + k) ? 1 : lerp(q.open, 1, .4), side: -s, seed: id + 20 + k * 1.3, n: 3.4, notch: .36, tip: .18 })));
    // pokrywy: dwa rzędy krótkich płytek
    for (const [n, l0, l1, z, w, sd] of [[13, 2.5, 1.75, -2.2, .27, 40], [12, 1.45, 1.1, -2.0, .24, 70]]) for (let k = 0; k < n; k++) { const e = k / (n - 1), p = e < .25 ? mix(T, W, e * 4) : e < .7 ? mix(W, E, (e - .25) / .45) : mix(E, sh, (e - .7) / .3), a = lerp(A3 - 2, Math.max(-100, end - 8), e ** .95), l = lerp(l0, l1, e) * K * (.9 + .2 * rnd(k * 3 + sd));
      feather(M.covert, axis(p, a, l, z + .012 * (k % 2 ? 1 : 0) + .02 * e, 16), w * K, { open: lerp(q.open, 1, .5), side: -s, seed: id + sd + k, n: 2, notch: .16, tip: .3, ridge: .07 }); }
    // rama: rury ramienia, przedramienia i dłoni, segmentowane blachy przedniej krawędzi
    const b = (m, r, z, ...p) => bone(m, p.map((x) => [...x, z, r])), nrm = (p, o, d) => { const l = Math.hypot(o[0] - p[0], o[1] - p[1]) || 1; return [-(o[1] - p[1]) / l * d * -s, (o[0] - p[0]) / l * d * -s]; };
    b(M.steel, .17 * K, -1.75, sh, mix(sh, E, .5), E); b(M.steel, .15 * K, -1.75, E, mix(E, W, .5), W); b(M.steel, .11 * K, -1.75, W, mix(W, T, .5), T);
    for (const [p, o, n, w] of [[sh, E, 3, .20], [E, W, 4, .22], [W, T, 2, .17]]) { const v = nrm(p, o, -.10 * K), an = Math.atan2(o[1] - p[1], o[0] - p[0]), len = Math.hypot(o[0] - p[0], o[1] - p[1]) / n; for (let k = 0; k < n; k++) { const c = mix(p, o, (k + .5) / n); poly(k % 2 ? M.dark : M.bronze, [[-len * .46, -w * K], [len * .40, -w * K * .85], [len * .46, w * K * .6], [-len * .40, w * K]], [c[0] - v[0], c[1] - v[1], -1.6 + .02 * k], { rz: an, th: .08, bev: .035 }); } }
    // zębatki: nadgarstek (duża), łokieć, bark, w lotkach
    // obroty w podziałkach na pętlę, najwyżej 1/6 zęba na klatkę; po pętli koło wygląda tak samo (zęby i ramiona mają wspólny okres)
    const r = q.gears * TAU, on = (k, u, sp = spots) => at(sp[k].ax, u), cog = (key, f, z, rad, sp, o) => { const p = f({ E, W, sh, spots }); loose('koło', [p, 0], (t) => [f(then(t)), 0], off[key], id + rad * 40, () => { gear(o.m || M.bronze, [p[0], p[1], z], rad * K, { teeth: 10, spokes: 4, rim: .66, tooth: .2, th: .10, bev: .035, rz: r * sp + (o.a || 0), ...o }); ball(M.silver, [p[0], p[1], z + .17], [.14 * rad * K + .03, .14 * rad * K + .03, .08]); }, { R: rad * K, vx: s * (.08 + .18 * rnd(id + rad * 9)), dz: 4.4 }); };
    cog('W', (g) => g.W, -1.45, .92, s / 5, { teeth: 15, tooth: .15, rim: .72, hub: .26, spokes: 5, sw: .10 }); gear(M.dark, [W[0] + .22 * s * -1, W[1] + .24, -1.95], 1.0 * K, { teeth: 14, spokes: 0, rim: .6, tooth: .16, rz: -r * s * 3 / 14 + .2, th: .08 });
    cog('E', (g) => g.E, -1.35, .56, -s * .4, { teeth: 10, spokes: 0, rim: .55, tooth: .22 }); cog('sh', (g) => mix(g.sh, g.E, .2), -1.5, .56, s / 3, { teeth: 9, spokes: 3, rim: .6, a: .3 });
    cog('on4', (g) => on(4, .97, g.spots), -1.9, .64, s / 3, { teeth: 9, spokes: 3, rim: .6, tooth: .24, m: M.steel }); cog('on3', (g) => on(3, .44, g.spots), -1.92, .50, -s / 3, { teeth: 9, spokes: 3, rim: .6, tooth: .24, m: M.steel, a: .4 }); cog('small', (g) => { const p = on(3, .60, g.spots); return [p[0], p[1] - .1]; }, -1.96, .40, s / 2, { teeth: 8, spokes: 2, rim: .58, tooth: .26, m: M.dark });
    // łańcuchy: z krawędzi pokryw i z końca lotki
    const c1 = s < 0 ? on('s2', .74) : on(4, 1.0); chain(s < 0 ? c1.slice(0, 2) : [c1[0], c1[1] - .55 * K], s < 0 ? 5 : 3, -1.7, s < 0 ? q.chL : q.chR, s < 0 ? q.chL2 : q.chR2, .33 * K);
  };
  wing(-1, 1.06); wing(1, .98);

  // ===== AUREOLA: zębatka o długich zębach za głową
  const HC0 = PS(893, 226), HC = [HC0[0], HC0[1] + q.bob, HC0[2]], TH = turn(HC, q.head), hd = (px, py, z) => { const p = P(893, 226, z); return TH([p[0] + (px - 893) * 1.30 * U, p[1] + q.bob + (226 - py) * 1.30 * U, z]); }, HR = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...hd(x, y, z + dz), l * 1.3, w * 1.3]);
  { const c = hd(884, 188, -1.2), rel = (t) => { const p = mkbend(name, t)(...raw(884, 175), 1); return [p, 0]; };
    loose('koło', [c, 0], rel, 8.5, 5, () => { gear(M.bronze, c, 2.02, { teeth: 12, spokes: 6, tooth: .20, duty: .30, rim: .72, hub: .2, sw: .045, rz: q.halo, th: .16, bev: .05 }); gear(M.silver, [c[0], c[1], c[2] + .17], 2.02 * .765, { teeth: 0, spokes: 0, rim: .97, tooth: 0, th: .04, bev: .02, rz: q.halo }); }, { R: 2.02, vx: -.40, dz: 5 }); }

  G.pts = { chest: PS(918, 345), head: hd(908, 228, 0) };   // miejsca dla efektów (punkty.mjs)
  // ===== SZATA
  // wnętrze i tył
  ribbon(M.void, R(-.9, [893, 330, 1.0], [890, 470, .95], [890, 610, 1.3], [880, 740, 1.7], [860, 850, 1.5]), { bulge: .1, fold: .05, folds: 4, seed: 3, tear: .8, wave: wv(0, .6) });
  // tylne strugi, odpływają w lewo
  [[[820, 330], [735, 450], [640, 540], [520, 610], .70, 11], [[830, 420], [750, 560], [650, 640], [470, 640], .70, 12], [[840, 500], [770, 660], [640, 755], [440, 815], .84, 13], [[860, 560], [800, 730], [690, 830], [520, 860], .84, 14], [[950, 480], [1020, 640], [1100, 760], [1225, 850], .76, 15], [[960, 420], [1040, 520], [1080, 640], [1085, 760], .5, 16]].forEach(([a, b, c, d, w, s], k) =>
    ribbon(k % 2 ? M.back : M.cloth, R(-.75 + k * .03, [...a, w * .7], [...b, w * 1.05], [...c, w * .8], [...d, w * .22]), { bulge: .2, fold: .13, folds: 3, seed: s, tear: 1.05, wave: wv(k, 1.2) }));
  // spódnica: ciemny środek, rozchylone poły
  ribbon(M.back, R(-.35, [900, 440, .55], [895, 580, .95], [885, 720, 1.25], [870, 870, 1.0]), { bulge: .25, fold: .20, folds: 5, seed: 10, tear: 1.0, wave: wv(3) });
  ribbon(M.cloth, R(-.15, [865, 430, .45], [835, 570, .72], [780, 710, .86], [700, 850, .40]), { bulge: .34, fold: .17, folds: 3.5, seed: 8, tear: 1.02, wave: wv(1) });
  ribbon(M.cloth, R(-.15, [930, 430, .42], [955, 570, .64], [995, 710, .74], [1040, 860, .34]), { bulge: .32, fold: .15, folds: 3.5, seed: 9, tear: 1.02, wave: wv(4) });
  // jasne poły na wierzchu, spływające strzępami
  [[[850, 420], [800, 540], [715, 640], [560, 690], .34, 21, -.2], [[858, 480], [815, 620], [735, 740], [610, 800], .32, 22, 0], [[945, 440], [1000, 570], [1060, 690], [1150, 810], .34, 23, 0], [[935, 520], [965, 660], [1010, 780], [1080, 880], .26, 24, .02], [[880, 520], [860, 660], [810, 780], [745, 890], .25, 25, .02]].forEach(([a, b, c, d, w, s, z], k) =>
    ribbon(k === 2 || k === 0 ? M.cape : k === 1 ? M.mist : M.cloth, R(.22 + z + k * .02, [...a, w * .5], [...b, w * 1.1], [...c, w], [...d, w * .15]), { bulge: .12, fold: .10, folds: 2.2, seed: s, tear: 1.25, wave: wv(k, 1.1), nv: 26 }));
  // ciemne pasma między nimi
  [[[885, 470], [880, 620], [850, 760], [790, 890], .22], [[905, 470], [915, 620], [925, 760], [930, 895], .26], [[920, 480], [945, 620], [975, 760], [1000, 880], .20], [[865, 470], [840, 600], [785, 720], [680, 800], .20]].forEach(([a, b, c, d, w], k) => ribbon(k % 2 ? M.back : M.cloth, R(.34 + k * .02, [...a, w * .5], [...b, w * 1.1], [...c, w * 1.2], [...d, w * .2]), { bulge: .08, fold: .08, folds: 2, seed: 100 + k, tear: 1.2, wave: wv(k + 2, 1), nv: 24 }));
  // smugi mgły odrywające się od dołu
  [[780, 540, -2.38, 5.0, -.6, .34], [760, 600, -2.5, 5.2, .8, .36], [790, 650, -2.25, 4.9, -1.0, .38], [830, 660, -1.98, 4.7, .7, .36], [890, 680, -1.62, 4.2, -.7, .36], [960, 660, -1.15, 4.7, .7, .36], [1000, 600, -.92, 5.0, -.6, .34], [780, 470, -2.80, 4.4, .8, .30]].forEach(([x, y, a, len, c, w], k) => { let p = P(x, y), A = a; len *= 1 + q.live * .14 * S(q.ph + k * 2.1); const N = 7, Q = []; for (let i = 0; i <= N; i++) { const e = i / N, W = w * (.25 + .75 * Math.min(1, e * 4)) * (1 - e) ** .7 * (1 + .22 * S(e * 9 + k)); Q.push([p[0], p[1], -.95 + .02 * k, W * 1.1, W * .75]); A += c / N * (.4 + 1.3 * e) + S(e * 7 - q.ph + k) * (.07 + .1 * q.live * e); p = [p[0] + C(A) * len / N, p[1] + S(A) * len / N]; }
    ribbon(k % 3 === 2 ? M.cape : k % 3 ? M.cloth : M.cape, Q, { bulge: .08, fold: .03, folds: 1, seed: 44 + k, tear: .75, wave: wv(k, 1), nu: 80, nv: 16 }); });

  // ===== TUŁÓW: ciemna pierś, pod kryształem mechanizm pasa
  ribbon(M.back, R(.10, [893, 290, .85], [900, 350, .95], [903, 420, .66], [905, 490, .50], [905, 540, .3]), { bulge: .45, fold: .08, folds: 3, seed: 30, tear: .15 });
  [[[850, 300], [868, 370], [885, 430], [893, 480], .20], [[965, 310], [955, 370], [935, 430], [922, 480], .18]].forEach(([a, b, c, d, w], k) => ribbon(M.cloth, R(.50, [...a, w], [...b, w * 1.2], [...c, w], [...d, w * .3]), { bulge: .12, fold: .05, folds: 1.5, seed: 31 + k, tear: .3, nv: 18 }));
  { const c = (x, y, z) => PS(x, y, z); gear(M.bronze, c(908, 452, .72), .40, { teeth: 9, spokes: 3, rim: .58, tooth: .22, th: .08, rz: -q.gears * TAU / 3 }); ball(M.silver, c(908, 452, .88), [.09, .09, .07]);
    [[911, 402, .26], [909, 424, .22], [907, 482, .20], [906, 503, .16], [905, 522, .12]].forEach(([x, y, w], k) => poly(k % 2 ? M.dark : M.bronze, [[-w, .11], [w, .11], [w * .72, -.12], [0, -.17], [-w * .72, -.12]], c(x, y, .62 + .01 * k), { th: .08, bev: .035 })); }
  // KRYSZTAŁ
  { const c = PS(918, 345, .85), k = 1 + .10 * (q.pulse - 1) * 2; gear(M.dark, [c[0], c[1], .68], .66, { teeth: 8, spokes: 0, rim: .6, tooth: .2, th: .06, rz: .39 });
    gem(M.deep, c, [.86 * k, .52 * k, .94 * k, .52 * k], { k: .42, d: .16 }); gem(M.glow, [c[0], c[1], c[2] + .10], [.66 * k, .36 * k, .70 * k, .36 * k], { k: .36, d: .2 }); gem(M.core, [c[0], c[1], c[2] + .26], [.36 * k, .17 * k, .38 * k, .17 * k], { k: .34, d: .1 }); }

  // ===== RAMIĘ Z LASKĄ
  const SR = P(975, 325), TR = turn(SR, q.arm), r_ = (z, ...r) => R(z, ...r).map(TR), H = TR(PS(1092, 566, .55)), TA = -24.5 * RD + q.arm + q.staff, ux = C(TA), uy = S(TA), al = (d, o = 0, z = .5) => [H[0] + ux * d - uy * o, H[1] + uy * d + ux * o, z];
  const rod = (m, r, z, ...d) => bone(m, d.map(([x, k = 1]) => [...al(x, 0, z), r * k]));
  const staffAt = (t) => { const z = pose(name, t), b = mkbend(name, t), h = turn(b(...raw(975, 325)), z.arm)(b(...raw(1092, 566), 1)); return [h, -24.5 * RD + z.arm + z.staff]; };
  loose('laska', [H, TA], staffAt, 9.5, 3, () => {
  rod(M.steel, .115, .5, [-2.0, .9], [-1, 1], [0, 1], [1, 1], [2.0, 1.05], [2.7, 1.1]); [-1.9, -.75, .85, 1.15].forEach((d) => rod(M.bronze, .175, .5, [d - .08], [d + .08]));
  { const GC = al(3.55, 0, .62); gear(M.bronze, GC, 1.10, { teeth: 12, spokes: 6, rim: .74, hub: .36, tooth: .13, duty: .45, sw: .07, th: .14, bev: .045, rz: TA - q.gears * TAU / 3 }); gear(M.dark, [GC[0], GC[1], .84], .44, { teeth: 0, spokes: 0, rim: .55, tooth: 0, th: .08, bev: .03 });
    ball(M.deep, [GC[0], GC[1], .86], [.27, .27, .05]); gem(M.glow, [GC[0], GC[1], .93], [.24, .24, .24, .24], { k: .55, d: .08 }); gem(M.core, [GC[0], GC[1], .99], [.14, .14, .14, .14], { k: .6, d: .06 });
    poly(M.steel, [[-.30, .16], [.0, .24], [.9, .16], [1.0, .24], [1.12, .14], [1.95, .0], [1.12, -.14], [1.0, -.24], [.9, -.16], [0, -.24], [-.30, -.16]], al(4.12, 0, .52), { rz: TA, th: .12, bev: .04 });          // grot
    poly(M.steel, [[-.55, .15], [-.3, .30], [.3, .22], [.55, .32], [.55, -.32], [.3, -.22], [-.3, -.30], [-.55, -.15]], al(2.35, 0, .62), { rz: TA, th: .10, bev: .04 });                                       // obsada
    gear(M.bronze, al(2.0, .36, .56), .34, { teeth: 8, spokes: 0, rim: .45, tooth: .26, th: .08, rz: q.gears * TAU / 2 }); gear(M.dark, al(2.1, -.38, .56), .30, { teeth: 7, spokes: 0, rim: .4, tooth: .28, th: .08, rz: -q.gears * TAU * 4 / 7 });
    [[1.6, .5], [2.2, .56]].forEach(([d, l], k) => { const p = al(d, -.42 * (k ? 1 : .35), .6), A = -Math.PI / 2 + q.chS, e = [p[0] + C(A) * l * .5, p[1] + S(A) * l * .5]; link(p, e, .62, .10, .045); poly(M.steel, [[0, .05], [.13, -.12], [0, -.46], [-.13, -.12]], [e[0], e[1], .6], { rz: A + Math.PI / 2, th: .05, bev: .02 }); });
    // PIORUN: pień z zębatki i odnogi; bseed – kształt, bolt – długość (0 = nie ma)
    const B = q.bolt, on = B > .03, ray = (a, len, n, sd, w) => { let p = [GC[0] + C(a) * 1.05, GC[1] + S(a) * 1.05], A = a; const o = [p]; for (let k = 1; k < n; k++) { A = a + (rnd(sd * 13 + k * 3.1 + q.bseed * 7.7) - .5) * 2.1; const l = len * B / (n - 1); p = [p[0] + C(A) * l, p[1] + S(A) * l]; o.push(p); } const O = on ? o : o.map(() => [90, 90]); zig(M.glow, O, 1.05, w * 1.9); zig(M.core, O, 1.1, w * .85); return o; };
    const t1 = ray(-.12, 3.6, 11, 1, .055), t2 = ray(1.70, 2.6, 9, 2, .05); ray(2.5, 1.0, 5, 3, .035); ray(-1.1, .9, 5, 4, .035);
    const fork = (from, a, len, sd) => { let p = from; const o = [p]; for (let k = 1; k < 5; k++) { const A = a + (rnd(sd * 17 + k * 2.7 + q.bseed * 5.1) - .5) * 1.8; p = [p[0] + C(A) * len * B / 4, p[1] + S(A) * len * B / 4]; o.push(p); } const O = on ? o : o.map(() => [90, 90]); zig(M.glow, O, 1.04, .07); }; fork(t1[6], .8, 1.3, 5); fork(t2[5], 2.6, .9, 6);
    G.pts.staff = GC; G.pts.strike = [GC[0] + 2.6, FL + .35];
    // UDERZENIE: piorun z laski w posadzkę i iskry z miejsca trafienia
    const K = q.strike, hot = K > .05, tx = GC[0] + 2.6, hid = (o) => hot ? o : o.map(() => [90, 90]), jag = (a, b, n, amp, sd) => Array.from({ length: n }, (_, k) => { const e = k / (n - 1), w = amp * Math.sqrt(Math.abs(S(e * 3.1416))); return [lerp(a[0], b[0], e) + (rnd(sd * 11 + k * 3.7 + q.sseed * 5.3) - .5) * w, lerp(a[1], b[1], e) + (rnd(sd * 7 + k * 2.9 + q.sseed * 3.1) - .5) * w]; });
    [[0, .13, 1.5], [1.1, .075, 1.9], [-1.2, .055, 1.7]].forEach(([d, w, am], k) => { const o = hid(jag([GC[0] + .7, GC[1] - .6], [tx + d, FL + .35], 10, am, k + 1)); zig(M.glow, o, 1.2 + k * .01, w * 1.9 * K); zig(M.core, o, 1.3, w * .9 * K); });
    for (let k = 0; k < 7; k++) { const a = .25 + k * .44, l = (1.1 + 1.6 * rnd(k + q.sseed * 1.9)) * (1.3 - .3 * K), o = hid(jag([tx + C(a) * .3, FL + .4], [tx + C(a) * l * 1.6, FL + .4 + S(a) * l * .8], 5, .5, 20 + k)); zig(M.glow, o, 1.22, .085 * K); } }
  }, { R: .75, vx: .10, dz: 2 });
  // rękaw i dłoń
  ribbon(M.back, r_(.18, [972, 335, .30], [1020, 430, .46], [1052, 520, .50], [1040, 640, .32], [1015, 740, .06]), { bulge: .2, fold: .10, folds: 2.5, seed: 33, tear: 1.0, wave: wv(5, .7) });
  ribbon(M.cape, r_(.34, [958, 318, .38], [1005, 390, .46], [1046, 460, .42], [1074, 516, .36], [1084, 540, .32]), { bulge: .34, fold: .10, folds: 2.5, seed: 7, tear: .25 });
  ribbon(M.cape, r_(.62, [1050, 545, .06], [1068, 548, .10], [1090, 540, .11], [1108, 524, .05]), { bulge: .1, fold: .02, folds: 1, seed: 34, tear: .3, nv: 10, nu: 40 });
  bone(M.skin, [[1082, 535, .17], [1088, 552, .18], [1092, 568, .17]].map(([x, y, w]) => [...TR(PS(x, y, .60)), w]));
  for (let k = 0; k < 4; k++) { const d = -.27 + k * .18; bone(M.skin, [[...al(d, .20, .62), .085], [...al(d + .02, .07, .88), .095], [...al(d + .01, -.11, .86), .085], [...al(d - .02, -.20, .62), .07]], { nu: 20, seed: k }); }

  // ===== NARZUTKA: jasny szal na barkach, układa się po obu stronach
  ribbon(M.cape, R(.55, [878, 268, .22], [820, 296, .50], [775, 360, .62], [742, 440, .56], [700, 530, .30], [650, 590, .06]), { bulge: .42, fold: .13, folds: 3, seed: 15, tear: .8, wave: wv(2, .7) });
  ribbon(M.cape, R(.62, [918, 268, .22], [968, 300, .40], [1000, 356, .38], [1022, 430, .28], [1040, 500, .07]), { bulge: .36, fold: .11, folds: 2.5, seed: 16, tear: .8, wave: wv(3, .5) });
  [[[850, 285], [800, 340], [770, 430], [715, 520], .16], [[868, 290], [835, 350], [815, 430], [780, 520], .15], [[950, 296], [975, 350], [990, 420], [998, 490], .12]].forEach(([a, b, c, d, w], k) => ribbon(k === 1 ? M.cape : M.mist, R(.98 - k * .04, [...a, w * .4], [...b, w], [...c, w * 1.1], [...d, w * .15]), { bulge: .10, fold: .04, folds: 1, seed: 50 + k, tear: 1.1, wave: wv(k, .5), nv: 14 }));
  // golf szala pod brodą
  [[[815, 292], [855, 285], [898, 300], [940, 288], [972, 300], .20], [[835, 272], [866, 278], [900, 290], [930, 276], [950, 272], .17]].forEach(([a, b, c, d, e, w], k) => ribbon(k ? M.cape : M.cape, R(.95 + k * .1, [...a, w * .4], [...b, w], [...c, w * 1.15], [...d, w], [...e, w * .4]), { bulge: .14, fold: .05, folds: 1.5, seed: 60 + k, tear: .3, nv: 18 }));

  // ===== GŁOWA: kaptur, pusta czerń z zarysem twarzy, dwoje oczu
  ribbon(M.cape, HR(.55, [890, 168, .08, .08], [888, 176, .30, .30], [885, 196, .48, .46], [882, 222, .57, .52], [878, 250, .66, .56], [880, 276, .62, .52]), { bulge: .5, fold: .05, folds: 2, seed: 17, tear: .05 });
  [[[868, 262], [862, 225], [872, 192], [893, 172], .07, M.cloth], [[853, 272], [850, 236], [860, 204], [878, 180], .05, M.mist], [[925, 268], [932, 240], [928, 208], [908, 180], .05, M.cloth]].forEach(([a, b, c, d, w, m], k) => ribbon(m, HR(1.04, [...a, w * .4], [...b, w], [...c, w], [...d, w * .3]), { bulge: .08, fold: .02, folds: 1, seed: 90 + k, tear: .25, nv: 10 }));
  const hole = HR(1.12, [905, 184, .05], [905, 192, .22], [905, 210, .33], [904, 232, .35], [902, 254, .28], [901, 272, .08]); ribbon(M.void, hole, { bulge: .03, fold: 0, seed: 18, tear: 0 });
  { const f = (x, y, z) => hd(x, y, z); ball(M.face, f(908, 228, 1.0), [.30, .52, .28]); bone(M.face, [[...f(912, 210, 1.26), .05], [...f(915, 226, 1.36), .07], [...f(914, 236, 1.36), .075]], { nu: 16 }); bone(M.void, [[...f(903, 247, 1.30), .025], [...f(912, 246, 1.33), .035], [...f(920, 248, 1.28), .02]], { nu: 16 });
    [[897, 217, -.32, .155], [922, 219, .30, .125]].forEach(([x, y, r, w]) => { const c = f(x, y, 1.42), e = r + q.head, k = .8 + .2 * q.pulse, L = (d, h) => [c[0] + C(e) * d - S(e) * h, c[1] + S(e) * d + C(e) * h, c[2]]; const ey = (m, z, s) => bone(m, [[...L(-w * s, 0).slice(0, 2), z, .025 * s], [...L(0, .0).slice(0, 2), z, .085 * s * k], [...L(w * s, 0).slice(0, 2), z, .025 * s]], { nu: 16, tear: 0 }); ey(M.glow, 1.42, 1.1); ey(M.core, 1.52, .5); }); }
  const rim = (s, m, r, off, z = 1.16) => bone(m, Array.from({ length: 13 }, (_, k) => { const u = k / 12, c = at(hole, u), c2 = at(hole, Math.min(1, u + .02)), c1 = at(hole, Math.max(0, u - .02)), l = Math.hypot(c2[0] - c1[0], c2[1] - c1[1]), w = (s < 0 ? c[3] : c[4]) + off; return [c[0] - (c2[1] - c1[1]) / l * w * s, c[1] + (c2[0] - c1[0]) / l * w * s, z, r * (.7 + .5 * S(u * 3.14))]; }), { seed: 19, tear: -1 });
  rim(-1, M.cape, .085, .02); rim(1, M.cape, .085, .02); rim(-1, M.mist, .07, .16, 1.05);
  return G;
}
