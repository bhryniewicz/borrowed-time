// PIECZĘĆ ZWIERCIADLANA (umiejętność Rozdzielacza Klątw). 1 jednostka = 1 komórka (2 px pliku); (0,0) = środek lustra, y w górę.
// Lustro kręci się wokół osi pionowej. Przebiegi: id (R materiał, G obiekt, B głębokość / połysk / żar), lit.
import * as THREE from 'three';

export const S = 6, COUNT = { cast: 9, mirror: 12, ray: 6, shatter: 11 };
export const SIZE = { cast: [80, 72], mirror: [48, 60], ray: [48, 16], shatter: [80, 92] };
const MID = { cast: [40, 36], mirror: [24, 30], ray: [0, 8], shatter: [40, 34] };          // kotwica: od lewej, od góry
const M = { iron: 1, glass: 2, steel: 3, glow: 6, spark: 7, dust: 8, crack: 9, tip: 11 };
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
let parts, oid;

function put(p, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, b = 0, o = {}) {
  const q = new THREE.Mesh(geo, null);
  q.position.set(x, y, z); q.rotation.set(rx, ry, rz);
  q.userData = { m: M[m], o: (oid = oid % 250 + 1), b, seal: 0, c: [0, 0], ph: 0, ...o };
  p.add(q); parts.push(q);
  return q;
}
const shape = (q) => new THREE.Shape(q.map((v) => new THREE.Vector2(...v)));
const ext = (q, depth, bev = 0) => { const g = new THREE.ExtrudeGeometry(q instanceof THREE.Shape ? q : shape(q), { depth, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelOffset: -bev, bevelSegments: 1 }); g.translate(0, 0, -depth / 2); return g; };
const line = (p, m, pts, w, z, b) => { for (let k = 1; k < pts.length; k++) {
  const [a, c] = [pts[k - 1], pts[k]], L = Math.hypot(c[0] - a[0], c[1] - a[1]);
  put(p, new THREE.BoxGeometry(L + w * .5, w, .5), m, (a[0] + c[0]) / 2, (a[1] + c[1]) / 2, z, 0, 0, Math.atan2(c[1] - a[1], c[0] - a[0]), b);
} };

// Podział lustra: promienie z punktu uderzenia. Te same linie są pęknięciami w pętli i krawędziami odłamków.
const RAY = 9, HIT = [4, 8.5], AX = [11.6, 17], AO = [15.4, 21];
const ang = (k) => (k + (hash(k % RAY + 5) - .5) * .5) / RAY * Math.PI * 2 + .3;
const el = (a, r) => [Math.cos(a) * r[0], Math.sin(a) * r[1]];
const mid = (k) => { const e = el(ang(k), AX), f = .42 + .22 * hash(k % RAY + 31); return [HIT[0] + (e[0] - HIT[0]) * f, HIT[1] + (e[1] - HIT[1]) * f]; };
const arc = (a, b, r) => [0, 1, 2, 3, 4].map((i) => el(a + (b - a) * i / 4, r));
const cracks = [0, 2, 4, 6, 8].map((k) => [HIT, mid(k), el(ang(k), AX)]).concat([[mid(0), mid(8)]]);
const SPIKE = [[-3, 0], [3, 0], [2, -4], [0, -8.4], [-2, -4]];
const CREST = [[-3.4, 0], [3.4, 0], [1.3, 2.2], [1.3, 3], [3.6, 3], [3.6, 5.2], [1.3, 5.2], [1.3, 7.6], [-1.3, 7.6], [-1.3, 5.2], [-3.6, 5.2], [-3.6, 3], [-1.3, 3], [-1.3, 2.2]];

const shards = [];
for (let k = 0; k < RAY; k++) {
  const a = ang(k), b = ang(k + 1);
  shards.push({ q: [HIT, mid(k), mid(k + 1)], m: 'glass' });
  shards.push({ q: [mid(k), ...arc(a, b, AX), mid(k + 1)], m: 'glass' });
  shards.push({ q: [...arc(a, b, AO), ...arc(b, a, AX)], m: 'steel' });
}
shards.push({ q: CREST.map(([x, y]) => [x, y + 20.4]), m: 'tip' }, { q: SPIKE.map(([x, y]) => [x, y - 20.4]), m: 'tip' });
shards.forEach((s, n) => { s.n = n; s.c = [0, 1].map((i) => s.q.reduce((t, v) => t + v[i], 0) / s.q.length); });

