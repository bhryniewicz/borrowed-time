// Operator cewki Tesli (worker_tesla). 1 jednostka = 1 komórka (80×80 komórek, w grze ×2). y w górę, posadzka y = 0.
// Postać modelowana przodem do +z i obrócona w LEWO (horda idzie od schodów w prawo). Bliższa kamery strona = +x.
// Przebiegi: id (R = część, G = materiał, B = głębokość), lit (światło z lewej-góry z cieniami).
import * as THREE from 'three';

const N = 80, S = 8, YAW = -.95, PITCH = .12;
const M = { coat: 1, hood: 2, trim: 3, tabard: 4, dark: 6, iron: 7, steel: 8, gold: 9, wind: 10, glow: 11, ceram: 12, boot: 13, glove: 14, cable: 15, lining: 16, core: 20, shell: 21, ember: 22 };
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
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
function ball(c, rad, mat, p, parent, sc) {
  const m = mesh(new THREE.SphereGeometry(rad, 16, 12), mat, p, parent); m.position.copy(c);
  if (sc) m.scale.set(...sc); return m;
}
function rod(a, b, r0, r1, mat, p, parent) {
  const d = b.clone().sub(a), m = mesh(new THREE.CylinderGeometry(r1, r0, d.length(), 14), mat, p, parent);
  m.position.copy(a).addScaledVector(d, .5); m.quaternion.setFromUnitVectors(UP, d.normalize()); return m;
}
function limb(a, b, r0, r1, mat, p, parent) { p = p || next(); rod(a, b, r0, r1, mat, p, parent); ball(a, r0, mat, p, parent); ball(b, r1, mat, p, parent); return p; }
const hose = (pts, rad, mat, p, parent) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, rad, 8), mat, p, parent);
function ring(c, R, rad, mat, p, parent) { const m = mesh(new THREE.TorusGeometry(R, rad, 8, 28), mat, p, parent); m.position.copy(c); m.rotation.x = Math.PI / 2; return m; }
function box(x, y, z, w, h, d, mat, p, parent) { const m = mesh(new THREE.BoxGeometry(w, h, d), mat, p, parent); m.position.set(x, y, z); return m; }
function ik(a, b, l0, l1, pole) {
  const d = b.clone().sub(a), L = Math.min(d.length(), l0 + l1 - .05); d.normalize();
  const e = a.clone().addScaledVector(d, L), x = (l0 * l0 - l1 * l1 + L * L) / (2 * L), h = Math.sqrt(Math.max(l0 * l0 - x * x, 0));
  const n = pole.clone().addScaledVector(d, -pole.dot(d)).normalize();
  return [a.clone().addScaledVector(d, x).addScaledVector(n, h), e];
}
// Tkanina: pierścienie [y, cx, cz, rx, rz]; `hem(a)` – ile brakuje do dołu, `ph` – faza fałd, `arc` – wycinek.
function cloth(rings, mat, folds, hem, ph, arc = [0, Math.PI * 2], grow = 0) {
  const na = 72, nv = 20, pos = [], idx = [], c = (k, t) => {
    const f = t * (rings.length - 1), i = Math.min(Math.floor(f), rings.length - 2), u = f - i, s = u * u * (3 - 2 * u);
    return rings[i][k] * (1 - s) + rings[i + 1][k] * s;
  };
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= na; i++) {
    const a = arc[0] + (arc[1] - arc[0]) * i / na, t = j / nv * (1 - hem(a)), w = 1 + Math.sin(a * folds + ph + t * 1.4) * .13 * t;
    pos.push(c(1, t) + Math.cos(a) * (c(3, t) * w + grow), Math.max(c(0, t), .5), c(2, t) + Math.sin(a) * (c(4, t) * w + grow));
  }
  for (let j = 0; j < nv; j++) for (let i = 0; i < na; i++) { const a = j * (na + 1) + i; idx.push(a, a + 1, a + na + 1, a + 1, a + na + 2, a + na + 1); }
  const b = new THREE.BufferGeometry();
  b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); b.computeVertexNormals();
  return mesh(b, mat);
}
const tooth = (a, n, s) => { const u = ((a * n / 6.283 + s) % 1 + 1) % 1; return Math.abs(u - .5) * 2; };

/* Poza: hip, lean (pochylenie w przód), feet [[z, y] bliższa, dalsza], head (skłon kaptura), butt/tip – końce lancy
   [x, y, z], sway/ph – dół płaszcza i fałdy, pack – opóźnienie plecaka w y */
