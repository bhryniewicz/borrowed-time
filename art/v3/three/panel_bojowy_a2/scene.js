// Panel bojowy a, druga wersja (28.12.2026): ta sama bryła co ../panel_bojowy_a/, ale prosta – kamienny pierścień z cegieł,
// jedna duża zębatka po bokach, gładkie bańki z duchami podłączone tylko do pierścienia, dół = zwykła ściana. Farba: pack.py.
import * as T from 'three';
const W = 519, H = 1080, S = 2, CX = 259, CY = 405, TAU = Math.PI * 2;
const M = { STEEL: 1, DARK: 2, CABLE: 3, RED: 4, GLOW: 5, CORE: 6, CERAM: 7, RECESS: 8, COPPER: 10, BRASS: 11, ENAMEL: 12, ECTO: 13, BLOCK: 14, BRICK: 15 };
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
const wheels = [];  // [siatka, zęby, kierunek, faza]
function wheel(x, y, z, n, mod, dir, ph, m = M.BRASS, spokes = 5, d = 3) {
  const g = group(x, y, z); mesh(gearG(n, mod, d, spokes), m, 0, 0, 0, g); mesh(cyl(mod * n * .11, mod * n * .13, d + 5, 20), M.STEEL, 0, 0, d / 2, g).rotation.x = Math.PI / 2;
  rivet(0, 0, d + 4, Math.max(2, mod * n * .05), g); wheels.push([g, n, dir, ph]); return g;
}

// ================= PIERŚCIEŃ ZEGARA: 12 kamieni z cyfrą, między nimi 12 cegieł, cztery z lampkami =================
const J = rnd(77), jit = (k) => (J() - .5) * k;
const HOUR = 9.6, GAP = .55;  // pół kąta kamienia z cyfrą, spoina (stopnie)
function wedge(r0, r1, a0, a1, d, bev, m, z, o = 0) {  // klin muru: krzywe rogi, miękka faza
  const P = [], at = (r, a) => [Math.sin(a * Math.PI / 180) * r, -Math.cos(a * Math.PI / 180) * r], n = 7, o1 = r1 + jit(1.6), i1 = r0 + jit(1.2);
  for (let i = 0; i <= n; i++) P.push(at(o1 - (i === 0 || i === n ? 2.4 : 0), a0 + (a1 - a0) * i / n + (i === 0 ? jit(.5) : i === n ? jit(.5) : 0)));
  for (let i = n; i >= 0; i--) P.push(at(i1 + (i === 0 || i === n ? 1.4 : 0), a0 + (a1 - a0) * i / n));
  return mesh(plate(P, d, bev), m, CX, CY, z, scene, o);
}
mesh(new T.CircleGeometry(222, 96), M.RECESS, CX, CY, .5);
mesh(ringG(251, 212, 7, 1.5), M.RECESS, CX, CY, 3);                 // zaprawa
mesh(new T.TorusGeometry(251.5, 3.4, 12, 200), M.DARK, CX, CY, 8);  // żelazna obręcz
mesh(new T.TorusGeometry(214.5, 3.6, 12, 200), M.BRASS, CX, CY, 12);
for (let k = 0; k < 12; k++) {
  wedge(217, 249, k * 30 - HOUR + GAP, k * 30 + HOUR - GAP, 9, 3.6, M.BLOCK, 7, 7);
  wedge(218.5, 247, k * 30 + HOUR + GAP, k * 30 + 30 - HOUR - GAP, 6, 3.6, M.BRICK, 6);
  if ([2, 3, 8, 9].includes(k)) for (const q of [-3.7, 3.7]) {  // lampki tylko tam, gdzie nic ich nie zasłania
    const a = (k * 30 + 15 + q) * Math.PI / 180, x = CX + Math.sin(a) * 233, y = CY - Math.cos(a) * 233;
    mesh(new T.TorusGeometry(6.8, 2.1, 10, 30), M.BRASS, x, y, 15); mesh(ball(6), M.CORE, x, y, 11, scene, 8); }
}
// za szkłem: jedna duża zębatka z każdej strony i druga, ciemna, pod nią
for (const s of [-1, 1]) { wheel(CX + s * 163, 398, 5, 14, 8, s, 0, M.BRASS, 5, 4); wheel(CX + s * 150, 494, 3, 10, 8, -s, .25, M.DARK, 4, 3); }
// okno bębnów: gładkie belki, w narożach po jednej grubej łapie
mesh(new T.PlaneGeometry(312, 344), M.RECESS, CX, 405, 15);
for (const s of [-1, 1]) {
  bar(s < 0 ? 91 : 415, 246, s < 0 ? 103 : 427, 566, 16, 8, M.STEEL, 3); bar(s < 0 ? 103.5 : 410.5, 258, s < 0 ? 107.5 : 414.5, 552, 15, 3, M.GLOW, .5, scene, 2);
  for (const [y0, y1, g0, g1] of [[225, 237, 236.5, 240], [575, 587, 571.5, 575.5]]) {
    bar(CX + (s < 0 ? -150 : -3), y0, CX + (s < 0 ? 3 : 150), y1, 16, 8, M.STEEL, 3); bar(CX + (s < 0 ? -128 : 0), g0, CX + (s < 0 ? 0 : 128), g1, 15, 3, M.GLOW, .5, scene, 2); }
  for (const [y, t] of [[240, 1], [572, -1]]) { const g = group(CX + s * 150, y, 18);
    mesh(plate([[s * -30, t * -17], [s * 12, t * -17], [s * 20, t * -9], [s * 20, t * 30], [s * 6, t * 30], [s * 6, t * 4], [s * -4, t * -4], [s * -30, t * -4]], 8, 3.4), M.STEEL, 0, 0, 0, g);
    rivet(s * 8, t * -5, 12, 4.6, g); }
}
// ================= SZCZYT: izolatory na filarach, pierścień za kapturem =================
for (const s of [0, 1]) {
  const g = group(s ? 435 : 84, 0, 24);
  mesh(plate(cham(48, 12, 4), 20, 3), M.STEEL, 0, 127, -18, g);
  for (let k = 0; k < 4; k++) mesh(lathe([[0, -6], [5.4, -6], [13.5 + k * 2.4, 1], [13.5 + k * 2.4, 3.4], [5.4, 6], [0, 6]]), M.CERAM, 0, 80 + k * 12, 0, g);
  mesh(cyl(4, 5, 16, 14), M.STEEL, 0, 72, 0, g); mesh(ball(9), M.STEEL, 0, 60, 0, g);
}
{ const g = group(CX, 126, .2); mesh(new T.CircleGeometry(68, 60), M.RECESS, 0, 0, 0, g); mesh(ringG(78, 62, 2, 3.4), M.STEEL, 0, 0, 3.4, g); }

