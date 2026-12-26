// PRASA PANCERNA (umiejętność Kruszarki Rogów). 1 jednostka = 1 komórka (2 px pliku); środek klatki = (0,0), y w górę.
// Kamera na wprost, z lekkim pochyleniem; szczęki jadą o CAŁE komórki, więc ich cieniowanie nie migocze.
// Przebiegi: id (R = materiał, G = obiekt, B = głębokość/parametr), lit (światło z lewej-góry).
import * as THREE from 'three';

export const S = 6, COUNT = { cast: 8, press: 11, cracks: 8 };
const SIZE = { cast: [120, 72], press: [144, 88], cracks: [24, 34] };
const M = { iron: 1, plate: 2, steel: 3, tooth: 4, dark: 5, glow: 6, spark: 7, steam: 8, crack: 9, flake: 10, tip: 11 };
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
let parts, oid;

function put(p, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0, b = 0) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: (oid = oid % 250 + 1), b };
  p.add(o); parts.push(o);
  return o;
}
const box = (p, m, x0, x1, y0, y1, z0, z1) => put(p, new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const cyl = (r, h, n = 20, r1 = r) => new THREE.CylinderGeometry(r1, r, h, n);

/** Szczęka: od linii styku (x = 0) na zewnątrz w stronę `s`; zęby zachodzą na siebie. */
function jaw(p, s, x, y, ext) {
  const g = new THREE.Group(); g.position.set(s * x, y, 0); p.add(g);
  const bx = (m, a, b, ...r) => box(g, m, Math.min(s * a, s * b), Math.max(s * a, s * b), ...r);
  // korpus: ściana czołowa, płyta, żebra, okucie
  bx('plate', 4, 9, -18, 18, -6, 8);
  bx('iron', 9, 18, -16, 16, -5, 5);
  bx('steel', 9, 19, 14.2, 17.2, -5, 6.5); bx('steel', 9, 19, -17.2, -14.2, -5, 6.5);
  for (const yy of [-7.5, 7.5]) bx('plate', 9, 17, yy - 1.6, yy + 1.6, 4, 7);
  bx('dark', 10, 16.5, -4.2, 4.2, 4, 5.4);
  for (const yy of [-15, -5, 5, 15]) put(g, new THREE.SphereGeometry(1.25, 10, 8), 'steel', s * 6.6, yy, 8);
  // zęby: lewa szczęka 4, prawa 3 – w przerwach lewej
  const ys = s < 0 ? [-13.5, -4.5, 4.5, 13.5] : [-9, 0, 9];
  for (const yy of ys) {
    put(g, new THREE.CylinderGeometry(.5, 4.1, 10, 4, 1), 'tooth', -s * .8, yy, 3, 0, 0, s * Math.PI / 2);
    put(g, new THREE.CylinderGeometry(.3, 1.2, 3, 4, 1), 'tip', -s * 4.6, yy, 4, 0, 0, s * Math.PI / 2);
  }
  // siłownik: tłok i tuleja (teleskop)
  put(g, cyl(6, 3, 24), 'steel', s * 19, 0, 0, 0, 0, Math.PI / 2);
  put(g, cyl(2.6, ext + 4, 16), 'tip', s * (20 + ext / 2), 0, 0, 0, 0, Math.PI / 2);
  put(g, cyl(5, 11, 24), 'iron', s * (26 + ext), 0, 0, 0, 0, Math.PI / 2);
  put(g, cyl(5.8, 2.4, 24), 'steel', s * (21.6 + ext), 0, 0, 0, 0, Math.PI / 2);
  put(g, cyl(5.8, 2.4, 24), 'steel', s * (31 + ext), 0, 0, 0, 0, Math.PI / 2);
}
/** Iskra: kreska wzdłuż lotu. */
function spark(p, x, y, vx, vy, t, life, g, len, k0 = .35) {
  if (t < 0 || t >= life) return;
  const k = t + k0, X = x + vx * k, Y = y + vy * k - g * k * k, a = Math.atan2(vy - 2 * g * k, vx), q = 1 - t / life;
  put(p, new THREE.BoxGeometry(Math.max(1.3, len * q), q > .5 ? 1.4 : 1.1, 1), 'spark', X, Y, 24, 0, 0, a, Math.round(q * (120 + 80 * hash(x * 9 + vx))));
}
function puff(p, x, y, r, i, z = 10) {
  if (r < .8) return;
  const g = new THREE.IcosahedronGeometry(r, 2);
  put(p, g, 'steam', x, y, z + i * .1, hash(i), hash(i + 3), 0);
}

const press = {
  x: [27, 30, 21, 10, 3, 3, 3, 7, 16, 24, null], dy: [0, 0, 0, 0, 0, 1, -1, 0, 0, 0, 0],
  ext: [2, 0, 6, 12, 16, 16, 16, 12, 7, 2, 0],
};
const build = {
  press(G, i) {
    const x = press.x[i];
    if (x !== null) { jaw(G, -1, x, press.dy[i], press.ext[i]); jaw(G, 1, x, -press.dy[i], press.ext[i]); }
    // żar w szczelinie w chwili zwarcia: zygzak między zębami
    if (i >= 4 && i <= 6) for (let k = 0; k < 8; k++) {
      const y0 = -18 + k * 4.5, a = [k % 2 ? 2.6 : -2.6, y0], b = [k % 2 ? -2.6 : 2.6, y0 + 4.5], w = [2.2, 1.5, 1.2][i - 4];
      put(G, new THREE.BoxGeometry(Math.hypot(5.2, 4.5) + 1, w, 1), 'glow', 0, y0 + 2.25, 16, 0, 0, Math.atan2(b[1] - a[1], b[0] - a[0]), i === 4 ? 200 : 100);
    }
    // iskry: snop w górę i w dół ze szczeliny, każda startuje z innego miejsca i w innej chwili
    for (let k = 0; k < 32; k++) {
      const born = 4 + [1, 0, 1, 2, 1][k % 5 === 1 && k > 18 ? 2 : k % 5], top = k % 5 < 3 ? 1 : -1, a = (hash(k + .5) - .5) * 2.5, v = 6 + 5 * hash(k + 50);
      spark(G, (hash(k + 9) - .5) * 5, top * 15, Math.sin(a) * v, top * Math.cos(a) * v * (top > 0 ? .8 : .45),
        i - born, 3 + Math.floor(hash(k + 31) * 3), .7, 4.5, .9 + 1.5 * hash(k + 17));
    }
  },
  cast(G, i) {
    // para z boków pułapki (pułapka ok. 60 komórek szerokości) i iskry spomiędzy walców
    for (const s of [-1, 1]) for (let k = 0; k < 26; k++) {
      const t = i + .6 - (k % 4) * .55; if (t < 0) continue;
      const u = t / (4.6 + hash(k) * 2.6); if (u >= 1) continue;
      const far = .25 + .75 * hash(k + 5), d = 30 * (1 - (1 - u) ** 2.4) * far;
      puff(G, s * (25 + d), -29 + far * 3 + 11 * u * u * hash(k + 23) + 5 * (hash(k + 8) - .3) * Math.min(1, u * 3),
        (2.2 + 2.8 * hash(k + 11)) * (1 - .3 * far) * Math.min(1, .45 + u * 2) * Math.min(1, (1 - u) * 2.2), k + 1);
    }
    for (let k = 0; k < 26; k++) {
      const a = (hash(k + 3) - .5) * 2.2, v = 5 + 4.5 * hash(k + 40);
      spark(G, (hash(k + 21) - .5) * 20, 4, Math.sin(a) * v, Math.cos(a) * v, i - 1 - (k % 3), 3 + Math.floor(hash(k + 61) * 2), .75, 5, .5 + 1.2 * hash(k + 12));
    }
  },
  cracks(G) {
    // pęknięcia: łamane od środka; parametr b = odległość od środka (biegnący żar w pack.py)
    const seg = (a, b, w, d) => {
      const v = [b[0] - a[0], b[1] - a[1]], L = Math.hypot(...v);
      put(G, new THREE.BoxGeometry(L + w * .6, w, 1), 'crack', (a[0] + b[0]) / 2, (a[1] + b[1]) / 2, 5, 0, 0, Math.atan2(v[1], v[0]), Math.round(Math.min(d, 28) * 8));
    };
    const line = (raw, w) => { const pts = raw.map(([x, y]) => [x * .72, y * .76]); for (let k = 1; k < pts.length; k++) seg(pts[k - 1], pts[k], Math.max(1.1, w * .8 * (1 - .14 * (k - 1))), Math.hypot(...pts[k])); };
    line([[0, 0], [3, 3], [1, 7], [5, 11], [4, 15], [7, 19]], 2.2);
    line([[0, 0], [-3, -3], [-1, -8], [-5, -11], [-4, -16], [-6, -19]], 2.2);
    line([[1, 7], [-4, 9], [-6, 13], [-10, 14]], 1.6);
    line([[3, 3], [8, 2], [10, 5], [13, 4]], 1.6);
    line([[-3, -3], [-8, -1], [-10, -4], [-13, -3]], 1.6);
    line([[-1, -8], [4, -9], [6, -13], [9, -14]], 1.6);
    // odłupane łuski pancerza: kanciaste blaszki w widłach pęknięć
    for (const [x, y, q] of [
      [-3, 4.5, [[-3.5, -2], [1.5, -3], [2.6, .6], [-1.5, 2.6]]], [6.5, 7.5, [[-3, -2.6], [2, -1.8], [2.6, 1.6], [-.6, 2.6]]],
      [2.8, -4.5, [[-2.6, -2.4], [2, -2.6], [3.2, 1.2], [-1, 2.6]]], [-6.5, -7, [[-2.4, -1.4], [2.4, -2.4], [2.2, 1.6], [-1.2, 2.6]]]]) {
      const sh = new THREE.Shape(q.map((v) => new THREE.Vector2(v[0] * .62, v[1] * .62)));
      put(G, new THREE.ExtrudeGeometry(sh, { depth: 1, bevelEnabled: true, bevelSize: .4, bevelThickness: .9, bevelSegments: 1 }), 'flake', x * .74, y * .76, 0, -.25, -.3 * Math.sign(x), 0);
    }
  },
};

const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
const flat = (o) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { a: { value: new THREE.Vector3(o.m, o.o, o.b) } },
  vertexShader: 'varying float z;void main(){vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
  fragmentShader: 'uniform vec3 a;varying float z;void main(){gl_FragColor=vec4(a.x/255.,a.y/255.,a.z>0.?a.z/255.:clamp((z+130.)/60.,0.,1.),1.);}' });
