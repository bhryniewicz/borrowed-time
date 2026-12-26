// Zwykły automat, lewa strona: żeliwna skrzynia rozdzielcza w kamiennej niszy filara + krótkie rury (px panelu 519×1080, y w dół).
// Kanały `id`: R = część, G = głębokość z. `nrm` = normalna. Tony, faktura, osadzenie i ruch – pack.py.
// Części: 1 rura, 2 kołnierze, 3 śruby/nity, 4 czerwona gałka, 5 szkło, 6 kamień, 7 płyta skrzyni, 8 okucia, 9 pokrętło (szare), 10 wnęka (czerń), 11 ramię dźwigni, 12 tarcza pod pokrętłem
import * as THREE from 'three';
const W = 519, H = 1080, S = 4, UP = 0, SIDE = Math.PI / 2;
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
const mats = [];
const mat = (id) => {
  const m = new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 w = modelMatrix * vec4(position, 1.); z = w.z; gl_Position = projectionMatrix * viewMatrix * w; }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; varying float z; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, clamp((z + 40.) / 100., 0., 1.), 0., 1.) : vec4(k * .5 + .5, 1.); }' });
  mats.push(m); return m;
};
const add = (g, geo, id, x, y, z = 0, rz = 0) => { const m = new THREE.Mesh(geo, mat(id)); m.position.copy(V(x, y, z)); m.rotation.z = rz; g.add(m); return m; };
const turn = (g, x, y, a, prof, id, z = 0) => add(g, new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 48), id, x, y, z, a);
const rod = (g, x0, y0, x1, y1, r, id = 1, z = 0) => add(g, new THREE.CylinderGeometry(r, r, Math.hypot(x1 - x0, y1 - y0), 40), id, (x0 + x1) / 2, (y0 + y1) / 2, z, Math.atan2(x1 - x0, y1 - y0) );
const bolt = (g, x, y, z, r = 2) => add(g, new THREE.SphereGeometry(r, 16, 12), 3, x, y, z);
// kołnierz: gruby pierścień ze ściętymi krawędziami
const ring = (g, x, y, a, r, h, z = 0, id = 2) => turn(g, x, y, a, [[-h, 1], [-h, r - 1.5], [-h + 1.5, r], [h - 1.5, r], [h, r - 1.5], [h, 1]], id, z);
// płaska bryła z fazą – punkty w px panelu
const slab = (g, pts, id, z, d, b, holes = []) => {
  const p2 = (q) => q.map(([x, y]) => new THREE.Vector2(x - W / 2, H / 2 - y));
  const s = new THREE.Shape(p2(pts)); for (const h of holes) s.holes.push(new THREE.Path(p2(h)));
  const m = new THREE.Mesh(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: b > 0, bevelSize: b, bevelThickness: b, bevelOffset: -b, bevelSegments: 1, curveSegments: 24 }), mat(id)); m.position.z = z; g.add(m); return m;
};
const rect = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
const CX = 68;
// skrzynia ze ściętym daszkiem
const roof = (w, yb, ys, ya) => [[CX - w, yb], [CX - w, ys], [CX - 7, ya], [CX + 7, ya], [CX + w, ys], [CX + w, yb]];

