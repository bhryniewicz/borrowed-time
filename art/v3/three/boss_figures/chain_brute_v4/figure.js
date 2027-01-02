// Naczelnik pieczęci v4 – rogaty olbrzym w łańcuchach i pętlach kabli z ilustracji autora (boss_splash_chain_brute). build(taśma, klatka) składa figurę z POZY (ruch.js).
// Patrzy w prawo. Ręka z kulą (B) jest bliżej widza, ręka z kablami (C) dalej; obie i nogi liczone z punktu docelowego (dwie kości).
import * as THREE from 'three'; import { make, M, V, rnd } from './parts.js';
import { pose, TAPES, REST } from './ruch.js'; export { pose, TAPES, REST };
const mv = (x, y, z = 0) => new THREE.Matrix4().makeTranslation(x, y, z), rz = (c, a) => mv(c.x, c.y, c.z).multiply(new THREE.Matrix4().makeRotationZ(a)).multiply(mv(-c.x, -c.y, -c.z));
export const R_BALL = 1.42;
/** staw między A i B; zgięcie w lewo od kierunku A → B (s = -1: w prawo) */
const ik = (A, B, l1, l2, s = 1) => { const d = B.clone().sub(A), L = Math.min(d.length(), (l1 + l2) * .995), w = d.clone().normalize(), x = (l1 * l1 - l2 * l2 + L * L) / (2 * L), h = Math.sqrt(Math.max(.02, l1 * l1 - x * x)), n = V(-w.y, w.x, 0).normalize().multiplyScalar(s); return A.clone().addScaledVector(w, x).addScaledVector(n, h); };
const P4 = (v, r) => [...v.toArray(), r], mix = (a, b, t) => a.clone().lerp(b, t);
export function build(name, i) {
  const q = pose(name, i), G = make(), { group, where, ell, tube, torus, lathe, strip, chain, basis } = G; G.q = q;
  const HIP = V(q.hip[0], q.hip[1], 0), T = mv(HIP.x, HIP.y).multiply(new THREE.Matrix4().makeRotationZ(-q.lean)), on = (x, y, z = 0) => V(x, y - 4.2, z).applyMatrix4(T);     // punkt tułowia (wysokości jak w spoczynku) → świat
  const torso = (fn) => group(T.clone().multiply(mv(0, -4.2)), fn), sw = q.sway, cs = q.coat;
  // ---------- nogi: grube słupy pod połami
  const leg = (hx, f, z, s) => { const H = V(HIP.x + hx, HIP.y - .1, z), A = V(f[0], f[1] + .55, z + .15), K = ik(H, A, 2.0, 2.0, 1); tube(M.hide, [P4(H, 1.02), P4(mix(H, K, .5), 1.04), P4(K, .84), P4(mix(K, A, .5), .88), P4(A, .68)], { nv: 28 });
    ell(M.plate, K.clone().add(V(.18, .05, .55)), [.62, .66, .42]); torus(M.chain, mix(K, A, .72), A.clone().sub(K), .80, .13);
    ell(M.hide, V(f[0] + .22, f[1] + .34, z + .3), [1.02, .42, .74]); for (const [dx, dz] of [[.98, -.1], [.78, .5], [.35, .82]]) tube(M.claw, [[f[0] + dx - .1, f[1] + .34, z + .3 + dz, .22], [f[0] + dx + .28, f[1] + .22, z + .34 + dz, .15], [f[0] + dx + .55, f[1] + .1, z + .36 + dz, .03]]); };
  // ---------- poły płaszcza: od pasa w dół i na boki, szpice w dole
  const coat = (L, z, mat, sd) => L.forEach(([x0, x1, y1, w, lag], j) => { const a = on(x0, 4.9, z), e = V(HIP.x + x1 + cs * lag, y1 + Math.abs(cs) * .12 + q.flare * .5 * Math.abs(x1) * .3, z), m = V(a.x * .45 + e.x * .55 + cs * lag * .1, a.y * .5 + e.y * .5 + .25, z + .15); e.y = Math.max(.10, e.y); strip(mat, [[...a.toArray(), w * .62], [...m.toArray(), w], [...mix(m, e, .6).toArray(), w * .72], [...e.toArray(), .03]], { seed: sd + j * 1.7, folds: 1.6, fold: .14 }); });
  coat([[-.9, -4.3, 1.5, .85, 1.2], [-.7, -3.1, .7, .95, 1.1], [.9, 3.5, 1.2, .85, .9], [.6, 2.6, .5, .95, 1]], -1.5, M.rag, 1);
  coat([[-.2, -1.7, .35, .95, .9], [.3, 1.4, .3, .95, .9]], -1.2, M.rag, 7);
  leg(.85, q.legF, -.5, 1);
  leg(-.75, q.legN, .35, -1);
  coat([[-1.3, -3.5, .8, .82, 1.15], [-1.05, -2.2, .55, .80, 1]], .75, M.cloth, 11); coat([[1.25, 3.0, .8, .80, .9], [1.0, 1.95, .75, .66, .85]], .6, M.cloth, 15);
  // ---------- ręka C (dalsza): długa, okuta, z kablami do ziemi
  const SC = on(2.15, 7.45, -.5), HC = V(...q.handC), EC = ik(SC, HC, 2.55, 2.75, 1); tube(M.hide, [P4(SC, .98), P4(mix(SC, EC, .5), .98), P4(EC, .78), P4(mix(EC, HC, .45), .90), P4(HC, .56)], { nv: 28 });
  { const d = HC.clone().sub(EC).normalize(), [u] = basis(d), b = (t, R) => torus(M.chain, mix(EC, HC, t), d, R, .15); b(.22, .84); b(.50, .92); b(.78, .78);
    ell(M.hide, HC.clone().addScaledVector(d, .28), [.60, .58, .5]); const n = V(-d.y, d.x, 0);
    for (let j = 0; j < 4; j++) { const o = (j - 1.5) * .30, a = HC.clone().addScaledVector(d, .55).addScaledVector(n, o).add(V(0, 0, .25 - Math.abs(o) * .3)), c = a.clone().addScaledVector(d, .62).addScaledVector(n, o * .35 + .06), e = c.clone().addScaledVector(d, .5).addScaledVector(n, .22 - o * .25); tube(M.claw, [P4(a, .21), P4(c, .17), P4(e, .03)]); }
    // kable: zwis z przedramienia na posadzkę, koniec wlecze się z tyłu
    [[.25, .5, -1.5, .17], [.5, 1.35, -.9, .15], [.72, 2.3, -.25, .17]].forEach(([t, o, back, r], j) => { const A = mix(EC, HC, t).add(V(.5, -.1, .45)), g = .12 + r * .6, X = HC.x + .2 + o * .5 - q.drag * (.35 + .2 * j), zz = A.z + .2 + j * .22; tube(M.cable, [P4(A, r), [A.x + .5 + sw * .25, A.y * .62, zz, r], [X + .25 + sw * .35, Math.max(g, A.y * .18), zz, r], [X - .5 + back * .2, g, zz + .1, r], [X - 1.5 + back * .7, g, zz + .25, r]], { nu: 46, nv: 12 }); }); }
  // ---------- tułów
  torso(() => {
    // maszt z krążkami izolatora na plecach, pętle kabli
    const a = V(-.10 + q.mast, 1, -.05).normalize(), B = V(-1.0, 8.2, -1.0), h = (t) => B.clone().addScaledVector(a, t); tube(M.cable, [P4(h(-.3), .26), P4(h(1.6), .24), P4(h(3.05), .2)], { nu: 8 });
    [[.95, .58], [1.65, .52], [2.35, .44]].forEach(([t, r]) => lathe(M.disc, h(t), a, [[.2, -.24], [r, -.2], [r + .04, 0], [r, .18], [.2, .24]])); ell(M.disc, h(3.08), [.3, .3, .3]);
    const loop = (P, r, z) => tube(M.cable, P.map(([x, y, k]) => [x + sw * (k || 0), y, z, r]), { nu: 50, nv: 12 });
    loop([[-1.2, 8.4], [-1.9, 9.7, .2], [-3.1, 9.9, .35], [-3.7, 9.0, .3], [-3.1, 7.9], [-2.4, 7.6]], .19, -1.2); loop([[-1.1, 9.6], [-1.9, 10.5, .2], [-2.6, 9.9, .25], [-2.5, 8.6, .1], [-2.0, 7.9]], .16, -.9);
    loop([[2.0, 7.9], [2.7, 9.0, .2], [3.7, 8.9, .35], [3.9, 7.9, .35], [3.3, 7.0, .2], [2.5, 6.9]], .18, -1.1);
    [[-2.2, 8.3, -4.1, 5.6, .8], [-1.4, 8.4, -3.2, 4.9, .8], [2.2, 8.0, 3.5, 5.3, .7]].forEach(([x, y, x1, y1, w], j) => strip(M.rag, [[x, y, -.9, w * .8], [(x * 2 + x1) / 3 - .1, (y * 2 + y1) / 3, -1.1, w], [(x + x1 * 2) / 3 + cs * .3, (y + y1 * 2) / 3, -1.1, w * .7], [x1 + cs * .7, y1, -1.1, .03]], { seed: 21 + j }));
    // brzuch, klatka, garb, kark
    tube(M.hide, [[0, 4.3, 0, 1.35], [.05, 5.3, .05, 1.28], [.0, 6.2, .05, 1.6]], { nv: 40 });
    ell(M.hide, V(-.05, 7.05, 0), [2.55, 1.62, 1.55], { lump: .02, nv: 64 }); ell(M.hide, V(-.95, 8.05, -.45), [1.75, 1.05, 1.2], { lump: .02, seed: 2 });
    ell(M.hide, V(-.95, 6.95, .95), [1.15, .88, .85]); ell(M.hide, V(1.12, 6.9, .90), [1.05, .86, .82]);
    // pas: łańcuch i klamra
    torus(M.chain, V(0, 4.75, 0), V(.06, 1, .22), 1.50, .22, { up: V(0, 0, 1) }); lathe(M.plate, V(.35, 4.62, 1.45), V(.1, .05, 1), [[0, .24], [.42, .22], [.55, .08], [.55, -.1]]);
    // łańcuchy na krzyż
    chain(M.chain, [[-2.1, 8.05, 1.1], [-1.2, 7.2, 1.95], [-.1, 6.1, 1.95], [.75, 5.0, 1.55]], 9, .34); chain(M.chain, [[2.0, 7.9, 1.0], [1.55, 7.0, 1.85], [.9, 6.0, 1.9], [.35, 5.05, 1.6]], 7, .34);
    // barki: płyty
    ell(M.plate, V(2.25, 7.85, -.15), [1.15, .92, 1.1], { lump: .03, seed: 5 }); tube(M.claw, [[2.5, 8.4, .2, .3], [2.95, 9.0, .25, .2], [3.05, 9.55, .25, .03]]); });
  // ---------- głowa: wysunięta przed bark, rogi w kształcie S
  torso(() => group(rz(V(1.1, 7.9, 1), -q.head), () => {
    const Z = 1.55; tube(M.hide, [[.2, 7.8, .6, .95], [.9, 8.05, 1.0, .85], [1.35, 8.05, 1.3, .7]]);
    const horn = (P) => { tube(M.horn, P, { nu: 50, nv: 18 }); }; horn([[.75, 8.45, Z, .42], [.0, 8.60, Z, .42], [-.50, 9.15, Z, .38], [-.42, 9.90, Z, .30], [.08, 10.45, Z, .21], [.20, 11.0, Z, .12], [-.10, 11.3, Z, .02]]); horn([[1.95, 8.35, Z - .2, .40], [2.75, 8.35, Z - .2, .40], [3.35, 8.80, Z - .2, .36], [3.38, 9.55, Z - .2, .28], [3.0, 10.05, Z - .2, .20], [3.0, 10.5, Z - .2, .11], [3.25, 10.75, Z - .2, .02]]);
    ell(M.hide, V(1.38, 8.22, Z), [.98, .82, .80]); for (const [x, t] of [[.95, 9.35], [1.38, 9.62], [1.8, 9.3]]) tube(M.claw, [[x, 8.75, Z + .1, .24], [x + .03, (8.75 + t) / 2, Z + .1, .15], [x + .08, t, Z, .02]]);
    // maska: czoło nad ciemnym pyskiem, skośne oczy, kły żuchwy
    ell(M.face, V(1.55, 7.98, Z + .42), [.78, .62, .52]); tube(M.plate, [[.72, 8.58, Z + .62, .16], [1.2, 8.38, Z + .94, .21], [1.62, 8.14, Z + 1.05, .2], [2.0, 8.34, Z + .88, .2], [2.38, 8.55, Z + .5, .14]], { nu: 30 });
    const eye = (x, y, s) => tube(M.eye, [[x - s * .30, y + .15, Z + 1.02, .05], [x, y, Z + 1.10, .125], [x + s * .26, y - .11, Z + 1.10, .05]], { nu: 12, nv: 12 }); eye(1.22, 8.06, 1); eye(2.0, 8.05, -1);
    for (const [x, y, l] of [[1.02, 7.42, .62], [1.34, 7.36, .36], [1.72, 7.36, .36], [2.10, 7.42, .62]]) tube(M.claw, [[x, y, Z + .92, .15], [x + (x - 1.56) * .12, y + l * .5, Z + 1.02, .12], [x + (x - 1.56) * .05, y + l, Z + 1.0, .02]], { nu: 10 }); tube(M.plate, [[.78, 7.75, Z + .6, .2], [1.1, 7.32, Z + .88, .25], [1.56, 7.16, Z + 1.0, .29], [2.02, 7.32, Z + .84, .25], [2.34, 7.75, Z + .5, .2]], { nu: 30 }); }));
  // ---------- ręka B (bliższa): bark, ramię, przedramię, pięść zaciśnięta na kuli
  const SB = on(-2.2, 7.65, .75), C = V(...q.ball), EB = ik(SB, C, 2.95, 4.35, 1), d = C.clone().sub(EB).normalize(), W = q.free ? V(...q.free) : C.clone().addScaledVector(d, -R_BALL * .92);
  tube(M.hide, [P4(SB, 1.12), P4(mix(SB, EB, .5), 1.08), P4(EB, .86), P4(mix(EB, W, .45), 1.04), P4(W, .76)], { nv: 28 });
  { const e = W.clone().sub(EB).normalize(); torus(M.chain, mix(EB, W, .30), e, .98, .17); torus(M.chain, mix(EB, W, .56), e, 1.0, .17); torus(M.chain, mix(EB, W, .82), e, .84, .17);
    const A = mix(SB, EB, .6).add(V(-.2, -.5, .5)), Z = mix(EB, W, .7).add(V(0, -.6, .4)), m = A.clone().add(Z).multiplyScalar(.5), dr = .35 + .22 * A.distanceTo(Z); tube(M.cable, [P4(A, .17), [m.x - .3 + sw * .2, Math.min(A.y, Z.y) - dr, m.z + .2, .17], [m.x + .5 + sw * .3, Math.min(A.y, Z.y) - dr * .9, m.z + .2, .17], P4(Z, .17)], { nu: 40, nv: 12 });
    const S = on(-2.35, 7.95, .85); group(mv(S.x, S.y, S.z).multiply(new THREE.Matrix4().makeRotationZ(-q.lean)), () => { ell(M.plate, V(0, 0, 0), [1.38, 1.08, 1.2], { lump: .03, seed: 8 }); tube(M.claw, [[-.5, .7, .3, .34], [-.95, 1.35, .3, .22], [-1.0, 1.95, .3, .03]]); tube(M.claw, [[.35, .85, .3, .30], [.25, 1.45, .3, .19], [.4, 1.95, .3, .03]]); });
    // kula i palce
    ell(M.ball, C, [R_BALL, R_BALL, R_BALL], { lump: .055, seed: 3, nv: 72, nu: 48 }); const w = q.free ? e : d, n = V(-w.y, w.x, 0), z = V(0, 0, 1), c0 = q.free ? W.clone().addScaledVector(w, R_BALL * .6) : C, k = q.free ? .55 : 1;
    ell(M.hide, W.clone().addScaledVector(w, .12), [.86, .86, .8]); [-72, -28, 16, 60].forEach((g, j) => { const a = g / 57.3, s = n.clone().multiplyScalar(Math.sin(a)).addScaledVector(z, Math.cos(a)), p = (t, r, o = .16) => P4(c0.clone().addScaledVector(w, -Math.cos(t) * (R_BALL + o) * k).addScaledVector(s, Math.sin(t) * (R_BALL + o) * k), r); tube(M.hide, [p(.42, .36), p(.85, .37, .24), p(1.25, .32, .18)], { nu: 16 }); tube(M.claw, [p(1.22, .25), p(1.5, .20, .14), p(1.85, .03, .0)], { nu: 12 }); });
    // wyładowania po kuli: łamane, skaczą co dwie klatki; q.zap 0…1.4 = siła, q.stray = piorun w górę
    const bolt = (p, r, k) => tube(M.spark, p.map((v, j) => P4(v, r * k * (j === 0 || j === p.length - 1 ? .35 : 1))), { nu: (p.length - 1) * 3, nv: 8, sharp: true });
    for (let b = 0; b < 6; b++) { const o = q.sp * 13.7 + b * 5.3, live = rnd(o) < .62 + .3 * q.zap && q.zap > .05, t0 = rnd(o + 1) * 6.283, span = (b < 3 ? 1.5 : 1.1) + rnd(o + 2), rad = b < 3 ? R_BALL + .42 : R_BALL * (.35 + .55 * rnd(o + 3)), p = []; for (let j = 0; j < 9; j++) { const g = t0 + span * j / 8, r = rad + (rnd(o + j * 3.1) - .5) * .46; p.push(live ? V(C.x + Math.cos(g) * r, Math.max(.15, C.y + Math.sin(g) * r), C.z + (b < 3 ? .5 : Math.sqrt(Math.max(.1, R_BALL * R_BALL - Math.min(r, R_BALL) ** 2)) + .55)) : C); } bolt(p, live ? .068 : .004, Math.min(1.25, .7 + .4 * q.zap)); }
    for (let b = 0; b < 2; b++) { const o = q.sp * 7.9 + b * 31, g = (b ? .9 : 2.25) + (rnd(o) - .5) * .7, l = Math.min(1.5 * q.stray, (13.85 - C.y - R_BALL) / Math.max(.3, Math.sin(g))), p = []; for (let j = 0; j < 7; j++) { const r = R_BALL + .1 + l * j / 6, s = (rnd(o + j * 2.3) - .5) * .55; p.push(q.stray > .05 ? V(C.x + Math.cos(g) * r - Math.sin(g) * s, Math.max(.15, C.y + Math.sin(g) * r + Math.cos(g) * s), C.z + .4) : C); } bolt(p, q.stray > .05 ? .07 : .004, 1); } }
  return G;
}
