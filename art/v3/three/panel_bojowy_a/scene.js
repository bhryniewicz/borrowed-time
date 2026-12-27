// Panel bojowy, wariant a „zegar i ektoplazma”. Jednostka = px panelu 519x1080 (y w dół -> -y), kamera na wprost.
// Klocki (wielokąt z fazą, toczenie, wąż, przebiegi n/i/z/g/a) jak w ../roj_25_12/bonus_volt_c/scene.js; farba: pack.py.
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
const wheels = [];  // [siatka, zęby, kierunek, faza]
function wheel(x, y, z, n, mod, dir, ph, m = M.BRASS, spokes = 5, d = 3) {
  const g = group(x, y, z); mesh(gearG(n, mod, d, spokes), m, 0, 0, 0, g); mesh(cyl(mod * n * .11, mod * n * .13, d + 5, 20), M.STEEL, 0, 0, d / 2, g).rotation.x = Math.PI / 2;
  rivet(0, 0, d + 4, Math.max(2, mod * n * .05), g); wheels.push([g, n, dir, ph]); return g;
}

// ================= TARCZA =================
{
  const f = group(CX, CY);
  mesh(new T.CircleGeometry(224, 128), M.RECESS, 0, 0, .5, f);
  mesh(ringG(247, 219, 8, 1.5), M.BRASS, 0, 0, 6, f);                                      // pole cyfr
  mesh(new T.TorusGeometry(250, 5.4, 16, 260), M.BRASS, 0, 0, 16, f);                      // obręcz zewnętrzna
  mesh(new T.TorusGeometry(243.4, 1.5, 10, 240), M.DARK, 0, 0, 16, f);
  mesh(new T.TorusGeometry(219, 3.6, 14, 240), M.BRASS, 0, 0, 17, f); mesh(new T.TorusGeometry(224.4, 1.3, 10, 240), M.DARK, 0, 0, 15.5, f);
  { const s = new T.Shape(); s.absarc(0, 0, 217, 0, TAU); const h = new T.Path(), n = 168, st = TAU / n;           // wieniec zębaty pod szkłem
    for (let i = 0; i < n; i++) for (const [q, R] of [[-.5, 209], [-.25, 209], [-.13, 203.5], [.13, 203.5], [.25, 209]]) { const a = (i + q) * st; h[i || q > -.5 ? 'lineTo' : 'moveTo'](Math.cos(a) * R, Math.sin(a) * R); }
    h.closePath(); s.holes.push(h); mesh(new T.ExtrudeGeometry(s, { depth: 3, bevelEnabled: false, curveSegments: 160 }), M.COPPER, 0, 0, 7, f); }
  for (let k = 0; k < 24; k++) { const a = (k * 15 + 7.5) * Math.PI / 180; rivet(Math.sin(a) * 250, -Math.cos(a) * 250, 20.5, 2.5, f, M.STEEL); }
  for (let k = 0; k < 12; k++) { const g = group(CX + Math.sin(k * Math.PI / 6) * 234, CY - Math.cos(k * Math.PI / 6) * 234, 14); g.rotation.z = -k * Math.PI / 6;   // emaliowane tabliczki godzin
    mesh(plate([[-15, -9], [-11, -11.5], [11, -11.5], [15, -9], [13, 9], [9, 11], [-9, 11], [-13, 9]], 2, 1), M.BRASS, 0, 0, 0, g);
    mesh(plate([[-12, -7.5], [-9, -9.3], [9, -9.3], [12, -7.5], [10.6, 7.5], [8, 8.8], [-8, 8.8], [-10.6, 7.5]], 3, 1.6), M.ENAMEL, 0, 0, 1.5, g, 7); }
  for (let k = 0; k < 60; k++) { const a = k * 6 * Math.PI / 180; if (k % 5 === 0) continue;                         // oprawki lampek
    const x = Math.sin(a) * 234, y = -Math.cos(a) * 234; mesh(new T.TorusGeometry(5.2, 1.7, 10, 24), M.BRASS, x, y, 15, f); mesh(ball(4.4), M.CORE, x, y, 13, f, 8); }
}
// zębatki za szkłem: lewy i prawy odcinek (obrót o jeden ząb = pełna pętla)
for (const s of [-1, 1]) {
  const X = (d) => CX + s * d;
  wheel(X(192), 405, 7, 16, 4.2, s, 0, M.BRASS, 5); wheel(X(178), 337, 7, 17, 4.2, -s, .5, M.COPPER, 5); wheel(X(176), 474, 7, 17.0, 4.2, -s, .2, M.STEEL, 4);
  wheel(X(203), 369, 13, 8, 3.4, -s, .3, M.STEEL, 0); wheel(X(200), 442, 13, 9, 3.4, -s, .1, M.BRASS, 0);
  wheel(X(166), 283, 4, 14, 4, s, .4, M.STEEL, 4); wheel(X(164), 528, 4, 14, 4, s, .4, M.BRASS, 4); wheel(X(166), 405, 2, 26, 4.4, -s, 0, M.DARK, 6, 2);
  // góra i dół okna: drobna przekładnia, śruby osi
  wheel(X(96), 211, 7, 11, 3.2, s, .2, M.BRASS, 4); wheel(X(126), 222, 4, 9, 3.2, -s, 0, M.STEEL, 0); wheel(X(62), 216, 4, 10, 3.2, -s, 0, M.COPPER, 4);
  wheel(X(104), 596, 6, 12, 3.2, s, 0, M.COPPER, 4); wheel(X(132), 588, 4, 9, 3.2, -s, .3, M.STEEL, 0);
}
// okno bębnów: belki ze szczeliną prądu, łapy w narożach trzymają je na obręczy
mesh(new T.PlaneGeometry(312, 344), M.RECESS, CX, 405, 15);
for (const s of [-1, 1]) {
  bar(s < 0 ? 92 : 415, 262, s < 0 ? 103 : 426, 548, 16, 8, M.STEEL, 2); bar(s < 0 ? 103.5 : 410.5, 258, s < 0 ? 107.5 : 414.5, 552, 15, 3, M.GLOW, .5, scene, 2);
  for (let k = 0; k < 8; k++) rivet(CX + s * 161.5, 275 + k * 37, 27, 2.3);
  bar(CX + (s < 0 ? -124 : 1), 226, CX + (s < 0 ? -1 : 124), 236, 16, 8, M.STEEL, 2); bar(CX + (s < 0 ? -128 : 0), 236.5, CX + (s < 0 ? 0 : 128), 240, 15, 3, M.GLOW, .5, scene, 2);
  bar(CX + (s < 0 ? -124 : 1), 576, CX + (s < 0 ? -1 : 124), 587, 16, 8, M.STEEL, 2); bar(CX + (s < 0 ? -128 : 0), 571.5, CX + (s < 0 ? 0 : 128), 575.5, 15, 3, M.GLOW, .5, scene, 2);
  for (let k = 0; k < 4; k++) { rivet(CX + s * (16 + k * 32), 231, 27, 2.3); rivet(CX + s * (16 + k * 32), 581.5, 27, 2.3); }
  for (const [y, t] of [[240, 1], [572, -1]]) { const g = group(CX + s * 150, y, 18);  // łapa
    mesh(plate([[s * -26, t * -15], [s * -8, t * -15], [s * 2, t * -23], [s * 14, t * -14], [s * 21, t * -2], [s * 17, t * 8], [s * 17, t * 24], [s * 7, t * 24], [s * 6, t * 6], [s * -6, t * -4], [s * -26, t * -5]], 7, 2), M.STEEL, 0, 0, 0, g);
    hexbolt(s * 7, t * -9, 12, 5, g, M.BRASS); rivet(s * -17, t * -10, 10, 2.4, g); rivet(s * 12, t * 16, 10, 2.4, g); }
}