// ================= BAŃKI Z DUCHAMI =================
const TX = 47, TY0 = 636, TY1 = 772;
for (const s of [0, 1]) {
  const x = s ? W - TX : TX, g = group(x, 0, 30), xx = (v) => s ? W - v : v;
  mesh(new T.PlaneGeometry(58, TY1 - TY0), M.ECTO, 0, (TY0 + TY1) / 2, -12, g, 3 + s);
  const R = 28.5, c = 19, pr = [], md = (TY0 + TY1) / 2;                          // bańka: zaokrąglona u góry i u dołu
  for (let i = 0; i <= 10; i++) { const a = i / 10 * Math.PI / 2; pr.push([R - c + Math.sin(a) * c, TY0 + c - Math.cos(a) * c - md]); }
  for (let i = 0; i <= 10; i++) { const a = i / 10 * Math.PI / 2; pr.push([R - c + Math.cos(a) * c, TY1 - c + Math.sin(a) * c - md]); }
  glass(lathe(pr, 48), 3 + s, 0, md, 0, g);
  mesh(lathe([[0, -16], [11, -16], [15, -13], [19, -4], [26, 0], [27, 4], [27, 9], [23, 12], [0, 12]], 40), M.STEEL, 0, 630, 0, g);     // żelazna czapka
  mesh(lathe([[0, -11], [25, -11], [27, -8], [27, -3], [23, 0], [0, 0]], 40), M.STEEL, 0, 778, 0, g);
  mesh(plate(cham(74, 28, 5), 26, 4), M.BLOCK, 0, 792, -22, g);                    // kamienna stopa
  const v = hose([[x, 622, 24], [x, 604, 24], [xx(44), 588, 22], [xx(52), 568, 20], [xx(74), 548, 16]], 9, M.CABLE, 7); clampOn(v, .03, 9, M.STEEL); clampOn(v, .93, 9, M.STEEL);
}
// ================= OKIENKO CZASU I KIESZEŃ WALUTY =================
mesh(holed(cham(202, 78, 13), cham(178, 52, 7), 12, 4), M.STEEL, CX, 643, 20, scene, 60); mesh(new T.PlaneGeometry(182, 56), M.RECESS, CX, 643, 27, scene);
mesh(holed(cham(330, 118, 15), cham(306, 94, 9), 12, 4), M.STEEL, CX, 748, 8, scene, 62); mesh(new T.PlaneGeometry(316, 104), M.RECESS, CX, 748, 7);
for (const a of [-1, 1]) for (const b of [-1, 1]) rivet(CX + a * 154, 748 + b * 48, 22, 4, scene);

