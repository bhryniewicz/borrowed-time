// Kocioł automatu bitewnego przy pociągnięciu: para z boków zegara, rozgrzana obręcz, dym spod ołtarza, iskry wajchy.
// Jednostka = 1 klocek sprite'a (w grze 2x2 px). R = jasność, G = materiał/10, B = gęstość (znikanie rozpraszane w pack.py).
import * as THREE from 'three';
const SS = 8, PARA = 1, DYM = 2, ISKRA = 3, STAL = 4;
let s = 1;
const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd(), clamp = (x) => Math.min(1, Math.max(0, x));
const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;

const NOISE = `vec3 h(vec3 p){ p=vec3(dot(p,vec3(127.1,311.7,74.7)),dot(p,vec3(269.5,183.3,246.1)),dot(p,vec3(113.5,271.9,124.6))); return fract(sin(p)*43758.5453)*2.-1.; }
float ns(vec3 p){ vec3 i=floor(p),f=fract(p),u=f*f*(3.-2.*f); float r=0.;
 for(int a=0;a<8;a++){ vec3 o=vec3(float(a&1),float((a>>1)&1),float((a>>2)&1)); vec3 w=mix(1.-u,u,o); r+=w.x*w.y*w.z*dot(h(i+o),f-o);} return r; }`;
const mat = (kind, puff) => new THREE.ShaderMaterial({
  uniforms: { life: { value: 1 }, ph: { value: 0 }, hot: { value: 0 } },
  vertexShader: `${NOISE} uniform float ph; varying vec3 n; varying vec3 p; void main(){ vec3 q = position;
    ${puff ? 'q *= 1. + .5*ns(position*1.5+ph);' : ''}
    vec4 w = modelMatrix*vec4(q,1.); p = w.xyz; n = mat3(modelMatrix)*normal; gl_Position = projectionMatrix*viewMatrix*w; }`,
  fragmentShader: `uniform float life; uniform float hot; varying vec3 n; varying vec3 p; void main(){
    vec3 f = ${puff ? `normalize(normalize(n) + ${kind === DYM ? '.15' : '.55'}*normalize(cross(dFdx(p), dFdy(p))))` : 'normalize(cross(dFdx(p), dFdy(p)))'};
    float l = clamp(dot(f, normalize(vec3(-.55,.72,.42)))*.55+.45, 0., 1.);
    gl_FragColor = vec4(${kind === ISKRA ? 'hot' : 'clamp(l + hot, 0., 1.)'}, ${(kind / 10).toFixed(1)}, life, 1.); }` });
const PUFF = new THREE.IcosahedronGeometry(1, 5), BIT = new THREE.BoxGeometry(1, 1, 1);
const UP = new THREE.Vector3(0, 1, 0), dir = new THREE.Vector3();

function world(w, h, ox, oy) { // (ox,oy) = kotwica w klockach od lewego dolnego rogu
  const scene = new THREE.Scene();
  return { w, h, scene, parts: [], cam: new THREE.OrthographicCamera(-ox, w - ox, h - oy, -oy, -400, 400) };
}
function puff(W, kind, o) { const m = new THREE.Mesh(PUFF, mat(kind, true)); m.material.uniforms.ph.value = rr(0, 40); W.scene.add(m); W.parts.push({ m, ...o }); }

