// Bryły symboli bębna (2 jednostki = 1 komórka symbolu z art/v3/gen_drum_symbols.py).
import * as K from './kit.js';
const { THREE, add, grp, mat, box, ball, cyl, tube, sculpt, ell, rbox, sm } = K;

export const JAW = -11.5;
export function skull(parent, k = 1) {
  const g = grp(parent), id = K.newPart(), bone = mat(K.BONE, id), hole = mat(K.BLACK, id);
  const f = (x, y, z) => {
    x = Math.abs(x);
    let d = sm(ell(x, y, z, [0, 6, -2], [20, 15.5, 18]), ell(x, y, z, [12, -4, 6], [7, 5, 8]), 4);
    d = sm(d, rbox(x, y, z, [0, -9, 5], [10.5, 5.5, 8], 3), 4);
    d = Math.max(d, -ell(x, y, z, [8.6, -1, 18], [5.4, 5, 9]));
    return Math.max(d, -ell(x, y, z, [0, -7, 18], [2.2, 3.6, 7]));
  };
  add(g, sculpt(f, [-23, -17, -23], [23, 24, 20]), bone);
  for (const q of [-1, 1]) add(g, ball(1), hole, q * 8.6, -1, 9.2).scale.set(5.8, 5.4, 5.6);
  add(g, ball(1), hole, 0, -7, 11).scale.set(2.6, 3.8, 3);
  for (let i = 0; i < 6; i++) add(g, box(2.6, 7, 3, 0.8), bone, (i - 2.5) * 3.4, -16, 14.4 - Math.abs(i - 2.5) * 0.7);
  add(g, box(19, 5, 4, 1), hole, 0, -15.5, 8.4);
  const jaw = grp(g, 0, JAW, -4);
  add(jaw, sculpt((x, y, z) => Math.max(rbox(x, y, z, [0, -11, 8], [11, 4, 9], 3), -rbox(x, y, z, [0, -7, 4], [7, 4, 8], 2)),
    [-14, -17, -4], [14, -5, 20]), bone);
  for (let i = 0; i < 5; i++) add(jaw, box(2.6, 4, 3, 0.8), bone, (i - 2) * 3.4, -7, 14 - Math.abs(i - 2) * 0.8);
  add(g, box(18, 16, 6, 2), hole, 0, -17, 1);
  const eyes = [-1, 1].map((q) => add(g, ball(1), mat('R', id, { flat: true }), q * 8.6, -1, 13.4));
  eyes.forEach((e) => e.scale.set(2.3, 2.3, 2.3));
  g.scale.setScalar(k);
  return { g, jaw, eyes, bone };
}

export const heartF = (x, y, z) => {
  let d = sm(ell(x, y, z, [-8, 7, 0], [12, 12, 11]), ell(x, y, z, [8, 7, 0], [12, 12, 11]), 3);
  d = sm(d, ell(x, y, z, [0, -4, 0], [14.5, 12, 11]), 6);
  d = sm(d, ell(x, y, z, [0.5, -14, 0], [8, 9, 7.5]), 7);
  return sm(d, ell(x, y, z, [1, -22, 0], [3, 5, 3]), 6);
};

export function vise(parent) {
  const g = grp(parent), jaws = [];
  const rail = add(g, box(74, 9, 26, 4), mat('WWAaafF'), -3, -29, 0);
  for (const q of [-1, 1]) {
    const j = grp(g, q * 27 + 1, -3, 0), id = K.newPart();
    add(j, box(15, 45, 26, 6), mat(K.STEELB, id));
    for (let i = 0; i < 7; i++) add(j, box(3, 3.6, 26, 0.6), mat(K.STEEL, id), -q * 8, 17 - i * 6, 0);
    add(j, box(4.4, 4.4, 2, 0.4), mat(K.BLACK, id), 0, 0, 12.6);
    jaws.push(j);
  }
  const screw = grp(jaws[1], 7, 0, 0), sid = K.newPart(), st = mat(K.STEEL, sid);
  add(screw, cyl(3.8, 24), st, 12).rotation.z = Math.PI / 2;
  for (let i = 0; i < 4; i++) add(screw, cyl(4.3, 1.2), mat('V', sid), 5 + i * 5).rotation.z = Math.PI / 2;
  const bar = grp(screw, 24, 0, 0), hb = mat(K.STEELB);
  add(bar, cyl(2.8, 34), hb);
  for (const q of [-1, 1]) add(bar, ball(3.8), hb, 0, q * 17, 0);
  return { g, rail, jaws, bar, screw };
}

