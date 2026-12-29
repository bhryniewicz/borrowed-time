// Dźwignia automatu bojowego, dwie propozycje: a – korba-zawór, b – pompa z tłokiem. Jednostka = px panelu, wycinek
// x 400..519, y 360..610; kamera na wprost. Przebiegi n (normalne), i (materiał), z (wysokość); farba: pack.py.
import * as T from 'three';
const X0 = 400, Y0 = 360, W = 119, H = 250, S = 4, TAU = Math.PI * 2;
const M = { STEEL: 1, DARK: 2, RED: 3, RECESS: 4, BONE: 5 };
const r = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = T.LinearSRGBColorSpace;
const cam = new T.OrthographicCamera(X0, X0 + W, -Y0, -Y0 - H, 0, 200); cam.position.z = 200;
const V = 'varying vec3 n;varying float z;void main(){n=normalMatrix*normal;vec4 p=modelViewMatrix*vec4(position,1.);z=-p.z;gl_Position=projectionMatrix*p;}';
const mk = (f, u = {}) => new T.ShaderMaterial({ side: T.DoubleSide, uniforms: u, vertexShader: V, fragmentShader: 'varying vec3 n;varying float z;uniform vec2 c;void main(){' + f + '}' });
const matN = mk('vec3 m=normalize(n);if(!gl_FrontFacing)m=-m;gl_FragColor=vec4(m*.5+.5,1.);');
const matZ = mk('gl_FragColor=vec4(clamp((200.-z)/100.,0.,1.),0.,0.,1.);');
const ids = {}, matI = (m, o) => ids[m * 256 + o] ||= mk('gl_FragColor=vec4(c,0.,1.);', { c: { value: new T.Vector2(m * 16 / 255, o / 255) } });
let oid = 1;
const mesh = (g, m, x, y, z, par) => { const q = new T.Mesh(g, matN); q.userData = { m, o: oid++ % 250 + 1 }; q.position.set(x, -y, z); par.add(q); return q; };
const group = (x, y, z, par) => { const g = new T.Group(); g.position.set(x, -y, z); par.add(g); return g; };
const ext = (pts, d, b) => new T.ExtrudeGeometry(new T.Shape(pts.map(([x, y]) => new T.Vector2(x, -y))), { depth: d, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 4 });
const cham = (w, h, c) => { w /= 2; h /= 2; return [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]; };
const box = (x0, y0, x1, y1, z, d, m, par, c = 5, b = 3) => mesh(ext(cham(x1 - x0, y1 - y0, c), d, b), m, (x0 + x1) / 2, (y0 + y1) / 2, z, par);
const lathe = (p, n = 48) => new T.LatheGeometry(p.map(([a, b]) => new T.Vector2(a, -b)), n);
const disc = (p, m, x, y, z, par) => { const q = mesh(lathe(p.map(([a, b]) => [a, -b])), m, x, y, z, par); q.rotation.x = Math.PI / 2; return q; };  // profil [promień, wysokość do widza]
const rivet = (x, y, z, k, par) => { const q = mesh(new T.SphereGeometry(k, 20, 14), M.STEEL, x, y, z, par); q.scale.z = .7; return q; };
const rod = (x0, y0, x1, y1, z, rr, m, par) => { const L = Math.hypot(x1 - x0, y1 - y0), q = mesh(new T.CylinderGeometry(rr, rr, L, 28), m, (x0 + x1) / 2, (y0 + y1) / 2, z, par); q.rotation.z = Math.atan2(x1 - x0, y1 - y0); return q; };
const shots = {}, add = (n) => shots[n] = new T.Scene();

