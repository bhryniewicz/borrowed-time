// Piec Oczyszczenia: bryły + przebiegi danych (część, normalna, położenie, cień). Światło, cegły, żar i tokeny nadaje pack.py.
// 1 jednostka = 1 komórka sprite'a (2 px ekranu), y w górę, kamera równoległa pochylona o TILT.
import * as THREE from 'three';

export const W = 120, H = 120, S = 8, TILT = 14 * Math.PI / 180, CY = 47;
// części: 1 kamień podestu, 2 stopnie, 3 korpus pieca, 4 obręcze żelazne, 5 komin, 6 łuk, 7 żar, 8 dźwig, 9 łańcuch, 10 kocioł,
// 11 proporzec, 12 rura, 13 mosiądz, 14 tarcza manometru, 15 barierka, 16 nity, 17 wsad kotła, 18 szczelina z żarem, 19 krzyż, 20 wlot komina, 21 węgiel
const mats = [];
const light = new THREE.Vector3(-.62, .66, .5).normalize();
const VS = 'varying vec3 n; varying vec3 p; void main(){ n = mat3(modelMatrix) * normal; vec4 q = modelMatrix * vec4(position,1.); p = q.xyz; gl_Position = projectionMatrix * viewMatrix * q; }';
const FS = `uniform float id; uniform int mode; uniform vec3 eye; uniform sampler2D sh; uniform mat4 lm; varying vec3 n; varying vec3 p;
vec2 pk(float v){ v = clamp(v, 0., .9999) * 255.; return vec2(floor(v) / 255., fract(v)); }
float un(vec4 c){ return c.r + c.g / 255.; }
void main(){
  vec3 k = normalize(cross(dFdx(p), dFdy(p))); vec3 s = normalize(n); if (dot(s, eye) < 0.) s = -s;
  vec4 l = lm * vec4(p + s * .5, 1.); vec3 c = l.xyz * .5 + .5;
  if (mode == 0) { float a = 0.; for (int i = -1; i <= 1; i++) for (int j = -1; j <= 1; j++) a += un(texture2D(sh, c.xy + vec2(i, j) / 1400.)) < c.z - .003 ? 0. : 1.; gl_FragColor = vec4(id / 255., a / 9., 0., 1.); }
  else if (mode == 1) gl_FragColor = vec4(s * .5 + .5, 1.);
  else if (mode == 2) gl_FragColor = vec4(pk((p.x + 80.) / 160.), pk((p.y + 40.) / 160.).x, 1.);
  else if (mode == 3) gl_FragColor = vec4(pk((p.z + 80.) / 160.), pk((p.y + 40.) / 160.).y, 1.);
  else gl_FragColor = vec4(pk(gl_FragCoord.z), 0., 1.);
}`;
const U = { mode: { value: 0 }, eye: { value: new THREE.Vector3(0, Math.sin(TILT), Math.cos(TILT)) }, sh: { value: null }, lm: { value: new THREE.Matrix4() } };
const mat = (id) => mats[id] ||= new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: VS, fragmentShader: FS, uniforms: { ...U, id: { value: id } } });
const flat = (g) => { const q = g.index ? g.toNonIndexed() : g; q.computeVertexNormals(); return q; };
const M = (g, id, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(flat(g), mat(id)); m.position.set(x, y, z); return m; };
const box = (x0, x1, y0, y1, z0, z1, id) => M(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), id, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const lathe = (x, z, prof, id, seg = 14) => { const m = M(new THREE.LatheGeometry(prof.map(([y, r]) => new THREE.Vector2(r, y)), seg), id, x, 0, z); m.rotation.y = Math.PI / seg; return m; };
const v3 = (a) => new THREE.Vector3(...a);
function beam(a, b, w, id, d = w) {
  const A = v3(a), B = v3(b), m = M(new THREE.BoxGeometry(w, A.distanceTo(B), d), id);
  m.position.copy(A).lerp(B, .5); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), B.sub(A).normalize()); return m;
}
const rod = (a, b, r, id, seg = 8) => { const m = beam(a, b, 1, id); m.geometry = flat(new THREE.CylinderGeometry(r, r, v3(a).distanceTo(v3(b)), seg)); return m; };
function chain(a, b, id = 9, r = 1.35, t = .55) {
  const g = new THREE.Group(), A = v3(a), B = v3(b), d = B.clone().sub(A), n = Math.max(1, Math.round(d.length() / (r * 2.2)));
  const q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.clone().normalize());
  for (let i = 0; i < n; i++) {
    const m = M(new THREE.TorusGeometry(r, t, 5, 9), id); m.scale.y = 1.45;
    m.position.copy(A).addScaledVector(d, (i + .5) / n); m.quaternion.copy(q); if (i % 2) m.rotateY(Math.PI / 2 * .9); g.add(m);
  }
  return g;
}
const FX = 16, FY = 13;   // oś pieca, wierzch podestu