export function heart(parent) {
  const g = grp(parent, 0, 3, 0), geo = sculpt(heartF, [-24, -30, -15], [24, 23, 15]);
  const id = K.newPart(), red = mat(K.RED, id), whole = grp(g);
  add(whole, geo, red);
  const t1 = tube([[-4, 14, 0], [-5, 22, 1], [-3, 29, 0]], (u) => 4.6 - u * 0.4, 16, 16);
  const t2 = tube([[4, 14, 0], [6, 21, 0], [12, 27, 0]], (u) => 4 - u * 0.6, 16, 16);
  const tm = mat(K.RED), tubes = grp(g);
  add(tubes, t1, tm); add(tubes, t2, tm);
  add(tubes, cyl(3, 0.6), mat('S', K.newPart(), { flat: true }), -3, 29, 0);
  const vein = (pts, r, k) => add(whole, tube(pts.map(([x, y]) => [x, y, K.front(heartF, x, y) - 0.2]), () => r, 30, 8), mat(k, id, { flat: true }));
  vein([[0, 14], [-3, 4], [1, -4], [-2, -14]], 1.1, 'D');
  vein([[-2, 2], [-10, -4], [-11, -8]], 0.9, 'D');
  vein([[1, -3], [8, -9], [6, -15]], 0.9, 'S');
  const shine = grp(whole);
  add(shine, ball(1, 10), mat('B', id, { flat: true }), -12, 12, 8.6).scale.set(3.4, 2.2, 2);
  // dwie połówki po pęknięciu
  const halves = [1, -1].map((q) => {
    const h = grp(g), n = new THREE.Vector4(q, 0.12 * q, 0, 0.5);
    add(h, geo, mat(K.RED, K.newPart(), { clip: n, inner: 'S' }));
    h.visible = false;
    return h;
  });
  return { g, whole, tubes, halves, red };
}

export function briefcase(parent) {
  const g = grp(parent), D = 28, W = 84;
  const low = grp(g, 0, -8, 0), lid = grp(g, 0, 3, -D / 2);  // oś zawiasu z tyłu
  const li = K.newPart(), lo = K.newPart(), str = mat(K.STEELB);
  const shell = (p, h, y, z, id, up) => {
    const m = mat(K.LEATHER, id), t = 3, dark = mat('SD', id);
    add(p, box(W, h, t, 1.2), m, 0, y, z + D / 2 - t / 2);
    add(p, box(W, h, t, 1), m, 0, y, z - D / 2 + t / 2);
    for (const q of [-1, 1]) add(p, box(t, h, D, 1), m, q * (W / 2 - t / 2), y, z);
    add(p, box(W, t, D, 1.2), m, 0, y + (up ? 1 : -1) * (h / 2 - t / 2), z);
    add(p, box(W - 6, 1, D - 4, 0.3), dark, 0, y + (up ? 1 : -1) * (h / 2 - t - 1), z);
    for (let i = 0; i < 19; i++) add(p, box(1.8, 1.8, 1, 0.2), mat('F', id, { flat: true }), (i - 9) * 4.2, y + (up ? 1 : -1) * (h / 2 - 4), z + D / 2);
    for (const q of [-1, 1]) {
      const c = mat(K.BONE);
      add(p, box(9, 9, 4, 1.5), c, q * (W / 2 - 4), y + (up ? 1 : -1) * (h / 2 - 4), z + D / 2 - 1);
      add(p, box(6, h - 0.5, 3, 1), mat(K.CLOTH), q * 23, y, z + D / 2 + 0.6);
    }
  };
  shell(low, 22, 0, 0, lo, false);
  shell(lid, 20, 10, D / 2, li, true);
  const hd = mat(K.STEELB);
  add(lid, tube([[-13, 19, D / 2], [-13, 28, D / 2], [-8, 31, D / 2], [8, 31, D / 2], [13, 28, D / 2], [13, 19, D / 2]], () => 2.4, 40, 12), hd);
  const clasps = [-1, 1].map((q) => {
    const c = grp(low, q * 23, 11, D / 2 + 2), id = K.newPart();
    add(c, box(11, 11, 4, 1), mat(K.BONE, id));
    add(c, box(6.4, 6.4, 1, 0.3), mat('V', id, { flat: true }), 0, 0, 2);
    add(c, box(2.4, 2.4, 1, 0.2), mat('B', id, { flat: true }), 0, 0, 2.6);
    return c;
  });
  const sk = skull(low, 0.64);  // klamra zostaje na dolnej połowie
  sk.g.position.set(0, 10, D / 2 + 2);
  const glow = add(low, box(W - 7, 1, D - 6, 0.2), mat('G', K.newPart(), { flat: true }), 0, 10, 0);
  return { g, low, lid, sk, clasps, glow };
}

