// Mini-boss „Kierownik Zmiany Piekielnej" (nazwa robocza). 1 jednostka = 1 komórka (2 px); przód postaci +x, jej prawa ręka +z, ziemia y = 0.
// Szkielet liczony ręcznie: tułów = grupa, ręce i nogi = 2-kostne IK do punktów z pose(). Przebiegi: id (R materiał, G część, B głębokość), lit, glow.
import * as THREE from 'three';

export const N = 120, S = 6;
export const COUNT = { idle: 6, walk: 8, hit: 4, die: 10, cast: 8 }, HIT = { cast: 4, hit: 0 };
const M = { skin: 1, coat: 2, vest: 3, bone: 4, brass: 5, cloth: 6, hat: 7, eye: 8, mouth: 9, orb: 10, dial: 11, hoof: 12, trim: 13, paper: 14 };
const TAU = Math.PI * 2, V = (x, y, z) => new THREE.Vector3(x, y, z);
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
let parts;

/* ---------- pozy ---------- */
const REST = { px: 0, py: 0, lean: 0, twist: 0, roll: 0, nod: 0, breath: 0, jaw: 0, hr: [13, 37, 27], hl: [25, 53, -17], fr: [-8, 4, 13], fl: [9, 4, -10],
  toeR: 0, toeL: 0, sway: 0, side: 0, watch: 0, orb: 0, sigil: 0, open: 0, hat: null };