// --- wskazówki (osobno, pion w górę; środek obrotu = środek tarczy) ---
const hands = [group(CX, CY, 60), group(CX, CY, 60)];
{ const [h, m] = hands;
  mesh(plate([[-9, -206], [9, -206], [6, -220], [15, -230], [0, -257], [-15, -230], [-6, -220]], 6, 2.4), M.ENAMEL, 0, 0, 0, h);
  mesh(plate([[-6, -206], [6, -206], [3, -240], [0, -256], [-3, -240]], 5, 1.6), M.RED, 0, 0, 0, m); }

// --- łuki ---
const aMat = (v) => new T.MeshBasicMaterial({ color: new T.Color(v, v, v), blending: T.AdditiveBlending, transparent: true, depthTest: false });
function bolt(R, a, b, amp, w, v, forks = 1) {
  const n = Math.max(4, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / 7)), P = [[...a]], dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy); let o = 0;
  for (let i = 1; i < n; i++) { o = o * .55 + (R() - .5) * amp * 1.6; const e = Math.sin(i / n * Math.PI) ** .5; P.push([a[0] + dx * i / n - dy / L * o * e, a[1] + dy * i / n + dx / L * o * e]); }
  P.push([...b]);
  for (let i = 1; i < P.length; i++) { const [x0, y0] = P[i - 1], [x1, y1] = P[i], l = Math.hypot(x1 - x0, y1 - y0) + w * .4, q = new T.Mesh(new T.PlaneGeometry(l, w), aMat(v));
    q.position.set((x0 + x1) / 2, -(y0 + y1) / 2, 100); q.rotation.z = -Math.atan2(y1 - y0, x1 - x0); arcs.add(q);
    if (forks && R() < .16 * forks) { const an = Math.atan2(dy, dx) + (R() < .5 ? -1 : 1) * (.5 + R() * .7), f = 12 + R() * 22; bolt(R, [x1, y1], [x1 + Math.cos(an) * f, y1 + Math.sin(an) * f], amp * .6, w * .6, v * .7, 0); } }
}
const GEARS = 12, ARC = 8;
function gearsAt(u) { for (const [g, n, d, ph] of wheels) g.rotation.z = d * (u + ph) * TAU / n; }
function bigArc(k) { const R = rnd(500 + k * 41); for (const s of [0, 1]) if (k % 4 !== (s ? 3 : 1)) bolt(R, [s ? 428 : 91, 56], [s ? 268 : 250, 16], 20, 2.8, 1, 1); }
function slotArc(k) { const R = rnd(700 + k * 19); bolt(R, [105.5, 262], [105.5, 548], 5, 1.8, .9, 0); bolt(R, [412.5, 548], [412.5, 262], 5, 1.8, .9, 0); bolt(R, [132, 238], [386, 238], 4, 1.8, .9, 0); bolt(R, [132, 573.5], [386, 573.5], 4, 1.8, .9, 0); }

const shot = () => r.domElement.toDataURL('image/png');
function pass(kind) {
  if (kind === 'a') { r.render(arcs, cam); return shot(); }
  scene.traverse((q) => { if (!q.isMesh) return; const gl = !!q.userData.glass; q.layers.set(gl === (kind === 'g') ? 0 : 1); q.material = kind === 'z' ? matZ : kind === 'i' ? matI(q.userData.m, q.userData.o) : matN; });
  r.render(scene, cam); return shot();
}
const only = (list) => scene.children.forEach((c) => { c.visible = list ? list.includes(c) : !hands.includes(c); });
window.api = {
  shots: () => (new URLSearchParams(location.search).get('only') || ['f0', ...[...Array(GEARS).keys()].slice(1).map((i) => 'w' + i), ...[...Array(ARC).keys()].flatMap((i) => ['a' + i, 's' + i]), 'h0', 'h1'].join()).split(','),
  render: (n) => { const f = +n.slice(1);
    if ('as'.includes(n[0])) { arcs.clear(); ({ a: bigArc, s: slotArc })[n[0]](f); return { a: pass('a') }; }
    if (n[0] === 'h') only([[hands[0]], [hands[1]]][f]); else { only(null); gearsAt(n[0] === 'w' ? f / GEARS : 0); }
    const o = { n: pass('n'), i: pass('i'), z: pass('z') }; if (n === 'f0') o.g = pass('g'); return o; },
  data: () => ({ GEARS, ARC, M }),
};
window.ready = 1;