function build(q) {
  part = 0;
  const w = new THREE.Group(); root = w; w.rotation.y = YAW; w.position.x = 7;
  const hip = V(0, q.hip, 0), up = V(0, Math.cos(q.lean), Math.sin(q.lean)), chest = hip.clone().addScaledVector(up, 17), cz = chest.z, cy = chest.y;
  q.feet.forEach(([z, y], i) => {
    const s = i ? -1 : 1, an = V(s * 5, y + 4, z), [k, e] = ik(hip.clone().add(V(s * 3.5, 0, 0)), an, 12, 11, V(s * .2, 0, 1)), p = next();
    limb(hip.clone().add(V(s * 3.5, 0, 0)), k, 3.4, 3, M.boot, p); limb(k, e, 3, 2.6, M.boot, p);
    const b = next(); rod(e.clone().add(V(0, 3.6, 0)), e.clone().add(V(0, -3.2, 0)), 3.5, 3.1, M.iron, b); ball(e.clone().add(V(0, -1.8, 2.6)), 2.8, M.iron, b, root, [1, .8, 1.5]);
    box(e.x, y + .6, z + 1.6, 6, 1.4, 10, M.dark);
  });
  // płaszcz roboczy z ciężkiej tkaniny, rozcięty z przodu; pod nim bordowy fartuch z godłem
  const b = q.sway, body = [[cy + 3, 0, cz, 6, 5], [cy - 3, 0, cz, 8.6, 6.8], [q.hip + 2, 0, cz * .3, 7.6, 6.6], [q.hip - 7, 0, b * .5 - .6, 9.4, 9], [7.5, 0, b - 1, 11, 11]];
  cloth(body, M.coat, 6, (a) => .01 + tooth(a, 9, .2) * .05, q.ph, [Math.PI / 2 + .5, Math.PI * 2.5 - .5]);
  cloth(body, M.trim, 6, () => .03, q.ph, [Math.PI * 2.5 - .62, Math.PI * 2.5 - .42], .5);
  cloth([[cy + 1, 0, cz + .4, 6, 6], [q.hip + 2, 0, cz * .3 + .6, 7, 6.6], [10, 0, b * .8 + .5, 8, 9.5]], M.tabard, 5, (a) => tooth(a, 3, .5) * .12, q.ph, [Math.PI / 2 - .62, Math.PI / 2 + .62]);
  const belt = next(); const bl = mesh(new THREE.TorusGeometry(7.7, 1.2, 8, 32), M.boot, belt); bl.position.set(0, q.hip + 2.4, cz * .3); bl.rotation.x = Math.PI / 2; bl.scale.y = .9;
  box(0, q.hip + 2.4, cz * .3 + 7.4, 4, 3.6, 1.6, M.gold); box(8.2, q.hip - .6, 1.5, 2.6, 5, 4.6, M.boot);
  // plecak: żelazna skrzynia, pierwotne uzwojenie, kolumna i toroid
  const P = new THREE.Group(); P.position.set(0, cy - 5 + q.pack, cz - 14); P.rotation.x = q.lean * .45; w.add(P);
  const crate = next(); box(0, 0, 0, 13, 15, 8.4, M.iron, crate, P);
  for (const y of [-6.4, 6.4]) box(0, y, 0, 14.4, 2.2, 9.6, M.steel, next(), P);
  const tb = next(); rod(V(7.4, -4, 0), V(7.4, 4, 0), 1.9, 1.9, M.glow, tb, P); for (const y of [-4.6, 4.6]) rod(V(7.4, y - .7, 0), V(7.4, y + .7, 0), 2.5, 2.5, M.gold, next(), P);
  const pr = next(); for (let i = 0; i < 2; i++) ring(V(0, 8.8 + i * 2, 0), 5.2, 1.05, M.ceram, pr, P);
  const col = next(); rod(V(0, 8, 0), V(0, 25, 0), 2.5, 2.2, M.wind, col, P); for (let i = 0; i < 4; i++) ring(V(0, 13.4 + i * 3, 0), 2.7, .8, M.gold, col, P);
  ring(V(0, 26.6, 0), 5, 2.2, M.steel, next(), P); ball(V(0, 28.6, 0), 2.4, M.gold, next(), P);
  // pasy, peleryna i kaptur
  hose([V(5.6, cy + 3.4, cz - 6), V(6, cy + 4, cz), V(5, cy - 3, cz + 7), V(6.6, cy - 12, cz * .4 + 4)], 1.1, M.boot);
  cloth([[cy + 6.5, 0, cz + .4, 4, 4], [cy + 3, 0, cz, 8.6, 6.6], [cy - 5, 0, cz + .2, 11, 8.8]], M.hood, 5, (a) => tooth(a, 8, .1) * .12, q.ph * .5);
  const H = new THREE.Group(); H.position.set(0, cy + 9.6, cz + 2.4); H.rotation.x = q.head; H.rotation.y = .3; w.add(H);
  const hd = next();
  ball(V(0, .2, -1), 6.4, M.hood, hd, H, [.95, 1.04, 1]);
  limb(V(0, 3.6, -2), V(0, 5.4, -6.5), 4.2, 2.6, M.hood, hd, H); limb(V(0, 5.4, -6.5), V(0, 2.4, -11), 2.6, .9, M.hood, hd, H);
  const f = mesh(new THREE.TorusGeometry(5, 1.25, 8, 28), M.hood, next(), H); f.position.set(0, .2, 4.2); f.scale.set(.84, 1.12, 1.6); f.rotation.x = .12;
  ball(V(0, -.2, 3), 4.9, M.dark, next(), H, [.84, 1.1, .5]);
  // ogon nawróconego demona wystaje spod płaszcza
  const tl = next(), ty = q.tail ?? 0; hose([V(1, 13, -8), V(2, 7, -14), V(3, 6, -19), V(3, 10 + ty, -22)], .95, M.tabard, tl);
  const sp = rod(V(3, 9.5 + ty, -22), V(3, 14.5 + ty, -23), 2.3, .2, M.tabard, tl); sp.scale.x = .7;
  // lanca
  const B = V(...q.butt), T = V(...q.tip), dir = T.clone().sub(B), L = dir.length(), G = new THREE.Group(); G.position.copy(B); dir.normalize();
  const xa = V(1, 0, 0).addScaledVector(dir, -dir.x).normalize(); G.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(xa, dir, xa.clone().cross(dir))); w.add(G);
  rod(V(0, 0, 0), V(0, L - 6, 0), 1.35, 1.35, M.steel, next(), G); ball(V(0, -.5, 0), 2.1, M.gold, next(), G);
  rod(V(0, 5, 0), V(0, 13, 0), 2.3, 2.3, M.iron, next(), G);
  for (let i = 0; i < 3; i++) rod(V(0, L - 13 + i * 3, 0), V(0, L - 11.6 + i * 3, 0), 3 - i * .35, 3 - i * .35, M.ceram, next(), G);
  rod(V(0, L - 4.8, 0), V(0, L - 3, 0), 2.2, 2.6, M.gold, next(), G);
  for (const s of [-1, 1]) { const p = next(); hose([V(0, L - 3, 0), V(0, L - 1.6, s * 3.4), V(0, L + 2, s * 3.6), V(0, L + 5.6, s * 5)], .95, M.steel, p, G); ball(V(0, L + 6, s * 5), 1.45, M.gold, next(), G); }
  G.updateMatrix(); const at = (y) => V(0, y, 0).applyMatrix4(G.matrix);
  // przewód z plecaka do rękojeści
  P.updateMatrix(); const o = V(6.6, -6, 2).applyMatrix4(P.matrix), c1 = at(2);
  hose([o, V(11.5, o.y - 5, o.z + 1), V(12.5, Math.min(o.y, c1.y) - 8, (o.z + c1.z) / 2), V(12, c1.y - 4.5, c1.z - 1.5), c1], 1.15, M.cable);
  // ręce: bliższa z tyłu, dalsza z przodu
  for (const [s, y, pole] of [[-1, L * .47, V(-.4, -1, 0)], [1, q.grip ?? 10, V(.6, -.8, -.7)]]) {
    const sh = V(s * 7.6, cy + .6, cz), [e, h] = ik(sh, at(y), 11.5, 11.5, pole), p = next();
    limb(sh, e, 3.3, 2.7, M.coat, p); limb(e, h, 2.7, 2.2, M.coat, p);
    const d = h.clone().sub(e).normalize(), g = next(); rod(h.clone().addScaledVector(d, -5), h, 2.9, 2.5, M.glove, g); ball(h, 2.7, M.glove, g);
  }
  w.updateMatrixWorld(true);
  const wp = (g, v) => g.localToWorld(v);
  return { w, pts: { tip: wp(G, V(0, L + 6, 0)), pa: wp(G, V(0, L + 6, 4)), pb: wp(G, V(0, L + 6, -4)), top: wp(P, V(0, 28.6, 0)), tl: wp(P, V(-5, 26.6, 5)), tr: wp(P, V(5, 26.6, -5)), c0: wp(P, V(0, 12, 0)), c1: wp(P, V(0, 25, 0)),
    chest: wp(w, V(0, q.hip - 5, 8.6 + q.sway * .5)) } };
}