const K = {
  hit: [{ px: -5, lean: .34, twist: .3, nod: .42, jaw: 1, hr: [2, 50, 33], hl: [22, 66, -24], sway: -7, watch: .8 },
    { px: -7, py: -3, lean: .24, twist: .2, nod: .2, jaw: .8, hr: [2, 42, 33], hl: [21, 58, -24], sway: 5, watch: -.5 },
    { px: -4, py: -2, lean: .05, twist: .06, nod: -.12, jaw: .4, hr: [9, 37, 30], hl: [23, 52, -19], sway: 3, watch: .3 },
    { px: -1, py: -1, lean: -.04, nod: -.05, jaw: .1, sway: 1, watch: -.12 }],
  cast: [{},
    { px: -3, py: -4, lean: .02, twist: -.35, nod: -.1, hr: [-14, 47, 31], hl: [24, 58, -16], sway: 3, orb: .25, open: 1 },
    { px: -4, py: -2, lean: .14, twist: -.45, nod: .08, hr: [-9, 82, 34], hl: [26, 54, -16], sway: 2, orb: .55, open: 1, jaw: .3 },
    { px: -4, py: 0, lean: .2, twist: -.4, nod: .18, hr: [3, 101, 28], hl: [24, 50, -18], sway: -2, orb: .95, open: 1, jaw: .7, watch: .4 },
    { px: -2, py: -5, lean: -.13, twist: .45, nod: .24, hr: [40, 59, -1], hl: [-5, 50, -30], sway: -10, orb: 1.15, sigil: 1, open: 1, jaw: 1, watch: -.9 },
    { px: -2, py: -5, lean: -.11, twist: .42, nod: .2, hr: [39, 58, 0], hl: [-4, 49, -30], sway: -6, orb: .55, sigil: 1.22, open: 1, jaw: 1, watch: .6 },
    { px: 0, py: -3, lean: -.12, twist: .25, nod: .05, hr: [32, 52, 13], hl: [14, 50, -25], sway: 4, orb: .2, open: 1, jaw: .4, watch: -.3 },
    { px: 1, py: -1, lean: -.03, twist: .08, hr: [20, 42, 26], hl: [22, 51, -19], sway: 2, watch: .15 }],
  // die: zachwianie, kolana, klęk; od klatki 4 rozpad robi pack.py (próg szumu), cylinder spada osobno
  die: [{ px: -5, lean: .32, twist: .25, nod: .45, jaw: 1, hr: [4, 58, 34], hl: [22, 70, -24], sway: -6, watch: .7 },
    { px: -5, py: -7, lean: .16, twist: .1, nod: .2, jaw: 1, hr: [12, 60, 22], hl: [23, 58, -18], sway: 3, watch: -.4 },
    { px: -3, py: -16, lean: -.05, nod: -.1, jaw: .8, hr: [17, 50, 18], hl: [21, 46, -16], fr: [-16, 10, 13], toeR: -.8, sway: 5, hat: [22, 74, 6, -.5] },
    { px: 0, py: -20, lean: -.3, nod: -.35, jaw: .5, hr: [22, 24, 22], hl: [25, 30, -16], fr: [-18, 13, 13], fl: [-15, 12, -10], toeR: -1.2, toeL: -1.2, sway: 3, hat: [30, 42, 14, -1.4] },
    { px: 1, py: -21, lean: -.55, nod: -.5, jaw: .3, hr: [25, 15, 21], hl: [29, 14, -16], fr: [-18, 13, 13], fl: [-15, 12, -10], toeR: -1.3, toeL: -1.3, hat: [38, 19, 16, -2.6] }],
};
const HATS = [[41, 15, 16, -2.1], ...Array(4).fill([42, 11, 16, -1.75])];
function pose(s, i) {
  const p = { ...REST }, w = TAU * i / COUNT[s];
  if (s === 'idle') {
    const b = (1 - Math.cos(w)) / 2;
    Object.assign(p, { py: -b * .9, breath: b, lean: b * .025, nod: -b * .05, sway: 1.6 * Math.sin(w), watch: .22 * Math.sin(w), hr: [13, 37 + b * 1.2, 27 + b], hl: [25, 53 + b * 1.4, -17] });
  } else if (s === 'walk') {
    const duty = .625, foot = (u) => { u = ((u % 1) + 1) % 1; if (u < duty) return [15 - 30 * u / duty, 4, u > duty * .8 ? -.35 : 0]; const q = (u - duty) / (1 - duty); return [-15 + 30 * q * q * (3 - 2 * q), 4 + 10 * Math.sin(Math.PI * q), .5 - q * .9]; };
    const a = foot(i / 8), c = foot(i / 8 + .5), sw = Math.cos(w);          // klatka 0: prawa (bliższa) stopa z przodu, uderza o ziemię
    Object.assign(p, { fr: [a[0], a[1], 12], fl: [c[0], c[1], -9], toeR: a[2], toeL: c[2], py: -3.2 + 2.4 * -Math.cos(2 * w - .7), lean: -.09 + .02 * Math.cos(2 * w), roll: .06 * Math.sin(w), twist: -.17 * sw,
      nod: .06 * Math.cos(2 * w + .8), hr: [9 - 15 * sw, 38 + 3 * Math.abs(sw), 28], hl: [24 + 6 * sw, 51 + 1.5 * Math.cos(2 * w), -18], sway: -4 + 3 * Math.sin(2 * w), side: 1.5 * Math.sin(w), watch: .4 * Math.sin(2 * w + .5) });
  } else if (s === 'die' && i > 4) Object.assign(p, K.die[4], { hat: HATS[i - 5], py: -21, lean: -.55 - Math.min(i - 4, 3) * .05 });
  else Object.assign(p, K[s][i]);
  return p;
}

