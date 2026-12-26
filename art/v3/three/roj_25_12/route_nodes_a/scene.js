// Trasa pietra, kierunek A: zeliwne medaliony na linie windy. 1 jednostka = 1 px pliku (x2 gry), (0,0) = punkt na linie.
import * as THREE from 'three';
const SS = 4;
const C = { iron: 0x6b697f, irond: 0x3c3b4a, irondd: 0x26252f, bone: 0xe9cdc6, boned: 0xb18b8b, flesh: 0xb48782, fleshd: 0x7d5a5a,
  hole: 0x120d12, ecto: 0x86c886, ectod: 0x4f7751, scab: 0x5a171c, blood: 0xa01820, alarm: 0xff2a22, wood: 0x6d4a44, gold: 0xd2a657,
  goldd: 0x7f5f30, steel: 0x9b9eab, enamel: 0x2b2a36 };
const r = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true });
r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap; r.setClearColor(0, 0);
const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 600);
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);
let scene, nid;
const mat = (c, o = {}) => new THREE.MeshPhongMaterial({ color: c, shininess: 26, specular: 0x3a3436, ...o });
const add = (g, m, p, x = 0, y = 0, z = 0) => { const e = new THREE.Mesh(g, typeof m === 'number' ? mat(m) : m);
  e.position.set(x, y, z); e.castShadow = e.receiveShadow = true; e.userData.id = nid++; p.add(e); return e; };
const grp = (p, x = 0, y = 0, z = 0) => { const g = new THREE.Group(); g.position.set(x, y, z); p.add(g); return g; };
const lathe = (pts, n = 96) => { const g = new THREE.LatheGeometry(pts.map(([a, b]) => new THREE.Vector2(a, b)), n); g.rotateX(Math.PI / 2); return g; };
const shp = (pts) => new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y)));
const ext = (s, d, b = 1) => new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: b, bevelThickness: b, bevelSegments: 3, curveSegments: 20 });

// ---- bryly z funkcji odleglosci (miekkie zlewanie) -> siatka (surface nets)
const smin = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * .25; };
const smax = (a, b, k) => -smin(-a, -b, k);
const el = (x, y, z, cx, cy, cz, a, b, c) => { const X = (x - cx) / a, Y = (y - cy) / b, Z = (z - cz) / c, k = Math.hypot(X, Y, Z); return (k - 1) * Math.min(a, b, c) * (k > 1 ? 1 : 1); };
const cap = (x, y, z, ax, ay, az, bx, by, bz, r1, r2) => { const ux = bx - ax, uy = by - ay, uz = bz - az;
  const t = Math.min(1, Math.max(0, ((x - ax) * ux + (y - ay) * uy + (z - az) * uz) / (ux * ux + uy * uy + uz * uz)));
  return Math.hypot(x - ax - ux * t, y - ay - uy * t, z - az - uz * t) - r1 - (r2 - r1) * t; };