function shard(G, s, x, y, z, rx, ry, rz, sc) {
  const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.set(rx, ry, rz); g.scale.setScalar(sc);
  const geo = ext(s.q, s.m === 'glass' ? 1.4 : 3, s.m === 'glass' ? .2 : .7); geo.translate(-s.c[0], -s.c[1], 0);
  G.add(g); put(g, geo, s.m, 0, 0, 0, 0, 0, 0, 0, { seal: s.m === 'glass' ? 1 : 0, c: s.c, ph: (ry + rx) * 20 });
}
/** Całe lustro obrócone o `a`; `hot` 0..255 = pęknięcia żarzą się (0 = ciemne). */
function mirror(G, a, hot = 0) {
  const g = new THREE.Group(); g.rotation.y = a; G.add(g);
  const ring = shape(arc(0, Math.PI * 2, AO).slice(0, 0).concat([...Array(48)].map((_, i) => el(i / 24 * Math.PI, AO))));
  ring.holes.push(new THREE.Path([...Array(48)].map((_, i) => new THREE.Vector2(...el(-i / 24 * Math.PI, AX)))));
  put(g, ext(ring, 3, .9), 'steel');
  put(g, ext([...Array(48)].map((_, i) => el(i / 24 * Math.PI, [12, 17.4])), .8), 'glass', 0, 0, .3, 0, 0, 0, 0, { seal: 1, ph: a * 30 });
  put(g, ext([...Array(48)].map((_, i) => el(i / 24 * Math.PI, [12, 17.4])), .8), 'iron', 0, 0, -.7);
  put(g, ext(CREST, 1.8, .4), 'tip', 0, 20.4, 0); put(g, ext(SPIKE, 1.8, .4), 'tip', 0, -20.4, 0);
  for (let k = 0; k < 8; k++) { const [x, y] = el(k * Math.PI / 4 + .39, [13.5, 19]); for (const s of [-1, 1]) put(g, new THREE.SphereGeometry(1.1, 10, 8), 'tip', x, y, 2.1 * s); }
  put(g, new THREE.BoxGeometry(3, 35, 1.4), 'steel', 0, 0, -1.6); put(g, new THREE.BoxGeometry(24, 3, 1.4), 'steel', 0, 3, -1.6);   // tył: krzyżowe żebra
  { const t = put(g, new THREE.TorusGeometry(4.6, .9, 8, 32), 'glow', 0, 3, -2.4); t.userData.b = 200; put(g, new THREE.BoxGeometry(1.8, 6, .8), 'glow', 0, 3, -2.6, 0, 0, 0, 200); put(g, new THREE.BoxGeometry(6, 1.8, .8), 'glow', 0, 3, -2.6, 0, 0, 0, 200); }
  for (const c of cracks) line(g, hot ? 'glow' : 'crack', c, hot ? 1.2 : .8, 1.2, hot || 1);
}
/** Trzy odpryski krążące wokół lustra. */
const orbit = (G, a, r = 18.6, sc = 1) => { for (let k = 0; k < 3; k++) { const q = a + k * Math.PI * 2 / 3 + .5;
  const g = new THREE.Group(); g.position.set(Math.sin(q) * r, [13, -12, 1][k], Math.cos(q) * r); g.rotation.set(.3, q, .5 - k * .5); g.scale.setScalar(sc); G.add(g);
  put(g, ext([[-1.8, -2.2], [1.4, -1.4], [2, .6], [-.4, 3.2]], 1.2), 'tip'); } };
function spark(p, x, y, vx, vy, t, life, g, len) {
  if (t < 0 || t >= life) return;
  const k = t + .35, q = 1 - t / life;
  put(p, new THREE.BoxGeometry(Math.max(1.3, len * q), 1.3, 1), 'spark', x + vx * k, y + vy * k - g * k * k, 34, 0, 0, Math.atan2(vy - 2 * g * k, vx), Math.round(q * (120 + 80 * hash(x * 9 + vx))));
}
const halo = (G, rx, ry, w, b) => { const s = shape([...Array(40)].map((_, i) => el(i / 20 * Math.PI, [rx, ry])));
  s.holes.push(new THREE.Path([...Array(40)].map((_, i) => new THREE.Vector2(...el(-i / 20 * Math.PI, [rx - w, ry - w]))))); put(G, ext(s, .5), 'glow', 0, 0, -30, 0, 0, 0, b); };
