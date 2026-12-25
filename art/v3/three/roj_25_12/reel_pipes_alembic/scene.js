// Rury bitewnego automatu w języku Alembiku. Jednostka = 1 px panelu 519×1080 (y w dół), z = ku widzowi.
// Przebieg `id`: R = część, G = głębokość / 80; `nrm` = normalna. Tony, obrys, cienie i maski – pack.py.
import * as THREE from 'three';

const W = 520, H = 1080, S = 2;                 // 4×4 próbki na komórkę 2 px
const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
r.setSize(W * S, H * S); r.setClearColor(0, 1); r.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400); cam.position.z = 200;
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
let mats = [];
function mat(id) {
  const m = new THREE.ShaderMaterial({
    side: THREE.DoubleSide, uniforms: { id: { value: id / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; z = (modelMatrix * vec4(position, 1.)).z; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; varying float z; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, z / 80., 0., 1.) : vec4(k * .5 + .5, 1.); }',
  });
  mats.push(m); return m;
}
const mesh = (g, id) => new THREE.Mesh(g, mat(id));
const DOWN = 0, SIDE = Math.PI / 2;

/** Kształtownik na grupie `g`: rury po łamanej z kolankami, kołnierze, śruby, pokrętła. */
function kit(g) {
  const add = (m, x, y, z, a = 0) => { m.position.copy(V(x, y, z)); m.rotation.z = a; g.add(m); return m; };
  const pipe = (pts, rad, id, z, bend = 14) => {
    const p = pts.map(([x, y]) => V(x, y, z)), path = new THREE.CurvePath();
    let a = p[0];
    for (let i = 1; i < p.length; i++) {
      if (i === p.length - 1) { path.add(new THREE.LineCurve3(a, p[i])); break; }
      const u = p[i - 1].clone().sub(p[i]).setLength(bend).add(p[i]), v = p[i + 1].clone().sub(p[i]).setLength(bend).add(p[i]);
      path.add(new THREE.LineCurve3(a, u)); path.add(new THREE.QuadraticBezierCurve3(u, p[i], v)); a = v;
    }
    g.add(mesh(new THREE.TubeGeometry(path, 160, rad, 24), id));
  };
  const lathe = (x, y, a, prof, id, z) => add(mesh(new THREE.LatheGeometry(prof.map(([t, q]) => new THREE.Vector2(q, t)), 40), id), x, y, z, a);
  /** Kołnierz: dwie tarcze z uszczelką w rowku i dwie śruby. */
  const flange = (x, y, a, rad, z, id = 3) => {
    const R = rad + 4;
    lathe(x, y, a, [[-5, 0], [-5, R], [-1, R], [-1, rad + 1], [1, rad + 1], [1, R], [5, R], [5, 0]], id, z);
  };
  const box = (x0, y0, x1, y1, d, id, z) => add(mesh(new THREE.BoxGeometry(x1 - x0, y1 - y0, d), id), (x0 + x1) / 2, (y0 + y1) / 2, z);
  const wheel = (x, y, R, z, id, turn) => {      // pokrętło: wieniec, 4 szprychy, piasta; trzpień wchodzi w korpus zaworu
    add(mesh(new THREE.SphereGeometry(R * .72, 24, 16), 8), x, y, z - R * .8);
    const w = new THREE.Group(); w.position.copy(V(x, y, z)); w.rotation.z = -turn; g.add(w);
    w.add(mesh(new THREE.TorusGeometry(R - 2, 2.2, 12, 48), id));
    for (const a of [0, SIDE]) { const s = mesh(new THREE.CylinderGeometry(1.3, 1.3, 2 * R - 4, 10), id + 1); s.rotation.z = a; w.add(s); }
    add(mesh(new THREE.SphereGeometry(2.6, 16, 12), 9), x, y, z + 2);
  };
  return { add, pipe, lathe, flange, box, wheel };
}

