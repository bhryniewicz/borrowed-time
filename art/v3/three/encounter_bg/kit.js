// Klocki wspólne dla teł eventów: materiał „sylwetka w mgle”, dym, kolumna, okno, łańcuch, teczki, regał, lampa.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';

THREE.ColorManagement.enabled = false;
export { THREE };
export const CAM = 20, U = 100.8; // przy z = 0: 1 jednostka = 100,8 px kadru 1920×1080
/** kamera krążąca wokół (0,0,0): yaw > 0 = kadr ze skosu (głębia ucieka w prawo), pitch > 0 = widok od dołu (głębia ucieka w dół) */
const CQ = new THREE.Quaternion(), CP = new THREE.Vector3(0, 0, CAM);
export const setCam = (yaw = 0, pitch = 0, roll = 0) => { CQ.setFromEuler(new THREE.Euler(pitch, yaw, roll, 'YXZ')); CP.set(0, 0, CAM).applyQuaternion(CQ); };
/** punkt kadru (px) na płaszczyźnie z → jednostki sceny (działa dla każdej kamery) */
export const at = (px, py, z = 0) => { const d = new THREE.Vector3((px - 960) / U, (540 - py) / U, -CAM).applyQuaternion(CQ); return d.multiplyScalar((z - CP.z) / d.z).add(CP); };
let s = 7;
export const seed = (n) => { s = n; };
export const rnd = (a = 0, b = 1) => { s = (s * 16807) % 2147483647; return a + (b - a) * (s / 2147483647); };

const NOISE = `
float h21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
float fbm(vec2 p){float a=.5,r=0.;for(int i=0;i<5;i++){r+=a*vn(p);p=p*2.03+17.1;a*=.5;}return r;}`;
const AIR = `
uniform vec2 uRes; uniform vec3 uGlow,uAir,uInk; uniform vec4 uL[6]; uniform vec3 uLc[6]; uniform float uFogK; uniform int uDepth;
${NOISE}
// kolor powietrza w danym punkcie kadru: ciemne tło + plamy światła, z pionowymi smugami
vec3 air(vec2 p){ float asp=uRes.x/uRes.y; vec3 c=uAir*(.72+.4*vn(p*vec2(9.,1.6)+3.));
 for(int i=0;i<6;i++){ vec2 d=(p-uL[i].xy)*vec2(asp,1.); d.y*=.82; float r=length(d)/uL[i].z;
  float g=exp(-r*r*1.6)*.75+.25/(1.+r*r*5.); g*=smoothstep(3.2,1.2,r);
  c+=uLc[i]*uL[i].w*g*(.72+.5*fbm(p*vec2(7.,3.2)+float(i)*9.)); }
 return c; }`;

export const U_ = {
  uRes: { value: new THREE.Vector2(1920, 1080) }, uGlow: { value: new THREE.Color() }, uAir: { value: new THREE.Color() }, uInk: { value: new THREE.Color() },
  uL: { value: [0, 1, 2, 3, 4, 5].map(() => new THREE.Vector4(0, 0, 1, 0)) }, uLc: { value: [0, 1, 2, 3, 4, 5].map(() => new THREE.Color()) },
  uFogK: { value: 0.09 }, uDepth: { value: 0 },
};
const solid = new THREE.ShaderMaterial({
  uniforms: U_, side: THREE.DoubleSide,
  vertexShader: `attribute vec3 tint; attribute vec2 opt; varying vec3 vN,vV,vT; varying vec2 vO; varying float vZ;
   void main(){ vec4 m=modelViewMatrix*vec4(position,1.); vN=normalize(normalMatrix*normal); vV=normalize(-m.xyz); vT=tint; vO=opt; vZ=20.-position.z; gl_Position=projectionMatrix*m; }`,
  fragmentShader: `${AIR} varying vec3 vN,vV,vT; varying vec2 vO; varying float vZ;
   void main(){ vec2 p=gl_FragCoord.xy/uRes; vec3 n=normalize(vN); if(dot(n,vV)<0.) n=-n;
    float f=clamp(1.-exp(-uFogK*max(0.,vZ-${CAM.toFixed(1)}))+vO.x,0.,1.);
    if(uDepth==1){ gl_FragColor=vec4(vec3(f),1.); return; }
    vec3 a=air(p); if(vO.y>0.){ gl_FragColor=vec4(mix(a,vT,step(1.5,vO.y))*(vO.y>1.5?vO.y-1.5:vO.y),1.); return; }
    float key=max(0.,dot(n,normalize(vec3(-.45,.75,.5)))), rim=pow(1.-abs(dot(n,vV)),2.6);
    vec3 c=uInk*vT*(.74+.3*key)*(.9+.2*vn(p*vec2(26.,15.)))+a*rim*.2;                       // sylwetka: prawie płaska, cień i słaby brzeg
    gl_FragColor=vec4(mix(c,a,f),1.); }`,
});
const smokeMat = () => new THREE.ShaderMaterial({
  uniforms: { ...U_, uK: { value: 0.3 }, uS: { value: new THREE.Vector4(2, 5, 0, 0) }, uY: { value: new THREE.Vector2(0, 1) } }, transparent: true, depthWrite: false,
  vertexShader: `void main(){ gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }`,
  fragmentShader: `${AIR} uniform float uK; uniform vec4 uS; uniform vec2 uY; void main(){ vec2 p=gl_FragCoord.xy/uRes;
   float n=smoothstep(.3,.75,fbm(p*uS.xy+uS.zw)); float y=smoothstep(uY.y,uY.x,p.y);
   gl_FragColor=vec4(air(p)*1.06,uK*n*y); }`,
});

