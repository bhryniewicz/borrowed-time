// Kruszarka Rogów v2 (uproszczona pod 120 px; 1 komórka = 1 px ekranu). 1 jednostka ≈ 1 komórka sprite'a (2 px w grze); oś walców = x, ziemia y = 0, przód +z.
// Przebiegi: id (R = materiał, G = obiekt), nrm (normalna + głębokość w alfie osobno: dep), lit (światło białe), glow (żar).
import * as THREE from 'three';

export const CHIM = [-53, 88, 0];                          // wylot kominka (dym rysuje pack.py)
export const N = 120, S = 8;
const M = { iron: 1, stone: 2, bone: 3, brass: 4, cloth: 5, glass: 6, dark: 7, steel: 8, mark: 9, rubble: 10, spike: 11, enamel: 12, dial: 13, red: 14, ink: 15, rim: 16 };
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
let parts, oid;
const TAU = Math.PI * 2, mod = (a, b) => ((a % b) + b) % b;
export const COUNT = { idle: 6, work: 8 }, HIT = 4;
/** Wirnik jest sztywny: 8 zębów koła i walca, 4 szprychy, więc 90° na pętlę wraca do tej samej pozy.
 *  Krok zawsze < pół podziałki (22,5°) – koło nie „cofa się"; przy zgryzie zwalnia, potem rusza z impetem. */
const ANG = { idle: [0, 0, 0, 0, 0, 0], work: [0, 12, 24, 35, 42, 47, 60, 75] };
const NEEDLE = { idle: [0, .06, .1, .06, 0, -.05], work: [0, .25, .55, .95, 2.15, 1.75, 1.1, .5] };
let P;
function pose(strip, i) {
  const rot = ANG[strip][i] / 180 * Math.PI;
  return { work: strip === 'work', i, t: i / COUNT[strip], rot, turn: ANG[strip][i] / 90, needle: NEEDLE[strip][i] };
}
/** Oznacza części ruchome (stabilizacja w pack.py) i oś szumu, który ma się zapętlić. */
function spin(p, fn, T) { const a = parts.length; fn(); for (const o of parts.slice(a)) { o.userData.mv = 1; if (T && o.geometry.type !== 'BoxGeometry') o.userData.T = T; } }

