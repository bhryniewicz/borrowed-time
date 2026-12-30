// Podmalówki symboli zwykłego automatu (G1). Kształty wg art/v3/src/reel_symbols_wzorzec.png i dotychczasowych ikon.
// Klocki: /kit.js (art/v3/three/icons_painted); uruchamia build.py z tego katalogu.
import * as THREE from 'three';
import { mirror, smooth } from '/kit.js';

/** Punkty z px obrazu wzorca → kadr ikony. */
const from = (cx, cy, s) => (pts) => pts.map(([x, y]) => [(x - cx) / s, -(y - cy) / s]);
const ell = (cx, cy, rx, ry, n = 40, a = 0) => Array.from({ length: n }, (_, i) => {
  const t = i / n * 2 * Math.PI, x = Math.cos(t) * rx, y = Math.sin(t) * ry;
  return [cx + x * Math.cos(a) - y * Math.sin(a), cy + x * Math.sin(a) + y * Math.cos(a)];
});

/** Wypukła bryła z konturu: wysokość rośnie od brzegu na odcinku r do h; f(x, y) = dodatkowa rzeźba. */
function puff(k, pts, o = {}) {
  const h = o.h ?? 0.3, r = o.r ?? 0.3, xs = pts.map((p) => p[0]), ys = pts.map((p) => p[1]);
  const x0 = Math.min(...xs), x1 = Math.max(...xs), y0 = Math.min(...ys), y1 = Math.max(...ys);
  const st = Math.max(x1 - x0, y1 - y0) / 220, nx = Math.ceil((x1 - x0) / st) + 1, ny = Math.ceil((y1 - y0) / st) + 1;
  const pos = [], ok = [], idx = [];
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    const x = x0 + i * st, y = y0 + j * st;
    let d = 1e9, inside = false;
    for (let a = 0, b = pts.length - 1; a < pts.length; b = a++) {
      const [ax, ay] = pts[a], [bx, by] = pts[b], ux = bx - ax, uy = by - ay;
      const t = Math.min(1, Math.max(0, ((x - ax) * ux + (y - ay) * uy) / (ux * ux + uy * uy || 1)));
      d = Math.min(d, Math.hypot(x - ax - t * ux, y - ay - t * uy));
      if ((ay > y) !== (by > y) && x < (bx - ax) * (y - ay) / (by - ay) + ax) inside = !inside;
    }
    const u = inside ? Math.min(1, d / r) : 0;
    pos.push(x, y, h * Math.sqrt(1 - (1 - u) ** 2) + (o.f ? o.f(x, y) : 0));
    ok.push(inside || d < st);
  }
  for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
    const a = j * nx + i, b = a + 1, c = a + nx, d = c + 1;
    if (ok[a] && ok[b] && ok[c] && ok[d]) idx.push(a, b, d, a, d, c);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  return k.add(g, o);
}
/** Prosty pręt między punktami. */
function rod(k, a, b, r0, r1, o = {}) {
  const u = new THREE.Vector3(...a), v = new THREE.Vector3(...b), g = new THREE.CylinderGeometry(r1, r0, u.distanceTo(v), 32);
  const m = k.add(g, o);
  m.position.copy(u).add(v).multiplyScalar(0.5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), v.clone().sub(u).normalize());
  return m;
}
const group = (k, rot) => { const g = new THREE.Group(); g.rotation.set(...rot); k.root.add(g); return g; };
const box = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];

const S = from(1459, 455, 262);      // czaszka
const G = from(882, 455, 258);       // duch

/** Złapany demon (30.12.2026): stojąca kapsuła-nabój, w zielonej cieczy rogata sylwetka z żarzącymi się oczami.
 * Bez pozy = symbol. `pose(p)` rusza częściami w taśmach (kapsula/ruch.js) i w pokazie wielkiego bębna (drum_prize/prizes.js). */
