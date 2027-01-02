// Portale wejść stworów (three.js, próba 02.01.2027): kamienny łuk na górze sali, łuk boczny (lewy, prawy) i krąg
// w posadzce przy dole. 1 jednostka = 1 px świata Piwnicy, (0,0,0) = stopy stwora w progu, kamera jak ../road_doors.
// Stąd wychodzą bufory: lit, idm (numer + materiał), uvm (współrzędne mgły), blask (światło mgły na kamieniu).
import * as T from 'three';

export const MATS = ['kamien', 'jasny', 'stopien', 'mgla'];
const PITCH = 30 * Math.PI / 180, RAD = Math.PI / 180;
const V = (x, y, z) => new T.Vector3(x, y, z);
let nid, root, veil, glowAt, seed;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const wob = (a) => (rnd() * 2 - 1) * a;

function add(geo, mat, p, o = {}) {
  const m = new T.Mesh(geo);
  m.userData = { mat: MATS.indexOf(mat), id: nid++ };
  m.position.copy(p); if (o.r) m.rotation.set(...o.r);
  m.castShadow = o.cast ?? true; m.receiveShadow = true;
  root.add(m);
  return m;
}
function slab(pts, d, b = 2.5) {
  const g = new T.ExtrudeGeometry(new T.Shape(pts.map((p) => new T.Vector2(...p))),
    { depth: d - 2 * b, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 3, steps: 1 });
  g.translate(0, 0, -(d - 2 * b) / 2);
  return g;
}
const box = (w, h, d, b = 2.5) => slab([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]], d, b);
/** Klin łuku: promienie r0…r1, kąty a0…a1. */
function wedge(r0, r1, a0, a1) {
  const p = [], n = 5;
  for (let i = 0; i <= n; i++) { const a = a0 + (a1 - a0) * i / n; p.push([Math.cos(a) * r1, Math.sin(a) * r1]); }
  for (let i = n; i >= 0; i--) { const a = a0 + (a1 - a0) * i / n; p.push([Math.cos(a) * r0, Math.sin(a) * r0]); }
  return p;
}
const round = (r, a0, a1, y) => Array.from({ length: 25 }, (_, i) => { const a = a0 + (a1 - a0) * i / 24; return [Math.cos(a) * r, Math.sin(a) * r + y]; });
/** Mgła: płaszczyzna większa od otworu (zasłania ją kamień) ze współrzędnymi 0…1 wokół środka otworu. */
function mist(shape, p, r, cy, grid) {
  const g = new T.ShapeGeometry(new T.Shape(shape.map((q) => new T.Vector2(...q))));
  veil = add(g, 'mgla', p, { r, cast: false });
  const at = g.attributes.position, col = [];
  for (let i = 0; i < at.count; i++) col.push(at.getX(i) / grid + 0.5, (at.getY(i) - cy) / grid + 0.5, 0);
  g.setAttribute('color', new T.Float32BufferAttribute(col, 3));
}

/** Łuk: węgary z trzech ciosów, kliny, większy zwornik, próg. w – światło, hs – wysokość węgarów. */
function arch(w, hs, post, deep, grid) {
  const R = w / 2;
  for (const s of [-1, 1]) {
    let y = 0;
    for (const [i, f] of [0.3, 0.37, 0.33].entries()) {
      const h = hs * f, out = post + wob(1.5) + (i ? 0 : 4);
      add(box(out, h - 0.6, deep + wob(2) + (i ? 0 : 5), 3.2), i == 1 ? 'jasny' : 'kamien', V(s * (R + out / 2), y + h / 2, 0));
      y += h;
    }
    add(box(post + 9, 8, deep + 7, 2.6), 'jasny', V(s * (R + post / 2 + 1), hs + 2, 0));
  }
  const n = 9, a0 = 0.11, step = (Math.PI - 2 * a0) / n;
  for (let i = 0; i < n; i++) {
    if (i == (n - 1) / 2) continue;
    add(slab(wedge(R, R + post - 1 + wob(1.6), a0 + i * step + 0.006, a0 + (i + 1) * step - 0.006), deep + wob(2), 3), i % 3 == 1 ? 'jasny' : 'kamien', V(0, hs, 0));
  }
  const k = step * 0.56;
  add(slab(wedge(R - 4, R + post + 5, Math.PI / 2 - k, Math.PI / 2 + k), deep + 8, 3.4), 'jasny', V(0, hs, 0));
  add(box(w + 2 * post + 12, 6, deep + 10, 2.2), 'stopien', V(0, 0, 1));
  const o = R + 5;
  mist([[-o, -4], [o, -4], ...round(o, 0, Math.PI, hs)], V(0, 3, -deep * 0.22), null, (hs + R) / 2, grid);
  glowAt = V(0, hs * 0.55, 3);
}

