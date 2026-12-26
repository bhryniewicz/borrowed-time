// Pan Klemens, Rejonowy Opiekun Klienta: garnitur, skrzydła na szelkach, aureola = świetlówka na ramieniu lampy biurowej.
import { THREE, mat, glow, mesh, group, rnd, G, scene } from './kit.js';
import { V, load, tube, slab, emblem } from './shapes.js';
const suit = mat({ scale: [9, 2.5, 9], amp: .22, bump: .05, rough: .85, color: '#c3c0d0', tint: '#eceaf8' });
const vest = mat({ scale: [5, 5, 5], amp: .3, bump: .06, rough: .7, color: '#3a5f94', tint: '#d8dcf0' });
const shirt = mat({ scale: [4, 4, 4], amp: .12, bump: .03, rough: .8, color: '#ece6ee' });
const tie = mat({ scale: [7, 7, 7], amp: .3, bump: .04, rough: .5, color: '#2b63b0' });
const glove = mat({ scale: [6, 6, 6], amp: .18, bump: .05, rough: .8, color: '#e6e0ea', tint: '#eceef8' });
const skin = mat({ scale: [4, 4, 4], amp: .20, bump: .03, rough: .6, color: '#d3aaa6', tint: '#f6e2e2' });
const hair = mat({ scale: [12, 4, 4], amp: .3, bump: .1, rough: .6, color: '#dcdae6', tint: '#e2e6f6' });
const brow = mat({ scale: [12, 6, 6], amp: .3, bump: .1, rough: .8, color: '#b9b6cc' });
const brass = mat({ scale: [6, 6, 6], amp: .4, bump: .08, rough: .35, metal: .45, color: '#c79f52' });
const enamel = mat({ scale: [4, 4, 4], amp: .3, bump: .06, rough: .4, color: '#46639a', side: THREE.DoubleSide });
const dark = mat({ scale: [4, 4, 4], amp: .3, bump: .05, rough: .7, color: '#2c2b3a' });
const lip = mat({ scale: [4, 4, 4], amp: .2, bump: 0, rough: .8, color: '#5a2c38' });
const leather = mat({ scale: [5, 5, 5], amp: .4, bump: .1, rough: .7, color: '#5d4448' });

