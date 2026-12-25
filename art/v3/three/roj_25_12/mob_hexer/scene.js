// Demon-urzędnik (mob_hexer). 1 jednostka = 1 komórka (80×80 komórek, w grze ×2). y w górę, posadzka y = 0.
// Postać modelowana przodem do +z i obrócona o YAW w prawo (kierunek marszu hordy: od schodów po lewej w prawo).
// Przebiegi: id (R = część, G = materiał, B = głębokość), lit (światło z lewej-góry z cieniami).
import * as THREE from 'three';

const N = 80, S = 8, YAW = .92, PITCH = .12;
const M = { skin: 1, bone: 2, horn: 3, toga: 4, trim: 5, parch: 6, glyph: 7, gold: 8, dark: 9, eye: 10, hoof: 11, seal: 12, lining: 13, cap: 14 };
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S);
r.outputColorSpace = THREE.LinearSRGBColorSpace;
r.shadowMap.enabled = true;
r.shadowMap.type = THREE.PCFShadowMap;
const cam = new THREE.OrthographicCamera(-40, 40, 40, -40, 1, 400);
const AIM = V(0, 37, 0);
cam.position.set(0, Math.sin(PITCH), Math.cos(PITCH)).multiplyScalar(200).add(AIM);
cam.lookAt(AIM); cam.updateMatrixWorld();

let part = 0, root;
const next = () => (part += 1);
function mesh(g, mat, p = next(), parent = root) {
  const m = new THREE.Mesh(g, null);
  m.userData = { part: p, mat }; m.castShadow = m.receiveShadow = true;
  parent.add(m); return m;
}
const UP = V(0, 1, 0);
function bone(a, b, r0, r1, mat, p, parent) {            // stożkowa kość z kulami na końcach
  p = p || next(); const d = b.clone().sub(a);
  const m = mesh(new THREE.CylinderGeometry(r1, r0, d.length(), 12), mat, p, parent);
  m.position.copy(a).addScaledVector(d, .5); m.quaternion.setFromUnitVectors(UP, d.normalize());
  ball(a, r0, mat, p, parent); ball(b, r1, mat, p, parent); return p;
}
function ball(c, rad, mat, p, parent, sc) {
  const m = mesh(new THREE.SphereGeometry(rad, 14, 10), mat, p, parent); m.position.copy(c);
  if (sc) m.scale.set(...sc); return m;
}
function tube(pts, r0, r1, mat, p, parent) {             // rura zwężana (rogi, pióro)
  p = p || next(); const c = new THREE.CatmullRomCurve3(pts), n = 14; let a = c.getPoint(0);
  for (let i = 1; i <= n; i++) {
    const b = c.getPoint(i / n), q = r0 + (r1 - r0) * i / n;
    bone(a, b, q + (r0 - r1) / n, q, mat, p, parent); a = b;
  }
}
function ik(a, b, l0, l1, pole) {                        // staw łokcia/kolana w stronę `pole`
  const d = b.clone().sub(a), L = Math.min(d.length(), l0 + l1 - .05); d.normalize();
  const e = a.clone().addScaledVector(d, L), x = (l0 * l0 - l1 * l1 + L * L) / (2 * L), h = Math.sqrt(Math.max(l0 * l0 - x * x, 0));
  const n = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  return [a.clone().addScaledVector(d, x).addScaledVector(n, h), e];
}
// Płaszcz: pierścienie [y, cx, cz, rx, rz]; `hem(a)` – ile brakuje do dołu (strzępy), `ph` – faza fałd.
function robe(rings, mat, folds, hem, ph, arc = [0, Math.PI * 2]) {
  const na = 72, nv = 22, pos = [], idx = [], c = (k, t) => {
    const f = t * (rings.length - 1), i = Math.min(Math.floor(f), rings.length - 2), u = f - i, s = u * u * (3 - 2 * u);
    return rings[i][k] * (1 - s) + rings[i + 1][k] * s;
  };
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= na; i++) {
    const a = arc[0] + (arc[1] - arc[0]) * i / na, t = j / nv * (1 - hem(a));
    const w = 1 + Math.sin(a * folds + ph + t * 1.4) * .19 * t;
    pos.push(c(1, t) + Math.cos(a) * c(3, t) * w, Math.max(c(0, t), .5), c(2, t) + Math.sin(a) * c(4, t) * w);
  }
  for (let j = 0; j < nv; j++) for (let i = 0; i < na; i++) { const a = j * (na + 1) + i; idx.push(a, a + 1, a + na + 1, a + 1, a + na + 2, a + na + 1); }
  const b = new THREE.BufferGeometry();
  b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); b.computeVertexNormals();
  return mesh(b, mat);
}
const tooth = (a, n, s) => { const u = ((a * n / 6.283 + s) % 1 + 1) % 1; return Math.abs(u - .5) * 2; };

