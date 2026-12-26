// Zwykły automat, wersja LEWA: pion w pasie muru -> kolano -> kolektor pod bębnami; kociołek we wnęce filara.
// Współrzędne panelu 519×1080 (y w dół). Przebiegi: id części, normalna, głębokość. Tony i faktura: pack.py.
// Części: 1 rura, 2 złącza/kociołek, 3 śruby, 4 tarcza manometru, 5 szkło, 6 czerwona gałka, 7 tło wnęki, 8 płyty obejm, 9 kamień wnęki.
import * as THREE from 'three';
const W = 519, H = 1080, S = 4, UP = 0, SIDE = Math.PI / 2;
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
const mats = [];
const mat = (id) => {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelMatrix * vec4(position, 1.); z = p.z; gl_Position = projectionMatrix * viewMatrix * p; }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; varying float z; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, 0., 0., 1.) : mode == 1 ? vec4(k * .5 + .5, 1.) : vec4(vec3((z + 40.) / 100.), 1.); }' });
  mats.push(m); return m;
};
const add = (g, geo, id, x, y, z = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat(id)); m.position.copy(V(x, y, z)); m.rotation.z = rz; g.add(m); return m; };
const turn = (g, x, y, a, prof, id, z = 0) => add(g, new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 64), id, x, y, z, a);
const pipe = (g, x0, y0, x1, y1, r, id = 1, z = 0) => add(g, new THREE.CylinderGeometry(r, r, Math.hypot(x1 - x0, y1 - y0), 48), id, (x0 + x1) / 2, (y0 + y1) / 2, z, y0 === y1 ? SIDE : UP);
const bolt = (g, x, y, z, r = 2.1) => add(g, new THREE.SphereGeometry(r, 16, 12), 3, x, y, z);
const bend = (g, pts, r) => g.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.QuadraticBezierCurve3(...pts.map((p) => V(...p))), 48, r, 40), mat(1)));
const ring = (g, x, y, a, r, h, id = 2, z = 0) => turn(g, x, y, a, [[-h, r - 5], [-h, r - 1.4], [-h + 1.4, r], [h - 1.4, r], [h, r - 1.4], [h, r - 5]], id, z);
const disc = (g, x, y, z, prof, id) => { const m = turn(g, x, y, UP, prof, id, z); m.rotation.x = Math.PI / 2; return m; };
const box = (g, x, y, w, h, d, id, z) => add(g, new THREE.BoxGeometry(w, h, d), id, x, y, z);

const L = {}, g = L.base = new THREE.Group();
const X = 22, R = 8.5, Y = 594, Q = 5, B = 79.5;
// WLOT z muru: rozeta, rura wychodzi z otworu i schodzi
disc(g, X, 70, -12, [[0, 0], [0, 17], [2, 17], [4, 15], [4, 11.5]], 8);
disc(g, X, 70, -8, [[0, 0], [0, 11.5]], 7);
for (let k = 0; k < 4; k++) bolt(g, X + 14 * Math.cos(Math.PI / 4 + k * SIDE), 70 + 14 * Math.sin(Math.PI / 4 + k * SIDE), -8, 1.9);
bend(g, [[X, 72, -10], [X, 66, 8], [X, 100, 0]], R);
ring(g, X, 101, UP, 12, 4.5);
pipe(g, X, 99, X, 572, R);
// obejmy na środkach cegieł
const strap = (y) => { box(g, X, y, 36, 13, 3, 8, -3); ring(g, X, y, UP, 11, 4.5, 8); for (const d of [-14.2, 14.2]) bolt(g, X + d, y, -1, 2.4); };
[138, 258, 381, 556].forEach(strap);
for (const y of [196, 320]) { ring(g, X, y - 3.4, UP, 10.4, 2.6); ring(g, X, y + 3.4, UP, 10.4, 2.6); }   // kielichowe złącza: nie wystają za x 31 przy wsporniku proporca
// upust pary: krótki króciec w prawo z korpusem
ring(g, X, 446, UP, 11.5, 7); pipe(g, X, 446, X + 15, 446, 3.4); ring(g, X + 15, 446, SIDE, 5.2, 2);
// korpus zaworu na wysokości osi wajchy: dźwignia (osobna warstwa), odnoga do kociołka
ring(g, X, 495, UP, 12.5, 3); ring(g, X, 510, UP, 11.6, 13); ring(g, X, 525, UP, 12.5, 3);
disc(g, X, 510, 9, [[0, 8.5], [3, 8], [5, 6], [5, 0]], 1);
// KOLANO i kolektor
bend(g, [[X, 570, 0], [X, Y, 0], [X + 22, Y, 0]], R - .6);
ring(g, X, 572, UP, 11, 3); ring(g, X + 24, Y, SIDE, 10, 3.5); ring(g, X + 31, Y, SIDE, 7.6, 2.6);
pipe(g, X + 24, Y, 372, Y, Q);
for (const x of [159, 259, 358]) {
  pipe(g, x, 579, x, Y, 6, 1, 3); ring(g, x, 580.5, UP, 12.5, 2.6, 2, 5);
  ring(g, x, Y, SIDE, 7.6, 10);
}
for (const x of [116, 209, 308]) { ring(g, x, Y, SIDE, 7, 2.6, 8); }
turn(g, 372, Y, SIDE, [[-5, 0], [-5, 5], [-3, 7.8], [3, 7.4], [3, 4]], 2);
// WNĘKA z ostrołukiem w trzonie filara
const arch = (w, top, bot, k) => { const s = new THREE.Shape(); s.moveTo(-w, -bot); s.lineTo(-w, -top - k); s.quadraticCurveTo(-w * .9, -top - k * .3, 0, -top); s.quadraticCurveTo(w * .9, -top - k * .3, w, -top - k); s.lineTo(w, -bot); s.closePath(); return s; };
{ const f = arch(20, 433, 578, 20); f.holes.push(arch(16.2, 438, 574.5, 18));
  add(g, new THREE.ExtrudeGeometry(f, { depth: 2, bevelEnabled: true, bevelSize: 1.2, bevelThickness: 2, bevelSegments: 2, curveSegments: 24 }), 9, B, 0, -14);
  add(g, new THREE.ShapeGeometry(arch(17, 437, 576, 18), 24), 7, B, 0, -28); }
