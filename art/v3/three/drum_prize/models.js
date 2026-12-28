// Bryły pokazu: od 29.12.2026 te same co w dokładnych symbolach bębna (ikony/G3/g3.js) i automatu (ikony/G1/g1.js),
// 2 jednostki = 1 komórka symbolu. Serce w imadle to dawna waluta (skórka `blood`) – bryły bez zmian.
import * as K from './prizekit.js';
import { Icon, RAMP } from '/kit.js';
import { ICONS as G3, Cells, goldWatch, skull as skullG3, WATCH } from '/g3.js';
import { ICONS as G1 } from '/g1.js';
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

/** Dłoń Ocalonego: płaszczyzna YZ, palce w górę, kciuk ku widzowi (+z), grzbiet na zewnątrz (strona `q`); wewnętrzna strona x = 0. */
export function hand(parent, q) {
  const g = grp(parent), id = K.newPart(), skin = () => { const m = P('bone', id, 0.96); m.uniforms.gain.value = 0.07; return m; },  // wnętrze dłoni nie wpada w czerń
    m = (f) => (x, y, z) => f(x * q, y, z);
  const capF = (a, b, r0, r1) => (x, y, z) => {
    const d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], v = [x - a[0], y - a[1], z - a[2]];
    const u = K.clamp((v[0] * d[0] + v[1] * d[1] + v[2] * d[2]) / (d[0] ** 2 + d[1] ** 2 + d[2] ** 2));
    return Math.hypot(v[0] - d[0] * u, v[1] - d[1] * u, v[2] - d[2] * u) - K.lerp(r0, r1, u);
  };
  const lay = [[11.6, 33, 4.0, 14], [3.9, 38, 4.2, 16], [-3.7, 34.5, 4.0, 14.5], [-10.8, 26, 3.4, 11.5]];  // z, długość, promień, wysokość kostki
  const wrist = capF([5.5, -14, -1], [6, -40, -2], 8.2, 8.6), heel = capF([4.6, -11, 9], [4.4, -4, 13.5], 5.6, 4.6);
  const cords = lay.map(([z, , , y]) => capF([10.6, y - 2, z], [10.2, -14, z * 0.35 - 1], 1.5, 1.0));
  const palmF = (x, y, z) => {
    let d = sm(rbox(x, y, z, [5.4, 1, 0], [5, 16.5, 14.6 + y * 0.05], 4.8), wrist(x, y, z), 9);
    d = sm(d, heel(x, y, z), 4);
    for (const c of cords) d = sm(d, c(x, y, z), 1.6);  // ścięgna
    for (const [lz, , , y0] of lay) d = sm(d, ell(x, y, z, [9.4, y0 + 0.5, lz], [3, 4, 3.6]), 2);  // kostki
    return Math.max(d, -x);
  };
  add(g, sculpt(m(palmF), q > 0 ? [-2, -42, -20] : [-18, -42, -20], q > 0 ? [18, 24, 24] : [2, 24, 24], 0.9), skin());
  const fingers = lay.map(([z, L, r, y0]) => {
    const f = grp(g, 0, y0 - 3, z), fid = K.newPart(), p = [[5.2, 0, 0], [5.4, L * 0.44, 0], [4.5, L * 0.74, 0], [3.7, L, 0]];
    const seg3 = [0, 1, 2].map((i) => capF(p[i], p[i + 1], r * [1, 0.94, 0.86][i], r * [0.94, 0.86, 0.72][i]));
    const F = (x, y, w) => {
      let d = Math.min(...seg3.map((c) => c(x, y, w)));
      d = sm(d, ell(x, y, w, [6.6, L * 0.44, 0], [3.4, 3.2, r * 0.98]), 1.5);
      d = sm(d, ell(x, y, w, [5.6, L * 0.74, 0], [2.9, 2.6, r * 0.9]), 1.2);
      return Math.max(d, -x);
    };
    add(f, sculpt(m(F), q > 0 ? [-1, -5, -7] : [-13, -5, -7], q > 0 ? [13, L + 6, 7] : [1, L + 6, 7], 0.75), P('bone', fid, 1.0));
    add(f, ball(1), P('cloth', K.newPart(), 1.0), q * 6.1, L - 0.6, 0).scale.set(1.1, 3.4, r * 0.56);  // paznokieć
    return f;
  });
  const th = grp(g, 0, -5, 13), tp = [[5.4, 0, 0], [5.0, 11, 6.4], [4.0, 21, 6.6]], tid = K.newPart();
  const T = (x, y, z) => sm(sm(capF(tp[0], tp[1], 5.0, 4.3)(x, y, z), capF(tp[1], tp[2], 4.3, 3.3)(x, y, z), 1), ell(x, y, z, [5.4, 11, 6.6], [4.6, 3.4, 4.6]), 1.5);
  add(th, sculpt(m((x, y, z) => Math.max(T(x, y, z), -x)), q > 0 ? [-1, -7, -7] : [-13, -7, -7], q > 0 ? [13, 28, 14] : [1, 28, 14], 0.75), P('bone', tid, 1.05));
  add(th, ball(1), P('cloth', K.newPart(), 1.1), q * 4.2, 20.4, 9.6).scale.set(2.0, 3.2, 1.0);
  return { g, fingers, thumb: th };
}

