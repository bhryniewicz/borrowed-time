// mob_brute – rogaty osiłek hordy. 1 jednostka = 1 komórka sprite'a (2 px w grze); przód +x (w prawo), ziemia y = 0, bliższy bok +z.
// Przebiegi: id (R = materiał, G = część, B = głębokość), lit (światło białe z cieniem). Kolory i dym nadaje pack.py.
import * as THREE from 'three';

export const N = 80, S = 8;
const M = { skin: 1, horn: 2, band: 3, cloth: 4, eye: 5, gold: 6, hide: 7, dark: 8, claw: 9 };
const COUNT = { idle: 6, walk: 8, hit: 4, die: 8 }, TAU = Math.PI * 2;
const V = (...a) => new THREE.Vector3(...a);
let parts;

function put(p, geo, m, o, pos = [0, 0, 0], rot = [0, 0, 0]) {
  const q = new THREE.Mesh(geo, null);
  q.position.set(...pos); q.rotation.set(...rot); q.userData = { m: M[m], o };
  p.add(q); parts.push(q); return q;
}
const ball = (p, m, o, pos, r, rot) => { const g = new THREE.SphereGeometry(1, 28, 20); g.scale(...(Array.isArray(r) ? r : [r, r, r])); return put(p, g, m, o, pos, rot); };
/** Bryła obrotowa między punktami A i B; `rs` = promienie w równych odstępach (mięsień, obręcz, mankiet). */
function limb(p, m, o, A, B, rs, cap = false) {
  const v = B.clone().sub(A), L = v.length(), c = new THREE.SplineCurve(rs.map((r, i) => new THREE.Vector2(r, i / (rs.length - 1) * L)));
  const pts = rs.length > 2 ? c.getPoints(16) : rs.map((r, i) => new THREE.Vector2(r, i * L));
  if (cap) { pts.unshift(new THREE.Vector2(0, 0)); pts.push(new THREE.Vector2(0, L)); }
  const q = put(p, new THREE.LatheGeometry(pts, 24), m, o, A.toArray());
  q.quaternion.setFromUnitVectors(V(0, 1, 0), v.normalize()); return q;
}
/** Staw pośredni (łokieć, kolano) wygięty w stronę `pole`. */
function joint(A, B, l1, l2, pole) {
  const v = B.clone().sub(A), d = Math.min(v.length(), l1 + l2 - .05); v.normalize();
  const a = (l1 * l1 - l2 * l2 + d * d) / (2 * d), h = Math.sqrt(Math.max(l1 * l1 - a * a, 0));
  const n = pole.clone().addScaledVector(v, -pole.dot(v)).normalize();
  return A.clone().addScaledVector(v, a).addScaledVector(n, h);
}
/** Róg po krzywej z dwiema żelaznymi obręczami. */
function horn(p, s, o) {
  const c = new THREE.CatmullRomCurve3([V(-1, 3, s * 5), V(-2.5, 5.5, s * 12), V(-.5, 11, s * 18), V(4, 17.5, s * 18.5), V(8, 22, s * 15.5)]);
  const g = new THREE.TubeGeometry(c, 36, 1, 12), a = g.attributes.position, R = (t) => 4 * (1 - t) ** .75 + .35;
  for (let i = 0; i <= 36; i++) {
    const m = c.getPointAt(i / 36);
    for (let j = 0; j <= 12; j++) { const k = i * 13 + j, q = V().fromBufferAttribute(a, k).sub(m).multiplyScalar(R(i / 36)).add(m); a.setXYZ(k, q.x, q.y, q.z); }
  }
  g.computeVertexNormals(); put(p, g, 'horn', o);
  for (const [t, w] of [[.2, .062], [.52, .05]]) {
    const r = R(t) + 1.1, A = c.getPointAt(t - w), B = c.getPointAt(t + w);
    limb(p, 'band', o + 1 + (t > .3 ? 1 : 0), A, B, [r, r], true);
  }
}