// ================= CEWKI TESLI =================
for (const s of [0, 1]) {
  const x = s ? W - 64 : 64, g = group(x, 0, 24);
  mesh(plate(cham(74, 13, 3), 26), M.STEEL, 0, 208, -22, g); mesh(plate(cham(62, 9, 3), 26), M.DARK, 0, 197.5, -20, g); for (const q of [-28, 28]) hexbolt(q, 208, 9, 4.6, g, M.BRASS);
  mesh(lathe([[0, 0], [25, 0], [25, 4], [20, 6], [20, 11], [0, 11]]), M.CERAM, 0, 183, 0, g);
  for (let k = 0; k < 3; k++) { const q = mesh(new T.TorusGeometry(27, 3.3, 12, 50), M.COPPER, 0, 190 - k * 8.2, 0, g); q.rotation.x = Math.PI / 2 - .1; }       // uzwojenie pierwotne
  for (const q of [-1, 1]) mesh(cyl(2, 2, 26, 10), M.CERAM, q * 21, 181, 21, g);
  mesh(lathe([[0, 0], ...Array.from({ length: 23 * 2 }, (_, i) => [i % 2 ? 15.6 : 13.6, i * 1.85 + 1]), [0, 87]], 44), M.COPPER, 0, 92, 0, g);                       // uzwojenie wtórne
  mesh(lathe([[0, 0], [17.5, 0], [17.5, 5], [0, 5]]), M.BRASS, 0, 130, 0, g);
  mesh(lathe([[0, 0], [8, 0], [14, 4], [17.5, 5], [17.5, 9], [0, 9]]), M.CERAM, 0, 84, 0, g);
  const t = mesh(new T.TorusGeometry(24, 9.5, 20, 60), M.STEEL, 0, 75, 0, g); t.rotation.x = Math.PI / 2; mesh(cyl(24, 24, 7, 40), M.STEEL, 0, 75, 0, g);           // toroid
  mesh(new T.TorusGeometry(24.5, 1.2, 8, 60), M.DARK, 0, 75, 9.5, g).rotation.x = Math.PI / 2;
  mesh(cyl(3.4, 4.6, 12, 14), M.BRASS, 0, 62, 0, g); mesh(ball(8), M.STEEL, 0, 52, 0, g);
  // kabel z podstawy cewki na obręcz tarczy
  const xx = (v) => s ? W - v : v;
  const h = hose([[xx(28), 206, 14], [xx(14), 212, 18], [xx(9), 236, 16], [xx(20), 262, 18], [xx(37), 283, 20]], 5, M.CABLE, 5); clampOn(h, .05, 5); clampOn(h, .95, 5);
}
// halo za kapturem: cewka toroidalna, u góry iskiernik
{
  const g = group(CX, 126, 10); mesh(new T.CircleGeometry(76, 60), M.RECESS, 0, 0, -8, g);
  mesh(new T.TorusGeometry(79, 9, 16, 120, 4.2), M.DARK, 0, 0, 2, g).rotation.z = Math.PI / 2 - 2.1;
  for (let k = 0; k < 66; k++) { const a = -2.06 + k / 65 * 4.12; if (k % 11 === 5) continue; const q = group(Math.sin(a) * 79, -Math.cos(a) * 79, 2, g); q.rotation.z = -a; mesh(new T.TorusGeometry(10.4, 2.3, 10, 26), M.COPPER, 0, 0, 0, q, 40 + k % 2).rotation.y = Math.PI / 2; }
  for (let k = 0; k < 6; k++) { const a = -2.06 + (k * 11 + 5) / 65 * 4.12, q = group(Math.sin(a) * 79, -Math.cos(a) * 79, 2, g); q.rotation.z = -a; mesh(plate(cham(9, 27, 2), 10, 1.5), M.BRASS, 0, 0, 4, q); rivet(0, -8, 16, 2.2, q); rivet(0, 8, 16, 2.2, q); }
  mesh(new T.TorusGeometry(64, 2.6, 10, 90, 4.2), M.BRASS, 0, 0, 4, g).rotation.z = Math.PI / 2 - 2.1;
  const e = group(CX, 0, 26); for (let k = 0; k < 3; k++) mesh(lathe([[0, -4], [6 + k * 1.4, -4], [10 + k * 2, 1.6], [10 + k * 2, 3], [6 + k * 1.4, 4], [0, 4]]), M.CERAM, 0, 31 + k * 8, 0, e);
  mesh(cyl(3, 4, 10, 12), M.BRASS, 0, 25, 0, e); mesh(ball(8.5), M.STEEL, 0, 15, 0, e); mesh(new T.TorusGeometry(8.6, 1.4, 8, 30), M.BRASS, 0, 16, 0, e).rotation.x = Math.PI / 2;
}

