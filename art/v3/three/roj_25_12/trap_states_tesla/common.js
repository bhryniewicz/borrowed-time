// Wspólne narzędzia uszkodzeń; wstrzykiwane do sceny pułapki po ustawieniu kamery (X = three, LIST = wszystkie bryły).
const STATE = new URLSearchParams(location.search).get('state') || 'base';
const V3 = (a) => new X.Vector3(...a);
scene.updateMatrixWorld(true); cam.updateMatrixWorld(true);
const cen = (m) => new X.Box3().setFromObject(m).getCenter(new X.Vector3());
// W: wybór po środku bryły w świecie, P: po środku w komórkach kadru
const W = (x0, x1, y0, y1, f = () => true) => LIST().filter((m) => { const c = cen(m); return m.visible && c.x >= x0 && c.x <= x1 && c.y >= y0 && c.y <= y1 && f(c, m); });
const P = (cx, cy, r, f = () => true) => LIST().filter((m) => { const w = cen(m), c = w.clone().project(cam); return m.visible && Math.hypot((c.x + 1) * 60 - cx, (1 - c.y) * 60 - cy) < r && f(w, m); });
function move(l, pivot, rot, d = [0, 0, 0]) {
  const g = new X.Group(); g.position.set(...pivot); scene.add(g); g.updateMatrixWorld(true);
  l.forEach((m) => g.attach(m)); g.rotation.set(...rot); g.position.add(V3(d)); g.updateMatrixWorld(true);
}
function drop(l, at, rot) {
  if (!l.length) { console.log('drop: pusto', at); return; }
  const b = new X.Box3(); l.forEach((m) => b.expandByObject(m)); const c = b.getCenter(new X.Vector3());
  move(l, c.toArray(), rot, V3(at).sub(c).toArray());
}
const hide = (l) => { if (!l.length) console.log('hide: pusto'); l.forEach((m) => { m.visible = false; }); };
function put(g, m, at, rot = [0, 0, 0]) { const o = add(g, m); o.position.set(...at); o.rotation.set(...rot); if (o.userData.flat !== undefined) o.userData.flat = true; return o; }
const wire = (pts, r, m) => put(new X.TubeGeometry(new X.CatmullRomCurve3(pts.map(V3), false, 'centripetal'), 40, r, 8), m, [0, 0, 0]);
let _q = 11; const rnd = () => { _q = (_q * 16807) % 2147483647; return _q / 2147483647; };
// odłamek: płaski, nieregularny klin
function shard(m, at, s, rz = rnd() * 6) {
  const p = [[-.5, -.35], [.15, -.5], [.6, .1], [.1, .6], [-.45, .3]].map(([a, b]) => new X.Vector2(a * s * (.7 + rnd() * .6), b * s * (.7 + rnd() * .6)));
  const g = new X.ExtrudeGeometry(new X.Shape(p), { depth: s * .3, bevelEnabled: false });
  return put(g, m, at, [-.5 + rnd() * .5, (rnd() - .5) * .9, rz]);
}
const spike = (m, at, r, h, rz) => { const g = new X.ConeGeometry(r, h, 4).toNonIndexed(); g.computeVertexNormals(); return put(g, m, at, [0, .5, rz]); };
