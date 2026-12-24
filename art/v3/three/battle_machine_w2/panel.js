// Panel bitewny „Ołtarz egzorcysty” (makieta w2) – bryła kamienia 519×1080, rzut równoległy, współrzędne = px panelu.
// Przebiegi: beauty (światło dnia panelu), candle (samo światło świec), mats (maski: R żelazo, G wosk, B pieczęć), mats2 (R papier, G wnęki).
import * as THREE from 'three';
import { accumulate, toPng, envFrom, makeRenderer } from '/transitions/common.js';
import { at, metal, rivet, shadows, stone, MAT, clamp, fbm3 } from '/bonus_drum/kit.js';

const PX = 235, W = 519, H = 1080, S = 2, CX = 259, CY = 405;
const X = (x) => (x - W / 2) / PX, Y = (y) => (H / 2 - y) / PX, U = (p) => p / PX;
let seed = 1;
const mat = (c, r = 0.9) => new THREE.MeshStandardMaterial({ color: c, roughness: r });
const M = { wax: mat(0xd8c8c0, 0.6), seal: mat(0xa03030, 0.45), paper: mat(0xb8a8a0, 0.95), dark: mat(0x16151a, 1), void: mat(0x101014, 1), wall: null };
M.paper.side = THREE.DoubleSide;

/** Kamień w px: środek, rozmiar, wysunięcie ku widzowi. */
function block(x, y, w, h, z0, z1, o = {}) {
  const m = stone(U(w), U(h), z1 - z0, ++seed * 3, { r: 0.012, chip: 0.02, rough: 0.007, res: 0.014, ...o });
  return at(m, X(x), Y(y), (z0 + z1) / 2);
}
const rect = (x0, y0, x1, y1, z0, z1, o) => block((x0 + x1) / 2, (y0 + y1) / 2, x1 - x0, y1 - y0, z0, z1, o);
function row(x0, x1, y0, y1, n, z0, z1, o) {
  const g = new THREE.Group(), w = (x1 - x0) / n;
  for (let i = 0; i < n; i++) g.add(rect(x0 + i * w + 1, y0, x0 + (i + 1) * w - 1, y1, z0, z1 + 0.006 * ((i * 7) % 3), o));
  return g;
}
/** Klocek kamienny z dowolnej geometrii: wierzchołki rozbite szumem i barwa jak w kit.js. */
function carve(geo, amp = 0.004) {
  const p = geo.attributes.position, n = geo.attributes.normal, c = new Float32Array(p.count * 3);
  const a = new THREE.Color(0x2f2f3d), b = new THREE.Color(0x5b5b70), t = new THREE.Color();
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i), f = fbm3(x * 20, y * 20, z * 20, 3) - 0.5;
    p.setXYZ(i, x + n.getX(i) * f * amp, y + n.getY(i) * f * amp, z + n.getZ(i) * f * amp);
    t.lerpColors(a, b, clamp((fbm3(x * 5 + 31, y * 5 + 7, z * 5) - 0.28) * 1.9)).toArray(c, i * 3);
  }
  geo.setAttribute('color', new THREE.BufferAttribute(c, 3));
  return new THREE.Mesh(geo, MAT.stone);
}
function octo(w, h, c, P = THREE.Shape) {
  const s = new P();
  [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]
    .forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y)));
  s.closePath(); return s;
}
const extr = (s, d, b) => new THREE.ExtrudeGeometry(s, { depth: d, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 3, curveSegments: 24 });
function frame(x0, y0, x1, y1, t, cut, z0, d, iron = false) {  // rama wokół otworu
  const w = U((x1 - x0) / 2), h = U((y1 - y0) / 2), c = U(cut), s = octo(w + U(t), h + U(t), c + U(t * 0.6));
  s.holes.push(octo(w, h, c, THREE.Path));
  const g = extr(s, d, 0.012);
  return at(iron ? metal(g, 'iron', 0) : carve(g), X((x0 + x1) / 2), Y((y0 + y1) / 2), z0);
}
const flat = (x0, y0, x1, y1, z, m) => at(new THREE.Mesh(new THREE.PlaneGeometry(U(x1 - x0), U(y1 - y0)), m), X((x0 + x1) / 2), Y((y0 + y1) / 2), z);

