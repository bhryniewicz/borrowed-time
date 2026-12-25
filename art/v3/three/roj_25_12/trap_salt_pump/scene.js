// Pompa Solna: 1 jednostka = 1 komórka (2 px grafiki), y w górę, posadzka y = 0. Przebiegi: id, nrm, z, lit.
import * as THREE from 'three';
const N = 120, S = 8, TILT = 0.2;
// Numery części: pack.py przypisuje im materiał (PARTS).
export const P = { stone: 1, stoneTop: 2, wood: 3, iron: 4, tank: 5, dome: 6, band: 7, cross: 8, pipe: 9, flange: 10,
  brass: 11, wheel: 12, spoke: 13, glow: 14, frame: 15, cloth: 16, sigil: 17, salt: 18, stream: 19, dial: 20, needle: 21, chain: 22, rivet: 23, seam: 24 };
let G;
const add = (g, id, x = 0, y = 0, z = 0) => { const m = new THREE.Mesh(g); m.userData.id = id; m.position.set(x, y, z); G.add(m); return m; };
const box = (x0, y0, x1, y1, z0, z1, id) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), id, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const cyl = (x, y0, y1, r0, r1, id, z = 0, n = 40) => add(new THREE.CylinderGeometry(r1, r0, y1 - y0, n), id, x, (y0 + y1) / 2, z);
const V = (a) => new THREE.Vector3(...a);
function beam(a, b, r, id, n = 14) {                       // walec między dwoma punktami
  const p = V(a), q = V(b), d = q.clone().sub(p);
  const m = add(new THREE.CylinderGeometry(r, r, d.length(), n), id);
  m.position.copy(p).add(q).multiplyScalar(.5);
  m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  return m;
}
/** Rura o kolankach zaokrąglonych promieniem k. */
function pipe(pts, r, k, id) {
  const path = new THREE.CurvePath(), v = pts.map(V);
  let from = v[0];
  for (let i = 1; i < v.length - 1; i++) {
    const a = v[i].clone().add(v[i - 1].clone().sub(v[i]).setLength(k)), b = v[i].clone().add(v[i + 1].clone().sub(v[i]).setLength(k));
    path.add(new THREE.LineCurve3(from, a)); path.add(new THREE.QuadraticBezierCurve3(a, v[i], b)); from = b;
  }
  path.add(new THREE.LineCurve3(from, v[v.length - 1]));
  add(new THREE.TubeGeometry(path, 160, r, 20), id);
}
/** Wycinek płaszcza zbiornika (naklejka na walcu). */
const shell = (x, z, r, y0, y1, a0, a1, id) => add(new THREE.CylinderGeometry(r, r, y1 - y0, 20, 1, true, a0, a1 - a0), id, x, (y0 + y1) / 2, z);
const rng = (s) => () => ((s = (s * 16807) % 2147483647) / 2147483647);