/** Krąg w posadzce: niska cembrowina z klinów, w środku mgła tuż pod krawędzią. */
function pool(r0, r1, grid) {
  const n = 12, step = Math.PI * 2 / n, lay = [-Math.PI / 2, 0, 0];
  for (let i = 0; i < n; i++) {
    const a = (i + 0.5) * step;
    add(slab(wedge(r0, r1 + wob(1.4), a + 0.012, a + step - 0.012), 13 + wob(1.6), 3), i % 3 == 1 ? 'jasny' : 'kamien', V(0, 5, 0), { r: lay });
  }
  const o = r0 + 4;
  mist(round(o, 0, Math.PI * 2, 0), V(0, 3, 0), lay, 0, grid);
  glowAt = V(0, 12, 0);
}

const SIDE = 42;
const KINDS = {
  top: (g) => { root.position.z = -6; arch(82, 56, 17, 26, g); }, // cofnięty: w układzie diamond gniazdo stoi tuż pod nim
  left: (g) => { root.rotation.y = SIDE * RAD; arch(68, 60, 14, 22, g); },
  right: (g) => { root.rotation.y = -SIDE * RAD; root.position.x = -4; /* od prawego brzegu pola */ arch(68, 60, 14, 22, g); },
  bottom: (g) => pool(44, 59, g),
};

export function shot(kind, c, k, grid) {
  const sc = new T.Scene(); nid = 1; seed = 4177; root = new T.Group(); sc.add(root);
  KINDS[kind](grid);
  const cam = new T.OrthographicCamera(-c.fx, c.w - c.fx, c.fy, c.fy - c.h, 1, 2000);
  cam.position.set(0, Math.sin(PITCH) * 800, Math.cos(PITCH) * 800); cam.lookAt(0, 0, 0);
  window.ren ||= new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
  const r = window.ren; r.setPixelRatio(1); r.setSize(c.w * k, c.h * k); r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap;
  r.outputColorSpace = T.LinearSRGBColorSpace; r.toneMapping = T.NoToneMapping;
  const sun = new T.DirectionalLight(0xffffff, 2.7); sun.position.set(-210, 330, 260); sun.castShadow = true;
  Object.assign(sun.shadow.camera, { left: -200, right: 200, top: 200, bottom: -200, near: 1, far: 1200 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.002; sun.shadow.normalBias = 0.8; sun.shadow.radius = 3;
  const amb = new T.AmbientLight(0xffffff, 0.35), glow = new T.PointLight(0xffffff, 60, 0, 1);
  glow.position.copy(glowAt); root.add(glow); sc.add(sun, amb);
  const out = {}, meshes = []; sc.traverse((m) => m.isMesh && meshes.push(m));
  const pass = (n, f) => { for (const m of meshes) { const x = f(m); m.visible = !!x; if (x) m.material = x; } r.setClearColor(0, 0); r.render(sc, cam); out[n] = r.domElement.toDataURL('image/png'); };
  const lit = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
  glow.visible = false; pass('lit', () => lit);
  glow.visible = true; sun.visible = amb.visible = false; pass('blask', () => lit);
  pass('uvm', (m) => m === veil && new T.MeshBasicMaterial({ vertexColors: true, side: T.DoubleSide }));
  pass('idm', (m) => { const b = new T.MeshBasicMaterial({ side: T.DoubleSide }); b.color.setRGB(m.userData.id / 255, (m.userData.mat + 1) * 20 / 255, 0, T.LinearSRGBColorSpace); return b; });
  return out;
}
