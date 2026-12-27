// Wrota przejścia panel przygotowań <-> panel bojowy (27.12.2026). Jednostka = px panelu 519x1080 (y w dół -> -y), kamera na wprost.
// Klocki wspólne z ../panel_bojowy_a/scene.js; farba i podział na skrzydła: pack.py.
import * as T from 'three';
const W = 519, H = 1080, S = 2, CX = 259, CY = 405, TAU = Math.PI * 2;
const M = { STEEL: 1, DARK: 2, CABLE: 3, RED: 4, GLOW: 5, CORE: 6, CERAM: 7, RECESS: 8, COPPER: 10, BRASS: 11, ENAMEL: 12, ECTO: 13 };
const rnd = (s) => () => { s = (s * 16807) % 2147483647; return s / 2147483647; };

const r = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.OrthographicCamera(0, W, 0, -H, 0, 200); cam.position.z = 200;
const scene = new T.Scene(), arcs = new T.Scene();
const matN = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying vec3 n;void main(){n=normalMatrix*normal;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec3 n;void main(){vec3 m=normalize(n);if(!gl_FrontFacing)m=-m;gl_FragColor=vec4(m*.5+.5,1.);}' });
const matZ = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=-p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: 'varying float z;void main(){float d=clamp((200.-z)/200.,0.,1.);gl_FragColor=vec4(d,0.,0.,1.);}' });
const ids = new Map();
const matI = (m, o) => { const k = m * 256 + o; if (!ids.has(k)) ids.set(k, new T.ShaderMaterial({ side: T.DoubleSide,
  uniforms: { c: { value: new T.Vector2(m * 16 / 255, o / 255) } }, vertexShader: 'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'uniform vec2 c;void main(){gl_FragColor=vec4(c,0.,1.);}' })); return ids.get(k); };
let oid = 20;  // 1..19: świecące obiekty (2 – szczelina okna bębnów, 3/4 – zbiorniki, 5 – kolektor)
const mesh = (g, m, x, y, z, par = scene, o = 0) => { const q = new T.Mesh(g, matN); q.userData = { m, o: o || oid++ % 230 + 20 }; q.position.set(x, -y, z); par.add(q); return q; };
const glass = (g, o, x, y, z, par = scene) => { const q = mesh(g, 9, x, y, z, par, o); q.userData.glass = 1; return q; };
const group = (x, y, z = 0, par = scene) => { const g = new T.Group(); g.position.set(x, -y, z); par.add(g); return g; };

// --- klocki ---
const ext = (s, d, bev = 2) => new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 2, curveSegments: 72 });
const poly = (pts) => new T.Shape(pts.map(([x, y]) => new T.Vector2(x, -y)));
const plate = (pts, d, bev = 2) => ext(poly(pts), d, bev);
const cham = (w, h, c) => { w /= 2; h /= 2; return [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]; };
const holed = (out, inn, d, bev = 2) => { const s = poly(out); s.holes.push(new T.Path(inn.map(([x, y]) => new T.Vector2(x, -y)))); return ext(s, d, bev); };
const ringG = (r1, r0, d, bev = 2) => { const s = new T.Shape(); s.absarc(0, 0, r1, 0, TAU); const h = new T.Path(); h.absarc(0, 0, r0, 0, TAU, true); s.holes.push(h);
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 2, curveSegments: 220 }); };
const lathe = (p, n = 40) => new T.LatheGeometry(p.map(([a, b]) => new T.Vector2(a, -b)), n);
const cyl = (a, b, h, n = 28) => new T.CylinderGeometry(a, b, h, n);
const ball = (R) => new T.SphereGeometry(R, 24, 16);
const rivet = (x, y, z, rr, par = scene, m = M.STEEL) => { const q = mesh(new T.SphereGeometry(rr, 14, 10), m, x, y, z, par); q.scale.z = .7; return q; };
const hexbolt = (x, y, z, rr, par = scene, m = M.STEEL) => { const q = mesh(cyl(rr * .82, rr, 5, 6), m, x, y, z, par); q.rotation.x = Math.PI / 2; return q; };
const screw = (x, y, z, rr, a, par = scene, m = M.BRASS) => { rivet(x, y, z, rr, par, m); const q = mesh(new T.BoxGeometry(rr * 1.7, 1.1, 1.5), M.CABLE, x, y, z + rr * .62, par); q.rotation.z = a; };
const bar = (x0, y0, x1, y1, z, d, m = M.STEEL, b = 2, par = scene, o = 0) => mesh(plate(cham(x1 - x0, y1 - y0, 1.5), d, b), m, (x0 + x1) / 2, (y0 + y1) / 2, z, par, o);
function hose(pts, rr, m = M.CABLE, rib = 6, par = scene, flat = 0) {  // wąż z karbem (rib 0 – gładka rura)
  const c = new T.CatmullRomCurve3(pts.map(([x, y, z]) => new T.Vector3(x, -y, z)), false, 'centripetal');
  const L = c.getLength(), n = Math.ceil(L / 1.25), k = 16, P = [], I = [], fr = c.computeFrenetFrames(n, false);
  for (let i = 0; i <= n; i++) { const p = c.getPointAt(i / n), q = rr * (rib && (i / n * L % rib) / rib < .3 ? .86 : 1.02);
    for (let j = 0; j < k; j++) { const a = j / k * TAU, v = fr.normals[i].clone().multiplyScalar(Math.cos(a)).addScaledVector(fr.binormals[i], Math.sin(a)); P.push(p.x + v.x * q, p.y + v.y * q, p.z + v.z * q); } }
  for (let i = 0; i < n; i++) for (let j = 0; j < k; j++) { const a = i * k + j, b = i * k + (j + 1) % k; I.push(a, b, a + k, b, b + k, a + k); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setIndex(I); g.computeVertexNormals();
  const q = mesh(g, m, 0, 0, 0, par); q.position.set(0, 0, 0); q.userData.curve = c; return q;
}
function clampOn(h, u, rr, m = M.BRASS) {
  const p = h.userData.curve.getPointAt(u), t = h.userData.curve.getTangentAt(u), g = group(p.x, -p.y, p.z);
  g.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), t); mesh(lathe([[0, -5], [rr * 1.2, -5], [rr * 1.35, -4], [rr * 1.35, 4], [rr * 1.2, 5], [0, 5]], 24), m, 0, 0, 0, g);
}
function gearG(n, mod, d, spokes = 5, hub = .28) {  // koło zębate: n zębów, moduł mod (promień podziałowy = mod*n/2)
  const R = mod * n / 2, ro = R + mod * .85, ri = R - mod * .95, s = new T.Shape(), st = TAU / n;
  for (let i = 0; i < n; i++) for (const [f, q] of [[-.5, ri], [-.27, ri], [-.15, ro], [.15, ro], [.27, ri]]) { const a = (i + f) * st; s[i || f > -.5 ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
  s.closePath();
  if (spokes) for (let k = 0; k < spokes; k++) { const a0 = k / spokes * TAU, w = TAU / spokes, r1 = ri - mod * 1.1, r0 = R * (hub + .1), h = new T.Path(), e1 = 2.4 / r1, e0 = 2.4 / r0;
    if (r1 - r0 < 3) break; h.absarc(0, 0, r1, a0 + e1, a0 + w - e1, false); h.absarc(0, 0, r0, a0 + w - e0, a0 + e0, true); h.closePath(); s.holes.push(h); }
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: 1, bevelSize: 1, bevelOffset: -1, bevelSegments: 1, curveSegments: 10 });
}

