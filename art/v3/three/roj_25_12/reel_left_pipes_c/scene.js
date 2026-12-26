// Zwykły automat, lewa strona: lustro obudowy wajchy (oś y 543) + rura po gzymsie do osi wajchy. Współrzędne panelu 519×1080, y w dół.
// Przebiegi: id (część), nrm (normalna), z (głębokość). Tony, skóra panelu, cień i ruch – pack.py.
// Części: 1 metal, 2 śruby, 3 tarcza manometru, 4 czerwony chwyt, 5 szkło, 6 ciemna szczelina.
import * as THREE from 'three';
const W = 519, H = 1080, S = 4, SIDE = Math.PI / 2;
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
const mats = [];
const mat = (id) => {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; varying float d; void main(){ n = normalMatrix * normal; d = (modelMatrix * vec4(position, 1.)).z; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; varying float d; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, 0., 0., 1.) : mode == 1 ? vec4(k * .5 + .5, 1.) : vec4(vec3((d + 80.) / 160.), 1.); }' });
  mats.push(m); return m;
};
const add = (g, geo, id, x, y, z = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat(id)); m.position.copy(V(x, y, z)); m.rotation.z = rz; g.add(m); return m; };
// bryła obrotowa o osi poziomej: profil [x panelu, promień]
const hor = (g, y, prof, z = 0, id = 1) => add(g, new THREE.LatheGeometry(prof.map(([x, r]) => new THREE.Vector2(r, -(x - prof[0][0]))), 96), id, prof[0][0], y, z, SIDE);
// oś pionowa: profil [y panelu, promień]
const ver = (g, x, prof, z = 0, id = 1) => add(g, new THREE.LatheGeometry(prof.map(([y, r]) => new THREE.Vector2(r, prof[0][0] - y)), 64), id, x, prof[0][0], z);
// oś do widza: profil [z, promień]
const face = (g, x, y, prof, id = 1) => { const m = add(g, new THREE.LatheGeometry(prof.map(([z, r]) => new THREE.Vector2(r, z)), 64), id, x, y); m.rotation.x = Math.PI / 2; return m; };
const drum = (g, y, a, b, r, z, c = 2) => hor(g, y, [[a, 0], [a, r - c], [a + c, r], [b - c, r], [b, r - c], [b, 0]], z);
const bolt = (g, x, y, z = 20, r = 2.2) => add(g, new THREE.SphereGeometry(r, 16, 12), 2, x, y, z);
const tube = (g, pts, r, n = 48) => g.add(new THREE.Mesh(new THREE.TubeGeometry(new THREE.QuadraticBezierCurve3(...pts.map((p) => V(...p))), n, r, 32), mat(1)));

