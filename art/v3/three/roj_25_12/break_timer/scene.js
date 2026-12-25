// Stoper przerwy. Jednostka = komórka sprite'a (100x100, y w górę, oś wskazówki 0,56). Rzut dokładnie z przodu.
import * as T from 'three';
T.ColorManagement.enabled = false;
const N = 100, S = 6, CY = 56;
const M = { iron: 2, dark: 3, brass: 4, bone: 5, ink: 6, red: 7, copper: 10, recess: 12, dial: 16, inlay: 17 };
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
const disc = (r, d, mat, x, y, z, o = {}) => cyl(r, d, mat, x, y, z, { seg: 64, ...o, r: [Math.PI / 2, 0, 0] });
const tor = (R, r, mat, x, y, z, o) => add(new T.TorusGeometry(R, r, 12, 72), mat, x, y, z, o);
const plate = (w, h, c, d, mat, x, y, z) => {            // blacha ze ściętymi rogami
  const s = new T.Shape(), a = w / 2, b = h / 2;
  [[-a + c, -b], [a - c, -b], [a, -b + c], [a, b - c], [a - c, b], [-a + c, b], [-a, b - c], [-a, -b + c]].forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p)));
  return add(new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: .8, bevelThickness: .8, bevelOffset: -.8, bevelSegments: 1 }), mat, x, y, z);
};
function gear(R, teeth, mat, x, y, z, rot) {
  const s = new T.Shape(), th = R * .2;
  for (let i = 0; i < teeth; i++) {
    const a = i / teeth * Math.PI * 2, k = Math.PI / teeth;
    for (const [q, r] of [[-.95, R - th], [-.5, R], [.5, R], [.95, R - th]]) {
      const p = [Math.cos(a + q * k) * r, Math.sin(a + q * k) * r];
      if (i === 0 && q === -.95) s.moveTo(...p); else s.lineTo(...p);
    }
  }
  for (let i = 0; i < 5; i++) {
    const a = (i + .3) / 5 * Math.PI * 2, h = new T.Path();
    h.absarc(Math.cos(a) * R * .47, Math.sin(a) * R * .47, R * .17, 0, Math.PI * 2, false); s.holes.push(h);
  }
  const m = add(new T.ExtrudeGeometry(s, { depth: 2.5, bevelEnabled: true, bevelSize: .4, bevelThickness: .4, bevelSegments: 1 }), mat, x, y, z, { r: [0, 0, rot] });
  m.receiveShadow = false;
}
function hand(z) {
  const s = new T.Shape();
  [[-1.1, -7], [1.1, -7], [1.1, 9], [3, 12], [0, 21.5], [-3, 12], [-1.1, 9]].forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p)));
  add(new T.ExtrudeGeometry(s, { depth: 1.2, bevelEnabled: true, bevelSize: .3, bevelThickness: .3, bevelSegments: 1 }), 'brass', 0, CY, z);
  disc(3.1, 2, 'brass', 0, CY - 7, z + .6, { same: true, seg: 32 });
  disc(3.6, 2.4, 'iron', 0, CY, z + 1.6, { seg: 32 });
  disc(1.4, 2, 'red', 0, CY, z + 2.6, { seg: 24 });
}