const T = Math.PI * 2, mix = (a, b, k) => a.map((v, i) => v + (b[i] - v) * k);
const base = () => ({ hip: 22, lean: .2, feet: [[-6, 0], [7, 0]], sway: 0, ph: 0, head: .12, pack: 0, butt: [9.5, 24, -7], tip: [8, 41, 37] });
function pose(name, i) {
  const q = base();
  if (name === 'idle') {
    const b = [0, 0, -1, -1, -1, 0][i], c = Math.sin(i / 6 * T);
    q.hip += b; q.pack = [0, 0, 0, 0, 1, 0][i] * -.4; q.sway = c * .9; q.ph = c * .4; q.butt[1] += b; q.tip[1] += b + [0, 0, 0, -1, 0, 0][i]; q.head += b * -.03; q.tail = [0, 1, 2, 2, 1, 0][i];
  } else if (name === 'attack') {
    // zamach w tył, ładowanie, pchnięcie (4 = hit_frame), odrzut, powrót
    const k = [.25, .7, 1, 1.15, 0, 0, 0, 0][i], h = [0, 0, 0, 0, 1, .92, .6, .2][i];
    q.hip += -2.4 * k - 2 * h; q.lean += -.16 * k + .24 * h; q.sway = 1.5 * k - 3 * h; q.ph = k * .8 - h; q.head += -.04 * k + .1 * h;
    q.feet = [[-6 - 2 * h, 0], [7 + 4 * h, 0]];
    q.butt = mix(mix(q.butt, [10, 23, -12], k), [9.5, 27, 3], h); q.tip = mix(mix(q.tip, [8.5, 36, 31], k), [7, 33.5, 40], h); q.pack = [0, 0, -.5, -.5, 1, .4, 0, 0][i];
  } else {
    const k = [.75, 1, .55, .2][i];
    q.hip -= 2 * k; q.lean -= .5 * k; q.head -= .35 * k; q.sway = 3.5 * k; q.ph = k; q.feet = [[-6 - 3 * k, 0], [7, 0]]; q.pack = .8 * k;
    q.butt = mix(q.butt, [10, 20, -11], k); q.tip = mix(q.tip, [8, 49, 21], k);
  }
  return q;
}

