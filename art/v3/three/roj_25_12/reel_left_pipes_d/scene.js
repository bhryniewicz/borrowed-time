// Zwykły automat, lewa strona: rura W MURZE. Panel 519×1080, y w dół; lico muru z = 0, rura za nim (z < 0).
// Mur jest prawdziwą płytą z wykutymi otworami i zasłania rurę (id 10 → przezroczyste w pack.py).
// Części: 1 rura, 2 złącza, 3 śruby, 4 czerwona piasta, 5 szkło, 6 pręty/ramiona, 7 kamień (ościeże, gruz), 8 rama kraty, 9 dno kanału, 10 mur.
import * as THREE from 'three';
const W = 519, H = 1080, S = 4, UP = 0, SIDE = Math.PI / 2, Z = -14, R = 8, X = 22, PX = 79, VY = 527;
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
const mats = [];
const mat = (id) => {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; void main(){ n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, 0., 0., 1.) : vec4(k * .5 + .5, 1.); }' });
  mats.push(m); return m;
};
const add = (g, geo, id, x, y, z = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat(id)); m.position.copy(V(x, y, z)); m.rotation.z = rz; g.add(m); return m; };
const turn = (g, x, y, a, prof, id, z = Z) => add(g, new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 48), id, x, y, z, a);
const pipe = (g, x0, y0, x1, y1, r = R, id = 1, z = Z) => add(g, new THREE.CylinderGeometry(r, r, Math.hypot(x1 - x0, y1 - y0), 40), id, (x0 + x1) / 2, (y0 + y1) / 2, z, y0 === y1 ? SIDE : UP);
const box = (g, x, y, w, h, d, id, z = 0) => add(g, new THREE.BoxGeometry(w, h, d), id, x, y, z);
const bolt = (g, x, y, z = 5, r = 2) => add(g, new THREE.SphereGeometry(r, 16, 12), 3, x, y, z);
const ring = (g, x, y, a, r = 12, h = 6) => turn(g, x, y, a, [[-h, r - 4], [-h, r - 1], [-h + 1.5, r], [-1.6, r], [-.8, r - 3], [.8, r - 3], [1.6, r], [h - 1.5, r], [h, r - 1], [h, r - 4]], 2);
const bend = (g, pts) => g.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.QuadraticBezierCurve3(...pts.map((p) => V(...p))), 48, R, 32), mat(1)));

