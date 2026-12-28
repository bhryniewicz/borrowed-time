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
const M = from(2038, 1118, 266);     // Ocalony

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
  survivor(k) {
    k.ring(0.385, 0.085, { ramp: 'green', part: 1, pos: M([[2021, 968]])[0].concat([-0.4]) });
    k.turn([[0, 0], [0.38, 0]], { ramp: 'green', part: 1, pos: M([[2021, 968]])[0].concat([-0.42]), tone: 0.8 });
    const c = (pts, o, n = 160) => puff(k, smooth(M(pts), n), { ramp: 'cloth', h: 0.3, r: 0.3, tone: 1.15, ...o });
    c([[2140, 1288], [2170, 1290], [2184, 1325], [2204, 1350], [2170, 1364], [2110, 1366], [2110, 1320]], { part: 2, h: 0.16, r: 0.14, pos: [0, 0, -0.2] });         // stopa
    c([[1925, 1240], [1985, 1215], [2080, 1210], [2140, 1240], [2138, 1300], [2128, 1355], [2060, 1372], [1960, 1370], [1890, 1356], [1874, 1318], [1890, 1278]], { part: 3, r: 0.36 }); // suknia
    c([[1950, 1045], [2030, 1020], [2110, 1035], [2158, 1100], [2162, 1190], [2140, 1240], [2060, 1258], [1980, 1256], [1920, 1236], [1890, 1186], [1905, 1100]], { part: 4, h: 0.4, r: 0.4, pos: [0, 0, 0.05] }); // tors
    c([[2140, 1115], [2162, 1180], [2142, 1236], [2095, 1256], [2042, 1250], [2030, 1190], [2050, 1170], [2100, 1180], [2110, 1140]], { part: 5, h: 0.2, r: 0.16, pos: [0, 0, 0.4] });
    c([[1908, 1115], [1888, 1180], [1905, 1236], [1935, 1256], [1960, 1248], [1968, 1190], [1945, 1165], [1940, 1130]], { part: 6, h: 0.2, r: 0.14, pos: [0, 0, 0.4] });
    c([[1935, 1042], [2020, 1070], [2110, 1028], [2150, 1070], [2160, 1105], [2100, 1126], [2030, 1132], [1960, 1122], [1908, 1106]], { part: 7, h: 0.2, r: 0.2, pos: [0, 0, 0.45] }); // peleryna
    c([[2018, 902], [2055, 912], [2076, 942], [2084, 990], [2100, 1035], [2060, 1070], [2020, 1078], [1970, 1058], [1946, 1034], [1956, 965], [1980, 920]], { part: 8, h: 0.4, r: 0.34, pos: [0, 0, 0.55] }); // kaptur
    k.plate(smooth(M([[1985, 966], [2025, 975], [2056, 1010], [2058, 1050], [2022, 1070], [1975, 1050], [1960, 1010], [1966, 975]])), { ramp: 'ink', part: 9, h: 0.02, bevel: 0, pos: [0, 0, 1.0] });
    puff(k, smooth(M([[1986, 1004], [2015, 1008], [2032, 1024], [2018, 1048], [1992, 1036]])), { ramp: 'wood', part: 9, h: 0.01, r: 0.05, pos: [0, 0, 1.03], tone: 0.9 });
    k.plate(M([[1968, 1180], [2030, 1180], [2042, 1256], [1958, 1256]]), { ramp: 'ink', part: 10, h: 0.02, bevel: 0, pos: [0, 0, 0.60] }); // cień między rękawami
    c([[1990, 1090], [2010, 1112], [2032, 1160], [2034, 1190], [1998, 1184], [1962, 1190], [1964, 1150], [1976, 1112]], { part: 11, h: 0.12, r: 0.1, pos: [0, 0, 0.72], tone: 1.25 }); // dłonie
    k.plate(M(box(1995, 1108, 2000, 1184)), { ramp: 'ink', part: 11, h: 0.02, bevel: 0, pos: [0, 0, 0.85] });
    for (const f of [[[1940, 1306], [1975, 1300], [2020, 1272]], [[1935, 1338], [1990, 1348], [2040, 1354]], [[2128, 1256], [2116, 1296], [2076, 1318]], [[2066, 960], [2060, 985], [2068, 1012]]])
      k.tube(M(f).map((p) => [...p, f[0][1] < 1000 ? 0.93 : 0.34]), 0.018, { ramp: 'ink', part: 3 });
  },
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