export function capsule(k) {
  const all = new THREE.Group(); k.root.add(all);
  const g = new THREE.Group(); g.rotation.x = 0.13; all.add(g);  // lekko z góry – obręcze łukiem
  const lathe = (prof, o) => k.add(new THREE.LatheGeometry(prof.map((p) => new THREE.Vector2(...p)), 96), { to: g, ...o });
  const flat = (pts, m, o) => {  // kontur: [x,y] = róg, [x,y,cx,cy] = łuk; m = -1 – odbicie
    const s = new THREE.Shape(); s.moveTo(m * pts[0][0], pts[0][1]);
    for (const p of pts.slice(1)) p.length > 2 ? s.quadraticCurveTo(m * p[2], p[3], m * p[0], p[1]) : s.lineTo(m * p[0], p[1]);
    return k.add(new THREE.ShapeGeometry(s, 24), o);
  };
  const hoop = (y, to) => k.add(new THREE.TorusGeometry(0.645, 0.082, 24, 120), { ramp: 'gold', part: 4, to, pos: [0, y, 0], rot: [Math.PI / 2, 0, 0] });
  // stalowe zaokrąglone końce, mosiężne obręcze i korek; pokrywa (góra z obręczą) na zawiasie z prawej
  const LID = [0.64, 0.56], lid = new THREE.Group(); lid.position.set(...LID, 0); g.add(lid);
  lathe([[0, -1.02], [0.34, -1.02], [0.52, -0.96], [0.63, -0.84], [0.65, -0.64]], { ramp: 'steel', part: 1 });
  lathe([[0.65, 0.54], [0.63, 0.68], [0.54, 0.85], [0.36, 0.99], [0.16, 1.055], [0, 1.065]], { ramp: 'steel', part: 2, to: lid, pos: [-LID[0], -LID[1], 0] });
  lathe([[0, -1.18], [0.25, -1.18], [0.28, -1.15], [0.28, -1.00]], { ramp: 'gold', part: 3 });
  hoop(-0.66, g);
  hoop(0, lid).position.x = -LID[0];
  // szklany walec: ciecz (druga, jaśniejsza – rozbłysk), jej tafla, puste szkło nad nią i brzeg; po bokach stalowe listwy
  const N = 96, M = 28, R = 0.59, LOW = -0.68, TOP = 0.60;
  const wall = new THREE.LatheGeometry(Array.from({ length: M + 1 }, (_, j) => new THREE.Vector2(R, LOW + (TOP - LOW) * j / M)), N);
  const face = new THREE.CircleGeometry(R, N); face.rotateX(-Math.PI / 2);
  const fluid = ['green', 'paper'].map((ramp) => k.add(wall, { ramp, part: 5, to: g }));
  const top = k.add(face, { ramp: 'paper', part: 6, to: g, tone: 1.15 });
  const empty = lathe([[R - 0.004, LOW], [R - 0.004, TOP]], { ramp: 'dark', part: 7 });
  const rim = k.add(new THREE.TorusGeometry(R, 0.035, 16, 96), { ramp: 'glass', part: 10, to: g, pos: [0, TOP, 0], rot: [Math.PI / 2, 0, 0] });
  for (const s of [-1, 1]) k.add(new THREE.BoxGeometry(0.09, 1.20, 0.12), { ramp: 'steel', part: 7 + s, to: g, pos: [s * 0.61, -0.05, 0.2] });
  // demon: rogaty kaptur, szpony, postrzępiony płaszcz
  const d = new THREE.Group(); all.add(d);
  const D = { ramp: 'cloth', part: 9, to: d }, eyes = [];
  for (const m of [-1, 1]) {
    flat([[0, 0.12], [0.13, 0.05, 0.10, 0.12], [0.14, -0.08], [0.26, -0.15, 0.24, -0.09], [0.32, -0.34], [0.26, -0.28], [0.24, -0.38], [0.20, -0.27],
      [0.16, -0.24], [0.16, -0.42], [0.09, -0.34], [0.04, -0.48], [0, -0.40]], m, D);
    flat([[0.04, 0.06], [0.20, 0.29, 0.23, 0.10], [0.12, -0.02, 0.33, 0.02]], m, D);
    const eye = new THREE.Group(); eye.position.set(m * 0.089, -0.038, 0.04); d.add(eye); eyes.push(eye);
    flat([[0.018, -0.065], [0.130, 0.030], [0.118, -0.080]], m, { ...D, ramp: 'wood', to: eye, pos: [-m * 0.089, 0.038, 0] });
  }
  // bąbelki (4 z symbolu, reszta w ruchu) i smuga na szkle
  const BUB = [[0.42, 0.06, 0.05], [0.37, 0.24, 0.032], [-0.41, -0.47, 0.042], [0.40, -0.50, 0.032]];
  const bubbles = Array.from({ length: 16 }, (_, i) => {
    const [x, y, r] = BUB[i] ?? [0, 0, 0.03];
    const b = k.add(new THREE.CircleGeometry(1, 32), { ramp: 'glass', part: 5, pos: [x, y, 0.8], scale: r, to: all });
    return b;
  });
  flat([[-0.47, 0.34], [-0.40, 0.31], [-0.40, -0.02], [-0.47, -0.02]], 1, { ramp: 'glass', part: 5, pos: [0, 0, 0.8], to: all });
  /** p: lift, sq (+ niżej i szerzej), rot, lid (kąt), level, slosh, wave, ripple [siła, faza], hot 0…1, bubbles [[x,y,r]],
   *  demon null | { x, y, rot, sx, sy, eye [szer., wys.] } */
  const pose = (p = {}) => {
    const { lift = 0, sq = 0, rot = 0, lid: open = 0, level = TOP, slosh = 0, wave = 0, ripple = [0, 0], hot = 0, demon = {}, bubbles: bub = BUB } = p;
    all.scale.set(1 + sq, 1 - sq, 1);
    all.position.set(0, lift - 1.1 * sq, 0);
    all.rotation.z = rot;
    lid.rotation.z = -open;
    const at = (x, z) => Math.min(TOP, level + slosh * x + wave * Math.sin(x * 9 + ripple[1]) + wave * 0.5 * z);
    const P = wall.attributes.position, Q = wall.attributes.normal;
    for (let i = 0; i <= N; i++) {
      const a = i / N * 2 * Math.PI, sx = Math.sin(a), cz = Math.cos(a), h = at(sx * R, cz * R);
      for (let j = 0; j <= M; j++) {
        const y = LOW + (h - LOW) * j / M, w = y * 11 + 2.2 * Math.sin(a * 2 + 0.6) - ripple[1];
        const o = i * (M + 1) + j, bend = -ripple[0] * Math.cos(w), l = Math.hypot(1, bend);
        P.setXYZ(o, sx * R, y, cz * R);
        Q.setXYZ(o, sx / l, bend / l, cz / l);
      }
    }
    P.needsUpdate = Q.needsUpdate = true;
    const F = face.attributes.position;
    for (let i = 0; i < F.count; i++) F.setY(i, at(F.getX(i), F.getZ(i)) - 0.002);
    F.needsUpdate = true;
    fluid.forEach((m, i) => { m.visible = (hot > 0) === (i === 1); });
    const lit = open > 0.02;
    top.visible = empty.visible = rim.visible = lit;
    d.visible = !!demon;
    if (demon) {
      d.position.set(-0.01 + (demon.x ?? 0), -0.03 + (demon.y ?? 0), 0.72);
      d.rotation.z = -0.06 + (demon.rot ?? 0);
      d.scale.set(1.2 * (demon.sx ?? 1), 1.2 * (demon.sy ?? 1), 1.2);
      eyes.forEach((e) => e.scale.set(...(demon.eye ?? [1, 1]).map((v) => Math.max(v, 0.001)), 1));
    }
    bubbles.forEach((m, i) => { const b = bub[i]; m.visible = !!b && b[2] > 0.004; if (b) { m.position.set(b[0], b[1], 0.8); m.scale.setScalar(b[2]); } });
  };
  pose();
  return { pose, demon: d, all };
}

