// Znaki umiejętności bossa 7 (triple_seven): rama automatu z jego piersi, symbole bębnów, młot, żeton-moneta w 4 obrotach
// i otwarta pierś. api.shot(część) → PNG 1024×1024 bez tła (±5,12 jednostki); maluje fx.py.
import * as T from 'three';
const N = 1024, TAU = Math.PI * 2, ren = new T.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
ren.setSize(N, N); ren.setClearColor(0, 0); document.body.appendChild(ren.domElement);
const cam = new T.OrthographicCamera(-5.12, 5.12, 5.12, -5.12, 0.1, 60); cam.position.z = 25;
const M = (color, rough = 0.7, em = 0, k = 0) => new T.MeshStandardMaterial({ color, roughness: rough, metalness: 0.1, emissive: em, emissiveIntensity: k });
const iron = M(0x6b4f68), dark = M(0x35283a, 0.9), rust = M(0x8f3a40), steel = M(0x9a97a8, 0.45), gold = M(0xd8a24a, 0.4), goldD = M(0x8a5a2a, 0.6),
  wood = M(0x5a3436, 0.9), bone = M(0xffe2c4, 0.6, 0xff7a50, 0.25), red = M(0xd22a34, 0.5, 0xc01020, 0.55), hot = M(0xffc890, 0.6, 0xff8840, 1.1), flesh = M(0xa8222e, 0.55, 0x900818, 0.5);
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const ext = (s, d, b = 0.08) => new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: b, bevelThickness: b, bevelSegments: 3, curveSegments: 32 });
const put = (g, geo, m, x = 0, y = 0, z = 0, r = 0) => { const o = new T.Mesh(geo, m); o.position.set(x, y, z); o.rotation.z = r; g.add(o); return o; };
const poly = (p) => new T.Shape(p.map((a) => new T.Vector2(...a)));
const box = (x0, y0, x1, y1) => { const h = new T.Path(); h.moveTo(x0, y0); h.lineTo(x0, y1); h.lineTo(x1, y1); h.lineTo(x1, y0); h.closePath(); return h; };
// brzeg nadgryziony: punkty na odcinkach z małym odchyleniem
const rough = (p, k = 0.09, st = 0.45) => { const o = []; p.forEach((a, i) => { const b = p[(i + 1) % p.length], n = Math.max(1, Math.round(Math.hypot(b[0] - a[0], b[1] - a[1]) / st)); for (let j = 0; j < n; j++) o.push([a[0] + (b[0] - a[0]) * j / n + (j ? (rnd() - .5) * k * 2 : 0), a[1] + (b[1] - a[1]) * j / n + (j ? (rnd() - .5) * k * 2 : 0)]); }); return poly(o); };
export const WIN = [-2.45, 0, 2.45].map((x) => [x - 1.08, -2.15, x + 1.08, 2.15]);
const seven = [[-1.5, 1.9], [1.6, 1.9], [1.6, 1.0], [0.35, -2.0], [-0.95, -2.0], [0.3, 0.75], [-0.75, 0.75], [-0.95, 0.35], [-1.5, 0.35]];
function chip(g, turn) { const c = new T.Group(); c.rotation.set(0.35, turn, 0); g.add(c);
  put(c, new T.CylinderGeometry(4.2, 4.2, 0.9, 48), goldD).rotation.x = Math.PI / 2; put(c, new T.TorusGeometry(3.8, 0.45, 16, 64), gold, 0, 0, 0.35); put(c, new T.TorusGeometry(3.8, 0.45, 16, 64), gold, 0, 0, -0.35);
  for (const s of [1, -1]) { const f = new T.Group(); f.rotation.y = s > 0 ? 0 : Math.PI; c.add(f); const q = put(f, ext(poly(seven), 0.25, 0.08), gold, 0, 0, 0.4); q.scale.set(1.15, 1.15, 1); }
  for (let i = 0; i < 8; i++) { const a = i / 8 * TAU; put(c, new T.BoxGeometry(0.9, 0.55, 1.3), rust, Math.cos(a) * 4.1, Math.sin(a) * 4.1, 0, a + Math.PI / 2); } }