export function watch(parent) {
  const g = grp(parent), st = mat(K.STEELB), id = K.newPart();
  add(g, cyl(23, 9, 56), mat(K.STEELB, id)).rotation.x = Math.PI / 2;
  add(g, new THREE.TorusGeometry(21.2, 3.2, 16, 64), mat(K.STEELB, id), 0, 0, 4);
  add(g, new THREE.TorusGeometry(18, 1.1, 8, 64), mat('V', id, { flat: true }), 0, 0, 5.8);
  const face = K.decal(48, 48, (s) => {
    for (let i = 0; i < 12; i++) {
      const a = i / 12 * 6.2832, big = i % 3 === 0;
      for (let r = big ? 18 : 20.5; r < 22.5; r += 0.5) for (const e of big ? [0, 0.9] : [0])
        s(23.5 + Math.sin(a) * r + Math.cos(a) * e, 23.5 - Math.cos(a) * r - Math.sin(a) * e, big ? 'D' : 'F');
    }
    K.line(s, 34, 8, 38, 14, 'F'); K.line(s, 38, 14, 35, 18, 'F'); K.line(s, 35, 18, 40, 23, 'f');
  });
  const disc = add(g, new THREE.CircleGeometry(17.6, 48), mat('bBBB', id, { map: face }), 0, 0, 5.2);
  const hand = (len, w, k, z) => {
    const h = grp(g, 0, 0, z);
    add(h, box(w, len, 0.8, 0.2), mat(k, id, { flat: true }), 0, len / 2 - 2, 0);
    return h;
  };
  const hands = [hand(10, 2.6, 'V', 6.4), hand(15, 2, 'V', 7), hand(16, 1.2, 'r', 7.6)];
  add(g, cyl(2.4, 1.6, 20), mat('V', id, { flat: true }), 0, 0, 8).rotation.x = Math.PI / 2;
  add(g, box(9, 7, 7, 1.6), st, 0, 26, 0);
  add(g, new THREE.TorusGeometry(5.2, 1.9, 12, 28), mat(K.STEELB), 0, 32.5, 0);
  return { g, hands, disc };
}
export function chain(parent, n, step = 6.4) {  // ogniwa w górę od (0,0)
  const links = [];
  for (let i = 0; i < n; i++) {
    const l = add(parent, new THREE.TorusGeometry(3, 1.25, 10, 20), mat(i % 2 ? K.CLOTH : K.STEELB), 0, i * step, 0);
    l.scale.set(1, 1.35, 1);
    l.rotation.y = i % 2 ? 1.25 : 0.15;
    links.push(l);
  }
  return links;
}

export function boss(parent) {
  const g = grp(parent), head = grp(g, 0, 8, 6), sk = skull(head, 1.12);
  const horn = mat('WAaafFb');
  for (const q of [-1, 1]) {
    add(head, tube([[q * 15, 9, -4], [q * 26, 9, -3], [q * 35, 15, 2], [q * 38, 25, 5], [q * 36, 36, 6]],
      (u) => (1 - u) ** 0.75 * 7.2 * (1 + 0.10 * Math.sin(u * 46)) + 0.3, 70, 16), q > 0 ? horn : mat('WAaafFb'));
    const br = add(head, box(13, 4, 5, 1), mat('V', K.newPart(), { flat: true }), q * 9.5, 7.2, 17.6);
    br.rotation.z = q * 0.42;
    br.rotation.y = q * 0.3;
  }
  const suit = mat(K.DARK), collar = K.newPart();
  add(g, sculpt((x, y, z) => sm(rbox(x, y, z, [0, -30, 0], [37, 8, 10], 7), ell(x, y, z, [0, -22, 0], [18, 9, 9]), 6),
    [-41, -42, -14], [41, -10, 14]), suit);
  for (const q of [-1, 1]) {
    const c = add(g, box(17, 8, 3, 1), mat(q < 0 ? K.BONE : 'ffFbb', collar), q * 8.5, -19, 13);
    c.rotation.z = -q * 0.75;
    const l = add(g, box(7, 24, 2, 0.8), mat('WAAa'), q * 16, -27, 11);
    l.rotation.z = q * 0.5;
  }
  const tie = grp(g, 0, -20, 15), tm = mat(K.RED);
  add(tie, box(8, 6, 4, 1.5), tm);
  add(tie, sculpt((x, y, z) => rbox(x, y, z, [0, -9, 0], [3 - 0.22 * (y + 2), 8, 1.4], 1), [-8, -18, -3], [8, 0, 3]), mat(K.RED));
  return { g, head, sk, tie };
}

export function knife(parent) {  // ostrze w dół (0,0 = czubek)
  const g = grp(parent), bl = K.newPart(), s = new THREE.Shape();
  s.moveTo(0, 0); s.lineTo(6, 12); s.lineTo(6, 30); s.lineTo(-4, 30); s.lineTo(-4, 9);
  const geo = new THREE.ExtrudeGeometry(s, { depth: 1.6, bevelEnabled: true, bevelThickness: 1.4, bevelSize: 1.2, bevelSegments: 1 });
  add(g, geo, mat('aFbBB', bl), 0, 0, -0.8);
  add(g, box(1.6, 18, 1, 0.2), mat('F', bl, { flat: true }), 1.5, 19, 2.3);
  add(g, box(20, 4.4, 6, 1.6), mat(K.STEELB), 1, 32, 0);
  add(g, sculpt((x, y, z) => ell(x, y, z, [0, 0, 0], [4.4, 11, 4]), [-6, -13, -6], [6, 13, 6]), mat(K.RED), 1, 43, 0);
  add(g, ball(4.4), mat(K.BONE), 1, 54, 0);
  return g;
}
