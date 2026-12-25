// 8 ikon kar z Rozporządzeń kontrolera 48×48. Prawdziwe bryły, rzut równoległy, 1 jednostka = 1 px ikony (y w dół), render ×S.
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
const G = (...m) => { const g = new THREE.Group(); if (m.length) g.add(...m.flat()); return g; };


const DEMON = ['#.....#', '##...##', '#######', '#.###.#', '#..#..#', '#######', '.##.##.', '.#.#.#.'];
/** Znak kontrolera: lakowa pieczęć z krzyżykiem – wspólny motyw konfiskat. */
const seal = (x, y, r, z) => G(disc(x, y, r, 3, BLOOD, z, 11, 2.2), px(Math.round(x - 2.5), Math.round(y - 2.5), ['##.##', '#####', '.###.', '#####', '##.##'], SPARK, z + 6));
const facet = (g, id) => { g = g.toNonIndexed(); g.computeVertexNormals(); return mesh(g, id); };
/** Kryształ: sześciokątny graniastosłup z ostrymi końcami; (x, y) = środek, h = wysokość, r = promień. */
const gem = (x, y, h, r, id, z, a = 0) => {
  const t = h * .3, b = h * .16, g = G();
  for (const [geo, dy] of [[new THREE.CylinderGeometry(r, r * .86, h - t - b, 6), (b - t) / 2], [new THREE.CylinderGeometry(0, r, t, 6), (h - t) / 2], [new THREE.CylinderGeometry(r * .86, r * .3, b, 6), -(h - b) / 2]]) { const m = facet(geo, id); m.position.y = dy; g.add(m); }
  g.children.forEach((m) => { m.rotation.y = .3; });
  g.rotation.z = a; return at(g, x, y, z);
};