/** Rękaw habitu: dzwon z fałdami i poszarpanym brzegiem, oś y w dół od nadgarstka; w środku cień. */
export function sleeve(parent, seed = 1) {
  const g = grp(parent), r = K.rng(seed), n = 96, k = 26, L = 38, ph = [r() * 6, r() * 6, r() * 6];
  const tear = [...Array(n)].map((_, i) => 2.2 * Math.sin(i * 0.9 + ph[0]) + 2.6 * Math.sin(i * 2.3 + ph[1]) + (r() < 0.16 ? 5 : 0) * r());
  const make = (grow, y1) => {
    const pos = [], idx = [];
    for (let j = 0; j <= k; j++) for (let i = 0; i <= n; i++) {
      const u = j / k, a = i % n / n * 6.28318, fold = (0.5 + 1.3 * u) * (Math.sin(a * 6 + ph[0] + u * 1.4) + 0.8 * Math.sin(a * 11 + ph[2] - u * 2));
      const R = (13.5 + 10.5 * u ** 0.8 + 1.8 * Math.exp(-((u * 9) ** 2)) + fold) * grow;
      pos.push(Math.cos(a) * R * 0.92, -u * (L + tear[i % n]) * y1, Math.sin(a) * R);
      if (j < k && i < n) { const o = j * (n + 1) + i; idx.push(o, o + 1, o + n + 1, o + 1, o + n + 2, o + n + 1); }
    }
    const b = new THREE.BufferGeometry();
    b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
    b.setAttribute('uv', new THREE.Float32BufferAttribute(new Float32Array(pos.length / 3 * 2), 2));
    b.setIndex(idx);
    b.computeVertexNormals();
    return b;
  };
  add(g, make(1, 1), P('cloth', K.newPart(), 0.95));
  const hole = add(g, new THREE.CircleGeometry(13.2, 40), P('ink', K.newPart()), 0, -1.2, 0);
  hole.rotation.x = -Math.PI / 2;
  return { g };
}
/** Żelazna obręcz na nadgarstek. */
export function cuff(parent) {
  const g = grp(parent), id = K.newPart();
  add(g, new THREE.TorusGeometry(10.8, 2.5, 12, 44), P('steel', id, 0.62)).rotation.x = Math.PI / 2;
  add(g, box(5, 6, 4, 1), P('steel', K.newPart(), 0.7), 0, 0, 12);
  return g;
}
/** Ogniwo łańcucha (oś x). */
export function link(parent, odd) {
  const l = grp(parent), m = add(l, new THREE.TorusGeometry(3.1, 1.15, 10, 20), P('steel', K.newPart(), 0.75));
  m.scale.set(1.35, 1, 1);
  m.rotation.x = odd ? 1.2 : 0.15;
  return l;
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
