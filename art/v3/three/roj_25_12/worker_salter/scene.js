// worker_salter – solarz „Undevil Inc.". 1 jednostka = 1 komórka sprite'a (2 px w grze); ziemia y = 0, lokalnie przód = +z,
// bliższy bok = +x; całość obrócona o YAW w lewo (naprzeciw hordy). Przebiegi: id (R materiał, G część, B głębokość), lit.
import * as THREE from 'three';
export const S = 8;
const M = { coat: 1, mantle: 2, dark: 3, iron: 4, brass: 5, sack: 6, salt: 7, leather: 8, cross: 9, horn: 10, bone: 11, grain: 12, dust: 13, stump: 14, bellow: 15 };
const TAU = Math.PI * 2, YAW = -1.02, V = (...a) => new THREE.Vector3(...a);
let parts, oid;
function put(p, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, id) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: id ?? ++oid };
  p.add(o); parts.push(o); return o;
}
const ball = (r, sx = 1, sy = 1, sz = 1) => { const g = new THREE.SphereGeometry(r, 28, 20); g.scale(sx, sy, sz); return g; };
const cyl = (a, b, h, n = 24) => new THREE.CylinderGeometry(a, b, h, n);
const box = (a, b, c) => new THREE.BoxGeometry(a, b, c);
const tube = (pts, r) => new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, r, 10);
function bone(p, m, a, b, r0, r1, id) {
  const v = b.clone().sub(a), o = put(p, cyl(r1, r0, v.length(), 14), m, 0, 0, 0, 0, 0, 0, id);
  o.position.copy(a).addScaledVector(v, .5); o.quaternion.setFromUnitVectors(V(0, 1, 0), v.normalize());
  put(p, ball(r1), m, b.x, b.y, b.z, 0, 0, 0, o.userData.o); return o.userData.o;
}
/** Ręka w rękawie: łokieć zgięty w stronę `pole`, mankiet i rękawica. */
function arm(p, a, c, pole) {
  const l0 = 10, l1 = 10, d = c.clone().sub(a), L = Math.min(d.length(), l0 + l1 - .05); d.normalize();
  const k = L / 2, h = Math.sqrt(Math.max(0, l0 * l0 - k * k)), q = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  const mid = a.clone().addScaledVector(d, k).addScaledVector(q, h), end = a.clone().addScaledVector(d, L);
  const id = bone(p, 'coat', a, mid, 3.6, 3.1), wr = mid.clone().lerp(end, .72);
  bone(p, 'coat', mid, wr, 3.1, 3.5, id);
  bone(p, 'leather', wr, end, 2.3, 2.5);
}
/** Płat tkaniny dookoła osi y: pierścienie [y, rx, rz, z0]; fałdy rosną ku dołowi, dolny brzeg postrzępiony. */
function cloth(p, m, rings, { fold = 0, n = 9, rag = 0, sway = 0, ph = 0, gap = 0 } = {}) {
  const A = 96, K = 10, pos = [], idx = [];
  for (let i = 0; i <= K; i++) {
    const t = i / K, f = t * (rings.length - 1), j = Math.min(rings.length - 2, Math.floor(f)), u = f - j;
    const [y, rx, rz, z0] = rings[j].map((v, q) => v + (rings[j + 1][q] - v) * u);
    for (let a = 0; a <= A; a++) {
      const th = gap / 2 + a / A * (TAU - gap), w = 1 + fold * t * Math.sin(th * n + ph);
      const tooth = Math.abs(((th * 11 / TAU) % 1) - .5) * 2, r = i === K ? rag * (tooth + .5 * Math.sin(th * 5)) : 0;
      pos.push(Math.sin(th) * rx * w, y + r, z0 + Math.cos(th) * rz * w - sway * t * t);
    }
  }
  for (let i = 0; i < K; i++) for (let a = 0; a < A; a++) { const q = i * (A + 1) + a, b = q + A + 1; idx.push(q, b, q + 1, b, b + 1, q + 1); }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals();
  return put(p, g, m);
}

