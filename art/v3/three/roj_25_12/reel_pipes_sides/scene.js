// Rury przy bokach automatu bitewnego (nakładka). 1 jednostka = 1 px panelu 519×1080 (y w dół), komórka = 2 px, rzut z przodu.
// Bieg: dół (szkło) → piony zewnętrzne x=15/504 → odgałęzienia y=72 → piony wewnętrzne x=98/421 + poprzeczka y=18 → krąg;
// spod kręgu krótkie rury do boków licznika (y=640). Co ma być ZA kamieniem, wycina maska w pack.py.
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 4, CW = 260, CH = 540;
const M = { pipe: 1, collar: 2, iron: 3, red: 4, glass: 5, face: 6, hub: 7 };
let scene, meshes, part, off = [0, 0];
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x + off[0], -(y + off[1]), z);
  if (o.r) m.rotation.set(...o.r);
  if (!o.same) part++;
  m.userData = { mat: M[mat], part }; scene.add(m); meshes.push(m);
  return m;
}
const Z = 16, H = Math.PI / 2;
/** Prosta rura od–do (pion albo poziom). */
function run(x0, y0, x1, y1, r, mat = 'pipe', z = Z) {
  const v = x0 === x1;
  return add(new T.CylinderGeometry(r, r, Math.hypot(x1 - x0, y1 - y0), 40), mat, (x0 + x1) / 2, (y0 + y1) / 2, z, { r: v ? [0, 0, 0] : [0, 0, H] });
}
/** Kołnierz: dwie tarcze ze szczeliną i śruby na obwodzie. */
function collar(x, y, r, vert = true, z = Z) {
  const R = r + 4;
  for (const d of [-3.2, 3.2]) add(new T.CylinderGeometry(R, R, 4.6, 40), 'collar', x + (vert ? 0 : d), y + (vert ? d : 0), z, { r: vert ? [0, 0, 0] : [0, 0, H] });
}
/** Złączka: tuleja z dwoma kołnierzykami. */
function sleeve(x, y, r, half, vert) {
  run(x - (vert ? 0 : half), y - (vert ? half : 0), x + (vert ? 0 : half), y + (vert ? half : 0), r + 2, 'collar');
  for (const s of [-1, 1]) { const d = s * (half - 2); add(new T.CylinderGeometry(r + 4, r + 4, 4, 40), 'iron', x + (vert ? 0 : d), y + (vert ? d : 0), Z, { r: vert ? [0, 0, 0] : [0, 0, H] }); }
}
/** Kolano: środek łuku (cx,cy), promień R, od kąta a (stopnie, matematycznie) o 90. */
function elbow(cx, cy, R, r, a) { add(new T.TorusGeometry(R, r, 20, 24, H), 'pipe', cx, cy, Z, { r: [0, 0, a * Math.PI / 180] }); }
const bolt = (x, y, z) => add(new T.SphereGeometry(2.1, 12, 8), 'hub', x, y, z);
/** Obejma w murze: płytka pod rurą, opaska, dwie śruby. */
function clamp(x, y, r, vert = true) {
  const a = r + 7, g = new T.BoxGeometry(vert ? a * 2 : 8, vert ? 8 : a * 2, 5);
  add(g, 'iron', x, y, 4);
  run(x - (vert ? 0 : 3), y - (vert ? 3 : 0), x + (vert ? 0 : 3), y + (vert ? 3 : 0), r + 1.8, 'iron');
  for (const s of [-1, 1]) bolt(x + (vert ? s * (r + 4.5) : 0), y + (vert ? 0 : s * (r + 4.5)), 8);
}
function valve(x, y, R, a) {
  add(new T.CylinderGeometry(6, 6, 14, 32), 'iron', x, y, 24, { r: [H, 0, 0] });
  add(new T.TorusGeometry(R, 3.4, 12, 48), 'red', x, y, 42);
  for (let i = 0; i < 2; i++) add(new T.BoxGeometry(R * 2, 4.6, 3), 'red', x, y, 45, { r: [0, 0, -(a + i * H)], same: true });
  add(new T.CylinderGeometry(3.4, 3.4, 5, 24), 'hub', x, y, 48, { r: [H, 0, 0] });
}
function build(s) {
  const X = (d, x) => (d > 0 ? x : 519 - x);
  // poprzeczka nad kapturem + piony wewnętrzne (w krąg)
  off = [0, s.t];
  run(120, 18, 399, 18, 8);
  for (const d of [1, -1]) {
    const x = X(d, 98);
    elbow(x + d * 22, 40, 22, 8, d > 0 ? 90 : 0);
    collar(x + d * 25, 18, 8, false);
    run(x, 40, x, 260, 8);
    collar(x, 43, 8);
    sleeve(x, 72, 8, 15, true);
    collar(x, 152, 8);
    clamp(X(d, 176), 18, 8, false);
  }
  // piony zewnętrzne z odgałęzieniem
  for (const d of [1, -1]) {
    off = [-d * s.o, 0];
    const x = X(d, 15);
    run(x + d * 18, 72, X(d, 86), 72, 6); collar(X(d, 80), 72, 6, false);
    elbow(x + d * 18, 90, 18, 6, d > 0 ? 90 : 0); collar(x + d * 21, 72, 6, false);
    run(x, 88, x, 1034, 6);
    collar(x, 93, 6);
    clamp(x, 170, 6); collar(x, 318, 6); collar(x, 512, 6); clamp(x, 566, 6);
    collar(x, 706, 6); clamp(x, 790, 6); collar(x, 846, 6); clamp(x, 960, 6);
    if (d > 0) { sleeve(x, 264, 6, 17, true); valve(x + 3, 264, 14, s.v); } else {
      run(x, 262, x - 3, 262.01, 5, 'collar');
      sleeve(x, 262, 6, 21, true);
      add(new T.CylinderGeometry(18.5, 18.5, 12, 48), 'collar', x - 4, 262, 32, { r: [H, 0, 0] });
      add(new T.CylinderGeometry(13.6, 13.6, 2, 48), 'face', x - 4, 262, 40, { r: [H, 0, 0] });
      sleeve(x, 900, 6, 17, true); valve(x - 2, 900, 14, s.v + (s.w || 0));
    }
  }
  // spod kręgu do boków licznika
  off = [0, s.l];
  for (const d of [1, -1]) {
    const x = X(d, 98);
    run(x, 540, x, 622, 8); elbow(x + d * 18, 622, 18, 8, d > 0 ? 180 : 270);
    run(x + d * 18, 640, X(d, 190), 640, 8); collar(x, 618, 8); collar(X(d, 146), 640, 8, false);
  }
  // rura dolna: kolana, dwa króćce w ołtarz, szkło pośrodku
  off = [0, s.b];
  for (const d of [1, -1]) {
    const x = X(d, 15), t = X(d, 90);
    run(x, 1015, x, 1030, 6); elbow(x + d * 22, 1030, 22, 6, d > 0 ? 180 : 270); collar(x, 1027, 6);
    run(x + d * 22, 1052, X(d, 210), 1052, 8); collar(x + d * 27, 1052, 8, false);
    run(t, 985, t, 1052, 6); collar(t, 991, 6); sleeve(t, 1052, 8, 15, false);
    run(t, 1034, t, 1042, 8, 'collar');
    clamp(X(d, 152), 1052, 8, false); collar(X(d, 206), 1052, 9, false);
  }
  run(212, 1052, 307, 1052, 9, 'glass');
  for (const x of [243, 276]) run(x - 2, 1052, x + 2, 1052, 10.4, 'iron');
  off = [0, 0];
}
const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0); rd.setSize(CW * S, CH * S, false);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const lit = new T.MeshPhongMaterial({ color: 0xc8c8c8, specular: 0x9a9a9a, shininess: 22 });
window.shoot = (st, pass) => {
  scene = new T.Scene(); meshes = []; part = 0; build(st);
  const cam = new T.OrthographicCamera(0, CW * 2, 0, -CH * 2, 1, 600); cam.position.set(0, 0, 300);
  if (pass === 'id') for (const m of meshes) m.material = new T.ShaderMaterial({
    uniforms: { a: { value: new T.Vector2((m.userData.mat + 32 * (m.userData.part >> 8)) / 255, (m.userData.part & 255) / 255) } },
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(p.z+320.)/80.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform vec2 a;varying float d;void main(){gl_FragColor=vec4(a,clamp(d,0.,1.),1.);}' });
  else {
    for (const m of meshes) { m.material = lit; m.castShadow = m.receiveShadow = true; }
    const k = new T.DirectionalLight(0xffffff, 2.4), t = new T.Object3D();
    t.position.set(260, -540, 0); k.position.set(-60, -170, 420); k.target = t; k.castShadow = true;
    k.shadow.mapSize.set(4096, 4096); k.shadow.normalBias = .6;
    Object.assign(k.shadow.camera, { left: -620, right: 620, top: 620, bottom: -620, near: 10, far: 1500 });
    scene.add(t, k, new T.HemisphereLight(0xffffff, 0x303030, .55));
  }
  rd.render(scene, cam);
  const u = rd.domElement.toDataURL('image/png');
  meshes.forEach((m) => { m.geometry.dispose(); if (m.material !== lit) m.material.dispose(); });
  return u;
};
window.ready = true;
