// Zestaw pary: symbol (obłok nad zaworem), manometr kotła, gwizd zaworu bezpieczeństwa.
// 1 jednostka = 1 komórka sprite'a, rzut z przodu. Przebiegi: id (materiał, bryła, głębokość), lit (światło), steam (miękka para).
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 8, M = { iron: 1, brass: 2, red: 3, steam: 4, face: 5, ink: 6, zone: 7, track: 8, warn: 9, label: 10 };
let scene, meshes, part;
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, y, z);
  if (o.r) m.rotation.set(...o.r);
  if (o.s) m.scale.set(...o.s);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part };
  m.castShadow = m.receiveShadow = mat !== 'steam' && !o.flat;
  scene.add(m); meshes.push(m);
  return m;
}
const box = (w, h, d, mat, x, y, z, o) => add(new T.BoxGeometry(w, h, d), mat, x, y, z, o);
const cyl = (r, h, mat, x, y, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, h, o.seg || 40), mat, x, y, z, o);
const disc = (r, d, mat, x, y, z, o = {}) => cyl(r, d, mat, x, y, z, { seg: 72, ...o, r: [Math.PI / 2, 0, 0] });
const tor = (R, r, mat, x, y, z, o) => add(new T.TorusGeometry(R, r, 14, 72), mat, x, y, z, o);
/** Obłok: kule jednej bryły; [x, y, promień, z]. */
function cloud(l, mat = 'steam', z0 = 6) {
  l.forEach(([x, y, r, z = 0], i) => add(new T.SphereGeometry(r, 32, 20), mat, x, y, z0 + z, { same: i > 0, s: [1, 1, .8] }));
}
function wheel(x, y, z, R, r, spokes = true) {
  tor(R, r, 'red', x, y, z);
  if (spokes) { box(R * 2, .9, r, 'red', x, y, z, { same: true }); box(.9, R * 2, r, 'red', x, y, z, { same: true }); }
}

const valve = () => { cyl(3.5, 1.9, 'iron', 0, -2, 0); cyl(2.4, 6, 'iron', 0, -6, 0); cyl(5.5, 2, 'iron', 0, -9.5, 0); wheel(0, -6, 11, 3, .5); };

// --- symbol 28×28 komórek; klatki spoczynku: 0 i 8 = symbol, 1–7 obłok faluje, 9–16 kłębek odrywa się i niknie --------
// słup idzie w górę i kładzie się w prawo; kolejność: szyja, lewy, prawy, środek, szczyt, mały na końcu
const PLUME = [[-.2, .4, 2.3, 1], [-4.4, 3.6, 3.7], [5.2, 4.2, 4], [.4, 3.4, 3.7, 2], [-1.2, 7.2, 3.8, -1], [8.4, 7.2, 2.4, -2]];
const SWAY = [0, .5, 1, 1.2, .9, .3, -.5, -.6, 0], BEAT = [0, .3, .6, .8, .6, .3, .1, 0, 0];
function sym(i) {
  const s = i < 9 ? SWAY[i] : 0, b = i < 9 ? BEAT[i] : 0, u = i > 8 ? (i - 8) / 9 : 0;
  const L = PLUME;
  cloud(L.map(([x, y, r, z], j) => [x + s * Math.max(0, y) / 6, y + b * (y > 5 ? 1 : .3), r + (j === 1 || j === 5 ? b * .4 : 0) - (j === 2 ? b * .3 : 0)
    + (u && j === 4 ? .7 * Math.sin(Math.PI * Math.min(1, u * 2.5)) : 0), z]));
  if (u > .2 && u < .95) {                             // oderwany kłębek
    const q = (u - .2) / .75, r = 2.4 * (1 - q * .75);
    cloud([[-.6 + 3.4 * q, 9.8 + 2.6 * q, r]]);
  }
  valve();
}
// --- ikona 24×24 komórki i mała 12×12: te same bryły, proporcje pod siatkę ------------------------------------------
const icon = () => { cloud(PLUME); valve(); };
function iconS() {
  cloud([[-2.4, 1.6, 1.7], [2.5, 1.7, 1.8], [-.3, 3.2, 1.8], [.2, 1.1, 1.6, 1]]);
  box(2, 5, 2, 'iron', 0, -2.5, 0); box(6, 1, 2, 'red', 0, -2.5, 4, { same: true }); box(4, 1, 2, 'iron', 0, -4.5, 1, { same: true });
}