// --- para: strumień w lewo z boku zegara, hamuje, kłębi się i idzie w górę ---
function steam(seed) {
  s = seed; const W = world(80, 74, 74, 22);
  for (let i = 0; i < 46; i++) {
    const fast = i < 26, a = rr(-.17, .2) + (fast ? .06 : .16), v = fast ? rr(340, 640) : rr(110, 380);
    puff(W, PARA, { born: fast ? rr(-.03, .04) : rr(0, .1), vx: -Math.cos(a) * v, vy: Math.sin(a) * v,
      r: fast ? rr(5.5, 9.5) : rr(4, 7), z: rr(-40, 40), lift: rr(36, 80), life: rr(.3, .5) });
  }
  W.pose = (t) => { for (const p of W.parts) {
    const u = t - p.born, k = u / p.life; p.m.visible = u > 0 && k < 1; if (!p.m.visible) continue;
    const e = (1 - Math.exp(-10 * u)) / 10;
    p.m.position.set(p.vx * e, p.vy * e + p.lift * u * u * 3.2, p.z);
    const g = p.r * (.32 + .68 * Math.min(1, u / .16)) * (k > .5 ? 1 - (k - .5) * 1.1 : 1); p.m.scale.set(g * (1 + Math.exp(-14 * u) * .9), g, g);
    p.m.material.uniforms.life.value = clamp(1.35 - k * 1.15); p.m.material.uniforms.ph.value += .12;
  } };
  return W;
}
// --- dym: spod gzymsu ołtarza spływa w dół i na boki, nisko, pod ikonami zaklęć ---
function mist() {
  s = 77; const W = world(240, 44, 120, 36);
  for (let i = 0; i < 64; i++) {
    const x = (i / 63 - .5) * 196 + rr(-2, 2), c = Math.abs(x) / 107;
    puff(W, DYM, { x, born: c * .09 + rr(-.06, .03), r: rr(6, 11) * (1 - .35 * c), z: rr(-40, 40), down: rr(6, 24) * (1 - .35 * c), side: Math.sign(x) * rr(2, 16), life: rr(.3, .46) });
  }
  W.pose = (t) => { for (const p of W.parts) {
    const u = t - p.born, k = u / p.life; p.m.visible = u > 0 && k < 1; if (!p.m.visible) continue;
    const e = 1 - Math.exp(-7 * u); p.m.position.set(p.x + p.side * e, -2 - p.down * e, p.z);
    const g = p.r * (.35 + .65 * Math.min(1, u / .13)) * (k > .4 ? 1 - (k - .4) * 1.1 : 1); p.m.scale.set(g * 1.7, g * .7, g);
    p.m.material.uniforms.life.value = clamp(1.3 - k * 1.1); p.m.material.uniforms.ph.value += .08;
  } };
  return W;
}
// --- obręcz zegara: fazowana stalowa rama, podskakuje o klocek i rozbłyskuje, żar biegnie od góry na boki ---
function rim() {
  s = 5; const W = world(120, 56, 60, 28);
  const oct = (P, w, h, c) => { P.moveTo(-w + c, -h); P.lineTo(w - c, -h); P.lineTo(w, -h + c); P.lineTo(w, h - c); P.lineTo(w - c, h); P.lineTo(-w + c, h); P.lineTo(-w, h - c); P.lineTo(-w, -h + c); P.closePath(); return P; };
  const sh = oct(new THREE.Shape(), 51, 17, 8); sh.holes.push(oct(new THREE.Path(), 48.5, 14.8, 6.6));
  const g = new THREE.ExtrudeGeometry(sh, { depth: 2, bevelEnabled: true, bevelSize: 1.2, bevelThickness: 1.6, bevelSegments: 1 });
  const m = new THREE.Mesh(g, mat(STAL, false)); W.scene.add(m);
  // śruby obręczy
  const bolts = [[-49, 0], [49, 0], [-30, 16], [30, 16], [-30, -16], [30, -16]].map(([x, y]) => { const b = new THREE.Mesh(new THREE.CylinderGeometry(2.1, 2.4, 3, 6), m.material); b.rotation.x = Math.PI / 2; b.position.set(x, y, 4); W.scene.add(b); return [b, x, y]; });
  const DY = [1, -1, 1, 0, 0, 0, 0, 0], LIFE = [1, 1, 1, .75, .75, .5, .5, .25], HOT = [-.12, .02, -.08, -.14, -.22, -.3, -.36, -.42];
  W.poseFrame = (i) => { m.position.y = DY[i]; bolts.forEach(([b, x, y]) => { b.position.set(x, y + DY[i], 4); b.rotation.y = i * .35; });
    m.material.uniforms.life.value = LIFE[i]; m.material.uniforms.hot.value = HOT[i]; };
  return W;
}
// --- iskry: snop z osi wajchy, w dół i na prawo (nie na bębny) ---
function spark(seed) {
  s = seed; const W = world(64, 64, 24, 38);
  for (let i = 0; i < 30; i++) {
    const a = rr(-1.75, 1.0), v = rr(110, 300), m = new THREE.Mesh(BIT, mat(ISKRA, false)); W.scene.add(m);
    W.parts.push({ m, vx: Math.cos(a) * v, vy: Math.sin(a) * v + 40, life: rr(.16, .4), born: rr(-.025, .03), r: rr(.8, 1.4) });
  }
  W.pose = (t) => { for (const p of W.parts) {
    const u = t - p.born, k = u / p.life; p.m.visible = u > 0 && k < 1; if (!p.m.visible) continue;
    const e = (1 - Math.exp(-6 * u)) / 6, vx = p.vx * Math.exp(-6 * u), vy = p.vy * Math.exp(-6 * u) - 420 * u;
    p.m.position.set(p.vx * e, p.vy * e - 210 * u * u, 0); const sp = Math.hypot(vx, vy);
    p.m.quaternion.setFromUnitVectors(UP, dir.set(vx / sp, vy / sp, 0)); p.m.scale.set(p.r, Math.max(p.r, sp * .028), p.r);
    p.m.material.uniforms.hot.value = clamp(1 - k); p.m.material.uniforms.life.value = 1;
  } };
  return W;
}
const T = (n, fps) => Array.from({ length: n }, (_, i) => (i + .55) / fps);
const TAPES = {
  steam_a: [steam(1101), T(10, 18)], steam_b: [steam(2207), T(10, 18)], mist: [mist(), T(10, 16)],
  rim: [rim(), T(8, 18)], spark_a: [spark(31), T(8, 18)], spark_b: [spark(94), T(8, 18)],
};
window.api = { tapes: Object.entries(TAPES).map(([k, v]) => [k, v[1].length]), render(name, i) {
  const [W, times] = TAPES[name]; R.setSize(W.w * SS, W.h * SS, false);
  if (W.poseFrame) W.poseFrame(i); else W.pose(times[i]);
  R.render(W.scene, W.cam); return R.domElement.toDataURL('image/png');
} };
window.ready = true;