/** Poza: cały ruch w jednym miejscu. `bel` – długość miecha, `tilt` – lufa w dół, `push` – broń do przodu. */
function pose(strip, i) {
  const P = { y: 0, lean: .1, nod: .1, tilt: .24, push: 0, lift: 0, bel: 9, wheel: 0, sway: 0, ph: 0, sag: 0, tail: 0, tip: 0, grains: -1, step: 0 };
  if (strip === 'idle') {
    P.y = [0, 0, -1, -1, -1, 0][i];
    P.sway = [0, .5, 1, 1, .5, 0][i]; P.tail = [0, .5, 1, .6, -.2, -.4][i]; P.tip = [0, 0, .5, 1, .5, 0][i];
    P.bel = [9, 9, 8, 8, 8, 9][i];
  } else {
    P.y = [0, 0, 1, -2, -2, -1, -1, 0][i];
    P.lean = [.1, 0, -.12, .34, .16, .08, .1, .1][i];
    P.nod = [.1, .05, .1, .02, -.12, 0, .06, .1][i];
    P.tilt = [.24, .1, -.04, .02, -.2, -.08, .08, .2][i];
    P.push = [0, -1, -3, 4, 0, -1, 0, 0][i];
    P.lift = [0, 1, 2, 2, 2, 1, 1, 0][i];
    P.bel = [9, 11.5, 14, 3, 3, 5, 7, 9][i];
    P.wheel = [0, -.35, -.8, .9, 2.2, 3.1, 3.7, 4.0][i] * TAU / 4 / 1;  // 4 ramiona: 4 × 90° = pełny obrót, pętla bez skoku
    P.sway = [0, -.5, -1.5, 1, 3, 2, 1, .3][i]; P.tip = [0, -.5, -1, 1.5, 2.5, 1.5, .6, 0][i];
    P.sag = [0, 0, 0, .5, 1, 1, .5, 0][i]; P.tail = [0, .4, 1, -1.2, -.8, 0, .4, .2][i];
    P.grains = i >= 3 && i <= 5 ? i - 3 : -1; P.step = [0, 0, 0, 1, 1, .5, 0, 0][i];
  }
  return P;
}

