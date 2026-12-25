// mob_imp – mały chochlik. 1 jednostka = 1 komórka sprite'a (2 px w grze); ziemia y = 0, lokalnie przód = +z,
// cały stwór obrócony o YAW w stronę marszu hordy (w prawo). Przebiegi: id (R materiał, G część, B głębokość), lit.
import * as THREE from 'three';
export const N = 80, S = 8;
const M = { skin: 1, inner: 2, horn: 3, eye: 4, pupil: 5, mouth: 6, teeth: 7, brass: 8, iron: 9, belly: 10 };
const TAU = Math.PI * 2, YAW = .6, V = (...a) => new THREE.Vector3(...a);
let parts, oid;
function put(p, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, id) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: id ?? ++oid };
  p.add(o); parts.push(o); return o;
}
const ball = (r, sx = 1, sy = 1, sz = 1) => { const g = new THREE.SphereGeometry(r, 28, 20); g.scale(sx, sy, sz); return g; };
function bone(p, m, a, b, r0, r1, id) {
  const v = b.clone().sub(a), o = put(p, new THREE.CylinderGeometry(r1, r0, v.length(), 14), m, 0, 0, 0, 0, 0, 0, id);
  o.position.copy(a).addScaledVector(v, .5); o.quaternion.setFromUnitVectors(V(0, 1, 0), v.normalize());
  put(p, ball(r1), m, b.x, b.y, b.z, 0, 0, 0, o.userData.o); return o.userData.o;
}
/** Dwukostkowa kończyna: staw środkowy zgięty w stronę `pole`. */
function limb(p, a, c, l0, l1, pole, r) {
  const d = c.clone().sub(a), L = Math.min(d.length(), l0 + l1 - .05); d.normalize();
  const k = (l0 * l0 - l1 * l1 + L * L) / (2 * L), h = Math.sqrt(Math.max(0, l0 * l0 - k * k));
  const q = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  const mid = a.clone().addScaledVector(d, k).addScaledVector(q, h), id = bone(p, 'skin', a, mid, r[0], r[1]);
  bone(p, 'skin', mid, c, r[1], r[2], id);
}
/** Wielkie nietoperze ucho: wklęsły liść wzdłuż +x; `flap` unosi, `bend` zagina czubek. */
function ear(p, s, flap, bend) {
  const g = new THREE.Group(); g.position.set(s * 7.4, 2.2, -1.5); g.rotation.set(0, s * .28, s * (.62 + flap)); p.add(g);
  const leaf = (len, w, dz) => {
    const n = 20, m = 8, pos = [], idx = [];
    for (let i = 0; i <= n; i++) for (let j = 0; j <= m; j++) {
      const t = i / n, u = j / m * 2 - 1, wd = w * Math.pow(Math.sin(Math.PI * Math.pow(t, .55)), .8) * (1 - .15 * t) + 1.3 * (1 - t);
      const up = u > 0 ? 1.12 : -.8;
      pos.push(s * len * t, Math.abs(u) * up * wd + bend * t * t * 7, dz + Math.abs(u * u) * 2.2 - t * t * 2.5);
    }
    for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const a = i * (m + 1) + j, b = a + m + 1; idx.push(a, b, a + 1, b, b + 1, a + 1); }
    const q = new THREE.BufferGeometry(); q.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); q.setIndex(idx); q.computeVertexNormals(); return q;
  };
  put(g, leaf(18.5, 6.2, 0), 'skin');
  const q = put(g, leaf(13.5, 3.9, .7), 'inner'); q.position.x = s * 1.2;
}
const lerp = (a, b, t) => a + (b - a) * t;