function heart(g, z = 0) { const h = new T.Group(); h.position.z = z; g.add(h); const s = new T.SphereGeometry(1, 40, 28);
  const p = (x, y, a, b, c, m = flesh, r = 0) => { const o = put(h, s, m, x, y, 0, r); o.scale.set(a, b, c); return o; };
  p(-0.7, 0.5, 1.35, 1.6, 1.1, flesh, 0.3); p(0.75, 0.45, 1.25, 1.5, 1.15, flesh, -0.35); p(0.1, -0.8, 1.35, 1.7, 1.0, flesh, 0.1);
  for (const [x, y, r, l] of [[-0.5, 2.1, 0.2, 1.5], [0.5, 2.2, -0.25, 1.7], [1.5, 1.4, -0.9, 1.3]]) { put(h, new T.CylinderGeometry(0.34, 0.45, l, 20), rust, x, y, 0, r); put(h, new T.TorusGeometry(0.36, 0.13, 12, 24), iron, x - Math.sin(r) * l * .5, y + Math.cos(r) * l * .5, 0.2, r).rotation.x = 1.2; }
  for (const c of [[[-1.6, 0.9], [-0.5, 0.2], [-0.2, -1.0], [0.3, -2.0]], [[1.5, 0.9], [0.4, 0.1], [0.5, -0.9]], [[-1.2, -0.4], [-0.3, -0.5]]]) put(h, new T.TubeGeometry(new T.CatmullRomCurve3(c.map(([x, y]) => new T.Vector3(x, y, 1.05 - .12 * (x * x + y * y)))), 20, 0.1, 8), hot); }