const X = (s, d) => 259.5 + s * d, LY = 405;
// szew: [y, odchylenie w prawo]; prosto przy zamku, elektrodach i na dole (dół 960..1080 powtarza się co 120 px)
const TEETH = [[40, 12], [88, -12], [180, 12], [224, -12], [592, 12], [642, -12], [692, 12], [742, -12], [792, 12], [842, -12]];
const SEAM = [[0, 0], ...TEETH.flatMap(([y, o]) => [[y - 20, 0], [y - 13, o], [y + 13, o], [y + 20, 0]]), [1080, 0]];
const strip = (s, d0, d1) => { const a = SEAM.map(([y, o]) => [259.5 + o + s * d0, y]), b = SEAM.map(([y, o]) => [259.5 + (d1 > 60 ? 0 : o) + s * d1, y]).reverse(); return a.concat(b); };
const H1 = (g) => { g.rotation.z = Math.PI / 2; return g; };

for (const s of [-1, 1]) {
  mesh(plate(strip(s, 1, 262), 8, 1.5), M.DARK, 0, 0, 0);
  mesh(plate(strip(s, 2.5, 17), 7, 2), M.BRASS, 0, 0, 9);                       // zębata listwa szwu
  mesh(plate(strip(s, 21, 24), 3, 1), M.STEEL, 0, 0, 9);
  for (const [y, o] of TEETH) rivet(X(s, 10) + o, y, 18, 2.6, scene, M.STEEL);
  for (let k = 0; k < 4; k++) rivet(X(s, 10), 975 + k * 30, 18, 2.6, scene, M.STEEL);
  // słup zewnętrzny i belki
  bar(Math.min(X(s, 228), X(s, 258)), -6, Math.max(X(s, 228), X(s, 258)), 1086, 8, 9, M.STEEL, 3);
  for (let k = 0; k < 18; k++) rivet(X(s, 243), 15 + k * 60, 20, 3.4);
  for (const [y, h] of [[2, 20], [246, 22], [548, 22], [938, 22]]) { bar(Math.min(X(s, 20), X(s, 226)), y, Math.max(X(s, 20), X(s, 226)), y + h, 9, 9, M.STEEL, 2.5);
    for (let k = 0; k < 6; k++) rivet(X(s, 42 + k * 34), y + h / 2, 20, 2.8, scene, k % 5 ? M.STEEL : M.BRASS); }
  // --- pole górne: leżąca cewka Tesli celuje kulą w szew ---
  mesh(new T.PlaneGeometry(196, 216), M.RECESS, X(s, 126), 134, 9.2);
  mesh(holed([[X(s, 24), 26], [X(s, 224), 26], [X(s, 224), 242], [X(s, 24), 242]], [[X(s, 34), 36], [X(s, 214), 36], [X(s, 214), 232], [X(s, 34), 232]], 6, 1.5), M.STEEL, 0, 0, 9);
  for (const y of [64, 204]) { const h = hose([[X(s, 34), y, 14], [X(s, 90), y + (y < 100 ? 6 : -6), 18], [X(s, 150), y, 18], [X(s, 214), y, 14]], 6.5, M.COPPER, 0); for (const u of [.04, .5, .96]) clampOn(h, u, 6.5); }
  for (let k = 0; k < 5; k++) for (const y of [92, 176]) bar(Math.min(X(s, 120 + k * 18), X(s, 130 + k * 18)), y - 8, Math.max(X(s, 120 + k * 18), X(s, 130 + k * 18)), y + 8, 9, 3, M.DARK, 1);
  const c = group(X(s, 0), 134, 44); c.rotation.z = -s * Math.PI / 2;            // +y grupy = w stronę słupa
  mesh(lathe([[0, -222], [32, -222], [32, -210], [26, -206], [26, -198], [0, -198]]), M.STEEL, 0, 0, 0, c);
  for (let k = 0; k < 3; k++) { const q = mesh(new T.TorusGeometry(29, 3.6, 12, 50), M.COPPER, 0, 190 - k * 9, 0, c); q.rotation.x = Math.PI / 2; }
  mesh(lathe([[0, -200], ...Array.from({ length: 28 * 2 }, (_, i) => [i % 2 ? 20 : 17.6, -200 + i * 2.1]), [0, -84]], 44), M.COPPER, 0, 0, 0, c);
  mesh(lathe([[0, -152], [22, -152], [22, -144], [0, -144]]), M.BRASS, 0, 0, 0, c);
  mesh(lathe([[0, -84], [21, -84], [21, -76], [13, -72], [9, -62], [0, -62]]), M.CERAM, 0, 0, 0, c);
  mesh(new T.TorusGeometry(27, 10, 20, 60), M.STEEL, 0, 58, 0, c).rotation.x = Math.PI / 2; mesh(cyl(27, 27, 8, 40), M.STEEL, 0, 58, 0, c);
  mesh(cyl(4, 5, 26, 14), M.BRASS, 0, 36, 0, c); mesh(ball(10), M.STEEL, 0, 17, 0, c);
  // --- wyloty pary po bokach zamka ---
  mesh(plate(cham(66, 104, 10), 6), M.STEEL, X(s, 192), LY, 9); for (const [a, b] of [[-26, -45], [26, -45], [-26, 45], [26, 45]]) hexbolt(X(s, 192) + a, LY + b, 20, 4.4, scene, M.BRASS);
  for (let k = 0; k < 5; k++) { const v = mesh(new T.BoxGeometry(44, 7, 9), M.CABLE, X(s, 192), LY - 26 + k * 13, 19); v.rotation.x = .7; }
  for (const y of [296, 514]) { const h = hose([[X(s, 224), y, 14], [X(s, 186), y, 20], [X(s, 150), y + (y < LY ? 10 : -10), 20], [X(s, 124), y + (y < LY ? 24 : -24), 18]], 8, M.COPPER, 0); clampOn(h, .12, 8); clampOn(h, .62, 8); }
  // --- pole dolne: szklany walec z ektoplazmą, rura do zamka, zawór, żaluzja ---
  mesh(new T.PlaneGeometry(196, 356), M.RECESS, X(s, 126), 754, 9.2);
  mesh(holed([[X(s, 24), 574], [X(s, 224), 574], [X(s, 224), 934], [X(s, 24), 934]], [[X(s, 34), 584], [X(s, 214), 584], [X(s, 214), 924], [X(s, 34), 924]], 6, 1.5), M.STEEL, 0, 0, 9);
  const tx = X(s, 96), t = group(tx, 0, 46);
  mesh(new T.PlaneGeometry(62, 216), M.ECTO, tx, 742, 16, scene, 3); glass(cyl(32, 32, 220, 48), 3, 0, 742, 0, t);
  for (const [y, f] of [[624, 1], [860, -1]]) { mesh(lathe(f > 0 ? [[0, -24], [12, -24], [14, -14], [30, -4], [36, 4], [36, 14], [0, 14]] : [[0, -14], [36, -14], [36, -4], [30, 4], [14, 14], [12, 24], [0, 24]], 48), M.BRASS, 0, y, 0, t); }
  for (const q of [-1, 1]) mesh(cyl(2.4, 2.4, 230, 10), M.STEEL, q * 26, 742, 26, t);
  for (const y of [690, 794]) mesh(new T.TorusGeometry(33, 2.6, 10, 50), M.BRASS, 0, y, 0, t).rotation.x = Math.PI / 2;
  { const h = hose([[tx, 606, 40], [tx, 588, 40], [X(s, 100), 562, 38], [X(s, 104), 530, 34], [X(s, 92), 498, 28]], 10, M.COPPER, 0); clampOn(h, .12, 10); clampOn(h, .6, 10); }
  { const h = hose([[tx, 878, 40], [tx, 896, 40], [X(s, 116), 908, 34], [X(s, 160), 908, 26], [X(s, 214), 908, 16]], 8, M.COPPER, 0); clampOn(h, .5, 8); clampOn(h, .9, 8); }
  const w = group(X(s, 176), 640, 30); mesh(new T.TorusGeometry(19, 4, 12, 36), M.RED, 0, 0, 0, w, 251); for (let i = 0; i < 4; i++) mesh(new T.BoxGeometry(4, 38, 3), M.RED, 0, 0, -1, w, 251).rotation.z = i * Math.PI / 4; hexbolt(0, 0, 4, 5, w, M.BRASS);
  mesh(plate(cham(56, 128, 6), 5), M.STEEL, X(s, 176), 758, 9); for (let k = 0; k < 7; k++) mesh(new T.BoxGeometry(40, 8, 8), M.CABLE, X(s, 176), 716 + k * 14, 17).rotation.x = .7;
  // dolna elektroda
  const e = group(X(s, 0), 906, 50); e.rotation.z = -s * Math.PI / 2;
  mesh(lathe([[0, -66], [15, -66], [15, -58], [9, -56], [13, -50], [9, -46], [12, -41], [8, -36], [0, -34]]), M.CERAM, 0, 0, 0, e); mesh(cyl(3.4, 4.4, 16, 14), M.BRASS, 0, 28, 0, e); mesh(ball(8.5), M.STEEL, 0, 15.5, 0, e);
  // cokół: powtarzalny co 120 px
  for (let k = 0; k < 4; k++) bar(Math.min(X(s, 40), X(s, 214)), 967 + k * 30, Math.max(X(s, 40), X(s, 214)), 987 + k * 30, 9, 5, M.STEEL, 2);
}
// ================= ZAMEK =================
{
  const f = group(259.5, LY);
  mesh(ringG(152, 116, 10, 2.5), M.BRASS, 0, 0, 16, f); mesh(new T.TorusGeometry(149, 3.4, 12, 200), M.STEEL, 0, 0, 27, f);
  for (let k = 0; k < 24; k++) { const a = (k + .5) * TAU / 24; (k % 3 === 1 ? hexbolt : rivet)(Math.sin(a) * 139, Math.cos(a) * 139, 28, k % 3 === 1 ? 5 : 2.8, f, M.STEEL); }
  mesh(new T.CircleGeometry(120, 100), M.RECESS, 0, 0, 10, f);
  mesh(new T.TorusGeometry(119, 6, 14, 160), M.DARK, 0, 0, 24, f);
  for (let k = 0; k < 104; k++) { const a = (k + .5) / 104 * TAU; if (k % 13 === 6) continue; const q = group(Math.sin(a) * 119, -Math.cos(a) * 119, 24, f); q.rotation.z = -a; mesh(new T.TorusGeometry(8, 2.1, 8, 22), M.COPPER, 0, 0, 0, q).rotation.y = Math.PI / 2; }
  for (let k = 0; k < 8; k++) { const a = (k * 13 + 6.5) / 104 * TAU, q = group(Math.sin(a) * 119, -Math.cos(a) * 119, 28, f); q.rotation.z = -a; mesh(plate(cham(9, 22, 2), 8, 1.5), M.BRASS, 0, 0, 0, q); }
  mesh(ringG(70, 66, 3, .5), M.GLOW, 0, 0, 20, f).userData.o = 2;
  mesh(ringG(66, 56, 14, 2.5), M.BRASS, 0, 0, 34, f); for (let k = 0; k < 12; k++) { const a = (k + .5) * TAU / 12; rivet(Math.sin(a) * 61, Math.cos(a) * 61, 50, 2.3, f, M.STEEL); }
  mesh(new T.CircleGeometry(57, 70), M.ECTO, 0, 0, 30, f, 3); const b = glass(ball(57), 3, 0, 0, 36, f); b.scale.z = .5;
}
// koło zamka (osobny sprite): wieniec z otworem na szkło
const gear = group(259.5, LY, 40);
{ const n = 26, R = 97, s = new T.Shape(), st = TAU / n; for (let i = 0; i < n; i++) for (const [f, q] of [[-.5, 92], [-.27, 92], [-.15, 104], [.15, 104], [.27, 92]]) { const a = (i + f) * st; s[i || f > -.5 ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); }
  s.closePath(); const h = new T.Path(); h.absarc(0, 0, 73, 0, TAU, true); s.holes.push(h);
  mesh(new T.ExtrudeGeometry(s, { depth: 8, bevelEnabled: true, bevelThickness: 1.5, bevelSize: 1.5, bevelOffset: -1.5, bevelSegments: 2, curveSegments: 90 }), M.BRASS, 0, 0, 0, gear);
  mesh(ringG(90, 86, 3, .8), M.STEEL, 0, 0, 8, gear); for (let k = 0; k < 6; k++) { const a = k * TAU / 6, g = group(Math.sin(a) * 80, Math.cos(a) * 80, 9, gear); g.rotation.z = -a; hexbolt(0, 0, 3, 5, g, k % 3 ? M.STEEL : M.RED); } }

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
