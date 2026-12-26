// Wspólne kształty: siatki z sculpt.py, rura po krzywej, znak NIMB (klucz z główką-chmurką), obły klocek.
import { THREE, mesh } from './kit.js';
export const V = (a) => new THREE.Vector3(...a);
const cache = {};
export async function load(n) {
  if (cache[n]) return cache[n];
  const g = new THREE.BufferGeometry(), f = async (e, T) => new T(await (await fetch(`/raw/${n}.${e}`)).arrayBuffer());
  g.setAttribute('position', new THREE.BufferAttribute(await f('v', Float32Array), 3)); g.setAttribute('normal', new THREE.BufferAttribute(await f('n', Float32Array), 3)); g.setIndex(new THREE.BufferAttribute(await f('i', Uint32Array), 1));
  return (cache[n] = g);
}
export const tube = (m, pts, r, p, rot, closed = false, seg = 40) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(V), closed), seg, r, 10, closed), m, p, rot);
export function slab(w, h, d, r = .08) {
  const s = new THREE.Shape(), x = w / 2 - r, y = h / 2 - r; r = Math.min(r, w / 2, h / 2);
  s.absarc(x, y, r, 0, Math.PI / 2); s.absarc(-x, y, r, Math.PI / 2, Math.PI); s.absarc(-x, -y, r, Math.PI, Math.PI * 1.5); s.absarc(x, -y, r, Math.PI * 1.5, Math.PI * 2);
  const b = Math.min(r * .5, d * .3, .05), g = new THREE.ExtrudeGeometry(s, { depth: d - 2 * b, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 2, curveSegments: 6 }); g.translate(0, 0, b - d / 2); return g;
}
/** Znak: [geometria, x, y, z] w jednostkach wysokości ok. 2 (od -1 do 1). */
export function emblem(m, at, k, parent) {
  const g = new THREE.Group(); g.position.set(...at); g.scale.setScalar(k); parent.add(g);
  const add = (geo, x, y, z = 0, s = [1, 1, 1]) => { const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.scale.set(...s); o.castShadow = o.receiveShadow = true; g.add(o); };
  const sp = new THREE.SphereGeometry(1, 28, 18);
  for (const [x, y, r] of [[-.50, .38, .27], [-.24, .62, .32], [.16, .72, .36], [.50, .46, .29], [0, .40, .34]]) add(sp, x, y, 0, [r, r, .16]);
  add(slab(1.15, .26, .24, .12), 0, .25);
  add(slab(.17, 1.15, .22, .05), 0, -.38); add(slab(.38, .13, .20, .04), 0, .02);
  add(slab(.36, .15, .2, .04), .22, -.84); add(slab(.27, .13, .2, .04), .18, -.58);
  return g;
}