/** Poza: wszystkie ruchy stwora w jednym miejscu. */
function pose(strip, i) {
  const P = { y: 0, lean: .2, back: 0, head: 0, nod: 0, ears: [0, 0], bend: [0, 0], feet: [[-4.6, 0, 1], [4.6, 0, 1.6]], toe: [0, 0],
    hands: [[-9.5, 11.5, 6], [9.5, 12.5, 7]], tail: 0, tailUp: 0, jaw: 0, eyes: 1, squash: 1 };
  if (strip === 'idle') {
    P.y = [0, 0, -1, -1, -1, 0][i];
    P.tail = Math.sin(i / 6 * TAU) * .8;
    P.ears = [[0, .04, .02, -.04, .3, .1][i], [0, 0, -.05, -.05, -.02, 0][i]];
    P.bend = [[0, 0, 0, 0, .6, -.3][i], 0];
    P.hands.forEach((h) => { h[1] += P.y; h[2] += [0, 0, .5, 1, .5, 0][i]; });
  } else if (strip === 'walk') {
    const t = i / 8;
    P.y = [-1, 0, 2, 1][i % 4]; P.lean = .5; P.nod = -.2;
    for (const k of [0, 1]) {
      const u = (t + k * .5) % 1, st = u < .5;                       // stopa: 4 klatki podparcia (stały krok), 4 klatki przenoszenia
      const w = (u - .5) * 2, z = st ? 9 - u * 36 : -9 + 18 * (w * w * (3 - 2 * w));
      P.feet[k] = [k ? 3.6 : -3.6, st ? 0 : Math.sin(w * Math.PI) * 7, z - 1];
      P.toe[k] = st ? 0 : Math.cos(w * Math.PI) * .7;
    }
    const s = Math.cos(t * TAU);
    P.hands = [[-10, 17 - s * 2 + P.y, 5 - s * 9], [10, 17 + s * 2 + P.y, 5 + s * 9]];
    P.ears = [0, 1].map(() => -.12 + .3 * Math.sin(t * 2 * TAU + 2.4)); P.bend = [0, 1].map(() => .9 * Math.sin(t * 2 * TAU + 1.2));
    P.tail = Math.sin(t * TAU) * 1.2; P.tailUp = 4; P.jaw = .6;
  } else {
    const h = strip === 'die' ? [0, 1, 1, 1, 1, 1, 1, 1][i] : i;    // śmierć: cios, potem poza trzyma się, a ciało rozwiewa pack.py
    const a = [.75, 1, .55, .2][h] * (strip === 'die' ? 1.25 : 1);
    P.lean = .2 - .75 * a; P.back = -4 * a; P.y = [-2, -1, -1, 0][h] + (strip === 'die' ? Math.min(i, 5) : 0) * 1.2; P.nod = .35 * a;
    P.ears = [.75 * a, .75 * a]; P.bend = [-1.2 * a, -1.2 * a]; P.eyes = h < 2 ? 0 : 1; P.jaw = 1.6 * a;
    P.hands = [[-10 - 3 * a, 12 + 15 * a, 6 + 3 * a], [10 + 3 * a, 12.5 + 13 * a, 7 + 3 * a]];
    P.feet = [[-4.6, 0, 1], [4.6, 3.5 * a, 1.6 + 3 * a]]; P.toe = [0, -.6 * a];
    if (strip === 'die') P.feet.forEach((f, k) => { f[1] += Math.max(0, i - 1) * 1.1; });
    P.tail = 1.4 * a; P.tailUp = 3 * a;
  }
  return P;
}

