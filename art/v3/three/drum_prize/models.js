// Bryły pokazu: od 29.12.2026 te same co w dokładnych symbolach bębna (ikony/G3/g3.js) i automatu (ikony/G1/g1.js),
// 2 jednostki = 1 komórka symbolu. Serce w imadle to dawna waluta (skórka `blood`) – bryły bez zmian.
import * as K from './prizekit.js';
import { Icon, RAMP } from '/kit.js';
import { ICONS as G3, Cells, goldWatch, skull as skullG3, WATCH } from '/g3.js';
import { ICONS as G1, capsule } from '/g1.js';
import { ICONS as COIN } from '/coin.js';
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
export const coin = (parent, size) => {  // lecąca moneta: jaśniejsza, bo obraca się bokiem do światła
  const g = icon(parent, COIN.coin, size).g;
  g.traverse((m) => { if (m.isMesh) m.material.uniforms.tone.value *= 1.25; });
  return g;
};
/** Stos monet z bębna: leżące osobno i stojąca na wierzchu. */
export function pile(parent) {
  const r = icon(parent, G3.big_coin, 2 * 22 / 1.08), list = [...r.root.children[0].children];
  return { g: r.g, lying: list.slice(0, 9), top: list[9] };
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
  const li = K.newPart(), lo = K.newPart();
  const shell = (p, h, y, z, id, up) => {
    const m = P('leather', id, 0.85), t = 3, dark = P('red', id, 0.35);
    add(p, box(W, h, t, 1.2), m, 0, y, z + D / 2 - t / 2);
    add(p, box(W, h, t, 1), m, 0, y, z - D / 2 + t / 2);
    for (const q of [-1, 1]) add(p, box(t, h, D, 1), m, q * (W / 2 - t / 2), y, z);
    add(p, box(W, t, D, 1.2), m, 0, y + (up ? 1 : -1) * (h / 2 - t / 2), z);
    add(p, box(W - 6, 1, D - 4, 0.3), dark, 0, y + (up ? 1 : -1) * (h / 2 - t - 1), z);
    for (let i = 0; i < 25; i++) add(p, box(1.7, 0.75, 1, 0.1), P('cloth', id, 1), (i - 12) * 3, y + (up ? 1 : -1) * (h / 2 - 4), z + D / 2);
    for (const q of [-1, 1]) {
      const v = up ? 1 : -1, cn = new THREE.Shape([[0.6, 0.6], [-8.4, 0.6], [-7.2, -3], [-3.2, -6.8], [0.6, -8.4]].map(([a, e]) => new THREE.Vector2(q * a, v * e))), ci = K.newPart();
      add(p, new THREE.ExtrudeGeometry(cn, { depth: 1.6, bevelEnabled: true, bevelSize: 0.5, bevelThickness: 0.6, bevelSegments: 3 }), P('bone', ci), q * W / 2, y + v * h / 2, z + D / 2);
      add(p, ball(0.95), P('cloth', ci, 0.6), q * (W / 2 - 2.6), y + v * (h / 2 - 2.6), z + D / 2 + 2.4);
      if (!up) for (const e of [-1.5, -5.5]) add(p, ball(0.8), P('ink', K.newPart()), q * 23, y + e, z + D / 2 + 2.2);
      add(p, box(6.4, h - 0.5, 3, 1), P('cloth', K.newPart(), 1.1), q * 23, y, z + D / 2 + 0.6);
    }
  };
  shell(low, 22, 0, 0, lo, false);
  shell(lid, 20, 10, D / 2, li, true);
  for (const [p, x0, y0, x1, y1, z] of [[low, -17, 4, -14, -2, D / 2], [low, 29, 7, 33, 2, D / 2], [lid, 15, 14, 17, 9, D], [lid, -34, 13, -31, 8, D]]) {  // zadrapania
    const m = add(p, box(0.7, Math.hypot(x1 - x0, y1 - y0), 0.6, 0.1), P('red', p === low ? lo : li, 0.8), (x0 + x1) / 2, (y0 + y1) / 2, z + 0.2);
    m.rotation.z = Math.atan2(x0 - x1, y0 - y1) * -1;
  }
  const hd = P('steel', K.newPart(), 1.2);
  add(lid, tube([[-13, 19, D / 2], [-13, 28, D / 2], [-8, 31, D / 2], [8, 31, D / 2], [13, 28, D / 2], [13, 19, D / 2]], () => 2.4, 40, 12), hd);
  const clasps = [-1, 1].map((q) => {
    const c = grp(low, q * 23, 11, D / 2 + 2), id = K.newPart();
    add(c, box(10.4, 10.8, 4, 1.2), P('bone', id));
    add(c, box(6.4, 6.4, 1, 0.3), P('ink', id), 0, 0, 2);
    add(c, box(1.8, 4.4, 1, 0.2), P('bone', id, 1.2), 0, 1.4, 2.6);
    return c;
  });
  const plate = add(low, new THREE.CylinderGeometry(14.2, 14.2, 1.4, 48), P('ink', K.newPart()), 0, 8, D / 2 + 1.6);
  plate.rotation.x = Math.PI / 2;
  const sk = skull(low, 0.64);  // klamra zostaje na dolnej połowie
  sk.g.position.set(0, 10, D / 2 + 2);
  const glow = add(low, box(W - 7, 1, D - 6, 0.2), mat('G', K.newPart(), { flat: true }), 0, 10, 0);
  return { g, low, lid, sk, clasps, glow };
}