function build(work) {
  G = new THREE.Group();
  const rnd = rng(77);
  // Podest: kamienne bloki, belki, stopnie z lewej
  box(-46, 0, 40, 17, -20, 13, P.stone);
  box(-49, 17, 43, 21, -23, 16, P.stoneTop);
  for (const x of [-45, -23, -1, 21, 37]) box(x, 0, x + 5, 17, 13, 16, P.wood);
  for (const [a, b] of [[-40, -23], [-18, -1], [4, 21]]) { beam([a, 1, 14], [b, 16, 14], 1.4, P.wood, 4); beam([a, 16, 14], [b, 1, 14], 1.4, P.wood, 4); }
  box(-57, 0, -46, 6, -14, 11, P.stoneTop); box(-53, 6, -46, 12, -14, 11, P.stoneTop);
  box(-49, 21, -45, 29, 10, 14, P.wood); box(-50, 28, -44, 31, 9, 15, P.iron);
  // Zbiornik
  const X = 12, R = 23;
  cyl(X, 21, 27, R + 3, R + 3, P.iron); cyl(X, 27, 36, R - 5, R - 1, P.iron);
  for (const a of [-1.15, -.4, .4, 1.15]) beam([X + Math.sin(a) * (R + 1), 21, Math.cos(a) * (R + 1)], [X + Math.sin(a) * (R - 1), 38, Math.cos(a) * (R - 1)], 1.9, P.wood, 6);
  cyl(X, 36, 88, R, R, P.tank);
  for (const [y, h] of [[36, 4], [83, 5]]) cyl(X, y, y + h, R + 1.6, R + 1.6, P.band);
  for (const y of [38, 85.5]) for (let i = 0; i < 24; i++) { const a = i / 24 * Math.PI * 2 + .1; add(new THREE.SphereGeometry(1.05, 8, 6), P.rivet, X + Math.sin(a) * (R + 1.7), y, Math.cos(a) * (R + 1.7)); }
  add(new THREE.LatheGeometry([[R + .5, 0], [R - 2, 5], [R - 7, 10], [R - 14, 13], [0, 14]].map(([r, y]) => new THREE.Vector2(r, y)), 40), P.dome, X, 88, 0);
  for (const a of [-1.2, -.4, .4, 1.2]) pipe([[X + Math.sin(a) * R, 89, Math.cos(a) * R], [X + Math.sin(a) * (R - 6), 98.5, Math.cos(a) * (R - 6)], [X, 102.5, 0]], 1, 3, P.band);
  cyl(X, 100, 104, 8, 8, P.band); cyl(X, 104, 107, 5.5, 4.5, P.brass); add(new THREE.SphereGeometry(2.6, 14, 10), P.brass, X, 108, 0);
  // Krzyż na boku: lekko w lewo, żeby łapał światło
  const c = -.2;
  shell(X, 0, R + .5, 51, 77, c - .085, c + .085, P.cross);
  shell(X, 0, R + .5, 65.5, 69.3, c - .36, c + .36, P.cross);
  // Blachy: szwy pionowe i poziomy
  shell(X, 0, R + .3, 60, 60.9, -1.5, c - .5, P.seam); shell(X, 0, R + .3, 60, 60.9, c + .5, 1.5, P.seam);
  for (const a of [-.95, .62]) shell(X, 0, R + .3, 40, 83, a - .02, a + .02, P.seam);
  // Rury: gruba do wylotu, cienka ciśnieniowa z podestu do kopuły
  const px = -32, pz = 6;
  pipe([[X - R + 3, 71, pz], [px, 71, pz], [px, 55, pz]], 4.6, 9, P.pipe);
  beam([X - R - 3, 71, pz], [X - R + 2, 71, pz], 6.8, P.flange, 24);
  beam([-21, 71, pz], [-18, 71, pz], 6, P.flange, 24);
  cyl(px, 57, 61, 6.4, 6.4, P.flange, pz); cyl(px, 50, 57, 7, 5.4, P.brass, pz); cyl(px, 49.6, 50, 5.4, 5.4, P.needle, pz);
  pipe([[-20, 21, -8], [-20, 86, -8], [X - R + 4, 86, -8]], 2.6, 7, P.pipe);
  for (const y of [26, 60, 77]) cyl(-20, y, y + 3, 4, 4, P.flange, -8);
  // Zawór na rurze i manometr
  cyl(-23, 75, 81, 1.4, 1.4, P.iron, pz);
  const val = add(new THREE.TorusGeometry(5, 1.2, 8, 20), P.cloth, -23, 82, pz); val.rotation.x = Math.PI / 2 - .5;
  beam([-28, 82, pz], [-18, 82, pz], .9, P.cloth, 6);
  const dial = [-10, 44, 17];
  beam([-10, 21, 13], [-10, 38, 14], 1.6, P.pipe);
  beam([dial[0], dial[1], 12], dial, 7.4, P.brass, 28); beam([dial[0], dial[1], 16], [dial[0], dial[1], 17.6], 5.8, P.dial, 28);
  const na = work ? -.95 : .8;
  beam([dial[0] + Math.sin(na) * 1.5, dial[1] - Math.cos(na) * 1.5, 18.8], [dial[0] - Math.sin(na) * 5, dial[1] + Math.cos(na) * 5, 18.8], .6, P.needle, 6);
  // Okienko paleniska pod ciśnieniem
  box(8, 22, 20, 35, 20, 25.5, P.frame); box(10.4, 24.4, 17.6, 32.6, 25, 26.2, P.glow);
  box(13.4, 24, 14.6, 33, 26, 27, P.frame);
  // Koło zamachowe z korbą
  const wx = 41.4, wy = 17, wz = 24, wr = 13.5, w0 = work ? Math.PI / 6 : 0;
  beam([wx, wy, 8], [wx, wy, wz + 3], 2.6, P.brass, 16);
  add(new THREE.TorusGeometry(wr, 2, 10, 48), P.wheel, wx, wy, wz);
  for (let i = 0; i < 3; i++) { const a = w0 + i * Math.PI / 3; beam([wx - Math.cos(a) * wr, wy - Math.sin(a) * wr, wz], [wx + Math.cos(a) * wr, wy + Math.sin(a) * wr, wz], 1.1, P.spoke, 8); }
  const ha = work ? -.52 : 1.05;
  beam([wx + Math.cos(ha) * 10, wy + Math.sin(ha) * 10, wz], [wx + Math.cos(ha) * 10, wy + Math.sin(ha) * 10, wz + 9], 1.9, P.brass, 10);
  // Wysięgnik z proporcem i łańcuchem
  cyl(40, 21, 92, 2, 2, P.iron, -10); cyl(40, 90, 95, 3.4, 3.4, P.flange, -10); cyl(40, 55, 58, 3.2, 3.2, P.flange, -10);
  beam([28, 95, -10], [57, 88, -10], 1.7, P.iron); add(new THREE.SphereGeometry(2.6, 10, 8), P.brass, 57, 88, -10);
  const sh = new THREE.Shape([[44, 89], [55, 86.5], [55, 60], [53, 55], [51.5, 60], [49.5, 49], [47.5, 57], [46, 53], [44, 62]].map(([x, y]) => new THREE.Vector2(x, y)));
  add(new THREE.ExtrudeGeometry(sh, { depth: 1, bevelEnabled: false }), P.cloth, 0, 0, -8);
  box(49, 67, 50.4, 80, -7, -6, P.sigil); box(46.6, 74.4, 52.8, 75.8, -7, -6, P.sigil);
  for (let i = 0; i < 6; i++) { const m = add(new THREE.TorusGeometry(1.5, .6, 6, 12), P.chain, 36.5, 88 - i * 3.1, -4); m.scale.y = 1.35; if (i % 2) m.rotation.y = 1.2; }
  // Sól: strumień i kopczyk
  const top = 50, ph = work ? 15 : 11, pr = work ? 15.5 : 14;
  const prof = []; for (let i = 0; i <= 14; i++) { const t = i / 14; prof.push(new THREE.Vector2(pr * t + .01, ph * Math.pow(1 - t, 1.25))); }
  const pg = new THREE.LatheGeometry(prof, 48), pa = pg.attributes.position;
  for (let i = 0; i < pa.count; i++) { const a = Math.atan2(pa.getZ(i), pa.getX(i)); const k = 1 + .06 * Math.sin(a * 5 + pa.getY(i)); pa.setX(i, pa.getX(i) * k); pa.setZ(i, pa.getZ(i) * k); }
  pg.computeVertexNormals(); add(pg, P.salt, px, 21, pz);
  const w = work ? 5 : 2;
  const st = []; for (let i = 0; i <= 12; i++) { const t = i / 12; st.push(new THREE.Vector2(w * (1 - .28 * Math.sin(t * Math.PI)) + (work ? .5 : .4) * Math.sin(i * 2.2) + t * .9, top - t * (top - 21 - ph + 3))); }
  add(new THREE.LatheGeometry(st, 24), P.stream, px, 0, pz);
  const bits = work ? 30 : 7;
  for (let i = 0; i < bits; i++) {
    const a = rnd() * 6.283, q = rnd(), d = (work ? 5 + q * 13 : 3 + q * 4), y = work ? Math.min(46, 24 + ph * (1 - q) + rnd() * 17 * (1 - q * .5)) : 34 + rnd() * 14;
    add(new THREE.BoxGeometry(1.3, 1.3, 1.3), P.salt, px + Math.cos(a) * d * (work ? 1 : .6), y, pz + 4 + Math.sin(a) * 4);
  }
  for (let i = 0; i < 12; i++) add(new THREE.BoxGeometry(1.6, 1.2, 1.6), P.salt, px + (rnd() - .5) * 38, 21.4, 8 + rnd() * 7);
}

