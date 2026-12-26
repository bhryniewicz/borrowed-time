// Rzeźba: gładko zlewane bryły (SDF) na siatce -> surface nets -> BufferGeometry z kolorem w wierzchołkach.
import { THREE } from './kit.js';
export class Clay {
  constructor(min, max, h) {
    this.min = min; this.h = h; this.n = min.map((a, i) => Math.ceil((max[i] - a) / h) + 1);
    const N = this.n[0] * this.n[1] * this.n[2]; this.d = new Float32Array(N).fill(9); this.c = new Float32Array(N * 3);
  }
  #each(lo, hi, fn) {
    const { min, h, n } = this, a = lo.map((v, i) => Math.max(0, Math.floor((v - min[i]) / h))), b = hi.map((v, i) => Math.min(n[i] - 1, Math.ceil((v - min[i]) / h)));
    for (let k = a[2]; k <= b[2]; k++) for (let j = a[1]; j <= b[1]; j++) for (let i = a[0], q = i + n[0] * (j + n[1] * k); i <= b[0]; i++, q++) fn(q, min[0] + i * h, min[1] + j * h, min[2] + k * h);
  }
  #add(lo, hi, f, col, k) {
    const m = k + .15, C = new THREE.Color(col), { d, c } = this;
    this.#each(lo.map((v) => v - m), hi.map((v) => v + m), (q, x, y, z) => {
      const e = f(x, y, z), o = d[q]; if (e > o + k) return;
      const t = Math.min(1, Math.max(0, .5 + .5 * (o - e) / k)); d[q] = o + (e - o) * t - k * t * (1 - t);
      const u = t * t * (3 - 2 * t); c[q * 3] += (C.r - c[q * 3]) * u; c[q * 3 + 1] += (C.g - c[q * 3 + 1]) * u; c[q * 3 + 2] += (C.b - c[q * 3 + 2]) * u;
    });
  }
  static cone(a, b, ra, rb) {
    const v = b.map((x, i) => x - a[i]), L = v[0] ** 2 + v[1] ** 2 + v[2] ** 2;
    return (x, y, z) => { x -= a[0]; y -= a[1]; z -= a[2]; const t = Math.min(1, Math.max(0, (x * v[0] + y * v[1] + z * v[2]) / L)); return Math.hypot(x - v[0] * t, y - v[1] * t, z - v[2] * t) - ra - (rb - ra) * t; };
  }
  rc(a, b, ra, rb, col, k = .15) { const R = Math.max(ra, rb); this.#add(a.map((v, i) => Math.min(v, b[i]) - R), a.map((v, i) => Math.max(v, b[i]) + R), Clay.cone(a, b, ra, rb), col, k); }
  el(p, r, col, k = .15, rot = [0, 0, 0]) {
    const m = new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(...rot)).transpose().elements, R = Math.max(...r);
    this.#add(p.map((v) => v - R), p.map((v) => v + R), (x, y, z) => {
      x -= p[0]; y -= p[1]; z -= p[2]; const X = m[0] * x + m[4] * y + m[8] * z, Y = m[1] * x + m[5] * y + m[9] * z, Z = m[2] * x + m[6] * y + m[10] * z;
      const k0 = Math.hypot(X / r[0], Y / r[1], Z / r[2]), k1 = Math.hypot(X / r[0] ** 2, Y / r[1] ** 2, Z / r[2] ** 2); return k1 < 1e-6 ? -Math.min(...r) : k0 * (k0 - 1) / k1;
    }, col, k);
  }
  /** rowek / wgłębienie; col = przyciemnienie koloru w środku */
  cut(a, b, ra, rb, k = .08, dark = .45) {
    const f = Clay.cone(a, b, ra, rb), m = k + .1, { d, c } = this, R = Math.max(ra, rb) + m;
    this.#each(a.map((v, i) => Math.min(v, b[i]) - R), a.map((v, i) => Math.max(v, b[i]) + R), (q, x, y, z) => {
      const e = -f(x, y, z), o = d[q], t = Math.min(1, Math.max(0, .5 - .5 * (o - e) / k)); d[q] = o + (e - o) * t + k * t * (1 - t);
      const g = 1 - (1 - dark) * t; c[q * 3] *= g; c[q * 3 + 1] *= g; c[q * 3 + 2] *= g;
    });
  }
  /** linia rysowana w planie (x,y) i rzucona na przód rzeźby: r<0 = rowek mięśnia, r>0 = ścięgno/żyła */
  line(pts, r, col, zmax = 9) {
    const { d, min, h, n } = this, cv = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(p[0], p[1], 0))), m = Math.max(4, Math.ceil(cv.getLength() / .12)), Q = [];
    for (let i = 0; i <= m; i++) { const p = cv.getPoint(i / m), a = Math.round((p.x - min[0]) / h), b = Math.round((p.y - min[1]) / h); let k = Math.min(n[2] - 1, Math.floor((zmax - min[2]) / h)); while (k > 0 && d[a + n[0] * (b + n[1] * k)] > 0) k--; Q.push(k > 0 ? [p.x, p.y, min[2] + k * h] : null); }
    const R = Math.abs(r), w = (i) => R * (.35 + .65 * Math.sin(Math.PI * Math.min(1, Math.max(0, i / m))));
    for (let i = 0; i < m; i++) if (Q[i] && Q[i + 1] && Math.abs(Q[i][2] - Q[i + 1][2]) < .3) { const off = (q) => [q[0], q[1], q[2] + (r < 0 ? R * .35 : 0)]; r < 0 ? this.cut(off(Q[i]), off(Q[i + 1]), w(i), w(i + 1), .07, .4) : this.rc(Q[i], Q[i + 1], w(i), w(i + 1), col, .07); }
  }
  geometry() {
    const { d, c, n, min, h } = this, [nx, ny, nz] = n, id = new Int32Array(d.length).fill(-1), P = [], C = [], I = [], off = [0, 1, nx, nx + 1, nx * ny, nx * ny + 1, nx * ny + nx, nx * ny + nx + 1];
    const E = [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]];
    for (let k = 0; k < nz - 1; k++) for (let j = 0; j < ny - 1; j++) for (let i = 0; i < nx - 1; i++) {
      const q = i + nx * (j + ny * k); let s = 0; for (let o = 0; o < 8; o++) if (d[q + off[o]] < 0) s++;
      if (!s || s === 8) continue; let x = 0, y = 0, z = 0, m = 0;
      for (const [a, b] of E) { const u = d[q + off[a]], v = d[q + off[b]]; if ((u < 0) === (v < 0)) continue; const t = u / (u - v); x += (a & 1) + ((b & 1) - (a & 1)) * t; y += (a >> 1 & 1) + ((b >> 1 & 1) - (a >> 1 & 1)) * t; z += (a >> 2) + ((b >> 2) - (a >> 2)) * t; m++; }
      id[q] = P.length / 3; P.push(min[0] + (i + x / m) * h, min[1] + (j + y / m) * h, min[2] + (k + z / m) * h); C.push(c[q * 3], c[q * 3 + 1], c[q * 3 + 2]);
    }
    const quad = (a, b, e, f, s) => { if (a < 0 || b < 0 || e < 0 || f < 0) return; s ? I.push(a, b, e, a, e, f) : I.push(a, e, b, a, f, e); };
    for (let k = 1; k < nz - 1; k++) for (let j = 1; j < ny - 1; j++) for (let i = 1; i < nx - 1; i++) {
      const q = i + nx * (j + ny * k), s = d[q] < 0, Y = nx, Z = nx * ny;
      if (s !== d[q + 1] < 0) quad(id[q - Y - Z], id[q - Z], id[q], id[q - Y], s);
      if (s !== d[q + Y] < 0) quad(id[q - 1 - Z], id[q - 1], id[q], id[q - Z], s);
      if (s !== d[q + Z] < 0) quad(id[q - 1 - Y], id[q - Y], id[q], id[q - 1], s);
    }
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(C, 3)); g.setIndex(I); g.computeVertexNormals(); return g;
  }
}
/** rura o zmiennym promieniu po krzywej; r(t), opcjonalnie karby */
export function tube(pts, r, seg = 80, rad = 18) {
  const cv = new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p))), fr = cv.computeFrenetFrames(seg), P = [], I = [], U = [];
  for (let i = 0; i <= seg; i++) { const t = i / seg, p = cv.getPointAt(t), R = r(t); for (let j = 0; j <= rad; j++) { const a = j / rad * Math.PI * 2, n = fr.normals[i], b = fr.binormals[i]; P.push(...[0, 1, 2].map((e) => p.getComponent(e) + (n.getComponent(e) * Math.cos(a) + b.getComponent(e) * Math.sin(a)) * R)); U.push(j / rad, t); } }
  for (let i = 0; i < seg; i++) for (let j = 0; j < rad; j++) { const a = i * (rad + 1) + j, b = a + rad + 1; I.push(a, b, a + 1, b, b + 1, a + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(U, 2)); g.setIndex(I); g.computeVertexNormals(); return g;
}
/** powierzchnia parametryczna f(u,v)->[x,y,z] */
export function sheet(f, nu, nv) {
  const P = [], I = []; for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) P.push(...f(i / nu, j / nv));
  for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const a = i * (nv + 1) + j, b = a + nv + 1; I.push(a, b, a + 1, b, b + 1, a + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setIndex(I); g.computeVertexNormals(); return g;
}
