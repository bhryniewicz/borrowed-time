// 16 ikon perków (drugi zestaw) 48×48. Prawdziwe bryły, rzut równoległy, 1 jednostka = 1 px ikony (y w dół), render ×S.
// Kanał R = materiał*16 + część, G = głębokość; drugi przebieg = normalna. Tony, kontur i tokeny nadaje pack.py.
import * as THREE from 'three';

export const W = 48, H = 48, S = 8;
const [IRON, BONE, PAPER, HIDE, GOLD, BLOOD, GHOST, DARK, STEEL, INK, SPARK, GLASS, WOOD, EMBER, COG] = [...Array(15).keys()].map((i) => (i + 1) * 16);
const HOT = EMBER + 12;                                   // żar: płaski `alarm` (VAR w pack.py)
const mats = [];
const V = (x, y, z = 0) => new THREE.Vector3(x - W / 2, H / 2 - y, z);
function mesh(g, id) {
  const m = new THREE.ShaderMaterial({
    side: THREE.DoubleSide, uniforms: { id: { value: id / 255 }, mode: { value: 0 } },
    vertexShader: 'varying vec3 n; varying float z; void main(){ n = normalMatrix * normal; z = (modelMatrix * vec4(position, 1.)).z; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform float id; uniform int mode; varying vec3 n; varying float z; void main(){ vec3 k = normalize(n); if (k.z < 0.) k = -k; gl_FragColor = mode == 0 ? vec4(id, z / 120. + .5, 0., 1.) : vec4(k * .5 + .5, 1.); }',
  });
  mats.push(m);
  return new THREE.Mesh(g, m);
}
const at = (m, x, y, z = 0) => { m.position.copy(V(x, y, z)); return m; };
const box = (x0, y0, x1, y1, d, id, z = 0) => at(mesh(new THREE.BoxGeometry(x1 - x0, y1 - y0, d), id), (x0 + x1) / 2, (y0 + y1) / 2, z);
const ball = (x, y, r, id, z = 0) => at(mesh(new THREE.SphereGeometry(r, 32, 24), id), x, y, z);
/** Bryła obrotowa wokół pionu: profil [[y, r], …]. */
const lathe = (x, prof, id, z = 0) => { const m = mesh(new THREE.LatheGeometry(prof.map(([y, r]) => new THREE.Vector2(r, -y)), 48), id); m.position.set(x - W / 2, H / 2, z); return m; };
/** Krążek frontem do gracza ze ściętym brzegiem. */
const disc = (x, y, r, d, id, z = 0, n = 48, bev = 1) => { const m = mesh(new THREE.CylinderGeometry(r - bev, r, d, n), id); m.rotation.x = Math.PI / 2; return at(m, x, y, z); };
const torus = (x, y, R, r, id, z = 0) => at(mesh(new THREE.TorusGeometry(R, r, 20, 64), id), x, y, z);
const flat = (pts, id, z) => { const m = mesh(new THREE.ShapeGeometry(new THREE.Shape(pts.map(([x, y]) => { const v = V(x, y); return new THREE.Vector2(v.x, v.y); }))), id); m.position.z = z; return m; };
const plate = (pts, d, bev, id, z = 0, holes = []) => {
  const p = (q) => q.map(([x, y]) => { const v = V(x, y); return new THREE.Vector2(v.x, v.y); });
  const s = new THREE.Shape(p(pts)); s.holes = holes.map((h) => new THREE.Path(p(h)));
  const m = mesh(new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: bev > 0, bevelSize: bev, bevelOffset: -bev, bevelThickness: bev, bevelSegments: 1 }), id);
  m.position.z = z; return m;
};
const circ = (x, y, r, n = 24) => [...Array(n).keys()].map((i) => [x + r * Math.cos(i / n * 2 * Math.PI), y + r * Math.sin(i / n * 2 * Math.PI)]);
/** Rura o zmiennym promieniu wzdłuż krzywej (rogi, fałdy). */
function horn(pts, r0, r1, id, z = 0) {
  const c = new THREE.CatmullRomCurve3(pts.map(([x, y]) => V(x, y, z)), false, 'centripetal'), g = new THREE.Group(), n = 26;
  for (let i = 0; i <= n; i++) { const q = c.getPoint(i / n), m = mesh(new THREE.SphereGeometry(r0 + (r1 - r0) * i / n, 20, 14), id); m.position.copy(q); g.add(m); }
  return g;
}
const tube = (pts, r, id, z = 0) => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(([x, y, w = 0]) => V(x, y, z + w)), false, 'centripetal'), 80, r, 16), id);
/** Rysunek co do piksela: wiersze znaków, `#` = piksel. */
const px = (x, y, rows, id, z) => { const g = new THREE.Group(); rows.forEach((r, j) => [...r].forEach((c, i) => c === '#' && g.add(box(x + i, y + j, x + i + 1, y + j + 1, .1, id, z)))); return g; };
const turn = (g, a, cx = 24, cy = 24) => { const o = new THREE.Group(), p = V(cx, cy); g.position.sub(p); o.add(g); o.position.copy(p); o.rotation.z = a; return o; };
const G = (...m) => new THREE.Group().add(...m.flat());

