// KIT z bosscard_main/bg3d_b (materiały z fakturą, klocki) – tu inna kamera: niski kadr z progu sali, grupy warstw.
import * as THREE from 'three';
export { THREE };
export const Q0 = new URLSearchParams(location.search), M = Q0.get('m') || 'rep';
export const [W, H] = { rep: [520, 640], booth: [1400, 1080], seal: [240, 240] }[M];
let s0 = 7;
export const rnd = (a = 0, b = 1) => { s0 = (s0 * 16807) % 2147483647; return a + (b - a) * (s0 / 2147483647); };
export const pick = (a) => a[Math.floor(rnd(0, a.length))];
// 1 jednostka = 100 px w płaszczyźnie z=0; piony pionowe (kamera bez pochylenia, przesunięty kadr)
const D = { rep: 17, booth: 21, seal: 60 }[M], AT = { rep: [0, 2.78, 4.6], booth: [7, 5.4, 6.2], seal: [0, 0, 0] }[M];
export const camera = new THREE.PerspectiveCamera(2 * Math.atan(H / 200 / D) * 180 / Math.PI, W / H, .5, 90);
camera.position.set(AT[0], AT[2], D);
const SH = (AT[2] - AT[1]) * 100; // oko nad środkiem kadru
export function aim(jx = 0, jy = 0) { camera.setViewOffset(W, H, jx, jy + SH, W, H); camera.updateProjectionMatrix(); }

const NOISE = `
varying vec3 vWP; varying vec3 vSeed;
float h31(vec3 p){p=fract(p*.1031);p+=dot(p,p.zyx+31.32);return fract((p.x+p.y)*p.z);}
float vn(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 return mix(mix(mix(h31(i),h31(i+vec3(1,0,0)),f.x),mix(h31(i+vec3(0,1,0)),h31(i+vec3(1,1,0)),f.x),f.y),
  mix(mix(h31(i+vec3(0,0,1)),h31(i+vec3(1,0,1)),f.x),mix(h31(i+vec3(0,1,1)),h31(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fb(vec3 p){return vn(p)*.5+vn(p*2.1+7.)*.27+vn(p*4.3+3.)*.15+vn(p*9.1)*.08;}
`;
// surf: skala szumu per oś (słoje drewna = mała wartość wzdłuż osi), siła, wypukłość faktury
export const EMIT = { value: 0 };
export function mat({ leak = false, scale = [3, 3, 3], amp = 0.6, bump = 0.25, rough = 0.9, metal = 0, tint = null, ...o } = {}) {
  const m = new THREE.MeshStandardMaterial({ roughness: rough, metalness: metal, ...o });
  m.onBeforeCompile = (s) => {
    s.uniforms.uE = EMIT;
    s.uniforms.uS = { value: new THREE.Vector3(...scale) };
    s.uniforms.uA = { value: new THREE.Vector2(amp, bump) };
    s.uniforms.uT = { value: new THREE.Color(tint || '#ffffff') };
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vWP; varying vec3 vSeed;')
      .replace('#include <begin_vertex>', `#include <begin_vertex>
      #ifdef USE_INSTANCING
       vWP=(modelMatrix*instanceMatrix*vec4(position,1.)).xyz; vSeed=instanceMatrix[3].xyz;
      #else
       vWP=(modelMatrix*vec4(position,1.)).xyz; vSeed=modelMatrix[3].xyz;
      #endif`);
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>\n${NOISE}
      uniform float uE; uniform vec3 uS; uniform vec2 uA; uniform vec3 uT;`)
      .replace('#include <color_fragment>', `#include <color_fragment>
      vec3 q=vWP*uS+floor(vSeed*37.)*1.7; float n0=fb(q); float big=fb(vWP*.9+11.);
      diffuseColor.rgb*=mix(1.,.35+1.3*n0,uA.x)*(.72+.56*big);
      diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*uT,smoothstep(.45,.65,fb(vWP*2.3+5.)));`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
      {float e=.12; normal=normalize(normal+uA.y*vec3(n0-fb(q+vec3(e,0,0)),n0-fb(q+vec3(0,e,0)),n0-fb(q+vec3(0,0,e)))/e);}`);
    if (leak) { // światło prześwitujące przez błonę
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute float leak; varying float vLeak;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvLeak=leak;');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying float vLeak;').replace('#include <emissivemap_fragment>', 'totalEmissiveRadiance+=vec3(1.,.09,.07)*vLeak*uE*(.35+1.1*fb(vWP*vec3(2.,2.,2.)));');
    }
  };
  return m;
}
export const glow = (c, k = 1) => new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k) });

export const scene = new THREE.Scene();
export const G = {}; let cur; const bins = new Map();
export function group(n) { flush(); cur = G[n] = new THREE.Group(); scene.add(cur); }
const geoBox = new THREE.BoxGeometry(1, 1, 1), geoCyl = new THREE.CylinderGeometry(1, 1, 1, 18);
const put = (geo, m, mtx, color) => {
  const key = geo.uuid + m.uuid; if (!bins.has(key)) bins.set(key, { geo, m, l: [] });
  bins.get(key).l.push([mtx, new THREE.Color(color)]);
};
const Q = new THREE.Quaternion(), V = (a) => new THREE.Vector3(...a);
/** klocek: środek, rozmiar, kolor, obrót */
export function box(m, c, s, color, r = [0, 0, 0]) {
  put(geoBox, m, new THREE.Matrix4().compose(V(c), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r)), V(s)), color);
}
export function cyl(m, a, b, r, color) {
  const p = V(a), q = V(b), d = q.clone().sub(p), L = d.length();
  Q.setFromUnitVectors(new THREE.Vector3(0, 1, 0), d.normalize());
  put(geoCyl, m, new THREE.Matrix4().compose(p.add(q).multiplyScalar(0.5), Q.clone(), new THREE.Vector3(r, L, r)), color);
}
export function mesh(geo, m, p = [0, 0, 0], r = [0, 0, 0], color) {
  if (color) { m = m.clone(); m.color.set(color); }
  const o = new THREE.Mesh(geo, m); o.position.set(...p); o.rotation.set(...r); o.castShadow = o.receiveShadow = true; cur.add(o); return o;
}
export function flush() {
  for (const { geo, m, l } of bins.values()) {
    const o = new THREE.InstancedMesh(geo, m, l.length);
    l.forEach(([x, c], i) => { o.setMatrixAt(i, x); o.setColorAt(i, c); });
    o.castShadow = o.receiveShadow = true; o.frustumCulled = false; cur.add(o);
  }
  bins.clear();
}
export function canvasTex(w, h, draw) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
}
export const vary = (c, a = 0.12) => { const k = new THREE.Color(c); const f = 1 + rnd(-a, a); k.r *= f * (1 + rnd(-.04, .04)); k.g *= f; k.b *= f * (1 + rnd(-.04, .04)); return k; };