function sdf(f, [X0, Y0, Z0, X1, Y1, Z1], s, col) {
  const nx = Math.ceil((X1 - X0) / s) + 1, ny = Math.ceil((Y1 - Y0) / s) + 1, nz = Math.ceil((Z1 - Z0) / s) + 1;
  const g = new Float32Array(nx * ny * nz), I = (i, j, k) => i + nx * (j + ny * k);
  for (let k = 0; k < nz; k++) for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) g[I(i, j, k)] = f(X0 + i * s, Y0 + j * s, Z0 + k * s);
  const vid = new Int32Array(nx * ny * nz).fill(-1), P = [], N = [], K = [], T = [], c = new THREE.Color();
  for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
    let n = 0, x = 0, y = 0, z = 0;
    for (let a = 0; a < 8; a++) for (const b of [1, 2, 4]) { if (a & b) continue; const q = a | b;
      const A = [a & 1, a >> 1 & 1, a >> 2], B = [q & 1, q >> 1 & 1, q >> 2], u = g[I(i + A[0], j + A[1], k + A[2])], v = g[I(i + B[0], j + B[1], k + B[2])];
      if ((u < 0) === (v < 0)) continue; const t = u / (u - v); n++; x += A[0] + (B[0] - A[0]) * t; y += A[1] + (B[1] - A[1]) * t; z += A[2] + (B[2] - A[2]) * t; }
    if (!n) continue; vid[I(i, j, k)] = P.length / 3; const p = [X0 + (i + x / n) * s, Y0 + (j + y / n) * s, Z0 + (k + z / n) * s], e = .35; P.push(...p);
    const d = [f(p[0] + e, p[1], p[2]) - f(p[0] - e, p[1], p[2]), f(p[0], p[1] + e, p[2]) - f(p[0], p[1] - e, p[2]), f(p[0], p[1], p[2] + e) - f(p[0], p[1], p[2] - e)], l = Math.hypot(...d) || 1;
    N.push(d[0] / l, d[1] / l, d[2] / l); c.setHex(col(...p)); K.push(c.r, c.g, c.b);
  }
  const quad = (a, b, c2, d, fl) => { if (Math.min(a, b, c2, d) < 0) return; fl ? T.push(a, b, c2, a, c2, d) : T.push(a, c2, b, a, d, c2); };
  for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) { const u = g[I(i, j, k)] < 0;
    if (u !== g[I(i + 1, j, k)] < 0) quad(vid[I(i, j - 1, k - 1)], vid[I(i, j, k - 1)], vid[I(i, j, k)], vid[I(i, j - 1, k)], u);
    if (u !== g[I(i, j + 1, k)] < 0) quad(vid[I(i - 1, j, k - 1)], vid[I(i - 1, j, k)], vid[I(i, j, k)], vid[I(i, j, k - 1)], u);
    if (u !== g[I(i, j, k + 1)] < 0) quad(vid[I(i - 1, j - 1, k)], vid[I(i, j - 1, k)], vid[I(i, j, k)], vid[I(i - 1, j, k)], u); }
  const G = new THREE.BufferGeometry(); G.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); G.setAttribute('normal', new THREE.Float32BufferAttribute(N, 3));
  G.setAttribute('color', new THREE.Float32BufferAttribute(K, 3)); G.setIndex(T); return G;
}
const vmat = (o = {}) => mat(0xffffff, { vertexColors: true, side: THREE.DoubleSide, ...o });

// ---- wspolne czesci
function rope(p, x0, x1, y = 0, c = 0x85808f) {                         // 3 zwoje; powtarza sie co 16
  add(new THREE.CylinderGeometry(2.6, 2.6, x1 - x0, 12), C.irondd, p, (x0 + x1) / 2, y).rotation.z = Math.PI / 2;
  for (let s = 0; s < 3; s++) { const pts = []; for (let x = x0; x <= x1; x += 2) { const a = x / 48 * 6.28319 + s * 2.0944; pts.push(V(x, y + Math.sin(a) * 2.9, Math.cos(a) * 2.9)); }
    add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), pts.length * 2, 2.7, 10), c, p); }
}
function hanger(p, top) {                                 // zacisk na linie + ogniwo do medalionu
  const g = grp(p);
  add(new THREE.TorusGeometry(6, 2.3, 12, 40), C.steel, g, 0, -(top + 5) / 2 - 3, 5).scale.set(.9, 1.25, 1);
  add(ext(shp([[-9, 8], [9, 8], [11, 5], [11, -5], [6, -10], [-6, -10], [-11, -5], [-11, 5]]), 6, 1.4), C.iron, g, 0, 0, 5);
  add(new THREE.SphereGeometry(3.1, 20, 14), C.bone, g, 0, -.5, 12.5).scale.z = .6;
}
function body(p, R, field, rim = C.iron, rivets = 8) {    // talerz: misa, dwustopniowy rant, nity
  const g = grp(p);
  add(lathe([[0, 0], [R - 10, 0], [R - 8, 2]]), mat(field, { side: 2, shininess: 40 }), g, 0, 0, 1);
  add(lathe([[R - 10, 0], [R - 9, 6.5], [R - 7, 8], [R - 1.8, 8], [R, 6], [R, -6]]), mat(rim, { side: 2 }), g); const rid = nid - 1;
  add(new THREE.TorusGeometry(R - 10.5, 1.5, 10, 90), C.irond, g, 0, 0, 5);
  for (const [q, w, c] of [[1.8, 1.1, 0xc9a09a], [8.2, .8, C.flesh]]) add(new THREE.TorusGeometry(R - q, w, 8, 110), c, g, 0, 0, 7.6).userData.id = rid;
  for (let i = 0; i < rivets; i++) { const a = (i + .5) / rivets * 6.28319; add(new THREE.SphereGeometry(2.1, 14, 10), C.flesh, g, Math.cos(a) * (R - 4.8), Math.sin(a) * (R - 4.8), 8).scale.z = .7; }
  return g;
}
const horn = (p, s, pts, r0, c0, c1) => { const cv = new THREE.CatmullRomCurve3(pts.map(([x, y, z]) => V(x * s, y, z))), n = 34, A = [];
  for (let i = 0; i <= n; i++) A.push(cv.getPoint(i / n)); const a = new THREE.Color(c0), b = new THREE.Color(c1);
  const bb = new THREE.Box3().setFromPoints(A).expandByScalar(r0 + 2);
  add(sdf((x, y, z) => { let d = 1e9; for (let i = 0; i < n; i++) { const t = i / n, rr = (k) => r0 * (1 - k) ** .75 * (1 + .07 * Math.cos(k * 44)) + .7;
    d = Math.min(d, cap(x, y, z, A[i].x, A[i].y, A[i].z, A[i + 1].x, A[i + 1].y, A[i + 1].z, rr(t), rr(t + 1 / n))); } return d; },
  [bb.min.x, bb.min.y, bb.min.z, bb.max.x, bb.max.y, bb.max.z], .9, (x, y, z) => { let m = 1e9, t = 0; A.forEach((q, i) => { const d = Math.hypot(x - q.x, y - q.y, z - q.z); if (d < m) { m = d; t = i / n; } });
    return a.clone().lerp(b, Math.min(1, t * 1.25) ** 1.2).getHex(); }), vmat({ shininess: 50 }), p); };
