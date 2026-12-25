// 8 próbnych ikon perków 48×48. Prawdziwe bryły, rzut równoległy, 1 jednostka = 1 px ikony (y w dół), render ×S.
// Kanał R = materiał*16 + część, G = głębokość; drugi przebieg = normalna. Tony, kontur i tokeny nadaje pack.py.
import * as THREE from 'three';

export const W = 48, H = 48, S = 8;
const [IRON, BONE, PAPER, HIDE, GOLD, BLOOD, GHOST, DARK, STEEL, INK, SPARK, GLASS, WOOD, EMBER, COG] = [...Array(15).keys()].map((i) => (i + 1) * 16);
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
  contract() {
    const roll = (y) => { const m = mesh(new THREE.CylinderGeometry(3.6, 3.6, 31, 32), PAPER + 1); m.rotation.z = Math.PI / 2; return at(m, 23, y, 4); };
    const g = G(box(10, 7, 36, 40, 1, PAPER), roll(7), roll(40));
    for (const y of [7, 40]) for (const x of [7.2, 38.8]) { const m = mesh(new THREE.CylinderGeometry(2, 2, 1.6, 24), HIDE + 2); m.rotation.z = Math.PI / 2; g.add(at(m, x, y, 4)); }
    [[14, 32], [14, 29], [14, 31], [14, 25], [14, 24]].forEach(([a, b], i) => g.add(box(a, 14 + i * 4, b, 15 + i * 4, .1, INK, 2)));
    return G(turn(g, .1), flat([[28, 34], [34, 34], [34, 47], [31, 44], [28, 47]], BLOOD + 3, 12), flat([[35, 34], [41, 34], [41, 46], [38, 43], [35, 46]], BLOOD + 3, 12),
      disc(34.5, 31.5, 8.8, 3, BLOOD, 16, 11, 2.4), px(33, 28, ['.#.', '.#.', '###', '.#.', '.#.', '.#.'], BONE + 2, 22));
  },
  overtime() {
    const cx = 20, cy = 29, R = 12.6, g = G(torus(cx, cy, 14.4, 2.7, GOLD), disc(cx, cy, 13.4, 2, PAPER, 0, 48, 0));
    const seg = [[cx, cy]]; for (let i = 0; i <= 14; i++) { const a = -Math.PI / 2 + i / 14 * 1.75; seg.push([cx + (R - 1) * Math.cos(a), cy + (R - 1) * Math.sin(a)]); }
    g.add(flat(seg, EMBER, 3));
    for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6, x = cx + 9.8 * Math.sin(a), y = cy - 9.8 * Math.cos(a), r = i % 3 ? .55 : 1; g.add(box(x - r, y - r, x + r, y + r, .1, INK, 4)); }
    g.add(box(cx - 1, cy - 9, cx + 1, cy + 1, .1, INK, 5), turn(box(cx - 1, cy, cx + 1, cy + 7, .1, INK, 5), -.95, cx, cy), disc(cx, cy, 2, 1, GOLD + 1, 7));
    g.add(box(cx - 3, 9.6, cx + 3, 13, 6, GOLD + 2, 2), box(cx - 4.4, 7.6, cx + 4.4, 10, 7, GOLD + 3, 4), torus(cx, 5, 3.2, 1.15, STEEL, -2));
    // iskra nadgodzin
    g.add(plate([[39.6, 1.6], [33, 12.4], [38, 12.4], [35.6, 22.4], [46.6, 9], [41.4, 9], [45.6, 1.6]], 2, .9, SPARK, 14));
    return g;
  },
  bonus() {
    const g = G(lathe(20, [[12.5, 3.4], [16, 5.2], [20, 10], [26, 14.6], [33, 16.6], [39, 16.2], [43, 13.4], [45, 9], [45.4, 0]], HIDE));
    g.add(lathe(20, [[3.6, 0], [3.4, 5], [2.6, 8], [4, 7.4], [8, 4.4], [12.5, 3.4]], HIDE + 1));
    for (const [x, a] of [[14.5, -.5], [18.4, -.12], [22.4, .18], [26, .55]]) g.add(tube([[20 + (x - 20) * .5, 12, 4], [x, 6.5, 5], [x + a * 4, 2.8, 5]], 1.5, HIDE + 1));
    g.add(tube([[17.5, 16, 5], [14.5, 21, 9], [10, 27, 12]], 1.2, HIDE), tube([[22.5, 16, 5], [25, 21, 10], [27.5, 26, 12]], 1.2, HIDE), tube([[20, 16, 6], [19, 23, 12], [18, 30, 15]], 1.1, HIDE));
    const cord = torus(20, 13, 4, 1.5, BLOOD, 0); cord.rotation.x = 1.35; g.add(cord, tube([[23.5, 13, 5], [28, 14, 7], [30, 18, 7]], 1, BLOOD), tube([[23.5, 13, 5], [28.5, 11.5, 6], [32, 13, 6]], 1, BLOOD));
    g.add(disc(41.5, 25, 5, 2, GOLD + 4, -6), disc(35, 35.5, 10.6, 3, GOLD, 24, 48, 1.7), torus(35, 35.5, 8.2, .8, GOLD, 25.4), px(32, 32, DEMON, INK + 1, 30));
    return g;
  },
  wrench() {
    const jaw = [], c = [24, 11]; // paszcza otwarta ku górze, trzonek w dół; całość obrócona o 45°
    for (let i = 0; i <= 30; i++) { const a = -1.03 + (Math.PI + 2.06) * i / 30; jaw.push([c[0] + 10.6 * Math.cos(a), c[1] + 10.6 * Math.sin(a)]); }
    const lo = jaw.findIndex(([x, y]) => y > c[1] + 8.6 && x < c[0] + 4.4), hi = jaw.findIndex(([x, y], i) => i > lo && x < c[0] - 4.4);
    const pts = [...jaw.slice(0, lo), [28.2, 24], [27.4, 38], [20.6, 38], [19.8, 24], ...jaw.slice(hi), [18.6, 11], [21.4, 14.6], [26.6, 14.6], [29.4, 11]];
    const g = G(plate(pts, 4, 1.4, BONE), box(22.6, 22, 25.4, 36, 1, DARK, 6.2));
    g.add(torus(24, 43, 5, 2.5, BONE + 1, 3));
    // owinięty uchwyt
    for (let i = 0; i < 4; i++) g.add(turn(box(19.6, 28 + i * 2.7, 28.4, 30 + i * 2.7, 4, BLOOD + i % 2, 9), .16, 24, 29 + i * 2.7));
    const hex = [...Array(6).keys()].map((i) => [36.4 + 7.6 * Math.cos(i * Math.PI / 3 + .3), 36.6 + 7.6 * Math.sin(i * Math.PI / 3 + .3)]);
    return G(turn(g, -Math.PI / 4, 24, 24), plate(hex, 4, 1.6, GOLD, -8), disc(36.4, 36.6, 3.4, 1, DARK, 0));
  },
  coil() {
    const g = G(box(8, 40, 40, 46, 16, IRON), box(13, 35.5, 35, 40.4, 12, IRON + 1, 2), box(21, 41.4, 27, 44.6, 1, EMBER, 12));
    for (const x of [11.5, 36.5]) g.add(ball(x, 43, 1.3, STEEL + 1, 9));
    g.add(lathe(24, [[15, 4], [36, 4]], DARK));
    for (let i = 0; i < 6; i++) { const t = torus(24, 19.4 + i * 3, 5.4 + i * .3, 1.55, GOLD + i % 2, 0); t.rotation.x = Math.PI / 2 - .16; g.add(t); }
    const top = torus(24, 11.4, 8.4, 3.7, STEEL, 0); top.rotation.x = Math.PI / 2 - .12; g.add(top, lathe(24, [[4, 0], [4.6, 2.4], [8, 3.4]], GOLD + 2, 0));
    const arc = (p, z) => { const o = []; for (const [x, y, w] of p) o.push([x, y - w]); for (const [x, y, w] of [...p].reverse()) o.push([x, y + w]); return flat(o, SPARK, z); };
    for (const f of [(x) => x, (x) => 48 - x]) g.add(flat([[37.6, 13.6], [42.6, 13.6], [40.8, 20], [45.6, 20], [38.4, 35], [40.2, 25], [35.6, 25]].map(([x, y]) => [f(x), y]), SPARK, 12));
    g.add(arc([[34, 7.4, 1.1], [38.4, 4.8, 1.2], [38.8, 7.4, 1.1], [45.4, 2.4, .4]], 12), arc([[14, 7.4, 1.1], [9.6, 5.4, 1.2], [8.4, 8, 1.1], [2.6, 4.4, .4]], 12));
    return g;
  },
  lantern() {
    const x = 24, g = G(torus(x, 5.6, 3.8, 1.25, STEEL), lathe(x, [[9, 0], [9, 3], [11, 4], [16.4, 11.8], [18.4, 12.4], [18.4, 0]], IRON));
    g.add(box(13.4, 18, 34.6, 40, 8, GLASS, 0), lathe(x, [[39, 12], [42, 12.8], [43, 14], [46, 14], [46, 0]], IRON + 1), lathe(x, [[38.6, 0], [38.6, 11], [40.4, 11.8]], IRON + 2));
    for (const q of [12.2, 32.8]) g.add(box(q, 18, q + 3, 40, 3, IRON + 3, 12));
    // duch w szkle
    const s = [[18.4, 38]]; for (let i = 0; i <= 14; i++) { const a = Math.PI + i / 14 * Math.PI; s.push([x + 5.4 * Math.cos(a), 27 + 5.6 * Math.sin(a)]); }
    s.push([29.4, 36.6], [27.6, 34.6], [26, 37.4], [24, 34.8], [22, 37.4], [20.6, 35.6]);
    g.add(flat(s, GHOST, 9), px(21, 25, ['##..##', '##..##', '......', '..##..', '..##..'], INK, 10), px(16, 20, ['##', '#.', '#.'], SPARK + 2, 10));
    g.add(ball(x, 13.4, 1.7, GOLD, 9), box(21.6, 41.6, 26.4, 45, 1, GOLD + 1, 16));
    return g;
  },
  stamp() {
    const g = G(ball(24, 8.4, 6.4, WOOD), lathe(24, [[13.4, 3.6], [17, 2.9], [22, 3.6], [25, 5.4]], WOOD), lathe(24, [[24, 0], [24, 6.2], [27, 6.2], [27, 0]], GOLD, 3));
    g.add(box(11, 26.6, 37, 33.4, 14, IRON, 0), box(12.6, 33, 35.4, 36, 12, BLOOD, 0));
    for (const x of [13.6, 34.4]) g.add(ball(x, 30, 1.2, STEEL, 7.6));
    const p = G(plate([[5, 37], [43, 37], [46.6, 47], [1.4, 47]], .1, 0, PAPER, -20));
    const mark = disc(24, 42, 14, .1, BLOOD + 1, -14, 48, 0); mark.scale.z = .27; p.add(mark, px(19, 40, ['##......##', '.##.##.##.', '..######..', '....##....'], PAPER, -8));
    g.position.y += 3;
    return G(g, p);
  },
  gear() {
    const cx = 24, cy = 29, n = 10, o = [];
    for (let i = 0; i < n; i++) for (const [d, r] of [[-.29, 13], [-.17, 17.2], [.17, 17.2], [.29, 13]]) { const a = (i + .5) / n * 2 * Math.PI - Math.PI / 2 + d; o.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]); }
    const g = G(plate(o, 4, 1.4, COG, 0));
    g.add(disc(cx, cy, 9.6, 1, DARK, 7, 48, 0), disc(cx, cy, 8.4, 1, COG + 1, 8, 48, 1));
    for (let i = 0; i < 4; i++) g.add(disc(cx + 11.6 * Math.cos(i * Math.PI / 2 + .785), cy + 11.6 * Math.sin(i * Math.PI / 2 + .785), 1, 1, DARK, 8, 12, 0));
    g.add(disc(cx, cy, 5.8, 4, STEEL, 8, 48, 1.4), disc(cx, cy, 3.2, 1, EMBER, 12, 32, .2), box(cx - .6, cy - 2.2, cx + .6, cy + 2.2, .1, INK, 14));
    g.add(horn([[14.6, 18], [8, 14.6], [6, 8.6], [9.6, 2.6]], 4, .7, BONE, 12), horn([[33.4, 18], [40, 14.6], [42, 8.6], [38.4, 2.6]], 4, .7, BONE, 12));
    for (const s of [-1, 1]) { const m = torus(24 + s * 9.2, 18.2, 3.5, 1.3, GOLD, 13); m.rotation.y = 1.15 * s; m.rotation.z = -.3 * s; g.add(m); }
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
