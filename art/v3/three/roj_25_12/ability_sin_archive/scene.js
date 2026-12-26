// PIECZĘĆ PROGU (umiejętność Archiwum grzechów). 1 jednostka = 1 komórka (2 px pliku); (0,0) = kotwica, y w górę.
// Kamera na wprost. Przebiegi: id (R materiał, G obiekt, B głębokość albo żar), lit (światło z lewej-góry).
import * as THREE from 'three';

export const S = 6, COUNT = { cast: 10, card: 8, on: 8, seal: 6, off: 8, stamp: 10 };
export const SIZE = { cast: [112, 128], card: [24, 24], on: [40, 48], seal: [40, 48], off: [40, 48], stamp: [72, 94] };
export const FOOT = { cast: 35, card: 12, on: 25, seal: 25, off: 25, stamp: 32 };          // komórki pod kotwicą
const M = { iron: 1, card: 2, steel: 3, ribbon: 4, wax: 5, glow: 6, spark: 7, ink: 9, tip: 11, mark: 12 };
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
const TAU = Math.PI * 2;
let parts, oid, half, top, bottom;

function put(p, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, b = 0, burn = 0) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: (oid = oid % 250 + 1), b, burn };
  p.add(o); parts.push(o); return o;
}
const box = (p, m, w, h, d, x = 0, y = 0, z = 0, b = 0, burn = 0) => put(p, new THREE.BoxGeometry(w, h, d), m, x, y, z, 0, 0, 0, b, burn);
const poly = (q) => new THREE.Shape(q.map((v) => new THREE.Vector2(...v)));
const ext = (s, depth, bev = 0) => new THREE.ExtrudeGeometry(Array.isArray(s) ? poly(s) : s, { depth, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelOffset: -bev, bevelSegments: 2, curveSegments: 24 });
const grp = (p, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, s = 1) => { const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.set(rx, ry, rz); g.scale.setScalar(s); p.add(g); return g; };