function put(parent, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: (oid = oid % 250 + 1) };
  parent.add(o); parts.push(o);
  return o;
}
const box = (p, m, x0, x1, y0, y1, z0, z1) => put(p, new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const cyl = (r0, r1, h, n = 40, open = false) => new THREE.CylinderGeometry(r1, r0, h, n, 1, open);
/** Belka między dwoma punktami. */
function bar(p, m, a, b, w, d = w, round = false) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), v = B.clone().sub(A);
  const o = put(p, round ? cyl(w / 2, w / 2, v.length(), 16) : new THREE.BoxGeometry(w, v.length(), d), m);
  o.position.copy(A).addScaledVector(v, .5);
  o.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), v.normalize());
  return o;
}
const pipe = (p, m, pts, r) => put(p, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((q) => new THREE.Vector3(...q)), false, 'catmullrom', .25), 60, r, 14), m);
/** Róg: zwężający się łuk z pierścieniami; `turn` = ile radianów się zawija. */
function horn(p, x, y, z, len, r, turn, rx, ry, rz) {
  const g = new THREE.CylinderGeometry(1, 1, 1, 14, 28), a = g.attributes.position, R = len / Math.abs(turn), sg = Math.sign(turn);
  for (let i = 0; i < a.count; i++) {
    const t = a.getY(i) + .5, w = t * Math.abs(turn), q = r * (1 - t * .92) * (1 + .1 * Math.sin(t * 44) * (1 - t));
    const d = a.getX(i) * q;
    a.setXYZ(i, sg * (R - (R - d * sg) * Math.cos(w)), (R - d * sg) * Math.sin(w), a.getZ(i) * q);
  }
  g.computeVertexNormals();
  return put(p, g, 'bone', x, y, z, rx, ry, rz);
}
const PI = Math.PI;
/** Koło boczne: gruba obręcz, 4 szprychy, 8 klocków-zębów, mosiężna piasta. */
function wheel(p, x, R, w) {
  const g = new THREE.Group(); g.position.set(x, 0, 0); g.rotation.x = P.rot; p.add(g);
  const prof = [[R - 5.5, -w / 2], [R, -w / 2], [R, w / 2], [R - 5.5, w / 2], [R - 5.5, -w / 2]].map(([a, b]) => new THREE.Vector2(a, b));
  put(g, new THREE.LatheGeometry(prof, 72), 'rim', 0, 0, 0, 0, 0, PI / 2);
  put(g, cyl(R - 5, R - 5, 1, 48), 'dark', 2.5, 0, 0, 0, 0, PI / 2);
  for (const a of [0, PI / 2]) put(g, new THREE.BoxGeometry(3, 2 * R - 9, 4.6), 'steel', -w / 2 + 1.6, 0, 0, a + .25);
  put(g, cyl(4.8, 4.8, w + 2, 20), 'brass', 0, 0, 0, 0, 0, PI / 2);
  for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; put(g, new THREE.BoxGeometry(w - .5, 5.6, 6.4), 'steel', 0, Math.cos(a) * (R + 1.8), Math.sin(a) * (R + 1.8), a); }
}
/** Walec: 3 rzędy po 8 grubych kłów. */
function roller(p, R, w) {
  const g = new THREE.Group(); g.rotation.x = P.rot; p.add(g);
  put(g, new THREE.LatheGeometry([[0, -w / 2], [R, -w / 2], [R, w / 2], [0, w / 2]].map(([a, b]) => new THREE.Vector2(a, b)), 60), 'iron', 0, 0, 0, 0, 0, PI / 2);
  for (const c of [-1, 0, 1]) for (let i = 0; i < 8; i++) {
    const a = (i + (c ? 0 : .5) + .2) / 8 * TAU;
    put(g, cyl(3.7, .9, 9, 10), 'spike', c * w * .33, Math.cos(a) * (R + 3.4), Math.sin(a) * (R + 3.4), a);
  }
}
/** Płaska zębatka (znak rodziny mech). */
function cog(p, m, x, y, z, r, d) {
  const sh = new THREE.Shape();
  for (let i = 0; i < 32; i++) { const a = (i + .5) / 32 * TAU, q = i % 4 < 2 ? r : r * .7; (i ? sh.lineTo : sh.moveTo).call(sh, Math.cos(a) * q, Math.sin(a) * q); }
  const h = new THREE.Path(); h.absarc(0, 0, r * .3, 0, TAU, true); sh.holes.push(h);
  put(p, new THREE.ExtrudeGeometry(sh, { depth: d, bevelEnabled: false }), m, x, y, z);
}

