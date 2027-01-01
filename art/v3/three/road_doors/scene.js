// Drzwi dróg stworów (three.js): brama na górze sali, brama boczna (lewa, prawa) i klapa w posadzce przy dole.
// 1 jednostka = 1 px świata Piwnicy. Stąd wychodzą tylko bufory (światło z cieniem, numer bryły + materiał, normalna);
// barwy, tony i kontur nadaje pack.py. Środek (0,0,0) = stopy stwora w progu.
import * as T from 'three';

export const MATS = ['kamien', 'zelazo', 'okucie', 'czern', 'zar', 'lampa', 'czerwien', 'stopien'];
const PITCH = 30 * Math.PI / 180;
const RAD = Math.PI / 180;
let sc, nid, root;
const V = (x, y, z) => new T.Vector3(x, y, z);

function add(geo, mat, p, o = {}) {
  const m = new T.Mesh(geo);
  m.userData = { mat: MATS.indexOf(mat), id: o.id ?? nid++ };
  if (m.userData.mat < 0) throw Error('materiał: ' + mat);
  m.position.copy(p); if (o.r) m.rotation.set(...o.r);
  m.castShadow = o.cast ?? true; m.receiveShadow = true;
  (o.to || root).add(m);
  return m;
}
/** Bryła o miękkich krawędziach, wyciągnięta z obrysu [x, y] na głębokość d (środek w z = 0). */
function slab(pts, d, b = 2.5, holes = []) {
  const s = new T.Shape(pts.map((p) => new T.Vector2(...p)));
  for (const h of holes) s.holes.push(new T.Path(h.map((p) => new T.Vector2(...p))));
  const g = new T.ExtrudeGeometry(s, { depth: d - 2 * b, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 3, steps: 1 });
  g.translate(0, 0, -(d - 2 * b) / 2);
  return g;
}
const rect = (x0, y0, x1, y1) => [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
const box = (w, h, d, b = 2.5) => slab(rect(-w / 2, -h / 2, w / 2, h / 2), d, b);

/** Skrzydło o szerokości w, zawias w x = 0; `s` = 1 rośnie w prawo, −1 w lewo; `a` – kąt otwarcia ku widzowi. */
function leaf(hinge, w, h, s, a) {
  const g = new T.Group(); g.position.copy(hinge); g.rotation.y = s > 0 ? -a : a; root.add(g);
  const at = (x, y, z) => V(s * x, y, z), mid = w / 2, wy = h * 0.68, wh = h * 0.2, ww = Math.min(w * 0.5, 24);
  const hole = rect(s * mid - ww / 2, wy - wh / 2, s * mid + ww / 2, wy + wh / 2);
  const x0 = Math.min(0, s * w), x1 = Math.max(0, s * w);
  add(slab(rect(x0, 1, x1, h), 9, 2, [hole]), 'zelazo', V(0, 0, 0), { to: g });
  add(box(ww, wh, 1, 0.3), 'czern', at(mid, wy, -3), { to: g, cast: false });
  for (const k of [-1, 1]) add(new T.CylinderGeometry(1.9, 1.9, wh + 2, 10), 'okucie', at(mid + k * ww * 0.2, wy, 2), { to: g });
  for (const y of [0.18, 0.46, 0.89]) add(box(w - 2, 8, 6, 2), 'okucie', at(mid, h * y, 5), { to: g });
  add(box(w - 2, 13, 3, 1), 'czerwien', at(mid, h * 0.32, 4), { to: g });
}

/** Ościeżnica: dwa słupy, gzyms, lampa, próg; w świetle bramy ciemne schody w dół. */
function gate(w, h, post, deep, open, one) {
  const half = w / 2;
  for (const s of [-1, 1]) {
    add(box(post, h + 4, deep, 4), 'kamien', V(s * (half + post / 2), (h + 4) / 2, 0));
    add(box(post + 7, 15, deep + 7, 4), 'kamien', V(s * (half + post / 2), 7.5, 0));
    add(box(post + 5, 10, deep + 5, 3), 'kamien', V(s * (half + post / 2), h - 2, 0));
  }
  const o = half + post + 5;
  add(slab([[-o, h + 2], [o, h + 2], [o - 1, h + 14], [o * 0.5, h + 25], [-o * 0.5, h + 25], [-o + 1, h + 14]], deep + 6, 4), 'kamien', V(0, 0, 0));
  add(new T.SphereGeometry(6.5, 20, 14), 'lampa', V(0, h + 13, deep / 2 + 3), { cast: false });
  add(new T.TorusGeometry(8, 2.2, 10, 28), 'okucie', V(0, h + 13, deep / 2 + 3));
  // wnętrze: czerń, na dole żar z głębi i dwa stopnie
  add(new T.PlaneGeometry(w + 2, h + 4), 'czern', V(0, h / 2, -deep / 2 + 1), { cast: false });
  add(new T.PlaneGeometry(w + 2, h * 0.3), 'zar', V(0, h * 0.15, -deep / 2 + 1.6), { cast: false });
  add(box(w - 4, 9, 6, 2), 'stopien', V(0, 9, -deep / 2 + 5));
  add(box(w + 6, 6, deep + 10, 2), 'stopien', V(0, 1, 5));
  const z = deep / 2 - 3, a = open * (one ? 100 : 112) * RAD;
  if (one) leaf(V(one * half, 3, z), w, h - 2, -one, a);
  else for (const s of [-1, 1]) leaf(V(s * half, 3, z), half - 0.6, h - 2, -s, a);
}

/** Klapa w posadzce: kamienna rama, zejście w dół, dwa skrzydła kładące się na boki. */
function hatch(w, d, open) {
  const f = 12, lay = [-Math.PI / 2, 0, 0], W = w / 2, D = d / 2;
  add(slab(rect(-W - f, -D - f, W + f, D + f), 12, 4, [rect(-W, -D, W, D)]), 'kamien', V(0, 3, 0), { r: lay });
  add(new T.PlaneGeometry(w, d), 'czern', V(0, 0.4, 0), { r: lay, cast: false });
  for (let i = 0; i < 4; i++) add(new T.PlaneGeometry(w * (0.94 - i * 0.08), d * 0.15), i == 3 ? 'zar' : 'stopien', V(0, 0.8 + i * 0.1, -D + d * (0.13 + i * 0.235)), { r: lay, cast: false });
  for (const s of [-1, 1]) {
    const g = new T.Group(); g.position.set(s * W, 8, 0); g.rotation.z = -s * open * 116 * RAD; root.add(g);
    const l = W - 0.7;
    add(slab(rect(Math.min(0, -s * l), -D + 1, Math.max(0, -s * l), D - 1), 7, 2), 'zelazo', V(0, 0, 0), { r: lay, to: g });
    for (const k of [-0.62, 0.62]) for (const t of [-1, 1]) add(slab(rect(-l / 2 + 1, -4, l / 2 - 1, 4), 4, 1.3), 'okucie', V(-s * l / 2, t * 4, k * D), { r: lay, to: g });
    add(slab(rect(-l / 2 + 1, -6.5, l / 2 - 1, 6.5), 2, 0.6), 'czerwien', V(-s * l / 2, 3.6, 0), { r: lay, to: g });
    add(new T.TorusGeometry(6, 1.9, 8, 24), 'okucie', V(-s * (l - 10), 5.5, 0), { r: lay, to: g });
  }
}

const KINDS = {
  top: (o) => gate(78, 98, 17, 26, o, 0),
  left: (o) => { root.rotation.y = 48 * RAD; gate(66, 98, 16, 26, o, 1); },
  right: (o) => { root.rotation.y = -48 * RAD; gate(66, 98, 16, 26, o, -1); },
  bottom: (o) => hatch(88, 74, o),
};

/** kind, otwarcie 0…1, kadr {w, h, fx, fy} (px świata, (fx, fy) = stopy), k – gęstość → {lit, idm, nrm} dataURL */
export function shot(kind, open, c, k) {
  sc = new T.Scene(); nid = 1; root = new T.Group(); sc.add(root);
  KINDS[kind](open);
  const cam = new T.OrthographicCamera(-c.fx, c.w - c.fx, c.fy, c.fy - c.h, 1, 2000);
  cam.position.set(0, Math.sin(PITCH) * 800, Math.cos(PITCH) * 800); cam.lookAt(0, 0, 0);
  window.ren ||= new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
  const r = window.ren; r.setPixelRatio(1); r.setSize(c.w * k, c.h * k); r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap;
  r.outputColorSpace = T.LinearSRGBColorSpace; r.toneMapping = T.NoToneMapping;
  const sun = new T.DirectionalLight(0xffffff, 2.7); sun.position.set(-210, 330, 260); sun.castShadow = true;
  Object.assign(sun.shadow.camera, { left: -200, right: 200, top: 200, bottom: -200, near: 1, far: 1200 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.002; sun.shadow.normalBias = 0.8; sun.shadow.radius = 3;
  sc.add(sun, new T.AmbientLight(0xffffff, 0.35));
  const out = {}, meshes = []; sc.traverse((m) => m.isMesh && meshes.push(m));
  const pass = (n, f) => { for (const m of meshes) m.material = f(m); r.setClearColor(0, 0); r.render(sc, cam); out[n] = r.domElement.toDataURL('image/png'); };
  const lit = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide }), nrm = new T.MeshNormalMaterial({ side: T.DoubleSide });
  pass('lit', () => lit);
  pass('nrm', () => nrm);
  pass('idm', (m) => { const b = new T.MeshBasicMaterial({ side: T.DoubleSide }); b.color.setRGB(m.userData.id / 255, (m.userData.mat + 1) * 20 / 255, 0, T.LinearSRGBColorSpace); return b; });
  return out;
}