/** belka z łukowym podniebieniem między kolumnami */
export function lintel(st, x0, x1, ySpring, yTop, yCrown, z, d, o = {}) {
  const s = new THREE.Shape(), m = (x0 + x1) / 2, w = (x1 - x0) / 2; s.moveTo(x0 - 0.9, yTop); s.lineTo(x0 - 0.9, ySpring); s.lineTo(x0, ySpring);
  s.absellipse(m, ySpring, w, yCrown - ySpring, Math.PI, 0, true); s.lineTo(x1 + 0.9, ySpring); s.lineTo(x1 + 0.9, yTop); s.closePath();
  st.add(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: 0.08, bevelThickness: 0.1, curveSegments: 40 }), o, new THREE.Matrix4().makeTranslation(0, 0, z - d / 2));
}
export class Stage {
  constructor() { this.scene = new THREE.Scene(); this.geos = []; this.smokes = []; }
  /** geo + {a: jasność (1 = tusz), c: barwa 0xRRGGBB względem tuszu, fog: dodatkowa mgła, em: 0–1 = świeci barwą powietrza, > 1,5 = świeci c} */
  add(geo, { a = 1, c = null, fog = 0, em = 0 } = {}, m = null) {
    let g = geo.index ? geo.toNonIndexed() : geo.clone();
    if (m) g.applyMatrix4(m);
    const n = g.attributes.position.count, t = new Float32Array(n * 3), o = new Float32Array(n * 2), col = c === null ? [1, 1, 1] : new THREE.Color(c).toArray();
    const own = geo.attributes.tint;
    for (let i = 0; i < n; i++) { for (let k = 0; k < 3; k++) t[i * 3 + k] = own ? g.attributes.tint.array[i * 3 + k] : col[k] * a; o[i * 2] = fog; o[i * 2 + 1] = em; }
    const q = new THREE.BufferGeometry();
    q.setAttribute('position', g.attributes.position); q.setAttribute('normal', g.attributes.normal);
    q.setAttribute('tint', new THREE.BufferAttribute(t, 3)); q.setAttribute('opt', new THREE.BufferAttribute(o, 2));
    this.geos.push(q); return this;
  }
  smoke(z, k, sx, sy, y0 = 0, y1 = 1) {
    const m = smokeMat(); m.uniforms.uK.value = k; m.uniforms.uS.value.set(sx, sy, z * 3.1, z * 1.7); m.uniforms.uY.value.set(y0, y1);
    const q = new THREE.Mesh(new THREE.PlaneGeometry(400, 300), m); q.position.z = z; q.renderOrder = 100 + z; this.scene.add(q); this.smokes.push(q);
  }
  build() { this.scene.add(new THREE.Mesh(mergeGeometries(this.geos), solid)); }
}
export function shooter(stage) {
  const cam = new THREE.PerspectiveCamera(2 * Math.atan(1080 / 2 / U / CAM) * 180 / Math.PI, 16 / 9, 1, 900); cam.position.copy(CP); cam.quaternion.copy(CQ);
  const r = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); r.outputColorSpace = THREE.LinearSRGBColorSpace;
  return (look, w) => {
    const h = Math.round(w * 9 / 16); r.setSize(w, h); U_.uRes.value.set(w, h);
    U_.uGlow.value.set(look.glow); U_.uAir.value.set(look.air); U_.uInk.value.set(look.ink); U_.uFogK.value = look.fog;
    look.lights.forEach(([x, y, rad, k, c], i) => { U_.uL.value[i].set(x / 1920, 1 - y / 1080, rad / 1080, k); U_.uLc.value[i].set(c ?? look.glow); });
    r.setClearColor(look.air); const res = {};
    U_.uDepth.value = 0; stage.smokes.forEach((q) => (q.visible = true)); r.render(stage.scene, cam); res.raw = r.domElement.toDataURL('image/png');
    U_.uDepth.value = 1; r.setClearColor(0xffffff); stage.smokes.forEach((q) => (q.visible = false)); r.render(stage.scene, cam); res.depth = r.domElement.toDataURL('image/png');
    return res;
  };
}