const ease = (t) => 1 - (1 - t) ** 3, prog = (f, a, b) => ease(Math.min(1, Math.max(0, (f - a) / (b - a))));

function build(f, loop) {
  mats = [];
  const s = new THREE.Scene(), grp = (dx, dy) => { const g = new THREE.Group(); g.position.set(dx, -dy, 0); s.add(g); return kit(g); };
  const turn = f < 7 ? prog(f, 3, 7) * Math.PI * 1.5 : 0;

  // A. Skraplacz: krąg -> rura w górę -> wężownica na szklanym rdzeniu -> łuk kaptura. Wsuwa się zza lewej krawędzi.
  const a = grp(-215 * (1 - prog(f, 0, 4)), 0);
  const cx = 56, r0 = 25, y0 = 25, y1 = 91, n = 4;
  a.lathe(cx, 58, DOWN, [[-36, 13], [36, 13]], 20, 30);                       // rdzeń szklany
  const pts = [];
  for (let i = 0; i <= n * 40; i++) {
    const t = i / 40 * 2 * Math.PI, y = y0 + (y1 - y0) * i / (n * 40);
    pts.push(V(cx - r0 * Math.cos(t), y + Math.sin(t) * 5.5, 32 + r0 * Math.sin(t)));   // widok lekko z góry: przód zwoju niżej
  }
  a.add(mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 500, 4.2, 14), 5), W / 2, H / 2, 0);
  for (const [y, k] of [[15, 1], [100, -1]]) {                                // głowica i stopa z nakrętką
    a.lathe(cx, y, DOWN, [[-4, 0], [-4, 19], [-2, 21], [2, 21], [4, 19], [4, 0]], 4, 32);
    a.lathe(cx, y - 6 * k, DOWN, [[-4, 0], [-4, 8], [4, 8], [4, 0]], 6, 32);
  }
  for (const y of [38, 78]) { a.box(cx - 35, y - 4, cx - 22, y + 4, 8, 7, 10); a.box(cx + 22, y - 4, cx + 35, y + 4, 8, 7, 10); }
  a.pipe([[cx - r0, 92], [11, 92], [11, 247], [70, 247]], 6.5, 1, 22, 13);
  a.pipe([[cx - r0, y0 + 1], [cx - r0, 24]], 4.6, 5, 32);
  a.flange(11, 122, DOWN, 6.5, 22); a.flange(11, 224, DOWN, 6.5, 22, 10); a.flange(43, 247, SIDE, 6.5, 22);
  a.pipe([[cx + 16, 15], [cx + 40, 15], [cx + 52, 24], [225, 24]], 6.5, 2, 22, 9);
  a.flange(cx + 25, 15, SIDE, 6.5, 22, 11); a.flange(174, 24, SIDE, 6.5, 22, 11);
  a.lathe(134, 24, SIDE, [[-13, 7], [-13, 9], [-10, 10], [10, 10], [13, 9], [13, 7]], 12, 22);
  a.wheel(134, 24, 13, 42, 30, turn);

  // E. Powrót: łuk kaptura -> prawa krawędź -> krąg (domyka obieg). Wsuwa się zza prawej krawędzi.
  const e = grp(150 * (1 - prog(f, 1, 5)), 0);
  e.pipe([[360, 82], [508, 82], [508, 247], [450, 247]], 6.5, 1, 22, 13);
  e.flange(424, 82, SIDE, 6.5, 22, 11); e.flange(508, 122, DOWN, 6.5, 22); e.flange(508, 224, DOWN, 6.5, 22, 10); e.flange(475, 247, SIDE, 6.5, 22);

  // B. Zasilanie lewe: krąg -> zawór -> trójnik kolby -> ołtarz. Wysuwa się spod kręgu.
  const b = grp(0, -235 * (1 - prog(f, 1, 5)));
  b.pipe([[86, 560], [86, 672]], 7.5, 1, 22); b.pipe([[86, 668], [86, 830]], 5.5, 2, 22);
  b.flange(86, 606, DOWN, 7.5, 22);
  b.lathe(86, 680, DOWN, [[-6, 5], [-6, 8], [4, 11], [8, 11], [8, 7]], 4, 22);  // zwężka
  b.lathe(86, 640, DOWN, [[-13, 8], [-13, 10], [-10, 11], [10, 11], [13, 10], [13, 8]], 12, 22);
  b.wheel(86, 640, 14, 42, 32, turn);
  b.lathe(86, 724, DOWN, [[-12, 5], [-12, 8], [12, 8], [12, 5]], 6, 23);      // trójnik
  b.flange(86, 804, DOWN, 5.5, 22, 10);

  // C. Kolba-odstojnik we wnęce filara: stojak, kosz, kolba, szklane ramię do trójnika.
  const c = grp(0, 120 * (1 - prog(f, 3, 6))), fx = 44, fy = 768, R = 28;
  c.box(16, 803, 73, 810, 14, 7, 30);
  for (const k of [-1, 1]) { const l = c.add(mesh(new THREE.CylinderGeometry(2, 2, 26, 10), 13), fx + k * 24, 794, 38, k * .32); l.scale.z = 1; }
  c.add(mesh(new THREE.SphereGeometry(R, 64, 48), 21), fx, fy, 30);
  c.lathe(fx, 728, DOWN, [[-18, 10.5], [-14, 9], [14, 9]], 22, 30);
  c.lathe(fx, 742, DOWN, [[-2, 9], [-2, 12.5], [2, 12.5], [2, 9]], 14, 30);
  c.lathe(fx, 711, DOWN, [[-4, 0], [-4, 14], [4, 14], [4, 0]], 4, 30);
  c.box(50, 718, 60, 730, 14, 6, 33);
  c.pipe([[57, 724], [90, 724]], 4.6, 23, 34);
  c.lathe(77, 724, SIDE, [[-2.5, 0], [-2.5, 8], [2.5, 8], [2.5, 0]], 14, 35);

  // D. Zasilanie prawe: ołtarz -> zawór -> manometr -> krąg pod wajchą. Rośnie z gzymsu ołtarza.
  const d = grp(0, 235 * (1 - prog(f, 2, 6)));
  d.pipe([[434, 830], [434, 676]], 5.5, 2, 22); d.pipe([[434, 682], [434, 622], [402, 588]], 7.5, 1, 22, 16);
  d.lathe(434, 680, DOWN, [[-6, 5], [-6, 8], [4, 11], [8, 11], [8, 7]], 4, 22);
  d.flange(434, 804, DOWN, 5.5, 22, 10);
  d.lathe(434, 738, DOWN, [[-12, 6], [-12, 8], [-9, 9], [9, 9], [12, 8], [12, 6]], 12, 22);
  d.wheel(436, 738, 9.5, 40, 34, f < 7 ? turn : loop * Math.PI / 12);
  d.pipe([[434, 650], [398, 650]], 4, 2, 22); d.flange(418, 650, SIDE, 4, 22);
  const face = (rad, z, id) => { const m = mesh(new THREE.CylinderGeometry(rad, rad, 6, 48), id); d.add(m, 394, 650, z); m.rotation.x = SIDE; };
  face(17, 30, 15); d.add(mesh(new THREE.TorusGeometry(15.5, 2.2, 12, 48), 16), 394, 650, 34); face(13.5, 33, 40);
  return s;
}
window.api = {
  render(name, pass) {
    const l = name[0] === 'l' ? +name[1] : 0, f = name[0] === 'l' ? 7 : +name;
    const s = build(f, l); mats.forEach((m) => { m.uniforms.mode.value = pass === 'id' ? 0 : 1; });
    r.render(s, cam); return r.domElement.toDataURL('image/png');
  },
};
window.ready = true;
