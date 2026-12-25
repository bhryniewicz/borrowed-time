// 10 ikon towarów Sklepu 64×64. Prawdziwe bryły, rzut równoległy, 1 jednostka = 1 px ikony (y w dół), render ×S.
// Kanał R = materiał*16 + część, G = głębokość; drugi przebieg = normalna. Tony, kontur i tokeny nadaje pack.py.
import * as THREE from 'three';

export const W = 64, H = 64, S = 8;
const [IRON, BONE, PAPER, HIDE, GOLD, BLOOD, GHOST, DARK, STEEL, INK, SPARK, GLASS, WOOD, EMBER, COG] = [...Array(15).keys()].map((i) => (i + 1) * 16);
const HOT = EMBER + 12;                                   // żar: płaski `alarm` (VAR w pack.py)
// DECAL: końcówka 15 = nadruk bez konturu wokół (pack.py)
const PRINT = EMBER + 15, LIT = SPARK + 15, BLUE = DARK + 1, BLUE2 = DARK + 2;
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
const turn = (g, a, cx = 32, cy = 32) => { const o = new THREE.Group(), p = V(cx, cy); g.position.sub(p); o.add(g); o.position.copy(p); o.rotation.z = a; return o; };
const G = (...m) => new THREE.Group().add(...m.flat());

const rod = (x0, x1, y, r, id, z = 0) => { const m = mesh(new THREE.CylinderGeometry(r, r, x1 - x0, 40), id); m.rotation.z = Math.PI / 2; return at(m, (x0 + x1) / 2, y, z); };
const cog = (cx, cy, r, h, n, tip = .24, base = .34) => [...Array(n).keys()].flatMap((i) => [[-base, r], [-tip, r + h], [tip, r + h], [base, r]].map(([k, R]) => {
  const a = (i + k) / n * 2 * Math.PI - Math.PI / 2; return [cx + R * Math.cos(a), cy + R * Math.sin(a)]; }));
const ring = (x, y, r, w, id, z) => at(mesh(new THREE.RingGeometry(r - w, r, 64), id), x, y, z);
const line = (a, b, w, id, z) => { const dx = b[0] - a[0], dy = b[1] - a[1], l = Math.hypot(dx, dy), u = -dy / l * w / 2, v = dx / l * w / 2; return flat([[a[0] + u, a[1] + v], [b[0] + u, b[1] + v], [b[0] - u, b[1] - v], [a[0] - u, a[1] - v]], id, z); };
const spark = (x, y, z = 40) => px(x - 2, y - 2, ['..#..', '..#..', '#####', '..#..', '..#..'], SPARK, z);

