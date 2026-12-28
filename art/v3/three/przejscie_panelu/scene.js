// Kamienne wrota przejścia panel przygotowań <-> panel bojowy (29.12.2026). Jednostka = px panelu 519x1080 (y w dół -> -y), kamera na wprost.
// Kamień jak w ../panel_bojowy_a2/scene.js; farba i podział na skrzydła: pack.py.
import * as T from 'three';
const W = 519, H = 1080, S = 2, CX = 259, CY = 405, TAU = Math.PI * 2;
const M = { STEEL: 1, DARK: 2, CABLE: 3, RED: 4, GLOW: 5, CORE: 6, CERAM: 7, RECESS: 8, COPPER: 10, BRASS: 11, ENAMEL: 12, ECTO: 13, BLOCK: 14, BRICK: 15 };
const rnd = (s) => () => { s = (s * 16807) % 2147483647; return s / 2147483647; };

const r = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.OrthographicCamera(0, W, 0, -H, 0, 200); cam.position.z = 200;
const scene = new T.Scene();
const matN = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying vec3 n;void main(){n=normalMatrix*normal;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec3 n;void main(){vec3 m=normalize(n);if(!gl_FrontFacing)m=-m;gl_FragColor=vec4(m*.5+.5,1.);}' });
const matZ = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=-p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: 'varying float z;void main(){float d=clamp((200.-z)/200.,0.,1.);gl_FragColor=vec4(d,0.,0.,1.);}' });
const ids = new Map();
const matI = (m, o) => { const k = m * 256 + o; if (!ids.has(k)) ids.set(k, new T.ShaderMaterial({ side: T.DoubleSide,
  uniforms: { c: { value: new T.Vector2(m * 16 / 255, o / 255) } }, vertexShader: 'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'uniform vec2 c;void main(){gl_FragColor=vec4(c,0.,1.);}' })); return ids.get(k); };
let oid = 20;  // 1..19: świecące obiekty (2 – szczelina wokół koła zamka, 3 – żłoby i oko)
const mesh = (g, m, x, y, z, par = scene, o = 0) => { const q = new T.Mesh(g, matN); q.userData = { m, o: o || oid++ % 230 + 20 }; q.position.set(x, -y, z); par.add(q); return q; };
const glass = (g, o, x, y, z, par = scene) => { const q = mesh(g, 9, x, y, z, par, o); q.userData.glass = 1; return q; };
const group = (x, y, z = 0, par = scene) => { const g = new T.Group(); g.position.set(x, -y, z); par.add(g); return g; };

// --- klocki ---
const ext = (s, d, bev = 2) => new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 2, curveSegments: 72 });
const poly = (pts) => new T.Shape(pts.map(([x, y]) => new T.Vector2(x, -y)));
const plate = (pts, d, bev = 2) => ext(poly(pts), d, bev);
const cham = (w, h, c) => { w /= 2; h /= 2; return [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]; };
const ringG = (r1, r0, d, bev = 2) => { const s = new T.Shape(); s.absarc(0, 0, r1, 0, TAU); const h = new T.Path(); h.absarc(0, 0, r0, 0, TAU, true); s.holes.push(h);
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 2, curveSegments: 220 }); };
const cyl = (a, b, h, n = 28) => new T.CylinderGeometry(a, b, h, n);
const ball = (R) => new T.SphereGeometry(R, 24, 16);
const rivet = (x, y, z, rr, par = scene, m = M.STEEL) => { const q = mesh(new T.SphereGeometry(rr, 14, 10), m, x, y, z, par); q.scale.z = .7; return q; };
const bar = (x0, y0, x1, y1, z, d, m = M.STEEL, b = 2, par = scene, o = 0) => mesh(plate(cham(x1 - x0, y1 - y0, 1.5), d, b), m, (x0 + x1) / 2, (y0 + y1) / 2, z, par, o);

