// ŚCIANA PIECZĘCI (umiejętność Generatora pieczęci). 1 jednostka = 1 komórka (2 px pliku); podstawa płyty = (0,0), y w górę.
// Kamera na wprost, płyta jedzie o CAŁE komórki (bez migotania). Przebiegi: id (R materiał, G obiekt, B głębokość/parametr), lit.
import * as THREE from 'three';

export const S = 6, COUNT = { rise: 8, wall: 12, shatter: 10 };
export const SIZE = { rise: [32, 52], wall: [32, 52], shatter: [72, 104] }, FOOT = 5;   // podstawa: FOOT komórek nad dołem kadru
const M = { iron: 1, plate: 2, steel: 3, slot: 5, glow: 6, spark: 7, dust: 8, crack: 9, stone: 10, tip: 11, shard: 12 };
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
const SY = 21;                                                        // środek pieczęci nad podstawą
let parts, oid, lim = 14;

function put(p, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, b = 0, seal = 0) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: (oid = oid % 250 + 1), b, seal };
  p.add(o); parts.push(o);
  return o;
}
const box = (p, m, x0, x1, y0, y1, z0, z1) => put(p, new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const poly = (q) => new THREE.Shape(q.map((v) => new THREE.Vector2(...v)));
const ext = (q, depth, bev = 0) => new THREE.ExtrudeGeometry(q instanceof THREE.Shape ? q : poly(q), { depth, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelOffset: -bev, bevelSegments: 1 });
const OUT = [[-9, -4], [9, -4], [9, 34], [5, 38], [-5, 38], [-9, 34]], INN = [[-6, 5], [6, 5], [6, 32], [3.5, 34.6], [-3.5, 34.6], [-6, 32]];
const line = (p, m, pts, w, z, b) => { for (let k = 1; k < pts.length; k++) {
  const [a, c] = [pts[k - 1], pts[k]], L = Math.hypot(c[0] - a[0], c[1] - a[1]);
  put(p, new THREE.BoxGeometry(L + w * .5, w, .6), m, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2, z, 0, 0, Math.atan2(c[1] - a[1], c[0] - a[0]), b);
} };

/** Szczelina w posadzce i odłupane kamienie; `w` = połowa szerokości. */
function slot(p, w) {
  box(p, 'slot', -w, w, -1.6, .4, 6, 7);
  if (w < 9) return;
  for (const [x, y, r] of [[-7.5, -1.6, 1.7], [-2.4, -2, 1.3], [3.4, -1.7, 1.6], [7.9, -2, 1.3]])
    put(p, new THREE.IcosahedronGeometry(r, 0), 'stone', x, y, 9, hash(x), hash(y + x), .4);
}
/** Płyta podniesiona o `h` (0 = pod posadzką, 38 = cała); `lock` = wysunięcie rygli 0..1; `cut` = stopień zniszczenia 0..2. */
function plate(p, h, lock, cut) {
  const g = new THREE.Group(); g.position.y = h - 38; p.add(g);
  const frame = poly(OUT); frame.holes.push(new THREE.Path(INN.map((v) => new THREE.Vector2(...v))));
  if (cut < 2) put(g, ext(frame, 3, .9), 'steel', 0, 0, 0);
  else {                                                              // wyszczerbiony prawy górny róg i lewa krawędź
    const q = poly([[-9, -4], [9, -4], [9, 27], [6.4, 29.5], [7, 31.6], [3.6, 34.8], [3.4, 38], [-5, 38], [-9, 34], [-9, 17], [-7.2, 15.4], [-7.4, 13.4], [-9, 12]]);
    q.holes.push(frame.holes[0]); put(g, ext(q, 3, .9), 'steel', 0, 0, 0);
  }
  put(g, ext(INN, .5), 'plate', 0, 0, .4, 0, 0, 0, 0, 1);
  box(g, 'iron', -6, 6, 6.2, 9.4, .5, 2.2);                           // dolna listwa
  for (const x of [-4, 0, 4]) box(g, 'slot', x - .5, x + .5, 6.8, 8.8, 2, 2.4);
  for (const x of [-7.5, 7.5]) for (const y of [3, 14, 29]) if (cut < 2 || x < 0 || y < 29) put(g, new THREE.SphereGeometry(1.05, 10, 8), 'tip', x, y, 3.6);
  if (lock > 0) for (const s of [-1, 1]) for (const y of [10.2, 31]) { // rygle spinają sąsiednie płyty na styku
    if (cut === 2 && s > 0 && y > 20) continue;
    const a = s * (9.2 - 3), b = s * (9 + lock + .01);
    box(g, 'tip', Math.min(a, b), Math.max(a, b), y - 1.5, y + 1.5, 3.4, 4.6);
  }
  if (cut > 0) for (let k = 0; k < 3; k++) line(g, 'crack', [[-5.5 + k * 3, 31.5 + k * .5], [-3 + k * 3, 27.5 + k * .5], [-2 + k * 3, 24 + k * .5]], 1, 5, 1);
  if (cut > 1) {
    line(g, 'crack', [[8.6, 13], [4, 15.5], [2.5, 20], [-2, 19], [-4.5, 14], [-8.6, 15]], 1.05, 5.2, 1);
    line(g, 'crack', [[2.5, 20], [4.8, 25], [3.8, 30], [6.4, 34]], 1, 5.2, 1);
    line(g, 'crack', [[-4.5, 14], [-3.2, 9], [-5, 3]], 1, 5.2, 1);
  }
}
function spark(p, x, y, vx, vy, t, life, g, len) {
  if (t < 0 || t >= life) return;
  const k = t + .35, X = x + vx * k, Y = y + vy * k - g * k * k, q = 1 - t / life;
  if (Y < -2.5 || Y > 95 || Math.abs(X) > lim) return;
  put(p, new THREE.BoxGeometry(Math.max(1.3, len * q), 1.3, 1), 'spark', X, Y, 24, 0, 0, Math.atan2(vy - 2 * g * k, vx), Math.round(q * (120 + 80 * hash(x * 9 + vx))));
}
function dust(p, t, n, w, v) {
  for (let k = 0; k < n; k++) {
    const s = k % 2 ? 1 : -1, u = (t - hash(k + 7) * .8) / (3 + 1.6 * hash(k)); if (u < 0 || u >= 1) continue;
    const r = (1.4 + 1.9 * hash(k + 11)) * Math.min(1, .5 + u * 2) * Math.min(1, (1 - u) * 1.8);
    if (r > .7) put(p, new THREE.IcosahedronGeometry(r, 2), 'dust', s * (w * hash(k + 3) + v * u * hash(k + 5)), .4 + 5 * u * hash(k + 9), 12 + k * .1);
  }
}

// Odłamki: płyta pocięta na 4 × 7 nierównych czworokątów; wspólne wierzchołki, więc w kl. 0 pasują do siebie co do piksela.
const GX = 3, GY = 6;
const vtx = (i, j) => [-9 + 18 * i / GX + (i % GX ? (hash(i * 7 + j * 13) - .5) * 3 : 0), 38 * j / GY + (j % GY ? (hash(i * 11 + j * 5 + 3) - .5) * 4 : 0)];
const shards = [];
for (let j = 0; j < GY; j++) for (let i = 0; i < GX; i++) {
  const q = [vtx(i, j), vtx(i + 1, j), vtx(i + 1, j + 1), vtx(i, j + 1)];
  if (j === GY - 1 && i === 0) q[3] = [-5, 38], q.push([-9, 34]);
  if (j === GY - 1 && i === GX - 1) q[2] = [9, 34], q.splice(3, 0, [5, 38]);
  shards.push({ q, c: [q.reduce((a, v) => a + v[0], 0) / q.length, q.reduce((a, v) => a + v[1], 0) / q.length], n: j * GX + i, j });
}

const build = {
  rise(G, i) {
    slot(G, [7, 9, 9, 9, 9, 9, 9, 9][i]);
    const h = [0, 11, 27, 39, 38, 38, 38, 38][i];
    if (h) plate(G, h, [0, 0, 0, 0, 0, .5, 1, 1][i], 0);
    if (i < 3) box(G, 'glow', -[6, 8.6, 8.6][i], [6, 8.6, 8.6][i], -.8, .4, 8, 8.5).userData.b = [120, 255, 160][i];
    if (i > 0) dust(G, i - 1, 16, 8.5, 4);
    for (let k = 0; k < 12; k++) spark(G, (hash(k) - .5) * 16, 0, (hash(k + 4) - .5) * 5, 3 + 4 * hash(k + 9), i - 1 - k % 2, 3, .9, 2.6);
    for (let k = 0; k < 8; k++) { const s = k % 2 ? 1 : -1; spark(G, s * 9.4, k < 4 ? 10 : 31, s * (.6 + 1.2 * hash(k)), 1.6 * (hash(k + 2) - .3), i - 5, 2, .5, 2); }
  },
  wall(G, i) { slot(G, 9); plate(G, 38, 1, Math.floor(i / 4)); },
  shatter(G, i) {
    if (i < 9) slot(G, i < 8 ? 9 : 6);
    if (i === 0) {                                                    // pęknięcia rozżarzają się na wylot
      plate(G, 38, 1, 2);
      line(G, 'glow', [[8.6, 13], [4, 15.5], [2.5, 20], [-2, 19], [-4.5, 14], [-8.6, 15]], 1.4, 6, 255);
      line(G, 'glow', [[2.5, 20], [4.8, 25], [3.8, 30], [6.4, 34]], 1.2, 6, 255); line(G, 'glow', [[-4.5, 14], [-3.2, 9], [-5, 3]], 1.2, 6, 255);
    } else for (const s of shards) {
      const t = i - .4, low = s.j === 0, n = s.n;
      if (low && i > 5) continue;
      const far = low ? 0 : 1, dx = s.c[0] * .24 * t * far + (hash(n) - .5) * 2.6 * t * far;
      const up = low ? -Math.max(0, i - 1) * 1.4 : (6.2 + 3.4 * hash(n + 40) + s.j * .35) * t - .42 * t * t;   // odłamki lecą w górę planszy
      const life = 5.5 + 4 * hash(n + 77), sc = low ? 1 : Math.min(1, Math.max(0, 2 * (1.06 - t / (life + 1.6))));
      if (sc < .16) continue;
      const g = new THREE.Group(); g.position.set(s.c[0] * (1 + .1 * far) + dx, s.c[1] + up, 4 + n * .3); g.scale.setScalar(sc);
      if (!low) g.rotation.set((hash(n + 2) - .5) * .9 * t, (hash(n + 4) - .5) * .9 * t, (hash(n + 6) - .5) * .8 * t);
      const geo = ext(s.q, 2, .5); geo.translate(-s.c[0], -s.c[1], -1);
      G.add(g); const o = put(g, geo, low ? 'steel' : 'shard', 0, 0, 0, 0, 0, 0, 0, 1); o.userData.c = s.c;
    }
    for (let k = 0; k < 14; k++) { const a = (hash(k + 3) - .5) * 2.1, v = 7 + 7 * hash(k + 40);
      spark(G, (hash(k + 21) - .5) * 14, 6 + 28 * hash(k + 8), Math.sin(a) * v * .8, Math.cos(a) * v, i - 1 - (k % 3) * .5, 4 + 3 * hash(k + 61), .5, 4.5); }
    if (i > 0) dust(G, i - 1, 24, 9, 12), dust(G, i - 2.2, 14, 7, 9);
  },
};

const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
// Pieczęć jest rysowana z położenia na płycie (okrąg + krzyż), więc odłamki niosą jej kawałki.
const flat = (o) => new THREE.ShaderMaterial({ side: THREE.DoubleSide,
  uniforms: { a: { value: new THREE.Vector3(o.m, o.o, o.b) }, c: { value: new THREE.Vector3(...(o.c || [0, 0]), o.seal) } },
  vertexShader: 'varying float z;varying vec3 q;varying vec3 n;void main(){q=position;n=normal;vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: `uniform vec3 a,c;varying float z;varying vec3 q,n;void main(){float m=a.x,b=a.z>0.?a.z/255.:clamp((z+130.)/60.,0.,1.);
  if(c.z>0.&&n.z>.7){vec2 p=q.xy+c.xy-vec2(0.,${SY}.);float r=length(p);
  if((r>4.4&&r<6.)||(abs(p.x)<1.&&abs(p.y)<8.4)||(abs(p.y)<1.&&abs(p.x)<4.6)){m=${M.glow}.;b=1.;}}
  gl_FragColor=vec4(m/255.,a.y/255.,b,1.);}` });
let r, mat;
export function render(strip, i) {
  const [W, H] = SIZE[strip];
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
    mat.onBeforeCompile = (s) => {
      s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position;');
      s.fragmentShader = `varying vec3 vq;${NOISE}\n` + s.fragmentShader.replace('#include <color_fragment>',
        '#include <color_fragment>\ndiffuseColor.rgb*=.64+.42*vn(vq*.45+3.)+.26*vn(vq*1.3+9.);');
    };
  }
  r.setSize(W * S, H * S);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H - FOOT, -FOOT, 1, 300);
  cam.position.set(0, 0, 100);
  parts = []; oid = 0; lim = W / 2 - 4;
  const G = new THREE.Group(), out = {}, sc = new THREE.Scene(); sc.add(G);
  build[strip](G, i);
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const p of parts) p.material = flat(p.userData); snap('id');
  for (const p of parts) { p.material.dispose(); p.material = mat; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.3); sun.position.set(-70, 100, 95);
  sc.add(sun, new THREE.HemisphereLight(0xffffff, 0x222222, .8)); snap('lit');
  for (const p of parts) p.geometry.dispose();
  return out;
}
