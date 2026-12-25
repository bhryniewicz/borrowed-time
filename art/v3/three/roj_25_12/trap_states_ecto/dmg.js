// Wspólne narzędzia uszkodzeń: znaczniki części, obrót/przesunięcie wokół zawiasu, wyszczerbione szkło, gruz.
import * as THREE from 'three';
/** Po każdym odcinku budowy mark('nazwa') zapamiętuje dodane od ostatniego znacznika dzieci grupy g. */
export function marker(g) {
  const T = {}; let last = 0;
  return [T, (n) => { T[n] = g.children.slice(last); last = g.children.length; }];
}
/** Obraca części wokół punktu (w układzie rodzica) i przesuwa o d. */
export function turn(objs, p, r, d = [0, 0, 0]) {
  const par = objs[0].parent, out = new THREE.Group(), inn = new THREE.Group();
  out.position.set(p[0] + d[0], p[1] + d[1], p[2] + d[2]); out.rotation.set(...r); inn.position.set(-p[0], -p[1], -p[2]);
  par.add(out); out.add(inn); for (const o of objs) inn.add(o);
  return out;
}
export const hide = (...o) => o.flat().forEach((m) => { m.visible = false; });
/** Potłuczony walec: otwarty, z zębatą górą; dno na y = 0. */
export function jag(r, hs, n = 24) {
  const g = new THREE.CylinderGeometry(r, r, 1, n, 1, true), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) p.setY(i, p.getY(i) > 0 ? hs[(i % (n + 1)) % n % hs.length] : 0);
  g.computeVertexNormals(); return g;
}
export const lump = (r, k = 0) => { const g = new THREE.DodecahedronGeometry(r); g.rotateX(k * 1.7 + .4); g.rotateY(k * 2.3); g.scale(1.25, .8, 1); return g; };