/* ---------- bryły ---------- */
function put(par, geo, m, o, pos, rot) {
  const k = new THREE.Mesh(geo, null);
  if (pos) k.position.set(...pos); if (rot) k.rotation.set(...rot);
  k.userData = { m: M[m], o }; par.add(k); parts.push(k); return k;
}
const ell = (p, m, o, c, r, rot) => { const g = new THREE.SphereGeometry(1, 26, 18); g.scale(...r); return put(p, g, m, o, c, rot); };
/** Kość z mięśniem: promień r0→r1 i zgrubienie w środku. */
function limb(p, m, o, a, b, r0, r1, bulge = 0, at = .4) {
  const v = b.clone().sub(a), L = v.length(), pr = [];
  for (let i = 0; i <= 14; i++) { const t = i / 14; pr.push(new THREE.Vector2(r0 + (r1 - r0) * t + bulge * Math.exp(-(((t - at) / .24) ** 2)), t * L)); }
  const k = put(p, new THREE.LatheGeometry(pr, 20), m, o);
  k.position.copy(a); k.quaternion.setFromUnitVectors(V(0, 1, 0), v.normalize());
  ell(p, m, o, a.toArray(), [r0, r0, r0]); ell(p, m, o, b.toArray(), [r1, r1, r1]);
  return k;
}
function bar(p, m, o, a, b, r, r2 = r) {
  const v = b.clone().sub(a), k = put(p, new THREE.CylinderGeometry(r2, r, v.length(), 10), m, o);
  k.position.copy(a).addScaledVector(v, .5); k.quaternion.setFromUnitVectors(V(0, 1, 0), v.normalize()); return k;
}
/** Róg/kolec wzdłuż krzywej, zwężany. */
function horn(p, m, o, pts, r, rings = 0) {
  const c = new THREE.CatmullRomCurve3(pts.map((q) => V(...q))), g = new THREE.TubeGeometry(c, 28, 1, 10), a = g.attributes.position;
  for (let i = 0; i <= 28; i++) { const t = i / 28, q = c.getPointAt(t), s = r * (1 - t * .93) * (1 + rings * Math.sin(t * 40) * (1 - t));
    for (let j = 0; j <= 10; j++) { const n = i * 11 + j; a.setXYZ(n, q.x + (a.getX(n) - q.x) * s, q.y + (a.getY(n) - q.y) * s, q.z + (a.getZ(n) - q.z) * s); } }
  g.computeVertexNormals(); return put(p, g, m, o);
}
function ik(a, b, l0, l1, pole) {
  const d = b.clone().sub(a), L = Math.min(d.length(), (l0 + l1) * .995); d.normalize();
  const x = (l0 * l0 - l1 * l1 + L * L) / (2 * L), h = Math.sqrt(Math.max(l0 * l0 - x * x, 0));
  const n = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  return [a.clone().addScaledVector(d, x).addScaledVector(n, h), a.clone().addScaledVector(d, L)];
}
/** Poszarpana poła: pas kątów a0..a1 (0 = przód), od talii w dół. */
function skirt(p, o, P, y0, len, a0, a1, r0, r1, seed) {
  const nu = 40, nv = 12, v = [], ix = [];
  for (let i = 0; i <= nu; i++) {
    const a = a0 + (a1 - a0) * i / nu, u = i / nu * 7 + seed, tooth = Math.abs((u % 1) - .5) * 2;
    const L = len * (1 - .3 * tooth * (.5 + hash(Math.floor(u) + seed)) - .22 * hash(Math.floor(u) + seed * 3));
    for (let j = 0; j <= nv; j++) {
      const t = j / nv, q = t * t, f = 1.3 * Math.sin(a * 7 + seed) * t;
      const R = r0 + (r1 - r0) * t + f;
      v.push(Math.cos(a) * R * 1.02 + P.sway * q - 4 * q, y0 - L * t + Math.abs(P.sway) * .25 * q, Math.sin(a) * R * 1.1 + P.side * q);
    }
  }
  for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const n = i * (nv + 1) + j, k = n + nv + 1; ix.push(n, k, n + 1, k, k + 1, n + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.setIndex(ix); g.computeVertexNormals();
  return put(p, g, 'coat', o);
}
function topHat(p, x, y, z, rz) {
  const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.set(.12, 0, rz); p.add(g);
  put(g, new THREE.CylinderGeometry(9.6, 9.6, 1.6, 26), 'hat', 60, [0, 0, 0]);
  const c = put(g, new THREE.CylinderGeometry(6.6, 5.6, 11, 20), 'hat', 61, [0, 6, 0]);
  const a = c.geometry.attributes.position; for (let i = 0; i < a.count; i++) if (a.getY(i) > 0) a.setX(i, a.getX(i) + 1.6);   // zgnieciony bok
  c.geometry.computeVertexNormals();
  put(g, new THREE.CylinderGeometry(6.2, 6.1, 2.8, 20), 'cloth', 62, [0, 2.4, 0]);
}
function hand(p, o, w, dir, open) {
  ell(p, 'skin', o, w.toArray(), [4.6, 4.6, 4.2]);
  const side = V(0, 0, 1), up = V().crossVectors(side, dir).normalize();
  for (let i = 0; i < 4; i++) {
    const s = (i - 1.5) * 2.5, sp = open ? s * .55 : 0;
    const a = w.clone().addScaledVector(dir, 2.5).addScaledVector(side, open ? 0 : s).addScaledVector(up, open ? s : 0);
    const b = a.clone().addScaledVector(dir, 5).addScaledVector(up, open ? sp : 1.4), c = b.clone().addScaledVector(dir, 3.8).addScaledVector(up, open ? sp * .5 : 2.6);
    limb(p, 'skin', o, a, b, 1.7, 1.4); bar(p, 'bone', o + 1, b, c, 1.4, .25);
  }
}

function build(P) {
  parts = [];
  const G = new THREE.Group(), pel = V(P.px, 46 + P.py, 0);
  /* tułów */
  const T = new THREE.Group(); T.position.copy(pel); T.rotation.set(P.roll, P.twist, P.lean - .1, 'YXZ'); G.add(T); T.updateMatrix();
  const br = 1 + P.breath * .045;
  ell(T, 'vest', 10, [1, 0, 0], [11, 9, 12.5]);
  ell(T, 'vest', 10, [3, 9, 0], [12.5 * br, 11, 13.5]);
  ell(T, 'coat', 11, [0, 23, 0], [14 * br, 15, 19.5]);
  ell(T, 'coat', 11, [-6, 31, 0], [11, 10, 15]);                       // garb
  ell(T, 'skin', 12, [7.2, 23, 4.6], [9 * br, 8, 7]); ell(T, 'skin', 12, [7.2, 23, -4.6], [9 * br, 8, 7]);   // pierś w rozdarciu
  limb(T, 'skin', 12, V(2, 30, 0), V(11, 37, 0), 9, 6.5);
  for (const s of [1, -1]) {                                            // klapy, lamówka, guziki
    const l = [[9, 33, 7 * s], [14, 24, 10.5 * s], [15, 14, 9 * s], [13.5, 5, 6 * s]].map((q) => V(...q));
    put(T, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(l), 20, 2.6, 8), 'coat', 13);
    put(T, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(l.map((q) => q.clone().add(V(1.6, 0, -2.2 * s)))), 20, .95, 6), 'trim', 14);
    put(T, new THREE.CylinderGeometry(1.6, 1.6, 1.2, 10), 'brass', 15, [15.6, 9, 4.2 * s], [0, 0, Math.PI / 2]);
    put(T, new THREE.CylinderGeometry(1.6, 1.6, 1.2, 10), 'brass', 15, [14.6, 2.5, 3.8 * s], [0, 0, Math.PI / 2]);
  }
  const bl = put(T, new THREE.TorusGeometry(12.8, 1.9, 8, 30), 'hat', 16, [1.5, -1, 0], [Math.PI / 2, 0, 0]); bl.scale.set(1, 1.04, 1);
  put(T, new THREE.BoxGeometry(2, 5.4, 6), 'brass', 17, [14.6, -1, 0]);
  // kołnierzyk i podarty krawat
  put(T, new THREE.CylinderGeometry(7.2, 8, 3.6, 18), 'paper', 18, [10, 34.6, 0], [0, 0, -.5]);
  bar(T, 'cloth', 19, V(16.6, 31.5, 0), V(17.6, 20, .5), 2.3, 3); bar(T, 'cloth', 19, V(17.6, 20, .5), V(17.4, 14, 1.6), 3, .4);
  ell(T, 'cloth', 19, [16.4, 32, 0], [2.4, 2.4, 2.8]);
  // zegarek na dewizce (buja się)
  const W = new THREE.Group(); W.position.set(13.5, 6, 9.5); W.rotation.set(-P.watch * .4, -.65, P.watch - P.lean + .1); T.add(W);
  bar(W, 'brass', 20, V(0, 0, 0), V(0, -9, 0), .8);
  put(W, new THREE.CylinderGeometry(5.3, 5.3, 2.2, 22), 'brass', 21, [1, -13.5, 0], [0, 0, Math.PI / 2]);
  put(W, new THREE.CylinderGeometry(3.9, 3.9, 2.8, 22), 'dial', 22, [1.3, -13.5, 0], [0, 0, Math.PI / 2]);
  bar(W, 'mouth', 23, V(2.9, -13.5, 0), V(2.9, -10.6, 0), .55); bar(W, 'mouth', 23, V(2.9, -13.5, 0), V(2.9, -13.9, 2.2), .55);
  /* głowa */
  const H = new THREE.Group(); H.position.set(15.5, 38.5, 0); H.rotation.set(0, -P.twist * .75 - .12, P.nod - P.lean * .5 + .06); T.add(H);
  ell(H, 'skin', 30, [0, 3.4, 0], [8, 7.6, 7]);
  ell(H, 'skin', 30, [7, 0, 0], [6.6, 4, 4.4]);                         // pysk
  ell(H, 'skin', 31, [5, 5.8, 3], [4.2, 1.7, 3.2], [0, 0, -.25]); ell(H, 'skin', 31, [5, 5.8, -3], [4.2, 1.7, 3.2], [0, 0, -.25]);   // brwi
  for (const s of [1, -1]) {
    ell(H, 'eye', 32, [7, 3.7, 3.7 * s], [1.9, 1.25, 1.6]);
    horn(H, 'bone', 33 + s, [[-1, 7, 5 * s], [-3, 11, 11 * s], [0, 17, 15 * s], [5, 23, 13 * s], [8, 26, 9.5 * s]], 3.3, .12);
    horn(H, 'skin', 36 + s, [[-3, 3, 6 * s], [-7, 4, 11 * s], [-11, 6.5, 14 * s]], 2.4);                                          // uszy
    horn(H, 'bone', 38, [[10.5, -3.4 - P.jaw * 2, 2.6 * s], [11.6, -.8 - P.jaw * 2, 3.1 * s], [11.4, 2 - P.jaw * 2, 2.9 * s]], 1.15);
  }
  const J = new THREE.Group(); J.position.set(0, -2, 0); J.rotation.z = -.14 - P.jaw * .42; H.add(J);
  ell(J, 'skin', 39, [5.6, -2.6, 0], [6.6, 2.7, 4]);
  ell(H, 'mouth', 40, [6, -3.1, 0], [6, 1.6 + P.jaw * 1.6, 3.7]);
  horn(J, 'bone', 41, [[9, -4, 0], [11, -8, 0], [9.5, -12, 0]], 1.8);        // kozia bródka z kości
  if (P.hat) topHat(G, ...P.hat); else topHat(H, -1.8, 11.2, .5, .2);
  G.updateMatrixWorld(true);
  /* ręce */
  const mw = T.matrixWorld;
  for (const [s, tgt, o] of [[1, P.hr, 70], [-1, P.hl, 90]]) {
    const sh = V(1, 30 + P.breath, 20.5 * s).applyMatrix4(mw);
    const [el, wr] = ik(sh, V(...tgt), 21, 21, s > 0 && tgt[1] > 75 ? V(-.5, -.1, 1) : V(-1, -.25, .55 * s));
    ell(G, 'coat', o, sh.toArray(), [9.6, 9.2, 9]);
    const mid = sh.clone().lerp(el, .72);
    limb(G, 'coat', o, sh, mid, 8.6, 7, 1); limb(G, 'skin', o + 2, sh, el, 6.5, 5, 1.4, .5);
    for (let k = 0; k < 7; k++) {                                        // strzępy rękawa
      const d = el.clone().sub(sh).normalize(), a = V(0, 0, 1).cross(d).normalize(), b = d.clone().cross(a), t = k / 7 * TAU;
      const q = mid.clone().addScaledVector(a, Math.cos(t) * 5.6).addScaledVector(b, Math.sin(t) * 5.6);
      bar(G, 'coat', o, q, q.clone().addScaledVector(d, 4 + 4 * hash(k + o)), 2.4, .3);
    }
    limb(G, 'skin', o + 3, el, wr, 5.4, 4, 2.3, .32);
    const d = wr.clone().sub(el).normalize();
    bar(G, 'paper', o + 4, wr.clone().addScaledVector(d, -6), wr.clone().addScaledVector(d, -1.5), 5, 5.4);     // mankiet bez koszuli
    put(G, new THREE.SphereGeometry(1.2, 8, 6), 'brass', o + 5, wr.clone().addScaledVector(d, -3.5).add(V(2, 0, 5 * s)).toArray());
    // epolet
    const E = new THREE.Group(); E.position.copy(sh).add(V(0, 6.6, 1.5 * s)); E.rotation.set(.32 * s, 0, P.lean); G.add(E);
    ell(E, 'brass', o + 6, [0, 0, 0], [6.6, 2.2, 6.2]);
    for (let k = 0; k < 7; k++) { const t = (k / 6 - .5) * 2.5; bar(E, 'brass', o + 6, V(Math.sin(t) * 6, 0, Math.cos(t) * 6 * s), V(Math.sin(t) * 7, -4.6, Math.cos(t) * 7 * s), 1.15, .7); }
    if (s > 0) {
      hand(G, o + 8, wr, P.open ? d : V(.35, -.94, 0).normalize(), P.open);
      if (P.orb) { const c = wr.clone().addScaledVector(d, 11 + 3 * P.orb); ell(G, 'orb', 110, c.toArray(), [8 * P.orb, 8 * P.orb, 8 * P.orb]); G.userData.orb = c; }
      if (P.sigil) {                                                     // krąg zaklęcia przed dłonią
        const Q = new THREE.Group(); Q.position.copy(wr).addScaledVector(d, 15); Q.quaternion.setFromUnitVectors(V(0, 0, 1), V(1, 0, .55).normalize()); G.add(Q);
        const R = 14 * P.sigil; put(Q, new THREE.TorusGeometry(R, .9, 6, 48), 'orb', 111); put(Q, new THREE.TorusGeometry(R * .74, .6, 6, 40), 'orb', 112);
        for (let k = 0; k < 8; k++) { const a = k / 8 * TAU + P.sigil * 2; bar(Q, 'orb', 113, V(Math.cos(a) * R * .74, Math.sin(a) * R * .74, 0), V(Math.cos(a) * R * 1.12, Math.sin(a) * R * 1.12, 0), .9, .3); }
      }
    } else {                                                             // księga zmian w lewej ręce
      hand(G, o + 8, wr, V(.8, .3, 0).normalize(), 0);
      const B = new THREE.Group(); B.position.copy(wr).add(V(6, 6, 3)); B.rotation.set(0, -.7, 0); G.add(B);
      put(B, new THREE.BoxGeometry(2, 20, 15), 'hat', 104, [-1.2, 0, 0]); put(B, new THREE.BoxGeometry(1.4, 17.5, 12.6), 'paper', 105, [.5, -.6, 0]);
      put(B, new THREE.BoxGeometry(2.4, 3, 6), 'brass', 106, [.8, 9.2, 0]);
      for (let k = 0; k < 4; k++) put(B, new THREE.BoxGeometry(.6, 1, k === 3 ? 5 : 9), 'mouth', 107, [1.4, 5 - k * 3.1, k === 3 ? -2 : 0]);
    }
  }
  /* nogi */
  for (const [s, f, toe, o] of [[1, P.fr, P.toeR, 120], [-1, P.fl, P.toeL, 135]]) {
    const hip = pel.clone().add(V(0, -3, 7.5 * s)), [kn, an] = ik(hip, V(f[0], f[1] + 3, f[2]), 22, 21, V(1, 0, .25 * s));
    limb(G, 'vest', o, hip, kn, 8.8, 6, .8, .3); limb(G, 'skin', o + 1, kn, an, 5, 3.5, 1.7, .3);
    for (let k = 0; k < 6; k++) { const t = k / 6 * TAU, d = an.clone().sub(kn).normalize(), q = kn.clone().add(V(Math.cos(t) * 4.6, 0, Math.sin(t) * 4.6)); bar(G, 'vest', o, q, q.clone().addScaledVector(d, 5 + 5 * hash(k + o)), 2.8, .3); }
    const F = new THREE.Group(); F.position.set(an.x, an.y - 3, an.z); F.rotation.set(0, -.12 * s, toe); G.add(F);
    ell(F, 'skin', o + 2, [2, .6, 0], [6.5, 3.6, 4.6]);
    for (const z of [-2.7, 0, 2.7]) horn(F, 'bone', o + 3, [[6, .2, z], [9, .2, z * 1.25], [11.6, -2.6, z * 1.35]], 1.75);
  }
  /* poły surduta: tył i boki, przód rozcięty */
  const Sk = new THREE.Group(); Sk.position.copy(pel); Sk.rotation.y = P.twist * .4; G.add(Sk);
  const len = Math.min(36, pel.y - 4);
  skirt(Sk, 50, P, 1, len, .95, Math.PI - .08, 13.6, 18, 1.3); skirt(Sk, 51, P, 1, len, Math.PI + .08, TAU - .95, 13.6, 18, 4.1);
  // pęk kluczy
  put(Sk, new THREE.TorusGeometry(2.6, .7, 6, 14), 'brass', 24, [5, -5, 15.5], [0, .4, 0]);
  for (const k of [-1, 0, 1]) bar(Sk, 'brass', 25, V(5 + k * .8, -7, 16), V(5 + k * 2.6 + P.watch * 2, -14, 17), .9);
  return G;
}