let seed = 5; const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
// Otwory: wielokąt „grubo" (narożniki), krawędzie łamane co ~6 px. d = szerokość ościeża.
const HOLES = [
  { p: [[7, 60], [27, 56], [40, 62], [43, 80], [41, 96], [35, 108], [15, 110], [5, 100], [4, 76]], j: 2.2, d: 5.5 },
  { p: [[7, 241], [39, 241], [39, 279], [7, 279]], j: 0, d: 3 },                                          // krata 1
  { p: [[8, 318], [24, 312], [38, 320], [39, 341], [43, 356], [42, 380], [37, 393], [31, 403], [12, 400], [5, 382], [6, 352], [4, 336]], j: 2.4, d: 5.5 },
  { p: [[7, 490], [25, 484], [41, 490], [44, 518], [42, 548], [33, 562], [11, 558], [4, 530]], j: 2.4, d: 5.5 },   // trójnik
  { p: [[64, 456], [80, 451], [95, 457], [96, 488], [93, 512], [97, 530], [95, 557], [81, 564], [65, 559], [61, 535], [64, 505], [61, 480]], j: 2.2, d: 5.5 }, // węzeł w filarze
  { p: [[12, 742], [30, 735], [40, 748], [38, 772], [29, 787], [12, 780], [8, 757]], j: 2.4, d: 5.5 },
  { p: [[7, 888], [22, 882], [38, 888], [41, 906], [44, 914], [44, 942], [33, 953], [13, 951], [5, 930], [6, 908]], j: 2.2, d: 5.5 },       // kolano
  { p: [[63, 911], [94, 911], [94, 945], [63, 945]], j: 0, d: 3 },                                         // krata 2, cokół
];
const outline = (h) => {
  const o = [], n = h.p.length;
  for (let i = 0; i < n; i++) {
    const [ax, ay] = h.p[i], [bx, by] = h.p[(i + 1) % n], l = Math.hypot(bx - ax, by - ay), k = Math.max(1, Math.round(l / 6));
    for (let s = 0; s < k; s++) { const t = s / k, q = s ? (rnd() - .5) * 2 * h.j : 0; o.push([ax + (bx - ax) * t + (by - ay) / l * q, ay + (by - ay) * t - (bx - ax) / l * q]); }
  }
  return o;
};
const wall = new THREE.Group(), stone = new THREE.Group();
{
  const sh = new THREE.Shape([[0, 0], [W, 0], [W, H], [0, H]].map(([x, y]) => new THREE.Vector2(x - W / 2, H / 2 - y)));
  for (const h of HOLES) {
    const o = outline(h), n = o.length;
    sh.holes.push(new THREE.Path(o.map(([x, y]) => new THREE.Vector2(x - W / 2, H / 2 - y))));
    const inn = o.map(([x, y], i) => { // przesunięcie do środka po normalnej (wielokąt zgodnie z ruchem wskazówek, y w dół)
      const a = o[(i + n - 1) % n], b = o[(i + 1) % n], l = Math.hypot(b[0] - a[0], b[1] - a[1]) || 1, d = h.d * (h.j ? .6 + rnd() * .9 : 1);
      return [x - (b[1] - a[1]) / l * d, y + (b[0] - a[0]) / l * d];
    });
    const pos = [], nor = []; // ościeże leży PRZED rurą (z ≥ -4), a normalna jest jak dla głębokiego skosu – kamienna warga obejmuje rurę
    for (let i = 0; i < n; i++) { const k = (i + 1) % n, A = V(...o[i], 0), B = V(...o[k], 0), C = V(...inn[k], -4), D = V(...inn[i], -4), nn = B.clone().sub(A).cross(V(...inn[i], -10).sub(A)).normalize(); for (let z = 0; z < 6; z++) nor.push(nn.x, nn.y, nn.z); for (const q of [A, B, C, A, C, D]) pos.push(q.x, q.y, q.z); }
    const geo = new THREE.BufferGeometry(); geo.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); geo.setAttribute('normal', new THREE.Float32BufferAttribute(nor, 3));
    stone.add(new THREE.Mesh(geo, mat(7)));
    const bk = new THREE.Mesh(new THREE.ShapeGeometry(new THREE.Shape(o.map(([x, y]) => new THREE.Vector2(x - W / 2, H / 2 - y)))), mat(9)); bk.position.z = -30; stone.add(bk);
    if (h.j) { // gruz na dolnej wardze
      const yb = Math.max(...h.p.map((q) => q[1])), xs = h.p.filter((q) => q[1] > yb - 10).map((q) => q[0]), x0 = Math.min(...xs), x1 = Math.max(...xs);
      for (let i = 0; i < 4; i++) { const m = add(stone, new THREE.IcosahedronGeometry(2.2 + rnd() * 2.2, 0), 7, x0 + (x1 - x0) * (i + .5) / 4 + rnd() * 3, yb - 5 - rnd() * 3, -3, rnd() * 3); m.rotation.x = rnd() * 3; }
    }
  }
  wall.add(new THREE.Mesh(new THREE.ShapeGeometry(sh), mat(10)));
}
const L = { stone };
{ // RURY: pion x 22 + trójnik → filar, kolano → cokół
  const g = L.pipe = new THREE.Group();
  pipe(g, X, 40, X, 905); ring(g, X, 78, UP); ring(g, X, 356, UP);
  ring(g, X, 505, UP, 12, 4); ring(g, X, 546, UP, 12, 4); turn(g, X, VY, UP, [[-13, 6], [-13, 11], [13, 11], [13, 6]], 2);
  pipe(g, X, VY, PX, VY); ring(g, 37, VY, SIDE, 11.5, 3);
  bend(g, [[X, 903, Z], [X, 929, Z], [46, 929, Z]]); pipe(g, 46, 929, 110, 929); 
  // węzeł: szkło, korpus zaworu z kołnierzami
  pipe(g, PX, 440, PX, 575); pipe(g, PX, 468, PX, 500, 7.5, 5, Z + 6);
  for (const y of [466, 502]) turn(g, PX, y, UP, [[-4, 5], [-4, 11], [-3, 12], [3, 12], [4, 11], [4, 5]], 2, Z + 4);
  for (const d of [-9.5, 9.5]) pipe(g, PX + d, 469, PX + d, 499, 1.3, 6, Z + 12);
  turn(g, PX, VY, UP, [[-16, 6], [-16, 11], [-12, 11], [-11, 9.5], [-8, 13.5], [8, 13.5], [11, 9.5], [12, 11], [16, 11], [16, 6]], 2, Z + 2);
  turn(g, 66, VY, SIDE, [[-3, 6], [-3, 11.5], [3, 11.5], [3, 6]], 2, Z + 2);
  ring(g, PX, 553, UP, 12, 4);
}
{ // KRATY: rama na licu muru, pręty w poprzek rury
  const g = L.grate = new THREE.Group();
  const frame = (x, y, w, h, t) => { for (const s of [-1, 1]) { box(g, x, y + s * (h - t) / 2, w, t, 4, 8, 1); box(g, x + s * (w - t) / 2, y, t, h, 4, 8, 1); for (const q of [-1, 1]) bolt(g, x + s * (w - t) / 2, y + q * (h - t) / 2); } };
  frame(23, 260, 38, 44, 5); for (const y of [250, 260, 270]) pipe(g, 8, y, 38, y, 1.7, 6, -1);
  frame(78.5, 928, 37, 40, 5); for (const x of [69, 78.5, 88]) pipe(g, x, 912, x, 944, 1.7, 6, -1);
}
for (let i = 0; i < 6; i++) { // pokrętło bez wieńca: cztery żelazne ramiona z gałkami; 90°/6 na klatkę = pętla
  const g = L[`arm${i}`] = new THREE.Group();
  for (let k = 0; k < 4; k++) { const b = Math.PI / 4 - i * Math.PI / 12 + k * Math.PI / 2, c = Math.cos(b), s = Math.sin(b);
    add(g, new THREE.CylinderGeometry(2.5, 2.5, 12, 12), 6, PX + c * 7, VY - s * 7, 6, b + Math.PI / 2); add(g, new THREE.SphereGeometry(4, 16, 12), 6, PX + c * 13, VY - s * 13, 7); }
  add(g, new THREE.SphereGeometry(5.4, 20, 14), 4, PX, VY, 8);
}
const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S, false); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300); cam.position.z = 150;
window.layers = Object.keys(L);
window.shoot = (k, p) => { const s = new THREE.Scene(); s.add(L[k]); if (k === 'stone' || k === 'pipe') s.add(wall); if (k === 'pipe') s.add(stone); for (const m of mats) m.uniforms.mode.value = p === 'id' ? 0 : 1; r.render(s, cam); return r.domElement.toDataURL('image/png'); };
window.ready = true;