const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 500);
const C = new THREE.Vector3(1, 55.5, 0);
cam.position.set(C.x, C.y + 200 * Math.sin(TILT), 200 * Math.cos(TILT)); cam.lookAt(C);
const flat = (fs, u = {}) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: u,
  vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; vec4 p = modelViewMatrix * vec4(position,1.); z = p.z; gl_Position = projectionMatrix * p; }',
  fragmentShader: `varying vec3 n; varying float z; uniform float id; void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k; ${fs} }` });

window.api = { frames: 2, render(f) {
  build(f === 1);
  const sc = new THREE.Scene(); sc.add(G);
  const key = new THREE.DirectionalLight(0xffffff, 2.5); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0);
  key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -.002; key.shadow.normalBias = .5;
  Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 10, far: 400 });
  sc.add(key, key.target, new THREE.HemisphereLight(0xffffff, 0x222222, .75));
  const out = {}, all = G.children;
  const pass = (name, mk) => { for (const m of all) { m.material = mk(m.userData.id); m.castShadow = m.receiveShadow = true; } r.render(sc, cam); out[name] = r.domElement.toDataURL('image/png'); };
  pass('id', (id) => flat('gl_FragColor = vec4(id, clamp((z + 260.) / 120., 0., 1.), 0., 1.);', { id: { value: id / 255 } }));
  pass('nrm', () => flat('gl_FragColor = vec4(k * .5 + .5, 1.);'));
  const w = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  pass('lit', () => w);
  return out;
} };
