// Kruszarka Rogów. 1 jednostka ≈ 1 komórka sprite'a (2 px w grze); oś walców = x, ziemia y = 0, przód +z.
// Przebiegi: id (R = materiał, G = obiekt), nrm (normalna + głębokość w alfie osobno: dep), lit (światło białe), glow (żar).
import * as THREE from 'three';

export const N = 120, S = 8;
const M = { iron: 1, stone: 2, bone: 3, brass: 4, cloth: 5, glass: 6, dark: 7, steel: 8, sign: 9, rubble: 10, spike: 11 };
const hash = (n) => { const s = Math.sin(n * 127.1 + 11.7) * 43758.5453; return s - Math.floor(s); };
let parts, oid;

function put(parent, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
  const o = new THREE.Mesh(geo, null);
  o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.userData = { m: M[m], o: (oid = oid % 250 + 1) };
  parent.add(o); parts.push(o);
  return o;
}
const box = (p, m, x0, x1, y0, y1, z0, z1) => put(p, new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), m, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
const cyl = (r0, r1, h, n = 40, open = false) => new THREE.CylinderGeometry(r1, r0, h, n, 1, open);
/** Belka między dwoma punktami. */
function bar(p, m, a, b, w, d = w, round = false) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b), v = B.clone().sub(A);
  const o = put(p, round ? cyl(w / 2, w / 2, v.length(), 16) : new THREE.BoxGeometry(w, v.length(), d), m);
  o.position.copy(A).addScaledVector(v, .5);
  o.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), v.normalize());
  return o;
}
const pipe = (p, m, pts, r) => put(p, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((q) => new THREE.Vector3(...q)), false, 'catmullrom', .25), 60, r, 14), m);
/** Róg: zwężający się łuk z pierścieniami; `turn` = ile radianów się zawija. */
function horn(p, x, y, z, len, r, turn, rx, ry, rz) {
  const g = new THREE.CylinderGeometry(1, 1, 1, 14, 28), a = g.attributes.position, R = len / Math.abs(turn), sg = Math.sign(turn);
  for (let i = 0; i < a.count; i++) {
    const t = a.getY(i) + .5, w = t * Math.abs(turn), q = r * (1 - t * .92) * (1 + .1 * Math.sin(t * 44) * (1 - t));
    const d = a.getX(i) * q;
    a.setXYZ(i, sg * (R - (R - d * sg) * Math.cos(w)), (R - d * sg) * Math.sin(w), a.getZ(i) * q);
  }
  g.computeVertexNormals();
  return put(p, g, 'bone', x, y, z, rx, ry, rz);
}
/** Koło boczne: gruba obręcz, szprychy, piasta, zęby. */
function wheel(p, x, R, w, teeth, turn) {
  const g = new THREE.Group(); g.position.set(x, 0, 0); g.rotation.x = turn; p.add(g);
  const prof = [[R - 5.5, -w / 2], [R, -w / 2], [R, w / 2], [R - 5.5, w / 2], [R - 5.5, -w / 2]].map(([a, b]) => new THREE.Vector2(a, b));
  put(g, new THREE.LatheGeometry(prof, 72), 'iron', 0, 0, 0, 0, 0, Math.PI / 2);
  for (const s of [-1, 1]) put(g, new THREE.TorusGeometry(R - .6, .9, 8, 72), 'steel', s * w / 2, 0, 0, 0, Math.PI / 2, 0);
  put(g, cyl(R - 5, R - 5, 1, 48), 'dark', 2, 0, 0, 0, 0, Math.PI / 2);
  for (let i = 0; i < 6; i++) {
    const a = i / 6 * Math.PI * 2 + .3;
    bar(g, 'iron', [-w / 2 + 2, Math.cos(a) * 3, Math.sin(a) * 3], [-w / 2 + 2, Math.cos(a) * (R - 5), Math.sin(a) * (R - 5)], 3, 3);
  }
  put(g, cyl(5.5, 5.5, w + 3, 24), 'iron', 0, 0, 0, 0, 0, Math.PI / 2);
  put(g, cyl(2.8, 2.8, w + 6, 16), 'brass', 0, 0, 0, 0, 0, Math.PI / 2);
  for (let i = 0; i < teeth; i++) {
    const a = i / teeth * Math.PI * 2;
    put(g, cyl(2.4, .7, 5.4, 8), 'spike', 0, Math.cos(a) * (R + 1.8), Math.sin(a) * (R + 1.8), a, 0, 0);
  }
}
/** Walec miażdżący z rzędami długich kolców. */
function roller(p, x, R, w, rows, turn, off) {
  const g = new THREE.Group(); g.position.set(x, 0, 0); g.rotation.x = turn; p.add(g);
  const prof = [[0, -w / 2], [R - 2, -w / 2], [R, -w / 2 + 1.5], [R, w / 2 - 1.5], [R - 2, w / 2], [0, w / 2]].map(([a, b]) => new THREE.Vector2(a, b));
  put(g, new THREE.LatheGeometry(prof, 60), 'iron', 0, 0, 0, 0, 0, Math.PI / 2);
  for (let i = 0; i < rows; i++) for (const s of [-1, 1]) {
    const a = (i + (s > 0 ? .5 : 0) + off) / rows * Math.PI * 2;
    put(g, cyl(2.3, .25, 9, 8), 'spike', s * w * .24, Math.cos(a) * (R + 3.6), Math.sin(a) * (R + 3.6), a, 0, 0);
    put(g, cyl(2.9, 2.6, 1.4, 10), 'iron', s * w * .24, Math.cos(a) * (R + .3), Math.sin(a) * (R + .3), a, 0, 0);
  }
}