function build(P) {
  parts = []; oid = 0;
  const R = new THREE.Group(); R.rotation.y = YAW;
  const hip = V(0, 12.5 + P.y, -1 + P.back * .6), sp = V(0, Math.cos(P.lean), Math.sin(P.lean));
  // nogi
  for (const k of [0, 1]) {
    const s = k ? 1 : -1, f = P.feet[k], an = V(f[0], f[1] + 2.4, f[2] - 1);
    an.y += Math.max(0, P.toe[k]) * 5;                                 // palce w dół: pięta w górę, czubek zostaje na ziemi
    limb(R, hip.clone().add(V(s * 3.4, 0, 0)), an, 7, 7, V(s * .35, 0, 1), [3, 2.1, 1.6]);
    const F = new THREE.Group(); F.position.copy(an); F.rotation.x = P.toe[k]; R.add(F);
    const o = put(F, ball(2.5, .95, .62, 1.6), 'skin', 0, -.8, 1.8).userData.o;
    put(F, ball(1.5), 'skin', 0, 0, -.4, 0, 0, 0, o);
    for (const x of [-1.5, .1, 1.7]) put(F, new THREE.ConeGeometry(.75, 2.6, 8), 'horn', x, -1.3, 6, Math.PI / 2, 0, 0, 200 + k);
  }
  // ogon z grotem
  const tb = hip.clone().add(V(0, -.5, -3)), pts = [tb, tb.clone().add(V(-1 - P.tail, -2 + P.tailUp * .5, -7)), tb.clone().add(V(-2 - P.tail * 3, 3 + P.tailUp, -13)),
    tb.clone().add(V(-2 - P.tail * 5, 10 + P.tailUp, -14.5))];
  const c = new THREE.CatmullRomCurve3(pts), tid = put(R, new THREE.TubeGeometry(c, 40, 1.15, 10), 'skin').userData.o;
  const tip = put(R, new THREE.ConeGeometry(3, 5.6, 4), 'skin', 0, 0, 0, 0, 0, 0, tid + 100);
  tip.position.copy(pts[3]).add(V(0, 1.6, 0)); tip.scale.z = .5; tip.rotation.y = -.4;
  // tułów
  const T = new THREE.Group(); T.position.copy(hip); T.rotation.x = P.lean; R.add(T);
  const tor = put(T, ball(1, 5.6, 6.6, 5.2), 'skin', 0, 4.2, 0).userData.o;
  put(T, ball(1, 4.6, 4.2, 4), 'skin', 0, 9, .2, 0, 0, 0, tor);
  put(T, ball(1, 4.1, 5, 2), 'belly', 0, 3.8, 3.9);
  const at = (x, y, z) => V(x, y, z).applyAxisAngle(V(1, 0, 0), P.lean).add(hip);
  // ręce z pazurami
  for (const k of [0, 1]) {
    const s = k ? 1 : -1, hd = V(...P.hands[k]); hd.z += P.back;
    const sh = at(s * 4.6, 10, .3), dir = hd.clone().sub(sh); if (dir.length() > 13.6) hd.copy(sh).addScaledVector(dir.normalize(), 13.6);
    limb(R, sh, hd, 7, 7, V(s * .7, -.3, -1), [2.1, 1.6, 1.35]);
    put(R, ball(2.3, 1, .9, 1), 'skin', hd.x, hd.y, hd.z);
    const up = P.hands[k][1] > 20 ? 1 : -1;
    for (const x of [-1.5, 0, 1.5]) put(R, new THREE.ConeGeometry(.8, 3.4, 8), 'horn', hd.x + x, hd.y + up * 2.6, hd.z + 1.2, up > 0 ? .3 : Math.PI - .5, 0, 0, 210 + k);
  }
  // obroża zbiega: żelazo i mosiężny numerek firmy
  put(T, new THREE.TorusGeometry(4.1, 1, 8, 28), 'iron', 0, 11.8, .6, Math.PI / 2, 0, 0);
  put(T, new THREE.BoxGeometry(3.4, 3.8, 1), 'brass', 0, 8.6, 5.2);
  // głowa
  const hp = at(0, 18.6, 1.5), H = new THREE.Group(); H.position.copy(hp); H.rotation.set(P.nod, 0, P.head); R.add(H);
  const hd = put(H, ball(1, 9.2, 8, 8.4), 'skin').userData.o;
  put(H, ball(1, 5.4, 3.6, 4.4), 'skin', 0, -4.4, 4.2, 0, 0, 0, hd);
  put(H, ball(1, 1.9, 1.5, 2.6), 'skin', 0, -.9, 8.6, 0, 0, 0, hd + 60);          // nos
  for (const s of [-1, 1]) {
    ear(H, s, P.ears[s < 0 ? 0 : 1], P.bend[s < 0 ? 0 : 1]);
    const hr = put(H, new THREE.ConeGeometry(1.9, 7.4, 12), 'horn', s * 4.3, 8.8, 2.2, .1, 0, -s * .32);
    if (P.eyes) {
      put(H, ball(1, 2.7, 2.3, 1.4), 'eye', s * 4, 1.7, 7.1, 0, s * .45, 0);
      put(H, ball(1, 1.05, 1.35, .9), 'pupil', s * 3.7 + .5, 1.3, 8.6);
      put(H, new THREE.BoxGeometry(6.4, 1.9, 2.6), 'skin', s * 4.1, 4.1, 7, 0, s * .4, s * .38);      // zła brew
    } else for (const q of [-1, 1]) put(H, new THREE.BoxGeometry(4.8, 1.2, 1.4), 'pupil', s * 4, 1.6, 8.1, 0, s * .45, q * .5, 220);
  }
  put(H, ball(1, 5, 1.5 + P.jaw * .9, 2.4), 'mouth', 0, -4.7 - P.jaw * .4, 7);
  for (let i = 0; i < 4; i++) { const x = (i - 1.5) * 2.4; put(H, new THREE.ConeGeometry(1.05, 2.3, 6), 'teeth', x, -4, 9.2 - Math.abs(x) * .28, Math.PI, 0, 0, 230 + i); }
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
    r.setSize(N * S, N * S); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  }
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 300), pit = .04;
  cam.position.set(0, Math.sin(pit) * 100, Math.cos(pit) * 100); cam.lookAt(0, 0, 0);
  cam.setViewOffset(N * S, N * S, 0, -(N / 2 - 3) * S, N * S, N * S);          // ziemia 3 komórki nad dołem klatki
  cam.updateProjectionMatrix();
  const sc = new THREE.Scene(), out = {}; sc.add(build(pose(strip, i)));
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const p of parts) p.material = flat(p.userData); snap('id');
  const mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  for (const p of parts) { p.material = mat; p.castShadow = p.receiveShadow = true; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.5); sun.position.set(-60, 95, 75);
  Object.assign(sun.shadow.camera, { left: -45, right: 45, top: 50, bottom: -45, near: 1, far: 260 });
  sun.shadow.mapSize.set(1024, 1024); sun.shadow.bias = -.002; sun.shadow.normalBias = .4; sun.castShadow = true;
  sc.add(sun, new THREE.HemisphereLight(0xffffff, 0x333333, .85)); snap('lit');
  sc.traverse((o) => o.geometry?.dispose());
  return out;
}