function skull(p, k, eye) {                               // k = skala; kosc zlana z czaszki, policzkow i szczeki
  const g = grp(p); g.scale.setScalar(k);
  const sock = (x, y, z) => { const X = Math.abs(x); return Math.min(el(X + (y + 1) * .28, y, z, 10.2, -1, 15, 7.6, 6.8, 11), Math.max(Math.abs(x) * 1.5 + (y + 11.5) * .9 - 3.2, -(y + 17), 6 - z)); };
  const f = (x, y, z) => { const X = Math.abs(x);
    let d = el(X, y, z, 0, 8, 2, 23, 20, 15); d = smin(d, el(X, y, z, 13, -6, 5, 9.5, 8, 9), 7); d = smin(d, el(X, y, z, 0, -13, 4, 12, 13, 10), 7);
    d = smin(d, cap(X, y, z, 3, 3.5, 15, 17, 9, 10, 2.8, 2.2), 4);
    d = smax(d, -sock(x, y, z), 1.6);
    if (y < -17) d = smax(d, -(Math.max(Math.abs(((X + 2.6) % 5.2) - 2.6) - .8, 9 - z)), .8);
    return smax(d, -(y + 27), 3); };
  add(sdf(f, [-27, -29, -10, 27, 31, 24], .75, (x, y, z) => sock(x, y, z) < 1.1 ? C.hole : y < -17.5 && Math.abs(((Math.abs(x) + 2.6) % 5.2) - 2.6) < 1 ? 0x3a2226 : y > 20 ? C.boned : C.bone), vmat(), g);
  if (eye) for (const s of [-1, 1]) add(new THREE.SphereGeometry(3.3, 18, 14), mat(eye, { emissive: eye, emissiveIntensity: .9 }), g, s * 9.6, -1.5, 12);
  return g;
}
const nodes = {
  battle(p) {
    const m = grp(p, 0, -70); body(m, 54, 0x33323f);
    for (const s of [-1, 1]) {                            // skrzyzowane: mlot i klucz
      const t = grp(m, 0, -3, 6); t.rotation.z = -s * .74;
      add(new THREE.CylinderGeometry(2.9, 3.3, 78, 16), C.wood, t, 0, -2);
      add(new THREE.CylinderGeometry(4, 4, 6, 16), C.steel, t, 0, -38);
      if (s < 0) { add(ext(shp([[-13, -6], [9, -6], [14, -2], [14, 3], [9, 7], [-13, 7]]), 8, 1.6), C.steel, t, 0, 35, -4); }
      else { const a = []; for (let i = 0; i <= 30; i++) { const q = 2.1 + i / 30 * 5.2; a.push([Math.cos(q) * 11.5, Math.sin(q) * 11.5]); } for (let i = 30; i >= 0; i--) { const q = 2.1 + i / 30 * 5.2; a.push([Math.cos(q) * 5, Math.sin(q) * 5]); }
        add(ext(shp(a), 7, 1.4), C.steel, t, 0, 36, -3); }
    }
    const gh = grp(m, 0, -2, 11), hem = (x) => -25 + 4.2 * Math.cos(x * .42);
    const f = (x, y, z) => { const zz = z * 1.5, w = 15.5 + Math.max(0, -y) * .13; let d = y > 9 ? Math.hypot(x, y - 9, zz) - w : Math.hypot(x, zz) - w;
      d = smin(d, cap(Math.abs(x), y, zz, 13, 0, 4, 23, 7 - (x > 0 ? 5 : 0), 9, 5, 3.6), 5); d = smax(d, hem(x) - y, 3); d /= 1.5;
      const e = Math.min(el(Math.abs(x), y, z, 6, 10, 10, 3.7, 5.4, 9), el(x, y, z, 0, -1.5, 11, 3.6, 4.4, 9)); return smax(d, -e, 1); };
    const e2 = (x, y, z) => Math.min(el(Math.abs(x), y, z, 6, 10, 10, 3.7, 5.4, 9), el(x, y, z, 0, -1.5, 11, 3.6, 4.4, 9));
    add(sdf(f, [-30, -34, -14, 30, 29, 16], .75, (x, y, z) => e2(x, y, z) < .9 ? 0x10190f : new THREE.Color(C.ecto).lerp(new THREE.Color(C.ectod), Math.max(0, Math.min(1, (-y + 2) / 30))).getHex()), vmat({ emissive: 0x16301a }), gh);
  },
  mini_boss(p) {
    const m = grp(p, 0, -72); body(m, 53, C.scab, C.iron, 6);
    for (const s of [-1, 1]) horn(m, s, [[16, 12, 8], [32, 14, 11], [45, 24, 13], [49, 40, 14], [43, 53, 14]], 8.6, C.boned, C.bone);
    skull(m, 1.12).position.set(0, -5, 8);
  },
  boss(p) {
    const m = grp(p, 0, -81), R = 59;
    for (let i = 0; i < 12; i++) { const a = (i + .5) / 12 * 6.28319; const c = add(new THREE.ConeGeometry(6.2, 15, 4), C.irond, m, Math.cos(a) * (R + 3), Math.sin(a) * (R + 3), 0); c.rotation.z = a - Math.PI / 2; }
    body(m, R, C.blood, C.irond, 12); add(new THREE.TorusGeometry(R - 13, 1.1, 10, 90), C.alarm, m, 0, 0, 3);
    for (const s of [-1, 1]) horn(m, s, [[17, 6, 8], [36, 4, 12], [54, 13, 15], [61, 31, 16], [54, 48, 16], [45, 55, 15]], 11, C.boned, C.bone);
    skull(m, 1.32, C.alarm).position.set(0, -14, 9);
    const c = grp(m, 0, 13, 13), zz = [];                 // korona: stal, czerwony kamien
    for (const [x, y] of [[-25, 0], [-29, 20], [-17, 11], [-12, 26], [-5, 13], [0, 32], [5, 13], [12, 26], [17, 11], [29, 20], [25, 0]]) zz.push([x, y]);
    add(ext(shp(zz), 9, 1.6), C.steel, c, 0, 0, 1); add(ext(shp([[-26, -3], [26, -3], [26, 4], [-26, 4]]), 12, 1.6), 0xc9c4cb, c, 0, 0, 1);
    const gem = mat(C.alarm, { emissive: 0x8a0a0c, shininess: 90 }); const q = add(new THREE.OctahedronGeometry(5.6), gem, c, 0, 1.5, 15); q.scale.z = .5;
    for (const [x, y, z] of [[-29, 21, 6], [-12, 27, 6], [0, 33, 6], [12, 27, 6], [29, 21, 6]]) add(new THREE.SphereGeometry(2.8, 16, 12), C.bone, c, x, y, z);
  },
  shop(p) {
    const m = grp(p, 0, -70); body(m, 54, 0x3a3340, 0x66606e);
    add(ext(shp([[-40, -5], [40, -5], [37, 3], [-37, 3]]), 14, 1.5), C.wood, m, 0, -27, 2);   // lada
    const g = grp(m, -5, 2, 9); g.scale.setScalar(1.14);
    const f = (x, y, z) => { const a = Math.atan2(z, x); let d = el(x, y, z, 0, -7, 0, 25, 20, 14); d = smin(d, el(x, y, z, 0, -17, 0, 25.5, 9, 14), 6);
      d = smin(d, cap(x, y, z * 1.4, 0, 4, 0, 0, 17, 0, 11, 5.5), 7); const fl = 5.5 + Math.max(0, y - 18) * .8 + 1.6 * Math.cos(a * 7);
      d = smin(d, Math.max(Math.hypot(x, z * 1.4) - fl, 16 - y, y - 32 - 2.4 * Math.cos(a * 5 + 1)) * .75, 2.5);
      d = smax(d, -(Math.max(Math.hypot(x, z * 1.4) - fl + 3, 25 - y)), 1.5);
      return d + .55 * Math.sin(x * .55 + y * .2) * Math.exp(-(((y - 3) / 9) ** 2)); };
    add(sdf(f, [-32, -30, -24, 32, 38, 24], .75, (x, y) => y < -18 ? 0x9a6e68 : y > 19 ? 0xffe2d6 : 0xd0a49a), vmat({ shininess: 8 }), g);
    const tie = add(new THREE.TorusGeometry(8.4, 2.9, 12, 40), 0x7a1c22, g, 0, 17, 0); tie.rotation.x = Math.PI / 2; tie.scale.y = .8;
    for (const [x, l, z] of [[7, 12, -.35], [10, 10, -.9]]) { const c = add(new THREE.CapsuleGeometry(1.5, l, 6, 10), 0x7a1c22, g, x + 1, 9, 13); c.rotation.z = -z; }
    const coin = (x, y, z, rx, ry, k) => { const c = grp(m, x, y, z); c.scale.setScalar(k); c.rotation.set(rx, ry, 0); add(lathe([[0, -1.6], [9.4, -1.6], [10.4, -.6], [10.4, 1], [9.2, 2], [7.6, 2], [7, 1.1], [0, 1.1]], 48), mat(C.gold, { side: 2, shininess: 60, specular: 0x6a5530 }), c);
      add(ext(shp([[0, 4.6], [3.6, 0], [0, -4.6], [-3.6, 0]]), 1, .5), C.goldd, c, 0, 0, .8); };
    coin(33, -13, 16, -.2, .4, .95); coin(19, -13, 27, -.22, -.15, 1.25);
  },
};
const VIEWS = {
  battle: [160, 176, 80, 20], mini_boss: [160, 176, 80, 20], boss: [160, 176, 80, 20], shop: [160, 176, 80, 20],
  link: [192, 24, 96, 12], cap_l: [96, 176, 96, 20], cap_r: [96, 176, 0, 20], here: [96, 72, 48, 24],
};
function sheave(p, s) {                                   // krazek windy: lina schodzi na przeciwwage; s = -1 lewy, 1 prawy
  const R = 25, cx = s * 40, cy = -R - 4;
  rope(p, Math.min(0, cx) - (s > 0 ? 4 : 0), Math.max(0, cx) + (s < 0 ? 4 : 0), 0, s < 0 ? 0x85808f : 0x4c4957);
  const arc = []; for (let i = 0; i <= 16; i++) { const a = Math.PI / 2 - s * i / 16 * Math.PI / 2; arc.push(V(cx + Math.cos(a) * (R + 4), cy + Math.sin(a) * (R + 4), 0)); } arc.push(V(cx + s * (R + 4), cy - 44, 0));
  add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(arc), 60, 4.6, 14), s < 0 ? 0x6e6a7a : 0x454250, p);
  const w = grp(p, cx, cy, 0);
  add(new THREE.TorusGeometry(R - 3, 4.4, 16, 80), C.iron, w, 0, 0, 5); add(new THREE.TorusGeometry(R - 3, 1.2, 8, 80), C.flesh, w, 0, 0, 9.4);
  for (let i = 0; i < 6; i++) { const b = add(new THREE.BoxGeometry(4, 40, 4), C.irond, w, 0, 0, 5); b.rotation.z = i * Math.PI / 6 * 1; if (i > 2) b.visible = false; else b.rotation.z = i * Math.PI / 3 + .3; }
  add(new THREE.CylinderGeometry(7, 7, 8, 32), C.steel, w, 0, 0, 8).rotation.x = Math.PI / 2; add(new THREE.SphereGeometry(3.6, 20, 12), C.blood, w, 0, 0, 13);
  const q = grp(p, cx + s * (R + 4) - s * 7, cy - 60, 0);                 // przeciwwaga
  add(ext(shp([[-15, 14], [15, 14], [18, 10], [18, -22], [0, -34], [-18, -22], [-18, 10]]), 9, 2), C.iron, q, 0, -4, -3);
  add(ext(shp([[-9, 7], [9, 7], [11, 5], [11, -18], [0, -25], [-11, -18], [-11, 5]]), 2, 1), C.scab, q, 0, -4, 8);
  add(new THREE.BoxGeometry(3.4, 20, 3), C.bone, q, 0, -10, 12); add(new THREE.BoxGeometry(12, 3.4, 3), C.bone, q, 0, -6, 12);
}
const extra = {
  link(p) { rope(p, -128, 128); },
  cap_l(p) { sheave(p, -1); }, cap_r(p) { sheave(p, 1); },
  here(p) {                                               // wozek windy z czerwona lampa-strzalka
    for (const s of [-1, 1]) { const w = grp(p, s * 29, 5, 9); add(new THREE.CylinderGeometry(8, 8, 7, 40), C.steel, w).rotation.x = Math.PI / 2; add(new THREE.SphereGeometry(3.4, 18, 12), C.scab, w, 0, 0, 5); }
    add(ext(shp([[-36, 6], [36, 6], [36, 0], [28, -5], [-28, -5], [-36, 0]]), 6, 1.6), C.irond, p, 0, -6, 14);
    add(ext(shp([[-21, 1], [21, 1], [0, -31]]), 7, 2), C.steel, p, 0, -6, 18);
    const m = mat(C.alarm, { emissive: 0xe01818, shininess: 80 }); add(ext(shp([[-15, -2.5], [15, -2.5], [0, -25]]), 5, 1.4), m, p, 0, -5.5, 24);
  },
};
let cur = '';
function build(n) {
  if (cur === n) return; cur = n; nid = 1; scene = new THREE.Scene();
  scene.add(new THREE.HemisphereLight(0xb9b4d8, 0x3a2630, 1.15));
  const s = new THREE.DirectionalLight(0xffe6dc, 3.0); s.position.set(-150, 200, 210); s.castShadow = true; s.shadow.mapSize.set(2048, 2048); s.shadow.normalBias = .5; s.shadow.bias = -.001; s.shadow.radius = 4;
  Object.assign(s.shadow.camera, { left: -140, right: 140, top: 200, bottom: -200, near: 1, far: 700 }); s.target.position.set(0, -60, 0); scene.add(s, s.target);
  const b = new THREE.DirectionalLight(0x8a86b8, .7); b.position.set(120, -160, 60); b.target.position.set(0, -60, 0); scene.add(b, b.target);
  if (nodes[n]) { hanger(scene, 16); nodes[n](scene); } else extra[n](scene);
}
function render(n, pass) {
  build(n); const [w, h, ax, ay] = VIEWS[n];
  r.setSize(w * SS, h * SS, false); Object.assign(cam, { left: -ax, right: w - ax, top: ay, bottom: ay - h }); cam.position.z = 300; cam.updateProjectionMatrix();
  // rzut lekko z gory: grubosc zeliwa widac u dolu
  cam.projectionMatrix.multiply(new THREE.Matrix4().set(1, 0, 0, 0, 0, 1, .16, .16 * 300, 0, 0, 1, 0, 0, 0, 0, 1)); cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert();
  const old = new Map();
  if (pass === 'id') scene.traverse((o) => { if (o.isMesh) { old.set(o, o.material); const i = o.userData.id; o.material = new THREE.MeshBasicMaterial({ side: 2 }); o.material.color.setRGB((i * 37 % 251 + 4) / 255, (i * 91 % 253 + 2) / 255, i / 255, THREE.LinearSRGBColorSpace); } });
  r.outputColorSpace = pass === 'id' ? THREE.LinearSRGBColorSpace : THREE.SRGBColorSpace;
  r.render(scene, cam); for (const [o, m] of old) o.material = m; return r.domElement.toDataURL('image/png');
}
window.api = { render, names: Object.keys(VIEWS) }; window.ready = true;
