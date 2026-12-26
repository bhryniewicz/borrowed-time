// Bonus „kondensator”: stalowa rama, banki-kondensatory, grube kable. Jednostka = px panelu 519x1080 (y w dół -> -y).
// Kamera na wprost (orto); płaszczyzna z=0 to kamień zwykłej obudowy – co pod nią, obcina `far`.
// Przebiegi (bez AA, x2): n – normalne, i – materiał/obiekt, z – głębokość, g – szkło, a – łuki. Światło i farba: pack.py.
import * as T from 'three';
const W = 519, H = 1080, S = 2;
const M = { STEEL: 1, DARK: 2, CABLE: 3, RED: 4, GLOW: 5, CORE: 6, CERAM: 7, RECESS: 8 };
const rnd = (s) => () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
const cl = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const back = (u) => { u = cl(u); const c = 1.9; return 1 + (c + 1) * (u - 1) ** 3 + c * (u - 1) ** 2; };
const ease = (u) => { u = cl(u); return u * u * (3 - 2 * u); };

const r = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.OrthographicCamera(0, W, 0, -H, 0, 200); cam.position.z = 200;
const scene = new T.Scene(), arcs = new T.Scene(), glassG = [];
const matN = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying vec3 n;void main(){n=normalMatrix*normal;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'varying vec3 n;void main(){vec3 m=normalize(n);if(!gl_FrontFacing)m=-m;gl_FragColor=vec4(m*.5+.5,1.);}' });
const matZ = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=-p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: 'varying float z;void main(){float d=clamp((200.-z)/200.,0.,1.);gl_FragColor=vec4(d,0.,0.,1.);}' });
const ids = new Map();
const matI = (m, o) => { const k = m * 256 + o; if (!ids.has(k)) ids.set(k, new T.ShaderMaterial({ side: T.DoubleSide,
  uniforms: { c: { value: new T.Vector2(m * 16 / 255, o / 255) } }, vertexShader: 'void main(){gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: 'uniform vec2 c;void main(){gl_FragColor=vec4(c,0.,1.);}' })); return ids.get(k); };
let oid = 20;  // 1..12 zarezerwowane na banki (ładunek z tabeli `charge`)
const mesh = (g, m, x, y, z, par = scene, o = 0) => { const q = new T.Mesh(g, matN); q.userData = { m, o: o || oid++ % 230 + 20 };
  q.position.set(x, -y, z); par.add(q); return q; };
const group = (x, y, z = 0) => { const g = new T.Group(); g.position.set(x, -y, z); scene.add(g); return g; };

// --- klocki ---
function plate(pts, d, bev = 2) {  // wielokąt (px, y w dół) z fazą
  const s = new T.Shape(pts.map(([x, y]) => new T.Vector2(x, -y)));
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 1 });
}
const cham = (w, h, c) => { w /= 2; h /= 2; return [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]; };
const lathe = (p, n = 40) => new T.LatheGeometry(p.map(([a, b]) => new T.Vector2(a, -b)), n);
const rivet = (x, y, z, rr, par = scene) => { const q = mesh(new T.SphereGeometry(rr, 14, 10), M.STEEL, x, y, z, par); q.scale.z = .7; return q; };
const hexbolt = (x, y, z, rr, par = scene) => { const q = mesh(new T.CylinderGeometry(rr * .82, rr, 5, 6), M.STEEL, x, y, z, par); q.rotation.x = Math.PI / 2; return q; };

function valve(x, y, z, R, par = scene) {
  const g = new T.Group(); g.position.set(x, -y, z); par.add(g); const o = 251;
  mesh(new T.TorusGeometry(R, R * .27, 12, 28), M.RED, 0, 0, 0, g, o);
  for (let i = 0; i < 5; i++) { const b = mesh(new T.BoxGeometry(R * .3, R, R * .25), M.RED, Math.sin(i * 1.2566) * R * .5, -Math.cos(i * 1.2566) * R * .5, -1, g, o); b.rotation.z = -i * 1.2566; }
  hexbolt(0, 0, 2, R * .3, g); return g;
}

// Bank: `h` – wysokość szkła, rr – promień; obiekt szkła/rdzenia = numer banku (ładunek)
function jar(par, n, y, h, rr) {
  const cap = (yy, s) => { const c = mesh(lathe([[0, -9], [rr * .5, -9], [rr * .5, -5], [rr * .82, -5], [rr * .95, -3], [rr * 1.06, -3], [rr * 1.06, 3], [rr * .9, 5], [0, 5]]), M.STEEL, 0, yy, 22, par); c.scale.y = s; };
  cap(y - h / 2, 1); cap(y + h / 2, -1);
  mesh(new T.CylinderGeometry(rr * .16, rr * .16, h, 10), M.CORE, 0, y, 22, par, n);
  for (let k = 0, m = Math.round(h / 9); k < m; k++) mesh(new T.CylinderGeometry(rr * .56, rr * .56, 3.2, 24), M.CORE, 0, y - h / 2 + (k + .75) * h / (m + .5), 22, par, n);
  mesh(new T.PlaneGeometry(rr * 1.8, h), M.GLOW, 0, y, 14, par, n);
  const g = new T.Mesh(new T.CylinderGeometry(rr * .95, rr * .95, h - 4, 40), matN); g.userData = { m: 9, o: n, glass: 1 }; g.position.set(0, -y, 22); par.add(g); glassG.push(g);
  for (const sx of [-1, 1]) mesh(new T.CylinderGeometry(1.5, 1.5, h, 8), M.STEEL, sx * (rr + 2.2), y, 24, par);
  // obejma w połowie
  mesh(lathe([[rr * 1.02, -2.6], [rr * 1.09, -2.6], [rr * 1.09, 2.6], [rr * 1.02, 2.6]]), M.DARK, 0, y, 22, par);
}

function hose(pts, rr, rib = 6, par = scene) {  // gruby kabel z karbem; .userData.grow(u)
  const c = new T.CatmullRomCurve3(pts.map(([x, y, z]) => new T.Vector3(x, -y, z)), false, 'centripetal');
  const L = c.getLength(), n = Math.ceil(L / 1.25), m = 14, P = [], I = [], fr = c.computeFrenetFrames(n, false);
  for (let i = 0; i <= n; i++) { const p = c.getPointAt(i / n), s = (i / n * L % rib) / rib, q = rr * (s < .3 ? .86 : 1.02);
    for (let j = 0; j < m; j++) { const a = j / m * Math.PI * 2, v = fr.normals[i].clone().multiplyScalar(Math.cos(a)).addScaledVector(fr.binormals[i], Math.sin(a));
      P.push(p.x + v.x * q, p.y + v.y * q, p.z + v.z * q); } }
  for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const a = i * m + j, b = i * m + (j + 1) % m; I.push(a, b, a + m, b, b + m, a + m); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setIndex(I); g.computeVertexNormals();
  const q = mesh(g, M.CABLE, 0, 0, 0, par); q.position.set(0, 0, 0);
  q.userData.grow = (u) => g.setDrawRange(0, Math.floor(cl(u) * n) * m * 6); q.userData.tip = (u) => c.getPointAt(cl(u)); q.userData.curve = c; return q;
}
function clampOn(h, u, rr) {  // stalowa obejma na kablu
  const p = h.userData.curve.getPointAt(u), t = h.userData.curve.getTangentAt(u);
  const g = group(p.x, -p.y, p.z); g.quaternion.setFromUnitVectors(new T.Vector3(0, 1, 0), t);
  mesh(lathe([[0, -5], [rr * 1.2, -5], [rr * 1.3, -4], [rr * 1.3, 4], [rr * 1.2, 5], [0, 5]], 24), M.STEEL, 0, 0, 0, g); return g;
}

// --- montaż ---
const tl = [];  // (t) => void
const on = (t0, t1, f) => tl.push((t) => f((t - t0) / (t1 - t0)));
const flip = (g, t0, t1, axis = 'y', sgn = 1) => on(t0, t1, (u) => { g.visible = u > 0; g.rotation[axis] = sgn * (1 - back(u)) * Math.PI / 2; });
const charge = {}; const chargeAt = {};
const cables = [];
const cable = (pts, rr, t0, t1, clamps = [], rib = 6) => { const h = hose(pts, rr, rib); cables.push([h, t0, t1]); on(t0, t1, (u) => { h.visible = u > 0; h.userData.grow(u); });
  for (const k of clamps) { const g = clampOn(h, k, rr), a = t0 + (t1 - t0) * k; on(a, a + .1, (u) => { g.visible = u > 0; g.scale.setScalar(cl(back(u), .01, 2)); }); } return h; };

for (const s of [0, 1]) {
  const X = (x) => s ? W - x : x;
  // górna bateria (w miejscu proporca): 2 banki; dolna: 2 banki
  const up = group(X(67), 200); flip(up, .16, .38, 'y', s ? 1 : -1);
  mesh(plate(cham(50, 232, 7), 6), M.DARK, 0, 114, 1, up);
  mesh(plate(cham(46, 20, 4), 12), M.STEEL, 0, 12, 4, up); mesh(plate(cham(42, 13, 3), 12), M.STEEL, 0, 106, 4, up); mesh(plate(cham(46, 38, 9), 8), M.STEEL, 0, 208, 4, up);
  jar(up, 1 + s, 61, 62, 16.5); jar(up, 3 + s, 151, 62, 16.5);
  for (const [a, b] of [[-17, 12], [17, 12], [-17, 198], [17, 198]]) rivet(a, b, 18, 2.8, up);
  if (s) { hexbolt(0, 211, 20, 6.5, up); } else valve(0, 211, 24, 12, up);  // z prawej jest już czerwona gałka wajchy
  const lo = group(X(70), 640); flip(lo, .46, .68, 'y', s ? 1 : -1);
  mesh(plate(cham(52, 210, 7), 6), M.DARK, 0, 102, 1, lo);
  mesh(plate(cham(48, 18, 4), 12), M.STEEL, 0, 8, 4, lo); mesh(plate(cham(44, 12, 3), 12), M.STEEL, 0, 99, 4, lo); mesh(plate(cham(48, 22, 6), 12), M.STEEL, 0, 195, 4, lo);
  jar(lo, 5 + s, 54, 62, 16.5); jar(lo, 7 + s, 144, 62, 16.5);
  for (const [a, b] of [[-18, 8], [18, 8], [-18, 197], [0, 197], [18, 197]]) rivet(a, b, 18, 2.8, lo);
  // iglica: ceramiczny izolator z żebrami i stalową kulą
  const iz = group(X(84), 0); on(.02, .16, (u) => { iz.visible = u > 0; iz.scale.y = cl(back(u), .01, 2); iz.position.y = -124 * (1 - iz.scale.y); });
  for (let k = 0; k < 4; k++) mesh(lathe([[0, -5], [6 + k * 1.6, -5], [11 + k * 2, 2], [11 + k * 2, 4], [6 + k * 1.6, 5], [0, 5]]), M.CERAM, 0, 78 + k * 12, 16, iz);
  mesh(new T.SphereGeometry(8.5, 24, 16), M.STEEL, 0, 62, 16, iz); mesh(new T.CylinderGeometry(4, 5, 12, 16), M.DARK, 0, 72, 16, iz);
  // kable: łuk -> czoło głowicy -> bok muru
  cable([[X(210), 150, 26], [X(186), 176, 30], [X(150), 172, 26], [X(122), 150, 20], [X(100), 150, 24], [X(70), 166, 30], [X(44), 172, 14], [X(28), 196, 10], [X(24), 260, 9], [X(27), 360, 9], [X(24), 470, 9], [X(27), 560, 9], [X(24), 612, 9]].concat(
    s ? [[X(22), 700, 9], [X(24), 860, 9], [X(23), 940, 9], [X(23), 1000, 9], [X(23), 1090, 9]] : [[X(22), 700, 9], [X(24), 860, 9], [X(23), 940, 9], [X(23), 1000, 9], [X(23), 1090, 9]]), 7.5, .1, .84, [.035, .2, .34, .56, .74]);
  // zwoje na trzonie filaru (cewka)
  const turns = s ? 3 : 8, y0 = 442, pts = [];
  for (let k = 0; k <= turns * 16; k++) { const a = k / 16 * Math.PI * 2; pts.push([X(68) - Math.cos(a) * 20, y0 + k / 16 * 14.5, Math.sin(a) * 14 + 4]); }
  pts.unshift([X(67), 424, 10]); while (pts.at(-1)[2] < -4 || pts.at(-1)[2] > 6) pts.pop(); pts.push([X(92), pts.at(-1)[1] + 4, -14]);
  cable(pts, 6.4, .36, .58, [], 5);
  // cokół: dwa kable z dolnej baterii
  cable([[X(56), 838, 16], [X(54), 862, 20], [X(46), 890, 20], [X(41), 925, 16], [X(41), 960, 14], [X(41), 1000, 14], [X(41), 1090, 14]], 6.5, .66, .9, [.1, .62]);
  cable([[X(84), 838, 16], [X(86), 862, 20], [X(96), 890, 18], [X(99), 925, 16], [X(99), 960, 16], [X(99), 1000, 16], [X(99), 1090, 14]], 6.5, .68, .92, [.1, .62]);
  { const pk = group(X(163), 642); flip(pk, .56, .68, 'x', 1); for (const q of [-1, 1]) { mesh(plate(cham(16, 15, 4), 5, 1.5), M.STEEL, 0, q * 25.5, 2, pk); rivet(0, q * 25.5, 9, 2.6, pk); } }
  // zegar: króciec i krótki kabel od belki
  cable([[X(122), 594, 16], [X(120), 616, 20], [X(130), 640, 18], [X(158), 643, 12]], 5, .5, .64, [.85], 5);
}
// rama bębnów: belki, naroża, świecące szczeliny (widać pas wokół obudowy bębna 97..421 x 228..582)
const bar = (x0, y0, x1, y1, d, m = M.STEEL, b = 2, par = scene, o = 0) => mesh(plate(cham(x1 - x0, y1 - y0, 1.5), d, b), m, (x0 + x1) / 2, (y0 + y1) / 2, 1, par, o);
{
  const rec = mesh(new T.PlaneGeometry(324, 354), M.RECESS, 259, 405, .5); on(.3, .62, (u) => { rec.visible = u > 0; rec.scale.y = cl(u, .001); rec.position.y = -(228 + 177 * cl(u)); });
  for (const s of [-1, 1]) {
    const t = group(259, 0); on(.2, .36, (u) => { t.visible = u > 0; t.position.x = 259 + s * (1 - ease(u)) * 190; });
    const q = (a, b) => s < 0 ? [-b, -a] : [a, b];
    let [a, b] = q(0, 172); bar(a, 201, b, 218, 14, M.STEEL, 2.5, t); bar(a, 221, b, 236, 9, M.DARK, 2, t); bar(a, 217, b, 222, 3, M.GLOW, .5, t, 11);
    for (let k = 0; k < 6; k++) rivet(s * (14 + k * 25), 209.5, 16, 2.9, t);
    const v = group(259 + s * 168, 200); on(.3, .56, (u) => { v.visible = u > 0; v.scale.y = cl(ease(u), .01); });
    bar(s < 0 ? -11 : -2, 20, s < 0 ? 2 : 11, 390, 16, M.STEEL, 2.5, v); bar(s < 0 ? 2 : -7, 28, s < 0 ? 7 : -2, 382, 3, M.GLOW, .5, v, 11); bar(s < 0 ? 8 : -12, 28, s < 0 ? 12 : -8, 382, 9, M.DARK, 1, v);
    for (let k = 0; k < 9; k++) rivet(s * 4.5, 52 + k * 37.5, 18, 2.6, v);
    const d = group(259, 0); on(.54, .66, (u) => { d.visible = u > 0; d.position.x = 259 + s * (1 - ease(u)) * 190; });
    [a, b] = q(0, 172); bar(a, 588, b, 604, 14, M.STEEL, 2.5, d); bar(a, 575, b, 585, 9, M.DARK, 2, d); bar(a, 584, b, 589, 3, M.GLOW, .5, d, 11);
    for (let k = 0; k < 6; k++) rivet(s * (14 + k * 25), 596, 16, 2.9, d);
    // naroża
    for (const [y, sy, t0] of [[214, 1, .34], [591, -1, .6]]) { const g = group(259 + s * 160, y); flip(g, t0, t0 + .12, 'x', sy);
      mesh(plate([[-s * 26, -sy * 14], [s * 18, -sy * 14], [s * 18, sy * 34], [s * 8, sy * 34], [-s * 26, sy * 4]], 6, 2), M.STEEL, 0, 0, 16, g); hexbolt(s * 8, -sy * 4, 26, 5.5, g); rivet(-s * 14, -sy * 6, 25, 2.8, g); rivet(s * 13, sy * 24, 25, 2.6, g); }
  }
}
// medalion: wielka bańka z elektrodami w łuku
{
  const g = group(259, 122); on(.03, .2, (u) => { g.visible = u > 0; const e = back(u); g.scale.setScalar(cl(e, .01, 2)); g.rotation.y = (1 - cl(u)) * 2.6; });
  mesh(new T.CircleGeometry(50, 48), M.GLOW, 0, 0, 6, g, 9);
  mesh(new T.TorusGeometry(53, 6.5, 12, 64), M.STEEL, 0, 0, 14, g); mesh(new T.TorusGeometry(46, 2.4, 10, 64), M.DARK, 0, 0, 17, g);
  for (let k = 0; k < 12; k++) { const a = (k + .5) / 12 * Math.PI * 2; rivet(Math.sin(a) * 53, Math.cos(a) * 53, 20, 2.7, g); }
  for (const s of [-1, 1]) { mesh(plate(cham(15, 26, 3), 14), M.STEEL, s * 53, 6, 8, g); hexbolt(s * 53, 6, 26, 5, g); }
  // cokół z cewką i elektrody
  mesh(lathe([[0, 0], [22, 0], [26, 4], [26, 12], [0, 12]]), M.STEEL, 0, 34, 22, g);
  for (let k = 0; k < 4; k++) mesh(new T.TorusGeometry(15 - k * .8, 2.7, 10, 30), M.CABLE, 0, 32 - k * 5, 22, g).rotation.x = Math.PI / 2;
  mesh(new T.CylinderGeometry(3, 4, 14, 14), M.STEEL, 0, 11, 22, g); mesh(new T.SphereGeometry(7, 20, 14), M.STEEL, 0, 3, 22, g);
  mesh(lathe([[0, 0], [17, 0], [15, 7], [7, 9], [6, 13], [0, 13]]), M.STEEL, 0, -46, 22, g); mesh(new T.SphereGeometry(5.5, 20, 14), M.STEEL, 0, -31, 22, g);
  const b = new T.Mesh(new T.SphereGeometry(45, 48, 32), matN); b.scale.z = .5; b.position.z = 24; b.userData = { m: 9, o: 9, glass: 1 }; g.add(b); glassG.push(b);
}

// --- wajcha (osobno: drążek 44x107 i gałka 45x45) ---
const lev = new T.Group(); lev.visible = false; scene.add(lev);
const rod = new T.Group(), knob = new T.Group(); lev.add(rod, knob);
{ const a = [463.3, 516.7], b = [491.7, 408.7], L = Math.hypot(b[0] - a[0], b[1] - a[1]), g = new T.Group(); g.position.set(a[0], -a[1], 40); g.rotation.z = -Math.atan2(b[0] - a[0], a[1] - b[1]); rod.add(g);
  mesh(new T.CylinderGeometry(3.6, 4.4, L - 8, 20), M.STEEL, 0, -(L - 8) / 2, 0, g); mesh(new T.SphereGeometry(6.6, 20, 14), M.STEEL, 0, 0, 0, g);
  for (let k = 0; k < 6; k++) { const q = mesh(new T.TorusGeometry(4.6, 2.1, 10, 24), M.CABLE, 0, -26 - k * 4.6, 0, g); q.rotation.x = Math.PI / 2; }
  for (const y of [-19, -57]) mesh(lathe([[0, -3], [5.6, -3], [6.4, -2], [6.4, 2], [5.6, 3], [0, 3]]), M.STEEL, 0, y, 0, g);
  mesh(new T.SphereGeometry(17.5, 36, 26), M.RED, b[0], b[1], 60, knob); const t = mesh(new T.TorusGeometry(17.2, 2.6, 12, 40), M.STEEL, b[0], b[1], 60, knob); t.rotation.set(1.25, .26, 0); }

// --- łuki ---
const aMat = (v) => new T.MeshBasicMaterial({ color: new T.Color(v, v, v), blending: T.AdditiveBlending, transparent: true, depthTest: false });
function bolt(R, a, b, amp, w, v, forks = 1) {
  const n = Math.max(4, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / 7)), P = [[...a]];
  const dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy); let o = 0;
  for (let i = 1; i < n; i++) { o = o * .55 + (R() - .5) * amp * 1.6; const e = Math.sin(i / n * Math.PI) ** .5; P.push([a[0] + dx * i / n - dy / L * o * e, a[1] + dy * i / n + dx / L * o * e]); }
  P.push([...b]);
  for (let i = 1; i < P.length; i++) { const [x0, y0] = P[i - 1], [x1, y1] = P[i], l = Math.hypot(x1 - x0, y1 - y0) + w * .4; const q = new T.Mesh(new T.PlaneGeometry(l, w), aMat(v));
    q.position.set((x0 + x1) / 2, -(y0 + y1) / 2, 100); q.rotation.z = -Math.atan2(y1 - y0, x1 - x0); arcs.add(q);
    if (forks && R() < .16 * forks) { const an = Math.atan2(dy, dx) + (R() < .5 ? -1 : 1) * (.5 + R() * .7), f = 12 + R() * 26; bolt(R, [x1, y1], [x1 + Math.cos(an) * f, y1 + Math.sin(an) * f], amp * .6, w * .6, v * .7, 0); } }
}
const spark = (x, y, l, an, v) => { const q = new T.Mesh(new T.PlaneGeometry(l, 1.6), aMat(v)); q.position.set(x, -y, 100); q.rotation.z = an; arcs.add(q); };
const BANKS = [null, [67, 261], [452, 261], [67, 351], [452, 351], [70, 694], [449, 694], [70, 784], [449, 784]];
export const FR = 16, IDLE = 8;
const reveal = Array.from({ length: FR }, (_, i) => i < 2 ? 0 : i > 13 ? H : Math.round(H * ((i - 1) / 13) ** 1.15));
function idleArcs(k) {
  const R = rnd(900 + k * 37);
  bolt(R, [259, 91], [259, 125], 13, 2.2, 1, 1.4); if (k % 2) bolt(R, [259, 91], [259 + (R() - .5) * 74, 122 + (R() - .3) * 26], 13, 1.4, .7, 1);
}
function jarArc(k) { const R = rnd(333 + k * 71); if (k % 4 !== 3) bolt(R, [67 + (R() - .5) * 16, 236], [67 + (R() - .5) * 16, 286], 9, 1.6, .85, 0); }
function setArcs(f) {
  arcs.clear(); const R = rnd(77 + f * 131), t = f / (FR - 1);
  if (f === 0) return; if (f === FR - 1) return idleArcs(0);
  const y = reveal[f];
  if (f <= 4) for (const s of [0, 1]) { const x = s ? W - 84 : 84; bolt(R, [x, 60], [259 + (s ? 30 : -30), 100], 26, 2.6, 1, 2); }
  if (f < 14) { const yy = Math.max(y, 26); for (let k = 0; k < 2; k++) bolt(R, [0, yy + (R() - .5) * 22], [W, yy + (R() - .5) * 22], 20, k ? 2 : 3.6, k ? .75 : 1, 2.2);
    for (const x of [26, 78, 441, 493]) bolt(R, [x, Math.max(0, yy - 80)], [x + (R() - .5) * 40, yy + 40 + R() * 50], 16, 2.2, .9, 1.4);
    for (let k = 0; k < 46; k++) { const a = R() * 6.28; spark(R() * W, yy + (R() - .35) * 130, 3 + R() * 8, a, .6 + R() * .4); } }
  for (let n = 1; n <= 8; n++) { const u = (t - chargeAt[n]) / .1; if (u > -.2 && u < 1) { const [x, yb] = BANKS[n]; bolt(R, [x, yb - 40], [x + (R() - .5) * 14, yb + 40], 18, 2.4, 1, 2);
    for (let k = 0; k < 9; k++) { const a = R() * 6.28, d = 20 + R() * 34; spark(x + Math.cos(a) * d, yb + Math.sin(a) * d, 4 + R() * 7, -a, .9); } } }
  if (f >= 13) for (const s of [0, 1]) { const x = s ? W - 24 : 24; bolt(R, [x, 640], [x + (R() - .5) * 20, 1000], 16, 2, .8 - (f - 13) * .3, 1.5); }
  if (f >= 11) idleArcs(f);
}
[1, 2, 3, 4, 5, 6, 7, 8].forEach((n) => { chargeAt[n] = [0, .42, .46, .52, .56, .7, .74, .8, .84][n]; }); chargeAt[9] = .2; chargeAt[11] = .58;