const L = {}, Y = 591;
{
  const g = L.base = new THREE.Group();
  // KAMIENNA OBRAMÓWKA: węgary, nadproże z klińcem, próg
  slab(g, roof(31, 588, 496, 480), 10, -36, 1, 0);
  for (const s of [1, -1]) {
    const f = ([x, y]) => [s > 0 ? x : 2 * CX - x, y];
    for (const [a, b] of [[499, 539], [541.5, 584]]) slab(g, [[29.5, a], [39, a], [39, b], [29.5, b]].map(f), 6, -14, 8, 2);
    slab(g, [[29.5, 486], [58.5, 470], [60, 485], [39, 496.5], [29.5, 496.5]].map(f), 6, -14, 8, 2);
  }
  slab(g, [[61, 464], [75, 464], [73.5, 487], [62.5, 487]], 6, -12, 11, 2.2);
  slab(g, rect(25, 584, 111, 605), 6, -14, 12, 2.6);
  // SKRZYNIA: odlew, listwa z nitami, wziernik i pokrętło obok siebie, palenisko
  slab(g, roof(28, 583, 501, 487), 7, -28, 16, 3.4);
  slab(g, rect(41, 505, 95, 513), 8, -10, 5, 1.8);
  for (const x of [46, 68, 90]) bolt(g, x, 509, 0, 2.3);
  slab(g, rect(47, 555, 89, 578), 8, -10, 3.5, 1.8);
  for (const y of [561, 567.4, 573.8]) slab(g, rect(51, y - 1.5, 85, y + 1.5), 10, 0, 1, 0);
  add(g, new THREE.TorusGeometry(10, 3.2, 16, 48), 8, 54, 534, -3);
  slab(g, Array.from({ length: 32 }, (_, i) => [54 + 8.4 * Math.cos(i * Math.PI / 16), 534 + 8.4 * Math.sin(i * Math.PI / 16)]), 5, -4, 1, 0);
  slab(g, Array.from({ length: 32 }, (_, i) => [83 + 11 * Math.cos(i * Math.PI / 16), 534 + 11 * Math.sin(i * Math.PI / 16)]), 12, -6, 1, 0);
  // króciec pary w lewym węgarze
  ring(g, 29, 552, SIDE, 7.5, 2.4, -4); rod(g, 19, 552, 29, 552, 4.4, 1, -4); add(g, new THREE.SphereGeometry(4.4, 20, 14), 1, 19, 552, -4); rod(g, 19, 552, 19, 540, 4.4, 1, -4); ring(g, 19, 541, UP, 6.4, 2.4, -4);
  // KOLEKTOR: z progu do trójnika (spust do walut) i pod bęben 1, potem w kamień
  ring(g, 113, Y, SIDE, 10.5, 2.6, 0); rod(g, 112, Y, 178, Y, 7);
  ring(g, 136, Y, SIDE, 9.6, 12, 0); ring(g, 125.5, Y, SIDE, 10.6, 1.8); ring(g, 146.5, Y, SIDE, 10.6, 1.8);
  rod(g, 136, Y, 136, 676, 8); ring(g, 136, 606, UP, 11.5, 3); ring(g, 136, 671, UP, 12.5, 3.4);
  slab(g, rect(120, 673, 152, 680), 8, -6, 8, 1.8);
  ring(g, 177, Y, SIDE, 10.5, 2.6);
  const riser = (x) => { ring(g, x, 586, UP, 7, 6, 2); ring(g, x, 580.5, UP, 10, 2.4, 3); };
  riser(161);
  // bębny 2 i 3: rura widoczna tylko w niszach gzymsu
  for (const x of [259, 358]) {
    slab(g, rect(x - 23, 582, x + 23, 601), 10, -30, 1, 0);
    rod(g, x - 23, Y, x + 23, Y, 7, 1, -8); ring(g, x, Y, SIDE, 9.2, 9, -4); riser(x);
  }
}
// pokrętło: czteroramienny klucz z kulkami (nie koło), 6 klatek po 15°
for (let i = 0; i < 6; i++) {
  const g = L[`knob${i}`] = new THREE.Group(), x = 83, y = 534;
  for (let k = 0; k < 4; k++) { const a = k * Math.PI / 2 + i * Math.PI / 12 + .35, c = Math.cos(a), s = Math.sin(a); rod(g, x, y, x + 9.5 * c, y + 9.5 * s, 2.7, 9, 8); add(g, new THREE.SphereGeometry(3.4, 16, 12), 9, x + 9.5 * c, y + 9.5 * s, 9); }
  add(g, new THREE.SphereGeometry(4.6, 24, 16), 9, x, y, 9);
}
// dźwignia spustu: kąt od pionu w dół (stopnie); 0 = spoczynek
[32, 10, -10].forEach((d, i) => {
  const g = L[`lever${i}`] = new THREE.Group(), a = d * Math.PI / 180, x = 118 - 29 * Math.sin(a), y = 594 + 29 * Math.cos(a);
  add(g, new THREE.SphereGeometry(5.4, 20, 14), 3, 118, 594, 10); rod(g, 118, 594, x, y, 3.9, 11, 10); add(g, new THREE.SphereGeometry(5.6, 24, 16), 4, x, y, 12);
});
const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S, false); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300); cam.position.z = 150;
window.layers = Object.keys(L);
window.shoot = (k, p) => { const s = new THREE.Scene(); s.add(L[k]); for (const m of mats) m.uniforms.mode.value = p === 'id' ? 0 : 1; r.render(s, cam); return r.domElement.toDataURL('image/png'); };
window.ready = true;