function worker(P) {
  const R = new THREE.Group(); R.rotation.y = YAW; R.position.x = 5;
  // buty stoją w miejscu
  for (const [x, z, id] of [[-5, 5, 240], [5, -4, 241]]) {
    put(R, ball(1, 3.1, 2.7, 5), 'leather', x, 2.4, z + 1.6, 0, 0, 0, id);
    put(R, cyl(2.9, 2.7, 9), 'leather', x, 6, z - .5, 0, 0, 0, id);
    put(R, cyl(3.2, 3.2, 1.3), 'iron', x, 6.2, z - .5);
  }
  // ogon nawróconego: tylko grot wystaje spod płaszcza
  const tl = [V(-1, 9, -8), V(0, 4, -13), V(1, 3.5, -18), V(1 + P.tail, 8, -21)];
  const tid = put(R, tube(tl, 1), 'horn').userData.o;
  const tp = put(R, new THREE.ConeGeometry(2.4, 4.6, 4), 'horn', 0, 0, 0, 0, 0, 0, tid); tp.position.copy(tl[3]).add(V(0, 1.6, 0));
  // płaszcz: dół stoi, góra oddycha
  cloth(R, 'coat', [[27 + P.y, 7, 6, 0], [18 + P.y * .5, 9.5, 8.5, -.5], [6, 12, 11, -1.5]], { fold: .07, n: 9, rag: 2.2, sway: P.sway });
  const hip = V(0, 25 + P.y, 0), T = new THREE.Group(); T.position.copy(hip); T.rotation.x = P.lean; R.add(T);
  put(T, ball(1, 7.8, 11.5, 6.6), 'coat', 0, 8.5, 0);
  put(T, new THREE.TorusGeometry(7, 1.2, 8, 36), 'leather', 0, 1.6, 0, Math.PI / 2, 0, 0).scale.y = .88;
  put(T, box(3.2, 3.4, 1.4), 'brass', 3, 1.6, 6);
  // szarfa z krzyżem przy bliższym biodrze
  const st = put(R, box(.8, 12, 5.4), 'mantle', 10.6, 18.5 + P.y * .5, -3.4 - P.sway * .3, .05, 0, .16);
  st.userData.o = 250;
  // worek soli na żelaznym stelażu
  const B = new THREE.Group(); B.position.set(1, 11.5 - P.sag, -17); T.add(B);
  put(B, ball(1, 10, 11 - P.sag, 9.6), 'sack', 0, 0, 0);
  put(B, ball(1, 7.8, 8 - P.sag, 7.4), 'sack', 0, 7, .4, 0, 0, 0, oid);
  put(B, new THREE.TorusGeometry(4.6, 1.5, 10, 30), 'leather', 0, 14 - P.sag, .4, Math.PI / 2, 0, 0);
  put(B, ball(1, 4.8, 3.2, 4.8), 'salt', 0, 14.8 - P.sag, .4);
  for (const y of [-6.5, 5]) { const h = put(B, new THREE.TorusGeometry(9, .9, 8, 44), 'iron', 0, y, 0, Math.PI / 2, 0, 0); h.scale.set(1, .97, 1); }
  put(B, box(1.4, 8, 2.3), 'cross', 9.5, -.8, -2, 0, .2, 0, 230); put(B, box(1.4, 2.2, 6.4), 'cross', 9.5, .6, -2, 0, .2, 0, 230);
  // pelerynka
  cloth(T, 'mantle', [[20, 4, 4, 0], [17, 8.5, 7, -.3], [10.5, 11, 8.8, -.6]], { fold: .06, n: 8, rag: 2.4, sway: P.sway * .4 });
  // kaptur: pustka zamiast twarzy, spiłowane rogi z mosiężną skuwką u nasady
  const H = new THREE.Group(); H.position.set(0, 26.5, 1.8); H.rotation.x = P.nod; T.add(H);
  const hd = put(H, ball(1, 8.4, 9.2, 8.6), 'coat').userData.o;
  const tip = V(0, 5.5 - P.tip * .5, -13 - P.tip * .3);
  const c = put(H, cyl(.7, 7.4, 13, 24), 'coat', 0, 0, 0, 0, 0, 0, hd); c.position.copy(V(0, 2.4, -2)).lerp(tip, .5); c.quaternion.setFromUnitVectors(V(0, 1, 0), tip.clone().sub(V(0, 2.4, -2)).normalize());
  put(H, ball(1, 5.9, 7.3, 2.6), 'dark', 0, -1, 7.5);
  const rim = put(H, new THREE.TorusGeometry(6.3, 1.5, 10, 44), 'coat', 0, -.8, 7.3); rim.scale.y = 1.2;
  for (const s of [-1, 1]) {
    put(H, cyl(1.5, 2.1, 6, 14), 'stump', s * 4.9, 10.2, 1.5, .12, 0, -s * .3);
    put(H, cyl(2.4, 2.6, 1.6, 14), 'brass', s * 4.3, 8.6, 1.3, .12, 0, -s * .3);
  }
  // MIOTACZ: tylna płyta z rączką – miech – bęben z kołem – lufa – mosiężny lejek
  const G = new THREE.Group(); G.position.set(9.5, 27.5 + P.y + P.lift, 11 + P.push); G.rotation.x = P.tilt; R.add(G);
  put(G, cyl(6.2, 6.2, 7.5, 28), 'iron', 0, 0, 0, 0, 0, Math.PI / 2);
  put(G, new THREE.TorusGeometry(5.9, .9, 8, 32), 'iron', 3.8, 0, 0, 0, Math.PI / 2, 0);
  const wh = new THREE.Group(); wh.position.x = 4.8; wh.rotation.x = P.wheel; G.add(wh);
  for (const q of [0, 1]) put(wh, box(.9, 9, 1.5), 'brass', 0, 0, 0, q * Math.PI / 2, 0, 0, 220);
  put(wh, ball(1.7), 'cross', .5, 0, 0);
  put(G, cyl(2.7, 3.3, 9), 'iron', 0, .4, 8.6, Math.PI / 2, 0, 0);
  for (const z of [6.8, 11]) put(G, cyl(3.5, 3.5, 1.4), 'brass', 0, .4, z, Math.PI / 2, 0, 0);
  const bell = [[2.6, 0], [3, 3], [4.6, 5.6], [7.4, 7.8], [7.6, 8.4]].map(([r, y]) => new THREE.Vector2(r, y));
  put(G, new THREE.LatheGeometry(bell, 32), 'brass', 0, .4, 12.5, Math.PI / 2, 0, 0);
  put(G, cyl(6.2, 6.2, .5), 'dark', 0, .4, 19.9, Math.PI / 2, 0, 0);
  put(G, ball(1, 3, 2, 1), 'salt', 0, -2.4, 20.2);
  for (let k = 0; k < 4; k++) {                                        // miech: cztery fałdy
    const z = -5.2 - P.bel * (k + .5) / 4, h = P.bel / 4;
    put(G, cyl(6, 4, h * .5 + .01), 'bellow', 0, 0, z - h * .25, Math.PI / 2, 0, 0, 200 + k); put(G, cyl(4, 6, h * .5 + .01), 'bellow', 0, 0, z + h * .25, Math.PI / 2, 0, 0, 200 + k);
  }
  const zb = -5.6 - P.bel; put(G, box(10, 12, 1.6), 'iron', 0, 0, zb); put(G, box(1.8, 2, 4), 'brass', 1, 0, zb - 2.4);
  put(G, cyl(2.4, 2.4, 1.3), 'brass', 0, 6.6, 0); put(G, cyl(3, 3, 1.4), 'brass', 1.6, 8, 3.2, 0, 0, Math.PI / 2); put(G, cyl(2.1, 2.1, 1.7), 'bone', 1.8, 8, 3.2, 0, 0, Math.PI / 2);
  R.updateMatrixWorld(true);
  const loc = (g, v) => R.worldToLocal(g.localToWorld(v));
  // wąż z worka do bębna
  const a = loc(B, V(7.5, -7.5, 3)), b = loc(G, V(3, -5, -1));
  put(R, tube([a, a.clone().add(V(3, -5, 5)), b.clone().add(V(1, -7, -6)), b], 1.6), 'iron');
  arm(R, loc(T, V(8.2, 14.5, 0)), loc(G, V(2.6, 0, zb - 3)), V(.5, -1, -.35));
  arm(R, loc(T, V(-7, 14.5, 1)), loc(G, V(-2.5, -3, 8.6)), V(-.6, -1, 0));
  // resztki soli sypiące się z lejka (główny strzał = osobna taśma)
  if (P.grains >= 0) {
    const q = loc(G, V(0, .4, 20.5)), rnd = rng(5);
    for (let k = 0; k < [16, 9, 5][P.grains]; k++) {
      const u = rnd(), w = rnd(), s = rnd(), d = P.grains;
      put(R, box(1.5, 1.5, 1.5), 'grain', q.x + (u - .5) * 9, q.y + (w - .5) * (d ? 5 : 11) - d * d * 4 - d * 3, q.z + s * (d ? 5 : 7) + d, u * 3, w * 3, 0, 210);
    }
  }
  R.userData.muzzle = () => { const v = G.localToWorld(V(0, .4, 20.5)); return v; };
  return R;
}
const rng = (s) => () => { s = (s * 16807 + 11) % 2147483647; return s / 2147483647; };