// pose = [wychylenie łańcucha, wychylenie kotła, kocioł w głąb]; grupy base / pend / cloth renderują się osobno (pack.py składa je po głębokości)
function build(pose) {
  const g = new THREE.Group(), add = (...m) => g.add(...m);
  // podest i schodki
  add(box(-38, 48, 0, FY - 3, -20, 37, 1), box(-40, 50, FY - 3, FY, -22, 39, 1));
  add(box(-43, -36, 0, 8, 6, 26, 1), box(46, 58, 0, 9, -12, 12, 1), box(45, 59, 9, 12, -13, 13, 1));
  for (let i = 0; i < 4; i++) add(box(-26 - i * 2.2, -10 + i * 2.2, 0, 10.4 - i * 3.1, 38 + i * 4.5, 42.5 + i * 4.5, 2));
  for (const x of [-29, -7]) add(box(x - 2, x + 2, FY, FY + 5, 34, 38, 1));
  // korpus
  add(lathe(FX, 0, [[FY, 30], [25, 29.5], [31, 29]], 3), lathe(FX, 0, [[30.5, 29], [30.5, 30.5], [33.5, 30.5], [33.5, 27]], 4));
  add(lathe(FX, 0, [[33.5, 28], [40, 26.5], [46, 23.8], [51, 20.5], [55, 17.5]], 3));
  add(lathe(FX, 0, [[54, 16], [54, 20], [57.5, 20], [57.5, 15]], 4), lathe(FX, 0, [[57, 17], [68, 15.5]], 3));
  add(lathe(FX, 0, [[67, 14], [67, 19], [71.5, 19], [71.5, 8]], 4));
  add(lathe(FX, 0, [[71, 12], [75, 9.5], [98, 8.6]], 5, 10), lathe(FX, 0, [[83, 8], [83, 10.4], [85.5, 10.4], [85.5, 8]], 4, 10));
  add(lathe(FX, 0, [[96, 8], [96, 11.6], [102, 11.6], [102, 8], [97, 8]], 4, 10), M(new THREE.CylinderGeometry(8, 8, .4, 10), 20, FX, 99, 0));
  for (const [y, r, n] of [[32, 30.6, 14], [69.3, 19.2, 14], [55.8, 20.2, 14], [99, 11.7, 10]]) for (let i = 0; i < n; i++) {
    const a = (i + .5) / n * Math.PI * 2 + Math.PI / n, m = M(new THREE.OctahedronGeometry(1), 16); r && m.position.set(FX + Math.cos(a) * r * .985, y, Math.sin(a) * r * .985); add(m); }
  // przypory
  for (const s of [-1, 1]) add(box(FX + s * 25 - 4, FX + s * 25 + 4, FY, 34, 8, 20, 1), box(FX + s * 25 - 5, FX + s * 25 + 5, 33, 36, 7, 21, 1));
  // łuk paleniska: klińce i słupki, w środku żar
  const R = 11, Y0 = 26, z0 = 20, z1 = 34;
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) add(box(FX + s * (R + 2.4) - 2.6, FX + s * (R + 2.4) + 2.6, FY + i * 4.4, FY + i * 4.4 + 4.1, z0, z1 + (i % 2) * .6, 6));
  for (let i = 0; i < 9; i++) {
    const a = (i + .5) / 9 * Math.PI, m = M(new THREE.BoxGeometry(i === 4 ? 7.6 : 5.6, 4.5, z1 - z0 + (i === 4 ? 2 : 0)), 6);
    m.position.set(FX + Math.cos(a) * (R + (i === 4 ? 3.3 : 2.4)), Y0 + Math.sin(a) * (R + (i === 4 ? 3.3 : 2.4)), (z0 + z1) / 2); m.rotation.z = a; add(m); }
  const o = new THREE.Shape(); o.moveTo(-R, FY - Y0); o.lineTo(R, FY - Y0); o.absarc(0, 0, R, 0, Math.PI); add(M(new THREE.ShapeGeometry(o, 24), 7, FX, Y0, 30));
  add(box(FX - 14, FX + 14, FY, FY + 1.4, 33, 38, 4));
  for (const x of [-5.5, 0, 5.5]) add(rod([FX + x, FY + 1, 34], [FX + x, FY + 5.5, 34], .8, 4));
  // szczeliny z żarem w kopule
  for (const a of [-.62, .62]) { const m = M(new THREE.BoxGeometry(2.6, 6, 1), 18); m.position.set(FX + Math.sin(a) * 25.3, 42, Math.cos(a) * 25.3); m.rotation.set(-.38, a, 0, 'YXZ'); add(m);
    const f = M(new THREE.BoxGeometry(5, 8.4, .8), 4); f.position.set(FX + Math.sin(a) * 25, 42, Math.cos(a) * 25); f.rotation.copy(m.rotation); add(f); }
  // żuraw
  const Z = 12, T = [-49, 97, Z], E = [6, 74, Z];
  add(beam(T, E, 5, 8), box(-25, -19, FY, 84, Z - 3, Z + 3, 8), box(-27.5, -16.5, FY, FY + 4, Z - 5, Z + 5, 4), box(-26.5, -17.5, 82, 90, Z - 4, Z + 4, 4));
  add(beam([-22, 66, Z], [-36, 90, Z], 3.4, 8), box(-26, -18, 63, 67, Z - 4, Z + 4, 4));
  add(box(-53, -46, 93, 101, Z - 4, Z + 4, 4), box(2, 8, 70, 78, Z - 4, Z + 4, 4));
  // kocioł: wahadło od czubka
  const p = new THREE.Group(); p.position.set(-49.5, 94, Z);
  p.add(chain([0, 0, 0], [0, -20, 0]), M(new THREE.DodecahedronGeometry(2.7), 4, 0, -21.5, 0));
  const k = new THREE.Group(); k.position.y = -22;
  for (const [x, z] of [[-7.6, 1], [7.6, 1], [0, 7]]) k.add(chain([0, 0, 0], [x, -13, z], 9, 1.05, .5));
  k.add(lathe(0, 0, [[-26, 0], [-25.4, 4], [-22.5, 7.4], [-18, 9], [-14.5, 8.8]], 10, 12), lathe(0, 0, [[-15.2, 8], [-15.2, 10.2], [-12.6, 10.2], [-12.6, 8.2]], 4, 12));
  k.add(M(new THREE.CylinderGeometry(8.4, 8.4, .3, 12), 17, 0, -13.6, 0), box(-1, 1, -28, -25, -1, 1, 4));
  p.add(k); p.rotation.z = pose[0]; k.rotation.z = pose[1]; k.rotation.x = pose[2]; p.userData.g = 'pend'; add(p);
  // drugi łańcuch z hakiem, proporzec
  add(chain([-32, 86, Z], [-32, 58, Z], 9, 1.2), M(new THREE.TorusGeometry(2.4, .8, 6, 10, 5), 4, -32, 54.5, Z));
  const b = new THREE.Shape([[-5, 0], [5, 0], [5, -27], [3.6, -23.5], [2.4, -30], [.6, -26], [-.6, -34], [-2, -27], [-3.4, -31], [-5, -24]].map(([x, y]) => new THREE.Vector2(x, y)));
  const cl = new THREE.Group(); cl.userData.g = 'cloth'; add(cl);
  cl.add(M(new THREE.ShapeGeometry(b), 11, -9, 79, Z + 5), box(-9.7, -8.3, 60, 73, Z + 5, Z + 5.3, 19), box(-12, -6, 67.4, 68.8, Z + 5, Z + 5.3, 19));
  add(rod([-16, 79.5, Z + 5], [-2, 79.5, Z + 5], 1, 4));
  // rura z zaworem i manometrem
  const c = new THREE.CatmullRomCurve3([[34, 48, 0], [44, 48, 0], [49, 47, 0], [52, 43, 0], [52, 36, 0], [52, 12, 0]].map(v3), false, 'centripetal');
  add(M(new THREE.TubeGeometry(c, 30, 3.2, 8), 12));
  add(rod([39, 48, 0], [42, 48, 0], 4.6, 13, 10), lathe(52, 0, [[36, 3], [36, 4.8], [39, 4.8], [39, 3]], 13, 10), lathe(52, 0, [[12, 0], [12, 5.4], [15, 5.4], [15, 3]], 13, 10));
  add(rod([44, 48, 0], [44, 57, 0], 1.3, 13), M(new THREE.TorusGeometry(3.6, .9, 6, 10), 13, 44, 59, 2), rod([40.6, 59, 2], [47.4, 59, 2], .6, 13), rod([44, 55.6, 2], [44, 62.4, 2], .6, 13));
  const dial = M(new THREE.CylinderGeometry(5, 5, 2, 14), 13, 52, 27, 5); dial.rotation.x = Math.PI / 2; const face = M(new THREE.CircleGeometry(3.7, 18), 14, 52, 27, 6.2); add(dial, face);
  // barierka na podeście
  for (const x of [-37, -30.5]) add(box(x - 1.3, x + 1.3, FY, FY + 12, 30, 33, 15));
  add(box(-37, -4 - 24, FY + 9, FY + 11, 30.4, 32.6, 15));
  // koksownik: hałda węgla z prawej
  for (let i = 0; i < 9; i++) { const m = M(new THREE.DodecahedronGeometry(2.6 + (i * 7 % 3) * .5), 21, 35 + (i * 5 % 11), FY + 1.5 + (i > 5 ? 3 : 0), 27 + (i * 3 % 7)); m.rotation.set(i, i * 2, 0); add(m); }
  return g;
}