/** Złoty zegarek z bębna (goldWatch): wskazówki osobno, koperta na zawiasie, tarcza do błysku. */
export function watch(parent) {
  const w = cells(parent, (c) => goldWatch(c, true), {}, ...WATCH), g = w.g, id = K.newPart();
  let disc, lid;
  g.traverse((m) => { if (m.isMesh && RAMP[m.userData.ramp] === 'paper') disc = m; if (m.isMesh && m.userData.part === 6) lid = m.parent;
    if (m.isMesh && RAMP[m.userData.ramp] === 'gold') m.material.uniforms.tone.value *= 0.74; });  // w powiększeniu rant ma być złoty, nie kościany
  const hand = (len, wd, ramp, z, spade) => {
    const h = grp(g, 0, 0, z), s = new THREE.Shape([[-wd * 0.4, -3], [wd * 0.4, -3], [wd * 0.45, len * 0.6], [wd * spade, len * 0.72], [0.15, len], [-0.15, len],
      [-wd * spade, len * 0.72], [-wd * 0.45, len * 0.6]].map((p) => new THREE.Vector2(...p)));
    add(h, new THREE.ExtrudeGeometry(s, { depth: 0.3, bevelEnabled: false }), P(ramp, id));
    return h;
  };
  const hands = [hand(9.6, 2.2, 'ink', 6.4, 0.95), hand(13.4, 1.7, 'ink', 6.9, 0.95), hand(14, 0.9, 'red', 7.4, 0.5)];
  add(g, ball(2), P('red', id, 1), 0, 0, 7.4).scale.z = 0.4;
  return { g, hands, disc, lid };
}
export function chain(parent, n, step = 6.4) {  // ogniwa w górę od (0,0)
  const links = [];
  for (let i = 0; i < n; i++) {
    const l = add(parent, new THREE.TorusGeometry(3, 1.25, 10, 20), P('gold', K.newPart()), 0, i * step, 0);
    l.scale.set(1, 1.35, 1);
    l.rotation.y = i % 2 ? 1.25 : 0.15;
    links.push(l);
  }
  return links;
}

/** Złapany demon: kapsuła symbolu (ikony/G1/g1.js) z pozami, dym i krople z ruch.js; `size` – jednostki pokazu na jednostkę bryły. */
export function trapped(parent, size) {
  let cap;
  const r = icon(parent, (k) => { cap = capsule(k); }, size, { green: 'fluid', paper: 'fluid_hot', steel: 'iron', cloth: 'beast', wood: 'eye', glass: 'shine', dark: 'hollow' });
  const smoke = K.newPart(), pool = (n, m) => Array.from({ length: n }, () => add(r.root, ball(1, 14), m));
  const puffs = pool(18, P('smoke', smoke)), drops = pool(34, P('fluid_hot', K.newPart()));
  return { g: r.g, at(p) {
    cap.pose(p);
    puffs.forEach((m, i) => { const q = p.puffs?.[i]; m.visible = !!q; if (q) { m.position.set(q[0], q[1], 0.3); m.scale.setScalar(q[2]); } });
    drops.forEach((m, i) => { const q = p.drops?.[i]; m.visible = !!q; if (q) { m.position.set(q[0], q[1], 1.1); m.scale.set(q[2] / Math.sqrt(q[3]), q[2] * q[3], q[2]); m.rotation.z = q[4]; } });
  } };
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