function build() {
  parts = []; oid = 0;
  const G = new THREE.Group(), Y = 47;
  // cokół: 5 dużych ciosów, belka, dwie nogi; w środku palenisko
  for (const [a, b] of [[-41, -28], [-28, -14], [14, 28], [28, 41]]) box(G, 'stone', a + .4, b - .4, 0, 17, -18, 20);
  box(G, 'dark', -40, 40, 0, 16, -17, 17);
  box(G, 'iron', -44, 44, 17, 22.5, -21, 24);
  for (const x of [-40, 40]) box(G, 'iron', x - 4, x + 4, 0, 17, 18, 25);
  // palenisko: szeroka szyba z dwiema grubymi kratami
  box(G, 'iron', -15.5, 15.5, 0, 17, 15, 21);
  box(G, 'glass', -12, 12, 3, 14, 20.5, 21.6);
  for (const x of [-4, 4]) box(G, 'rim', x - 1.1, x + 1.1, 2, 15, 21.6, 23.4);
  // słupy
  for (const x of [-21.5, 21.5]) for (const z of [-15, 15]) bar(G, 'iron', [x, 20, z * 1.4], [x, 76, z], 4.4);
  // wirnik
  const D = new THREE.Group(); D.position.y = Y; G.add(D);
  spin(D, () => { wheel(D, -31, 23, 9); wheel(D, 31, 23, 9); roller(D, 16, 37); }, 1);
  // lej: gładkie skrzydła, z przodu emaliowana tablica z zębatką
  box(G, 'iron', -25, 25, 74, 79, -17, 17);
  const hop = put(G, cyl(24, 32, 14, 4, true).toNonIndexed(), 'iron', 0, 86, 0, 0, PI / 4, 0); hop.geometry.computeVertexNormals();
  for (const s of [-1, 1]) { bar(G, 'rim', [-24, 93, s * 23], [24, 93, s * 23], 3.6); bar(G, 'rim', [s * 23, 93, -24], [s * 23, 93, 24], 3.6); }
  box(G, 'dark', -20, 20, 86, 88, -20, 20);
  box(G, 'brass', -17.5, 17.5, 71.5, 91, 23, 25);
  box(G, 'enamel', -15.5, 15.5, 73.5, 89, 24.6, 26);
  cog(G, 'mark', 0, 81.2, 26, 7, .8);
  // dwa duże rogi w leju: lewy osiada, prawy wpada, z góry spada następny
  const L = P.work ? [0, -1.5, -3, -4, -6, -2, 1.5, .8][P.i] : 0;
  const Q = P.work ? [[0, 0], [-5, .06], [-12, .14], [-24, .2], [-30, .2], [-30, .2], [15, .5], [4, .2]][P.i] : [0, 0];
  spin(G, () => horn(G, -7, 86 + L, 2, 28, 6.4, -1.35, .1, 0, .02 + L * .015));
  spin(G, () => horn(G, 7, 86 + Q[0], 4, 28, 6.4, 1.35, .1, 0, -.02 - Q[1]));
  // kominek = maszt proporca
  put(G, cyl(3.8, 3.8, 82, 14), 'iron', CHIM[0], 41, CHIM[2]);
  put(G, cyl(5.6, 5.6, 5, 14), 'rim', CHIM[0], CHIM[1] - 4, CHIM[2]);
  box(G, 'iron', -59, -47, 0, 6, -5, 6);
  bar(G, 'iron', [-72, 74, 4], [-50, 74, 4], 3.2);
  const sh = new THREE.Shape(), top = 73, A = P.work ? 3.2 : 2;
  [[-71.5, 73], [-71.5, 55], [-71.5, 36], [-64.5, 43], [-58, 36], [-58, 55], [-58, 73]].map(([x, y]) => { const w = (top - y) / 37, b = (top - y) * .05, a = P.t * TAU + b;
    return [x + w * A * (Math.sin(a) - Math.sin(b)), y + w * .8 * (Math.cos(a) - Math.cos(b))]; }).forEach(([x, y], i) => (i ? sh.lineTo(x, y) : sh.moveTo(x, y)));
  spin(G, () => put(G, new THREE.ExtrudeGeometry(sh, { depth: 1, bevelEnabled: false }), 'cloth', 0, 0, 6));
  box(G, 'mark', -66.1, -63.5, 52, 68, 7, 7.8); box(G, 'mark', -69.3, -60.3, 60.6, 63.2, 7, 7.8);
  // duży manometr na słupku
  bar(G, 'iron', [43.5, 16, 22], [43.5, 36, 25], 5); box(G, 'iron', 38, 48, 14, 20, 16, 25);
  const mg = new THREE.Group(); mg.position.set(43.5, 42, 27.5); mg.rotation.set(-.2, -.42, 0); G.add(mg);
  put(mg, cyl(11, 11, 5, 32), 'brass', 0, 0, 0, PI / 2);
  put(mg, new THREE.CircleGeometry(8.6, 32), 'dial', 0, 0, 2.8);
  put(mg, new THREE.RingGeometry(4.6, 8.6, 20, 1, -.55, 1.35), 'red', 0, 0, 3.1);
  spin(mg, () => { const n = new THREE.Group(); n.position.z = 3.6; n.rotation.z = .95 - P.needle; mg.add(n);
    put(n, new THREE.BoxGeometry(2.5, 10.5, .4), 'ink', 0, 2.8, 0); put(n, new THREE.CircleGeometry(2, 12), 'ink', 0, 0, .3); });
  // zmielone rogi: kilka dużych brył i jeden róg
  for (const [x, y, z, r, m] of [[22, 3, 35, 5.5, 'rubble'], [33, 3, 34, 5, 'rubble'], [28, 7.5, 32, 4.6, 'rubble'], [40, 2, 37, 3.6, 'bone'], [15, 2, 38, 3.4, 'bone']])
    put(G, new THREE.DodecahedronGeometry(r, 0), m, x, y, z, r, r * 2);
  horn(G, 26, 4, 41, 17, 4, 1.4, .3, 0, -.55);
  if (P.work) spin(G, () => {
    // róg niesiony kłami w dół (klatki 1–3), w HIT pęka na belce; do klatki 0 wszystko opada
    if (P.i > 0 && P.i < HIT) {
      const a = .15 + P.i * .42, q = 24;
      horn(G, -11 + P.i, Y + Math.cos(a) * q, Math.sin(a) * q, 24, 5.4, 1.5, 0, 0, -1.2 + P.i * .1);
    }
    const h = P.i - HIT;
    if (h >= 0 && h < 3) for (let i = 0; i < 9; i++) {
      const t = h + .5, d = (i - 4) / 4, up = 2 + 34 * hash(i + 30);
      put(G, new THREE.TetrahedronGeometry((i % 2 ? 4.2 : 5.6) * (1 - h * .15)), 'bone', d * 9 + d * 7 * t, Math.max(3, 27 + up * t - 11 * t * t), 28 + 4 * t, i + t, i * 2 + t, 0);
    }
  });
  return G;
}