// --- manometr 80×80 komórek, oś (0, CY) -------------------------------------------------------------------------------
const CY = 4, A0 = -135, A1 = 135, RED = .8;
const rad = (d) => d * Math.PI / 180, on = (d, r) => [Math.sin(rad(d)) * r, CY + Math.cos(rad(d)) * r];
const arc = (r0, r1, d0, d1) => new T.RingGeometry(r0, r1, 64, 1, Math.PI / 2 - rad(d1), rad(d1 - d0));
function frame() {
  // rura z kołnierzem do kotła
  cyl(4.4, 12, 'iron', 0, -30, -4); cyl(8, 3.4, 'iron', 0, -35.8, -2); cyl(6, 2.4, 'brass', 0, -31.6, -1);
  for (const x of [-5.4, 5.4]) disc(.9, 1.4, 'iron', x, -35.8, 6.5, { seg: 14 });
  const pr = [[27, 0], [27.2, 5], [28.6, 7.4], [30.4, 7.6], [32.6, 6.4], [34, 3], [34.2, -4], [27, -5]];
  const lg = new T.LatheGeometry(pr.map((q) => new T.Vector2(...q)).reverse(), 128); lg.rotateX(Math.PI / 2);
  add(lg, 'iron', 0, CY, 0);
  tor(28.2, 1.15, 'brass', 0, CY, 7);
  for (let i = 0; i < 8; i++) { const [x, y] = on(i * 45 + 22.5, 31.6); disc(1.25, 2, 'brass', x, y, 7.6, { seg: 16 }); }
  disc(27.4, 1, 'track', 0, CY, 0);
  disc(26, 2, 'face', 0, CY, 1);
  add(arc(18.6, 24.4, A0 + (A1 - A0) * RED, A1), 'zone', 0, CY, 2.6, { flat: true });
  add(arc(23.4, 24.4, A0, A0 + (A1 - A0) * RED), 'ink', 0, CY, 2.6, { flat: true });
  for (let i = 0; i <= 20; i++) {
    const d = A0 + (A1 - A0) * i / 20, big = i % 4 === 0, L = big ? 5.6 : 2.8, [x, y] = on(d, 24.2 - L / 2);
    box(big ? 1.7 : 1, L, .4, i > 16 ? 'warn' : 'ink', x, y, 3, { r: [0, 0, -rad(d)], flat: true });
  }
  // znak pary w przerwie skali
  cloud([[-4.6, -13, 2.6], [4.8, -13, 2.4], [-1.2, -11.4, 3.4], [2.4, -11.8, 2.9], [0, -13.4, 2.4]], 'label', 1);
  disc(4.6, .6, 'track', 0, CY, 2.4, { seg: 40, flat: true });
}
function needle() {
  const s = new T.Shape();
  [[-1.9, -9.5], [1.9, -9.5], [1.2, -3], [1.6, 0], [.9, 14], [0, 21.5], [-.9, 14], [-1.6, 0], [-1.2, -3]].forEach((p, i) => (i ? s.lineTo(...p) : s.moveTo(...p)));
  add(new T.ExtrudeGeometry(s, { depth: 1.4, bevelEnabled: true, bevelSize: .3, bevelThickness: .3, bevelOffset: 0, bevelSegments: 1 }), 'ink', 0, 0, 10);
  disc(3.7, 2.4, 'brass', 0, 0, 13, { seg: 40 });
  disc(1.6, 2, 'red', 0, 0, 14.6, { seg: 24 });
}

// --- gwizd: 6 klatek, bryła zaworu stoi, dzwon podskakuje o komórkę ---------------------------------------------------
const LIFT = [2, 3, 2, 3, 2, 3];
function vent(i) {
  const l = LIFT[i];
  cyl(13, 4, 'iron', 0, -36, 0); for (const x of [-9.5, -3.2, 3.2, 9.5]) disc(1, 1.4, 'brass', x, -36, 12.5, { seg: 14 });
  cyl(7, 6, 'iron', 0, -31, 0); cyl(9.4, 2.4, 'brass', 0, -27, 0, { top: 10.4 }); cyl(10.4, 1.6, 'iron', 0, -25, 0);
  cyl(1.8, 6, 'iron', 0, -22, 0);
  const pr = [[8.6, 0], [8.8, 7], [7.8, 10], [5, 12.4], [2, 13], [0, 13]];
  add(new T.LatheGeometry(pr.map((q) => new T.Vector2(...q)), 48), 'brass', 0, -23 + l, 0);
  cyl(9.2, 1.4, 'iron', 0, -22 + l, 0); cyl(2.2, 2.6, 'iron', 0, -9.4 + l, 0); disc(2.4, 3, 'red', 0, -7 + l, 0, { seg: 24 });
  // dźwignia z ciężarkiem
  box(1.6, 9, 2, 'iron', 13.2, -26, -2, { r: [0, 0, -.5] }); add(new T.SphereGeometry(2.6, 24, 16), 'iron', 15.4, -21.6 + l * .5, -1);
}
let seed = 1;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
/** Para: miękkie kłęby; faza (i/6 + k)/K – pętla domyka się co do piksela. */
function puffs(i) {
  seed = 77;
  const l = [];
  const jet = (n, x0, y0, vx, vy, r0, r1, bend, K, a0) => {
    for (let j = 0; j < n; j++) {
      const off = j / n, w = rnd() * 2 - 1, w2 = rnd(), e = rnd();
      for (let k = 0; k < K; k++) {
        const t = (((i / 6 + off) % 1) + k) / K, u = 1 - (1 - t) ** 1.7;
        l.push({ x: x0 + vx * u + w * 5 * u + bend * Math.sin(t * 5 + w2 * 3) * t * 2.4, y: y0 + vy * u + e * 7 * t * t + (vy < 20 ? 22 * t * t : 0),
          r: r0 + (r1 - r0) * t * (.7 + .6 * w2), a: a0 * Math.min(1, t * 9 + .5) * (1 - t) ** 1.1, s: w2 * 50 });
      }
    }
  };
  jet(9, -9, -23, -20, 13, 3.4, 13, 1, 2, 1);
  jet(9, 9, -23, 20, 13, 3.4, 13, -1, 2, 1);
  jet(8, 0, -8, 1, 29, 3.2, 10, 1.4, 2, 1);
  return l;
}
const SETS = { sym: [28, 28, 17, sym, 1.5, .5], icon: [24, 24, 1, icon, 1.5, .5], icon_s: [12, 12, 1, iconS], frame: [80, 80, 1, frame], needle: [16, 48, 1, needle, 0, 9], vent: [80, 80, 6, vent] };

