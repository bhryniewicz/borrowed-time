// Klocki panelu (three.js). Układ = px panelu 519×1080 (y w dół), widok na wprost; z ku widzowi. Każda bryła ma lico dokładnie
// w podanych px, a jej wierzch widać nad licem (SH · głębokość) – stąd sloty zostają na miejscu. Kolor nadaje mat.py.
import * as T from 'three';
export const SH = 0.34;
export const MATS = ['nic', 'fuga', 'mur', 'kamien', 'plyta', 'plyta_hi', 'plyta_dn', 'plyta_off', 'zelazo', 'bordo', 'ciemnia', 'kosc', 'czern', 'szklo', 'szata', 'mosiadz', 'zielen', 'rowek'];
const sc = new T.Scene(); let nid = 1, seed = 11;
export const rnd = (a = 0, b = 1) => { seed = (seed * 1664525 + 1013904223) >>> 0; return a + (b - a) * ((seed >>> 8) / 16777216); };
export const gid = () => nid++;
const VS = `varying vec3 vN; varying float vZ; uniform float zf; void main(){ vec4 w = modelMatrix * vec4(position,1.); vZ = w.z; vN = mat3(modelMatrix) * normal; w.y += ${SH} * (zf - w.z); gl_Position = projectionMatrix * viewMatrix * w; }`;
const FS = `varying vec3 vN; varying float vZ; uniform int mode; uniform vec3 idc; void main(){ if (mode == 0) { gl_FragColor = vec4(normalize(vN) * .5 + .5, 1.); } else if (mode == 1) { gl_FragColor = vec4(idc, 1.); } else { float d = clamp((vZ + 100.) / 300., 0., 1.) * 65535.; float h = floor(d / 256.); gl_FragColor = vec4(h / 255., floor(d - h * 256.) / 255., 0., 1.); } }`;
const mode = { value: 0 };
/** Bryła: mat z MATS; o.id – wspólny numer (bez linii między częściami), o.v – odcień −1…1, o.zf – z lica, o.cien. */
export function add(g, mat, o = {}) {
  const m = MATS.indexOf(mat); if (m < 0) throw Error(mat);
  const id = o.id ?? nid++; g.computeBoundingBox();
  const me = new T.Mesh(g, new T.ShaderMaterial({ vertexShader: VS, fragmentShader: FS, side: T.DoubleSide, uniforms: { mode, zf: { value: o.zf ?? g.boundingBox.max.z }, idc: { value: new T.Vector3((id % 256) / 255, (Math.floor(id / 256) * 32 + m) / 255, Math.round(((o.v ?? 0) + 1) * 127.5) / 255) } } }));
  if (o.at) me.position.set(...o.at);
  if (o.rot) me.rotation.set(...o.rot);
  if (o.scale) me.scale.set(...o.scale);
  sc.add(me); return me;
}
/** Obrys [x, y] (y w dół) z otworami → bryła z miękkim brzegiem. */
export function slab(pts, z0, z1, mat, bev = 4, o = {}) {
  const s = new T.Shape(pts.map(([x, y]) => new T.Vector2(x, -y)));
  for (const h of o.holes || []) s.holes.push(new T.Path(h.map(([x, y]) => new T.Vector2(x, -y))));
  const g = new T.ExtrudeGeometry(s, { depth: Math.max(z1 - z0 - bev, .1), bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 5, curveSegments: 24 });
  g.translate(0, 0, z0); return add(g, mat, { zf: z1, ...o });
}
export const rect = (x0, y0, x1, y1, c = 0) => c ? [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]] : [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
export const box = (x0, y0, x1, y1, z0, z1, mat, bev = 4, o = {}) => slab(rect(x0, y0, x1, y1, o.c), z0, z1, mat, bev, o);
export const frame = (x0, y0, x1, y1, t, z0, z1, mat, bev = 4, o = {}) => slab(rect(x0, y0, x1, y1, o.c), z0, z1, mat, bev, { ...o, holes: [rect(x0 + t, y0 + t, x1 - t, y1 - t, Math.max(0, (o.c || 0) - t * .45))] });
export const circle = (x, y, r, n = 64, a0 = 0, a1 = Math.PI * 2) => Array.from({ length: n }, (_, i) => { const a = a0 + (a1 - a0) * i / (a1 - a0 > 6.28 ? n : n - 1); return [x + Math.sin(a) * r, y - Math.cos(a) * r]; });
/** Wycinek pierścienia; kąty w stopniach od góry, zgodnie z zegarem. */
export const arc = (x, y, r0, r1, a0, a1, z0, z1, mat, bev = 4, o = {}) => { const q = Math.PI / 180, n = Math.max(3, Math.ceil((a1 - a0) / 4)); return slab([...circle(x, y, r1, n, a0 * q, a1 * q), ...circle(x, y, r0, n, a0 * q, a1 * q).reverse()], z0, z1, mat, bev, o); };
export const ring = (x, y, r0, r1, z0, z1, mat, bev = 4, o = {}) => slab(circle(x, y, r1, 96), z0, z1, mat, bev, { ...o, holes: [circle(x, y, r0, 96)] });
export const disc = (x, y, r, z0, z1, mat, bev = 3, o = {}) => slab(circle(x, y, r, 64), z0, z1, mat, bev, o);
export const plane = (pts, z, mat, o = {}) => add(new T.ShapeGeometry(new T.Shape(pts.map(([x, y]) => new T.Vector2(x, -y)))).translate(0, 0, z), mat, { zf: z, ...o });
export const ball = (x, y, r, z, mat, o = {}) => add(new T.SphereGeometry(r, 40, 28), mat, { at: [x, -y, z], zf: z, ...o });
export const torus = (x, y, R, r, z, mat, o = {}) => add(new T.TorusGeometry(R, r, 18, 64), mat, { at: [x, -y, z], zf: z, ...o });
/** Bryła obrotowa o pionowej osi: profil [[promień, y], …] z góry na dół. */
export const lathe = (x, prof, z, mat, o = {}) => add(new T.LatheGeometry(prof.map(([r, y]) => new T.Vector2(r, -y)).reverse(), o.seg ?? 48, o.phi ?? 0), mat, { at: [x, 0, z], zf: z + Math.max(...prof.map((p) => p[0])) * .6, ...o });
/** Walec o poziomej osi (x0–x1). */
export const cylx = (x0, x1, y, r, z, mat, o = {}) => add(new T.CylinderGeometry(r, r, x1 - x0, 40).rotateZ(Math.PI / 2), mat, { at: [(x0 + x1) / 2, -y, z], zf: z + r * .5, ...o });
export const tube = (pts, r, mat, o = {}) => add(new T.TubeGeometry(new T.CatmullRomCurve3(pts.map(([x, y, z = 10]) => new T.Vector3(x, -y, z))), 40, r, 16, !!o.closed), mat, { zf: pts[0][2] ?? 10, ...o });
/** Siatka po (u, t) 0…1 → [x, y, z]; gładkie normalne. */
export function sheet(f, mat, o = {}) {
  const N = 48, p = [], ix = [];
  for (let j = 0; j <= N; j++) for (let i = 0; i <= N; i++) { const [x, y, z] = f(i / N, j / N); p.push(x, -y, z); }
  for (let j = 0; j < N; j++) for (let i = 0; i < N; i++) { const a = j * (N + 1) + i; ix.push(a, a + N + 1, a + 1, a + 1, a + N + 1, a + N + 2); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); g.setIndex(ix); g.computeVertexNormals(); return add(g, mat, o);
}
export function makeApi(W, H) {
  const cam = new T.OrthographicCamera(0, W, 0, -H, -500, 500); cam.position.z = 0; cam.updateProjectionMatrix();
  let rd;
  return {
    init(k) { rd = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true }); rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setPixelRatio(1); rd.setSize(W * k, H * k); rd.setClearColor(0, 1); return ['nrm', 'idm', 'dep']; },
    pass(n) { mode.value = ['nrm', 'idm', 'dep'].indexOf(n); rd.render(sc, cam); return rd.domElement.toDataURL('image/png'); },
    meta: () => ({ w: W, h: H, mats: MATS }),
  };
}