let r;
export function render({ show, pose = [0, 0, 0] }) {
  if (!r) { r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true }); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace; }
  const sc = new THREE.Scene(); const world = build(pose); sc.add(world);
  const lc = new THREE.OrthographicCamera(-95, 95, 95, -95, 1, 300); lc.position.copy(light).multiplyScalar(150).add(new THREE.Vector3(0, 45, 0)); lc.lookAt(0, 45, 0); lc.updateMatrixWorld(); lc.updateProjectionMatrix();
  U.lm.value.multiplyMatrices(lc.projectionMatrix, lc.matrixWorldInverse);
  const rt = new THREE.WebGLRenderTarget(1400, 1400, { minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
  r.setClearColor(0xffffff, 1); r.setRenderTarget(rt); U.sh.value = null; U.mode.value = 4; r.render(sc, lc); r.setRenderTarget(null); r.setClearColor(0, 0);
  for (const m of world.children) m.visible = (m.userData.g || 'base') === show;      // cień rzuca całość, widać jedną grupę
  U.sh.value = rt.texture; r.setSize(W * S, H * S, false);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
  cam.position.set(0, CY + 200 * Math.sin(TILT), 200 * Math.cos(TILT)); cam.lookAt(0, CY, 0);
  const out = {};
  ['id', 'nrm', 'px', 'pz'].forEach((k, i) => { U.mode.value = i; r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); });
  rt.dispose(); return out;
}
