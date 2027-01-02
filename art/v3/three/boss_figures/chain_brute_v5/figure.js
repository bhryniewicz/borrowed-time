// Naczelnik pieczęci v5 (próba języka brył wg wzoru autora z 2.01.2027): ten sam rogaty olbrzym z łańcuchem i wyładowaniami, ale w ciężkiej zbroi z rozdzielonych płyt.
// build(taśma, klatka) składa figurę z POZY (ruch.js). Patrzy w prawo i na widza. Ręka B (bliższa) = pięść-rękawica, ręka C (dalsza) trzyma łańcuch.
import * as THREE from 'three'; import { make, M, V, rnd, dome, soft } from './parts.js';
import { pose, TAPES, REST } from './ruch.js'; export { pose, TAPES, REST };
const Z = V(0, 0, 1), mv = (x, y, z = 0) => new THREE.Matrix4().makeTranslation(x, y, z), rz = (a) => new THREE.Matrix4().makeRotationZ(a), basis = (o, x, y, z) => new THREE.Matrix4().makeBasis(x, y, z).setPosition(o);
const mix = (a, b, t) => a.clone().lerp(b, t), clamp = (x, a = 0, b = 1) => Math.max(a, Math.min(b, x));
/** staw: kości l1, l2, łokieć w stronę `pole` */
const ik = (A, B, l1, l2, pole) => { const d = B.clone().sub(A), L = clamp(d.length(), .6, (l1 + l2) * .992), w = d.clone().normalize(), x = (l1 * l1 - l2 * l2 + L * L) / (2 * L), h = Math.sqrt(Math.max(.02, l1 * l1 - x * x)), n = pole.clone().addScaledVector(w, -pole.dot(w)).normalize(); return A.clone().addScaledVector(w, x).addScaledVector(n, h); };
/** układ kości: y od B ku A, z do widza, początek w A */
const limb = (A, B) => { const y = A.clone().sub(B).normalize(), x = y.clone().cross(Z); if (x.length() < .1) x.set(1, 0, 0); x.normalize(); return basis(A, x, y, x.clone().cross(y)); };
const mirror = (P) => P.map(([x, y]) => [-x, y]);
export const R_FIST = 1.55;
export function build(name, i) {
  const q = pose(name, i), G = make(), { group, plate, band, rim, barrel, box, ell, tube, hose, cloth, chain } = G; G.q = q;
  const HIP = V(q.hip[0], q.hip[1], 0), T = mv(HIP.x, HIP.y).multiply(rz(-q.lean)), on = (x, y, z = 0) => V(x, y - 4.2, z).applyMatrix4(T), torso = (fn) => group(T.clone().multiply(mv(0, -4.2)), fn), sw = q.sway, cs = q.coat, fl = q.flare;
  const hex = (mat, x, y, z, r, h = .22) => group(mv(x, y, z).multiply(new THREE.Matrix4().makeRotationX(Math.PI / 2)), () => barrel(mat, [[-.3, r], [h - .05, r], [h, r * .8]], { n: 6 }));     // łeb śruby do widza
  // ---------- noga: udo, nakolannik, nagolennik, kopyto
  const leg = (hx, f, z, k) => { const H = V(HIP.x + hx, HIP.y + .1, z), A = V(f[0] - .02, f[1] + 1.06, z + .1), K = ik(H, A, 1.85, 1.95, V(.75, 0, .6)), lt = H.distanceTo(K), ls = K.distanceTo(A);
    group(limb(H, K), () => { barrel(M.under, [[.3, .8 * k], [-lt, .62 * k]], { n: 12 }); barrel(M.steel, [[.25, .86 * k, .80 * k], [-.15, 1.06 * k, .98 * k], [-lt * .62, .98 * k, .92 * k], [-lt * .78, .80 * k, .78 * k]], { n: 9, rot: .3 }); });
    group(limb(K, A), () => { barrel(M.steel, [[-.12, .70 * k, .68 * k], [-.42, .92 * k, .86 * k], [-ls * .72, 1.02 * k, .98 * k], [-ls + .08, 1.12 * k, 1.06 * k], [-ls - .06, .98 * k, .96 * k]], { n: 9, rot: .3 }); barrel(M.trim, [[-ls + .26, 1.04 * k, .98 * k], [-ls + .20, 1.13 * k, 1.07 * k], [-ls + .02, 1.17 * k, 1.11 * k], [-ls - .04, 1.04 * k, 1.0 * k]], { n: 9, rot: .3 }); });
    group(mv(K.x + .12, K.y + .02, K.z + .62 * k), () => { const O = soft([[-.62, .18], [-.34, .66], [.34, .66], [.62, .18], [.42, -.56], [-.42, -.56]].map(([x, y]) => [x * k * 1.06, y * k * 1.06]), .1); plate(M.steel, O, dome(0, 0, 1.0, 1.1, .42), { th: .2, bev: .24 * k, puff: .12 }); });
    for (const [dx, dz, s] of [[.62, .02, 1], [-.46, .12, -1]]) group(mv(f[0] + dx, f[1], z + .55 + dz), () => barrel(M.hoof, [[.03, .60, .72, .06 * s], [.30, .60, .70, .05 * s], [.98, .44, .48, -.06 * s], [1.16, .30, .32, -.08 * s]], { n: 8, rot: .2 })); ell(M.under, V(f[0] + .05, f[1] + 1.02, z + .25), [.78, .34, .7]); };
  // ---------- szata z tyłu: dwa wielkie poszarpane skrzydła
  const J = [[.78, .97, .62, .80, .70, 1, .74, .88, .58, .92, .66, .80, .6, .84], [.8, .62, .90, .72, .98, .6, .84, .74, 1, .66, .88, .62], [.70, .92, .60, .82, .74, 1, .62, .86, .66]], w2 = (x, y, z, lag) => V(HIP.x + x + cs * lag, Math.max(.12, y + fl * .35 * Math.abs(x) * .3 + Math.abs(cs) * .12), z);
  cloth(M.rag, on(-2.2, 5.2, -1.2), on(.2, 4.9, -1.5), w2(-6.4, .8, -1.5, 1.25), w2(-.9, .35, -1.7, .95), J[0], { folds: 5, seed: .3 });
  cloth(M.rag, on(.1, 4.9, -1.5), on(2.0, 5.2, -1.3), w2(.6, .35, -1.7, .9), w2(3.7, .75, -1.5, 1), J[1], { folds: 4, seed: 1.1 });
  // ---------- ręka C: naramiennik w tułowiu; tu ramię, karwasz, dłoń, łańcuch
  const SC = on(2.2, 7.25, -.35), HC = V(q.handC[0], q.handC[1], q.handC[2] + .2), EC = ik(SC, HC, 2.0, 2.45, V(.9, .25, -.2));
  const lc = EC.distanceTo(HC), dC = HC.clone().sub(EC).normalize(), zc = HC.z, gr = (x, y, z) => [x, Math.max(.22, y), z], dr = q.drag;
  leg(.95, q.legF, -.5, .92);
  // łańcuch: z dłoni na posadzkę i daleko za nogi (wlecze się), druga nić zwisa pętlą, trzecia kładzie się z przodu
  chain(M.chain, [[HC.x + .05, HC.y + .1, zc + .1], [HC.x + .2 + sw * .15, HC.y * .55, zc], [HC.x + .1 + sw * .2, .55, zc - .2], gr(HC.x - 1.0 - dr * .2, .30, -1.0), gr(HC.x - 3.2 - dr * .3, .42, -1.2), gr(HC.x - 5.4 - dr * .35, .30, -1.2), gr(HC.x - 7.4 - dr * .4, .52, -1.2)], 24, .30);
  leg(-.75, q.legN, .35, 1);
  // ---------- szata z przodu: boki nad udami i pas środkowy
  cloth(M.cloth, on(-2.35, 4.95, .9), on(-1.05, 4.7, 1.25), w2(-5.2, .9, .9, 1.2), w2(-1.95, .75, 1.1, 1), J[2], { folds: 3, seed: .6, nu: 20, nv: 40 });
  cloth(M.cloth, on(1.3, 4.7, 1.0), on(2.15, 5.0, .8), w2(1.75, 1.25, .8, .9), w2(3.0, 1.6, .7, .95), J[2].slice(0, 6), { folds: 2, seed: .2, nu: 20, nv: 36 });
  cloth(M.cloth, on(-.1, 4.5, 1.35), on(1.35, 4.5, 1.3), w2(-.05, 1.6, 1.3, .75), w2(1.35, 1.45, 1.2, .8), [.70, .92, .62, 1, .74, .86], { folds: 2.5, seed: .9, nu: 20, nv: 36 });
  // ---------- ramię C
  group(limb(SC, EC), () => { const l = SC.distanceTo(EC); barrel(M.under, [[.2, .62], [-l, .56]], { n: 12 }); barrel(M.steel, [[-.3, .74, .72], [-.45, .84, .8], [-l + .45, .76, .74], [-l + .32, .66, .66]], { n: 9 }); barrel(M.under, [[-l + .28, .58], [-l, .70], [-l - .3, .56]], { n: 8 }); });
  group(limb(EC, HC), () => { barrel(M.steel, [[-.1, .62, .60], [-.25, .80, .76], [-lc + .55, .92, .86], [-lc + .45, .80, .78]], { n: 8, rot: .5 }); const S = dome(0, -lc / 2, 1.1, 99, .86);
    plate(M.steel, soft([[-.62, -.12], [.52, -.22], [.66, -lc + .95], [-.50, -lc + .85]], .14), S, { th: .22, bev: .16, seg: 5 }); barrel(M.trim, [[-lc + .66, .88, .84], [-lc + .60, 1.04, .98], [-lc + .28, 1.06, 1.0], [-lc + .2, .92, .88]], { n: 10 }); hex(M.trim, .05, -.62, .98, .22); });
  group(limb(EC, HC).multiply(mv(0, -lc, .1)), () => { box(M.glove, V(0, .02, 0), [.48, .42, .42], .12); for (let j = 0; j < 4; j++) box(M.glove, V(-.42 + j * .28, -.18, .40), [.145, .32, .2], .07); box(M.glove, V(-.52, .10, .30), [.16, .34, .22], .08); });
  chain(M.chain, [[HC.x - .1, HC.y - .1, zc + .75], [HC.x - 1.0 + sw * .2, HC.y - .85, zc + 1.5], [EC.x - 1.5 + sw * .25, (HC.y + EC.y) / 2 - .7, zc + 1.7], [EC.x - .55, EC.y - .35, EC.z + .8]], 10, .26);
  chain(M.chain, [[HC.x + .25, HC.y - .1, zc + .85], [HC.x + .55 + sw * .25, HC.y * .5, zc + .8], [HC.x + .75 + sw * .2, .55, zc + .8], gr(HC.x + .2, .24, zc + 1.0), gr(HC.x - .9 - dr * .3, .30, zc + 1.1)], 12, .30);
  // ---------- tułów
  const chest = dome(.15, 6.95, 2.55, 2.15, 1.45, .15), belly = dome(.45, 5.2, 2.0, 99, 1.35, .05), hipz = dome(.1, 4.8, 3.3, 99, 1.75, .05);
  torso(() => {
    // plecy: rura z obejmami i karbowane pętle
    group(mv(-1.35, 8.4, -1.0).multiply(rz(.06 - q.mast)), () => { barrel(M.steel, [[-.4, .27], [3.0, .25]], { n: 10 }); for (const [y, r] of [[.95, .46], [2.05, .42]]) { barrel(M.trim, [[y - .22, r * .9], [y - .16, r], [y + .16, r], [y + .22, r * .9]], { n: 8 }); hex(M.trim, r * .5, y, r, .12, .1); } barrel(M.under, [[2.95, .33], [3.05, .36], [3.25, .30]], { n: 8 }); });
    const loop = (P, r, z, n) => hose(M.hose, P.map(([x, y, k]) => [x + sw * (k || 0), y, z, r]), n);
    loop([[-1.5, 8.6], [-2.3, 9.9, .2], [-3.5, 10.05, .35], [-4.0, 9.15, .3], [-3.4, 8.3], [-2.5, 8.0]], .21, -1.0, 17); loop([[-1.5, 9.5], [-2.1, 10.5, .2], [-2.8, 10.2, .25], [-2.7, 9.1, .1], [-2.2, 8.3]], .18, -1.4, 13);
    loop([[2.1, 7.9], [2.9, 8.85, .2], [3.75, 8.6, .35], [3.85, 7.7, .35], [3.2, 7.0, .2], [2.5, 6.9]], .19, -1.0, 14); loop([[-1.8, 6.8], [-2.9, 6.1, .2], [-3.1, 5.1, .35], [-2.2, 4.75, .3], [-.9, 5.5]], .19, -.1, 13);
    // podkład: brzuch i klatka
    barrel(M.under, [[4.1, 1.55, 1.05], [5.2, 1.35, 1.0, .1], [6.1, 1.6, 1.15, .1]], { n: 14 }); ell(M.under, V(.1, 7.05, 0), [2.15, 1.55, 1.25]); ell(M.under, V(.6, 8.1, .3), [1.25, .7, 1.0]);
    // brzuch: trzy rzędy płytek
    for (let r = 0; r < 3; r++) { const y = 6.05 - r * .42, w = 1.02 - r * .10; for (const s of [-1, 1]) { const P = [[.06, .02], [w, .16], [w - .06, -.22], [.06, -.38]]; plate(M.steel, soft((s < 0 ? mirror(P) : P).map(([x, v]) => [x * (s < 0 ? 1.1 : .9) + .55, v + y]), .06), belly, { th: .14 - r * .0, bev: .08 }); } }
    // napierśnik: dwie płyty, boczna listwa, kołnierz z zębami, szpic
    plate(M.steel, soft([[-1.95, 8.15], [-.5, 8.55], [.56, 7.9], [.56, 6.25], [-.75, 6.05], [-1.75, 6.6]], .16), chest, { th: .20, bev: .13, puff: .05 });
    plate(M.steel, soft([[.62, 7.9], [1.4, 8.4], [2.25, 7.9], [2.2, 6.75], [1.65, 6.1], [.62, 6.25]], .16), chest, { th: .20, bev: .13, puff: .05 });
    band(M.trim, [[-2.0, 6.55], [-1.2, 6.5], [-.55, 6.95], [-.25, 6.95]], [[-1.95, 6.2], [-1.1, 6.15], [-.45, 6.6], [-.2, 6.68]], chest, { th: .34 });
{ const N = 14, A = [], B = []; for (let k = 0; k <= N; k++) { const u = k / N * 2 - 1, x = .52 + 1.50 * u, y = 7.46 + 1.02 * Math.abs(u) ** 1.7, mid = k === N / 2, n = 1 - .55 * Math.abs(u); A.push([x, y]); B.push([x + u * .22, y - (mid ? 1.12 : k % 2 ? .30 : .30 + .34 * n)]); } band(M.trim, A, B, chest, { th: .42, bev: .08 }); }
    band(M.trim, [[-.42, 6.42], [.02, 5.98], [.58, 6.14], [1.12, 5.98], [1.50, 6.42]], [[-.40, 5.98], [.0, 5.58], [.58, 5.02], [1.12, 5.58], [1.46, 5.98]], chest, { th: .46, bev: .11 });
    // pas: płyty biodrowe i klin w dwóch warstwach
    plate(M.steel, soft([[-2.15, 5.55], [-.20, 5.08], [-.12, 4.35], [-1.45, 4.30], [-2.95, 4.42], [-2.75, 4.95]], .14), hipz, { th: .30, bev: .14, puff: .05 }); band(M.trim, [[-2.92, 4.62], [-1.45, 4.48], [-.12, 4.55]], [[-3.05, 4.28], [-1.45, 4.14], [-.10, 4.22]], hipz, { th: .42 }); hex(M.trim, -1.05, 4.84, 1.95, .12, .10); hex(M.trim, -.62, 4.76, 2.0, .12, .10);
    plate(M.steel, soft([[1.35, 5.08], [2.2, 5.42], [2.75, 4.75], [2.55, 4.35], [1.35, 4.35]], .14), hipz, { th: .26, bev: .14, puff: .04 });
    band(M.trim, [[-.28, 4.62], [.58, 4.02], [1.44, 4.62]], [[-.16, 3.78], [.58, 2.95], [1.32, 3.78]], hipz, { th: .40, bev: .11 }); band(M.steel, [[-.42, 5.28], [.58, 4.98], [1.58, 5.28]], [[-.34, 4.50], [.58, 3.82], [1.50, 4.50]], hipz, { th: .58, bev: .13 });
    // naramiennik C (dalszy)
    group(mv(2.55, 7.55, .25).multiply(rz(-.10 - .22 * clamp((q.handC[1] - 2.75) / 3))), () => { const S = dome(0, 0, 1.5, 1.7, .75), P = soft([[-.55, .95], [.15, 1.0], [.80, .45], [1.02, -.75], [.35, -1.15], [-.62, -.85]], .14); plate(M.steel, P, S, { th: .2, bev: .1, puff: .06 }); band(M.trim, [[-.62, 1.02], [-.66, 0], [-.62, -.62], [.30, -.90], [1.0, -.52]], [[-.32, 1.0], [-.36, 0], [-.30, -.95], [.34, -1.26], [1.14, -.86]], S, { th: .34, bev: .08 }); group(mv(.66, .42, .55).multiply(rz(-.85)), () => barrel(M.trim, [[-.2, .20], [.42, .20], [.50, .15]], { n: 6 })); hex(M.trim, .30, -.28, .92, .15, .16); });
  });
  // ---------- głowa: rogata czaszka z otwartą paszczą, zwrócona lekko w prawo
  torso(() => group(mv(.85, 8.32, 1.75).multiply(rz(-q.head)).multiply(new THREE.Matrix4().makeScale(.88, .88, .88)), () => {
    tube(M.under, [[-.3, -.9, -.9, .8], [0, .2, -.5, .68]]);
    const horn = (P) => tube(M.horn, P, { nu: 44, nv: 10 }), ring = (c, r, a) => group(mv(...c).multiply(rz(a)), () => barrel(M.trim, [[-.12, r], [.12, r * .96]], { n: 9 }));
    horn([[-.45, 1.05, -.1, .40], [-1.15, 1.10, -.1, .40], [-1.62, 1.62, -.1, .34], [-1.50, 2.30, -.1, .26], [-1.02, 2.72, -.1, .18], [-.92, 3.15, -.1, .10], [-1.20, 3.42, -.1, .02]]); horn([[.55, .95, -.2, .38], [1.25, .90, -.2, .38], [1.80, 1.30, -.2, .32], [1.82, 1.95, -.2, .24], [1.45, 2.40, -.2, .17], [1.48, 2.80, -.2, .09], [1.74, 3.02, -.2, .02]]); ring([-.80, 1.06, -.1], .47, 1.6); ring([.90, .92, -.2], .45, 1.5);
    const F = dome(.05, .55, 1.0, 1.35, .85); ell(M.dark, V(.08, .25, .15), [.66, .86, .55]);
    plate(M.skull, soft([[-.78, .72], [-.66, 1.28], [-.18, 1.58], [.32, 1.58], [.78, 1.25], [.86, .70], [.42, .66], [.08, .52], [-.30, .66]], .1), F, { th: .16, bev: .15, puff: .05 });            // czoło
    for (const s of [-1, 1]) { const m = (P) => P.map(([x, y]) => [.08 + s * x * (s < 0 ? 1.04 : .94), y]);
      plate(M.skull, soft(m([[.52, .52], [.92, .62], [.80, .02], [.46, -.22], [.28, .12], [.40, .26]]), .06), F, { th: .14, bev: .09 });                                                                                             // kość policzkowa
      band(M.skull, m([[.06, .76], [.50, .98], [.94, 1.02]]), m([[.10, .50], [.46, .70], [.96, .78]]), F, { th: .34, bev: .09 });                                                                                                     // zmarszczona brew
      const E = m([[.16, .42], [.42, .56], [.70, .60]]); tube(M.eye, E.map(([x, y], k) => [x, y, 1.02 - .06 * k, [.05, .115, .04][k]]), { nu: 12, nv: 12 }); }
    plate(M.skull, soft([[-.20, .46], [.36, .46], [.44, .10], [.34, -.06], [-.18, -.06], [-.28, .10]], .06), F, { th: .18, bev: .08 }); plate(M.dark, [[.08, .36], [.20, .14], [-.04, .14]], F, { th: .30, bev: .02 });                     // nos
    // żuchwa i zęby
    band(M.skull, [[-.56, -.02], [-.42, -.60], [.08, -.72], [.56, -.60], [.70, -.02]], [[-.80, .05], [-.60, -.92], [.08, -1.16], [.74, -.92], [.94, .05]], dome(.05, 0, 1.15, 1.9, .9), { th: .2, bev: .08 });
    const fang = (x, y, l, r, z = 1.02) => tube(M.tooth, [[x, y, z, r], [x, y + l * .55, z + .03, r * .72], [x, y + l, z, .015]], { nu: 8, nv: 8 }); for (const [x, l, r] of [[-.27, -.32, .09], [-.09, -.18, .07], [.07, -.20, .07], [.23, -.18, .07], [.41, -.32, .09]]) fang(x, -.04, l, r); for (const [x, l, r] of [[-.36, .40, .10], [-.15, .20, .075], [.07, .22, .075], [.29, .20, .075], [.50, .40, .10]]) fang(x, -.74, l, r, .98); }));
  // ---------- ręka B: ramię ku widzowi, karwasz, pięść
  const SB = on(-2.15, 7.55, .7), C = V(...q.ball), EB = ik(SB, C, 2.55, 3.75, V(...(q.pole || [-.1, -1, .1]))), d3 = C.clone().sub(EB).normalize(), w = V(d3.x, d3.y, d3.z * .35).normalize(), lb = SB.distanceTo(EB), lf = EB.distanceTo(C);
  group(limb(SB, EB), () => { barrel(M.under, [[.2, .80], [-lb, .66]], { n: 12 }); barrel(M.steel, [[-.35, .86], [-.55, .98, .94], [-lb + .62, .90, .88], [-lb + .48, .78]], { n: 9 }); });
  ell(M.under, EB, [.80, .80, .80]); group(mv(EB.x, EB.y, EB.z + .25), () => plate(M.steel, soft([[-.62, .1], [-.3, .6], [.35, .58], [.62, .05], [.32, -.58], [-.34, -.56]], .1), dome(0, 0, .95, .95, .5), { th: .14, bev: .18, puff: .06 }));
  group(limb(EB, C), () => { barrel(M.under, [[0, .62], [-lf + .6, .72]], { n: 12 }); barrel(M.steel, [[-.20, .72], [-.42, .92], [-lf * .5, 1.0], [-lf * .5 - .1, .88]], { n: 9 }); barrel(M.steel, [[-lf * .5 - .02, .84], [-lf * .5 - .2, 1.02], [-lf + 1.75, 1.06], [-lf + 1.65, .9]], { n: 9 }); });
  { const A = mix(SB, EB, .55).add(V(-.1, -.55, .3)), B = mix(EB, C, .45).add(V(.1, -.75, .2)), m = mix(A, B, .5); hose(M.hose, [[...A.toArray(), .18], [m.x + .3 + sw * .2, m.y - 1.0, m.z + .1, .18], [m.x - .5 + sw * .3, m.y - 1.05, m.z + .1, .18], [...B.toArray(), .18]], 11); }
  const n = V(w.y, -w.x, 0).normalize(), zf = n.clone().cross(w).multiplyScalar(1); if (zf.z < 0) zf.negate();
  group(basis(C, w, n, zf).multiply(new THREE.Matrix4().makeScale(1.24, 1.24, 1.24)), () => { // x = od łokcia, y = grzbiet dłoni (w spoczynku do góry), z = do widza
    const ax = (m) => group(mv(0, 0, 0).multiply(rz(-Math.PI / 2)), m), cuff = (x0, x1, R, mat, nn = 10) => ax(() => barrel(mat, [[x0, R * .9], [x0 + .08, R], [x1 - .08, R * 1.02], [x1, R * .9]], { n: nn })); cuff(-1.95, -1.42, 1.04, M.trim); cuff(-1.46, -.92, 1.22, M.steel); cuff(-.98, -.68, 1.10, M.trim); for (const a of [-.5, .25, .95]) hex(M.trim, -1.18, Math.sin(a) * 1.16, Math.cos(a) * 1.14, .13, .08);
    box(M.glove, V(-.15, 0, -.15), [.72, 1.12, .70], .22);
    for (let j = 0; j < 4; j++) { const y = .87 - j * .58, r = [-.04, .08, .02, -.14][j], h = [.30, .30, .285, .265][j]; box(M.glove, V(.74 + r, y, .12), [.27, h, .62], .14); box(M.glove, V(.42 + r, y, .86), [.37, h, .34], .15); box(M.glove, V(-.16 + r * .5, y, .62), [.24, h * .9, .30], .10); }   // kłykieć, palec, zawinięty koniec
    box(M.glove, V(-.60, .70, 1.02), [.30, .50, .30], .14); box(M.glove, V(-.42, -.02, 1.14), [.27, .36, .27], .12);            // kciuk w poprzek
    plate(M.steel, soft([[-.55, .9], [.75, .95], [.95, 1.28], [.55, 1.42], [-.5, 1.42]], .08), () => .15, { th: .5, bev: .12, back: 1.0 }); group(mv(-.05, 1.35, .25), () => { barrel(M.trim, [[0, .36], [.34, .36], [.42, .28]], { n: 6, rot: .2 }); }); });
  // naramiennik B: dolna łuska i wielka płyta z okuciem i śrubą; unosi się za ręką
  const up = clamp((C.y - SB.y) / 3.2, -1, 1); group(mv(...on(-2.2, 7.95 + .25 * Math.max(0, up), 1.15).toArray()).multiply(rz(-q.lean * .7 + .10 - .30 * up)), () => {
    const S = dome(0, 0, 1.95, 1.75, 1.0), P = soft([[-1.45, -.45], [-1.38, .42], [-.70, 1.10], [.45, 1.25], [1.25, .85], [1.32, -.20], [.72, -1.12], [-.18, -.72]], .16);
    plate(M.steel, soft([[-1.55, -.55], [-.2, -.95], [.72, -1.35], [.55, -1.62], [-.45, -1.35], [-1.48, -.98]], .1), dome(0, -.2, 2.0, 2.0, .75), { th: .12, bev: .1 });
    plate(M.steel, P, S, { th: .2, bev: .1, puff: .08 }); rim(M.trim, P, .27, S, { th: .36, bev: .08 }); hex(M.trim, -.08, .34, 1.12, .33, .30); hex(M.trim, .62, -.62, 1.0, .15, .14); });
  // ---------- wyładowania: łamane, skaczą co dwie klatki; q.zap = siła, q.stray = pioruny w bok i w górę
  const bolt = (p, r, k) => tube(M.spark, p.map((v, j) => [...v.toArray(), r * k * (j === 0 || j === p.length - 1 ? .35 : 1)]), { nu: (p.length - 1) * 3, nv: 8, sharp: true }), R = R_FIST + .42, F2 = V(C.x, C.y, 0);
  for (let b = 0; b < 6; b++) { const o = q.sp * 13.7 + b * 5.3, live = rnd(o) < .62 + .3 * q.zap && q.zap > .05, t0 = rnd(o + 1) * 6.283, span = (b < 4 ? 1.35 : .9) + rnd(o + 2), rad = b < 4 ? R : R * (.45 + .4 * rnd(o + 3)), p = []; for (let j = 0; j < 9; j++) { const g = t0 + span * j / 8, r = rad + (rnd(o + j * 3.1) - .5) * .52; p.push(live ? V(F2.x + Math.cos(g) * r, Math.max(.15, F2.y + Math.sin(g) * r), C.z + (b < 4 ? .9 : 1.7)) : C); } bolt(p, live ? .066 : .004, Math.min(1.25, .7 + .4 * q.zap)); }
  for (let b = 0; b < 2; b++) { const o = q.sp * 7.9 + b * 31, g = (b ? 1.0 : 2.45) + (rnd(o) - .5) * .7, l = Math.min(.5 + 1.4 * q.stray, (13.85 - C.y - R) / Math.max(.3, Math.sin(g)), (C.x + 8.2 - R) / Math.max(.05, -Math.cos(g))), p = [], live = q.zap > .05 && l > .2; for (let j = 0; j < 7; j++) { const r = R + l * j / 6, s = (rnd(o + j * 2.3) - .5) * .55; p.push(live ? V(C.x + Math.cos(g) * r - Math.sin(g) * s, Math.max(.15, C.y + Math.sin(g) * r + Math.cos(g) * s), C.z + .9) : C); } bolt(p, live ? .066 : .004, 1); }
  { const E = mix(EC, HC, .25).add(V(.15, .35, 1.0)), o = q.sp * 5.1, live = q.zap > .05 && rnd(o) < .7, p = []; for (let j = 0; j < 5; j++) p.push(live ? E.clone().add(V(.12 * j + (rnd(o + j) - .5) * .35, .24 * j, 0)) : E); bolt(p, live ? .05 : .004, 1); }
  return G;
}