/** Znak firmy: okrąg i krzyż (ten sam na laku, na stemplu i na stworze). */
function sigil(p, m, r, w, z, b) {
  put(p, new THREE.RingGeometry(r - w, r, 40), m, 0, 0, z, 0, 0, 0, b);
  box(p, m, w, r * 2 + 3, .1, 0, 0, z, b); box(p, m, r * 2, w, .1, 0, 0, z, b);
}
/** Karta z kartoteki w rzędzie: papier, wiersze, stalowy zacisk u góry; `burn` 0..1 = spalenie. */
function sheet(p, burn = 0) {
  put(p, ext([[-9, -14], [6, -14], [9, -11], [9, 12], [-9, 12]], .6), 'card', 0, 0, -3, 0, 0, 0, 0, burn);
  for (const [x, y, w] of [[-1.5, 9.5, 11], [0, -12, 8]]) box(p, 'ink', w, 1, .2, x, y, -2, 0, burn);
  if (burn < .5) { box(p, 'steel', 8, 3, 2, 0, 12.5, -1.6); box(p, 'steel', 3, 2, 2, 0, 15, -1.6); }
}
const blob = (() => { const q = []; for (let k = 0; k < 40; k++) { const a = k / 40 * TAU; q.push([(9.2 + .8 * Math.sin(a * 5 + .7) + .5 * Math.sin(a * 3 + 2)) * Math.cos(a), (9.2 + .8 * Math.sin(a * 5 + .7) + .5 * Math.sin(a * 3 + 2)) * Math.sin(a)]); } return q; })();
/** Lak o żarze `b` (0..255) ze znakiem o żarze `s`. */
function wax(p, b, s) {
  put(p, ext(blob, 1.6, 1.4), 'wax', 0, 0, 0, 0, 0, 0, b);
  put(p, new THREE.TorusGeometry(7.6, .9, 8, 40), 'wax', 0, 0, 2.8, 0, 0, 0, b);
  if (s > 0) sigil(p, 'glow', 5.4, 1.5, 6, s);
}
/** Dwie wstęgi spod laku; `len` 0..1, `sw` = wychylenie końców w całych komórkach. */
function ribbons(p, len, sw) {
  for (const s of [-1, 1]) {
    const y = -6 - 13 * len, x = s * 4 + sw, a = s * 2.4;
    put(p, ext([[a - 2, -5], [a + 2, -5], [x + 2.2, y], [x, y + 2.4], [x - 2.2, y]], .5), 'ribbon', 0, 0, -1.4 - s * .3);
  }
}
/** Mała karta w locie (jak ta, którą sortuje pułapka). */
function flycard(p, x, y, z, rx, ry, rz, s = 1, burn = 0) {
  const g = grp(p, x, y, z, rx, ry, rz, s);
  put(g, ext([[-3.6, -5], [3.6, -5], [3.6, 5], [-3.6, 5]], .8), 'card', 0, 0, -.4, 0, 0, 0, 0, burn);
  for (const q of [.6, -.7]) { box(g, 'mark', 1.6, 6, .1, 0, 0, q, 200, burn); box(g, 'mark', 4.6, 1.6, .1, 0, 1, q, 200, burn); }
}
function spark(p, x, y, vx, vy, t, life, g, len, w = 1.3) {
  if (t < 0 || t >= life) return;
  const k = t + .35, X = x + vx * k, Y = y + vy * k - g * k * k, q = 1 - t / life;
  if (Y < bottom + 4 || Y > top - 4 || Math.abs(X) > half - 4) return;
  put(p, new THREE.BoxGeometry(Math.max(1.3, len * q), w, 1), 'spark', X, Y, 40, 0, 0, Math.atan2(vy - 2 * g * k, vx), Math.max(1, Math.round(q * 230)));
}
/** Uderzenie: rozchodzący się pierścień i promienie (r od, r do, żar). */
function flash(p, r0, r1, b, rays, z = 20) {
  if (r1 > r0) put(p, new THREE.RingGeometry(r0, r1, 40), 'glow', 0, 0, z, 0, 0, 0, b);
  for (let k = 0; k < rays; k++) { const a = (k + .5) / rays * TAU, q = grp(p, 0, 0, z, 0, 0, a), l = r1 * (.2 + .18 * hash(k));
    put(q, ext([[0, -.9], [l, 0], [0, .9]], .1), 'glow', r1 + 1, 0, 0, 0, 0, 0, b); }
}
/** Ręczny stempel: czoło w y = 0, trzonek w górę; `sc` = wielkość (wlot i odlot). */
function stamper(p, d, sc = 1) {
  const a = grp(p, 0, 0, 14, .5, 0, -.42), g = grp(a, 0, d, 0, 0, 0, 0, sc), c = (r, r2, h, y, n, w = 0) => put(g, new THREE.CylinderGeometry(r2, r, h, 32), n, 0, y, 0, 0, 0, 0, w);
  c(10.4, 10.4, 3, 1.5, 'wax', 170);
  c(12, 12, 3, 4.5, 'tip'); c(11, 11, 3, 7.5, 'steel'); c(11, 5, 3.4, 10.6, 'steel'); c(2.8, 2.8, 10, 17, 'steel'); c(4.4, 4.4, 2, 19, 'tip'); c(3, 5, 5, 23.5, 'iron');
  put(g, new THREE.SphereGeometry(5.2, 20, 14), 'iron', 0, 27.4, 0);
}