if (pose === 'hand') hand(12);
else {
  gear(12.5, 9, 'brass', -28.5, 35, -6, .12);
  gear(11, 8, 'copper', 29.5, 37, -5, .2);
  // rogi zamiast przycisków stopera
  for (const s of [-1, 1]) {
    const c = new T.CatmullRomCurve3([[20, 77], [28, 81], [34.5, 87], [35, 94]].map((p) => new T.Vector3(s * p[0], p[1], 0)));
    for (let i = 0; i <= 44; i++) {
      const t = i / 44, p = c.getPoint(t);
      add(new T.SphereGeometry(4.6 * (1 - t * .84), 16, 12), 'bone', p.x, p.y, 0, { same: i > 0 });
    }
    disc(5.6, 5, 'iron', s * 21.8, 77.6, 0, { seg: 24 });
  }
  // pałąk i koronka
  tor(5.4, 1.25, 'iron', 0, 89.6, -1);
  cyl(4.4, 3.5, 'iron', 0, 87.5, 0);
  cyl(5.2, 4.6, 'brass', 0, 91, 1);
  for (let i = -2; i <= 2; i++) box(.8, 4.6, 1, 'dark', i * 2.1, 91, 6);
  // koperta
  disc(31, 9, 'iron', 0, CY, 0);
  tor(28, 3.1, 'iron', 0, CY, 5);
  tor(24.8, 1.5, 'brass', 0, CY, 7.4);
  for (let i = 0; i < 8; i++) { const a = (i + .5) * Math.PI / 4; disc(1.4, 2, 'brass', Math.sin(a) * 28.6, CY + Math.cos(a) * 28.6, 8.6, { seg: 16 }); }
  disc(24, 2, 'dial', 0, CY, 5);
  for (let i = 0; i < 12; i++) {
    if (i === 6 && pose !== 'frame') continue;           // miejsce na znak bez limitu
    const a = i * Math.PI / 6, big = i % 3 === 0, L = big ? 4 : 2.4;
    box(big ? 2 : 1.2, L, .6, 'ink', Math.sin(a) * (22.6 - L / 2), CY + Math.cos(a) * (22.6 - L / 2), 6.2, { r: [0, 0, -a] });
  }
  if (pose === 'frame') {
    disc(1.6, 1, 'dark', 0, CY, 6.2, { seg: 20 });
    // skrzynka na liczbę: pole 36 x 17 komórek
    for (const s of [-1, 1]) box(5, 8, 5, 'iron', s * 13, 25.5, 5);
    plate(46, 23, 3, 6, 'iron', 0, 14.5, 4);
    plate(40, 20, 1.6, 1.4, 'brass', 0, 14.5, 11);
    plate(36, 17, 0, .6, 'recess', 0, 14.5, 13);
    for (const s of [-1, 1]) disc(1.2, 1.4, 'brass', s * 21.4, 14.5, 11.4, { seg: 16 });
  } else {
    // znak nieskończoności na dole tarczy, wskazówka zatrzymana na 12
    const g = [];
    for (let i = 0; i <= 72; i++) { const t = i / 72 * Math.PI * 2, k = 1 + Math.sin(t) ** 2; g.push(new T.Vector3(10.5 * Math.cos(t) / k, 12 * Math.sin(t) * Math.cos(t) / k, 0)); }
    add(new T.TubeGeometry(new T.CatmullRomCurve3(g, true), 120, 1.35, 8, true), 'inlay', 0, CY - 15.6, 6.4);
    hand(8);
    // zawieszka na łańcuchach: pole 64 x 17 komórek na napis z gry
    for (const s of [-1, 1]) for (let i = 0; i < 4; i++) tor(i % 2 ? 1.1 : 1.9, .75, 'iron', s * (21 + i * 1.6), 34 - i * 3.1, 9 + i * .1);
    plate(74, 23, 3, 3, 'iron', 0, 14, 8);
    plate(68, 20, 1.6, 1.4, 'brass', 0, 14, 12);
    plate(64, 17, 0, .6, 'recess', 0, 14, 14);
  }
}

const cam = new T.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 600);
cam.position.set(0, N / 2, 300); cam.lookAt(0, N / 2, 0);
const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.setSize(N * S, N * S); rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const shot = () => { rd.render(scene, cam); return rd.domElement.toDataURL('image/png'); };
const out = {};
for (const m of meshes) m.material = new T.ShaderMaterial({
  uniforms: { a: { value: new T.Vector2(m.userData.mat / 255, m.userData.part / 255) } }, side: T.DoubleSide,
  vertexShader: 'varying float d; void main(){ vec4 p = modelViewMatrix*vec4(position,1.); d=(-p.z-270.)/50.; gl_Position=projectionMatrix*p; }',
  fragmentShader: 'uniform vec2 a; varying float d; void main(){ gl_FragColor=vec4(a,clamp(d,0.,1.),1.); }' });
out.id = shot();
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
for (const m of meshes) m.material = white;
const key = new T.DirectionalLight(0xffffff, 2.5);
key.position.set(-120, 190, 130); key.target.position.set(0, 50, 0); key.castShadow = true;
key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .3;
Object.assign(key.shadow.camera, { left: -70, right: 70, top: 70, bottom: -70, near: 10, far: 500 });
scene.add(new T.HemisphereLight(0xffffff, 0x222222, .75), key, key.target);
out.lit = shot();
window.out = out; window.ready = true;