const P = {
  frame(g) {
    const s = rough([[-4.35, -3.1], [-3.4, -3.45], [0, -3.65], [3.4, -3.45], [4.35, -3.1], [4.55, 0], [4.35, 2.95], [3.2, 3.35], [0, 3.6], [-3.2, 3.35], [-4.35, 2.95], [-4.55, 0]], 0.07); WIN.forEach((w) => s.holes.push(box(...w))); put(g, ext(s, 0.6, 0.12), iron);
    WIN.forEach((w) => { const f = new T.Shape(); f.moveTo(w[0] - .2, w[1] - .2); f.lineTo(w[2] + .2, w[1] - .2); f.lineTo(w[2] + .2, w[3] + .2); f.lineTo(w[0] - .2, w[3] + .2); f.closePath(); f.holes.push(box(w[0] - .02, w[1] - .02, w[2] + .02, w[3] + .02)); put(g, ext(f, 0.2, 0.06), rust, 0, 0, 0.75); });
    for (const y of [1, -1]) put(g, new T.TubeGeometry(new T.CatmullRomCurve3([[-4.8, 2.75], [-2.6, 3.2], [0, 3.42], [2.6, 3.2], [4.8, 2.75]].map(([a, b]) => new T.Vector3(a, b * y, 0.9))), 60, 0.3, 14), rust);
    for (const x of [-4.8, 4.8]) for (const y of [2.75, -2.75]) { put(g, new T.SphereGeometry(0.42, 20, 14), iron, x, y, 1); }
    // korona z ilustracji: łuk, kolce i żarząca się lampa
    put(g, ext(poly([[-2, 3.4], [-1.5, 3.95], [-0.7, 4.1], [0, 4.95], [0.7, 4.1], [1.5, 3.95], [2, 3.4]]), 0.4, 0.1), iron, 0, 0, 0.2); put(g, new T.SphereGeometry(0.42, 24, 16), red, 0, 4.05, 1);
    put(g, ext(poly([[-1.8, -3.4], [1.8, -3.4], [1.3, -4.5], [0.4, -4.9], [-0.4, -4.9], [-1.3, -4.5]]), 0.4, 0.1), iron, 0, 0, 0.2); put(g, new T.PlaneGeometry(1.9, 0.65), hot, 0, -3.95, 0.9); for (let i = 0; i < 5; i++) put(g, new T.ConeGeometry(0.17, 0.7, 8), dark, -0.8 + i * .4, -3.8, 1.1, Math.PI);
    for (let i = 0; i < 16; i++) put(g, new T.SphereGeometry(0.13, 12, 8), steel, i % 2 ? 4.42 : -4.42, -2.2 + Math.floor(i / 2) * .63, 0.85);
  },
  coin(g) { chip(g, 0.35); }, chip0(g) { chip(g, 0); }, chip1(g) { chip(g, 0.8); }, chip2(g) { chip(g, 1.35); }, chip3(g) { chip(g, -0.8); },
  sym_hammer(g) { const h = new T.Group(); h.rotation.z = 0.7; h.position.set(0.1, -0.2, 0); g.add(h); put(h, new T.CylinderGeometry(0.42, 0.5, 7.6, 20), goldD, 0, -1.0); put(h, ext(poly([[-2.9, -1.3], [-2.5, -1.45], [2.5, -1.45], [2.9, -1.3], [2.9, 1.3], [2.5, 1.45], [-2.5, 1.45], [-2.9, 1.3]]), 1.4, 0.2), steel, 0, 2.2, -0.7); for (const x of [-2.2, 2.2]) put(h, ext(poly([[-.22, -1.6], [.22, -1.6], [.22, 1.6], [-.22, 1.6]]), 1.6, 0.1), iron, x, 2.2, -0.7); },
  sym_seven(g) { const o = put(g, ext(poly(seven), 0.7, 0.16), bone); o.scale.setScalar(2.05); },
  // młot nad pułapką: obuch z lewej, bije spodem (y = -2,9), trzonek w prawo do osi obrotu (4,6; 0)
  hammer(g) { const w = put(g, new T.CylinderGeometry(0.4, 0.52, 7.4, 20), wood, 0.9, 0, 0, Math.PI / 2); w.scale.z = 1.1; for (let i = 0; i < 6; i++) put(g, new T.TorusGeometry(0.47, 0.11, 10, 24), dark, 2.3 + i * .38, 0, 0).rotation.y = Math.PI / 2 + .25; put(g, new T.SphereGeometry(0.72, 24, 16), rust, 4.5, 0, 0);
    put(g, ext(rough([[-3.6, -2.1], [-1.2, -2.1], [-1.05, -0.9], [-1.25, 0], [-1.05, 0.9], [-1.2, 2.1], [-3.6, 2.1], [-3.75, 0.9], [-3.55, 0], [-3.75, -0.9]], 0.05), 1.8, 0.16), iron, 0, 0, -0.9);
    for (const y of [-2.35, 2.35]) put(g, ext(poly([[-4.0, -.42], [-0.8, -.42], [-0.95, .42], [-3.85, .42]].map(([a, b]) => [a, y > 0 ? -b : b])), 2.0, 0.12), steel, 0, y, -1); for (const y of [-1.6, 1.6]) put(g, new T.BoxGeometry(2.9, 0.34, 2.3), rust, -2.4, y, 0.05);
    const q = put(g, ext(poly(seven), 0.2, 0.05), red, -2.4, 0, 1.15); q.scale.setScalar(0.62); },
  // otwarta pierś: skrzydła drzwiczek na boki, w środku serce z rurami
  open(g) { put(g, new T.PlaneGeometry(6.2, 6.4), M(0x3a0810, 1, 0x700818, 0.6), 0, 0, -1.6); const s = rough([[-3.7, -3.5], [3.7, -3.5], [3.9, 0], [3.7, 3.5], [-3.7, 3.5], [-3.9, 0]], 0.1), h = new T.Path(); [[-2.9, -2.7], [-3.0, 0.2], [-2.8, 2.8], [2.9, 2.7], [3.0, -0.3], [2.8, -2.8]].forEach(([x, y], i) => h[i ? 'lineTo' : 'moveTo'](x, y)); h.closePath(); s.holes.push(h); put(g, ext(s, 0.6, 0.14), iron, 0, 0, -0.6);
    for (const x of [-1, 1]) { const d = new T.Group(); d.position.set(3.75 * x, 0, 0.3); d.rotation.y = -x * 0.95; g.add(d); put(d, ext(rough([[0, -3.2], [2.7, -3.0], [2.8, 0], [2.7, 3.0], [0, 3.2]].map(([a, b]) => [a * x, b]), 0.07), 0.3, 0.1), rust); for (const y of [-2, 0, 2]) put(d, new T.BoxGeometry(2.2, 0.3, 0.7), iron, 1.3 * x, y, 0.3); }
    heart(g, 0.2); for (let i = 0; i < 9; i++) { const a = i / 9 * TAU + .2; put(g, ext(poly([[-.22, 0], [.22, 0], [0, 1.0]]), .1, .04), hot, Math.cos(a) * 3.1, Math.sin(a) * 3.1, .3, a + Math.PI / 2); } },
};
window.api = { parts: Object.keys(P), shot(id) {
  const sc = new T.Scene(), g = new T.Group(); seed = 7; sc.add(g, new T.AmbientLight(0x8a6a90, 0.9));
  for (const [c, p, x, y, z] of [[0xffe6ea, 2.6, -6, 9, 6], [0xff4a50, 1.5, 9, -3, 3], [0x70c088, 0.7, -8, -5, 2]]) { const l = new T.DirectionalLight(c, p); l.position.set(x, y, z); sc.add(l); }
  P[id](g); if (id === 'frame') g.scale.setScalar(0.93); ren.render(sc, cam); return ren.domElement.toDataURL('image/png'); } };