const M = (x, y, z, rx = 0, ry = 0, rz = 0, k = 1) => new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz)), new THREE.Vector3(k, k, k));
export { M };
export const box = (st, x, y, z, w, h, d, o = {}, rz = 0, ry = 0, r = 0.04) => st.add(new RoundedBoxGeometry(w, h, d, 2, Math.min(r, w / 2.1, h / 2.1, d / 2.1)), o, M(x, y, z, 0, ry, rz));
export const cyl = (st, x, y, z, r1, r2, h, o = {}, rx = 0, rz = 0) => st.add(new THREE.CylinderGeometry(r1, r2, h, 24), o, M(x, y, z, rx, 0, rz));
export const pipe = (st, pts, r, o = {}) => st.add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts, false, 'catmullrom', 0.3), 60, r, 10), o);

/** kolumna z głowicą i bazą */
export function column(st, x, y0, y1, z, r, o = {}) {
  cyl(st, x, (y0 + y1) / 2, z, r * 0.92, r, y1 - y0, o);
  for (const [y, k, h] of [[y1 - 0.12, 1.5, 0.25], [y1 - 0.36, 1.3, 0.2], [y1 - 0.75, 1.1, 0.12], [y0 + 0.2, 1.55, 0.4], [y0 + 0.55, 1.28, 0.25]]) box(st, x, y, z, r * 2 * k, h, r * 2 * k, o);
}
/** ściana z łukowym oknem i szprosami; świeci płaszczyzna za nią */
export function archWindow(st, { x, y0, spring, hw, z, wall, rise = 1, bars = 3, rows = [], fan = true, em = 1, o = {}, ob = o }) {
  const sh = new THREE.Shape([[wall[0], wall[2]], [wall[1], wall[2]], [wall[1], wall[3]], [wall[0], wall[3]]].map((q) => new THREE.Vector2(...q)));
  const arch = (w, up, P) => { const p = new P(); p.moveTo(x - w, y0); p.lineTo(x - w, spring); p.absellipse(x, spring, w, w * rise + up, Math.PI, 0, true); p.lineTo(x + w, y0); p.lineTo(x - w, y0); return p; };
  sh.holes.push(arch(hw, 0, THREE.Path));
  st.add(new THREE.ExtrudeGeometry(sh, { depth: 0.7, bevelEnabled: false, curveSegments: 40 }), o, M(0, 0, z));
  const ring = arch(hw + 0.5, 0, THREE.Shape); ring.holes.push(arch(hw, 0, THREE.Path)); // opaska łuku
  st.add(new THREE.ExtrudeGeometry(ring, { depth: 0.35, bevelEnabled: false, curveSegments: 40 }), { ...o, a: (o.a ?? 1) * 1.15 }, M(0, 0, z + 0.7));
  st.add(new THREE.PlaneGeometry(hw * 2 + 1, spring - y0 + hw * rise + 1), { em, fog: 1 }, M(x, (y0 + spring + hw * rise) / 2, z - 0.4));
  const top = (dx) => spring + hw * rise * Math.sqrt(Math.max(0, 1 - (dx / hw) ** 2));
  for (let i = 1; i < bars; i++) { const dx = -hw + (2 * hw * i) / bars, t = fan ? spring : top(dx); box(st, x + dx, (y0 + t) / 2, z, 0.24, t - y0, 0.2, ob); }
  for (const y of [...rows, ...(fan ? [spring] : [])]) box(st, x, y, z, hw * 2, 0.22, 0.2, ob);
  if (fan) {
    st.add(new THREE.TorusGeometry(hw * 0.42, 0.1, 8, 40, Math.PI), ob, M(x, spring, z).multiply(new THREE.Matrix4().makeScale(1, rise, 1)));
    for (let i = 1; i < 6; i++) { const t = (Math.PI * i) / 6, L = hw * 0.58; box(st, x + Math.cos(t) * hw * 0.71, spring + Math.sin(t) * hw * rise * 0.71, z, L, 0.17, 0.2, ob, Math.atan2(Math.sin(t) * rise, Math.cos(t))); }
  }
}
/** łańcuch po krzywej punktów */
export function chain(st, pts, size = 0.3, o = {}) {
  const c = new THREE.CatmullRomCurve3(pts, false, 'catmullrom', 0.5), n = Math.max(2, Math.round(c.getLength() / (size * 1.02)));
  const s1 = new THREE.Shape(); const cap = (P, w, h) => { const p = new P(); p.absarc(0, h, w, 0, Math.PI); p.absarc(0, -h, w, Math.PI, 2 * Math.PI); p.closePath(); return p; };
  const link = cap(THREE.Shape, size * 0.42, size * 0.32); link.holes.push(cap(THREE.Path, size * 0.19, size * 0.32));
  const g = new THREE.ExtrudeGeometry(link, { depth: size * 0.14, bevelEnabled: true, bevelSize: size * 0.05, bevelThickness: size * 0.06, bevelSegments: 2, curveSegments: 10 }); g.translate(0, 0, -size * 0.07);
  for (let i = 0; i <= n; i++) {
    const p = c.getPointAt(i / n), t = c.getTangentAt(i / n), q = new THREE.Quaternion().setFromUnitVectors(new THREE.Vector3(0, 1, 0), t);
    q.multiply(new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(0, 1, 0), i % 2 ? 1.25 : 0.12)); st.add(g, o, new THREE.Matrix4().compose(p, q, new THREE.Vector3(1, 1, 1)));
  }
}
/** stos teczek; zwraca wysokość */
export function folders(st, x, y, z, n, w = 1.1, o = {}, lean = 0) {
  const a = o.a ?? 1; let h = 0;
  for (let i = 0; i < n; i++) {
    const t = rnd(0.1, 0.24), k = w * rnd(0.82, 1.06), dx = lean * h + rnd(-0.07, 0.07), ry = rnd(-0.25, 0.25), rz = rnd(-0.035, 0.035);
    box(st, x + dx, y + h + t / 2, z, k, t, k * 0.8, { ...o, a: a * rnd(0.8, 1.35) }, rz, ry, 0.03);
    if (rnd() < 0.55) box(st, x + dx + k * 0.06, y + h + t / 2, z + 0.03, k * 1.04, t * 0.45, k * 0.8, { ...o, a: a * 1.35 }, rz, ry + rnd(-0.1, 0.1), 0.01); // wystające kartki
    h += t;
  }
  return h;
}
/** regał z aktami */
export function shelf(st, x, y0, z, w, h, rows, o = {}) {
  const rh = h / rows, d = 0.8;
  box(st, x - w / 2, y0 + h / 2, z, 0.16, h, d, o); box(st, x + w / 2, y0 + h / 2, z, 0.16, h, d, o); box(st, x, y0 + h + 0.12, z, w + 0.4, 0.24, d + 0.2, o);
  for (let r = 0; r < rows; r++) {
    const y = y0 + r * rh; box(st, x, y, z, w, 0.12, d, o);
    for (let u = x - w / 2 + 0.12; u < x + w / 2 - 0.2;) {
      const t = rnd(0.16, 0.46); if (rnd() < 0.2) { u += rnd(0.25, 0.7); continue; }
      const k = rh * rnd(0.4, 0.86), tilt = rnd() < 0.2 ? rnd(-0.22, 0.22) : 0;
      box(st, u + t / 2, y + k / 2 + 0.05, z, t, k, d * 0.8, { ...o, a: (o.a ?? 1) * rnd(0.75, 1.3) }, tilt, 0, 0.02); u += t + 0.02;
    }
  }
}
/** materiał wiszący z poszarpanym dołem (chorągiew, szmata, sukno) */
export function cloth(st, x, y, z, w, h, o = {}, teeth = 5, fold = 0.08) {
  const g = new THREE.PlaneGeometry(w, h, 40, 30), p = g.attributes.position, cut = Array.from({ length: teeth + 1 }, () => rnd(0.0, 0.22));
  for (let i = 0; i < p.count; i++) {
    const u = p.getX(i) / w + 0.5, v = 0.5 - p.getY(i) / h, k = u * teeth, j = Math.min(teeth - 1, Math.floor(k)), q = Math.abs((k - j) * 2 - 1);
    p.setY(i, y - v * h * (1 - (cut[j] + 0.1 * q))); p.setX(i, x + p.getX(i) * (1 - 0.05 * v)); p.setZ(i, z + Math.sin(u * 17 + v * 2) * fold * (0.3 + v));
  }
  g.computeVertexNormals(); st.add(g, o);
}