/* Poza: hip (wys. bioder), lean (pochylenie), feet [[z, y] lewa, prawa], sway (dół togi w z), head (skłon),
   scroll [x, y, z], roll (przechył zwoju), hand (ręka z piórem), ph (faza fałd), open (długość rozwiniętej karty) */
function build(q) {
  part = 0;
  const w = new THREE.Group(); root = w; w.rotation.y = YAW; w.position.x = -5;
  const hip = V(0, q.hip, 0), chest = V(0, q.hip + 19 * Math.cos(q.lean), 19 * Math.sin(q.lean));
  // nogi
  q.feet.forEach(([z, y], i) => {
    const s = i ? -1 : 1, h = hip.clone().add(V(s * 3, 0, 0)), an = V(s * 3.6, y + 3.6, z - 1);
    const [k, e] = ik(h, an, 14.5, 13.5, V(s * .25, 0, 1)), p = next();
    bone(h, k, 2.6, 2.1, M.skin, p); bone(k, e, 2.1, 1.4, M.skin, p);
    const f = mesh(new THREE.CylinderGeometry(1.6, 2.8, 3.6, 10), M.hoof); f.position.copy(e).add(V(0, -1.9, .9)); f.scale.z = 1.35;
  });
  // tułów chudy, żebra i toga
  bone(hip, chest, 4, 5, M.skin);
  const bz = q.sway, cz = chest.z, hy = q.hem ?? 5;
  robe([[chest.y + 3.5, 0, cz + .2, 5.5, 4], [chest.y - 1, 0, cz, 8.4, 6], [q.hip + 3, 0, cz * .3, 6.6, 5.6],
    [q.hip * .55 + hy * .4, 0, bz * .4 - 1, 8.4, 8.6], [hy, 0, bz - 2, 10.4, 11.5]], M.toga, 7,
  (a) => { const front = Math.max(0, Math.sin(a - .25)) ** 3; return .02 + front * .15 + tooth(a, 11, .2) * .1 + tooth(a, 5, .6) * .07; }, q.ph);
  // szarfa togi: od lewego barku przez pierś na prawe biodro (lamówka krwista)
  const sash = next(), sh = next();
  for (const [off, rad, mat, p] of [[0, 2.4, M.toga, sash], [-2.5, 1.1, M.trim, sh]]) {
    const c = new THREE.CatmullRomCurve3([V(5.5, chest.y + 3 + off * .3, cz - 4), V(6.4, chest.y + 4.4 + off * .4, cz + .5), V(3, chest.y - 2 + off, cz + 6.4),
      V(-3.4, q.hip + 8 + off, cz * .6 + 6.8), V(-7.8, q.hip + 3.4 + off, cz * .3 + 1.6), V(-6, q.hip + 3 + off, cz * .2 - 4)]);
    mesh(new THREE.TubeGeometry(c, 40, rad, 8), mat, p);
  }
  // łańcuch urzędowy z pieczęcią
  for (let i = 0; i <= 8; i++) { const a = -1.25 + i / 8 * 2.5; ball(V(Math.sin(a) * 5.4, chest.y + 3.4 - Math.cos(a) * 5, cz + 3.4 + Math.cos(a) * 3.4), .95, M.gold, i ? part : next()); }
  ball(V(0, chest.y - 3.4, cz + 8.2), 2.1, M.seal, next(), root, [1, 1, .5]);
  // kołnierz
  const col = mesh(new THREE.TorusGeometry(4.6, 1.5, 8, 24), M.trim); col.position.set(0, chest.y + 3.6, cz + .2); col.rotation.x = Math.PI / 2 - .3;
  // głowa: czaszka kozła
  const H = new THREE.Group(); H.position.copy(chest).add(V(0, 8.5, 3.8)); H.rotation.x = q.head; H.rotation.y = -.16; w.add(H);
  bone(chest.clone().add(V(0, 2, 0)), H.position.clone().add(V(0, -1, -1)), 2.6, 2.2, M.skin);
  const sk = next();
  ball(V(0, 1.6, 0), 4.7, M.bone, sk, H, [.92, .95, 1.05]);
  bone(V(0, .4, 2.6), V(0, -3.6, 9.6), 3.3, 1.9, M.bone, sk, H);
  bone(V(0, -3.4, 1.6), V(0, -6.4, 7.2), 1.7, 1.1, M.bone, next(), H);                    // żuchwa
  for (const s of [-1, 1]) {
    ball(V(s * 2.9, 1.9, 3.3), 1.75, M.dark, next(), H); ball(V(s * 3.5, 1.9, 4.2), 1.05, M.eye, next(), H);
    ball(V(s * 1.1, -2.7, 10.8), .7, M.dark, next(), H);
    tube([V(s * 3.4, 4, -.6), V(s * 7, 6.6, -1.4), V(s * 10, 11, -1.6), V(s * 9.6, 15, .2), V(s * 7.4, 17.4, 1.6)], 2, .5, M.horn, next(), H);
    const e = mesh(new THREE.ConeGeometry(1.5, 5.4, 8), M.skin, next(), H); e.position.set(s * 5.8, 1.2, -2.2); e.rotation.z = -s * 1.9;
  }
  const mon = mesh(new THREE.TorusGeometry(2.3, .55, 6, 18), M.gold, next(), H); mon.position.set(-3.5, 1.9, 4.2); mon.rotation.y = -.7;   // monokl
  // biret urzędnika
  const cap = mesh(new THREE.CylinderGeometry(3.4, 3.1, 3, 16), M.cap, next(), H); cap.position.set(0, 6.8, -.4); cap.rotation.x = -.1;
  const top = mesh(new THREE.BoxGeometry(7.4, 1.1, 7.4), M.cap, next(), H); top.position.set(0, 8.8, -.6); top.rotation.set(-.1, .5, 0);
  bone(V(-3.4, 8.8, 2.6), V(-4.2, 5.2, 3.2), .6, .9, M.gold, next(), H);                 // chwost
  // ręka z dymiącym zwojem (dalsza, wyciągnięta)
  const sc = V(...q.scroll), sL = V(6.8, chest.y + 1, cz), [eL, hL] = ik(sL, sc.clone().add(V(-.4, -.5, -1.6)), 12, 12, V(.5, -1, -.2));
  const aL = next(); bone(sL, eL, 2.2, 1.6, M.skin, aL); bone(eL, hL, 1.6, 1.3, M.skin, aL); ball(hL, 2, M.skin, next());
  const Z = new THREE.Group(); Z.position.copy(sc); Z.rotation.set(0, -.62, q.roll); w.add(Z);
  const rolls = next(), sheet = next(), gl = next(), wd = 11, op = q.open;
  for (const y of [0, -op]) {
    const c = mesh(new THREE.CylinderGeometry(1.9, 1.9, wd, 14), M.parch, rolls, Z); c.rotation.z = Math.PI / 2; c.position.y = y;
    const k = mesh(new THREE.CylinderGeometry(.8, .8, wd + 4, 8), M.gold, next(), Z); k.rotation.z = Math.PI / 2; k.position.y = y;
  }
  const sm = mesh(new THREE.BoxGeometry(wd - 1.4, op, .5), M.parch, sheet, Z); sm.position.set(0, -op / 2, .4);
  // znak klątwy na karcie
  const st = (x0, y0, x1, y1) => bone(V(x0, y0, 1.1), V(x1, y1, 1.1), .62, .62, M.glyph, gl, Z);
  if (op > 9) { const m = -op / 2; st(0, m + 3.6, 0, m - 3.6); st(-2.6, m - 1.6, 2.6, m - 1.6); st(-2.6, m + 3, 0, m + .4); st(2.6, m + 3, 0, m + .4); }
  // ręka z piórem (bliższa)
  const sR = V(-7, chest.y + .6, cz), hd = V(...q.hand), [eR, hR] = ik(sR, hd, 12, 12, V(-.7, -.6, -.8)), aR = next();
  bone(sR, eR, 2.3, 1.7, M.skin, aR); bone(eR, hR, 1.7, 1.4, M.skin, aR); ball(hR, 2.1, M.skin, next());
  robe([[chest.y + 3.4, sR.x + 1.4, cz, 3, 3.4], [chest.y - 1, sR.x - .4, cz - .2, 4, 4.2], [chest.y - 7.5, sR.x - 1.4, cz - .8, 4.8, 5]], M.toga, 4, (a) => tooth(a, 6, .1) * .3, q.ph);
  const fe = next(), qa = hR.clone().add(V(.6, -2.4, 1.6)), qb = hR.clone().add(V(-4.5, 15, -5));
  bone(qa, qb, .75, .5, M.gold, next());
  const fl = ball(qa.clone().lerp(qb, .74), 1, M.parch, fe, root, [1.7, 5.4, 2.3]); fl.quaternion.setFromUnitVectors(UP, qb.clone().sub(qa).normalize());
  w.updateMatrixWorld(true);
  return { w, top: Z.localToWorld(V(0, 1.5, 0)), eye: H.localToWorld(V(-3.5, 1.9, 4.2)) };
}