export const ICONS = {
  blood(k) {
    const half = [[0, 1.02], [0.10, 0.78], [0.26, 0.48], [0.47, 0.16], [0.62, -0.16], [0.70, -0.46], [0.63, -0.76], [0.42, -0.96], [0, -1.04]];
    puff(k, smooth([[0, 1.04], ...half.slice(1), ...half.slice(1, -1).reverse().map(([x, y]) => [-x, y])]), { ramp: 'red', h: 0.62, r: 0.68, part: 1 });
    k.plate(smooth([[-0.20, 0.36], [-0.17, 0.22], [-0.33, -0.10], [-0.34, -0.42], [-0.44, -0.50], [-0.53, -0.38], [-0.47, -0.08], [-0.33, 0.18]]),
      { ramp: 'red', part: 1, h: 0.002, bevel: 0, tone: 2.4, pos: [0, 0, 0.62] });
  },
  soul(k) {
    puff(k, smooth(G([[885, 197], [945, 208], [990, 250], [1005, 320], [1012, 385], [1050, 430], [1078, 492], [1050, 520], [1008, 502],
      [996, 545], [1025, 592], [1040, 650], [1028, 712], [1006, 712], [992, 664], [950, 632], [870, 610], [805, 562], [776, 500], [738, 500], [712, 517], [686, 490],
      [702, 440], [750, 398], [763, 345], [768, 285], [800, 228], [840, 204]]), 240), { ramp: 'green', part: 1, h: 0.34, r: 0.36 });
    puff(k, smooth(G([[776, 505], [790, 470], [778, 430], [770, 470]])), { ramp: 'green', part: 1, h: 0.01, tone: 0.25, pos: [0, 0, 0.24] });
    puff(k, smooth(G([[1000, 505], [972, 465], [985, 515], [968, 575], [996, 545]])), { ramp: 'green', part: 1, h: 0.01, tone: 0.25, pos: [0, 0, 0.24] });
    for (const e of [ell(825, 306, 23, 34, 32, 0.2), ell(911, 312, 24, 34, 32, -0.12)]) k.plate(G(e), { ramp: 'ink', part: 1, h: 0.1, bevel: 0, pos: [0, 0, 0.42] });
    k.plate(smooth(G([[862, 344], [890, 372], [891, 412], [874, 416], [861, 404], [848, 412], [834, 404], [838, 366]])),
      { ramp: 'ink', part: 1, h: 0.1, bevel: 0, pos: [0, 0, 0.42] });
    // białe elementy (29.12.2026): blik na głowie, źrenice, krawędź lewej ręki i ogona
    const white = (pts, r, z = 0.5) => k.tube(G(pts).map((p) => [...p, z]), r, { ramp: 'paper', part: 1 });
    white([[786, 272], [797, 247], [822, 228], [858, 219]], 0.043);
    white([[705, 478], [716, 452], [742, 428]], 0.034);
    white([[1044, 650], [1040, 676], [1034, 700]].map(([x, y]) => [x - 14, y]), 0.030);
    for (const [x, y] of [[824, 294], [906, 299]]) k.plate(G(ell(x, y, 11, 12, 24)), { ramp: 'paper', part: 1, h: 0.02, bevel: 0, pos: [0, 0, 0.55] });
  },
  skull(k) {
    puff(k, smooth(S([[1459, 194], [1560, 214], [1630, 280], [1650, 368], [1636, 455], [1640, 490], [1612, 535], [1560, 545], [1530, 580],
      [1459, 590], [1388, 580], [1358, 545], [1306, 535], [1280, 490], [1282, 455], [1269, 368], [1290, 280], [1358, 214]]), 240),
    { ramp: 'bone', part: 1, h: 0.62, r: 0.62 });
    puff(k, smooth(S([[1325, 545], [1362, 552], [1385, 612], [1412, 640], [1459, 648], [1506, 640], [1533, 612], [1556, 552], [1594, 545], [1590, 640],
      [1552, 682], [1510, 718], [1459, 710], [1410, 718], [1366, 682], [1328, 640]]), 200), { ramp: 'bone', part: 2, h: 0.24, r: 0.16, pos: [0, 0, 0.1] });
    k.plate(S([[1352, 556], [1566, 556], [1540, 640], [1459, 655], [1378, 640]]), { ramp: 'ink', part: 3, h: 0.05, bevel: 0, pos: [0, 0, 0.05] });
    for (let i = 0; i < 4; i++) {
      const x = 1400 + i * 39.5, dy = 5 - Math.abs(i - 1.5) * 4;
      puff(k, S(box(x - 16, 566 + dy, x + 16, 600 + dy)), { ramp: 'bone', part: 4 + i, h: 0.09, r: 0.07, pos: [0, 0, 0.62] });
      puff(k, S(box(x - 15, 609 + dy, x + 15, 644 + dy)), { ramp: 'bone', part: 8 + i, h: 0.09, r: 0.07, pos: [0, 0, 0.62], tone: 1 });
    }
    k.plate(S(box(1378, 598, 1540, 612)), { ramp: 'ink', part: 3, h: 0.02, bevel: 0, pos: [0, 0, 0.72] });
    for (const s of [-1, 1]) {
      const f = (p) => smooth(S(p.map(([x, y]) => [1459 + s * (x - 1459), y])));
      k.plate(f([[1500, 398], [1560, 388], [1594, 412], [1594, 455], [1566, 490], [1512, 484], [1484, 440]]), { ramp: 'ink', part: 12, h: 0.1, bevel: 0, pos: [0, 0, 0.7] });
      puff(k, f([[1604, 335], [1600, 375], [1614, 440], [1622, 430], [1612, 375]]), { ramp: 'bone', part: 1, h: 0.01, tone: 0.2, pos: [0, 0, 0.6] });
    }
    k.plate(S([[1459, 452], [1474, 470], [1490, 515], [1480, 532], [1468, 530], [1459, 512], [1450, 530], [1438, 532], [1428, 515], [1444, 470]]),
      { ramp: 'ink', part: 13, h: 0.1, bevel: 0, pos: [0, 0, 0.7] });
  },
  key(k) {
    k.root.scale.setScalar(0.88);  // gruby klucz mieści się w kadrze
    const g = group(k, [0, 0, -0.74]), b = { ramp: 'bone', to: g };
    k.ring(0.345, 0.165, { ...b, part: 1, pos: [0, 0.90, 0], scale: [1, 1.10, 1] });
    rod(k, [0, 0.52, 0], [0, -1.18, 0], 0.165, 0.165, { ...b, part: 2 });
    k.ball(0.18, { ...b, part: 2, pos: [0, -1.18, 0] });
    for (const [y, r] of [[0.44, 0.29], [0.22, 0.25]]) k.add(new THREE.TorusGeometry(r - 0.09, 0.11, 24, 64), { ...b, part: y > 0.4 ? 3 : 4, pos: [0, y, 0], rot: [Math.PI / 2, 0, 0] });
    k.plate([[-0.08, -0.44], [-0.72, -0.44], [-0.72, -0.72], [-0.36, -0.72], [-0.36, -0.90], [-0.72, -0.90], [-0.72, -1.18], [-0.08, -1.18]],
      { ...b, part: 5, h: 0.09, bevel: 0.03, pos: [0, 0, -0.06] });
  },
  crown(k) {
    k.root.scale.setScalar(0.92);
    const bow = (x) => 0.34 * Math.sqrt(Math.max(0, 1 - (x / 1.12) ** 2));
    const top = [[-0.98, -0.34], [-1.02, 0.22], [-0.76, 0.02], [-0.64, 0.50], [-0.38, 0.10], [-0.16, 0.24], [0, 0.88], [0.16, 0.24], [0.38, 0.10], [0.64, 0.50], [0.76, 0.02], [1.02, 0.22], [0.98, -0.34]];
    puff(k, [...top, [0.94, -0.40], [-0.94, -0.40]], { ramp: 'grey', part: 1, h: 0.04, r: 0.2, f: (x) => bow(x) - 0.12 });
    k.plate([[-0.012, -0.3], [0.012, -0.3], [0.012, 0.7], [-0.012, 0.7]], { ramp: 'ink', part: 1, h: 0.01, bevel: 0, pos: [0, 0, 0.28] });
    for (let i = 0; i < top.length - 1; i++) {
      const [a, b] = [top[i], top[i + 1]].map(([x, y]) => [x, y, bow(x) - 0.05]);
      rod(k, a, b, 0.088, 0.088, { ramp: 'bone', part: 2 });
    }
    for (const [x, y] of top) k.ball([0.88, 0.5, 0.22].includes(y) && x ? 0.125 : y === 0.88 ? 0.14 : 0.088, { ramp: 'bone', part: 2, pos: [x, y, bow(x) - 0.05] });
    // obręcz: wgłębiony pas między dwoma wałkami
    puff(k, box(-0.94, -0.78, 0.94, -0.40), { ramp: 'grey', part: 3, h: 0.02, r: 0.1, tone: 0.8, f: (x) => bow(x) + 0.02 });
    for (const [y, r] of [[-0.38, 0.105], [-0.82, 0.125]]) {
      const n = 24, pts = Array.from({ length: n + 1 }, (_, i) => { const x = -0.96 + 1.92 * i / n; return [x, y, bow(x) + 0.04]; });
      k.tube(pts, r, { ramp: 'bone', part: y > -0.5 ? 4 : 5 });
      for (const x of [-0.96, 0.96]) k.ball(r, { ramp: 'bone', part: y > -0.5 ? 4 : 5, pos: [x, y, bow(x) + 0.04] });
    }
    for (const x of [-0.62, -0.32, 0.32, 0.62]) k.ball(0.075, { ramp: 'bone', part: 6, pos: [x, -0.60, bow(x) + 0.06] });
    k.add(new THREE.OctahedronGeometry(0.23, 0), { ramp: 'red', part: 7, pos: [0, -0.16, 0.44], scale: [0.95, 1.3, 0.7], rot: [0, 0.35, 0] });
    k.add(new THREE.OctahedronGeometry(0.12, 0), { ramp: 'red', part: 8, pos: [0, -0.60, 0.44], scale: [1.1, 1.1, 0.7], rot: [0, 0.35, 0] });
  },
  // zegarek BEZ wskazówek i kresek – kreski, wskazówki i sekundnik dorysowuje watch.py (tarcza musi mieć ruchome taśmy)
  hourglass(k) {
    const y = -0.24;
    k.ring(0.735, 0.125, { ramp: 'steel', part: 1, pos: [0, y, 0], rough: 0.45, tone: 1.25 });
    k.ring(0.735, 0.012, { ramp: 'steel', part: 1, pos: [0, y, 0.122], tone: 0.4 });
    k.turn([[0.575, 0.09], [0.60, 0.13], [0.635, 0.09]], { ramp: 'ink', part: 1, pos: [0, y, 0.02] });
    k.turn([[0, 0.05], [0.4, 0.045], [0.61, 0.0]], { ramp: 'paper', part: 2, pos: [0, y, 0], tone: 1.05 });
    rod(k, [0, 0.56, 0], [0, 0.72, 0], 0.13, 0.11, { ramp: 'steel', part: 3 });
    for (let i = -2; i <= 2; i++) rod(k, [i * 0.052, 0.72, 0.09], [i * 0.052, 0.86, 0.09], 0.034, 0.034, { ramp: 'steel', part: 4 });
    rod(k, [0, 0.72, 0], [0, 0.86, 0], 0.15, 0.15, { ramp: 'steel', part: 4 });
    k.ring(0.185, 0.045, { ramp: 'steel', part: 5, pos: [0, 0.93, -0.12], scale: [1.05, 0.95, 1] });
  },
  seal(k) {
    const rim = Array.from({ length: 120 }, (_, i) => {
      const t = i / 120 * 2 * Math.PI, r = 0.975 + 0.032 * Math.cos(8 * t + 0.4) + 0.014 * Math.sin(3 * t + 1);
      return [r * Math.cos(t), r * Math.sin(t)];
    });
    const dent = (x, y) => { const d = Math.hypot(x, y); return -0.20 / (1 + Math.exp((d - 0.68) * 60)); };
    puff(k, rim, { ramp: 'red', part: 1, h: 0.32, r: 0.30, f: dent });
    k.ring(0.665, 0.026, { ramp: 'red', part: 1, tone: 0.35, pos: [0, 0, 0.17] });
    k.ring(0.555, 0.022, { ramp: 'red', part: 1, pos: [0, 0, 0.13], tone: 1.2 });
    const c = mirror([[0, 0.45], [0.13, 0.46], [0.15, 0.41], [0.09, 0.36], [0.085, 0.20], [0.30, 0.20], [0.35, 0.25], [0.40, 0.23], [0.40, 0.02], [0.35, 0], [0.30, 0.05],
      [0.085, 0.05], [0.09, -0.40], [0.15, -0.46], [0.13, -0.51], [0, -0.50]]);
    k.plate(c, { ramp: 'red', part: 2, h: 0.10, bevel: 0.035, pos: [0, 0.02, 0.10], tone: 1.35 });
  },
  survivor(k) { capsule(k); },  // złapany demon (30.12.2026)
  controller(k) {
    // melonik
    const half = [[0, 1.08], [0.30, 1.06], [0.43, 0.96], [0.47, 0.80], [0.48, 0.52]];
    puff(k, mirror([...half, [0, 0.50]]), { ramp: 'grey', part: 1, h: 0.4, r: 0.42, pos: [0, 0, 0.3], tone: 1.1 });
    puff(k, box(-0.49, 0.50, 0.49, 0.67), { ramp: 'red', part: 2, h: 0.02, r: 0.05, pos: [0, 0, 0.38], f: (x) => 0.36 * Math.sqrt(1 - (x / 0.52) ** 2) });
    puff(k, smooth([[0, 0.51], [0.5, 0.52], [0.82, 0.55], [0.86, 0.47], [0.62, 0.36], [0, 0.32], [-0.62, 0.36], [-0.86, 0.47], [-0.82, 0.55], [-0.5, 0.52]]),
      { ramp: 'grey', part: 3, h: 0.14, r: 0.12, pos: [0, 0, 0.75], tone: 1.2 });
    // twarz
    puff(k, smooth(mirror([[0, 0.42], [0.42, 0.40], [0.48, 0.10], [0.44, -0.14], [0.28, -0.32], [0, -0.38]])), { ramp: 'cloth', part: 4, h: 0.4, r: 0.4, pos: [0, 0, 0.1] });
    k.plate(mirror([[0, 0.40], [0.44, 0.40], [0.43, 0.02], [0.26, -0.03], [0.10, 0.01], [0, 0.05]]), { ramp: 'ink', part: 5, h: 0.03, bevel: 0, pos: [0, 0, 0.55] });
    for (const s of [-1, 1]) {
      k.plate(ell(s * 0.235, 0.17, 0.165, 0.125), { ramp: 'red', part: 6, h: 0.04, bevel: 0.03, pos: [0, 0, 0.60], tone: 1.5 });
      k.plate(ell(s * 0.235 - 0.045, 0.205, 0.045, 0.045, 20), { ramp: 'bone', part: 6, h: 0.02, bevel: 0, pos: [0, 0, 0.70], tone: 1.4 });
    }
    k.plate(box(-0.10, 0.15, 0.10, 0.21), { ramp: 'red', part: 6, h: 0.04, bevel: 0.01, pos: [0, 0, 0.60], tone: 1.5 });
    puff(k, smooth([[-0.06, 0.03], [0.06, 0.03], [0.08, -0.06], [0, -0.09], [-0.08, -0.06]]), { ramp: 'cloth', part: 4, h: 0.1, r: 0.08, pos: [0, 0, 0.56], tone: 1.2 });
    k.plate(smooth([[-0.17, -0.16], [0, -0.13], [0.17, -0.16], [0.13, -0.21], [0, -0.20], [-0.13, -0.21]]), { ramp: 'ink', part: 4, h: 0.02, bevel: 0, pos: [0, 0, 0.6] });
    // garnitur
    const coat = mirror([[0, -0.36], [0.30, -0.34], [0.46, -0.44], [0.74, -0.52], [0.88, -0.68], [0.92, -1.08], [0, -1.08]]);
    puff(k, coat, { ramp: 'grey', part: 7, h: 0.34, r: 0.34, pos: [0, 0, -0.1] });
    k.plate([[-0.30, -0.32], [0.30, -0.32], [0, -1.02]], { ramp: 'bone', part: 8, h: 0.03, bevel: 0.01, pos: [0, 0, 0.26], tone: 0.95 });
    for (const s of [-1, 1]) {
      const f = (p) => p.map(([x, y]) => [s * x, y]);
      puff(k, f([[0.28, -0.32], [0.44, -0.42], [0.50, -0.62], [0.36, -0.66], [0.42, -0.74], [0.04, -1.06], [0.05, -0.92]]), { ramp: 'grey', part: 9, h: 0.08, r: 0.08, pos: [0, 0, 0.32], tone: 1.4 });
      puff(k, f([[0.06, -0.40], [0.24, -0.28], [0.34, -0.38], [0.20, -0.62]]), { ramp: 'bone', part: 10, h: 0.06, r: 0.06, pos: [0, 0, 0.42] });
      k.tube(f([[0.66, -0.76], [0.64, -0.92], [0.66, -1.07]]).map((p) => [...p, 0.24]), 0.016, { ramp: 'ink', part: 7 });
    }
    puff(k, [[-0.09, -0.40], [0.09, -0.40], [0.07, -0.54], [-0.07, -0.54]], { ramp: 'red', part: 11, h: 0.08, r: 0.06, pos: [0, 0, 0.46], tone: 1.3 });
    puff(k, [[-0.06, -0.54], [0.06, -0.54], [0.12, -0.92], [0, -1.06], [-0.12, -0.92]], { ramp: 'red', part: 12, h: 0.1, r: 0.08, pos: [0, 0, 0.42] });
  },
};