const DEMON = ['#.....#', '##...##', '#######', '#.###.#', '#..#..#', '#######', '.##.##.', '.#.#.#.'];   // jak na monecie zasobu

const ICONS = {
  lever() {
    const g = G(plate([[5, 22], [27, 22], [31, 26], [31, 46], [5, 46]], 6, 1.4, COG, -4), box(8, 41, 28, 43, 1, DARK, 6));
    for (const [x, y] of [[8.5, 25.5], [27, 28]]) g.add(ball(x, y, 1.2, GOLD, 4));
    g.add(disc(17.5, 32.5, 7.6, 4, GOLD, 5, 48, 1.6), disc(17.5, 32.5, 3.6, 2, STEEL, 13, 32, 1));
    g.add(horn([[17.5, 32.5], [25, 21.5], [32, 11]], 2.3, 1.9, BONE, 9), ball(34, 9.4, 7.2, BLOOD, 14));
    g.add(flat([[38, 23], [42, 23], [42, 34], [46, 34], [40, 42], [34, 34], [38, 34]], SPARK, 14));   // ciągnij w dół
    return g;
  },
  reel() {
    const roll = (r, l, id, x) => { const m = mesh(new THREE.CylinderGeometry(r, r, l, 64), id); m.rotation.z = Math.PI / 2; m.position.x = x; return m; };
    const g = G(roll(19, 25, PAPER, 0), roll(20.6, 3.4, GOLD, -13), roll(20.6, 3.4, GOLD + 1, 13));
    const o = [[15, 20.4, GOLD + 12], [15.4, 17, COG + 12], [15.8, 6.4, GOLD + 13], [16.2, 2.6, INK]]; for (const [x, r, id] of o) g.add(roll(r, 1, id, x));
    for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + .4, m = roll(3, 1, INK, 16); m.position.y = 11.8 * Math.sin(a); m.position.z = 11.8 * Math.cos(a); g.add(m); }
    g.rotation.y = -.5; g.position.x = -2;
    const big = DEMON.flatMap((r) => { const q = [...r].map((c) => c + c).join(''); return [q, q]; });
    return G(g, px(11, 16, big, EMBER, 40), px(13, 6, ['##########', '.########.', '...####...'], EMBER, 40), px(13, 39, ['...####...', '.########.', '##########'], EMBER, 40));
  },
  chamber() {
    const cx = 24, cy = 24, o = [];                          // bęben komór od czoła: 6 gniazd, jedno z ładunkiem
    for (let i = 0; i < 72; i++) { const a = i / 72 * 2 * Math.PI, k = Math.max(0, Math.cos(6 * (a + Math.PI / 2 + Math.PI / 6))); const r = 22 - 2.8 * k ** 6; o.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]); }
    const g = G(plate(o, 5, 1.8, COG, 0), disc(cx, cy, 4.6, 3, GOLD, 8, 32, 1.4), px(23, 23, ['##', '##'], INK, 14));
    for (let i = 0; i < 6; i++) {
      const a = i * Math.PI / 3 - Math.PI / 2, x = cx + 12.6 * Math.cos(a), y = cy + 12.6 * Math.sin(a);
      if (i) g.add(torus(x, y, 5, .9, STEEL, 7), disc(x, y, 4.8, 1, INK, 7, 32, 0));
      else g.add(disc(x, y, 7, 4, GOLD + 2, 9, 48, 1.4), disc(x, y, 4.8, 1, HOT, 14, 32, 0), px(Math.round(x) - 1, Math.round(y) - 3, ['.##', '.#.', '##.', '.##', '.#.', '#..'], SPARK, 18));
    }
    return g;
  },
  seven() {
    const g = G(box(3, 37, 45, 46, 8, BLOOD, 24));
    for (const x of [6.5, 41.5]) g.add(ball(x, 41.5, 1.4, STEEL, 28));
    [[8.5, 6, 8], [22, 0, 12], [35.5, 6, 8]].forEach(([x, d, z], i) => {
      g.add(horn([[x, 35], [x - .8, 24 + d * .6], [x + 1.6, 13 + d], [x + 7.4, 4 + d]], 6, .9, BONE + i, z));
      const r = lathe(x, [[33, 0], [33, 6.4], [38, 6.8], [38, 0]], GOLD + i, z); g.add(r);
      g.add(tube([[x - 6, 27.4, z + 2], [x, 29, z + 7], [x + 6, 27.4, z + 2]], .6, HIDE + 6 + i));
    });
    return G(g, px(8, 5, ['.#.', '###', '.#.'], SPARK, 20), px(17, 3, ['.#.', '###', '.#.'], SPARK, 20));
  },
  manometer() {
    const cx = 24, cy = 21, R = 14.4, P = (d, r) => [cx + r * Math.sin(d), cy - r * Math.cos(d)];
    const g = G(torus(cx, cy, 16.6, 3, GOLD), disc(cx, cy, 15.6, 2, PAPER, 0, 48, 0));
    g.add(lathe(cx, [[38, 0], [38, 4.4], [42, 4.4], [42, 0]], STEEL, -3), lathe(cx, [[41.6, 0], [41.6, 7], [46, 7], [46, 0]], COG, -2));
    const seg = [[cx, cy]]; for (let i = 0; i <= 16; i++) seg.push(P(.35 + i / 16 * 1.95, R)); g.add(flat(seg, EMBER, 3));
    g.add(disc(cx, cy, 7.6, .1, PAPER, 4, 48, 0));
    for (let i = 0; i < 4; i++) { const [x, y] = P(-2.3 + i * .767, 11.4), b = box(x - .55, y - 1.7, x + .55, y + 1.7, .1, INK, 6); g.add(turn(b, -(-2.3 + i * .767), x, y)); }
    const [ax, ay] = P(1.05, 13), [bx, by] = P(1.05 + Math.PI, 6), [ux, uy] = P(1.05 + Math.PI / 2, 2.3);
    g.add(flat([[ax, ay], [ux, uy], [bx, by], [2 * cx - ux, 2 * cy - uy]], INK, 8), disc(cx, cy, 2.8, 1, GOLD + 1, 10, 32, .8));
    return g;
  },
  boiler() {
    const x = 24, g = G(lathe(x, [[19, 14], [21, 16], [26, 18.4], [31, 18], [35, 14.6], [38.4, 8.6], [39.4, 0]], COG));
    const rim = torus(x, 19.4, 15, 2.3, STEEL, 0); rim.rotation.x = 1.36; g.add(rim);
    for (const s of [-1, 1]) g.add(torus(x + s * 19, 25, 3, 1.2, GOLD, -6), horn([[x + s * 11, 34], [x + s * 15, 45.4]], 2, 1.4, COG + 2, 12));
    g.add(flat([[15.6, 47], [14.4, 42.6], [17, 43.6], [19, 38.4], [21.6, 41.6], [24.6, 36], [27, 41.6], [29.6, 38.8], [31, 43.6], [33.6, 42.4], [32.4, 47]], HOT, 24), flat([[20.6, 47], [20.6, 45], [24.4, 41], [27.4, 45], [27.4, 47]], SPARK, 26));
    // para: kłęby, jeden oderwany
    for (const [a, b, r] of [[14.6, 15.6, 3.6], [20, 12.6, 5], [27, 13, 5.2], [33.4, 15.4, 3.8], [29.6, 7.6, 3.6]]) g.add(ball(a, b, r, PAPER, -14));
    g.add(ball(21.4, 4, 2.4, PAPER + 1, -14));
    return g;
  },
  valve() {
    const p = (r, x0, x1, y, id, z) => { const m = mesh(new THREE.CylinderGeometry(r, r, x1 - x0, 32), id); m.rotation.z = Math.PI / 2; return at(m, (x0 + x1) / 2, y, z); };
    const g = G(p(5.4, 2, 46, 38, STEEL, -8), p(7.4, 5, 9.4, 38, COG, -6), p(7.4, 38.6, 43, 38, COG + 1, -6), ball(24, 38, 8.6, COG + 2, -8));
    const cx = 24, cy = 20;
    g.add(torus(cx, cy, 15, 2.4, BLOOD, 10));
    for (let i = 0; i < 4; i++) g.add(turn(box(cx - 1.7, cy - 14, cx + 1.7, cy, 2.4, BLOOD + 1 + i, 9), (i + .5) * Math.PI / 2, cx, cy));
    for (let i = 0; i < 8; i++) g.add(ball(cx + 16.4 * Math.cos(i * Math.PI / 4), cy + 16.4 * Math.sin(i * Math.PI / 4), 2.7, BLOOD, 10));
    g.add(box(21, 20, 27, 34, 5, STEEL + 1, 0), disc(cx, cy, 5.4, 4, GOLD, 13, 40, 1.4), px(23, 19, ['##', '##'], INK, 20));
    return g;
  },
  salt() {
    const x = 20, g = G(lathe(x, [[21, 12], [24, 13.4], [31, 16], [38, 16.6], [43, 14.6], [46, 9], [46.2, 0]], HIDE));
    g.add(lathe(x - 2, [[8, 0], [9, 2.6], [13, 6.4], [18, 10], [22, 10.6]], PAPER, -2), lathe(x + 5, [[13, 0], [13.6, 2.4], [17, 5.4], [22, 7]], PAPER, 0));
    const rim = torus(x, 21.6, 12.4, 2.6, HIDE + 1, 0); rim.rotation.x = 1.35; g.add(rim);
    // szufelka wbita w sól
    g.add(tube([[24, 16, 6], [30, 9.4, 6], [35, 4, 6]], 1.7, BLOOD, 0), ball(36, 3.6, 2.4, GOLD, 8), plate([[20, 13.6], [25.6, 10.6], [28.4, 14], [25.4, 19], [21, 19]], 2, .8, STEEL, 9));
    // znak kryształu
    g.add(plate([[20, 25.4], [28, 34], [20, 43], [12, 34]], 2, 1, BLOOD, 17), px(17, 30, ['..##..', '.####.', '######', '######', '######', '.####.', '..##..'], SPARK, 24), px(20, 31, ['#..', '##.', '###', '##.', '#..'], HIDE, 26));
    g.add(lathe(39.4, [[37, 0], [38.4, 2], [42.6, 5], [46, 7], [46.2, 0]], PAPER + 1, 12), px(37, 26, ['##', '##'], SPARK, 14), px(39, 31, ['##', '##'], SPARK, 14), px(42, 35, ['#'], SPARK, 14));
    return g;
  },
  bell() {
    const x = 24, b = G(lathe(x, [[12, 0], [12.4, 4.6], [15, 7.6], [21, 9.4], [28, 11], [32, 14], [35.6, 17.6]], GOLD));
    const lip = torus(x, 35.6, 16.6, 2.2, GOLD + 1); lip.rotation.x = Math.PI / 2 - .1; b.add(lip);
    const band = torus(x, 28, 11, 1.1, BLOOD); band.rotation.x = Math.PI / 2 - .1; b.add(band);
    b.add(torus(x, 8, 3.8, 1.5, STEEL, -2), ball(x, 41, 4.2, STEEL + 1, -2));
    const g = G(turn(b, .2, 24, 10));
    for (const [r, s] of [[1, 1], [1, -1]]) for (const R of [20, 25]) { const o = []; for (let i = 0; i <= 10; i++) { const a = -.42 + i / 10 * .84; o.push([24 + s * (R - 1) * Math.cos(a), 18 + (R - 1) * Math.sin(a) * r]); } for (let i = 10; i >= 0; i--) { const a = -.42 + i / 10 * .84; o.push([24 + s * (R + .7) * Math.cos(a), 18 + (R + .7) * Math.sin(a) * r]); } if (R < 23) g.add(flat(o, SPARK, 14)); }
    return g;
  },
  horn() {
    const p = [[13, 36], [25, 36.5], [35, 30], [39, 19], [34, 7], [28.6, 3.6]], g = G(horn(p, 9.4, .7, BONE));
    const c = new THREE.CatmullRomCurve3(p.map(([x, y]) => V(x, y)), false, 'centripetal');
    [.2, .32, .44, .56, .67].forEach((u) => { const q = c.getPoint(u), t = c.getTangent(u), m = mesh(new THREE.TorusGeometry(9.5 - 8.7 * u, .75, 12, 48), HIDE + 1); m.position.copy(q); m.lookAt(q.clone().add(t)); m.rotateX(0); g.add(m); });
    // odcięta podstawa: obręcz i przekrój
    const cut = new THREE.Group(), ring = (r, id, z) => { const m = mesh(new THREE.CylinderGeometry(r, r, 1, 48), id); m.rotation.x = Math.PI / 2; m.position.z = z; return m; };
    const fer = mesh(new THREE.CylinderGeometry(10.4, 10.4, 4, 48), GOLD); fer.rotation.x = Math.PI / 2; fer.position.z = -2;
    cut.add(fer, ring(8.2, HIDE + 2, .6), ring(5.4, EMBER, 1.6), ring(2.6, INK, 2.6)); cut.rotation.y = -.95; cut.position.copy(V(12.4, 36, 10)); g.add(cut);
    return g;
  },
  ecto_vial() {
    const x = 24, g = G(lathe(x, [[14, 5], [21, 5.4], [25, 9.6], [30, 14], [35, 15.6], [40, 14], [44, 9.6], [46, 0]], GLASS));
    g.add(flat([[12, 30.4], [15, 29.4], [19, 31], [24, 29.6], [29, 31], [33, 29.4], [36, 30.4], [37.4, 34], [36, 39], [32, 43], [27, 44.4], [21, 44.4], [16, 43], [12, 39], [10.6, 34]], GHOST, 20));
    g.add(px(18, 34, ['.##.', '####', '####', '.##.'], GLASS, 24), px(27, 37, ['##', '##'], GLASS, 24), px(30, 32, ['###', '###', '###'], GLASS, 24), px(22, 25, ['##', '##'], GHOST, 24), px(25, 20, ['#'], GHOST, 24));
    g.add(px(13, 31, ['.##', '##.', '#..', '#..', '#..'], SPARK, 26), px(20, 17, ['#', '#', '#', '#'], SPARK, 26));
    g.add(lathe(x, [[11.6, 0], [11.6, 7], [15.6, 7], [15.6, 0]], GOLD, 4), lathe(x, [[3, 0], [3, 5.4], [11.6, 4.4], [11.6, 0]], HIDE, 0));
    g.add(tube([[29, 15, 9], [34, 17, 9], [37, 22, 9]], .6, STEEL), plate([[34, 20], [42, 20], [42, 29], [38, 32], [34, 29]], 1, .5, BLOOD, 12), px(37, 23, ['##', '##', '##'], SPARK, 20));
    return g;
  },
  sigil() {
    const x = 24, y = 24, g = G(plate([...Array(8).keys()].map((i) => { const a = (i + .5) * Math.PI / 4; return [x + 24.2 * Math.cos(a), y + 24.2 * Math.sin(a)]; }), 2, 1, COG, -2), disc(x, y, 18.8, 1, DARK, 3, 48, 0));
    const ann = (r, w, id, z) => { const m = mesh(new THREE.RingGeometry(r - w, r, 64), id); return at(m, x, y, z); };
    const line = (a, b, w, id, z) => { const [dx, dy] = [b[0] - a[0], b[1] - a[1]], l = Math.hypot(dx, dy), u = -dy / l * w, v = dx / l * w; return flat([[a[0] + u, a[1] + v], [b[0] + u, b[1] + v], [b[0] - u, b[1] - v], [a[0] - u, a[1] - v]], id, z); };
    g.add(ann(17.6, 2, HOT, 5));
    const T = [[11.4, 16.6], [36.6, 16.6], [24, 38.4]]; T.forEach((p, i) => g.add(line(p, T[(i + 1) % 3], 1.05, HOT, 5)));
    g.add(line([24, 8], [24, 16], 1, HOT, 5));
    const eye = []; for (let i = 0; i <= 12; i++) eye.push([16.6 + i / 12 * 14.8, 23.4 - 5 * Math.sin(i / 12 * Math.PI)]); for (let i = 11; i > 0; i--) eye.push([16.6 + i / 12 * 14.8, 23.4 + 5 * Math.sin(i / 12 * Math.PI)]);
    g.add(flat(eye, SPARK, 8), disc(24, 23.4, 3.2, .1, EMBER, 9, 32, 0), px(23, 21, ['##', '##', '##', '##', '##'], INK, 12));
    for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + Math.PI / 4; g.add(ball(x + 20.4 * Math.cos(a), y + 20.4 * Math.sin(a), 1.5, GOLD, 5)); }
    return g;
  },
  badge() {
    const g = G(flat([[10, 1], [16.4, 1], [26, 13], [22, 15]], BLOOD, -4), flat([[38, 1], [31.6, 1], [22, 13], [26, 15]], BLOOD + 1, -6));
    g.add(box(20, 11, 28, 17, 4, STEEL, 8), plate([[9, 15], [39, 15], [41, 17], [41, 45], [39, 47], [7, 47], [7, 17]], 3, 1.2, GOLD, 0), box(10, 18, 38, 44, 1, PAPER, 5));
    // zdjęcie pracownika
    g.add(box(12, 20, 25, 35, .1, EMBER + 1, 7), px(12, 20, ['.............', '...#######...', '...#######...', '...#######...', '.###########.', '...#######...', '...#######...', '...#######...', '....#####....', '.....###.....', '..#########..', '.###########.', '#############', '#############', '#############'], INK, 8), px(16, 26, ['##.##'], SPARK, 12));
    for (const [y, a, b] of [[21, 28, 36], [24, 28, 34], [27, 28, 36], [38, 12, 27], [41, 12, 23]]) g.add(box(a, y, b, y + 1, .1, INK, 7));
    g.add(disc(33.4, 37, 6, 2, BLOOD + 2, 10, 32, 1.4), px(32, 34, ['.#.', '.#.', '###', '.#.', '.#.', '.#.'], SPARK, 18));
    return g;
  },
  ledger() {
    const g = G(plate([[5, 9], [36, 4], [43, 39], [12, 45]], 1, .1, BLOOD + 1, -10));
    g.add(flat([[8, 41], [38, 35], [44, 38], [43, 43], [13, 47.4], [8, 45]], PAPER, 0), flat([[34, 4], [41, 7.6], [45, 38], [38, 36]], PAPER + 1, 0));
    for (const k of [0, 1]) g.add(flat([[10, 43.6 + k * 2], [40, 38 + k * 2], [40, 38.9 + k * 2], [10, 44.5 + k * 2]], HIDE + 7, 2));
    for (const k of [0, 1]) g.add(flat([[37 + k * 2.4, 7], [38 + k * 2.4, 7], [42 + k * 1.6, 36], [41 + k * 1.6, 36]], HIDE + 7, 2));
    g.add(plate([[4, 7.4], [34, 2], [40, 36.4], [10, 42.4]], 3, 1.2, BLOOD, 4));
    g.add(flat([[4, 7.4], [9, 6.5], [15, 41.4], [10, 42.4]], HIDE + 9, 8.6));
    for (const c of [[[34, 2], [26, 3.4], [35.4, 10]], [[40, 36.4], [32, 38], [38.6, 28.4]]]) g.add(plate(c, 1, .3, GOLD, 9));
    g.add(turn(disc(24.4, 21, 8.4, 2, GOLD + 1, 10, 48, 1.4), 0), px(21, 17, DEMON, INK + 1, 20));
    g.add(flat([[16, 40], [20, 39], [21, 47], [18.6, 45], [17, 47.6]], HOT, 14));
    return g;
  },
  inspector() {
    const g = G(plate([[5, 47], [6, 37], [13, 31.6], [31, 31.6], [38, 37], [39, 47]], 6, 2, COG, -8));
    g.add(flat([[16, 31], [28, 31], [24, 40], [22, 45], [20, 40]], PAPER, 2), flat([[21, 33], [23.4, 33], [24.4, 41], [22.2, 45], [20, 41]], EMBER, 4));
    g.add(plate([[13, 30], [19, 33], [20, 44], [11, 36]], 1, .4, COG + 1, 4), plate([[31, 30], [25, 33], [24, 44], [33, 36]], 1, .4, COG + 1, 4));
    g.add(ball(22, 23.4, 9.4, INK, 0), px(17, 25, ['###', '.##'], HOT, 14), px(24, 25, ['###', '##.'], HOT, 14));
    const brim = disc(22, 17.6, 17.4, 2, STEEL, 0, 48, .4); brim.rotation.x = .24; g.add(brim);
    g.add(lathe(22, [[2.6, 0], [2.8, 6], [4.4, 9], [9, 10], [16.4, 11], [16.4, 0]], COG + 3, 8), lathe(22, [[11.6, 0], [11.6, 10.8], [15.6, 11.4], [15.6, 0]], BLOOD, 10));
    // teczka
    g.add(torus(36.4, 31.6, 3.4, 1.1, STEEL + 1, 14), box(26, 32.6, 47, 46.4, 5, WOOD, 16), box(26, 37, 47, 38.6, 5.4, GOLD + 1, 17), box(34.4, 35.4, 38.6, 40.6, 2, GOLD + 2, 20));
    return g;
  },
  overtime_lamp() {
    const x = 24, g = G(lathe(x, [[9, 0], [9.4, 5], [12, 8.6], [17, 10.6], [24, 11], [34, 11], [34, 0]], BLOOD));
    g.add(flat([[21, 34], [21, 26], [18.6, 21], [20.4, 16.4], [24, 14.6], [27.6, 16.4], [29.4, 21], [27, 26], [27, 34]], HOT, 14), px(22, 19, ['.##.', '####', '####', '####', '####', '.##.'], SPARK, 16));
    g.add(px(15, 15, ['.##', '##.', '#..', '#..', '#..', '#..'], SPARK, 18));
    for (const y of [21]) { const t = torus(x, y, 11.4, .9, STEEL); t.rotation.x = Math.PI / 2 - .16; g.add(t); }
    for (const s of [-1, 1]) g.add(tube([[x, 6, 0], [x + s * 6, 8.4, 9], [x + s * 7.4, 16, 12], [x + s * 7.4, 34, 12]], .85, STEEL + 1));
    g.add(ball(x, 6.6, 2.4, GOLD, 8), lathe(x, [[32.6, 0], [32.6, 13], [36.6, 13.6], [36.6, 0]], GOLD, 2), lathe(x, [[36.6, 0], [36.6, 11.4], [40, 12], [41, 15.6], [46, 16], [46, 0]], COG, 0));
    for (const q of [13, 35]) g.add(ball(q, 43.4, 1.3, STEEL + 2, 16));
    for (const s of [-1, 1]) for (const [a, b, c, d] of [[14.6, 20, 21.6, 20], [13.6, 12.6, 19, 8.6], [13.6, 27.4, 19, 31.4]]) { const n = [-(d - b), c - a], l = Math.hypot(...n), u = n[0] / l * 1.1, v = n[1] / l * 1.1; g.add(flat([[x + s * (a + u), b + v], [x + s * (c + u), d + v], [x + s * (c - u), d - v], [x + s * (a - u), b - v]], HOT, 10)); }
    return g;
  },
};

export const names = Object.keys(ICONS);
let r, cam;
export function render(name) {
  if (!r) {
    r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
    r.setPixelRatio(1); r.setSize(W * S, H * S); r.setClearColor(0, 0); r.toneMapping = THREE.NoToneMapping; r.outputColorSpace = THREE.LinearSRGBColorSpace;
    cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 300); cam.position.z = 150;
  }
  mats.length = 0;
  const sc = new THREE.Scene(), out = {}; sc.add(ICONS[name]());
  ['id', 'nrm'].forEach((p, m) => { for (const q of mats) q.uniforms.mode.value = m; r.render(sc, cam); out[p] = r.domElement.toDataURL('image/png'); });
  return out;
}
