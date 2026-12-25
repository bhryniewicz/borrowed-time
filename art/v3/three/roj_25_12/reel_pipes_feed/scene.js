// Zasilanie komór: rury z okna bębnów (spod kręgu) -> magistrala na gzymsie -> 6 odnóg z zaworami -> komory.
// 1 jednostka = 1 px panelu 519×1080, y w dół. Kadr renderu: y 560–900. Klatki 0–7 wejście (7 = battle), 8–12 reszta pętli.
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 2, W = 520, Y0 = 560, H = 340, PI = Math.PI, Z = 13;
const M = { wall: 0, iron: 1, red: 2, glass: 3, face: 4, ink: 5, zone: 6, dark: 7, cast: 8 };
const CH = [69, 145, 221, 297, 373, 449], RED = [1, 4], L = 83, R = 435, MY = 824;
// fd: wysunięcie pionów spod kręgu; mg: rozrost magistrali; br: odnogi; tn: obrót zaworów; p: ciśnienie
const F = [
  { fd: -215, mg: 0, br: -1, tn: 0, p: 0 }, { fd: -130, mg: 0, br: -1, tn: 0, p: 0 }, { fd: -45, mg: 0, br: -1, tn: 0, p: 0 }, { fd: 0, mg: .3, br: -1, tn: 0, p: 0 },
  { fd: 0, mg: .72, br: -1, tn: 0, p: .06 }, { fd: 0, mg: 1, br: -.45, tn: 25, p: .3 }, { fd: 0, mg: 1, br: 0, tn: 75, p: .7 }, { fd: 0, mg: 1, br: 0, tn: 144, p: .8 },
  ...[.83, .79, .84, .81, .77].map((p, i) => ({ fd: 0, mg: 1, br: 0, tn: 144 + 12 * (i + 1), p, loop: 1 }))];