const ICONS = {
  block_perk() {
    const g = G(plate([[5, 3], [35, 3], [37, 5], [37, 35], [35, 37], [5, 37], [3, 35], [3, 5]], 3, 1.6, IRON, 0), box(7, 7, 33, 33, .5, DARK, 5));
    const o = [], n = 8, cx = 18.5, cy = 18.5;
    for (let i = 0; i < n; i++) for (const [d, r] of [[-.34, 7.4], [-.2, 10.6], [.2, 10.6], [.34, 7.4]]) { const a = i / n * 2 * Math.PI + d; o.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]); }
    g.add(plate(o, 2, 1, IRON + 1, 7), disc(cx, cy, 3, 1, DARK, 12, 24, 0));
    for (const [x, y] of [[5.4, 5.4], [34.6, 5.4], [5.4, 34.6]]) g.add(ball(x, y, 1, STEEL + 1, 6));
    g.add(tube([[27, 32], [27, 23], [28.6, 18.6], [33.5, 16.6], [38.4, 18.6], [40, 23], [40, 32]], 2.1, STEEL, 20));
    g.add(plate([[23, 27], [44, 27], [45, 28], [45, 44], [43, 46], [24, 46], [22, 44], [22, 28]], 5, 1.7, GOLD, 24));
    g.add(disc(33.5, 34.5, 2.6, .2, DARK, 34, 24, 0), flat([[32.5, 35], [34.5, 35], [35.6, 42], [31.4, 42]], DARK, 34));
    return g;
  },
  take_machine() {
    const g = G(box(6, 39, 42, 46, 18, IRON, 0), lathe(24, [[13, 9], [15, 13.4], [19, 14.4], [36, 14.4], [40, 13]], COG), lathe(24, [[5, 0], [5.6, 4], [8.4, 8], [13.6, 10.6], [13.6, 0]], IRON + 1));
    g.add(lathe(24, [[1.6, 0], [2, 1.7], [5, 1.4], [6, 3]], GOLD, 2), lathe(24, [[14, 14], [14, 15.4], [17, 15.4], [17, 14]], GOLD + 1), lathe(24, [[36, 14.6], [36, 15.8], [39.4, 15.8], [39.4, 14]], GOLD + 2));
    for (const f of [(x) => x, (x) => 48 - x]) g.add(tube([[f(12), 11], [f(6.4), 13], [f(4.6), 18], [f(4.6), 40]], 1.9, STEEL, -6), ball(f(9.6), 42.6, 1.3, STEEL + 1, 9));
    const strip = (a, id, z) => turn(box(1.5, 25, 46.5, 29, .1, id, z), a, 24, 27);
    g.add(strip(.62, PAPER, 22), strip(-.62, PAPER + 1, 24));
    for (const x of [11, 33]) g.add(box(x, 24, x + 4, 30, .2, EMBER + 12, 20));
    return G(g, seal(24, 27, 7.4, 28));
  },
  take_crystal() {
    const g = G(gem(24, 22.6, 27, 7, BLOOD, 6));
    // szczypce kontrolera
    for (const f of [(x) => x, (x) => 48 - x]) g.add(horn([[f(24), 4.4], [f(15), 6], [f(9), 12], [f(9.4), 19], [f(14.6), 24.4]], 2.4, 1.3, STEEL + (f(0) ? 1 : 0), 20));
    g.add(box(22, 0, 26, 5, 4, IRON, 10), disc(24, 5.4, 3.6, 2, GOLD, 28, 24, 1));
    // puste gniazdo
    const r = torus(24, 42, 10.6, 2.4, GOLD + 1, -4); r.rotation.x = -1.12; g.add(r);
    const h = disc(24, 42, 10, .2, DARK, -6, 40, 0); h.rotation.x = Math.PI / 2 - 1.12; g.add(h);
    for (const s of [-1, 1]) g.add(horn([[24 + s * 11, 43], [24 + s * 14, 38.4], [24 + s * 12, 33.6]], 1.7, .8, GOLD + 2, 6));
    return g;
  },
  take_crystals() {
    const g = G(gem(12.4, 19, 29, 5.4, BONE, -10, .3), gem(35.6, 19, 29, 5.4, HIDE, -10, -.3), gem(24, 16, 30, 7.4, BLOOD + 1, -2));
    g.add(plate([[5, 27], [43, 27], [41, 46], [7, 46]], 8, 1.4, IRON, 8), box(3.6, 25, 44.4, 29.6, 14, COG, 8));
    for (const x of [10, 38]) g.add(ball(x, 42, 1.2, STEEL + 1, 19));
    g.add(box(21, 24.4, 27, 46, .1, PAPER, 22));
    return G(g, seal(24, 36.6, 7.8, 26));
  },
  take_currency() {
    const g = G(), y0 = 21;
    const body = lathe(20, [[26, 6.6], [29, 8], [33, 13], [38, 16.4], [42, 17], [45, 14], [46, 0]], HIDE); g.add(body);
    // rozchylony, pusty kołnierz
    g.add(lathe(20, [[y0, 11.4], [23.4, 9], [26.6, 6.6]], HIDE + 1, 2));
    const rim = torus(20, y0, 10.4, 1.7, HIDE + 2, 6); rim.rotation.x = -1.1; g.add(rim);
    const hole = disc(20, y0, 10, .2, DARK, 8, 40, 0); hole.rotation.x = Math.PI / 2 - 1.1; g.add(hole);
    g.add(tube([[16, 29, 9], [13, 34, 14], [9, 38, 14]], 1, HIDE + 3), tube([[20, 29, 10], [21, 35, 16], [19, 41, 18]], 1, HIDE + 3), tube([[24, 29, 9], [28, 34, 14], [31, 40, 12]], 1, HIDE + 3));
    const cord = torus(20, 27.4, 6.8, 1.4, BLOOD, 2); cord.rotation.x = 1.3; g.add(cord, tube([[26, 28, 6], [31, 28, 9], [36, 33, 9], [35, 39, 9], [40, 45, 9]], 1.1, BLOOD, 6));
    // ćma zamiast monet
    g.add(px(27, 3, ['.###.....###.', '#####...#####', '##.###.###.##', '#############', '.#####.#####.', '..###...###..', '..##.....##..'], PAPER, 20), px(33, 4, ['#', '#', '#', '#', '#', '#'], INK, 24));
    g.add(px(22, 14, ['#'], PAPER, 20), px(25, 11, ['#'], PAPER, 20));
    return g;
  },
  end_floor() {
    const g = G(), cx = 24, cy = 21;
    g.add(plate([[10, 46], [10, cy], ...[...Array(15).keys()].map((i) => [cx - 14 * Math.cos(i / 14 * Math.PI), cy - 14 * Math.sin(i / 14 * Math.PI)]), [38, cy], [38, 46]], .5, 0, DARK, -6));
    // skrzydła z desek
    for (let i = 0; i < 6; i++) { const x = 11.4 + i * 4.2 + (i > 2 ? .4 : 0), m = Math.abs(x + 1.8 - cx), t = cy - Math.sqrt(Math.max(0, 13 ** 2 - m * m)); g.add(box(x, t, x + 3.4, 46, 1, WOOD + 12, -2)); }
    for (const y of [18, 41]) g.add(box(11, y, 37, y + 2.6, 1, COG + 1, 2));
    // ościeże: kamienie łuku
    const st = (a0, a1, id) => plate([[cx + 13 * Math.cos(a0), cy - 13 * Math.sin(a0)], [cx + 20 * Math.cos(a0), cy - 20 * Math.sin(a0)], [cx + 20 * Math.cos(a1), cy - 20 * Math.sin(a1)], [cx + 13 * Math.cos(a1), cy - 13 * Math.sin(a1)]], 4, .8, id, 4);
    for (let i = 0; i < 7; i++) if (i !== 3) g.add(st(i / 7 * Math.PI, (i + 1) / 7 * Math.PI, COG + 2 + i % 2));
    g.add(plate([[20, 9.6], [18.6, 0.8], [29.4, 0.8], [28, 9.6]], 6, .8, IRON + 2, 6));
    for (const x of [4, 37]) for (let i = 0; i < 3; i++) g.add(box(x, cy + i * 8, x + 7, cy + 8 + i * 8, 4, COG + 2 + (i + 1) % 2, 4));
    g.add(turn(box(4, 27, 44, 33.4, .1, PAPER, 16), .12, 24, 30));
    return G(g, seal(24, 30, 8.4, 22));
  },
  fine() {
    const g = G(), coin = (x, y, r, i) => { const m = mesh(new THREE.CylinderGeometry(r, r, 3.4, 40), GOLD + i % 4); m.rotation.x = .5; return at(m, x, y, 0 + (46 - y)); };
    for (let i = 0; i < 6; i++) g.add(coin(14 + [0, 1, -.6, .6, 0, 1][i], 41 - i * 3.6, 10, i));
    for (let i = 0; i < 2; i++) g.add(coin(33.6 + i, 41.4 - i * 3.6, 10, i + 1));
    const top = disc(15, 21.6, 6.6, .2, GOLD + 5, 40, 32, 0); top.rotation.x = .5; g.add(top);
    g.add(disc(34.6, 13.4, 11.4, 3, BLOOD, 44, 11, 2.4), px(29, 12, ['###########', '###########', '###########'], SPARK, 56));
    return g;
  },
  audit() {
    const g = G();
    // otwarta księga
    g.add(plate([[2, 17], [24, 20], [46, 17], [46, 43], [24, 46], [2, 43]], 2, .8, BLOOD, -10));
    g.add(plate([[4.4, 13], [14, 12], [23.4, 16], [23.4, 43], [14, 39.4], [4.4, 40.4]], 1, .6, PAPER, -4), plate([[43.6, 13], [34, 12], [24.6, 16], [24.6, 43], [34, 39.4], [43.6, 40.4]], 1, .6, PAPER + 1, -4));
    for (let i = 0; i < 5; i++) g.add(box(7, 18 + i * 4, [18, 15, 19, 13, 17][i], 19 + i * 4, .1, INK, 2), box(30, 18 + i * 4, 41, 19 + i * 4, .1, INK, 2));
    // lupa
    g.add(turn(G(box(24.6, 38, 29.4, 42, 5, GOLD + 1, 14), box(24, 41, 30, 53, 6, WOOD, 14)), .78, 27, 24));
    g.add(disc(27, 24, 12.4, .2, HIDE + 12, 12, 48, 0), torus(27, 24, 12.4, 2.2, GOLD, 18));
    g.add(px(21, 17, ['############', '############'], INK, 14), px(23, 22, ['##...##', '###.###', '.#####.', '..###..', '.#####.', '###.###', '##...##'], EMBER + 12, 14));
    g.add(px(18, 19, ['..#', '.##', '##.', '#..'], SPARK, 15));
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