const LAMP = [-5, 21], DRAW = [-6, -2];
const build = {
  cast(G, i) {
    // szuflady otwierają się żarem, błyska lampa, karty wylatują wachlarzem w górę
    const o = [130, 230, 255, 200, 150, 90, 50, 0, 0, 0][i];
    if (o) for (const [y, w, n] of [[-1.6, 17, 1], [-6.4, 4, 3], [-9.4, 4, 3], [-12.6, 4, 3]]) if (i > 0 || n === 1) for (let k = 0; k < n; k++)
      box(G, 'glow', w * [.6, 1, 1, 1, .8, .5, .4][i], n === 1 && (i === 1 || i === 2) ? 2 : 1, .2, DRAW[0] + (k - (n - 1) / 2) * 5.4, y, 30, n === 1 ? o : o * .75);
    if (i > 0 && i < 5) flash(grp(G, ...LAMP), [0, 4, 8, 11, 14][i], [0, 6, 10, 12.4, 15][i], [0, 255, 190, 120, 60][i], i < 4 ? 8 : 0);
    for (let k = 0; k < 11; k++) {
      const t = i - .7 - (k % 4) * .55 - hash(k + 5) * .3, life = 5.4 + 1.6 * hash(k + 31); if (t < 0 || t > life) continue;
      const vx = ((k * 7 % 11) - 5) * 1.75 + hash(k) - .5, vy = 20 + 5 * hash(k + 3), e = 1 - Math.exp(-t * .42);
      const x = DRAW[0] + ((k * 5 % 9) - 4) * 1.6 + vx * t * .95, y = DRAW[1] - (k % 3) * 5 + vy * e * 2.4 * 1.55;
      const bn = Math.max(0, (t - life + 2.2) / 2.2);
      flycard(G, x, y, 32 + k * 1.2, t * (.7 + hash(k + 8) * .5) + k, t * .9 + hash(k + 2) * 3, -vx * .05 + (hash(k + 4) - .5) * t * .5, Math.min(1, .55 + t * .5), bn);
      for (let j = 1; j < 4; j++) if (t > j * .4 && t < 4) box(G, 'glow', 1.2, 4 - j, .2, x - vx * j * .55, y - 6 - j * 4, 10, 200 - j * 50 - t * 18);
    }
    for (let k = 0; k < 18; k++) spark(G, DRAW[0] + (hash(k) - .5) * 20, DRAW[1] - (k % 3) * 5, (hash(k + 6) - .5) * 11, 5 + 9 * hash(k + 12), i - 1 - (k % 4) * .6, 3.5 + 2 * hash(k + 1), .7, 4);
  },
  card(G, i) {                                                        // pełny obrót w 8 klatkach (pętla lotu)
    const a = i / 8 * TAU; flycard(G, 0, 0, 0, .35, a, .3 + Math.sin(a) * .25, 1.05);
  },
  on(G, i) {
    const pose = [[-13, 1.2, .55, -.5], [-5, .7, .8, -.25], [1, .3, 1, -.06], [-1, 0, 1, 0]][Math.min(i, 3)], g = grp(G, 0, pose[0], 0, 0, pose[1], pose[3], pose[2]);
    if (i === 4) g.position.y = 0; if (i > 4) g.position.y = 0;
    sheet(g);
    if (i < 3) return;
    ribbons(G, [0, 0, 0, .1, .5, 1, 1, 1][i], [0, 0, 0, 0, 0, 1, -1, 0][i]);
    wax(G, [0, 0, 0, 255, 230, 170, 110, 62][i], [0, 0, 0, 0, 255, 255, 235, 200][i]);
    if (i < 6) flash(G, [0, 0, 0, 10, 13, 15.4][i], [0, 0, 0, 13, 14.6, 16.4][i], [0, 0, 0, 255, 180, 90][i], i === 3 ? 10 : 0);
    for (let k = 0; k < 12; k++) { const a = hash(k) * TAU, v = 4 + 3 * hash(k + 4); spark(G, Math.cos(a) * 8, Math.sin(a) * 8, Math.cos(a) * v, Math.sin(a) * v, i - 3, 3, .4, 3); }
  },
  seal(G, i) {                                                        // karta i zacisk stoją; pulsuje żar, kołyszą się wstęgi
    sheet(G); ribbons(G, 1, [0, 1, 1, 0, -1, -1][i]);
    wax(G, [62, 76, 90, 76, 62, 50][i], [200, 214, 232, 214, 200, 184][i]);
  },
  off(G, i) {
    const burn = [0, 0, .12, .34, .56, .78, .95, 1][i];
    if (i < 7) sheet(G, burn);
    if (i < 2) {
      ribbons(G, 1, 0); wax(G, [255, 230][i], [255, 255][i]);
      if (i === 0) flash(G, 11, 13, 255, 8);
      if (i === 1) { flash(G, 14.4, 15.6, 110, 0);
        for (const [x, y, r, l] of [[1.4, 7, 1.2, 7], [-.4, 1.4, 1.9, 7], [-.2, -5.4, 1.3, 9]]) put(G, new THREE.BoxGeometry(l, 1.4, .3), 'ink', x, y, 9, 0, 0, r); }
    } else {                                                          // lak pęka na trzy kawałki i spada
      const cut = [[[-12, 12], [2, 12], [-1, 1], [-12, -3]], [[2, 12], [12, 12], [12, -12], [1, -12], [-1, 1]], [[-12, -3], [-1, 1], [1, -12], [-12, -12]]];
      cut.forEach((q, n) => {
        const t = i - 1.4, vx = [-1.6, 1.7, -.9][n], s = Math.max(0, 1 - Math.max(0, t - 2) * .27); if (s < .2) return;
        const inside = blob.filter(([x, y]) => { let c = false; for (let a = 0, b = q.length - 1; a < q.length; b = a++) if ((q[a][1] > y) !== (q[b][1] > y) && x < (q[b][0] - q[a][0]) * (y - q[a][1]) / (q[b][1] - q[a][1]) + q[a][0]) c = !c; return c; });
        const pts = [...inside, ...(n === 0 ? [[-1, 1]] : n === 1 ? [[-1, 1]] : [[-1, 1]])], cx = [-5, 5, -4][n], cy = [5, 0, -5][n];
        pts.sort((a, b) => Math.atan2(a[1] - cy, a[0] - cx) - Math.atan2(b[1] - cy, b[0] - cx));
        const g = grp(G, cx + vx * t, cy + [1.4, .8, .2][n] * t - .55 * t * t, 6 + n * 4, 0, 0, -vx * .13 * t, s);
        put(g, ext(pts.map(([x, y]) => [x - cx, y - cy]), 1.6, .9), 'wax', 0, 0, 0, 0, 0, 0, Math.max(10, 170 - 34 * t));
      });
      for (const s of [-1, 1]) if (i < 6) { const t = i - 1.4, g = grp(G, s * (3 + t * .8), -11 - t * t * .3, 1, 0, 0, s * .16 * t, 1 - t * .14); put(g, ext([[-2, 6], [2, 6], [2.2, -5], [0, -3], [-2.2, -5]], .5), 'ribbon'); }
    }
    for (let k = 0; k < 16; k++) { const a = hash(k + 2) * TAU, v = 2.5 + 3 * hash(k + 4); spark(G, Math.cos(a) * 7, Math.sin(a) * 8, Math.cos(a) * v, Math.sin(a) * v + 1.6, i - 1 - (k % 4) * .9, 3.4 + 2 * hash(k), .25, 2.6); }
  },
  stamp(G, i) {
    const d = [40, 32, 14, 0, 0, 7, 24, 40, 0, 0][i], sc = [.5, .85, 1, 1, 1, 1, .85, .5, 1, 1][i];
    if (i > 2) sigil(G, 'mark', 9, 2.6, 1, [0, 0, 0, 255, 255, 255, 235, 205, 185, 170][i]);
    if (i < 8) stamper(G, d, sc);
    if (i === 2) for (const x of [-9, -3, 4, 10]) { const g = grp(G, 0, 0, 9, 0, 0, -.42); box(g, 'glow', 1.4, 13 + x % 4, .2, x, 34, 0, 150); }
    if (i > 2 && i < 7) flash(G, [15, 18, 21, 24][i - 3], [18.4, 20.4, 22.4, 25][i - 3], [255, 190, 110, 60][i - 3], i < 5 ? 12 : 0, 2);
    for (let k = 0; k < 22; k++) { const a = hash(k) * TAU, v = 5 + 5 * hash(k + 9); spark(G, Math.cos(a) * 11, Math.sin(a) * 9, Math.cos(a) * v, Math.sin(a) * v * .8 + 1, i - 3 - (k % 3) * .4, 3 + 2 * hash(k + 5), .45, 5); }
  },
};