// KOCIOŁEK: kopuły, dwie opaski z nitami, wsporniki
turn(g, B, 510, UP, [[-47, 0], [-46, 5], [-42, 9.5], [-36, 12.4], [-32, 13.2], [32, 13.2], [36, 12.4], [42, 9.5], [46, 5], [47, 0]], 2, -8);
for (const y of [476, 512, 544]) { ring(g, B, y, UP, 15, 2.6, 2, -8); }
for (const y of [476, 544]) for (const d of [-10, 10]) bolt(g, B + d, y, 3, 1.5);
pipe(g, B, 554, B, Y, 5, 1, -6); ring(g, B, 565, UP, 8.4, 2.6, 2, -6); ring(g, B, Y, SIDE, 8, 8.5);
pipe(g, B, 452, B, 466, 3.2, 1, -8); ring(g, B, 459, UP, 6, 2.2, 2, -8); ring(g, B, 451.5, UP, 4.6, 1.8, 2, -8);
// odnoga pion -> kociołek
pipe(g, X, 510, B - 10, 510, 4, 1, -4); ring(g, 41, 510, SIDE, 7, 2.6, 2, -4); ring(g, 58.5, 510, SIDE, 7.5, 2.4, 2, -4);
// manometr i wziernik na płaszczu
disc(g, B, 495, 6, [[0, 0], [0, 12.4], [3, 12.4], [5, 11], [5, 9], [2, 8.6]], 2); disc(g, B, 495, 9.2, [[0, 0], [0, 8.8]], 4);
{ const c = (w, h) => { const s = new THREE.Shape(); s.absarc(0, h, w, 0, Math.PI); s.absarc(0, -h, w, Math.PI, Math.PI * 2); s.closePath(); return s; };
  const f = c(5.6, 6.5); f.holes.push(c(3.3, 6.5));
  add(g, new THREE.ExtrudeGeometry(f, { depth: 2, bevelEnabled: true, bevelSize: .8, bevelThickness: 1, bevelSegments: 2 }), 2, B, 528, 5);
  add(g, new THREE.ShapeGeometry(c(3.6, 6.7), 16), 5, B, 528, 6); }
// DŹWIGNIA – mały odpowiednik wajchy: szary pręt, bordowa gałka; kąt od pionu
for (const a of [38, 48, 58, 66, 74, 84]) {
  const q = L[`lever${a}`] = new THREE.Group(), t = a * Math.PI / 180, l = 23, sx = Math.sin(t), cy = Math.cos(t);
  add(q, new THREE.CylinderGeometry(1.9, 2.5, l, 24), 1, X + sx * l / 2, 510 - cy * l / 2, 19, -t);
  add(q, new THREE.SphereGeometry(4.2, 24, 16), 3, X, 510, 17);
  add(q, new THREE.SphereGeometry(5.4, 32, 24), 6, X + sx * l, 510 - cy * l, 20);
}

const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S, false); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300); cam.position.z = 150;
window.layers = Object.keys(L);
window.shoot = (k, p) => { const s = new THREE.Scene(); s.add(L[k]); for (const m of mats) m.uniforms.mode.value = ['id', 'nrm', 'dep'].indexOf(p); r.render(s, cam); return r.domElement.toDataURL('image/png'); };
window.ready = true;