// ================= ZBIORNIKI EKTOPLAZMY =================
const TX = 47, TY0 = 638, TY1 = 768;
for (const s of [0, 1]) {
  const x = s ? W - TX : TX, g = group(x, 0, 30), xx = (v) => s ? W - v : v;
  mesh(plate(cham(82, 214, 8), 5), M.DARK, 0, 703, -28, g); for (const [a, b] of [[-35, 604], [35, 604], [-35, 802], [35, 802]]) rivet(a, b, -20, 2.8, g);
  mesh(new T.PlaneGeometry(56, TY1 - TY0 + 6), M.ECTO, 0, (TY0 + TY1) / 2, -12, g, 3 + s);
  glass(cyl(28, 28, TY1 - TY0, 44), 3 + s, 0, (TY0 + TY1) / 2, 0, g);
  // pokrywa i stopa z mosiądzu
  mesh(lathe([[0, -23], [8, -23], [10, -20], [22, -14], [29, -9], [31, -6], [31, 1], [34, 3], [34, 9], [30, 10], [0, 10]], 50), M.BRASS, 0, 628, 0, g);
  mesh(lathe([[0, -10], [30, -10], [34, -9], [34, -3], [31, -1], [31, 9], [27, 14], [0, 14]], 50), M.BRASS, 0, 778, 0, g);
  for (let k = -2; k <= 2; k++) { const a = k * .62; hexbolt(Math.sin(a) * 32, 634, Math.cos(a) * 32 - 1, 3.2, g); hexbolt(Math.sin(a) * 32, 772, Math.cos(a) * 32 - 1, 3.2, g); }
  for (const a of [-1.2, 1.2]) mesh(cyl(2, 2, TY1 - TY0, 10), M.STEEL, Math.sin(a) * 31.5, (TY0 + TY1) / 2, Math.cos(a) * 31, g);
  mesh(lathe([[28.4, -3], [30.4, -3], [30.4, 3], [28.4, 3]], 50), M.BRASS, 0, 703, 0, g);
  // zawór i króciec do tarczy
  const v = hose([[x, 610, 26], [x, 592, 26], [xx(52), 576, 22], [xx(74), 566, 18], [xx(92), 566, 16]], 6.5, M.COPPER, 0); clampOn(v, .04, 6.5); clampOn(v, .42, 6.5); clampOn(v, .93, 6.5);
  const w = group(xx(24), 590, 34); mesh(new T.TorusGeometry(10, 2.6, 12, 28), M.RED, 0, 0, 0, w, 251); for (let i = 0; i < 4; i++) { const b = mesh(new T.BoxGeometry(2.6, 20, 2.4), M.RED, 0, 0, -1, w, 251); b.rotation.z = i * Math.PI / 4; } hexbolt(0, 0, 2, 3.4, w, M.BRASS);
  mesh(cyl(3.6, 3.6, 24, 14), M.STEEL, xx(36), 590, 24).rotation.z = Math.PI / 2;
  // zejście do kolektora
  const d = hose([[x, 786, 28], [x, 806, 28], [xx(44), 822, 24]], 8, M.COPPER, 0); clampOn(d, .5, 8);
  // skala napełnienia
  for (let k = 0; k < 9; k++) mesh(new T.BoxGeometry(k % 4 ? 5 : 9, 1.6, 2), M.ENAMEL, xx(TX + 38) - (s ? -1 : 1) * 0, 646 + k * 14.2, 8, scene, 9);
}
// ================= ZEGAR CYFROWY I KIESZEŃ ZASOBÓW =================
mesh(holed(cham(204, 78, 12), cham(178, 52, 7), 12, 3), M.BRASS, CX, 643, 20, scene, 60); mesh(new T.PlaneGeometry(182, 56), M.RECESS, CX, 643, 27, scene);
mesh(holed(cham(186, 60, 9), cham(178, 52, 7), 4, 1), M.DARK, CX, 643, 30, scene, 61);
for (const [a, b] of [[-94, -29], [94, -29], [-94, 29], [94, 29]]) screw(CX + a, 643 + b, 36, 3.6, a * b);
for (const s of [-1, 1]) { mesh(plate(cham(12, 34, 3), 6), M.STEEL, CX + s * 107, 643, 18); for (const q of [-10, 10]) rivet(CX + s * 107, 643 + q, 27, 2.4); }
bar(188, 676, 330, 698, 16, 6, M.STEEL, 2);
mesh(holed(cham(330, 118, 13), cham(308, 96, 8), 12, 3), M.STEEL, CX, 748, 8, scene, 62); mesh(new T.PlaneGeometry(316, 104), M.RECESS, CX, 748, 7);
mesh(holed(cham(314, 102, 9), cham(308, 96, 8), 3, 1), M.BRASS, CX, 748, 19, scene, 63);
for (const x of [209.5, 310.5]) bar(x - 2, 702, x + 2, 794, 8, 4, M.STEEL, 1);
for (const a of [-1, 1]) for (const b of [-1, 1]) hexbolt(CX + a * 156, 748 + b * 50, 24, 4.6, scene, M.BRASS);
for (let k = -4; k <= 4; k++) rivet(CX + k * 32, 801.5, 23, 2.2);