function build(f) {
  parts = []; oid = 0;
  const G = new THREE.Group();
  // cokół z ciosów
  for (let r = 0; r < 2; r++) {
    let x = -45, i = 0;
    while (x < 45) {
      const w = Math.min(45 - x, 13 + 7 * hash(r * 31 + i * 3.7 + 2)), j = hash(r * 9 + i * 5.1);
      box(G, 'stone', x + .35, x + w - .35, r * 7.5, r * 7.5 + 7.1, -20, 20 + j * 1.4 - r * 1.6);
      x += w; i++;
    }
  }
  box(G, 'dark', -44, 44, 0, 14, -19, 18.5);
  // żelazna rama: belki, słupy, zastrzały
  box(G, 'iron', -47, 47, 14.8, 19, 19, 24);
  box(G, 'iron', -47, 47, 14.8, 19, -24, -19);
  for (const x of [-45, -20, 20, 45]) {
    box(G, 'iron', x - 2.6, x + 2.6, 0, 15, 20, 25);
    box(G, 'iron', x - 3.6, x + 3.6, 0, 2.6, 19, 26.5);
    put(G, new THREE.SphereGeometry(1.2, 8, 6), 'steel', x, 17, 24.3);
  }
  const Y = 43, sp = f ? 1 : 0;
  for (const x of [-20.5, 20.5]) for (const z of [-15, 15]) {
    bar(G, 'iron', [x, 18, z * 1.35], [x, 73, z * .8], 3.6, 3.6);
  }
  // walce
  const D = new THREE.Group(); D.position.y = Y; G.add(D);
  put(D, cyl(4, 4, 92, 20), 'iron', 0, 0, 0, 0, 0, Math.PI / 2);
  wheel(D, -31, 26, 9, 14, sp * Math.PI / 14);
  wheel(D, 31, 26, 9, 14, sp * Math.PI / 14);
  roller(D, -9.6, 18.5, 16, 9, sp * Math.PI / 9, .1);
  roller(D, 9.6, 18.5, 16, 9, sp * Math.PI / 9, .35);
  // lej zasypowy
  box(G, 'iron', -23, 23, 70, 75, -15, 15);
  const hop = put(G, cyl(17, 27, 17, 4, true).toNonIndexed(), 'iron', 0, 83, 0, 0, Math.PI / 4, 0);
  hop.geometry.computeVertexNormals();
  for (const [a, b] of [[[-20, 19.5], [20, 19.5]], [[-20, -19.5], [20, -19.5]], [[-19.5, -20], [-19.5, 20]], [[19.5, -20], [19.5, 20]]])
    bar(G, 'steel', [a[0], 92, a[1]], [b[0], 92, b[1]], 3, 3.4);
  for (const x of [-7, 7]) bar(G, 'steel', [x * .8, 75.5, 12.6], [x * 1.25, 91, 19.6], 2, 1.2);
  box(G, 'dark', -17, 17, 84, 86, -17, 17);
  horn(G, -7, 85, 5, 25, 5, -1.35, .1, 0, -.1);
  horn(G, 6, 84, 7, 25, 5, 1.7, .1, .2, .1);
  horn(G, 2, 84, -8, 22, 4.6, -1.3, -.1, .5, -.1);
  horn(G, 13, 85, -5, 15, 4, 1.2, 0, 0, 0);
  // wziernik pieca z przodu
  box(G, 'iron', -42, -27, 19, 23, 14, 30);
  box(G, 'iron', -41, -28, 23, 37, 26, 29);
  box(G, 'dark', -40, -29, 23, 36, 25, 27);
  box(G, 'glass', -38.2, -30.8, 25.6, 34.4, 28.6, 29.4);
  bar(G, 'iron', [-34.5, 25, 30], [-34.5, 35, 30], 1.1);
  box(G, 'steel', -42, -27, 36.5, 38.5, 24, 30);
  // proporzec
  bar(G, 'iron', [-52, 0, 2], [-52, 72, 2], 3.2, 3.2);
  box(G, 'iron', -55, -49, 0, 4, -1, 5);
  bar(G, 'iron', [-69, 69, 2], [-46, 69, 2], 2.6, 2.6);
  put(G, new THREE.ConeGeometry(2.4, 6, 8), 'steel', -52, 75, 2);
  const sh = new THREE.Shape();
  [[-67, 68], [-55.5, 68], [-55.5, 36], [-58, 41], [-61, 33], [-64, 40], [-67, 35]].forEach(([x, y], i) => (i ? sh.lineTo(x, y) : sh.moveTo(x, y)));
  put(G, new THREE.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false }), 'cloth', 0, 0, 3.2, 0, 0, 0);
  box(G, 'sign', -62.2, -60.4, 47, 61, 4, 4.6); box(G, 'sign', -64.4, -58.2, 55, 57, 4, 4.6);
  // rura z zaworem po prawej
  pipe(G, 'iron', [[41, 8, 21], [53, 8, 21], [54.5, 12, 20], [54.5, 36, 10], [54.5, 43, 5], [50, 43, 0], [44, 43, 0]], 2.7);
  put(G, cyl(4, 4, 2.6, 16), 'brass', 54.4, 22, 16, -.38, 0, 0);
  put(G, new THREE.TorusGeometry(4.4, 1, 8, 20), 'brass', 54.4, 12, 25.5);
  bar(G, 'brass', [50.5, 12, 25.5], [58.5, 12, 25.5], 1.2); bar(G, 'brass', [54.4, 8, 25.5], [54.4, 16, 25.5], 1.2);
  // łańcuch przy leju
  for (let i = 0; i < 8; i++) put(G, new THREE.TorusGeometry(1.7, .65, 6, 12), 'steel', 23.5, 88 - i * 3, 19, 0, i % 2 ? 1.3 : .25, 0);
  // kupka zmielonych rogów
  for (let i = 0; i < 170; i++) {
    const a = hash(i) * 6.283, q = Math.sqrt(hash(i + 200)), z0 = 1.8 + 2.2 * hash(i + 400);
    const g = new THREE.DodecahedronGeometry(z0, 0); g.scale(1.1, .8, .9);
    put(G, g, i % 6 < 1 ? 'bone' : 'rubble', 8 + Math.cos(a) * q * 25, 21 * (1 - q) * (.6 + .4 * hash(i + 60)) + 1.5, 40 + Math.sin(a) * q * 13, hash(i + 7) * 3, hash(i + 8) * 3, 0);
  }
  horn(G, 3, 15, 47, 17, 3, -1.5, .4, 0, .5);
  horn(G, 22, 6, 52, 15, 2.8, 1.5, .4, 0, -.5);
  horn(G, -9, 5, 52, 12, 2.6, -1.4, .4, 0, .4);
  if (f) for (let i = 0; i < 12; i++) {                       // odpryski
    const g = new THREE.TetrahedronGeometry(1.3 + 1.1 * hash(i + 90));
    put(G, g, 'bone', -14 + 30 * hash(i + 20), 20 + 14 * hash(i + 30), 28 + 8 * hash(i + 41), i, i * 2, 0);
  }
  return G;
}