function sector(r0, r1, a0, a1, z0, d, x = CX, y = CY) {  // klin łuku, px i radiany (kamień)
  const s = new THREE.Shape(), g = 1.3, n = 14;
  const p = (r, a, side) => { const q = a + side * g / r; return [U(r) * Math.cos(q), U(r) * Math.sin(q)]; };
  for (let i = 0; i <= n; i++) { const [u, v] = p(r1, a0 + (a1 - a0) * i / n, 1 - 2 * i / n); i ? s.lineTo(u, v) : s.moveTo(u, v); }
  for (let i = n; i >= 0; i--) { const [u, v] = p(r0, a0 + (a1 - a0) * i / n, 1 - 2 * i / n); s.lineTo(u, v); }
  s.closePath();
  return at(carve(extr(s, d, 0.014), 0.006), X(x), Y(y), z0);
}

function candle(x, base, h, r) {
  const g = new THREE.Group(), pts = [], R = U(r), HH = U(h);
  pts.push(new THREE.Vector2(0, 0), new THREE.Vector2(R * 1.35, 0), new THREE.Vector2(R * 1.25, U(3)), new THREE.Vector2(R, U(7)));
  pts.push(new THREE.Vector2(R * 0.96, HH - U(4)), new THREE.Vector2(R * 1.06, HH), new THREE.Vector2(R * 0.7, HH), new THREE.Vector2(R * 0.55, HH - U(3)), new THREE.Vector2(0, HH - U(3)));
  g.add(new THREE.Mesh(new THREE.LatheGeometry(pts, 20), M.wax));
  for (let i = 0; i < 5; i++) {  // zacieki wosku
    const a = 0.3 + i * 0.62 + x * 0.1, l = U(8 + ((i * 13 + x * 7) % 22));
    const d = new THREE.Mesh(new THREE.CapsuleGeometry(U(1.8), l, 4, 8), M.wax);
    d.position.set(Math.cos(a) * R, HH - l / 2 - U(2), Math.sin(a) * R); g.add(d);
  }
  g.position.set(X(x), Y(base), 0);
  return g;
}
export const CANDLES = [[30, 202, 46, 8, 1.0], [57, 202, 76, 9, 0.94], [84, 202, 36, 8, 1.06], [434, 202, 40, 8, 1.06], [461, 202, 72, 9, 0.94], [488, 202, 44, 8, 1.0],
  [17, 668, 58, 8, 0.98], [40, 668, 38, 8, 1.06], [64, 668, 24, 7, 1.1], [454, 668, 26, 7, 1.1], [478, 668, 36, 8, 1.06], [502, 668, 54, 8, 0.98]];

