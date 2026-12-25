// Wyrzut soli: kryształki (bryły) + kłęby pyłu lecące balistycznie z dyszy w (0,0).
// Jednostka = 1 logiczny piksel sprite'a (klatka 96x64, w grze x2). R = jasność, G = rodzaj (0 pył, 1 kryształ).
import * as THREE from 'three';
const W = 96, H = 64, SS = 10, FRAMES = 8;
const T = [0.022, 0.07, 0.135, 0.21, 0.30, 0.40, 0.50, 0.61]; // chwila (s) każdej klatki
const FALL = 135, NOZZLE_Y = 14; // dysza 14 px nad dolną krawędzią klatki
let s = 20251225;
const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();

const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setSize(W * SS, H * SS, false); R.setClearColor(0, 0);
R.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H - NOZZLE_Y, -NOZZLE_Y, -300, 300);
const scene = new THREE.Scene();
const mat = (kind) => new THREE.ShaderMaterial({
  vertexShader: `varying vec3 n; varying vec3 p; void main(){ vec4 w = modelMatrix*vec4(position,1.); p = w.xyz;
    n = mat3(modelMatrix)*normal; gl_Position = projectionMatrix*viewMatrix*w; }`,
  fragmentShader: `varying vec3 n; varying vec3 p; void main(){
    vec3 f = ${kind ? 'normalize(cross(dFdx(p), dFdy(p)))' : 'normalize(n)'};
    float l = clamp(dot(f, normalize(vec3(-.55,.72,.42)))*.55+.45, 0., 1.);
    ${kind ? 'l *= mix(.5, 1.08, smoothstep(-55., 15., p.z)) * mix(.72, 1., smoothstep(-13., 6., p.y));' : ''}
    gl_FragColor = vec4(l, ${kind}.0, 0., 1.); }` });
const grain = [new THREE.BoxGeometry(1, 1, 1), new THREE.OctahedronGeometry(.72, 0), new THREE.BoxGeometry(.7, 1.35, .7)];
const puff = new THREE.IcosahedronGeometry(1, 3);
const parts = [];
function add(kind, o) {
  const m = new THREE.Mesh(kind ? grain[Math.floor(rnd() * 3)] : puff, mat(kind));
  scene.add(m); parts.push({ m, kind, ...o });
}
// kryształki: wachlarz z dyszy; opór powietrza K = wystrzał szybki, potem zawisają i opadają
const K = 7;
for (let i = 0; i < 400; i++) {
  const side = rnd() < .5 ? -1 : 1, a = i % 5 < 2 ? rr(-.26, .26) : side * rr(.2, .86);
  const v = (.42 + .58 * rnd() ** .7) * (560 - 110 * Math.abs(a));
  const roll = rnd(), size = roll < .07 ? rr(3, 4) : roll < .35 ? rr(1.9, 2.7) : rr(1.1, 1.7);
  const p = { born: rr(-.012, .11), vx: Math.sin(a) * v * .92, vy: Math.cos(a) * v, z: rr(-60, 60), size,
    spin: [rr(-14, 14), rr(-14, 14), rr(-14, 14)], ph: rr(0, 6), fade: rr(.34, .62) };
  p.floor = rr(-12.5, -2);
  add(1, p);
}
// pył: słup przy dyszy, rozrywa się i znika do 5. klatki
for (let i = 0; i < 80; i++) {
  const a = rr(-.62, .62), v = rr(.1, .8) * 420;
  add(0, { born: rr(-.01, .09), vx: Math.sin(a) * v * .84, vy: Math.cos(a) * v, z: rr(-120, -62), floor: -9, size: rr(1.6, 4), life: rr(.05, .12) });
}
const pos = (p, u) => { const e = (1 - Math.exp(-K * u)) / K; return [p.vx * e, p.vy * e - FALL * (u - e)]; };
const vel = (p, u) => { const e = Math.exp(-K * u); return [p.vx * e, p.vy * e - FALL * (1 - e)]; };
const UP = new THREE.Vector3(0, 1, 0), dir = new THREE.Vector3(), q = new THREE.Quaternion();
function pose(p, t) {
  const u = t - p.born;
  p.m.visible = u > 0; if (u <= 0) return;
  let [x, y] = pos(p, u);
  if (p.kind === 0) {
    const k = u / p.life; if (k >= 1) { p.m.visible = false; return; }
    const sz = p.size * (k < .35 ? .4 + k * 1.9 : 1.07 * (1 - (k - .35) / .65));
    p.m.scale.set(sz, sz * 1.25, sz); p.m.position.set(x, y, p.z); return;
  }
  let rest = false;
  if (u > .12 && y < p.floor) { // doleciał: nad pułapką znika za nią, obok zostaje na posadzce aż do p.fade
    if (Math.abs(x) < 27 || t > p.fade + .1) { p.m.visible = false; return; }
    y = p.floor; rest = true;
  }
  const [vx, vy] = vel(p, u), sp = Math.hypot(vx, vy);
  const st = rest ? 1 : vy < 0 ? 1 : 1 + Math.max(0, sp - 120) / 95; // szybki lot = smuga wzdłuż toru
  if (st > 1.05) {
    p.m.quaternion.setFromUnitVectors(UP, dir.set(vx / sp, vy / sp, 0)).multiply(q.setFromAxisAngle(UP, p.ph));
    p.m.scale.set(p.size * .8, p.size * st, p.size * .8);
  } else {
    const r = rest ? 0 : u;
    p.m.rotation.set(p.ph + p.spin[0] * r, p.ph * 2 + p.spin[1] * r, p.ph * 3 + p.spin[2] * r); p.m.scale.setScalar(p.size);
  }
  // przerzedzenie po szczycie: drobne ziarna gasną w locie
  if (t > p.fade + .06 && p.size < 1.7) p.m.visible = false;
  if (t > p.fade + .12) p.m.visible = false;
  p.m.position.set(x, y, p.z);
}
window.api = { frames: FRAMES, render(i) {
  for (const p of parts) pose(p, T[i]);
  R.render(scene, cam); return R.domElement.toDataURL('image/png');
} };
window.ready = true;