const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
function flat(kind, o) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { a: { value: new THREE.Vector2(o.m, o.o) } },
    vertexShader: 'varying vec3 n,q;varying float z;void main(){q=position;n=normalMatrix*normal;vec4 p=modelViewMatrix*vec4(position,1.);z=p.z;gl_Position=projectionMatrix*p;}',
    fragmentShader: `uniform vec2 a;varying vec3 n,q;varying float z;${NOISE}void main(){vec3 k=normalize(n);if(!gl_FrontFacing)k=-k;
      gl_FragColor=${kind === 'id' ? 'vec4(a.x/255.,a.y/255.,(z+300.)/300.,1.)' : 'vec4(k*.5+.5,1.)'};}` });
}
function lam() {
  const m = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
  m.onBeforeCompile = (s) => {
    s.vertexShader = 'varying vec3 vq;\n' + s.vertexShader.replace('#include <begin_vertex>', '#include <begin_vertex>\nvq=position;');
    s.fragmentShader = `varying vec3 vq;${NOISE}\n` + s.fragmentShader.replace('#include <color_fragment>',
      '#include <color_fragment>\ndiffuseColor.rgb*=.62+.5*vn(vq*.55)+.32*vn(vq*1.5+9.);');
  };
  return m;
}
let r;
export function render(f) {
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.setSize(N * S, N * S); r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
    r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  }
  const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N / 2, -N / 2, 1, 300);
  const yaw = -.52, pit = .27, at = new THREE.Vector3(-1.5, 49.5, 0);
  cam.position.set(Math.sin(yaw) * Math.cos(pit), Math.sin(pit), Math.cos(yaw) * Math.cos(pit)).multiplyScalar(150).add(at);
  cam.lookAt(at); cam.zoom = .885; cam.updateProjectionMatrix();
  const G = build(f), out = {}, sc = new THREE.Scene(); sc.add(G);
  const snap = (k) => { r.render(sc, cam); out[k] = r.domElement.toDataURL('image/png'); };
  for (const k of ['id', 'nrm']) { for (const p of parts) p.material = flat(k, p.userData); snap(k); }
  const mat = lam();
  for (const p of parts) { p.material = mat; p.castShadow = p.receiveShadow = true; }
  const sun = new THREE.DirectionalLight(0xffffff, 2.5); sun.position.set(-85, 130, 95); sun.target.position.set(0, 40, 0);
  Object.assign(sun.shadow.camera, { left: -95, right: 95, top: 95, bottom: -95, near: 1, far: 400 });
  sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .5; sun.castShadow = true;
  const sky = new THREE.HemisphereLight(0xffffff, 0x222222, .75);
  sc.add(sun, sun.target, sky); snap('lit');
  sc.remove(sun, sky);
  const e = new THREE.PointLight(0xffffff, f ? 420 : 260, 42, 2); e.position.set(-34.5, 30, 38);
  const u = new THREE.PointLight(0xffffff, f ? 330 : 110, 40, 2); u.position.set(0, 23, 24);
  sc.add(e, u); snap('glow');
  return out;
}
