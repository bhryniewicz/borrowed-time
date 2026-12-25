// Urwany zawór: kanał R = nr materiału, G = ton (0 cień … 3 blik). Kolory tokenów nakłada dopiero pack.py.
import * as T from 'three';
const S = 32, MAT = { void: 1, red: 2, iron: 3, brass: 4 };
const L = new T.Vector3(-0.62, 0.62, 0.5).normalize();
const toon = (id) => new T.ShaderMaterial({
  side: T.DoubleSide, uniforms: { id: { value: id / 255 }, hi: { value: id === 2 ? 0.62 : id === 3 ? 0.75 : 0.5 }, L: { value: L } },
  vertexShader: 'varying vec3 n; void main(){ n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
  fragmentShader: `uniform float id; uniform float hi; uniform vec3 L; varying vec3 n; void main(){
    if (!gl_FrontFacing) { gl_FragColor = vec4(1./255.,0.,0.,1.); return; }
    float d = dot(normalize(n), L); float t = d > .93 ? 3. : d > hi ? 2. : d > .02 ? 1. : 0.;
    gl_FragColor = vec4(id, t*60./255., 0., 1.); }`,
});
const hull = (w) => new T.ShaderMaterial({
  side: T.BackSide, uniforms: { w: { value: w } },
  vertexShader: 'uniform float w; void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position + normal*w,1.); }',
  fragmentShader: 'void main(){ gl_FragColor = vec4(1./255.,0.,0.,1.); }',
});
const M = Object.fromEntries(Object.entries(MAT).map(([k, v]) => [k, toon(v)]));
function add(g, geo, mat, pos = [0, 0, 0], rot = [0, 0, 0], w = 0.9) {
  const m = new T.Mesh(geo, M[mat]); m.position.set(...pos); m.rotation.set(...rot); g.add(m);
  if (w) { const h = new T.Mesh(geo, hull(w)); h.position.copy(m.position); h.rotation.copy(m.rotation); g.add(h); }
  return m;
}
// koło zaworu w płaszczyźnie XZ, oś Y; jednostka = 1 komórka ikony
function wheel({ R, r, spokes, sw, hub, hubH, a0 = 0 }) {
  const g = new T.Group();
  add(g, new T.TorusGeometry(R, r, 20, 72), 'red', [0, 0, 0], [Math.PI / 2, 0, 0]);
  for (let i = 0; i < spokes; i++) {
    const a = a0 + i * 2 * Math.PI / spokes, s = new T.CylinderGeometry(sw / 2, sw / 2, R, 12);
    const p = new T.Group(); p.rotation.y = a; g.add(p); add(p, s, 'red', [R / 2, 0, 0], [0, 0, Math.PI / 2], 0);
  }
  add(g, new T.CylinderGeometry(hub, hub, hubH, 6), 'brass', [0, 0.6, 0], [0, 0, 0], 0.5);
  return g;
}
// rura wzdłuż +X od 0 do len, koniec wyszarpany
function broken(g, r, len, jag, x0 = 0, dir = 1) {
  const geo = new T.CylinderGeometry(r, r, len, 40, 1, true), p = geo.attributes.position;
  for (let i = 0; i < p.count; i++) if (p.getY(i) > 0) {
    const a = Math.atan2(p.getZ(i), p.getX(i));
    p.setY(i, p.getY(i) + jag * (Math.abs(((a / Math.PI * 2.5 + 7.3) % 1) * 2 - 1) - 0.5) * 2);
  }
  add(g, geo, 'iron', [x0 + dir * len / 2, 0, 0], [0, 0, -dir * Math.PI / 2]);
}
function flange(g, x, r, t, bolts, face = 1) {
  add(g, new T.CylinderGeometry(r, r, t, 40), 'iron', [x, 0, 0], [0, 0, Math.PI / 2]);
  for (let i = 0; i < bolts; i++) {
    const a = (i + 0.5) * 2 * Math.PI / bolts;
    add(g, new T.CylinderGeometry(0.95, 0.95, 1.4, 6), 'brass', [x + face * (t / 2 + 0.4), Math.cos(a) * (r - 1.1), Math.sin(a) * (r - 1.1)], [0, 0, Math.PI / 2], 0.3);
  }
}
const disc = (g, r, pos, rot) => add(g, new T.CylinderGeometry(r, r, 0.2, 40), 'void', pos, rot, 0);
const V = {
  // 1: zasuwa z boku – koło w skrócie na mosiężnym trzpieniu, rura: kołnierz po lewej, przełom z czarnym wnętrzem po prawej
  '1': { w: 22, h: 20, make(g) {
    const k = wheel({ R: 7.4, r: 1.3, spokes: 4, sw: 1.6, hub: 1.8, hubH: 2.4, a0: 0.7 }); k.position.y = 9.6; g.add(k);
    add(g, new T.CylinderGeometry(1.4, 1.4, 10, 16), 'brass', [0, 4.6, 0]);
    add(g, new T.CylinderGeometry(2.4, 2.4, 1.4, 24), 'iron', [0, 1.9, 0]);
    const p = new T.Group(); p.position.y = -1.8; g.add(p);
    broken(p, 2.6, 9.6, 1.5); add(p, new T.CylinderGeometry(2.6, 2.6, 7, 32), 'iron', [-4, 0, 0], [0, 0, Math.PI / 2]);
    flange(p, -7.2, 4.3, 2.8, 4, 1);
    g.rotation.set(0.5, 0, 0, 'ZXY'); g.position.set(0, -3.8, 0);
  } },
  // 2: koło na wprost, na skos przez kadr rura: kołnierz ze śrubami u góry-lewej, przełom u dołu-prawej
  '2': { w: 22, h: 20, make(g) {
    const k = wheel({ R: 5.5, r: 1.4, spokes: 4, sw: 1.7, hub: 1.7, hubH: 2.4 });
    k.rotation.set(1.3, 0, 0, 'ZXY'); k.position.set(0, -0.3, 12); g.add(k); disc(g, 5.4, [0, -0.3, 6], [Math.PI / 2, 0, 0]);
    const p = new T.Group(); p.rotation.set(0, -0.6, -0.72, 'ZYX'); p.position.set(0, 0, -6); g.add(p);
    broken(p, 3.5, 16, 1.5); add(p, new T.CylinderGeometry(3.5, 3.5, 9, 32), 'iron', [-4.5, 0, 0], [0, 0, Math.PI / 2]);
    flange(p, -9.6, 5, 2.2, 6, 1);
  } },
};
V['1s'] = { w: 12, h: 12, make(g) {
  const k = wheel({ R: 4.1, r: 0.9, spokes: 0, sw: 1, hub: 1, hubH: 1.4 }); k.position.y = 5.6; g.add(k);
  add(g, new T.CylinderGeometry(1, 1, 6, 16), 'brass', [0, 2.6, 0], [0, 0, 0], 0);
  const p = new T.Group(); p.position.y = -1.2; g.add(p);
  broken(p, 1.4, 4.8, 0.6); add(p, new T.CylinderGeometry(1.4, 1.4, 4, 32), 'iron', [-2, 0, 0], [0, 0, Math.PI / 2]);
  flange(p, -4, 2.2, 1.8, 0, 1); g.rotation.set(0.62, 0, 0, 'ZXY'); g.position.set(0, -2.2, 0);
} };
V['2s'] = { w: 12, h: 12, make(g) {
  const k = wheel({ R: 3, r: 0.85, spokes: 0, sw: 1, hub: 0.9, hubH: 1.2 });
  k.rotation.set(1.35, 0, 0, 'ZXY'); k.position.set(0, 0, 6); g.add(k); disc(g, 3, [0, 0, 3], [Math.PI / 2, 0, 0]);
  const p = new T.Group(); p.rotation.set(0, -0.3, -0.75, 'ZYX'); p.position.z = -4; g.add(p);
  broken(p, 1.9, 6.6, 0.6); flange(p, -4.8, 2.6, 1.6, 0, 1);
} };
const ren = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
ren.setPixelRatio(1); ren.outputColorSpace = T.LinearSRGBColorSpace; ren.setClearColor(0, 0);
window.api = { frames: 1, data: () => ({ S }), render() {
  const o = {};
  for (const [n, v] of Object.entries(V)) {
    const sc = new T.Scene(), g = new T.Group(); v.make(g); sc.add(g);
    const c = new T.OrthographicCamera(-v.w / 2, v.w / 2, v.h / 2, -v.h / 2, 0.1, 200); c.position.z = 80;
    ren.setSize(v.w * S, v.h * S); ren.render(sc, c); o[n] = ren.domElement.toDataURL();
  }
  return o;
} };
window.ready = true;