/** Sama pieczęć w powietrzu (zanim zbiegną się odłamki). */
const sigil = (G, k, b) => { put(G, new THREE.TorusGeometry(5.6 * k, .95, 8, 36), 'glow', 0, -2, -20, 0, 0, 0, b); put(G, new THREE.BoxGeometry(2, 20 * k, 1), 'glow', 0, -2, -20, 0, 0, 0, b); put(G, new THREE.BoxGeometry(10 * k, 2, 1), 'glow', 0, -2, -20, 0, 0, 0, b); };

const TURN = [0, 14, 30, 52, 79, 118, 160, 205, 245, 281, 312, 338];       // kąty: lico widać dłużej niż tył

const build = {
  cast(G, i) {                                                        // odłamki zbiegają się w lustro
    if (i < 3) sigil(G, [.6, 1, 1][i], [130, 230, 255][i]);
    if (i < 4) for (const s of shards) {
      const d = [1, .72, .4, .13][i], a = Math.atan2(s.c[1], s.c[0]) + d * .9, L = Math.hypot(...s.c);
      const R = L + d * (13 + 4 * hash(s.n)), k = Math.min(1, 1.12 - d * .62);
      shard(G, s, Math.cos(a) * R, Math.sin(a) * Math.min(R, 29), s.n * .2, (hash(s.n + 2) - .5) * 3 * d, (hash(s.n + 4) - .5) * 4 * d, d * 1.1 + (hash(s.n + 6) - .5) * 2 * d, k);
    } else mirror(G, 0, [255, 170, 0, 0, 0][i - 4]);
    if (i > 3 && i < 6) halo(G, [18, 23][i - 4], [24, 29][i - 4], [3, 2][i - 4], [255, 180][i - 4]);
    if (i > 4) orbit(G, (i - 8) * .52, 18.6, [0, .4, .7, .9, 1][i - 4] || .4);
    for (let k = 0; k < 14; k++) { const a = k / 14 * 6.28 + hash(k), v = 3 + 2.4 * hash(k + 9); spark(G, Math.cos(a) * 14, Math.sin(a) * 19, Math.cos(a) * v, Math.sin(a) * v * .6, i - 4 - k % 2 * .5, 3, .2, 3.4); }
  },
  mirror(G, i) { mirror(G, TURN[i] * Math.PI / 180); orbit(G, i / 12 * Math.PI * 2); },
  ray(G, i) {                                                         // odbity cios: czerwona smuga z lewej w prawo, stalowy grot
    const h = [15, 29, 41, 45, 45, 45][i], a = [1, 3, 11, 22, 31, 39][i], w = [2.6, 2.8, 2.6, 2, 1.4, .8][i];
    const wedge = (x0, x1, r, m, z, b, y = 0) => put(G, ext([[x0, y], [x1 - 9, y + r], [x1 - 5, y + r * .8], [x1, y], [x1 - 5, y - r * .8], [x1 - 9, y - r]], .5), m, 0, 0, z, 0, 0, 0, b);
    if (i < 5) wedge(a, h, w, 'glow', 0, [255, 230, 200, 140, 80][i]);
    if (i < 3) put(G, ext([[h - 15, 0], [h - 8, 1.2], [h - 3, 0], [h - 8, -1.2]], .5), 'spark', 0, 0, 4, 0, 0, 0, 200);
    for (let k = 0; k < 6; k++) { const s = k % 2 ? 1 : -1, x = a + (h - a) * hash(k + i * 3), l = 5 * (1 - i / 7);
      if (i < 5 && x + l < 46) put(G, new THREE.BoxGeometry(l, 1.1, .5), 'glow', x + l / 2, s * (2.6 + 1.8 * hash(k + 9) + i * .3), 2, 0, 0, 0, 150 - i * 20); }
    if (i > 2) for (let k = 0; k < 9; k++) { const q = Math.PI + (hash(k + 50) - .5) * 3.6, v = 2.6 + 1.8 * hash(k + 60), t = i - 3 + .8; const x = 42 + Math.cos(q) * v * t, y = Math.sin(q) * v * t;
      if (Math.abs(y) < 6.4 && x < 46) put(G, new THREE.BoxGeometry(Math.max(1.2, 3.4 - i * .5), 1.2, 1), 'spark', x, y, 6, 0, 0, q, 190 - i * 24); }
  },
  shatter(G, i) {                                                     // błysk pęknięć, rozprysk, odłamki sypią się w dół
    if (i === 0) { mirror(G, 0, 255); orbit(G, 0); return; }
    if (i < 3) halo(G, [18, 25][i - 1], [23, 29][i - 1], [3, 2][i - 1], [255, 150][i - 1]);
    const t = i - .55;
    for (const s of shards) for (const u of [t]) {
      const n = s.n, L = Math.hypot(...s.c) || 1, v = 1.2 + 1.7 * hash(n + 20), floor = -44 + 5 * hash(n + 70);
      const X = s.c[0] + s.c[0] / L * v * u * 1.4 + (hash(n + 1) - .5) * u, vy = s.c[1] / L * v * .9 + 1.6 + 1.6 * hash(n + 9);
      let Y = s.c[1] + vy * u - .95 * u * u, lie = 0;
      if (Y < floor) { Y = floor; lie = 1; }
      const sc = Math.min(1, 1.05 - u * .03) * (i < 7 ? 1 : Math.max(0, 1 - (i - 6) * (.14 + .16 * hash(n + 33))));
      if (sc < .2 || Math.abs(X) > 36) continue;
      const w = lie ? 0 : 1;
      shard(G, s, X, Y, n * .3, lie ? 1.1 : (hash(n + 2) - .5) * 1.1 * u * w, (hash(n + 4) - .5) * 1.1 * u, (hash(n + 6) - .5) * .9 * Math.min(u, 6), sc);
    }
    for (let k = 0; k < 18; k++) { const a = k / 18 * 6.28 + hash(k + 3), v = 3.4 + 2.6 * hash(k + 40);
      const x = Math.cos(a) * 9, y = Math.sin(a) * 13, u = i - 1 - (k % 3) * .4; if (Math.abs(x + Math.cos(a) * v * (u + .35)) < 36 && Math.abs(y + Math.sin(a) * v * (u + .35)) < 30) spark(G, x, y, Math.cos(a) * v, Math.sin(a) * v, u, 4 + 2 * hash(k + 61), .3, 4); }
  },
};

