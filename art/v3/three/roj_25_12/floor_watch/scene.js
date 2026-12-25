// Zegarek piętra. Jednostka = komórka sprite'a (110x130, y w górę, oś wskazówki 0,64). Rzut z przodu.
import * as T from 'three';
T.ColorManagement.enabled = false;
const W = 110, H = 130, S = 6, CY = 64;
const M = { iron: 2, dark: 3, case: 4, ink: 6, red: 7, track: 11, recess: 12, face: 16, mark: 17 };
const pose = new URLSearchParams(location.search).get('pose');
const scene = new T.Scene(), meshes = [];
let part = 0;
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, y, z);
  if (o.r) m.rotation.set(...o.r);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part: part % 250 + 1 };
  m.castShadow = m.receiveShadow = true;
  scene.add(m); meshes.push(m);
  return m;
}
const box = (w, h, d, mat, x, y, z, o) => add(new T.BoxGeometry(w, h, d), mat, x, y, z, o);
const cyl = (r, h, mat, x, y, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, h, o.seg || 28), mat, x, y, z, o);
const disc = (r, d, mat, x, y, z, o = {}) => cyl(r, d, mat, x, y, z, { seg: 72, ...o, r: [Math.PI / 2, 0, 0] });
const tor = (R, r, mat, x, y, z, o) => add(new T.TorusGeometry(R, r, 12, 72), mat, x, y, z, o);
const ext = (s, d, b) => new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: b, bevelThickness: b, bevelOffset: -b, bevelSegments: 1 });
const plate = (w, h, c, d, mat, x, y, z) => {
  const s = new T.Shape(), a = w / 2, b = h / 2;
  [[-a + c, -b], [a - c, -b], [a, -b + c], [a, b - c], [a - c, b], [-a + c, b], [-a, b - c], [-a, -b + c]].forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p)));
  return add(ext(s, d, .8), mat, x, y, z);
};
/** Ogniwo: na przemian płasko (owal) i bokiem (kreska). */
function link(x, y, a, i, k = 1) {
  if (i % 2) box(1.7 * k, 5.2 * k, 1.6, 'iron', x, y, 6, { r: [0, 0, a] });
  else tor(2.1 * k, .85 * k, 'iron', x, y, 5, { r: [0, 0, a] }).scale.y = 1.4;
}