const T = Math.PI * 2;
const base = () => ({ hip: 27, lean: .3, feet: [[4.5, 0], [-4, 0]], sway: 0, head: .06, scroll: [6.5, 44, 26], roll: -.06, hand: [-17, 33, -1], ph: 0, open: 13 });
function pose(name, i) {
  const q = base();
  if (name === 'idle') {
    const b = [0, -.5, -1, -1, -.5, 0][i], c = Math.sin(i / 6 * T);
    q.hip += b; q.sway = c * 1.2; q.ph = c * .5; q.head += -.03 * b; q.scroll[1] += b * 1.2 + (i > 2 ? .5 : 0); q.hand[1] += c * 1.2; q.hand[2] += Math.sin(i / 6 * T * 2) * .8;
  } else if (name === 'walk') {
    const p = i / 8;
    q.feet = [0, .5].map((o) => { const u = (p + o) % 1; return u < .5 ? [8 - u * 32, 0] : [-8 + (u - .5) * 32, Math.sin((u - .5) * T) * 5]; });
    const b = Math.abs(Math.sin(p * T)); q.hip = 25.6 + b * 1.6; q.lean = .36;
    q.sway = -3 + Math.sin(p * T * 2) * 1.6; q.ph = Math.sin(p * T) * .9; q.head = .02 + .05 * Math.cos(p * T * 2);
    q.scroll = [6.5, 42.5 + b * 1.6, 26 + Math.cos(p * T) * 1]; q.roll = -.06 + Math.sin(p * T) * .06; q.hand = [-16.5, 32 + b, -1 - Math.cos(p * T) * 3.5];
  } else if (name === 'hit') {
    const k = [.7, 1, .55, .2][i];
    q.lean -= .58 * k; q.head -= .5 * k; q.hip -= 2.2 * k; q.sway = 3.5 * k; q.ph = k; q.feet = [[4.5 + k * 2, 0], [-4 - 3.5 * k, 0]];
    q.scroll = [6.5 + 2 * k, 44 + 7 * k, 26 - 5 * k]; q.roll = -.06 - .45 * k; q.hand = [-17 - 2 * k, 33 + 9 * k, -1 - 2 * k];
  } else {
    const k = [.15, .4, .65, .85, 1, 1, 1, 1][i];
    q.hip = 27 - 16 * k; q.lean = [-.2, -.05, .2, .4, .5, .55, .55, .55][i]; q.head = -.4 + .8 * k; q.hem = 5 - 4 * k; q.sway = 2 - 4 * k; q.ph = k * 1.2;
    q.feet = [[5 + 2 * k, 0], [-4 - 4 * k, 0]]; q.scroll = [6.5, 48 - 24 * k, 22 + 4 * k]; q.roll = -.3 - .3 * k; q.hand = [-17, 38 - 24 * k, 0]; q.open = 13 - 3 * k;
  }
  return q;
}