/** Strzał: kadr 96×48 komórek, wylot lejka przy prawej krawędzi (x = 45, y = 0), lot w lewo. */
function shot(i) {
  const R = new THREE.Group(), rnd = rng(77), t = i + .55;
  for (let k = 0; k < 250; k++) {
    const t0 = rnd() * 1.25, v = 11 + Math.sqrt(rnd()) * 27, a = (rnd() + rnd() - 1) * .46, sz = .8 + rnd() * rnd() * 2.4, sp = rnd(), z = rnd() * 8;
    const u = t - t0; if (u <= 0 || (i >= 4 && sp < (i - 3) * .3 + (v < 20 ? .2 : 0))) continue;
    const far = v * (1 - Math.exp(-u * .62)) / .62 * 1.25, x = 45 - Math.cos(a) * far, y = Math.sin(a) * far - .3 * u * u;
    const fast = Math.exp(-u * .62) * v, o = put(R, box(sz + fast * .16, sz, sz), 'grain', x, y, z, u * sp * 2, 0, -a * -1 + (u > 1.6 ? sp * u : 0), 1 + k % 190);
    if (i === 5) o.scale.setScalar(.75);
  }
  const rd = rng(31);
  for (let k = 0; k < 15; k++) {                                       // kłęby pyłu za kryształami
    const u = t - k * .09, g = rd(), h = rd(); if (u <= 0) continue;
    const x = 45 - (13 + g * 20) * (1 - Math.exp(-u * .7)) / .7 * 1.1, r = (2 + h * 3.4) * Math.min(1, .45 + u * .4) * Math.max(0, 1 - Math.max(0, u - 1.9) / 2.3);
    if (r > .7) put(R, ball(r), 'dust', x, (h - .5) * 17 * Math.min(1, u * .4) + u * .6, -12, 0, 0, 0, 200);
  }
  return R;
}
function flat(o) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { a: { value: new THREE.Vector2(o.m, o.o) } },
    vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform vec2 a;varying float z;void main(){gl_FragColor=vec4(a.x/255.,a.y/255.,(z+150.)/100.,1.);}' });
}
let r;
export function render(strip, i) {
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  }
  const fx = strip === 'shot', W = fx ? 96 : 80, H = fx ? 48 : 80;
  r.setSize(W * S, H * S);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300), pit = fx ? 0 : .04;
  cam.position.set(0, Math.sin(pit) * 100, Math.cos(pit) * 100); cam.lookAt(0, 0, 0);
  if (!fx) cam.setViewOffset(W * S, H * S, 0, -(H / 2 - 3) * S, W * S, H * S);   // ziemia 3 komórki nad dołem klatki
  cam.updateProjectionMatrix(); cam.updateMatrixWorld();
  parts = []; oid = 0;
  const sc = new THREE.Scene(), out = {}, g = fx ? shot(i) : worker(pose(strip, i)); sc.add(g); sc.updateMatrixWorld(true);
  if (!fx) { const v = g.userData.muzzle().project(cam); console.log('wylot', strip, i, Math.round((v.x + 1) * 80), Math.round((1 - v.y) * 80)); }
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const p of parts) p.material = flat(p.userData); snap('id');
  const mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  for (const p of parts) { p.material = mat; p.castShadow = p.receiveShadow = !fx; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.5); sun.position.set(-60, 95, 75);
  Object.assign(sun.shadow.camera, { left: -55, right: 55, top: 65, bottom: -55, near: 1, far: 260 });
  sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002; sun.shadow.normalBias = .4; sun.castShadow = !fx;
  sc.add(sun, new THREE.HemisphereLight(0xffffff, 0x333333, .85)); snap('lit');
  sc.traverse((o) => o.geometry?.dispose());
  return out;
}