const L = {}, AX = 543, PX = 22, PY = 591;
{
  const g = L.base = new THREE.Group();
  // OBUDOWA – lustro obudowy wajchy (518 - x)
  drum(g, AX, 73, 97, 53, -45, 3); drum(g, AX, 65, 71, 54, -45, 1.5); drum(g, AX, 43, 63, 38, -30, 3);
  hor(g, AX, [[42, 0], [42, 34], [75, 34], [75, 0]], -30, 6);
  // PION: rozeta w murze, złącze z gwizdkiem, wziernik, kolano w oś obudowy
  face(g, PX, 386, [[-20, 18], [-17, 18], [-15.5, 16.5], [-15.5, 0]]); face(g, PX, 386, [[-15, 9.6], [-15, 0]], 6);
  for (const [a, b] of [[-11, -10], [11, -10], [-13, 7], [13, 7]]) bolt(g, PX + a, 386 + b, -14, 2);
  tube(g, [[PX, 387, -18], [PX, 386, 0], [PX, 404, 0]], 8);
  ver(g, PX, [[402, 8], [430, 8]]); ver(g, PX, [[468, 8], [530, 8]]);
  ver(g, PX, [[409, 7], [409, 12], [411, 13], [417, 13], [419, 12], [419, 7]]);
  tube(g, [[PX + 10, 414, 0], [42, 414, 0], [42, 409, 0]], 3, 24); ver(g, 42, [[403, 0], [403, 4.5], [407, 4.5], [409, 3]]);
  ver(g, PX, [[430, 6], [468, 6]], 0, 5); for (const d of [-9.5, 9.5]) ver(g, PX + d, [[430, 1.6], [468, 1.6]], 6);
  for (const y of [429, 469]) ver(g, PX, [[y - 5, 7], [y - 5, 11], [y - 4, 12], [y + 4, 12], [y + 5, 11], [y + 5, 7]]);
  ver(g, PX, [[506, 7], [506, 12], [508, 13], [513, 13], [515, 12], [515, 7]]);
  tube(g, [[PX, 526, 0], [PX, AX, 0], [38, AX, 0]], 8.5);
  // MANOMETR na króćcu nad bębnem
  ver(g, 80, [[478, 4], [492, 4]], 4); ver(g, 80, [[484, 0], [484, 8], [492, 8], [492, 0]], 4);
  face(g, 80, 465, [[4, 17], [12, 17], [16, 15], [16, 12.5], [12, 11.5]]);
  face(g, 80, 465, [[11, 12.2], [11, 0]], 3);
  // RURA pod bębnami: od bębna do osi wajchy
  hor(g, PY, [[93, 6], [416, 6]]);
  for (const [a, b] of [[93, 102], [408, 416.5]]) hor(g, PY, [[a, 5], [a, 8.5], [a + 1.5, 9.5], [b - 1.5, 9.5], [b, 8.5], [b, 5]]);
  for (const x of [159, 259, 358]) hor(g, PY, [[x - 7, 5], [x - 7, 7.5], [x - 6, 8.5], [x - 2, 8.5], [x - 1, 7], [x + 1, 7], [x + 2, 8.5], [x + 6, 8.5], [x + 7, 7.5], [x + 7, 5]]);
  for (const x of [159, 259, 358]) ver(g, x, [[577, 4.5], [586, 4.5]], 0);
  for (const x of [209, 308]) { hor(g, PY, [[x - 4, 5], [x - 4, 7.5], [x + 4, 7.5], [x + 4, 5]], 1); bolt(g, x, PY - 1, 8, 2); }
}
// POKRĘTŁO radełkowane na osi (6 klatek = jeden ząb)
for (let i = 0; i < 6; i++) {
  const g = L[`knurl${i}`] = new THREE.Group(), n = 9;
  hor(g, AX, [[33, 0], [33, 17], [42, 17], [42, 0]], -4);
  for (let k = 0; k < n; k++) { const a = (k + i / 6) * Math.PI * 2 / n, m = add(g, new THREE.BoxGeometry(9.6, 5.5, 5), 1, 37.5, AX - 17 * Math.sin(a), -4 + 17 * Math.cos(a)); m.rotation.x = -a; }
}
// DŹWIGNIA zaworu; odchyłki w stopniach
[4, 7, 11, 14, 11, 7].forEach((a, i) => {
  const g = L[`arm${i}`] = new THREE.Group(), t = a * Math.PI / 180, len = 52, at = (k) => [53 - k * Math.sin(t), 526 - k * Math.cos(t)];
  const rod = (p, q, r, id, z = 24) => { const [x0, y0] = at(p), [x1, y1] = at(q); add(g, new THREE.CylinderGeometry(r, r, q - p, 32), id, (x0 + x1) / 2, (y0 + y1) / 2, z, t); };
  rod(0, len, 4.9, 1); rod(43, 47, 6.4, 1); add(g, new THREE.SphereGeometry(8, 32, 24), 4, ...at(55), 24);
});
{ const g = L.cap = new THREE.Group(); face(g, 53, 526, [[20, 9.5], [30, 9.5], [32, 8], [32, 4.5], [30, 4], [30, 0]]); bolt(g, 53, 526, 31, 2.6); }

const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S, false); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400); cam.position.z = 150;
window.layers = Object.keys(L);
window.shoot = (k, p) => { const s = new THREE.Scene(); s.add(L[k]); for (const m of mats) m.uniforms.mode.value = { id: 0, nrm: 1, z: 2 }[p]; r.render(s, cam); return r.domElement.toDataURL('image/png'); };
window.ready = true;
