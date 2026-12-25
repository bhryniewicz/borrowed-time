// Napęd wajchy: rury, siłownik, zawór z gwizdkiem i wziernik (współrzędne panelu 519×1080, y w dół; kadr x od 370).
// Każda warstwa osobno: `id` (numer części) i `nrm` (normalna); tony, obrys, cień i ruch – pack.py.
// Części: 1 rura, 2 kołnierze, 3 śruby, 4 czerwony zawór, 5 szkło, 6 tłoczysko, 7 otwór, 8 korpus siłownika / gwizdka.
import * as THREE from 'three';
const X0 = 370, W = 150, H = 1080, S = 4, UP = 0, SIDE = Math.PI / 2;
const V = (x, y, z = 0) => new THREE.Vector3(x - X0 - W / 2, H / 2 - y, z);
const mats = [];
const mat = (id) => {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; void main(){ n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, 0., 0., 1.) : vec4(k * .5 + .5, 1.); }' });
  mats.push(m); return m;
};
const add = (g, geo, id, x, y, z = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat(id)); m.position.copy(V(x, y, z)); m.rotation.z = rz; g.add(m); return m; };
// bryła obrotowa: profil [[t wzdłuż osi, promień]…], oś pionowa (UP) albo pozioma (SIDE)
const turn = (g, x, y, a, prof, id, z = 0) => add(g, new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 48), id, x, y, z, a);
const pipe = (g, x0, y0, x1, y1, r, id = 1) => add(g, new THREE.CylinderGeometry(r, r, Math.hypot(x1 - x0, y1 - y0), 40), id, (x0 + x1) / 2, (y0 + y1) / 2, 0, y0 === y1 ? SIDE : UP);
const bolt = (g, x, y, z = 24, r = 2) => add(g, new THREE.SphereGeometry(r, 16, 12), 3, x, y, z);
// para kołnierzy z rowkiem uszczelki i śrubami
const flange = (g, x, y, a, r, h = 4) => {
  turn(g, x, y, a, [[-h - 1, r - 4], [-h, r - 1], [-h + 1, r], [-1, r], [-.9, r - 3], [.9, r - 3], [1, r], [h - 1, r], [h, r - 1], [h + 1, r - 4]], 2);
};
const L = {};
{ // PION: króciec na osi wajchy → wziernik → za kręgiem → półka → kolano u góry
  const g = L.main = new THREE.Group(), x = 508, r = 8;
  pipe(g, x, 102, x, 268, r); pipe(g, x, 322, x, 566, r);
  const e = new THREE.CurvePath(); e.add(new THREE.QuadraticBezierCurve3(V(x, 104), V(x, 84), V(490, 84)));
  g.add(new THREE.Mesh(new THREE.TubeGeometry(e, 40, r, 24), mat(1)));
  flange(g, x, 106, UP, 12); flange(g, 488, 84, SIDE, 12);
  flange(g, x, 236, UP, 12);
  // wziernik: szkło między dwoma gniazdami, dwa pręty osłony
  pipe(g, x, 262, x, 326, 7, 5);
  for (const s of [-1, 1]) turn(g, x, 295 + s * 31, UP, [[-6, 7], [-6, 11], [-5, 12], [5, 12], [6, 11], [6, 7]], 2);
  for (const d of [-9.5]) add(g, new THREE.CylinderGeometry(1.1, 1.1, 62, 12), 6, x + d, 295, 12);
  // trójnik na osi wajchy + zaślepka ze spustem
  flange(g, x, 502, UP, 12);
  turn(g, x, 541, UP, [[-17, 8], [-17, 10], [-15, 11], [15, 11], [17, 10], [17, 8]], 2);
  pipe(g, 496, 541, x, 541, 8, 2); turn(g, 499, 541, SIDE, [[-3, 8], [-3, 12], [-2, 13], [2, 13], [3, 12], [3, 8]], 2);
  turn(g, x, 566, UP, [[-5, 2], [-5, 9], [-3, 11], [2, 11], [3, 9], [3, 2]], 2);
  pipe(g, x, 568, x, 578, 3, 6);
}
{ // POZIOM: kolano → korpus zaworu → kołnierz w łuku kaptura
  const g = L.top = new THREE.Group(), y = 84;
  pipe(g, 376, y, 500, y, 8);
  turn(g, 379, y, SIDE, [[-4, 8], [-4, 12], [-3, 14], [3, 14], [4, 13], [5, 9]], 2);
  bolt(g, 379, 76); bolt(g, 379, 92);
  // korpus zaworu
  turn(g, 428, y, SIDE, [[-20, 8], [-20, 12], [-15, 12], [-14, 10], [14, 10], [15, 12], [20, 12], [20, 8]], 2);
}
{ // GWIZDEK nad zaworem: szyjka, misa ze szczeliną, dzwon, kołpak
  const g = L.whistle = new THREE.Group(), x = 428;
  pipe(g, x, 58, x, 78, 4); turn(g, x, 70, UP, [[-3, 4], [-3, 7], [3, 7], [3, 4]], 2);
  turn(g, x, 56, UP, [[-4, 4], [-1, 8], [3, 8], [3, 3]], 2);
  pipe(g, x, 48, x, 54, 5, 7);
  turn(g, x, 39, UP, [[-9, 7], [-9, 8], [6, 8], [9, 6], [11, 2], [11, 0]], 8);
  turn(g, x, 27, UP, [[-2, 2], [0, 3], [2, 2], [3, 0]], 2);
}
for (let i = 0; i < 6; i++) { // KOŁO ZAWORU: 5 ramion = 72° na pętlę
  const g = L[`wheel${i}`] = new THREE.Group(), c = [428, 84, 30], a = i * Math.PI * 2 / 30;
  add(g, new THREE.TorusGeometry(12, 2.5, 16, 48), 4, ...c);
  for (let k = 0; k < 5; k++) { const b = Math.PI / 2 - a + k * Math.PI * 2 / 5; add(g, new THREE.CylinderGeometry(1.5, 1.5, 12, 12), 4, c[0] + 6 * Math.cos(b), c[1] - 6 * Math.sin(b), 30, b + Math.PI / 2); }
  add(g, new THREE.SphereGeometry(3.6, 20, 14), 3, c[0], c[1], 32);
}
{ // SIŁOWNIK pod wajchą i przewód do ołtarza
  const g = L.act = new THREE.Group(), x = 430;
  pipe(g, x, 666, x, 812, 5);
  pipe(g, x, 624, x, 670, 10, 8);
  turn(g, x, 626, UP, [[-4, 9], [-4, 12], [2, 12], [3, 11], [5, 6], [8, 6], [8, 3]], 2);
  turn(g, x, 666, UP, [[-7, 5], [-4, 10], [-3, 12], [4, 12], [4, 9]], 2);
  flange(g, x, 742, UP, 8, 4);
  turn(g, x, 808, UP, [[-4, 6], [-4, 11], [1, 11], [2, 9], [5, 6]], 2);
}
{ const g = L.rod = new THREE.Group(); pipe(g, 430, 582, 430, 624, 4, 6); turn(g, 430, 595, UP, [[-4, 3], [-4, 7], [4, 7], [4, 3]], 2); }

const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S, false); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300); cam.position.z = 150;
window.layers = Object.keys(L);
window.shoot = (k, p) => { const s = new THREE.Scene(); s.add(L[k]); for (const m of mats) m.uniforms.mode.value = p === 'id' ? 0 : 1; r.render(s, cam); return r.domElement.toDataURL('image/png'); };
window.ready = true;