const idMat = (p, m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { c: { value: new THREE.Vector2(p / 255, m / 255) } },
  vertexShader: 'varying float d; void main(){ vec4 v = modelViewMatrix * vec4(position,1.); d = clamp((-v.z - 140.) / 120., 0., 1.); gl_Position = projectionMatrix * v; }',
  fragmentShader: `uniform vec2 c; varying float d; void main(){ float g = c.y; ${m === M.toga ? `if (!gl_FrontFacing) g = ${(M.lining / 255).toFixed(6)};` : ''} gl_FragColor = vec4(c.x, g, d, 1.); }` });
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
window.shoot = (name, i) => {
  const s = new THREE.Scene(), { w, top, eye } = build(pose(name, i)); s.add(w);
  const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-60, 110, 85); key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -60, right: 60, top: 60, bottom: -60, near: 1, far: 300 }); key.shadow.bias = -.002; key.shadow.normalBias = .4;
  const fill = new THREE.DirectionalLight(0xffffff, .5); fill.position.set(90, 30, 60);
  s.add(key, key.target, fill, new THREE.HemisphereLight(0xffffff, 0x222222, .6)); key.target.position.set(0, 35, 0);
  const png = {}, all = []; w.traverse((o) => o.isMesh && all.push(o));
  for (const k of ['id', 'lit']) {
    for (const o of all) o.material = k === 'id' ? idMat(o.userData.part, o.userData.mat) : lit;
    r.setClearColor(0, 0); r.render(s, cam); png[k] = r.domElement.toDataURL('image/png');
  }
  const px = (v) => { v.project(cam); return [(v.x + 1) * N / 2, (1 - v.y) * N / 2]; };
  for (const o of all) o.geometry.dispose();
  return { png, meta: { top: px(top), eye: px(eye), parts: part } };
};
window.ready = true;