// ================= KOMORY ZAKLĘĆ =================
{
  mesh(plate([[3, 818], [516, 818], [516, 974], [3, 974]], 5, 2), M.DARK, 0, 0, 0);
  bar(1, 813, 518, 822, 6, 14, M.STEEL, 2.5); bar(1, 836, 518, 841, 6, 10, M.STEEL, 1.5);
  for (const [y, b] of [[964, 975], [1044, 1052]]) bar(1, y, 518, b, 4, 16, M.STEEL, 2.5);
  for (let k = 0; k < 16; k++) rivet(16 + k * 32.5, 969.5, 22, 2.5);
  // kolektor: szklana rura z ektoplazmą, mosiężne złączki nad każdą komorą
  { const q = mesh(new T.PlaneGeometry(500, 11), M.ECTO, CX, 829, 18, scene, 5); q; const c = glass(cyl(6.6, 6.6, 506, 24), 5, CX, 829, 26); c.rotation.z = Math.PI / 2; }
  for (let k = 0; k < 7; k++) {
    const x = 64 + k * 65, g = group(x, 829, 26);
    const c = mesh(lathe([[0, -11], [8, -11], [8, -8], [9.6, -7], [9.6, 7], [8, 8], [8, 11], [0, 11]], 30), M.BRASS, 0, 0, 0, g); c.rotation.z = Math.PI / 2;
    mesh(cyl(5, 6.5, 16, 20), M.BRASS, 0, 12, -2, g); hexbolt(0, 0, 9, 4, g);
    // rama komory: okienko z łukiem
    const arch = (w, top, bot, R) => { const s = new T.Shape(); s.moveTo(-w, -bot); s.lineTo(w, -bot); s.lineTo(w, -top); s.absarc(0, -top, w, 0, Math.PI, false); s.lineTo(-w, -bot); return s; };
    const o = arch(30.5, 878, 960), hol = arch(25.5, 878, 938); o.holes.push(new T.Path(hol.getPoints(24).reverse()));
    const f = mesh(ext(o, 9, 2), M.STEEL, x, 0, 6, scene, 70 + k); f.position.y = 0;
    const i1 = arch(26.8, 878, 939), i2 = arch(24, 878, 936); i1.holes.push(new T.Path(i2.getPoints(24).reverse())); mesh(ext(i1, 3, 1), M.BRASS, x, 0, 13, scene, 90 + k).position.y = 0;
    const rc = mesh(new T.ShapeGeometry(arch(26, 878, 939), 24), M.RECESS, x, 0, 6); rc.position.y = 0;
    bar(x - 23, 943, x + 23, 957, 15, 3, M.BRASS, 1.2); mesh(new T.PlaneGeometry(41, 9), M.RECESS, x, 950, 20.5);
    for (const q of [-26.8, 26.8]) rivet(x + q, 950, 18, 1.9);
    if (k < 6) { mesh(cyl(2.6, 2.6, 112, 12), M.COPPER, x + 32.5, 905, 16); for (const y of [856, 905, 950]) mesh(lathe([[0, -3], [4.4, -3], [4.4, 3], [0, 3]], 20), M.BRASS, x + 32.5, y, 16); }
  }
  // elektrody w komorach (widać przy zapaleniu i w cieniu)
  for (let k = 0; k < 7; k++) { mesh(cyl(1.7, 1.7, 12, 10), M.STEEL, 64 + k * 65, 861, 10); mesh(ball(3), M.STEEL, 64 + k * 65, 868, 10); }
}
// tabliczka z nazwą, manometry
mesh(holed(cham(316, 66, 9), cham(300, 50, 6), 10, 3), M.BRASS, CX, 1009, 6, scene, 64); mesh(new T.PlaneGeometry(306, 56), M.DARK, CX, 1009, 7);
for (const [a, b] of [[-152, -27], [152, -27], [-152, 27], [152, 27]]) screw(CX + a, 1009 + b, 22, 3.4, a + b);
for (const s of [0, 1]) {
  const x = s ? W - 50 : 50, g = group(x, 1010, 6);
  mesh(cyl(33, 33, 6, 60), M.DARK, 0, 0, 2, g).rotation.x = Math.PI / 2; mesh(new T.TorusGeometry(28, 4.6, 14, 60), M.BRASS, 0, 0, 10, g); mesh(new T.CircleGeometry(26, 50), M.ENAMEL, 0, 0, 8, g, 6);
  for (let k = 0; k < 6; k++) { const a = (k + .5) / 6 * TAU; rivet(Math.sin(a) * 28, Math.cos(a) * 28, 15, 2, g, M.STEEL); }
  const h = hose([[s ? W - 82 : 82, 1012, 8], [s ? W - 92 : 92, 1012, 12], [s ? W - 101 : 101, 1012, 10]], 5, M.COPPER, 0); clampOn(h, .5, 5);
  for (const q of [24, 76]) { const c = hose([[s ? W - q : q, 1040, 8], [s ? W - q : q, 1056, 12], [s ? W - q + 3 : q - 3, 1070, 10], [s ? W - q : q, 1100, 10]], 5.5, M.CABLE, 5); clampOn(c, .3, 5.5); }
}

