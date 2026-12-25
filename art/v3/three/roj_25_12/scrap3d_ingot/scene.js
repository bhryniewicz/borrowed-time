// Ikona Złomu „sztaba z plombą": prawdziwe bryły three.js, rzut równoległy, 1 jednostka = 1 komórka ikony, render ×S.
// Przebieg `id` (R = materiał) i `n` (normalna w układzie kamery). Tony, kontur i tokeny nadaje pack.py.
import * as THREE from 'three';
const S = 24, IRON = 1, MARK = 2, WAX = 3, CORD = 4, TAPE = 6;
let mats = [];
function mesh(g, id) {
  const m = new THREE.ShaderMaterial({
    side: THREE.DoubleSide, uniforms: { id: { value: id * 20 / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; void main(){ n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, 0., 0., 1.) : vec4(k * .5 + .5, 1.); }',
  });
  mats.push(m);
  return new THREE.Mesh(g, m);
}
/** Bryła z pierścieni [z, połowa szer., połowa wys., ścięcie narożnika]; lico (+z) do gracza. */
function loft(rings, id) {
  const loop = ([z, w, h, c]) => [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]].map(([x, y]) => new THREE.Vector3(x, y, z));
  const L = rings.map(loop), p = [], tri = (...v) => v.forEach((q) => p.push(q.x, q.y, q.z));
  for (let i = 0; i + 1 < L.length; i++) for (let k = 0; k < 8; k++) { const j = (k + 1) % 8; tri(L[i][k], L[i][j], L[i + 1][j]); tri(L[i][k], L[i + 1][j], L[i + 1][k]); }
  for (const l of [L[0], L.at(-1)]) for (let k = 1; k < 7; k++) tri(l[0], l[k], l[k + 1]);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); g.computeVertexNormals();
  return mesh(g, id);
}
const shape = (pts, z, id) => { const m = mesh(new THREE.ShapeGeometry(new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y)))), id); m.position.z = z; return m; };
/** Znak firmy: rogaty łeb (rogi, czoło, zwężona szczęka). */
const horned = (s, z) => shape([[-3, 3], [-2, 1.4], [2, 1.4], [3, 3], [3, .4], [2, -.6], [1.2, -2.6], [-1.2, -2.6], [-2, -.6], [-3, .4]].map(([x, y]) => [x * s, y * s]), z, MARK);
const tube = (pts, r, id) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p))), 60, r, 12), id);
/** Lakowa plomba: nierówny krążek z wałkiem na brzegu. */
function seal(r) {
  const g = new THREE.Group(), n = 48, wob = (a) => r * (1 + .05 * Math.sin(3 * a + 1) + .04 * Math.sin(5 * a));
  const sh = new THREE.Shape([...Array(n).keys()].map((i) => { const a = i / n * 2 * Math.PI; return new THREE.Vector2(wob(a) * Math.cos(a), wob(a) * Math.sin(a)); }));
  const b = mesh(new THREE.ExtrudeGeometry(sh, { depth: .6, bevelEnabled: true, bevelSize: 1.1, bevelOffset: -1.1, bevelThickness: 1, bevelSegments: 5 }), WAX);
  g.add(b);
  return g;
}
const put = (m, x, y, z, rx = 0, ry = 0, rz = 0) => { m.position.set(x, y, z); m.rotation.set(rx, ry, rz); return m; };
const G = (...m) => new THREE.Group().add(...m);

/** Leżąca sztaba: lico z przodu, wierzch u góry, czoło z prawej. */
function lying(mark, wax, cx) {
  const bar = loft([[-4.4, 9, 4.8, 0], [3.8, 7.6, 3.7, 0], [4.7, 6.8, 2.9, 0]], IRON);
  if (mark) bar.add(put(horned(mark, .1), -2.9, -4.75, -.6, Math.PI / 2 - .14));
  bar.add(tube([[cx, -5, -2], [cx, -4.1, 3.4], [cx, -3.1, 4.5], [cx, 3.1, 4.5], [cx, 4.4, 2]], .55, CORD));
  const tag = put(seal(wax), cx + .4, -5.8, -1.6, Math.PI / 2 - .14); bar.add(tag);
  const g = G(put(bar, 0, 0, 0, -Math.PI / 2)); g.rotation.set(.56, -.3, 0); return g;
}
/** Sztaba czołem do gracza: znak na trapezowym czole, przez grzbiet czerwona taśma z plombą z boku. */
function endOn(mark, wax) {
  const bar = loft([[-5, 7.2, 6.6, 0], [4, 5.2, 5.4, 0], [5, 4.3, 4.5, 0]], IRON);
  if (mark) bar.add(put(horned(mark, 0), -1, -6.5, -.9, Math.PI / 2 - .14));
  bar.add(tube([[-6.4, 0, 0], [-5.4, 0, 4], [-4.5, 0, 5.1], [4.5, 0, 5.1], [5.4, 0, 4], [6.4, 0, 0]], .95, TAPE));
  const g = G(put(bar, 0, 0, 0, -Math.PI / 2)); g.rotation.set(.6, -.36, 0);
  return G(g, put(seal(wax), 5.6, -3.6, 20));
}
const SCENES = {
  '1': { w: 22, h: 20, make: () => put(G(lying(1, 3.5, 4.2)), 0, 0, 0) },
  '2': { w: 22, h: 20, make: () => put(G(endOn(1.15, 3.7)), -.4, 0, 0) },
  // małe 12×12: ta sama bryła, bez znaku, plomba większa
  '1s': { w: 12, h: 12, make: () => { const g = lying(0, 4.6, 3); g.scale.setScalar(.54); return put(G(g), 0, .3, 0); } },
  '2s': { w: 12, h: 12, make: () => { const g = endOn(0, 4.4); g.scale.setScalar(.54); return put(G(g), 0, 0, 0); } },
};
export const names = Object.keys(SCENES);
const gl = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
gl.outputColorSpace = THREE.LinearSRGBColorSpace;
export function render(name) {
  mats = [];
  const { w, h, make } = SCENES[name], sc = new THREE.Scene(); sc.add(make());
  const cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, .1, 200); cam.position.z = 100;
  gl.setSize(w * S, h * S); const out = {};
  for (const [k, mode] of [['id', 0], ['n', 1]]) { mats.forEach((m) => (m.uniforms.mode.value = mode)); gl.setClearColor(0, 0); gl.render(sc, cam); out[k] = gl.domElement.toDataURL(); }
  return out;
}