const ICONS = {
  seal_license() {
    const g = G(box(13, 10, 49, 53, 1, PAPER, 0));
    for (const [y, k] of [[8.5, 0], [54.5, 1]]) g.add(rod(9, 53, y, 5, PAPER + 1 + k, 4), rod(5.5, 9, y, 3.4, GOLD + k, 4), rod(53, 56.5, y, 3.4, GOLD + 2 + k, 4));
    // znak pieczęci-pułapki: krąg i trójkąt
    g.add(ring(31, 26, 9.6, 1.7, PRINT, 3));
    const T = [[24, 22.2], [38, 22.2], [31, 34.4]]; T.forEach((p, i) => g.add(line(p, T[(i + 1) % 3], 1.5, PRINT, 3)));
    g.add(px(30, 24, ['##', '##', '##'], INK, 4));
    for (const [y, a, b] of [[39, 17, 33], [42, 17, 30], [45, 17, 32]]) g.add(box(a, y, b, y + 1, .1, INK, 3));
    // lak z dziurką od klucza, wstążki
    g.add(flat([[38, 48], [44, 50], [41, 62], [38, 58.6], [34, 60]], BLOOD + 1, 12), flat([[46, 50], [52, 48], [56, 59], [52, 58.4], [49, 62]], BLOOD + 2, 12));
    const o = [...Array(48).keys()].map((i) => { const a = i / 48 * 2 * Math.PI, r = 11.4 + .9 * Math.sin(a * 7) + .5 * Math.sin(a * 3 + 1); return [46 + r * Math.cos(a), 43 + r * Math.sin(a)]; });
    g.add(plate(o, 3, 1.6, BLOOD, 14), ring(46, 43, 8, 1.2, EMBER + 13, 20));
    g.add(px(43, 38, ['.####.', '######', '######', '.####.', '..##..', '..##..', '.####.', '.####.', '######'], GOLD + 15, 22));
    return g;
  },
  repair_kit() {
    const jaw = [[-8, -5], [-7.4, -10], [-3.4, -13], [-3.4, -6.4], [0, -4.4], [3.4, -6.4], [3.4, -13], [7.4, -10], [8, -5], [6, 0], [2.6, 2.6], [2.6, 30], [-2.6, 30], [-2.6, 2.6], [-6, 0]];
    const g = G(turn(plate(jaw.map(([x, y]) => [20 + x, 16 + y]), 3, 1, STEEL, -8), .3, 22, 36));
    const ham = G(box(41.4, 14, 45.4, 40, 4, GOLD + 1, -8), box(35, 6, 49, 16, 8, COG, -6), plate([[49, 7], [56, 10], [56, 12], [49, 15]], 5, .8, COG + 1, -8), box(33, 5, 36.4, 17, 9, COG + 2, -6));
    g.add(turn(ham, -.2, 42, 36), box(30, 14, 33.6, 40, 3, BLOOD + 5, -14), box(29, 8, 34.6, 21, 4, GOLD + 5, -14));
    // skrzynka
    g.add(box(6, 32, 58, 60, 12, BLOOD, 6), box(4, 29, 60, 37, 14, BLOOD + 1, 7));
    for (const x of [10, 49]) g.add(box(x, 29, x + 5, 60, 14.6, STEEL + 1, 7.2), ball(x + 2.5, 33, 1, INK, 15), ball(x + 2.5, 56, 1, INK, 15));
    g.add(plate(cog(32, 46.6, 7.2, 2.6, 8), 2, .8, GOLD, 14), disc(32, 46.6, 3, 1, INK, 18, 32, 0), box(28.6, 31, 35.4, 36, 3, GOLD + 2, 15));
    return g;
  },
  salt_bag() {
    const x = 28, g = G(lathe(x, [[19, 5.4], [22, 9], [27, 15], [35, 20.4], [45, 22.4], [54, 21], [59, 16], [61, 9], [61, 0]], HIDE));
    // zawiązana szyja i rozchylony brzeg
    g.add(plate([[23, 18], [16.6, 6], [21.4, 7.6], [24.4, 3.4], [28.4, 6.6], [33, 3], [35.4, 7.4], [40.4, 6.4], [33.4, 18]], 5, 1.6, HIDE + 1, -2));
    for (const [a, b] of [[25, 9], [31, 9]]) g.add(line([a, b], [28 + (a - 28) * .6, 16], 1, INK, 8));
    const t = torus(x, 19, 6, 2.2, BLOOD, 0); t.rotation.x = 1.4; g.add(t);
    g.add(tube([[33, 19, 6], [38, 21, 9], [41, 27, 12]], 1.2, BLOOD + 1), tube([[33, 19, 6], [36, 24, 10], [35, 29, 14]], 1.2, BLOOD + 2));
    // etykieta z kryształem
    g.add(plate([[24, 30], [36, 42.5], [24, 55], [12, 42.5]], 2, 1.2, BLOOD + 3, 23), plate([[24, 34.6], [31, 42.5], [24, 50.4], [17, 42.5]], 2, 2, PAPER + 3, 27));
    // usypana sól i kryształy
    g.add(lathe(48, [[45, 0], [46, 2.4], [51, 6.6], [57, 11], [61, 14], [61.2, 0]], PAPER, 20));
    for (const [a, b, r, k] of [[42, 57, 3.4, 0], [53.4, 56, 3.8, 1], [47.6, 51, 2.8, 2]]) g.add(turn(plate([[a - r, b - r], [a + r, b - r], [a + r, b + r], [a - r, b + r]], 3, 1.2, BONE + k, 34), .5 + k * .3, a, b));
    g.add(spark(54, 40));
    return g;
  },
  holy_oil() {
    // mosiężna oliwiarka z długim dziobem, kropla oleju, krąg światła
    const x = 26, g = G(lathe(x, [[27, 0], [27, 5], [30, 7], [34, 13], [40, 17], [47, 18.4], [54, 18], [54, 0]], GOLD), lathe(x, [[53, 0], [53, 19.6], [57, 20], [60, 19], [60, 0]], COG, 1));
    g.add(horn([[27, 28], [30, 17], [40, 11], [51, 13]], 4, 1.8, GOLD + 1, 0), lathe(x, [[23.4, 0], [23.4, 6], [28.4, 7.4], [28.4, 0]], BLOOD, 5));
    g.add(tube([[17, 34], [8, 29], [4, 37], [5, 47], [10, 51]], 2.3, STEEL, -8));
    // znak: czteroramienna gwiazda
    g.add(disc(26, 44, 8.4, 2, BLOOD + 1, 17, 48, 1), flat([[26, 36.4], [27.8, 42.2], [33.6, 44], [27.8, 45.8], [26, 51.6], [24.2, 45.8], [18.4, 44], [24.2, 42.2]], LIT, 22));
    // kropla
    g.add(lathe(53, [[19, 0], [23, 1.8], [28, 4.6], [32, 5.4], [35.6, 4], [37, 0]], GOLD + 3, 8), px(50, 28, ['.#', '#.', '#.', '#.'], LIT, 22));
    for (const [a, b, q] of [[45, 22, ['#..', '.#.']], [59, 22, ['..#', '.#.']], [44, 30, ['##']], [61, 30, ['##']], [45, 38, ['.#.', '#..']], [59, 38, ['.#.', '..#']]]) g.add(px(a, b, q, LIT, 8));
    return g;
  },
  spare_gear() {
    const cx = 27, cy = 34, h = [...Array(5).keys()].map((i) => { const a = i * 2 * Math.PI / 5 - Math.PI / 2; return circ(cx + 12 * Math.cos(a), cy + 12 * Math.sin(a), 3.9); });
    const g = G(plate(cog(cx, cy, 20.6, 5, 12), 5, 1.4, GOLD, 0, h), ring(cx, cy, 18.6, 1.1, GOLD + 14, 6));
    g.add(disc(cx, cy, 6.6, 4, STEEL, 8, 48, 1.6), px(cx - 2, cy - 2, ['####', '####', '####', '####'], INK, 14));
    g.add(plate(cog(50, 13, 7.6, 3.6, 8), 4, 1.2, COG, 12), disc(50, 13, 3, 1, INK, 18, 32, 0));
    // metka części zamiennej na sznurku
    g.add(tube([[38, 42, 8], [43, 41, 12], [47, 44, 14]], .8, BONE), turn(plate([[42, 47], [46, 43], [60, 43], [60, 57], [46, 57], [42, 53]], 1, .6, BLOOD, 14), 0, 49, 50));
    g.add(px(45, 48, ['##', '##'], INK, 20), px(49, 48, ['#######', '.......', '#####..', '.......', '#######'], LIT, 20));
    return g;
  },
  steam_cell() {
    const x = 32, g = G(lathe(x, [[17, 0], [17, 13], [49, 13], [49, 0]], DARK, -2));
    // para w szkle: kłęby
    for (const [a, b, r, k] of [[25, 42, 6.4, 0], [38, 42, 7, 1], [30, 34, 6.8, 2], [39, 30, 5.2, 3], [27, 25, 4.6, 4], [36, 21.6, 3.2, 5]]) g.add(ball(a, b, r, PAPER + k, 6));
    g.add(px(21, 23, ['.##', '##.', '##.', '#..', '#..', '#..', '#..', '#..'], LIT, 24));
    for (const s of [-1, 1]) g.add(rod(0, 1, 0, .1, INK), box(x + s * 14 - 1.6, 16, x + s * 14 + 1.6, 50, 4, GOLD + 4 + s, 12));
    g.add(lathe(x, [[11, 0], [11, 11], [13, 14.6], [19.4, 16], [19.4, 0]], GOLD, 2), lathe(x, [[46.6, 0], [46.6, 16], [52, 16], [52, 0]], GOLD + 1, 2), lathe(x, [[52, 0], [52, 17.6], [58, 18.4], [61, 17], [61, 0]], COG, 2));
    for (const q of [19, 27.6, 36.4, 45]) g.add(ball(q, 49.4, 1.2, STEEL + 1, 19));
    // styk i zaworek
    g.add(lathe(x, [[5, 0], [5, 4.6], [11, 5.4], [11, 0]], STEEL, 2), rod(24, 40, 4, 2.4, BLOOD, 4));
    g.add(box(24, 54, 40, 59, 1, INK, 22)); for (let i = 0; i < 4; i++) g.add(box(25 + i * 4, 55, 28 + i * 4, 58, .1, i < 3 ? EMBER + 12 : EMBER + 14, 24));
    // upust pary
    for (const [a, b, r, k] of [[46.6, 10, 2.6, 6], [52, 7, 3.6, 7], [58, 8, 2.6, 8]]) g.add(ball(a, b, r, PAPER + k, -4));
    return g;
  },
  ecto_jar() {
    const x = 32, g = G(lathe(x, [[17, 14], [20, 18.6], [25, 21.4], [50, 21.4], [57, 19], [61, 14], [61, 0]], GLASS));
    const L = []; for (let i = 0; i <= 24; i++) L.push([13 + i / 24 * 38, 27 + 1.5 * Math.sin(i / 24 * 4 * Math.PI)]); L.push([51, 50], [48.4, 55.6], [44.6, 58.6], [19.4, 58.6], [15.6, 55.6], [13, 50]);
    g.add(flat(L, GHOST + 1, 23));
    // duszek w ektoplazmie
    const c = [[20, 55]]; for (let i = 0; i <= 14; i++) { const a = Math.PI + i / 14 * Math.PI; c.push([32 + 9.6 * Math.cos(a), 43 + 9 * Math.sin(a)]); } c.push([44, 55], [39.4, 50.6], [36, 55], [32, 50.6], [28, 55], [24.6, 50.6]);
    g.add(flat(c, SPARK + 1, 26), px(20, 29, ['##....', '##....', '###...', '.###..', '.#####', '..####', '..####'], LIT, 27), px(38, 29, ['....##', '....##', '...###', '..###.', '#####.', '####..', '####..'], LIT, 27), px(25, 39, ['#....', '###..', '#####', '.###.'], INK, 28), px(34, 39, ['....#', '..###', '#####', '.###.'], INK, 28), px(27, 45, ['#........#', '##.####.##', '.########.', '..#.##.#..'], INK, 28));
    for (const [a, b, r] of [[17, 47, 3], [45, 33, 3], [15, 33, 2], [47, 46, 2]]) g.add(px(a, b, Array(r).fill('#'.repeat(r)), GLASS + 15, 27));
    g.add(px(13, 24, ['.##', '##.', '##.'], LIT, 30), px(13, 32, Array(9).fill('#'), LIT, 30));
    // pokrywa z klamrą
    g.add(lathe(x, [[13, 0], [13, 16.4], [18, 16.4], [18, 0]], GOLD, 8), lathe(x, [[5.4, 0], [5.8, 8], [8, 14], [13, 15], [13, 0]], COG, 8), ball(x, 4.6, 3, GOLD + 1, 10));
    for (const s of [-1, 1]) g.add(tube([[x + s * 15.6, 11, 12], [x + s * 21, 15, 12], [x + s * 19, 22, 12]], 1.3, STEEL));
    return g;
  },
  blueprint() {
    // ciemny arkusz z kreską, rozwinięty między dwoma zwojami; cyrkiel
    const IN = DARK + 15, g = G(box(9, 9, 55, 56, 1, BLUE, 0), box(14, 11, 50, 54, .1, BLUE2, 3));
    for (let i = 0; i < 5; i++) g.add(box(19 + i * 6, 11, 20 + i * 6, 54, .1, BLUE + 12, 3.4));
    for (let i = 0; i < 7; i++) g.add(box(14, 14 + i * 6, 50, 15 + i * 6, .1, BLUE + 12, 3.4));
    g.add(flat(cog(28, 30, 10, 3.4, 8), LIT, 5), flat(cog(28, 30, 8.6, 3.4, 8, .15, .25), IN, 6), ring(28, 30, 4.4, 1.5, LIT, 7), px(27, 29, ['##', '##'], LIT, 7));
    g.add(px(15, 47, ['#.........................#', '###########################', '#.........................#'], PRINT, 7), px(41, 14, ['########', '........', '#####...', '........', '#######.'], LIT, 7));
    for (const [x, y0, y1, k] of [[8.6, 6, 59, 0], [55.4, 6, 59, 1]]) g.add(lathe(x, [[y0, 0], [y0, 4.8], [y1, 4.8], [y1, 0]], PAPER + k, 6), at(mesh(new THREE.TorusGeometry(2, .5, 8, 24), INK), x, y0 + 1.5, 14));
    // cyrkiel
    const [tx, ty] = [46, 29];
    for (const [a, b, k] of [[37.6, 58, 0], [55, 56, 1]]) g.add(horn([[tx, ty], [tx + (a - tx) * .72, ty + (b - ty) * .72]], 2.4, 1.8, GOLD + k, 18), horn([[tx + (a - tx) * .72, ty + (b - ty) * .72], [a, b]], 1.4, .7, STEEL + k, 18));
    g.add(disc(tx, ty, 4.4, 3, GOLD + 2, 24, 32, 1.4), box(tx - 1.4, ty - 8, tx + 1.4, ty - 3, 3, STEEL + 2, 20));
    return g;
  },
  overtime_pass() {
    const notch = (x0, y0, x1, y1) => { const o = [], arc = (cx, cy, a0) => { for (let i = 0; i <= 8; i++) { const a = a0 + i / 8 * Math.PI; o.push([cx + 4 * Math.cos(a), cy - 4 * Math.sin(a)]); } }, m = (y0 + y1) / 2;
      o.push([x0, y0], [x1, y0]); arc(x1, m, Math.PI / 2); o.push([x1, y1], [x0, y1]); arc(x0, m, -Math.PI / 2); return o; };
    const t = G(plate(notch(2.6, 17.6, 61.4, 48.4), 2, .2, PAPER, 0));
    t.add(flat(notch(45, 17.6, 61.4, 48.4).map(([x, y], i, o) => i > 11 ? [45, y] : [x, y]), BLOOD, 6));
    for (let i = 0; i < 5; i++) t.add(box(43.6, 19.4 + i * 6, 45.4, 22.6 + i * 6, .1, INK, 8));
    const g = G(turn(t, .2, 32, 33));
    // tarcza zegara z czerwonym wycinkiem doliczonego czasu, plus
    const cx = 24, cy = 35, seg = [[cx, cy]]; for (let i = 0; i <= 12; i++) { const a = i / 12 * 2.1; seg.push([cx + 9.4 * Math.sin(a), cy - 9.4 * Math.cos(a)]); }
    g.add(disc(cx, cy, 13, 4, GOLD + 1, 10, 48, 1.4), disc(cx, cy, 10, 1, PAPER + 1, 13, 48, 0), flat(seg, HOT + 1, 15), line([cx, cy + .5], [cx, cy - 8], 2, INK, 17), line([cx - .5, cy], [cx + 6.6, cy + 3.8], 2, INK, 17), box(cx - 1.5, cy - 16, cx + 1.5, cy - 12, 3, GOLD + 2, 9));
    g.add(px(49, 24, ['..##..', '..##..', '######', '######', '..##..', '..##..'], LIT, 20));
    return g;
  },
  lucky_token() {
    const chip = (cx, cy, k, z) => { const g = G(disc(cx, cy, 23, 5, BLOOD + k, z, 72, 1.6));
      for (let i = 0; i < 8; i++) { const a = (i + .5) * Math.PI / 4, p = (d, r) => [cx + r * Math.cos(a + d), cy + r * Math.sin(a + d)]; g.add(plate([p(-.15, 17.6), p(-.13, 22.8), p(.13, 22.8), p(.15, 17.6)], .6, 0, BONE + k, z + 2.4)); }
      return g.add(disc(cx, cy, 17, 3, GOLD + k, z + 4, 64, 1.8), ring(cx, cy, 14, 1, GOLD + 14, z + 6)); };
    const g = G(chip(37, 26, 1, -10), chip(27, 37, 0, 4));
    // siódemka
    g.add(plate([[19, 28], [36, 28], [36, 32.6], [29.4, 47], [23.4, 47], [29.6, 33.6], [22.6, 33.6], [22.6, 36], [19, 36]], 1.4, .2, BLOOD + 4, 13));
    g.add(spark(8, 11), px(15, 5, ['.#.', '###', '.#.'], SPARK, 40), px(57, 53, ['.#.', '###', '.#.'], SPARK, 40));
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