const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
function flat(kind, o) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { a: { value: new THREE.Vector2(o.m + (o.mv ? 32 : 0), o.o) } },
    vertexShader: 'varying vec3 n,q;varying float z;void main(){q=position;n=normalMatrix*normal;vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
    fragmentShader: `uniform vec2 a;varying vec3 n,q;varying float z;${NOISE}void main(){vec3 k=normalize(n);if(!gl_FrontFacing)k=-k;
      gl_FragColor=${kind === 'id' ? 'vec4(a.x/255.,a.y/255.,(z+300.)/300.,1.)' : 'vec4(k*.5+.5,1.)'};}` });
}
function lam(ax = 0, T = 0, t = 0) {
  const m = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  m.onBeforeCompile = (s) => {
    s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position;');
    s.uniforms.cs = { value: new THREE.Vector4(Math.cos(T), Math.sin(T), t, ax) };
    s.fragmentShader = `uniform vec4 cs;varying vec3 vq;${NOISE}
      float tone(vec3 p){return .62+.5*vn(p*.55)+.32*vn(p*1.5+9.);}\n` + s.fragmentShader.replace('#include <color_fragment>',
      `#include <color_fragment>\nfloat tn=tone(vq);
      if(cs.z>0.){vec3 p=cs.w<1.5?vec3(cs.x*vq.x-cs.y*vq.z,vq.y,cs.y*vq.x+cs.x*vq.z):vec3(cs.x*vq.x-cs.y*vq.y,cs.y*vq.x+cs.x*vq.y,vq.z);
        tn=mix(tn,tone(p),cs.z);}
      diffuseColor.rgb*=tn;`);
  };
  return m;
}
let r;
export function render(strip, i) {
  P = pose(strip, i);
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.setSize(N * S, N * S); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  }
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 300);
  const yaw = -.52, pit = .27, at = new THREE.Vector3(-3, 54, 0);
  cam.position.set(Math.sin(yaw) * Math.cos(pit), Math.sin(pit), Math.cos(yaw) * Math.cos(pit)).multiplyScalar(150).add(at);
  cam.lookAt(at); cam.zoom = .85; cam.updateProjectionMatrix(); cam.updateMatrixWorld();
  const c = new THREE.Vector3(...CHIM).project(cam);
  const G = build(), out = { chim: [(c.x + 1) * N / 2, (1 - c.y) * N / 2] }, sc = new THREE.Scene(); sc.add(G);
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const k of ['id']) { for (const p of parts) p.material = flat(k, p.userData); snap(k); }
  const mat = lam();
  for (const p of parts) {
    // szum na wirniku płynnie przechodzi w szum obrócony o pętlę (90°)
    const big = p.userData.T && P.turn > 0 && p.geometry.type === 'LatheGeometry';
    p.material = big ? lam(1, PI / 2, P.turn) : mat; p.castShadow = p.receiveShadow = true; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.5); sun.position.set(-85, 130, 95); sun.target.position.set(0, 40, 0);
  Object.assign(sun.shadow.camera, { left: -95, right: 95, top: 95, bottom: -95, near: 1, far: 400 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .5; sun.castShadow = true;
  const sky = new THREE.HemisphereLight(0xffffff, 0x222222, .75);
  sc.add(sun, sun.target, sky); snap('lit');
  sc.remove(sun, sky);
  // dwa żary osobno, natężenie na klatkę nadaje pack.py
  const e = new THREE.PointLight(0xffffff, 330, 46, 2); e.position.set(0, 9, 31);
  const u = new THREE.PointLight(0xffffff, 110, 40, 2); u.position.set(0, 25, 25);
  sc.add(e); snap('eye'); sc.remove(e); sc.add(u); snap('under');
  sc.traverse((o) => { o.geometry?.dispose(); if (o.material && o.material !== mat) o.material.dispose(); });
  return out;
}