function feather(L, w) { // stosina + chorągiewka lekko wygięta w łódkę
  const g = new THREE.PlaneGeometry(1, 1, 6, 16), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const u = p.getX(i) * 2, t = .5 - p.getY(i), wd = w * Math.pow(Math.sin(Math.PI * Math.min(.97, .12 + t * .86)), .55) * (1 - .15 * t) * (1 - Math.pow(t, 7)); p.setXYZ(i, u * wd + .06 * t * t * L, -t * L, .05 * (1 - u * u) - .10 * t * t * L); }
  g.computeVertexNormals(); return g;
}
function wing(s) {
  const top = V([s * 2.0, 4.18, -1.0]), root = V([s * .75, 2.7, -.95]);
  const rows = [[13, 2.9, .19, 0, -.02], [11, 1.75, .19, .10, .10], [9, .95, .17, .20, .2]];
  rows.forEach(([n, L, w, z], r) => { for (let i = 0; i < n; i++) {
    const t = i / (n - 1), q = V([s * (.85 + 1.45 * Math.sin(t * 1.75)), 2.75 + 1.45 * Math.sin(Math.min(1, t * 1.15) * 1.57) - Math.max(0, t - .8) * 1.4, -1.05 + z * 1.3 + t * .03]);
    const c = new THREE.Color('#c3c5da').lerp(new THREE.Color('#6f8cc8'), r === 0 ? .30 + rnd(-.1, .1) : rnd(0, .12));
    const m = mat({ scale: [14, 3, 5], amp: .25, bump: .07, rough: .8, color: c, side: THREE.DoubleSide });
    mesh(feather(L * (.62 + .45 * Math.sin(t * 2.4)) * (1 + rnd(-.05, .05)), w), m, q.toArray(), [rnd(-.05, .05), s * -.12, s * (-.42 + .62 * t + rnd(-.04, .04))]);
  } });
  tube(mat({ scale: [8, 8, 8], amp: .3, bump: .1, rough: .8, color: '#cfd0e0' }), [root, V([s * 1.25, 3.55, -.85]), top, V([s * 2.3, 3.75, -.95])].map((v) => v.toArray()), .15);
}
export async function build(m) {
  group('m' + m); const root = G['m' + m];
  for (const [n, k] of [['jacket', suit], ['vest', vest], ['shirt', shirt], ['tie', tie], ['hands', glove]]) mesh(await load(n), k);
  wing(-1); wing(1);
  for (const y of [1.75, 1.32, .92]) mesh(new THREE.SphereGeometry(.05, 14, 10), brass, [.0 + .17, y - .1, .80 + (1.7 - y) * .02]).scale.z = .6;
  { const e = emblem(brass, [.60, 2.10, .80], .17, root); e.rotation.set(-.1, .35, 0); } // wpinka w klapie
  tube(brass, [[-.18, 1.32, .84], [-.42, 1.14, .82], [-.66, 1.22, .74]], .016);           // łańcuszek zegarka
  mesh(slab(.42, .52, .03, .03), shirt, [-.80, 1.17, .70], [-.05, -.35, .05]);              // identyfikator
  mesh(slab(.30, .09, .03, .02), vest, [-.795, 1.30, .725], [-.05, -.35, .05]);
  // aureola: ramię lampy biurowej z zacisku na karku, sprężyny, okrągła świetlówka w emaliowanym kloszu
  const L = new THREE.Group(); root.add(L); const put = (o) => { L.add(o); return o; };
  const H = m ? { p: [.30, 5.30, -.02], r: [.34, 0, -.30] } : { p: [.13, 5.47, .02], r: [.36, 0, -.07] };
  const J = [[.55, 2.95, -.72], [1.02, 4.15, -.72], [H.p[0] + .30, H.p[1] + .16, H.p[2] - .32]];
  for (const o of [-.055, .055]) for (let i = 0; i < 2; i++) put(tube(brass, [[J[i][0] + o, J[i][1], J[i][2]], [J[i + 1][0] + o, J[i + 1][1], J[i + 1][2]]], .030, undefined, undefined, false, 4));
  J.forEach((j, i) => { const o = put(mesh(new THREE.CylinderGeometry(.13, .13, .26, 20), i === 1 ? enamel : brass, j, [Math.PI / 2, 0, 0])); o.scale.setScalar(i === 0 ? 1.3 : 1); });
  { const pts = []; for (let i = 0; i <= 90; i++) { const t = i / 90; pts.push([.62 + t * .36 + Math.cos(t * 70) * .055, 3.15 + t * .85 + .0, -.60 + Math.sin(t * 70) * .055]); } put(tube(dark, pts, .014, undefined, undefined, false, 400)); }
  const lamp = new THREE.Group(); lamp.position.set(...H.p); lamp.rotation.set(...H.r); root.add(lamp);
  const inl = (geo, k, y, r = 0) => { const o = new THREE.Mesh(geo, k); o.position.y = y; o.rotation.x = r; o.castShadow = k !== HOT; o.receiveShadow = true; lamp.add(o); return o; };
  const HOT = glow(m ? '#6f9fe0' : '#dcebff', m ? .55 : 1);
  inl(new THREE.TorusGeometry(.78, .085, 16, 72), HOT, 0, Math.PI / 2);
  inl(new THREE.LatheGeometry([[.60, .10], [.72, .16], [.84, .15], [.95, .03], [.93, .03], [.83, .12], [.72, .13], [.61, .08]].map((q) => new THREE.Vector2(...q)), 72), enamel, .02);
  for (let i = 0; i < 4; i++) { const a = i * 1.571 + .5, o = inl(new THREE.TorusGeometry(.10, .022, 8, 20), brass, 0); o.position.set(Math.cos(a) * .78, 0, Math.sin(a) * .78); o.rotation.y = -a; }
  { const a = -.75, o = inl(slab(.30, .13, .17, .03), brass, .02); o.position.set(Math.cos(a) * .80, .0, Math.sin(a) * .80); o.rotation.y = -a + Math.PI / 2; }
  // głowa
  const h = new THREE.Group(); h.position.set(.02, 4.13, .10); h.rotation.set(m ? -.13 : .05, m ? .52 : .36, m ? .07 : -.07); h.rotation.order = 'YXZ'; h.scale.setScalar(1.02); root.add(h);
  const on = (g, k, p, r) => { const o = mesh(g, k, p, r); h.add(o); return o; };
  on(await load('face' + m), skin); on(await load('brow' + m), brow); on(await load('hair'), hair);
  const F = new THREE.Mesh(await load('face' + m)), ray = new THREE.Raycaster(); F.updateMatrixWorld();
  const line = (pts, r, k) => on(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(([x, y]) => { ray.set(V([x, y, 3]), V([0, 0, -1])); const q = ray.intersectObject(F)[0]; return V([x, y, (q ? q.point.z : .4) + .001]); })), 40, r, 8), k); // kreska po powierzchni twarzy
  if (m) line([[-.23, -.585], [-.16, -.515], [-.07, -.475], [.05, -.470], [.15, -.505], [.23, -.590]], .017, lip);
  else { line([[-.31, -.345], [-.25, -.425], [-.13, -.482], [0, -.497], [.13, -.482], [.25, -.425], [.31, -.345]], .018, lip); }
  for (const s of [-1, 1]) {
    if (m) { on(new THREE.SphereGeometry(.075, 18, 14), shirt, [s * .222, .073, .492]).scale.set(1.35, .42, .8); on(new THREE.SphereGeometry(.031, 14, 10), dark, [s * .222 + .028, .070, .552]).scale.set(1, .95, .5); }
    else line([[.10, .040], [.16, .098], [.225, .116], [.29, .095], [.345, .030]].map(([x, y]) => [s * x, y]), .019, dark);
    if (m) line([[.10, .080], [.16, .116], [.225, .122], [.29, .108], [.345, .062]].map(([x, y]) => [s * x, y]), .016, dark);
    on(new THREE.TorusGeometry(.165, .015, 10, 40), brass, [s * .225, .045, .625], [0, s * .30, 0]);                       // binokle
  }
  on(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([V([-.07, .07, .67]), V([0, .115, .72]), V([.07, .07, .67])]), 12, .015, 8), brass);
  on(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([V([.385, .03, .58]), V([.52, -.35, .40]), V([.50, -.75, .30]), V([.44, -1.0, .32])]), 24, .009, 6), brass);
}
// niewidoczny blat: zasłania to, co pod ladą, dłonie leżą na nim
export const HIDE = new THREE.MeshBasicMaterial({ colorWrite: false }); HIDE.userData.hide = true;
{ const o = new THREE.Mesh(new THREE.BoxGeometry(12, 3, 6), HIDE); o.position.set(0, -1.5, 3.62); o.renderOrder = -1; scene.add(o); }
await build(0); await build(1);
const P = { key: [[-4.5, 7.5, 7, 60, 1.0]], volt: [[-3.6, 2.2, -2.2, 26, .5], [3.8, 3.6, -1.8, 26, .5]], lamp: [[.15, 5.30, .15, 5, .45]], fill: [[5, 1.5, 7, 40, 1.2]] };
export const LIGHTS = { m0: P, m1: P }; export const ZC = 0;