const mix = (a, b, t) => a + (b - a) * t;
/** Poza klatki. Stopy/pięści: [x, y] względem spoczynku; `n` = bliższa strona (+z), `f` = dalsza. */
function pose(strip, i) {
  const t = i / COUNT[strip], P = { x: 0, y: 0, lean: 0, roll: 0, br: 0, hx: 0, hy: 0, nod: 0, footN: [0, 0], footF: [0, 0], handN: [0, 0], handF: [0, 0], cloth: 0, jaw: 0 };
  if (strip === 'idle') {
    const b = (1 - Math.cos(t * TAU)) / 2;                        // 0 w klatce 0, pełny wdech w 3
    Object.assign(P, { br: b, y: -b * .3, hy: b * 1.5, hx: b * .4, nod: b * .06, handN: [-b * .6, b * 1.3], handF: [b * .6, b * 1.3], cloth: Math.sin(t * TAU) * .1, jaw: b * .12 });
  }
  if (strip === 'walk') {
    const step = (u) => {                                         // u 0–.6: stopa na ziemi, cofa się równo; .6–1: przeniesienie
      u = ((u % 1) + 1) % 1;
      if (u < .6) return [mix(8, -8, u / .6), 0];
      const w = (u - .6) / .4; return [mix(-8, 8, w * w * (3 - 2 * w)), Math.sin(w * Math.PI) * 5.5];
    };
    const c = Math.cos(t * TAU), d = Math.cos(t * TAU * 2 - .9);
    Object.assign(P, { footN: step(t), footF: step(t + .5), handN: [-7 * c, 1.5 + 2 * Math.abs(c)], handF: [7 * c, 1.5 + 2 * Math.abs(c)],
      y: -1.2 - d * 1.2, x: Math.sin(t * TAU * 2) * .5, roll: -c * .1, lean: .07 + d * .035, hy: -d * 1.1, nod: -.05 - d * .07, cloth: -Math.sin(t * TAU * 2) * .22 });
  }
  if (strip === 'hit') {
    const k = [.7, 1, .5, .15][i];
    Object.assign(P, { x: -3 * k, y: -3.5 * k, lean: -.3 * k, hx: -2 * k, hy: 0, nod: .42 * k, footN: [-1.5 * k, 0], footF: [0, k > .9 ? 1.5 : 0],
      handN: [-1 * k, 9 * k], handF: [6 * k, 13 * k], cloth: .4 * k, jaw: .5 * k });
  }
  if (strip === 'die') {
    const k = [.5, .8, .55, .85, 1, 1, 1, 1][i], f = [0, .15, .6, .9, 1, 1, 1, 1][i];   // k – odrzut/zgięcie, f – upadek na kolana
    const back = i < 2 ? k : 0;
    Object.assign(P, { x: -3 * back - 1 * f, y: -9.5 * f - 3 * back, lean: -.3 * back + .42 * f, hx: f * 1.5 - 2 * back, hy: -3 * f, nod: .4 * back - .5 * f,
      footN: [-5 * f, 0], footF: [-4 * f, 0], handN: [-1 * back + 2 * f, 9 * back], handF: [5 * back - 3 * f, 13 * back], jaw: .45, cloth: .3 * back });
  }
  return P;
}