const LY = 405, X = (s, d) => 259.5 + s * d, J = rnd(41), jit = (k) => (J() - .5) * k;
// warstwy muru: [góra, dół, odchylenie szwu w prawo, spoiny od szwu]; szew idzie po kamieniach. Dół 960..1080 powtarza się co 120 px
const ROWS = [[-8, 62, 14, [92, 180]], [62, 196, 0, [128]], [196, 262, 12, [70, 170]], [262, 405, 0, [168]], [405, 548, 0, [190]], [548, 616, 13, [84, 176]],
  [616, 742, -10, []], [742, 868, 11, []], [868, 960, 0, [118]], [960, 1020, 0, [76, 168]], [1020, 1080, 0, [120, 196]]];
const SEAM = ROWS.flatMap(([a, b, o], i) => [[i ? a + 3 : 0, o], [Math.min(b, H) - 3, o]]).concat([[H, 0]]);
const PILLAR = 214, GR = { x: 96, w: 34, y0: 634, y1: 850 };  // słup przy krawędzi; żłób na ektoplazmę

function stone(x0, y0, x1, y1, m, z, d, tile = 0) {  // ciosany kamień: krzywe rogi, miękka faza
  const g = 1.6, q = tile ? 1.2 : 3.4, c = 5, P = [];
  const at = (x, y) => P.push([x + jit(q), y + jit(q)]);
  x0 += g; y0 += g; x1 -= g; y1 -= g;
  at(x0 + c, y0); at((x0 + x1) / 2, y0); at(x1 - c, y0); at(x1, y0 + c); at(x1, (y0 + y1) / 2); at(x1, y1 - c); at(x1 - c, y1); at((x0 + x1) / 2, y1); at(x0 + c, y1); at(x0, y1 - c); at(x0, (y0 + y1) / 2); at(x0, y0 + c);
  return mesh(plate(P, d, 4), m, 0, 0, z);
}
function wedge(r0, r1, a0, a1, d, bev, m, z) {  // klin pierścienia, jak na tarczy panelu bojowego
  const P = [], at = (r, a) => [Math.sin(a * Math.PI / 180) * r, -Math.cos(a * Math.PI / 180) * r], n = 9, o1 = r1 + jit(2), i1 = r0 + jit(1.4);
  for (let i = 0; i <= n; i++) P.push(at(o1 - (i === 0 || i === n ? 2.6 : 0), a0 + (a1 - a0) * i / n));
  for (let i = n; i >= 0; i--) P.push(at(i1 + (i === 0 || i === n ? 1.6 : 0), a0 + (a1 - a0) * i / n));
  return mesh(plate(P, d, bev), m, 259.5, LY, z);
}
const slot = (w, h) => { const s = new T.Shape(), r = w / 2; s.absarc(0, h / 2 - r, r, 0, Math.PI, false); s.absarc(0, -h / 2 + r, r, Math.PI, TAU, false); s.closePath(); return s; };