// --- wskazówki (osobno, pion w górę; środek obrotu = środek tarczy) ---
const hands = [group(CX, CY, 60), group(CX, CY, 60)];
{ const [h, m] = hands;
  mesh(plate([[-13, -209], [13, -209], [15, -214], [13, -221], [-13, -221], [-15, -214]], 6, 2), M.BRASS, 0, 0, 0, h); for (const q of [-8, 8]) rivet(q, -215, 9, 2.2, h);
  mesh(plate([[-5, -216], [5, -216], [5, -222], [14, -230], [7, -240], [0, -255], [-7, -240], [-14, -230], [-5, -222]], 5, 1.6), M.ENAMEL, 0, 0, 5, h); mesh(ball(4.4), M.RED, 0, -230, 13, h);
  mesh(plate([[-6, -205], [6, -205], [7, -211], [5, -217], [-5, -217], [-7, -211]], 5, 1.6), M.STEEL, 0, 0, 0, m); mesh(plate([[-4, -212], [4, -212], [3, -240], [0, -257], [-3, -240]], 5, 1.4), M.RED, 0, 0, 5, m); rivet(0, -211, 8, 2.2, m, M.BRASS); }
const needle = group(50, 1010, 60); mesh(plate([[-2.2, 6], [2.2, 6], [1, -19], [-1, -19]], 2, .6), M.RED, 0, 0, 0, needle); rivet(0, 0, 4, 3.6, needle, M.BRASS);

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
function bigArc(k) { const R = rnd(500 + k * 41); for (const s of [0, 1]) if (k % 4 !== (s ? 3 : 1)) bolt(R, [s ? W - 72 : 72, 48], [s ? 268 : 250, 14], 20, 2.4, 1, 1.6); }
function corona(k) { const R = rnd(90 + k * 77); for (let j = 0; j < 3; j++) { const a = Math.PI * (.05 + R() * .9), l = 12 + R() * 14, q = R() < .5; const x = 64 + (q ? Math.cos(a) * 8 : (R() < .5 ? -32 : 32)), y = q ? 52 - Math.sin(a) * 8 : 75 + (R() - .5) * 8, e = q ? a : (x < 64 ? Math.PI - .2 + R() * .6 : R() * .6 - .3); bolt(R, [x, y], [x + Math.cos(e) * l, y - Math.sin(e) * l], 8, 1.5, .85, .8); } }
function slotArc(k) { const R = rnd(700 + k * 19); bolt(R, [105.5, 262], [105.5, 548], 5, 1.8, .9, 0); bolt(R, [412.5, 548], [412.5, 262], 5, 1.8, .9, 0); bolt(R, [132, 238], [386, 238], 4, 1.8, .9, 0); bolt(R, [132, 573.5], [386, 573.5], 4, 1.8, .9, 0); }

