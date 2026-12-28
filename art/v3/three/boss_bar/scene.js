// Pasek życia bossa: kamienna belka w żelaznych okuciach z rynną na krew, osobno oprawa medalionu.
// Jednostka = 1 px w grze; (x od lewej, y od góry), z ku widzowi. Rzut równoległy z przodu.
// Przebieg id: R = materiał, G = część. Przebieg lit: samo światło (biały Lambert + cień). Materiały jak w route_nodes_c.
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 8, kind = new URLSearchParams(location.search).get('kind');
const [W, H] = kind === 'frame' ? [668, 82] : [88, 88];
const M = { iron: 1, rail: 2, recess: 3, enamel: 4, rivet: 16, stone: 24 };
const scene = new T.Scene(), meshes = [];
let part = 0;
function add(geo, mat, x = 0, y = 0, z = 0, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, -y, z);
  if (o.r) m.rotation.set(...o.r);
  if (o.s) m.scale.set(...o.s);
  part += 1;
  m.userData = { mat: M[mat], part: part % 250 + 1 };
  m.castShadow = true; m.receiveShadow = true;
  scene.add(m); meshes.push(m);
}
const shape = (p) => { const s = new T.Shape(); p.forEach(([x, y], i) => (i ? s.lineTo(x, -y) : s.moveTo(x, -y))); return s; };
const ext = (p, d, b, mat, z, o = {}) => add(new T.ExtrudeGeometry(o.shape || shape(p), { depth: d, bevelEnabled: b > 0, bevelSize: b,
  bevelOffset: -b, bevelThickness: b, bevelSegments: 4 }), mat, 0, 0, z);
const oct = (x0, y0, x1, y1, c) => [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]];
function frame(x0, y0, x1, y1, c, w, d, mat, z, b = 1) {                      // ościeżnica: ośmiokąt z otworem
  const s = shape(oct(x0, y0, x1, y1, c)), h = new T.Path();
  oct(x0 + w, y0 + w, x1 - w, y1 - w, c - w * .59).reverse().forEach(([x, y], i) => (i ? h.lineTo(x, -y) : h.moveTo(x, -y)));
  s.holes.push(h);
  ext(null, d, b, mat, z, { shape: s });
}
const rivet = (x, y, z, r = 1.7) => add(new T.SphereGeometry(r, 24, 18), 'rivet', x, y, z, { s: [1, 1, .7] });

if (kind === 'frame') {
  // kamienne ciosy belki, symetrycznie względem środka rynny (x = 357); nierówne tylko wyszczerbienia
  const cuts = [44, 150, 262, 452, 564, 650], nick = [3, 4.5, 3, 5, 3];
  for (let i = 0; i < cuts.length - 1; i++) {
    const [a, b, n] = [cuts[i], cuts[i + 1], nick[i]];
    ext([[a + n, 18], [b - 2, 18], [b, 20.5], [b, 64 - n * .6], [b - n, 64], [a + 2, 64], [a, 62], [a, 18 + n * .8]], 4, 1.6, 'stone', -4);
  }
  // rynna na krew
  ext(oct(78, 24, 636, 58, 6), .4, 0, 'recess', 1.4);
  frame(77, 23, 637, 59, 7, 4.2, 5, 'iron', 1, 1.3);
  // prawy koniec: osobne żelazne okucie, od ramy rynny ten sam odstęp co medalion po lewej – nic na siebie nie wchodzi
  ext([[642, 12], [655, 12], [663, 20], [663, 62], [655, 70], [642, 70]], 5, 1.6, 'iron', -1);
  ext([[647, 18], [653, 18], [658, 23], [658, 59], [653, 64], [647, 64]], .5, .3, 'rail', 5);
  rivet(652.5, 25, 5.8); rivet(652.5, 57, 5.8);
  // klamry trzymające rynnę – poza polem życia
  for (const x of [117, 237, 357, 477, 597]) {
    ext([[x - 7, 15.5], [x + 7, 15.5], [x + 5.8, 25], [x - 5.8, 25]], 6, 1.2, 'iron', 2);
    rivet(x, 20.4, 9.4, 1.5);
    ext([[x - 5.8, 57], [x + 5.8, 57], [x + 7, 66.5], [x - 7, 66.5]], 6, 1.2, 'iron', 2);
    rivet(x, 61.6, 9.4, 1.5);
  }
} else {                                                                     // medalion (87,5% robi medals.py)
  const x0 = 5, x1 = 83, y0 = 9, y1 = 84;
  ext(oct(x0 + 3, y0 + 3, x1 - 3, y1 - 3, 13), .4, 0, 'recess', 0);
  frame(x0, y0, x1, y1, 15, 7, 8, 'iron', 0, 2);
  ext(oct(x0 + 8, y0 + 8, x1 - 8, y1 - 8, 10), .6, .4, 'enamel', .6);
  const k = 6.4;
  for (const [x, y] of [[x0 + 2.8 + k, y0 + 2.8 + k], [x1 - 2.8 - k, y0 + 2.8 + k], [x0 + 2.8 + k, y1 - 2.8 - k], [x1 - 2.8 - k, y1 - 2.8 - k]]) rivet(x, y, 11.6, 2);
}
const cam = new T.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 900);
cam.position.set(W / 2, -H / 2, 300); cam.lookAt(W / 2, -H / 2, 0);
const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.setSize(W * S, H * S); rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const shot = () => { rd.render(scene, cam); return rd.domElement.toDataURL('image/png'); };
const out = {};
for (const m of meshes) m.material = new T.ShaderMaterial({ side: T.DoubleSide,
  uniforms: { a: { value: new T.Vector3(m.userData.mat / 255, m.userData.part / 255, 0) } },
  vertexShader: 'void main(){ gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: 'uniform vec3 a; void main(){ gl_FragColor=vec4(a,1.); }' });
out.id = shot();
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
for (const m of meshes) m.material = white;
const key = new T.DirectionalLight(0xffffff, 2.4), R = W / 2 + 40;
key.position.set(W / 2 - 95, 85, 190); key.target.position.set(W / 2, -H / 2, 0); key.castShadow = true;
key.shadow.mapSize.set(W > 100 ? 8192 : 2048, 2048); key.shadow.normalBias = .25; key.shadow.radius = 2;
Object.assign(key.shadow.camera, { left: -R, right: R, top: 90, bottom: -90, near: 1, far: 900 });
scene.add(new T.HemisphereLight(0xffffff, 0x333333, .8), key, key.target);
out.lit = shot();
window.out = out; window.ready = true;