let head;
function build(P) {
  parts = [];
  const G = new THREE.Group();
  // tułów: miednica w korzeniu, reszta obrócona razem z garbem
  const hip = V(-7 + P.x, 22 + P.y, 0), T = new THREE.Group(); T.position.copy(hip); T.rotation.set(P.roll, P.roll * 1.6, -P.lean); G.add(T);
  const b = 1 + P.br * .045;
  ball(T, 'skin', 10, [0, 1, 0], [9, 8, 10]);
  ball(T, 'skin', 10, [3.5, 9, 0], [10.5 * b, 10, 12]);           // brzuch
  ball(T, 'skin', 11, [6, 20 + P.br, 0], [12.5 * b, 11.5 * b, 17]);     // klatka
  ball(T, 'skin', 11, [12, 17 + P.br, 6.5], [7, 6.2, 7.4], [0, -.4, .2]);  // pierś
  ball(T, 'skin', 11, [12, 17 + P.br, -6.5], [7, 6.2, 7.4], [0, .4, .2]);
  ball(T, 'hide', 12, [-1.5, 26 + P.br * 1.4, 0], [11.5, 9, 13.5], [0, 0, .35]);  // garb z sierścią
  for (let j = 0; j < 5; j++) {                                   // kostne kolce garbu
    const a = 2.75 - j * .36, x = -1.5 + Math.cos(a) * 11.5, y = 26 + P.br * 1.4 + Math.sin(a) * 9;
    const c = put(T, new THREE.ConeGeometry(1.9, 5.6, 7), 'claw', 13 + j, [x, y + 1, 1.5]); c.rotation.z = a - Math.PI / 2;
  }
  // pas z klamrą i fartuch
  const belt = put(T, new THREE.CylinderGeometry(10.6, 10, 3.6, 28, 1), 'band', 20, [.8, 2.6, 0], [0, 0, -.1]); belt.scale.z = 1.06;
  ball(T, 'gold', 21, [9.6, 2.4, 5.2], [2, 2.5, 2.5]);
  const F = new THREE.Group(); F.position.set(8, 1.5, 4.5); F.rotation.set(0, -.5, P.cloth); T.add(F);
  const sh = new THREE.Shape([[-5, 0], [5, 0], [5.4, -11], [3, -9.5], [1, -13.5], [-1.6, -10.5], [-4, -13], [-5.2, -9]].map((q) => new THREE.Vector2(...q)));
  put(F, new THREE.ExtrudeGeometry(sh, { depth: 1, bevelEnabled: false }), 'cloth', 22, [0, 0, 0], [0, Math.PI / 2 - .35, 0]);
  T.updateMatrixWorld(true);
  const W = (x, y, z) => T.localToWorld(V(x, y, z));
  // nogi, ręce
  for (const [s, ft, hd, o] of [[-1, P.footF, P.handF, 60], [1, P.footN, P.handN, 30]]) {
    const h = W(0, -1, s * 7), foot = V(-5 + (s < 0 ? 9 : -2) + ft[0], 4.6 + ft[1], s * 10.5);
    const kn = joint(h, foot, 11, 11.5, V(1, .1, s * .35));
    limb(G, 'skin', o, h, kn, [6.4, 7.2, 4.6]); ball(G, 'skin', o + 1, kn.toArray(), 4.7);
    limb(G, 'skin', o + 1, kn, foot, [4.6, 5.2, 3.5]);
    ball(G, 'skin', o + 2, [foot.x + 2.6, foot.y - 1.9, foot.z], [6.4, 2.9, 4.6]);
    for (const q of [-2.4, 0, 2.4]) ball(G, 'claw', o + 3, [foot.x + 8, foot.y - 3.3, foot.z + q], [2.2, 1.3, 1.1]);
    const sd = W(5.5, 23 + P.br * 1.2, s * 18.5), ha = V(sd.x + (s < 0 ? 12 : -2) + hd[0], Math.max(6.2, 10.5 + hd[1]), s * 24);
    if (P.y < -5) ha.x += 3;
    const el = joint(sd, ha, 14.5, 14.5, V(-.75, .1, s * .8));
    ball(G, 'skin', o + 5, sd.toArray(), [8.2, 8, 7.6]);
    limb(G, 'skin', o + 5, sd, el, [6.6, 6.7, 4.7]);
    limb(G, 'skin', o + 6, el, ha, [4.8, 7.2, 4.8]);
    const u = ha.clone().sub(el).normalize();
    limb(G, 'band', o + 7, ha.clone().addScaledVector(u, -9), ha.clone().addScaledVector(u, -2.6), [7.3, 7.9, 7.4, 6.4], true);   // kajdan
    ball(G, 'skin', o + 8, ha.clone().addScaledVector(u, 1).toArray(), [5.6, 5.4, 5.2]);
    for (const q of [-3, 0, 3]) ball(G, 'skin', o + 9, [ha.x + 3.6, ha.y - 1.9, ha.z + q], [2.7, 2.9, 1.75]);
    if (s > 0) for (let j = 0; j < 4; j++) put(G, new THREE.TorusGeometry(1.55, .7, 6, 12), 'band', 90 + j, [ha.x - 5.2 - j * .35 - P.cloth * j * 2, ha.y + 1 - j * 2.3, ha.z + 4], [0, j % 2 ? 1.3 : .2, 0]);
  }
  // łeb nisko przed garbem, lekko zwrócony do widza
  head = new THREE.Group(); head.position.copy(W(18.5 + P.hx, 26.5 + P.hy, 1.5)); head.rotation.set(0, -.42, P.nod - .12); G.add(head);
  ball(head, 'skin', 100, [0, 0, 0], [7.6, 6.8, 7]);
  ball(head, 'hide', 101, [-1.5, 3.4, 0], [6.6, 4.6, 6.8]);
  ball(head, 'skin', 102, [7, -2.6, 0], [6.2, 4.2, 4.9], [0, 0, -.25]);  // pysk
  ball(head, 'skin', 103, [5.4, 2.6, 0], [3, 1.7, 5.8], [0, 0, -.3]);    // łuk brwiowy
  const jaw = new THREE.Group(); jaw.position.set(1, -4, 0); jaw.rotation.z = -.12 - P.jaw; head.add(jaw);
  ball(jaw, 'skin', 104, [5, -1.8, 0], [6, 2.5, 4.4]); ball(jaw, 'dark', 105, [6, .2, 0], [5, 1.6, 3.8]);
  for (const s of [-1, 1]) {
    const k = put(jaw, new THREE.ConeGeometry(1.25, 5, 8), 'claw', 106 + s, [8.2, 2, s * 3.9], [s * .2, 0, -.2]); k.scale.z = 1;
    ball(head, 'dark', 116 + s, [5.7, .8, s * 3.7], [2, 2, 2.6]);
    ball(head, 'eye', 110 + s, [7, .9, s * 3.9], [1.3, 1, 1.5]);
    ball(head, 'dark', 119, [12.2, -2.2, s * 2.3], [1.2, .9, .9]);
    ball(head, 'skin', 113 + s, [-2.5, .3, s * 8.6], [1.8, 1.8, 4], [s * .35, 0, 0]);
    horn(head, s, s > 0 ? 120 : 125);
  }
  put(head, new THREE.TorusGeometry(2.1, .7, 8, 18), 'gold', 130, [12.8, -4.8, 0], [0, 1.2, 0]);
  return G;
}