const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
const flat = (o) => new THREE.ShaderMaterial({ side: THREE.DoubleSide,
  uniforms: { a: { value: new THREE.Vector4(o.m, o.o, o.b, o.burn) } },
  vertexShader: 'varying float z;varying vec3 q;void main(){q=position;vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: `uniform vec4 a;varying float z;varying vec3 q;${NOISE}void main(){float m=a.x,b=a.z>0.?a.z/255.:clamp((z+140.)/90.,0.,1.);
  if(a.w>0.){float n=.62*vn(vec3(q.xy*.32,3.))+.38*(q.y+14.)/28.;n=(n-.15)/.7;if(n<a.w)discard;if(n<a.w+.13){m=${M.glow}.;b=.8;}}
  gl_FragColor=vec4(m/255.,a.y/255.,b,1.);}` });
let r, mat;
export function render(strip, i) {
  const [W, H] = SIZE[strip], F = FOOT[strip];
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
    mat.onBeforeCompile = (s) => {
      s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position;');
      s.fragmentShader = `varying vec3 vq;${NOISE}\n` + s.fragmentShader.replace('#include <color_fragment>',
        '#include <color_fragment>\ndiffuseColor.rgb*=.86+.2*vn(vq*.4+3.)+.08*vn(vq*1.3+9.);');
    };
  }
  r.setSize(W * S, H * S);
  const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H - F, -F, 1, 300);
  cam.position.set(0, 0, 130);
  parts = []; oid = 0; half = W / 2; top = H - F; bottom = -F;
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
