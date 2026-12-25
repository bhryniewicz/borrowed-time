// Szczęka rozbitej pułapki. 1 jednostka = 1 komórka ikony; kadr 22×20 (duża) i 12×12 (mała, uproszczona bryła).
// Jeden przebieg: R = materiał, G = warstwa (kontur między bryłami), B = światło z lewej-góry (schodki robi pack.py).
import * as THREE from 'three';
const IRON = 1, TOOTH = 2, BRASS = 3, BRASS_D = 4, RED = 5, HOLE = 6, MARK = 7, CORD = 8;
const mat = (m, layer) => new THREE.ShaderMaterial({
  side: THREE.DoubleSide, uniforms: { m: { value: m / 10 }, l: { value: layer / 10 } },
  vertexShader: 'varying vec3 p; void main(){ vec4 w=modelMatrix*vec4(position,1.); p=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }',
  fragmentShader: `varying vec3 p; uniform float m,l; void main(){ vec3 n=normalize(cross(dFdx(p),dFdy(p)));
    if(n.z<0.) n=-n; gl_FragColor=vec4(m,l,clamp(dot(n,normalize(vec3(-.62,.62,.48))),0.,1.),1.); }`,
});
const mesh = (g, m, l) => new THREE.Mesh(g, mat(m, l));
const poly = (pts, d, bev, m, l) => {
  const g = new THREE.ExtrudeGeometry(new THREE.Shape(pts.map((p) => new THREE.Vector2(...p))),
    { depth: d, bevelEnabled: bev > 0, bevelSize: bev, bevelOffset: -bev, bevelThickness: bev, bevelSegments: 1 });
  return mesh(g, m, l);
};
const at = (o, x, y, z = 0, r = 0) => { o.position.set(x, y, z); o.rotation.z = r; return o; };
const RAD = Math.PI / 180;

// łuk szczęki: a0..a1 stopnie, przełom na końcu a1 (ząbkowany)
function arc(R, r, a0, a1, bev) {
  const p = [], n = 28;
  for (let i = 0; i <= n; i++) { const a = (a0 + (a1 - a0) * i / n) * RAD; p.push([R * Math.cos(a), R * Math.sin(a)]); }
  const jag = [[0.7, 5], [0.45, -5], [0.2, 4]];
  for (const [t, da] of jag) { const a = (a1 + da) * RAD, q = r + (R - r) * t; p.push([q * Math.cos(a), q * Math.sin(a)]); }
  for (let i = n; i >= 0; i--) { const a = (a0 + (a1 - a0) * i / n) * RAD; p.push([r * Math.cos(a), r * Math.sin(a)]); }
  return poly(p, 2, bev, IRON, 1);
}
// ząb: ostrosłup czworoboczny, krawędź do widza – lewa ścianka jasna, prawa ciemna
function tooth(w, h) {
  const g = new THREE.ConeGeometry(w / 2, h, 4); g.translate(0, h / 2, 0);
  return mesh(g, TOOTH, 1);
}
function spring(n, w, pitch, l) {
  const g = new THREE.Group();
  for (let i = 0; i < n; i++) {
    const c = mesh(new THREE.BoxGeometry(w, pitch / 2, 2), BRASS, l); c.position.y = -pitch * i; g.add(c);
    const d = mesh(new THREE.BoxGeometry(w - 1.6, pitch / 2, 1), BRASS_D, l); d.position.y = -pitch * (i + 0.5); g.add(d);
  }
  return g;
}
// zawieszka: ścięte górne rogi, oczko, numer
function tag(w, h, l, mark = true) {
  const g = new THREE.Group(), c = w * 0.28;
  g.add(poly([[-w / 2, -h], [w / 2, -h], [w / 2, -c], [w / 2 - c, 0], [-w / 2 + c, 0], [-w / 2, -c]], 0.6, 0.55, RED, l));
  g.add(at(mesh(new THREE.BoxGeometry(1, 1, 1), HOLE, l), w % 4 ? 0.5 : 0, -1.5, 1.6));
  if (mark) {                   // dwie linijki numeru i sznurek do żelaza
    g.add(at(mesh(new THREE.BoxGeometry(4, 1, 1), MARK, l), 0, -h + 3.5, 1.6));
    g.add(at(mesh(new THREE.BoxGeometry(2, 1, 1), MARK, l), -1, -h + 1.5, 1.6));
    g.add(at(mesh(new THREE.BoxGeometry(1, 3, 1), CORD, l), 0.5, 1.5, 0));
  }
  return g;
}
const pivot = (R, l) => {
  const g = new THREE.Group();
  const c = mesh(new THREE.CylinderGeometry(R * 0.6, R, 1.6, 8), BRASS, l); c.rotation.x = Math.PI / 2; g.add(c);
  g.add(at(mesh(new THREE.BoxGeometry(R * 0.7, R * 0.7, 1), HOLE, l), 0, 0, 1.5));
  return g;
};

const teeth = (j, r, list, w, h) => list.forEach((a) =>
  j.add(at(tooth(w, h), r * Math.cos(a * RAD), r * Math.sin(a * RAD), 0.4, (a + 90) * RAD)));

export function build(kind) {
  const s = new THREE.Group(), j = new THREE.Group();
  s.add(j);
  if (kind === '1') {            // rozwarta dolna szczęka (kły w górę), pod nią wyrwana sprężyna i zawieszka
    j.add(arc(10.2, 6.6, 176, 352, 1.1));
    [[-4, 6], [0, 7.6], [4, 6]].forEach(([x, h]) => j.add(at(tooth(4, h), x, -Math.sqrt(43.5 - x * x) - 0.6, 0.4)));
    at(j, 11, 17.4);
    s.add(at(spring(4, 5, 2, 2), 3.5, 9.5, 4));
    s.add(at(tag(6, 7, 3), 17, 8, 6));
  } else if (kind === '2') {     // wysoki pałąk, zęby do środka, mosiężny sworzeń, zawieszka na przełomie
    j.add(arc(10.4, 6.6, 214, 22, 1.1));
    teeth(j, 7, [178, 125, 72], 4.4, 5);
    at(j, 10.6, 8.8);
    s.add(at(pivot(3.2, 2), 4, 4, 4));
    s.add(at(tag(6, 8, 3), 18, 9, 6));
  } else if (kind === '1_s') {
    j.add(arc(5.2, 3.2, 176, 352, 0.6));
    [-1.5, 1.5].forEach((x) => j.add(at(tooth(3, 4), x, -3.4, 0.4)));
    at(j, 6, 9);
    s.add(at(tag(4, 4, 3, false), 9, 5, 6));
  } else {
    j.add(arc(5.2, 3.2, 235, 15, 0.6));
    teeth(j, 3.5, [178, 95], 2.8, 3.2);
    at(j, 6, 6);
    s.add(at(tag(4, 5, 3, false), 9, 6, 6));
  }
  return s;
}
export function shoot(kind) {
  const [w, h] = kind.endsWith('_s') ? [12, 12] : [22, 20], K = 48;
  const r = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true, premultipliedAlpha: false });
  r.outputColorSpace = THREE.LinearSRGBColorSpace;
  r.setSize(w * K, h * K); r.setClearColor(0, 0);
  const cam = new THREE.OrthographicCamera(0, w, h, 0, 0.1, 100); cam.position.z = 50;
  const sc = new THREE.Scene(); sc.add(build(kind)); r.render(sc, cam);
  return r.domElement.toDataURL('image/png');
}