/* ---------- materiały i przebiegi ---------- */
const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
const flat = (u) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { a: { value: new THREE.Vector2(u.m, u.o) } },
  vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: 'uniform vec2 a;varying float z;void main(){gl_FragColor=vec4(a.x/255.,a.y/255.,clamp((z+210.)/120.,0.,1.),1.);}' });
const lam = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
lam.onBeforeCompile = (s) => {
  s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position;');
  s.fragmentShader = `varying vec3 vq;${NOISE}\n` + s.fragmentShader.replace('#include <color_fragment>', '#include <color_fragment>\ndiffuseColor.rgb*=.68+.42*vn(vq*.33+3.)+.24*vn(vq*.9+9.);');
};
let r;
export function render(strip, i) {
  const P = pose(strip, i);
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.setSize(N * S, N * S); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  }
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 320), pit = .1, at = V(0, 57.5, 0);
  cam.position.set(0, Math.sin(pit), Math.cos(pit)).multiplyScalar(150).add(at); cam.lookAt(at); cam.zoom = .96; cam.updateProjectionMatrix();
  const G = build(P), out = {}, sc = new THREE.Scene(); G.rotation.y = -.62; G.position.x = -5; sc.add(G);   // 3/4 w prawo, twarzą lekko do widza
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const p of parts) p.material = flat(p.userData); snap('id');
  const flats = parts.map((p) => p.material);
  for (const p of parts) { p.material = lam; p.castShadow = p.userData.m !== M.orb; p.receiveShadow = true; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.5); sun.position.set(-80, 135, 95); sun.target.position.set(0, 45, 0);
  Object.assign(sun.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .6; sun.castShadow = true;
  const sky = new THREE.HemisphereLight(0xffffff, 0x333333, .95);
  sc.add(sun, sun.target, sky); snap('lit'); sc.remove(sun, sky);
  const back = new THREE.DirectionalLight(0xffffff, 1.1); back.position.set(110, 25, -35); sc.add(back);                                     // czerwona kontra z prawej
  let pl; if (G.userData.orb) { G.updateMatrixWorld(true); pl = new THREE.PointLight(0xffffff, 900 * P.orb, 75, 1.7); pl.position.copy(G.userData.orb).applyMatrix4(G.matrixWorld).add(V(0, 0, 9)); sc.add(pl); }
  snap('glow');
  sun.shadow.map?.dispose(); flats.forEach((m) => m.dispose()); sc.traverse((o) => o.geometry?.dispose());
  return out;
}
