// Koło zaworu – 10 odmian ikony Złomu. Kanał R = materiał, G = ton (0 cień, 1 średni, 2 jasny); kolory nakłada pack.py.
import * as T from 'three';
const S = 32, MAT = { void: 1, red: 2, iron: 3 };
const L = new T.Vector3(-0.62, 0.62, 0.5).normalize();
const toon = (id, flat = 0) => new T.ShaderMaterial({
  side: T.DoubleSide, uniforms: { id: { value: id / 255 }, L: { value: L }, fl: { value: flat }, hi: { value: id === 3 ? 0.55 : 0.84 } },
  vertexShader: 'varying vec3 n; void main(){ n = normalMatrix * normal; gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
  fragmentShader: `uniform float id; uniform float fl; uniform float hi; uniform vec3 L; varying vec3 n; void main(){
    if (!gl_FrontFacing) { gl_FragColor = vec4(1./255.,0.,0.,1.); return; }
    float d = dot(normalize(n), L); float t = fl > .5 ? 1. : d > hi ? 2. : d > .06 ? 1. : 0.;
    gl_FragColor = vec4(id, t*60./255., 0., 1.); }`,
});
const hull = (w) => new T.ShaderMaterial({
  side: T.BackSide, uniforms: { w: { value: w } },
  vertexShader: 'uniform float w; void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position + normal*w,1.); }',
  fragmentShader: 'void main(){ gl_FragColor = vec4(1./255.,0.,0.,1.); }',
});
const M = Object.fromEntries(Object.entries(MAT).map(([k, v]) => [k, toon(v)]));
M.redF = toon(2, 1); M.ironF = toon(3, 1);   // szprychy: jeden ton, bez drobnicy
function add(g, geo, mat, pos = [0, 0, 0], rot = [0, 0, 0], w = 0) {
  const m = new T.Mesh(geo, M[mat]); m.position.set(...pos); m.rotation.set(...rot); g.add(m);
  if (w) { const h = new T.Mesh(geo, hull(w)); h.position.copy(m.position); h.rotation.copy(m.rotation); g.add(h); }
}
const cyl = (r, h, n = 40) => new T.CylinderGeometry(r, r, h, n);
// koło w płaszczyźnie XY, przodem do +Z; 1 jednostka = 1 komórka ikony. gap = [środek, szerokość] wyrwy, cut = urwane szprychy
function wheel(o) {
  const { mat = 'red', hubMat = mat, R, r, n, sw, hub, hole = 0, a0 = 0, depth = 1.6, gap, cut = {}, w = 0, back = 0 } = o, g = new T.Group();
  const arc = gap ? 2 * Math.PI - gap[1] : 2 * Math.PI, t = new T.TorusGeometry(R, r, 20, 96, arc);
  add(g, t, mat, [0, 0, 0], [0, 0, gap ? gap[0] + gap[1] / 2 : 0], w);
  for (let i = 0; i < n; i++) {
    const p = new T.Group(), l = R * (cut[i] ?? 1); p.rotation.z = a0 + i * 2 * Math.PI / n; g.add(p);
    add(p, cyl(sw / 2, l, 16), mat + 'F', [l / 2, 0, -0.2], [0, 0, Math.PI / 2]);
  }
  add(g, cyl(hub, depth), hubMat, [0, 0, r * 0.7], [Math.PI / 2, 0, 0], w);
  if (hole) add(g, cyl(hole, 0.1, 4), 'void', [0, 0, r * 0.7 + depth / 2 + 0.1], [Math.PI / 2, Math.PI / 4, 0]);
  if (back) add(g, cyl(back, 0.1), 'void', [0, 0, -r - 0.6], [Math.PI / 2, 0, 0]);
  return g;
}
const put = (g, o, x, y, z) => { o.position.set(x, y, z); g.add(o); return o; };
const X = Math.PI / 4, Y = Math.PI / 2;
const four = { R: 8.35, r: 1.65, n: 4, sw: 2.4, hub: 2.6, hole: 1.5, a0: X }, three = { R: 7.7, r: 2.3, n: 3, sw: 2.6, hub: 2.5, hole: 1.5, a0: Y };
const tilt = { R: 9.7, r: 1.7, n: 4, sw: 2.2, hub: 2.7, a0: 0.42, depth: 2.2 };
const GREY = { mat: 'iron', hubMat: 'red' };
const f = (o) => (g) => g.add(wheel(o));
const slant = (o) => (g) => { const k = wheel(o); k.rotation.set(-0.82, 0, 0.42, 'ZXY'); g.add(k); };
const W = { w: 28, h: 22 };
const V = {
  a1: { ...W, make: f(four) }, a2: { ...W, make: slant(tilt) }, a3: { ...W, make: f(three) },
  b1: { ...W, make: f({ ...four, ...GREY }) }, b2: { ...W, make: slant({ ...tilt, ...GREY }) }, b3: { ...W, make: f({ ...three, ...GREY }) },
  // koło z góry-przodu na trzpieniu, pod nim krótki trójnik z kołnierzami
  c1: { ...W, make(g) {
    const k = put(g, wheel({ R: 9.1, r: 1.5, n: 3, sw: 2.2, hub: 2.4, a0: -Y, depth: 1.2, w: 0.9 }), 0, 4.6, 0); k.rotation.set(-1.02, 0, 0);
    add(g, cyl(1.6, 5), 'iron', [0, -3, -14]);
    add(g, cyl(2, 12), 'iron', [0, -7, -14], [0, 0, Y]);
    for (const s of [-1, 1]) add(g, cyl(3, 2.6), 'iron', [s * 6.7, -7, -14], [0, 0, Y], 0.9);
  } },
  // koło na wprost, zza niego kolanko w dół i w prawo
  c2: { ...W, make(g) {
    put(g, wheel({ R: 5.6, r: 1.4, n: 4, sw: 1.8, hub: 1.9, a0: X, w: 0.9, back: 5.6 }), -2, 3.5, 10);
    add(g, new T.TorusGeometry(2.6, 2.3, 20, 40, Y), 'iron', [0.6, -4.7, 0], [0, 0, Math.PI]);
    add(g, cyl(2.3, 5), 'iron', [-2, -2.2, 0]);
    add(g, cyl(2.3, 6), 'iron', [3.4, -7.3, 0], [0, 0, Y]); add(g, cyl(3.1, 2.6), 'iron', [7.3, -6.9, 0], [0, 0, Y], 0.9);
  } },
  d1: { ...W, make: f({ ...four, mat: 'iron', gap: [0.62, 0.95], cut: { 0: 0.62 } }) },
  d2: { ...W, make(g) {
    put(g, wheel({ mat: 'iron', R: 6.2, r: 1.4, n: 4, sw: 1.8, hub: 2, a0: X, back: 6.2 }), 4.4, 2.4, -8);
    put(g, wheel({ R: 6.6, r: 1.4, n: 4, sw: 1.9, hub: 2, a0: X, w: 0.9, back: 6.6 }), -3, -2, 8);
  } },
};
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