// Strzał: kadr 128×48 komórek, wylot lancy przy prawej krawędzi (x = 126), cel przy x = 12, oś y = 24.
function lcg(s) { return () => (s = (s * 1103515245 + 12345) % 2147483648) / 2147483648; }
function bolt(a, b, amp, n, seed) {
  const R = lcg(seed), out = [a]; R(); R();
  for (let i = 1; i < n; i++) { const u = (i + (R() - .5) * .6) / n; out.push(V(a.x + (b.x - a.x) * u, a.y + (b.y - a.y) * u + (R() * 2 - 1) * amp * Math.sin(Math.PI * Math.min(u * 1.1 + .06, 1)) ** .5, 0)); }
  out.push(b); return out;
}
function streak(pts, w0, w1, gap) {
  for (let i = 0; i < pts.length - 1; i++) {
    if (gap && gap(i)) continue;
    const u = i / (pts.length - 1), wd = w0 + (w1 - w0) * u;
    for (const [m, rad, z] of [[M.shell, wd + 1, 0], [M.core, wd, 6]]) { const a = pts[i].clone().setZ(z), b = pts[i + 1].clone().setZ(z), p = m; if (m === M.core && wd < .35) continue; limb(a, b, rad, rad, m, p); }
  }
}
function shot(i) {
  part = 30; const w = new THREE.Group(); root = w;
  const A = V(126, 24, 0), E = V(12, 24, 0), t1 = V(126, 27, 0), t2 = V(126, 21, 0);
  const twig = (p, dx, dy, s) => streak(bolt(p, p.clone().add(V(dx, dy, 0)), 2, 4, s), .5, .2);
  const star = (rad, s) => { const R = lcg(s); for (let k = 0; k < 9; k++) { const a = k / 9 * T + R() * .4, l = rad * (.6 + R() * .5); streak([E.clone(), E.clone().add(V(Math.cos(a) * l, Math.sin(a) * l, 0))], .9, .3); } ball(E.clone().setZ(6), rad * .34, M.core, M.core); ball(E, rad * .5, M.shell, M.shell); };
  const trunk = (s, w0) => { const J = V(100, 24 + (s % 3) - 1, 0);          // dwa wyładowania z widełek splatają się w jeden pień
    streak(bolt(t1, J, 3, 4, s), w0 * .7, w0 * .8); streak(bolt(t2, J, 3, 4, s + 5), w0 * .7, w0 * .8); const m = bolt(J, E, 7, 11, s + 9); streak(m, w0, w0 * .8); return m; };
  if (i === 0) { const m = bolt(A, V(62, 27, 0), 5, 7, 4); streak(m, .6, .2); twig(m[3], -9, -8, 7); }
  if (i === 1) { const m = trunk(11, 1.7); twig(m[3], -14, 13, 3); twig(m[6], -13, -12, 8); twig(m[8], -8, 11, 5); star(11, 2); }
  if (i === 2) { const m = trunk(37, 1.3); twig(m[2], -12, -12, 6); twig(m[5], -14, 12, 9); star(9, 6); }
  if (i === 3) { const m = trunk(58, .7); twig(m[4], -10, -10, 4); star(6, 9); }
  if (i === 4) { streak(bolt(A, E, 7, 15, 71), .45, .45, (k) => k % 4 === 1 || k % 7 === 5); star(3, 3); }
  if (i === 5) { const R = lcg(15); for (let k = 0; k < 11; k++) { const x = 14 + k * 10.5 + R() * 5, y = 24 + (R() * 2 - 1) * 9; streak([V(x, y, 0), V(x - 2 - R() * 2, y - 1.5 * R(), 0)], .2, .2); } }
  return { w, pts: {} };
}