function scene3() {
  const g = new THREE.Group();
  // mur w głębi
  let y = -6, k = 0;
  while (y < 1090) {
    const h = 46 + (k * 17) % 13;
    let x = -40 + (k % 2) * 34;
    while (x < 530) { const w = 62 + ((x * 13 + k * 29) % 37 + 37) % 37; g.add(rect(x + 1.5, y + 1.5, x + w - 1.5, y + h - 1.5, 0, 0.09 + 0.012 * ((k * 3 + x) % 3), { res: 0.02, chip: 0.03 })); g.children[g.children.length - 1].userData.wall = 1; x += w; }
    y += h; k++;
  }
  // filary: góra (za kręgiem) i dół
  for (const s of [0, 1]) {
    const f = (a, b) => (s ? [W - b, W - a] : [a, b]);
    let [a, b] = f(34, 82);
    g.add(rect(a, -4, b, 60, 0, 0.2), rect(a, 61, b, 126, 0, 0.21), rect(a, 127, b, 204, 0, 0.2));
    [a, b] = f(10, 106); g.add(rect(a, 200, b, 217, 0, 0.5, { chip: 0.012 }));
    [a, b] = f(20, 96); g.add(rect(a, 217, b, 229, 0, 0.36));
    [a, b] = f(30, 86); g.add(rect(a, 229, b, 420, 0, 0.22), rect(a, 421, b, 600, 0, 0.23), rect(a, 601, b, 670, 0, 0.22));
    [a, b] = f(2, 84); g.add(rect(a, 666, b, 683, 0, 0.5, { chip: 0.012 }));
    [a, b] = f(10, 78); g.add(rect(a, 683, b, 695, 0, 0.36));
    [a, b] = f(14, 76); g.add(rect(a, 695, b, 812, 0, 0.2));
  }
  // ostrołuk nad kapturem
  const R = 172, xc = 297, top = Math.acos((259 - 297) / 172), n = 6, foot = Math.PI;
  for (const s of [1, -1]) for (let i = 0; i < n; i++) {
    const a0 = foot + (top - foot) * i / n * 0.97, a1 = foot + (top - foot) * (i + 1) / n * 0.97;
    const x = s > 0 ? xc : 2 * 259 - xc, lo = s > 0 ? a1 : Math.PI - a0, hi = s > 0 ? a0 : Math.PI - a1;
    g.add(sector(R - 2, R + 24, lo, hi, 0.1, 0.2 + 0.01 * (i % 2), x, 200));
    g.add(sector(R - 13, R - 3, lo, hi, 0.1, 0.11, x, 200));
  }
  const key = carve(extr(octo(U(17), U(17), 0.001), 0.3, 0.02)); key.rotation.z = Math.PI / 4; g.add(at(key, X(259), Y(26), 0.1));
  const key2 = metal(extr(octo(U(8), U(8), 0.001), 0.03, 0.012), 'iron', 0); key2.rotation.z = Math.PI / 4; g.add(at(key2, X(259), Y(26), 0.42));
  // nimb za kapturem: promienie relikwiarza
  const ny = 122;
  g.add(at(metal(new THREE.TorusGeometry(U(63), U(4), 10, 80), 'iron', 0.001), X(259), Y(ny), 0.2));
  for (let i = 0; i < 24; i++) {
    const a = Math.PI * 2 * (i + 0.5) / 24, l = i % 2 ? 80 : 94;
    if (a > Math.PI * 1.08 && a < Math.PI * 1.92) continue;
    const s = new THREE.Shape(); s.moveTo(U(66), -U(i % 2 ? 4 : 6)); s.lineTo(U(l), 0); s.lineTo(U(66), U(i % 2 ? 4 : 6)); s.closePath();
    const m = metal(extr(s, 0.05, 0.012), 'iron', 0); m.rotation.z = a; g.add(at(m, X(259), Y(ny), 0.17));
  }
  // KRĄG RUN
  const N = 24, da = Math.PI * 2 / N;
  for (let i = 0; i < N; i++) g.add(sector(213, 252, (i - 0.5) * da, (i + 0.5) * da, 0.24, 0.22 + 0.008 * ((i * 5) % 3)));
  g.add(at(metal(new THREE.TorusGeometry(U(210), U(4.5), 12, 160), 'iron', 0.001), X(CX), Y(CY), 0.46));
  for (let i = 0; i < N; i++) { const a = (i + 0.5) * da; g.add(at(rivet(U(3.4), 'iron'), X(CX) + U(210) * Math.cos(a), Y(CY) + U(210) * Math.sin(a), 0.475)); }
  const disc = new THREE.Mesh(new THREE.CircleGeometry(U(212), 90), M.dark); g.add(at(disc, X(CX), Y(CY), 0.262));
  for (const q of [0, 1]) for (let i = 0; i < 4; i++) {  // ośmiokąt gwiaździsty z listew
    const a0 = q * Math.PI / 4 + i * Math.PI / 2, a1 = a0 + Math.PI / 2, r = 206, p0 = [r * Math.cos(a0), r * Math.sin(a0)], p1 = [r * Math.cos(a1), r * Math.sin(a1)];
    const l = Math.hypot(p1[0] - p0[0], p1[1] - p0[1]), m = metal(new THREE.BoxGeometry(U(l), U(5), 0.035, 40, 1, 1), 'iron', 0.001);
    m.rotation.z = Math.atan2(p1[1] - p0[1], p1[0] - p0[0]);
    g.add(at(m, X(CX) + U((p0[0] + p1[0]) / 2), Y(CY) + U((p0[1] + p1[1]) / 2), 0.278 + q * 0.012));
  }
  // rama okna bębnów
  g.add(flat(104, 236, 414, 576, 0.32, M.void));
  g.add(frame(108, 239, 410, 571, 9, 12, 0.22, 0.16));
  // tablica zegara
  g.add(rect(120, 606, 398, 682, 0, 0.26));
  g.add(flat(160, 610, 360, 674, 0.54, M.void));
  g.add(frame(170, 616, 350, 668, 15, 9, 0.44, 0.14));
  g.add(frame(173, 619, 347, 665, 3, 8, 0.56, 0.03, true));
  // liczniki
  g.add(flat(90, 690, 430, 812, 0.16, M.void));
  g.add(frame(108, 700, 412, 797, 14, 12, 0.12, 0.2));
  g.add(rect(208, 698, 213, 799, 0.1, 0.24), rect(309, 698, 314, 799, 0.1, 0.24));
  for (const x of [101, 419]) for (const yy of [706, 790]) g.add(at(rivet(U(4), 'iron'), X(x), Y(yy), 0.34));
  // mensa ołtarza
  g.add(row(6, 513, 812, 831, 3, 0, 0.74, { chip: 0.012 }), rect(16, 831, 503, 842, 0, 0.56), rect(24, 842, 495, 849, 0, 0.44));
  // arkada: 6 wnęk na zaklęcia
  const sh = new THREE.Shape(), x0 = X(22), x1 = X(497), y0 = Y(974), y1 = Y(849);
  sh.moveTo(x0, y0); sh.lineTo(x1, y0); sh.lineTo(x1, y1); sh.lineTo(x0, y1); sh.closePath();
  for (let i = 0; i < 6; i++) {
    const c = 259 + (i - 2.5) * 76, w = 31, h = new THREE.Path(), r = 50;
    h.moveTo(X(c - w), Y(966)); h.lineTo(X(c - w), Y(886));
    const a = Math.acos((r - w) / r);  // ostrołuk
    for (let j = 1; j <= 8; j++) { const q = a * j / 8; h.lineTo(X(c - w + r - r * Math.cos(q)), Y(886 - r * Math.sin(q) * 0.62)); }
    for (let j = 7; j >= 0; j--) { const q = a * j / 8; h.lineTo(X(c + w - r + r * Math.cos(q)), Y(886 - r * Math.sin(q) * 0.62)); }
    h.lineTo(X(c + w), Y(966)); h.closePath(); sh.holes.push(h);
    g.add(flat(c - w - 3, 850, c + w + 3, 970, 0.13, M.void));
  }
  g.add(at(carve(extr(sh, 0.2, 0.012)), 0, 0, 0.12));
  for (let i = 0; i <= 6; i++) {  // kolumienki
    const c = 259 + (i - 3) * 76;
    g.add(at(carve(new THREE.CylinderGeometry(U(4), U(4), U(76), 16, 10)), X(c), Y(926), 0.36));
    g.add(rect(c - 7, 882, c + 7, 890, 0.3, 0.45, { r: 0.006, chip: 0.006 }), rect(c - 7, 961, c + 7, 970, 0.3, 0.45, { r: 0.006, chip: 0.006 }));
  }
  // cokół i stopnie
  g.add(rect(10, 973, 509, 986, 0, 0.6));
  g.add(rect(18, 986, 501, 1036, 0, 0.42, { chip: 0.012 }));
  g.add(frame(112, 994, 406, 1028, 5, 6, 0.40, 0.05));
  g.add(row(2, 517, 1036, 1062, 5, 0, 0.7), row(-20, 540, 1062, 1090, 4, 0, 0.9));
  // plomby firmowe: papier i lak na dolnych filarach
  for (const x of [45, 474]) {
    for (const [dx, h, r, z] of [[-7, 92, 0.09, 0.225], [6, 78, -0.08, 0.245]]) {
      const q = new THREE.PlaneGeometry(U(30), U(h), 8, 20), p = q.attributes.position;
      for (let i = 0; i < p.count; i++) { const v = p.getY(i); p.setZ(i, 0.018 * Math.sin(v * 16 + dx) + 0.01); }
      q.computeVertexNormals(); q.translate(0, -U(h / 2), 0);
      const m = new THREE.Mesh(q, M.paper); m.rotation.z = r; g.add(at(m, X(x + dx * 0.4), Y(713), z));
    }
    const s = new THREE.Shape(), nn = 40; for (let i = 0; i <= nn; i++) { const a = i / nn * Math.PI * 2, r = U(21 + 1.6 * Math.sin(a * 5 + x) + 1.2 * Math.sin(a * 3)); i ? s.lineTo(r * Math.cos(a), r * Math.sin(a)) : s.moveTo(r, 0); }
    g.add(at(new THREE.Mesh(extr(s, 0.03, 0.018), M.seal), X(x), Y(716), 0.27));
    g.add(at(new THREE.Mesh(new THREE.TorusGeometry(U(14.5), U(1.8), 8, 40), M.seal), X(x), Y(716), 0.318));
  }
  const cg = new THREE.Group();
  for (const [x, b, h, r] of CANDLES) { const c = candle(x, b, h, r); c.position.z = 0.36 + ((x * 7) % 3) * 0.02; cg.add(c); }
  g.add(cg);
  return g;
}