const flat = (o) => new THREE.ShaderMaterial({ side: THREE.DoubleSide,
  uniforms: { a: { value: new THREE.Vector3(o.m, o.o, o.b) }, c: { value: new THREE.Vector4(...o.c, o.seal, o.ph) } },
  vertexShader: 'varying float z;varying vec3 q,n,w;void main(){q=position;n=normal;w=(modelMatrix*vec4(position,1.)).xyz;vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: `uniform vec3 a;uniform vec4 c;varying float z;varying vec3 q,n,w;void main(){float m=a.x,b=a.z>0.?a.z/255.:clamp((z+150.)/100.,0.,1.);
  if(m==${M.glass}.){float s=fract((w.x*.8+w.y*.62+c.w)/27.);b=s<.24?.95:(s<.32?.42:(s<.4?.8:.42-.2*clamp((w.x-w.y)/34.+.3,0.,1.)));}
  if(c.z>0.&&abs(n.z)>.7){vec2 p=q.xy+c.xy+vec2(0.,2.);float r=length(p);
  if((r>5.2&&r<7.2)||(abs(p.x)<1.1&&abs(p.y)<11.)||(abs(p.y)<1.1&&abs(p.x)<5.4)){m=${M.glow}.;b=1.;}}
  gl_FragColor=vec4(m/255.,a.y/255.,b,1.);}` });
let r, mat;
export function render(strip, i) {
  const [W, H] = SIZE[strip], [cx, cy] = MID[strip];
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  }
  r.setSize(W * S, H * S);
  const cam = new THREE.OrthographicCamera(-cx, W - cx, cy, cy - H, 1, 300);
  cam.position.set(0, 0, 100);
  parts = []; oid = 0;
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