let scene, meshes, part, off = [0, 0];
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x + off[0], -(y + off[1]), z);
  if (o.r) m.rotation.set(...o.r);
  if (o.s) m.scale.set(...o.s);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part };
  m.castShadow = mat !== 'wall' && !o.nosh; m.receiveShadow = true;
  scene.add(m); meshes.push(m);
}
const cylY = (r, y0, y1, mat, x, z = Z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, y1 - y0, 40), mat, x, (y0 + y1) / 2, z, o);
const cylX = (r, x0, x1, mat, y, z = Z, o = {}) => add(new T.CylinderGeometry(r, r, x1 - x0, 40), mat, (x0 + x1) / 2, y, z, { ...o, r: [0, 0, PI / 2] });
const disc = (r, d, mat, x, y, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, d, 40), mat, x, y, z, { ...o, r: [PI / 2, 0, 0] });
function pipe(pts, r, bend) {
  const v = pts.map((p) => new T.Vector3(p[0], -p[1], Z)), c = new T.CurvePath();
  let a = v[0];
  for (let i = 1; i < v.length; i++) {
    if (i === v.length - 1) { c.add(new T.LineCurve3(a, v[i])); break; }
    const u = v[i].clone().add(a.clone().sub(v[i]).setLength(bend)), w = v[i].clone().add(v[i + 1].clone().sub(v[i]).setLength(bend));
    c.add(new T.LineCurve3(a, u)); c.add(new T.QuadraticBezierCurve3(u, v[i], w)); a = w;
  }
  add(new T.TubeGeometry(c, 160, r, 20), 'iron', 0, 0, 0);
}
/** Kołnierz: dwie tarcze ze szczeliną i łby śrub. */
function flangeY(x, y, r) {
  cylY(r, y - 5, y - 1, 'cast', x); cylY(r, y + 1, y + 5, 'cast', x); cylY(r - 1.5, y - 1, y + 1, 'dark', x);
}
function flangeX(x, y, r) {
  cylX(r, x - 5, x - 1, 'cast', y); cylX(r, x + 1, x + 5, 'cast', y); cylX(r - 1.5, x - 1, x + 1, 'dark', y);
}
/** Koło zaworu od frontu, n szprych. */
function wheel(x, y, r, mat, deg, n = 4, t = 2.4, nosh = false) {
  const z = Z + 17;
  disc(t * 1.4, 14, 'cast', x, y, z - 6, { nosh });
  add(new T.TorusGeometry(r - t, t, 14, 60), mat, x, y, z, { nosh });
  for (let i = 0; i < n; i++) {
    const a = deg * PI / 180 + i * 2 * PI / n, q = (r - t) / 2;
    add(new T.BoxGeometry(t * 1.25, r - t, t * 1.2), mat, x + Math.sin(a) * q, y - Math.cos(a) * q, z, { r: [0, 0, -a], same: true, nosh });
  }
  disc(t * 1.5, 5, 'cast', x, y, z + 1, { top: t * 1.1, nosh });
}
function gauge(x, y, r, p) {
  const z = Z + 13;
  disc(r, 14, 'cast', x, y, z - 6, { top: r - 1, nosh: true });
  add(new T.TorusGeometry(r - 2.5, 2.5, 14, 60), 'iron', x, y, z + 2, { nosh: true });
  disc(r - 4, 2, 'face', x, y, z + 1, { nosh: true });
  add(new T.RingGeometry(r - 8.5, r - 5, 30, 1, -PI / 4, PI * .42), 'zone', x, y, z + 2.2);
  for (let i = 0; i <= 4; i++) {
    const a = (-135 + 67.5 * i) * PI / 180, q = r - 6.5;
    add(new T.BoxGeometry(2, 3.5, .4), 'ink', x + Math.sin(a) * q, y - Math.cos(a) * q, z + 2.5, { r: [0, 0, -a], same: i > 0 });
  }
  const a = (-135 + 270 * p) * PI / 180, l = r - 7;
  add(new T.BoxGeometry(2.4, l + 4, .6), 'ink', x + Math.sin(a) * (l / 2 - 2), y - Math.cos(a) * (l / 2 - 2), z + 3.2, { r: [0, 0, -a] });
  disc(2.6, 1.4, 'ink', x, y, z + 3.4, { same: true });
}
/** Obejma przykręcona do kamienia. */
function clampX(x, y, r) {
  add(new T.BoxGeometry(9, 2 * r + 13, 5), 'cast', x, y, 3);
  cylX(r + 2, x - 3.5, x + 3.5, 'cast', y);
}
function clampY(x, y, r, w = 6) {
  add(new T.BoxGeometry(2 * r + w, 9, 5), 'cast', x, y, 3);
  cylY(r + 2, y - 3.5, y + 3.5, 'cast', x);
}
function feedLeft(f) {                          // tłoczenie: krąg -> zawór główny -> wziernik -> magistrala
  pipe([[120, 560], [120, 665], [L, 665], [L, 702]], 9, 12);
  flangeY(120, 621, 13);
  cylY(12, 628, 647, 'cast', 120);
  wheel(120, 637, 12.5, 'red', f.tn, 5, 2.4, true);
  flangeY(L, 698, 12);
  cylY(6.5, 702, 784, 'glass', L);
  for (const d of [-1, 1]) cylY(1.6, 702, 784, 'iron', L + d * 9.5, Z + 3);
  cylY(9.5, 740, 745, 'cast', L, Z + 1);
  flangeY(L, 787, 12);
  cylY(9, 791, 820, 'iron', L);
}
function feedRight(f) {                         // powrót ciśnienia: magistrala -> manometr -> krąg
  pipe([[398, 560], [398, 665], [R, 665], [R, 820]], 9, 12);
  flangeY(398, 619, 13);
  gauge(398, 638, 16.5, f.p);
  flangeY(R, 698, 12); clampY(R, 744, 9); flangeY(R, 787, 12);
}
function manifold(g) {
  if (g <= 0) return;
  const c = 259, a = L + (c - L) * g, b = R - (R - c) * g;
  cylX(10, 52, a, 'iron', MY); cylX(10, b, 466, 'iron', MY);
  for (const [x, d] of [[52, 1], [466, -1]]) { cylX(13, x - 3, x + 3, 'cast', MY); cylX(5, x - 6, x + 6, 'cast', MY); }
  for (const [x0, x1] of [[60, 95], [423, 458]]) { cylX(13, x0, x1, 'cast', MY); }          // odlew trójnika pod pionem
  for (const x of [L, R]) cylY(12, 808, 818, 'cast', x);
  for (const x of [107, 183]) if (a > x + 8) (x === 107 ? clampX : flangeX)(x, MY, x === 107 ? 10 : 13);
  for (const x of [335, 411]) if (b < x - 8) (x === 411 ? clampX : flangeX)(x, MY, x === 411 ? 10 : 13);
  if (g >= 1) { cylX(12, 243, 275, 'cast', MY); for (const x of [243, 275]) cylX(14, x - 2.5, x + 2.5, 'cast', MY); }
}
function branches(k, tn) {
  if (k <= -1) return;
  off = [0, 34 * k];
  CH.forEach((x, i) => {
    cylY(6, 828, 862, 'iron', x, Z);
    cylY(9.5, 852, 856, 'cast', x, Z);
    cylY(9.5, 858, 862, 'cast', x, Z); cylY(8, 856, 858, 'dark', x, Z);
    cylY(5, 862, 870, 'iron', x, Z, { top: 8 });
    wheel(x, 843, 8.5, RED.includes(i) ? 'red' : 'iron', RED.includes(i) ? Math.min(tn, 144) * .9 + 20 : 45, 4, 1.9, true);
  });
  off = [0, 0];
  if (k >= 0) for (const x of CH.slice(1, 5)) cylX(12.5, x - 9, x + 9, 'cast', MY, Z + .5);  // mufy odnóg
}
const rd = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
rd.setSize(W * S, H * S); rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap; rd.outputColorSpace = T.LinearSRGBColorSpace;
document.body.append(rd.domElement);
window.api = {
  render(i, pass) {
    scene = new T.Scene(); meshes = []; part = 0;
    const cam = new T.OrthographicCamera(0, W, -Y0, -Y0 - H, 1, 900), f = F[i]; cam.position.set(0, 0, 400);
    add(new T.PlaneGeometry(900, 900), 'wall', 260, 730, 0);
    manifold(f.mg); branches(f.br, f.tn);
    off = [0, f.fd]; feedLeft(f); feedRight(f); off = [0, 0];
    if (pass === 'id') for (const m of meshes) m.material = new T.ShaderMaterial({ side: T.DoubleSide,
      uniforms: { a: { value: new T.Vector2((m.userData.mat + 16 * (m.userData.part >> 8)) / 255, (m.userData.part & 255) / 255) } },
      vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(p.z+400.)/60.;gl_Position=projectionMatrix*p;}',
      fragmentShader: 'uniform vec2 a;varying float d;void main(){gl_FragColor=vec4(a,clamp(d,0.,1.),1.);}' });
    else {
      for (const m of meshes) m.material = new T.MeshPhongMaterial({ color: 0xffffff, side: T.DoubleSide, specular: [1, 2, 3].includes(m.userData.mat) ? 0x777777 : 0x555555, shininess: 38 });
      const key = new T.DirectionalLight(0xffffff, 2.1), c = new T.Vector3(260, -730, 0);
      key.target.position.copy(c); key.position.copy(c).add(new T.Vector3(-300, 430, 460)); key.castShadow = true;
      key.shadow.mapSize.set(4096, 4096); key.shadow.normalBias = .6;
      Object.assign(key.shadow.camera, { left: -420, right: 420, top: 420, bottom: -420, near: 10, far: 1500 });
      scene.add(new T.HemisphereLight(0xffffff, 0x222222, .45), key, key.target);
    }
    rd.render(scene, cam);
    return rd.domElement.toDataURL('image/png');
  },
};
window.ready = true;