export async function make() {
  const r = makeRenderer(W * S + 2, H * S);
  r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  const w = W * S + 2, h = H * S;
  const scene = new THREE.Scene();
  const env = envFrom(r, 0x08070b, [[0xf4f0ff, 5.0, [-3, 7, 5], 7, 2.2], [0xffd8c8, 1.6, [-8, -1, 5], 1.6, 6], [0x8d86b8, 2.4, [8, 3, 4], 2, 7], [0xffffff, 1.4, [2, 2, 12], 1, 5]]);
  scene.environment = env; scene.environmentIntensity = 0.7;
  const obj = shadows(scene3()); scene.add(obj);
  const cam = new THREE.OrthographicCamera(0, 1, 1, 0, 0.1, 20); cam.position.z = 6;
  const light = () => { const l = new THREE.DirectionalLight(0xffffff, 1); l.castShadow = true; l.shadow.mapSize.set(3072, 3072);
    Object.assign(l.shadow.camera, { left: -2.6, right: 2.6, top: 2.6, bottom: -2.6, near: 0.5, far: 16 }); l.shadow.bias = -0.001; l.shadow.normalBias = 0.005; scene.add(l, l.target); return l; };
  const key = light(), dome = light(), pts = [];
  for (const [x, y] of [[57, 112], [461, 112], [34, 600], [484, 602]]) { const l = new THREE.PointLight(0xffffff, 0, 3.2, 1.6); l.position.set(X(x), Y(y), 0.75); l.castShadow = true; l.shadow.mapSize.set(1024, 1024); l.shadow.bias = -0.004; l.shadow.normalBias = 0.01; scene.add(l); pts.push([l, X(x), Y(y)]); }
  const ham = (i, b) => { let f = 1, o = 0; while (i > 0) { f /= b; o += f * (i % b); i = Math.floor(i / b); } return o; };
  const shot = (mode) => (i) => {
    const jx = ham(i + 1, 2) - 0.5, jy = ham(i + 1, 3) - 0.5, a = ham(i + 1, 5), b = ham(i + 1, 7), P = PX * S;
    cam.left = (-w / 2 + jx) / P; cam.right = (w / 2 + jx) / P; cam.top = (h / 2 + jy) / P; cam.bottom = (-h / 2 + jy) / P; cam.updateProjectionMatrix();
    const day = mode === 'day';
    scene.environmentIntensity = day ? 0.7 : 0;
    key.position.set(-2.2 + a, 4.6 + b * 0.9, 4.0); key.color.set(0xf6f0f2); key.intensity = day ? 2.5 : 0;
    const ph = a * Math.PI * 2, ct = Math.sqrt(1 - b * 0.96), st = Math.sqrt(1 - ct * ct);
    dome.position.set(Math.cos(ph) * st * 5, Math.sin(ph) * st * 5 + 0.6, ct * 5 + 0.3); dome.color.set(0xb0acd0); dome.intensity = day ? 1.4 : 0;
    pts.forEach(([l, x, y], j) => { l.intensity = day ? 0 : 1.5; l.position.set(x + (a - 0.5) * 0.2, y + (b - 0.5) * 0.12, 0.72 + 0.2 * ham(i + 1 + j, 3)); });
    r.render(scene, cam);
  };
  const masks = (pick) => {
    const old = []; obj.traverse((o) => { if (o.isMesh) { old.push([o, o.material]); o.material = new THREE.MeshBasicMaterial({ color: new THREE.Color(...pick(o.material, o)), toneMapped: false, side: THREE.DoubleSide }); } });
    const m = accumulate(r, 8, shot('day')); old.forEach(([o, k]) => { o.material = k; });
    return toPng(m, (R, G, B) => [R, G, B]);
  };
  const id = (x) => (x ? 1 : 0);
  return { frames: 1, render(i, n) {
    return { day: toPng(accumulate(r, n || 48, shot('day')), (R, G, B) => [R, G, B]), candle: toPng(accumulate(r, n || 48, shot('c')), (R, G, B) => [R, G, B]),
      m1: masks((m) => [id(m === MAT.iron), id(m === M.wax), id(m === M.seal)]), m2: masks((m) => [id(m === M.paper), id(m === M.void), id(m === M.dark)]), m3: masks((m, o) => [id(o.userData.wall), 0, 0]) };
  } };
}