let r, mat;
export function render(strip, i) {
  const [W, H] = SIZE[strip];
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
    mat = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
    mat.onBeforeCompile = (s) => {
      s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position;');
      s.fragmentShader = `varying vec3 vq;${NOISE}\n` + s.fragmentShader.replace('#include <color_fragment>',
        '#include <color_fragment>\ndiffuseColor.rgb*=.66+.42*vn(vq*.45+3.)+.26*vn(vq*1.3+9.);');
    };
  }
  r.setSize(W * S, H * S);
  const pit = strip === 'press' ? .22 : 0, cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300);
  cam.position.set(0, Math.sin(pit) * 100, Math.cos(pit) * 100); cam.lookAt(0, 0, 0);
  parts = []; oid = 0;
  const G = new THREE.Group(), out = {}, sc = new THREE.Scene(); sc.add(G);
  build[strip](G, i);
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const p of parts) p.material = flat(p.userData); snap('id');
  for (const p of parts) { p.material.dispose(); p.material = mat; p.receiveShadow = p.castShadow = p.userData.m < 6 || p.userData.m === 11; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.4); sun.position.set(-70, 110, 95);
  Object.assign(sun.shadow.camera, { left: -90, right: 90, top: 70, bottom: -70, near: 1, far: 400 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .4; sun.castShadow = strip === 'press';
  sc.add(sun, new THREE.HemisphereLight(0xffffff, 0x222222, .8)); snap('lit');
  sun.dispose(); for (const p of parts) p.geometry.dispose();
  return out;
}