mesh(new T.PlaneGeometry(W + 40, H + 20), M.RECESS, 259.5, 540, .5);
ROWS.forEach(([y0, y1, o, cuts], n) => { for (const s of [-1, 1]) {
  const e = s * o, list = [e, ...cuts.map((c) => c + (n > 8 ? 0 : jit(16))), PILLAR];
  for (let i = 1; i < list.length; i++) { const a = X(s, list[i - 1]), b = X(s, list[i]); stone(Math.min(a, b), y0, Math.max(a, b), y1, M.BLOCK, 4 + (n > 8 ? 0 : jit(4)), 7, n > 8); }
} });
for (const s of [-1, 1]) {
  for (let k = 0; k < 9; k++) { const a = X(s, PILLAR), b = X(s, 262); stone(Math.min(a, b), k * 120, Math.max(a, b), k * 120 + 120, M.BRICK, 9, 7, k > 7); }  // słup zewnętrzny
  // żelazna sztaba z gałką przy szwie: z niej strzelają łuki
  for (const y of [134, 906]) { bar(Math.min(X(s, 30), X(s, 250)), y - 11, Math.max(X(s, 30), X(s, 250)), y + 11, 21, 6, M.STEEL, 3);
    for (const d of [60, 190, 238]) rivet(X(s, d), y, 32, 5);
    mesh(cyl(9, 9, 18, 24), M.STEEL, X(s, 28), y, 30).rotation.z = Math.PI / 2; mesh(ball(12), M.STEEL, X(s, 18), y, 34); }
  // żłób wykuty w kamieniu
  const gx = X(s, GR.x), gy = (GR.y0 + GR.y1) / 2, gh = GR.y1 - GR.y0, rim = slot(GR.w + 28, gh + 28); rim.holes.push(new T.Path(slot(GR.w + 2, gh + 2).getPoints(24).reverse()));
  mesh(ext(rim, 9, 4), M.BRICK, gx, gy, 16); mesh(new T.ShapeGeometry(slot(GR.w + 4, gh + 4), 24), M.ECTO, gx, gy, 21, scene, 3);
  glass(cyl(GR.w / 2, GR.w / 2, gh, 40), 3, gx, gy, 2);
}
// ================= ZAMEK: kamienny pierścień, w środku szklane oko =================
mesh(new T.CircleGeometry(150, 120), M.RECESS, 259.5, LY, 17);
mesh(new T.TorusGeometry(150, 3.4, 12, 200), M.DARK, 259.5, LY, 20);
for (let k = 0; k < 8; k++) { const a = k * 45; wedge(113, 148, a + 1, a + 26.5, 9, 4, M.BLOCK, 19); wedge(115, 145, a + 28.5, a + 44, 6, 4, M.BRICK, 18); }
mesh(ringG(111, 106, 3, .5), M.GLOW, 259.5, LY, 19).userData.o = 2;
mesh(ringG(70, 57, 12, 4), M.BRICK, 259.5, LY, 30);
mesh(new T.CircleGeometry(58, 70), M.ECTO, 259.5, LY, 30, scene, 3); { const b = glass(ball(57), 3, 259.5, LY, 36); b.scale.z = .5; }
// kamienne koło zamka (osobny sprite): osiem grubych zębów, trzy wyżłobienia
const gear = group(259.5, LY, 40);
{ const n = 8, s = new T.Shape(), st = TAU / n, r = () => jit(2.4);
  for (let i = 0; i < n; i++) for (const [f, q] of [[-.5, 90], [-.31, 90], [-.24, 103], [0, 104], [.24, 103], [.31, 90]]) { const a = (i + f) * st, R = q + r(); s[i || f > -.5 ? 'lineTo' : 'moveTo'](Math.cos(a) * R, Math.sin(a) * R); }
  s.closePath(); const h = new T.Path(); h.absarc(0, 0, 73, 0, TAU, true); s.holes.push(h);
  mesh(ext(s, 8, 4), M.BLOCK, 0, 0, 0, gear);
  for (let k = 0; k < 4; k++) { const a = (k + .5) * TAU / 4; rivet(Math.sin(a) * 83, Math.cos(a) * 83, 12, 5.5, gear); } }

const shot = () => r.domElement.toDataURL('image/png');
function pass(kind) {
  scene.traverse((q) => { if (!q.isMesh) return; const gl = !!q.userData.glass; q.layers.set(gl === (kind === 'g') ? 0 : 1); q.material = kind === 'z' ? matZ : kind === 'i' ? matI(q.userData.m, q.userData.o) : matN; });
  r.render(scene, cam); return shot();
}
window.api = {
  shots: () => ['door', 'gear'],
  render: (n) => { scene.children.forEach((c) => { c.visible = (c === gear) === (n === 'gear'); }); return { n: pass('n'), i: pass('i'), z: pass('z'), g: pass('g') }; },
  data: () => ({ SEAM }),
};
window.ready = 1;
