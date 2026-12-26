// Klocki wspólne: materiały z fakturą, płyty z fazą, lampki. UI: 1 jednostka = 1 px, y w dół (Y(y) odwraca).
import * as THREE from 'three';
export { THREE };
export const st = { W: 760, H: 600, scene: new THREE.Scene(), cam: null, on: { value: 0 }, lights: {} };
let s0 = 7; export const seed = (n) => { s0 = n; };
export const rnd = (a = 0, b = 1) => { s0 = (s0 * 16807) % 2147483647; return a + (b - a) * (s0 / 2147483647); };
export const pick = (a) => a[Math.floor(rnd(0, a.length))];
export const vary = (c, a = .12) => { const k = new THREE.Color(c); k.multiplyScalar(1 + rnd(-a, a)); return k; };
const NOISE = `varying vec3 vWP; varying vec3 vSeed;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
  mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fb(vec3 p){return vn(p)*.5+vn(p*2.1+7.)*.27+vn(p*4.3+3.)*.15+vn(p*9.1)*.08;}`;
export function mat({ scale = [3, 3, 3], amp = .6, bump = .25, rough = .9, metal = 0, ...o } = {}) {
  const m = new THREE.MeshStandardMaterial({ roughness: rough, metalness: metal, side: THREE.DoubleSide, ...o });
  m.onBeforeCompile = (s) => {
    s.uniforms.uS = { value: new THREE.Vector3(...scale) }; s.uniforms.uA = { value: new THREE.Vector2(amp, bump) };
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vWP; varying vec3 vSeed;')
      .replace('#include <begin_vertex>', '#include <begin_vertex>\nvWP=(modelMatrix*vec4(position,1.)).xyz; vSeed=fract(modelMatrix[3].xyz*.137)*40.;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\n${NOISE}\nuniform vec3 uS; uniform vec2 uA;`)
      .replace('#include <color_fragment>', `#include <color_fragment>
      vec3 q=vWP*uS+floor(vSeed); float n0=fb(q), big=fb(vWP*uS*.3+11.);
      diffuseColor.rgb*=mix(1.,.35+1.3*n0,uA.x)*(.72+.56*big);`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      {float e=.12; normal=normalize(normal+uA.y*vec3(n0-fb(q+vec3(e,0,0)),n0-fb(q+vec3(0,e,0)),n0-fb(q+vec3(0,0,e)))/e);}`);
  };
  return m;
}
/** szkło/płomień: świeci tylko w warstwie emit; jaśniejszy środek, blik z lewej-góry */
export const glow = (c, k = 1, flat = 0) => new THREE.ShaderMaterial({ side: THREE.DoubleSide,
  uniforms: { c: { value: new THREE.Color(c).multiplyScalar(k) }, on: st.on, f: { value: flat } },
  vertexShader: 'varying vec3 n; void main(){ n=normalize(normalMatrix*normal); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: `varying vec3 n; uniform vec3 c; uniform float on,f; void main(){ vec3 m=normalize(n); float z=abs(m.z);
   float g=mix(.25+.9*z*z*z,1.,f), s=(1.-f)*smoothstep(.93,.985,dot(m,normalize(vec3(-.45,.55,.7)))); gl_FragColor=vec4(on*(c*g+vec3(.55,.6,.55)*s),1.); }` });
export function add(geo, m, p = [0, 0, 0], r = [0, 0, 0], color) {
  if (color && m.isMeshStandardMaterial) { const k = m.onBeforeCompile; m = m.clone(); m.onBeforeCompile = k; m.color.set(color); }
  const o = new THREE.Mesh(geo, m); o.position.set(...p); o.rotation.set(...r); o.castShadow = o.receiveShadow = true; (st.into || st.scene).add(o); return o;
}
export const Y = (y) => st.H - y;
/** płyta z wielokąta [x,y] (px, y w dół), otwory, z = spód, d = grubość, b = faza (do wewnątrz obrysu) */
export function plate(m, pts, z, d, b, color, holes = []) {
  const cx = pts.reduce((a, p) => a + p[0], 0) / pts.length, cy = pts.reduce((a, p) => a + p[1], 0) / pts.length;
  const q = (l) => l.map(([x, y]) => new THREE.Vector2(x - cx, cy - y)), s = new THREE.Shape(q(pts));
  for (const h of holes) s.holes.push(new THREE.Path(q(h)));
  const g = new THREE.ExtrudeGeometry(s, { depth: Math.max(.01, d - b), bevelEnabled: b > 0, bevelSize: b, bevelThickness: b, bevelOffset: -b, bevelSegments: 2, curveSegments: 20 });
  return add(g, m, [cx, Y(cy), z], [0, 0, 0], color);
}
export const rect = (x0, y0, x1, y1, c = 0) => c ? [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]] : [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
export function tube(m, pts, r, color, closed = false) {
  const v = pts.map(([x, y, z]) => new THREE.Vector3(x, Y(y), z));
  const c = v.length === 2 ? new THREE.LineCurve3(v[0], v[1]) : new THREE.CatmullRomCurve3(v, closed, 'catmullrom', .25);
  return add(new THREE.TubeGeometry(c, v.length === 2 ? 1 : 80, r, 18, closed), m, [0, 0, 0], [0, 0, 0], color);
}
export const up = (l) => l[0][1] > l[l.length - 1][1] ? [...l].reverse() : l; // profil z dołu do góry = normalne na zewnątrz
export const lathe = (m, prof, p, r, color, n = 36) => add(new THREE.LatheGeometry(up(prof).map(([a, b]) => new THREE.Vector2(a, b)), n), m, p, r, color);
export const M = {
  stone: mat({ scale: [.055, .065, .06], amp: .75, bump: .42, rough: .95 }), iron: mat({ scale: [.06, .06, .06], amp: .5, bump: .16, rough: .48, metal: .35 }),
  steel: mat({ scale: [.05, .09, .05], amp: .35, bump: .08, rough: .34, metal: .5 }), cloth: mat({ scale: [.10, .035, .1], amp: .6, bump: .2, rough: 1 }),
  paper: mat({ scale: [.0006, .0006, .0006], amp: 0, bump: 0, rough: 1 }),
  glass: mat({ scale: [.06, .06, .06], amp: .3, bump: .1, rough: .85 }),
  wax: mat({ scale: [.09, .09, .09], amp: .4, bump: .2, rough: .35 }), dark: mat({ scale: [.05, .02, .05], amp: .5, bump: .08, rough: .8 }),
};
export const C = { stone: '#7a7288', stone2: '#5f586e', iron: '#56535f', ironD: '#34323c', steel: '#8d8c9a', blood: '#8a2434', pit: '#0a090d', green: '#45e06a', red: '#ff3a2c' };
export const rivet = (x, y, z, r = 4) => { const o = add(new THREE.SphereGeometry(r, 14, 10), M.steel, [x, Y(y), z], [0, 0, 0], C.steel); o.scale.z = .6; return o; };
export function lamp(x, y, z, r, col = C.green, k = 1.1) {
  add(new THREE.TorusGeometry(r * 1.18, r * .3, 10, 32), M.steel, [x, Y(y), z], [0, 0, 0], C.steel); add(new THREE.SphereGeometry(r, 24, 16), glow(col, k), [x, Y(y), z - r * .3]);
}
/** kamienne ciosy wzdłuż prostokąta */
export function blocks(x0, y0, x1, y1, z, d, step, vert) {
  const L = vert ? y1 - y0 : x1 - x0, n = Math.max(1, Math.round(L / step)); let a = 0;
  const w = Array.from({ length: n }, () => rnd(.8, 1.2)), S = w.reduce((p, q) => p + q, 0);
  w.forEach((k) => { const l = k / S * L, g = 1.1, j = rnd(0, 2.5); const b = vert ? [x0 + j * .6, y0 + a + g, x1 - j * .4, y0 + a + l - g] : [x0 + a + g, y0 + j * .6, x0 + a + l - g, y1 - j * .4];
    plate(M.stone, rect(...b, rnd(1.5, 4)), z, d + rnd(-1.5, 2.5), 3.2, vary(rnd() < .5 ? C.stone : C.stone2, .2)); a += l; });
}
export function pennant(x, y, w, h, z) {
  const g = new THREE.PlaneGeometry(w, h, 14, 24), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const u = p.getX(i) / w, v = .5 - p.getY(i) / h; p.setZ(i, 2.6 * Math.sin(u * 8 + 1) * (.3 + v)); if (v > .72) p.setY(i, p.getY(i) + Math.max(0, (v - .72) / .28) * h * .28 * Math.abs(u) * 2 * 1); }
  g.computeVertexNormals(); add(g, M.cloth, [x, Y(y + h / 2), z], [0, 0, 0], C.blood);
  tube(M.steel, [[x - w * .62, y, z + 2], [x + w * .62, y, z + 2]], 2.6, C.steel);
  // godło: słup i pierścień (dzwon) – własny znak firmy
  add(new THREE.TorusGeometry(w * .2, w * .055, 8, 24), M.steel, [x, Y(y + h * .38), z + 5], [0, 0, 0], '#b9aab0'); plate(M.steel, rect(x - w * .05, y + h * .15, x + w * .05, y + h * .68), z + 4, 2, .5, '#b9aab0');
}
/** wylot rury głosowej na wprost: rant, lejek, ciemne gardło */
export function horn(x, y, z, r, col = C.steel) {
  lathe(M.steel, [[r * .16, -r * .5], [r * .22, -r * .1], [r * .45, r * .18], [r * .8, r * .34], [r, r * .36], [r * 1.04, r * .28], [r * .95, r * .1], [r * .6, -r * .2]], [x, Y(y), z], [Math.PI / 2, 0, 0], col);
  add(new THREE.CircleGeometry(r * .3, 24), M.dark, [x, Y(y), z + r * .02], [0, 0, 0], '#08070a');
}