const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
const flat = (o) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { a: { value: new THREE.Vector2(o.m, o.o) } },
  vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: 'uniform vec2 a;varying float z;void main(){gl_FragColor=vec4(a.x/255.,a.y/255.,(z+210.)/120.,1.);}' });
const mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
mat.onBeforeCompile = (s) => {
  s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position;');
  s.fragmentShader = `varying vec3 vq;${NOISE}\n` + s.fragmentShader.replace('#include <color_fragment>', '#include <color_fragment>\ndiffuseColor.rgb*=.8+.4*vn(vq*.45+3.);');
};
let r;
export function render(strip, i) {
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.setSize(N * S, N * S); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  }
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 300), yaw = .55, pit = .13, at = V(1, 37.5, 0);
  cam.position.set(Math.sin(yaw) * Math.cos(pit), Math.sin(pit), Math.cos(yaw) * Math.cos(pit)).multiplyScalar(150).add(at);
  cam.lookAt(at); cam.zoom = 1; cam.updateProjectionMatrix();
  const G = build(pose(strip, i)), out = {}, sc = new THREE.Scene(); sc.add(G);
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const p of parts) p.material = flat(p.userData);
  snap('id');
  for (const p of parts) { p.material.dispose(); p.material = mat; p.castShadow = p.receiveShadow = true; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.6); sun.position.set(-40, 130, 110); sun.target.position.set(0, 30, 0);
  Object.assign(sun.shadow.camera, { left: -60, right: 60, top: 60, bottom: -60, near: 1, far: 300 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .6; sun.castShadow = true;
  sc.add(sun, sun.target, new THREE.HemisphereLight(0xffffff, 0x555555, 1.15)); snap('lit');
  const n = head.localToWorld(V(13, -3, 2)).project(cam);
  out.meta = { nose: [(n.x + 1) * N / 2, (1 - n.y) * N / 2] };
  sc.traverse((o) => o.geometry?.dispose());
  return out;
}