const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: true });
rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
window.api = {
  tapes: Object.fromEntries(Object.entries(SETS).map(([k, v]) => [k, v[2]])),
  render(kind, i, pass) {
    const [w, h, , f, ox = 0, oy = 0] = SETS[kind];
    rd.setSize(w * S, h * S, false);
    scene = new T.Scene(); meshes = []; part = 0;
    const cam = new T.OrthographicCamera(-w / 2 + ox, w / 2 + ox, h / 2 + oy, -h / 2 + oy, 1, 400);
    cam.position.set(0, 0, 200);
    if (pass === 'steam') {
      const l = puffs(i).sort((a, b) => a.r - b.r);
      l.forEach((p, j) => {                              // kłąb: płat z jaśniejszą lewą-górą i postrzępionym brzegiem
        const m = new T.Mesh(new T.PlaneGeometry(p.r * 2.6, p.r * 2.6), new T.ShaderMaterial({ transparent: true, depthTest: false,
          uniforms: { a: { value: p.a }, s: { value: p.s } }, vertexShader: 'varying vec2 q;void main(){q=(uv-.5)*2.6;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
          fragmentShader: `varying vec2 q;uniform float a,s;void main(){float g=atan(q.y,q.x);float r=length(q)*(1.+.13*sin(g*3.+s)+.08*sin(g*5.-s*2.));
            float k=smoothstep(1.,.35,r);float l=clamp(.58+(-q.x+q.y)*.5,0.,1.);gl_FragColor=vec4(vec3(l),k*a);}` }));
        m.material.blending = T.CustomBlending; m.material.blendSrc = T.SrcAlphaFactor; m.material.blendDst = T.OneMinusSrcAlphaFactor;
        m.material.blendSrcAlpha = T.OneFactor; m.material.blendDstAlpha = T.OneMinusSrcAlphaFactor;
        m.position.set(p.x, p.y, 0); m.renderOrder = j; scene.add(m);
      });
      // wynik premultiplikowany: czytamy surowe piksele
      const rt = new T.WebGLRenderTarget(w * S, h * S); rd.setRenderTarget(rt); rd.clear(); rd.render(scene, cam);
      const px = new Uint8Array(w * h * S * S * 4); rd.readRenderTargetPixels(rt, 0, 0, w * S, h * S, px); rd.setRenderTarget(null); rt.dispose();
      const c = document.createElement('canvas'); c.width = w * S; c.height = h * S;   // R = jasność*alfa, G = alfa, nieprzezroczyste
      const g = c.getContext('2d'), im = g.createImageData(c.width, c.height);
      for (let y = 0; y < c.height; y++) for (let x = 0; x < c.width; x++) {
        const a = (y * c.width + x) * 4, b = ((c.height - 1 - y) * c.width + x) * 4;
        im.data[a] = px[b]; im.data[a + 1] = px[b + 3]; im.data[a + 3] = 255;
      }
      g.putImageData(im, 0, 0); return c.toDataURL('image/png');
    }
    f(i);
    if (pass === 'id') for (const m of meshes) m.material = new T.ShaderMaterial({ side: T.DoubleSide,
      uniforms: { a: { value: new T.Vector2(m.userData.mat / 255, m.userData.part / 255) } },
      vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-170.)/50.;gl_Position=projectionMatrix*p;}',
      fragmentShader: 'uniform vec2 a;varying float d;void main(){gl_FragColor=vec4(a,1.-clamp(d,0.,1.),1.);}' });
    else {
      for (const m of meshes) m.material = white;
      const key = new T.DirectionalLight(0xffffff, 2.5);
      key.position.set(-110, 150, 120); key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .3;
      Object.assign(key.shadow.camera, { left: -60, right: 60, top: 60, bottom: -60, near: 10, far: 500 });
      scene.add(new T.HemisphereLight(0xffffff, 0x222222, .7), key);
    }
    rd.render(scene, cam);
    return rd.domElement.toDataURL('image/png');
  },
};
window.ready = true;
