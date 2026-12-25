// Klatka Rezonansu v2 (pod 120 px). 1 jednostka = 1 komórka (2 px sprite'a = 1 px w grze), ziemia y = 0, rzut równoległy.
// shoot(null) = bryła nieruchoma, shoot(stopnie) = sam mosiężny pierścień obrócony wokół skośnej osi.
import * as THREE from 'three';

const W = 120, H = 120, S = 6, PITCH = 0.2, CY = 53;
const BASE = { iron: 10, stone: 80, brass: 120, glass: 150, tube: 151, dial: 160, plate: 165, enamel: 170, bar: 180, miron: 200, mbrass: 210 };
let next = {}, mats = [];
const id = (m) => { next[m] = (next[m] ?? -1) + 1; return BASE[m] + next[m]; };
function mat(i) {
  const m = new THREE.ShaderMaterial({
    side: THREE.DoubleSide, uniforms: { id: { value: i / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n, w; varying float z; void main(){ n = normalMatrix * normal; w = (modelMatrix * vec4(position, 1.)).xyz; vec4 p = viewMatrix * vec4(w, 1.); z = p.z + 200.; gl_Position = projectionMatrix * p; }',
    fragmentShader: `uniform float id; uniform int mode; varying vec3 n, w; varying float z;
      void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k;
      gl_FragColor = mode == 0 ? vec4(id, z / 160. + .5, 0., 1.) : mode == 1 ? vec4(k * .5 + .5, 1.) : vec4(w.x / 160. + .5, w.y / 160., w.z / 160. + .5, 1.); }`,
  });
  mats.push(m);
  return m;
}
const mesh = (g, i) => new THREE.Mesh(g, mat(i));
const at = (m, x, y, z = 0) => { m.position.set(x, y, z); return m; };
const box = (x, y, z, w, h, d, i) => at(mesh(new THREE.BoxGeometry(w, h, d), i), x, y, z);
const lathe = (x, z, prof, i, seg = 40) => at(mesh(new THREE.LatheGeometry(prof.map(([y, r]) => new THREE.Vector2(r, y)), seg), i), x, 0, z);
/** Obręcz o przekroju prostokątnym ze ściętymi krawędziami; oś = z. */
function hoop(R, r, d, i) {
  const c = 1.2, p = [[r, -d / 2 + c], [r + c, -d / 2], [R - c, -d / 2], [R, -d / 2 + c], [R, d / 2 - c], [R - c, d / 2], [r + c, d / 2], [r, d / 2 - c], [r, -d / 2 + c]];
  const g = new THREE.LatheGeometry(p.map((a) => new THREE.Vector2(...a)), 96).toNonIndexed(); g.computeVertexNormals(); g.rotateX(Math.PI / 2);
  return mesh(g, i);
}
const disc = (x, y, z, r, d, i) => at(mesh(new THREE.CylinderGeometry(r, r, d, 40).rotateX(Math.PI / 2), i), x, y, z);

function still() {
  const g = new THREE.Group(), add = (...m) => m.forEach((q) => g.add(q));
  // postument z dwóch grubych stopni, na froncie emaliowana tabliczka
  add(box(0, 4.5, 0, 82, 9, 34, id('stone')), box(0, 12.5, -1, 62, 7, 26, id('stone')));
  add(box(0, 8.6, 17.4, 25, 15, 2, id('brass')), box(0, 8.6, 18.6, 21.4, 11.6, 1, id('plate')));
  // duża obręcz: jedna gruba, cztery obejmy (górne w czerwonej emalii)
  const big = new THREE.Group(); big.position.y = CY; g.add(big);
  big.add(hoop(33, 25.6, 9, id('iron')));
  for (const a of [40, 140]) { const p = new THREE.Group(); p.rotation.z = a * Math.PI / 180; p.add(box(29.6, 0, 0, 11, 9, 12, id('enamel'))); big.add(p); }
  for (const a of [0, 180]) { const p = new THREE.Group(); p.rotation.z = a * Math.PI / 180; p.add(box(29.6, 0, 0, 10, 7, 12, id('iron'))); big.add(p); }
  // siodło pod obręczą i szklane rury z ektoplazmą
  add(box(0, 19, -1, 30, 7, 16, id('iron')));
  for (const s of [-1, 1]) {
    add(lathe(s * 25, 6, [[16, 0], [16, 5.4], [19, 5.4], [19, 0]], id('brass')), lathe(s * 25, 6, [[19, 4.2], [33, 4.2]], id('tube')), lathe(s * 25, 6, [[33, 0], [33, 5.4], [36, 5.4], [38, 3], [38, 0]], id('brass')));
  }
  // manometr na szczycie obręczy
  add(box(0, CY + 31, 0, 13, 8, 12, id('iron')), disc(0, 90, 5, 9.6, 4, id('brass')), disc(0, 90, 7.4, 7.7, 1, id('dial')));
  // klatka-latarnia na słupie
  add(lathe(0, 0, [[22, 0], [22, 6], [36, 4.6], [38, 9], [39.5, 12.6], [42.5, 12.6], [42.5, 0]], id('iron'), 24));
  add(lathe(0, 0, [[42.5, 10.6], [62, 10.6]], id('glass')));
  for (const x of [-10.3, -5.4, 5.4, 10.3]) add(at(mesh(new THREE.CylinderGeometry(.85, .85, 20, 10), id('bar')), x, 52, Math.sqrt(Math.max(0, 118 - x * x))));
  add(lathe(0, 0, [[61.5, 0], [61.5, 13.4], [64, 13.4], [70, 5], [70, 3], [73.5, 3], [73.5, 0]], id('iron'), 24));
  // dwa znicze; płomień dorysowuje pack.py
  for (const s of [-1, 1]) add(box(s * 44, 11, 6, 9, 22, 9, id('stone')), box(s * 44, 2.5, 6, 13, 5, 14, id('stone')), lathe(s * 44, 6, [[22, 0], [22, 4], [26, 7], [29, 7], [29, 0]], id('iron')));
  return g;
}
function ring(deg) {
  const ax = new THREE.Group(), o = new THREE.Group(); ax.position.y = CY; ax.rotation.z = -.42; o.rotation.y = deg * Math.PI / 180; ax.add(o);
  o.add(hoop(23.6, 18.4, 6, id('mbrass')));
  for (const a of [1, 3]) { const p = new THREE.Group(); p.rotation.z = a * Math.PI / 2; p.add(box(21.6, 0, 0, 7.4, 6.4, 8, id('miron'))); o.add(p); }
  return ax;
}

const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace; document.body.append(r.domElement);
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
const c = new THREE.Vector3(0, 56.6, 0);
cam.position.set(0, c.y + 200 * Math.sin(PITCH), 200 * Math.cos(PITCH)); cam.lookAt(c);
window.shoot = (deg) => {
  next = {}; mats = [];
  const sc = new THREE.Scene(), out = {}; sc.add(deg === null ? still() : ring(deg));
  ['id', 'nrm', 'pos'].forEach((p, m) => { for (const q of mats) q.uniforms.mode.value = m; r.render(sc, cam); out[p] = r.domElement.toDataURL('image/png'); });
  return out;
};
window.ready = true;
