// Zwykły automat: pion za wajchą + rozdzielacz pod bębnami (współrzędne panelu 519×1080, y w dół).
// Warstwy osobno: `id` (część) i `nrm` (normalna); tony, obrys, cień i ruch – pack.py.
// Części: 1 rura, 2 kołnierze/kształtki, 3 śruby, 4 czerwony zawór, 5 szkło, 6 pręty/trzpienie, 8 obejmy i płyta w murze.
import * as THREE from 'three';
const W = 520, H = 1080, S = 4, UP = 0, SIDE = Math.PI / 2;
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
const mats = [];
const mat = (id) => {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; void main(){ n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, 0., 0., 1.) : vec4(k * .5 + .5, 1.); }' });
  mats.push(m); return m;
};
const add = (g, geo, id, x, y, z = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat(id)); m.position.copy(V(x, y, z)); m.rotation.z = rz; g.add(m); return m; };
const turn = (g, x, y, a, prof, id, z = 0) => add(g, new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 48), id, x, y, z, a);
const pipe = (g, x0, y0, x1, y1, r, id = 1, z = 0) => add(g, new THREE.CylinderGeometry(r, r, Math.hypot(x1 - x0, y1 - y0), 40), id, (x0 + x1) / 2, (y0 + y1) / 2, z, y0 === y1 ? SIDE : UP);
const bolt = (g, x, y, z = 30, r = 2.2) => add(g, new THREE.SphereGeometry(r, 16, 12), 3, x, y, z);
const bend = (g, pts, r) => g.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.QuadraticBezierCurve3(...pts.map((p) => V(...p))), 48, r, 32), mat(1)));
// podwójny pierścień (jak złącza rur Alembiku)
const ring = (g, x, y, a, r, h = 7) => turn(g, x, y, a, [[-h, r - 4], [-h, r - 1], [-h + 1.5, r], [-1.8, r], [-.8, r - 3.5], [.8, r - 3.5], [1.8, r], [h - 1.5, r], [h, r - 1], [h, r - 4]], 2);
// trójnik: korpus wzdłuż `a` z grubszymi brzegami
const body = (g, x, y, a, r, h) => turn(g, x, y, a, [[-h, r - 5], [-h, r], [-h + 1, r + 1], [-h + 5, r + 1], [-h + 6, r - 1], [h - 6, r - 1], [h - 5, r + 1], [h - 1, r + 1], [h, r], [h, r - 5]], 2);
const box = (g, x, y, w, h, d, id, z = 0) => add(g, new THREE.BoxGeometry(w, h, d), id, x, y, z);

const L = {}, X = 494, R = 10, Y = 592, Q = 7.5;
{ // PION: płyta w murze → zawór → złącze → wziernik → obejma → trójnik na osi wajchy → kolano
  const g = L.riser = new THREE.Group();
  box(g, X, 84, 42, 34, 4, 8, -14);
  for (const [a, b] of [[-17, -13], [17, -13], [-17, 13], [17, 13]]) bolt(g, X + a, 84 + b);
  bend(g, [[X, 84, -20], [X, 82, 12], [X, 112, 0]], R);
  ring(g, X, 116, UP, 16);
  pipe(g, X, 112, X, 288, R); pipe(g, X, 336, X, 570, R);
  body(g, X, 164, UP, 14, 23); pipe(g, X, 158, X, 170, 5, 6, 16);
  ring(g, X, 236, UP, 16);
  pipe(g, X, 280, X, 344, 8.5, 5);
  for (const s of [-1, 1]) turn(g, X, 312 + s * 29, UP, [[-7, 8], [-7, 14], [-6, 15], [6, 15], [7, 14], [7, 8]], 2);
  for (const d of [-11, 11]) pipe(g, X + d, 288, X + d, 336, 1.2, 6, 12);
  // obejma: opaska na rurze, uszy w murze
  box(g, X, 472, 46, 12, 3, 8, -8); turn(g, X, 472, UP, [[-8, 9], [-8, 13], [-7, 14], [7, 14], [8, 13], [8, 9]], 8);
  bolt(g, X - 18.5, 472); bolt(g, X + 18.5, 472);
  body(g, X, 541, UP, 14, 23);
  // oś wajchy wchodzi w bok trójnika: pierścień + okrągła pokrywa łożyska
  turn(g, 481, 541, SIDE, [[-4, 9], [-4, 12], [-3, 13], [2, 13], [3, 12], [3, 9]], 2, 10);
  { const m = turn(g, X + 1, 541, UP, [[0, 10], [4, 9.5], [6, 7], [6.5, 0]], 1, 20); m.rotation.x = Math.PI / 2; }
  add(g, new THREE.SphereGeometry(3.4, 20, 14), 3, X + 1, 541, 36);
  bend(g, [[X, 568, 0], [X, Y, 0], [X - 24, Y, 0]], R - 1);
  ring(g, X, 573, UP, 15, 5);
  ring(g, X - 28, Y, SIDE, 14, 6);
}
{ // ROZDZIELACZ pod oknem bębnów: trzy króćce, cienki spust do filara
  const g = L.feed = new THREE.Group();
  pipe(g, 146, Y, X - 22, Y, Q);
  for (const x of [160, 259, 358]) {
    body(g, x, Y, SIDE, 10, 17);
    pipe(g, x, 574, x, Y, 6, 1, 4);
    turn(g, x, 576, UP, [[-4, 5], [-4, 11], [-3, 12], [2, 12], [3, 11], [3, 5]], 2, 6);
  }
  turn(g, 138, Y, SIDE, [[-6, 4], [-6, 8], [-2, 12], [4, 12], [5, 11], [5, 5]], 2);
  pipe(g, 106, Y, 136, Y, 4.5);
  turn(g, 109, Y, SIDE, [[-4, 4], [-4, 11], [2, 11], [4, 8], [4, 4]], 8);
  body(g, 412, Y, SIDE, 10, 16);
}
const wheel = (g, x, y, r, t, n, a, hub) => {
  add(g, new THREE.TorusGeometry(r - t, t, 16, 48), 4, x, y, 34);
  for (let k = 0; k < n; k++) { const b = Math.PI / 2 - a + k * Math.PI * 2 / n, l = r - t; add(g, new THREE.CylinderGeometry(t * .62, t * .62, l, 12), 4, x + l / 2 * Math.cos(b), y - l / 2 * Math.sin(b), 34, b + Math.PI / 2); }
  add(g, new THREE.SphereGeometry(hub, 20, 14), 3, x, y, 36);
};
for (let i = 0; i < 6; i++) wheel(L[`wheel${i}`] = new THREE.Group(), X, 164, 17, 2.7, 5, i * Math.PI * 2 / 30, 4);
wheel(L.small = new THREE.Group(), 412, Y - 1, 11, 2.3, 4, Math.PI / 4, 2.6);

const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S, false); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300); cam.position.z = 150;
window.layers = Object.keys(L);
window.shoot = (k, p) => { const s = new THREE.Scene(); s.add(L[k]); for (const m of mats) m.uniforms.mode.value = p === 'id' ? 0 : 1; r.render(s, cam); return r.domElement.toDataURL('image/png'); };
window.ready = true;