const shot = () => r.domElement.toDataURL('image/png');
function pass(kind) {
  if (kind === 'a') { r.render(arcs, cam); return shot(); }
  scene.traverse((q) => { if (!q.isMesh) return; const gl = !!q.userData.glass; q.layers.set(gl === (kind === 'g') ? 0 : 1); q.material = kind === 'z' ? matZ : kind === 'i' ? matI(q.userData.m, q.userData.o) : matN; });
  r.render(scene, cam); return shot();
}
const only = (list) => scene.children.forEach((c) => { c.visible = list ? list.includes(c) : ![...hands, needle].includes(c); });
window.api = {
  shots: () => (new URLSearchParams(location.search).get('only') || ['f0', ...[...Array(GEARS).keys()].slice(1).map((i) => 'w' + i), ...[...Array(ARC).keys()].flatMap((i) => ['a' + i, 'c' + i, 's' + i]), 'h0', 'h1', 'h2'].join()).split(','),
  render: (n) => { const f = +n.slice(1);
    if ('acs'.includes(n[0])) { arcs.clear(); ({ a: bigArc, c: corona, s: slotArc })[n[0]](f); return { a: pass('a') }; }
    if (n[0] === 'h') only([[hands[0]], [hands[1]], [needle]][f]); else { only(null); gearsAt(n[0] === 'w' ? f / GEARS : 0); }
    const o = { n: pass('n'), i: pass('i'), z: pass('z') }; if (n === 'f0') o.g = pass('g'); return o; },
  data: () => ({ GEARS, ARC, M }),
};
window.ready = 1;