// ===== a: korba – ciężkie koło zaworu z uchwytem, w piaście wizjer na ektoplazmę =====
// Koło (z gałką w obrocie: promień 52·K) mieści się w obudowie – nie zachodzi na pierścień tarczy (31.12.2026).
const AX = 463, AY = 534, K = .88;
{
  const s = add('a_base');
  box(415, 487, 511, 606, 0, 12, M.STEEL, s, 12, 4);
  box(421, 580, 505, 601, 14, 4, M.DARK, s, 5, 2);
  for (const x of [430, 496]) rivet(x, 591, 21, 4, s);
  disc([[0, 12], [37, 12], [37, 17], [33, 21], [27, 21], [25, 17], [0, 17]].map(([a, b]) => [a * K, b]), M.DARK, AX, AY, 0, s);
}
const wheel = new T.Group(); wheel.position.set(AX, -AY, 40); wheel.scale.setScalar(K);
{
  const s = add('a_wheel'); s.add(wheel);
  mesh(new T.TorusGeometry(39, 6.6, 24, 96), M.RED, 0, 0, 0, wheel);
  for (let k = 0; k < 3; k++) { const a = k / 3 * TAU + TAU / 12;
    const q = mesh(ext([[15, -7], [35, -5], [35, 5], [15, 7]], 4, 2.4), M.RED, 0, 0, -4, wheel); q.rotation.z = a; }
  disc([[21, -6], [21, 5], [19, 8], [15.5, 8], [14, 5], [14, 0], [0, 0]], M.STEEL, 0, 0, 0, wheel);
  const g = new T.Group(), a = 58 * Math.PI / 180; g.position.set(Math.cos(a) * 38, Math.sin(a) * 38, 6); wheel.add(g);  // uchwyt
  disc([[0, 0], [12, 0], [12, 3], [10, 5], [10, 16], [11.5, 19], [9.5, 23], [5, 25], [0, 25.5]], M.BONE, 0, 0, 0, g);
  disc([[14, 0], [14, 3], [11, 4], [0, 4]], M.STEEL, 0, 0, 0, g);
}
// ===== b: pompa – poprzeczka na trzpieniu wpycha tłok w szklany cylinder z ektoplazmą =====
const BX = 450;  // wąska, między oknem bębnów a tarczą: godzina III i lampki zostają odsłonięte
{
  const s = add('b_back');
  box(415, 487, 501, 600, 0, 8, M.STEEL, s, 12, 4);                                             // płyta zakrywa starą obudowę
  mesh(new T.PlaneGeometry(34, 92), M.RECESS, BX, 508, 15, s);
  const f = add('b_front');
  mesh(lathe([[0, 0], [15, 0], [19, 3], [21, 6], [21, 13], [18, 16], [0, 16]]), M.STEEL, BX, 452, 26, f);  // dławnica
  mesh(lathe([[0, 0], [19, 0], [22, 3], [22, 9], [26, 14], [26, 22], [0, 22]]), M.STEEL, BX, 548, 26, f);  // stopa cylindra
  box(423, 567, 511, 600, 20, 18, M.STEEL, f, 7, 4);
  for (const x of [434, 500]) rivet(x, 584, 43, 4.6, f);
  for (const x of [-19, 19]) rod(BX + x, 462, BX + x, 552, 24, 3, M.DARK, f);
  const m = add('b_move');
  rod(BX, 398, BX, 474, 22, 5, M.STEEL, m);
  mesh(lathe([[0, 0], [14, 0], [15, 2], [15, 8], [14, 10], [0, 10]]), M.DARK, BX, 468, 20, m);   // tłok
  const h = mesh(lathe([[0, -17], [8, -17], [10, -15], [10.4, -9], [9, 0], [10.4, 9], [10, 15], [8, 17], [0, 17]]), M.RED, BX, 398, 24, m); h.rotation.z = Math.PI / 2;
  for (const q of [-1, 1]) { const e = mesh(lathe([[0, -3], [9, -3], [11.5, -1.5], [11.5, 1.5], [9, 3], [0, 3]]), M.STEEL, BX + q * 18, 398, 24, m); e.rotation.z = Math.PI / 2; }
  mesh(lathe([[0, -12], [6, -12], [8, -9], [8, 9], [7, 15], [5, 19], [0, 19]]), M.STEEL, BX, 398, 26, m);
}
const FR = 24;
const shot = (n) => { const [k, i] = n.split('#'); if (i) wheel.rotation.z = -i / FR * TAU; const sc = shots[k], out = {};
  for (const p of 'niz') { sc.traverse((q) => { if (q.isMesh) q.material = p === 'n' ? matN : p === 'z' ? matZ : matI(q.userData.m, q.userData.o); }); r.render(sc, cam); out[p] = r.domElement.toDataURL(); }
  return out; };
window.api = { shots: () => ['a_base', 'b_back', 'b_front', 'b_move', ...Array.from({ length: FR }, (_, i) => 'a_wheel#' + i)], render: shot };
window.ready = true;
