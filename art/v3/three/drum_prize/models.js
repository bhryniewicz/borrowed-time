// Bryły pokazu: od 29.12.2026 te same co w dokładnych symbolach bębna (ikony/G3/g3.js) i automatu (ikony/G1/g1.js),
// 2 jednostki = 1 komórka symbolu. Serce w imadle to dawna waluta (skórka `blood`) – bryły bez zmian.
import * as K from './prizekit.js';
import { Icon, RAMP } from '/kit.js';
import { ICONS as G3, Cells, skull as skullG3 } from '/g3.js';
import { ICONS as G1 } from '/g1.js';
const { THREE, add, grp, mat, box, ball, cyl, tube, sculpt, ell, rbox, sm } = K;

const P = K.paint;
/** Ikona z ikony/… jako grupa sceny: 1 jednostka ikony (−1…1) = `size` jednostek pokazu. */
function icon(parent, make, size, ramps) {
  const k = new Icon(), holder = grp(parent);
  make(k, THREE);
  K.adopt(k.root, ramps, RAMP);
  k.root.scale.multiplyScalar(size);
  holder.add(k.root);
  return { g: holder, root: k.root };
}
const cells = (parent, make, ramps, cx = 0, cy = 0) => {  // scena rysowana w komórkach symbolu, środek (cx, cy)
  let c;
  const r = icon(parent, (k) => { c = new Cells(k, cx, cy, 1.08); make(c); }, 2, ramps);
  return { ...r, c };
};

export const JAW = -11.5;
export function skull(parent, k = 1, brow = false) {
  const s = icon(parent, (q) => skullG3(new Cells(q, 0, 0, 1.08), 0, 0, 0, 40, brow), 1, { green: 'ember' });
  const g = s.g, jaw = grp(g, 0, JAW, -4), all = [];
  s.root.traverse((m) => { if (m.isMesh) all.push(m); });
  for (const m of all) {
    if (m.userData.part === 22) jaw.attach(m);
    else if (RAMP[m.userData.ramp] === 'green') m.removeFromParent();
  }
  const dark = K.newPart(), low = K.newPart();
  add(g, box(17, 14, 5, 2), P('ink', dark), 0, -18, 6);
  for (let i = 0; i < 4; i++) add(jaw, box(3, 4.4, 2, 0.6), P('bone', low), (i - 1.5) * 3.9, -6.2, 17.4);
  const eyes = [-1, 1].map((q) => add(g, ball(1), mat('R', K.newPart(), { flat: true }), q * 8.8, -1.4, 16.2));
  eyes.forEach((e) => e.scale.set(2.3, 2.3, 2.3));
  g.scale.setScalar(k);
  return { g, jaw, eyes };
}
export const ghost = (parent, size) => icon(parent, G1.soul, size, { green: 'ghost' }).g;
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

export function boss(parent) {
  const g = grp(parent), head = grp(g, 0, 8, 6);
  const s = icon(g, G3.jackpot, 2 * 22 / 1.08, { green: 'ember' }), all = [];
  s.g.position.y = 6;  // garnitur na miejscu z symbolu; głowa na własnym zawiasie
  g.updateWorldMatrix(true, true);
  s.root.traverse((m) => { if (m.isMesh) all.push(m); });
  for (const m of all) {
    const p = m.userData.part;
    if (p >= 20 && p < 23) m.removeFromParent();
    else if (p === 2 || p >= 23) head.attach(m);
  }
  const sk = skull(head, 0.94, true);
  sk.g.position.set(0, 0, 10);
  return { g, head, sk };
}