function pose(t, k = -1) {
  for (const f of tl) f(t);
  lev.visible = false; for (const n of Object.keys(chargeAt)) charge[n] = t >= .999 ? 1 : cl((t - chargeAt[n]) / .1) * (1 + .7 * cl(1 - Math.abs(t - chargeAt[n] - .1) / .08));
  if (k >= 0) for (const n of Object.keys(chargeAt)) charge[n] = 1 + (n == 11 ? .16 : .2) * Math.sin((k / IDLE + n * .37) * Math.PI * 2) * (k ? 1 : 0);
}
function shot() { return r.domElement.toDataURL('image/png'); }
function pass(kind) {
  if (kind === 'a') { r.render(arcs, cam); return shot(); }
  scene.traverse((q) => { if (!q.isMesh) return; const gl = !!q.userData.glass; q.layers.set(gl === (kind === 'g') ? 0 : 1);
    q.material = kind === 'z' ? matZ : kind === 'i' ? matI(q.userData.m, q.userData.o) : matN; });
  r.render(scene, cam); return shot();
}
const log = {};
window.api = {
  shots: () => (new URLSearchParams(location.search).get('only') || [...Array(FR).keys()].map((i) => 'm' + i).concat([...Array(IDLE).keys()].map((i) => 'i' + i), [...Array(IDLE).keys()].map((i) => 'k' + i), ['r0', 'r1']).join()).split(','),
  render: (n) => { const f = +n.slice(1);
    if (n[0] === 'r') { pose(1); scene.children.forEach((c) => { c.visible = c === lev; }); rod.visible = !f; knob.visible = !!f; const o = { n: pass('n'), i: pass('i'), z: pass('z') }; scene.children.forEach((c) => { c.visible = true; }); return o; }
    if (n[0] === 'k') { arcs.clear(); const R = rnd(4100 + f * 53); for (let j = 0; j < 3; j++) { const a = R() * 6.28, d = .7 + R() * .9; bolt(R, [491.7 + Math.cos(a) * 19, 408.7 + Math.sin(a) * 19], [491.7 + Math.cos(a + d) * 23, 408.7 + Math.sin(a + d) * 23], 7, j ? 1.4 : 1.9, 1 - j * .2, 0); } return { a: pass('a') }; }
    if (n[0] === 'm') { pose(f / (FR - 1)); setArcs(f); } else { pose(1, f); arcs.clear(); idleArcs(f); jarArc(f); }
    log[n] = { ...charge }; if (n[0] === 'i') return n === 'i0' ? { n: pass('n'), i: pass('i'), z: pass('z'), g: pass('g'), a: pass('a') } : { a: pass('a') };
    return { n: pass('n'), i: pass('i'), z: pass('z'), g: pass('g'), a: pass('a') }; },
  data: () => ({ charge: log, reveal, M }),
};
window.ready = 1;
