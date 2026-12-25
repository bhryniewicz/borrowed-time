// Piec Oczyszczenia v2 (pod 120 px): bryły + przebiegi danych (część, normalna, położenie, cień). Światło, cegły, żar i tokeny nadaje pack.py.
// 1 jednostka = 1 komórka sprite'a = 1 px w grze (120×120), y w górę, kamera równoległa pochylona o TILT.
import * as THREE from 'three';

export const W = 120, H = 120, S = 8, TILT = 14 * Math.PI / 180, CY = 52;
// części: 1 kamień podestu, 3 korpus pieca, 4 okucia żelazne, 5 komin, 6 łuk, 7 żar, 8 żuraw, 9 łańcuch, 10 kocioł, 11 proporzec,
// 12 rura, 13 mosiądz, 14 tarcza manometru, 17 wsad kotła, 20 wlot komina, 22 czerwona emalia, 23 biały krzyż, 24 obręcz komina (rozżarza się)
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
const FX = 12, FY = 12;   // oś pieca, wierzch podestu

// pose = [wychylenie łańcucha, wychylenie kotła]; grupy base / pend / cloth renderują się osobno
function build(pose) {
  const g = new THREE.Group(), add = (...m) => g.add(...m);
  add(box(-34, 52, 0, FY - 4, -20, 35, 1), box(-36, 54, FY - 4, FY, -22, 37, 1));
  // korpus: jeden kopiec, dwie grube obręcze, krótki komin z czerwoną obręczą
  add(lathe(FX, 0, [[FY, 29], [38, 28.5], [48, 26], [56, 21], [62, 15]], 3, 20));
  add(lathe(FX, 0, [[60.5, 14], [60.5, 18], [65, 18], [65, 9]], 4, 20), lathe(FX, 0, [[64, 11], [86, 10]], 5, 16));
  add(lathe(FX, 0, [[70, 10], [70, 12.4], [76, 12.4], [76, 10]], 24, 16));
  add(lathe(FX, 0, [[83, 9], [83, 13.5], [88.5, 13.5], [88.5, 9], [84, 9]], 4, 16), M(new THREE.CylinderGeometry(9, 9, .4, 16), 20, FX, 86, 0));
  // palenisko: 7 dużych klińców
  const R = 12.5, Y0 = 24, z0 = 18, z1 = 34;
  for (const s of [-1, 1]) add(box(FX + s * (R + 2.7) - 2.8, FX + s * (R + 2.7) + 2.8, FY, Y0, z0, z1, 6));
  for (let i = 0; i < 7; i++) { const a = (i + .5) / 7 * Math.PI, m = M(new THREE.BoxGeometry(5.6, 7.6, z1 - z0), 6);
    m.position.set(FX + Math.cos(a) * (R + 2.7), Y0 + Math.sin(a) * (R + 2.7), (z0 + z1) / 2); m.rotation.z = a; add(m); }
  const o = new THREE.Shape(); o.moveTo(-R, FY - Y0); o.lineTo(R, FY - Y0); o.absarc(0, 0, R, 0, Math.PI); add(M(new THREE.ShapeGeometry(o, 24), 7, FX, Y0, 30));
  add(box(FX - 15, FX + 15, FY, FY + 2, 33, 39, 4));
  // znak rodziny: emaliowana tarcza z białym krzyżem
  const sh = new THREE.Group(); sh.position.set(FX, 51.5, 30); sh.rotation.x = -.1;
  const shield = (k) => { const s = new THREE.Shape(); s.moveTo(-9 * k, 9 * k); s.lineTo(9 * k, 9 * k); s.lineTo(9 * k, -2 * k); s.quadraticCurveTo(8 * k, -8 * k, 0, -11.5 * k); s.quadraticCurveTo(-8 * k, -8 * k, -9 * k, -2 * k); return s; };
  sh.add(M(new THREE.ExtrudeGeometry(shield(1.08), { depth: 3, bevelEnabled: false }), 13, 0, 0, -3), M(new THREE.ShapeGeometry(shield(.86)), 22, 0, 0, .3));
  sh.add(box(-1.5, 1.5, -7, 6, .4, 1, 23), box(-5, 5, 0, 3, .4, 1, 23)); add(sh);
  // żuraw: gruby słup, ramię i zastrzał
  const Z = 14, P = -40;
  add(box(-23, -17, FY, 76, Z - 3, Z + 3, 8), box(-25.5, -14.5, FY, FY + 5, Z - 5, Z + 5, 4), beam([P - 3, 82, Z], [1.5, 74.5, 6], 6, 8), beam([-20, 60, Z], [-31, 78, Z], 4, 8));
  add(box(-25, -15, 72, 82, Z - 4, Z + 4, 4), box(P - 5, P + 4, 77.5, 86.5, Z - 4, Z + 4, 4));
  // kocioł: 3 grube ogniwa + sztywny pałąk
  const p = new THREE.Group(); p.position.set(P, 78, Z + 3); p.userData.g = 'pend';
  for (let i = 0; i < 3; i++) { const m = M(new THREE.TorusGeometry(2.2, 1.05, 6, 12), 9, 0, -3 - i * 5, 0); m.scale.y = 1.45; if (i === 1) m.rotation.y = 1.25; p.add(m); }
  const k = new THREE.Group(); k.position.y = -15;
  const bail = M(new THREE.TorusGeometry(9.2, 1.15, 6, 18, Math.PI), 9, 0, -13.5, 0); bail.scale.y = 1.3; k.add(bail);
  k.add(lathe(0, 0, [[-31, 0], [-30, 5], [-26, 9.2], [-20, 11], [-16, 10.8]], 10, 16), lathe(0, 0, [[-17, 9.6], [-17, 12.2], [-13.4, 12.2], [-13.4, 9.6]], 4, 16));
  k.add(M(new THREE.CylinderGeometry(10, 10, .3, 16), 17, 0, -13.2, 0)); k.rotation.x = .16; p.add(k);
  p.rotation.z = pose[0]; k.rotation.z = pose[1]; add(p);
  // proporzec po prawej
  const b = new THREE.Shape([[-6, 0], [6, 0], [6, -25], [0, -19.5], [-6, -25]].map(([x, y]) => new THREE.Vector2(x, y)));
  const cl = new THREE.Group(); cl.userData.g = 'cloth'; add(cl); cl.add(M(new THREE.ShapeGeometry(b), 11, 37, 78, 6));
  add(rod([FX + 8, 79, 6], [45, 79, 6], 1.5, 13), M(new THREE.OctahedronGeometry(2.6), 13, 46, 79, 6));
  // rura i duży manometr
  const c = new THREE.CatmullRomCurve3([[32, 48, 2], [41, 48, 2], [46, 46, 2], [47, 41, 2], [47, 12, 2]].map(v3), false, 'centripetal');
  add(M(new THREE.TubeGeometry(c, 30, 4, 10), 12), lathe(47, 2, [[12, 0], [12, 6.5], [16, 6.5], [16, 3]], 13, 12));
  const dial = M(new THREE.CylinderGeometry(9.3, 9.3, 4, 20), 13, 46, 31, 13); dial.rotation.x = Math.PI / 2 - .2; const face = M(new THREE.CircleGeometry(7.1, 24), 14, 46, 31.4, 15.3); face.rotation.x = -.2; add(dial, face);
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