const idMat = (p, m) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { c: { value: new THREE.Vector2(p / 255, m / 255) } },
  vertexShader: 'varying float d; void main(){ vec4 v = modelViewMatrix * vec4(position,1.); d = clamp((-v.z - 140.) / 120., 0., 1.); gl_Position = projectionMatrix * v; }',
  fragmentShader: `uniform vec2 c; varying float d; void main(){ float g = c.y; ${m === M.coat || m === M.hood || m === M.tabard ? `if (${m === M.tabard ? 'false' : '!gl_FrontFacing'}) g = ${(M.lining / 255).toFixed(6)};` : ''} gl_FragColor = vec4(c.x, g, d, 1.); }` });
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
const wide = new THREE.OrthographicCamera(0, 128, 48, 0, 1, 400); wide.position.z = 200; wide.updateMatrixWorld();
window.shoot = (name, i) => {
  const sh = name === 'shot', c = sh ? wide : cam, W = sh ? 128 : N, Hh = sh ? 48 : N;
  r.setSize(W * S, Hh * S);
  const s = new THREE.Scene(), { w, pts } = sh ? shot(i) : build(pose(name, i)); s.add(w);
  const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-60, 110, 85); key.castShadow = true;
  key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -60, right: 60, top: 60, bottom: -60, near: 1, far: 300 }); key.shadow.bias = -.002; key.shadow.normalBias = .4;
  const fill = new THREE.DirectionalLight(0xffffff, .5); fill.position.set(90, 30, 60);
  s.add(key, key.target, fill, new THREE.HemisphereLight(0xffffff, 0x222222, .6)); key.target.position.set(0, 35, 0);
  const png = {}, all = []; w.traverse((o) => o.isMesh && all.push(o));
  for (const k of ['id', 'lit']) {
    for (const o of all) o.material = k === 'id' ? idMat(o.userData.part, o.userData.mat) : lit;
    r.setClearColor(0, 0); r.render(s, c); png[k] = r.domElement.toDataURL('image/png');
  }
  const px = (v) => { v.project(cam); return [(v.x + 1) * N / 2, (1 - v.y) * N / 2]; };
  for (const o of all) o.geometry.dispose();
  return { png, meta: Object.fromEntries(Object.entries(pts).map(([k, v]) => [k, px(v)])) };
};
window.ready = true;