if (pose === 'hand') {
  const s = new T.Shape();                                    // lanca jak w ClockNiche (clock_hand_a)
  [[-1.6, -8], [0, -9.5], [1.6, -8], [1, -3], [1, 12.5], [3.4, 15.5], [1, 18.5], [0, 25.5], [-1, 18.5], [-3.4, 15.5], [-1, 12.5], [-1, -3]]
    .forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p)));
  add(ext(s, 1.4, .3), 'ink', 0, CY, 12);
  disc(3.6, 2.4, 'ink', 0, CY, 14, { seg: 32, same: true });
  disc(1.9, 2, 'red', 0, CY, 15.4, { seg: 24 });
} else {
  // łańcuch w górę (okres 12 komórek: pasek x 49–60 można powtarzać w górę) i luźny koniec z krzyżykiem
  for (let i = 0; i < 4; i++) link(0, 131 - i * 6, 0, i);
  const c = new T.CatmullRomCurve3([[-5, 113], [-15, 105.5], [-28, 106], [-39, 112], [-45, 107], [-46.5, 95]].map((p) => new T.Vector3(...p, 0)));
  const n = 17;
  for (let i = 0; i <= n; i++) {
    const p = c.getPointAt(i / n), t = c.getTangentAt(i / n);
    link(p.x, p.y, Math.atan2(t.y, t.x) - Math.PI / 2, i, .62);
  }
  box(2.6, 13, 2, 'red', -46.5, 85.5, 7); box(8, 2.6, 2, 'red', -46.5, 88.5, 7, { same: true });
  // pałąk, szyjka, koronka
  tor(6.4, 1.7, 'case', 0, 111.5, 1);
  cyl(4.2, 5, 'case', 0, 104.6, 0);
  cyl(6, 3, 'dark', 0, 106.2, 2);
  for (let i = -2; i <= 2; i++) box(1, 3, 1, 'case', i * 2.4, 106.2, 8);
  // koperta: toczony, szeroki rant (jasny z lewej-góry, popielaty z prawej-dołu – jak znak zegarka na bębnach)
  const pr = [[33.5, 0], [33.7, 6], [35, 8.4], [36.4, 8.2], [37, 6.8], [38, 6.6], [39, 7], [40.6, 5], [41.8, 1], [41.6, -4], [33.5, -5]];
  const lg = new T.LatheGeometry(pr.map((q) => new T.Vector2(...q)).reverse(), 128); lg.rotateX(Math.PI / 2);
  add(lg, 'case', 0, CY, 0);
  for (let i = 0; i < 12; i++) { const a = (i + .5) * Math.PI / 6; disc(1.2, 2, 'dark', Math.sin(a) * 38, CY + Math.cos(a) * 38, 7, { seg: 16 }); }
  // czarny tor czasu dookoła tarczy (pierścień z gry leży w nim, r 27–33)
  disc(34, 1, 'track', 0, CY, 0);
  disc(26, 2.4, 'face', 0, CY, 1.5);
  add(new T.RingGeometry(23.4, 25.2, 48, 1, Math.PI / 2, Math.PI / 6), 'mark', 0, CY, 3);   // ostatnie 2 z 24 pól
  for (let i = 0; i < 12; i++) {
    const a = i * Math.PI / 6, bars = { 0: 2, 3: 3, 6: 2, 9: 2 }[i] || 1, L = i % 3 ? 3.4 : 5;
    for (let j = 0; j < bars; j++) {
      const o = (j - (bars - 1) / 2) * 2.6, R = 22.8 - L / 2;
      box(1.05, L, .6, 'ink', Math.sin(a) * R + Math.cos(a) * o, CY + Math.cos(a) * R - Math.sin(a) * o, 3.2, { r: [0, 0, -a] });
    }
  }
  disc(4.4, .5, 'mark', 0, CY, 3, { seg: 32 });
  // tabliczka na cyfry: pole 60 x 16 komórek
  for (const s of [-1, 1]) { box(5, 9, 5, 'iron', s * 21, 24, 7); disc(1.2, 1.4, 'case', s * 21, 25.5, 10, { seg: 16 }); }
  plate(72, 22, 3, 6, 'iron', 0, 13, 5);
  plate(65, 19.5, 2, 1.4, 'case', 0, 13, 11.4);
  plate(62.4, 17.4, 1, 1, 'dark', 0, 13, 13);
  plate(60, 16, 0, .6, 'recess', 0, 13, 15);
}

const cam = new T.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 600);
cam.position.set(0, H / 2, 300); cam.lookAt(0, H / 2, 0);
const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.setSize(W * S, H * S); rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const shot = () => { rd.render(scene, cam); return rd.domElement.toDataURL('image/png'); };
const out = {};
for (const m of meshes) m.material = new T.ShaderMaterial({
  uniforms: { a: { value: new T.Vector2(m.userData.mat / 255, m.userData.part / 255) } }, side: T.DoubleSide,
  vertexShader: 'varying float d; void main(){ vec4 p = modelViewMatrix*vec4(position,1.); d=(-p.z-270.)/50.; gl_Position=projectionMatrix*p; }',
  fragmentShader: 'uniform vec2 a; varying float d; void main(){ gl_FragColor=vec4(a,1.-clamp(d,0.,1.),1.); }' });
out.id = shot();
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
for (const m of meshes) m.material = white;
const key = new T.DirectionalLight(0xffffff, 2.5);
key.position.set(-150, 215, 130); key.target.position.set(0, 64, 0); key.castShadow = true;
key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .3;
Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 10, far: 500 });
scene.add(new T.HemisphereLight(0xffffff, 0x222222, .7), key, key.target);
out.lit = shot();
window.out = out; window.ready = true;
