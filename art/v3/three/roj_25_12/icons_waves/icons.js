// 16 ikon fal i stworów 48×48 (treść w polu 3…45, zapas na obwódkę stanu `now`). Rzut równoległy, 1 jednostka = 1 px, render ×S.
// Kanał R = materiał*16 + część, G = głębokość; drugi przebieg = normalna. Tony, kontur i tokeny nadaje pack.py.
import * as THREE from 'three';

export const W = 48, H = 48, S = 8;
const [IRON, BONE, PAPER, HIDE, GOLD, BLOOD, GHOST, DARK, STEEL, INK, SPARK, GLASS, SKIN, EMBER, COG] = [...Array(15).keys()].map((i) => (i + 1) * 16);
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
const G = (...m) => { const g = new THREE.Group(), a = m.flat(); if (a.length) g.add(...a); return g; };

const DEMON = ['#.....#', '##...##', '#######', '#.###.#', '#..#..#', '#######', '.##.##.', '.#.#.#.'];   // jak na monecie zasobu

// ---- części wspólne ----
const mir = (r) => [...r].reverse().join('');
/** Oczy: rysunek lewego, prawe lustrzane; gap = odstęp od osi. */
const eyes = (x, y, rows, gap, id, z) => G(px(x - gap - rows[0].length, y, rows, id, z), px(x + gap, y, rows.map(mir), id, z));
const FACE = [[-.62, -.78], [.62, -.78], [.96, -.3], [.82, .25], [.48, .66], [.26, 1], [-.26, 1], [-.48, .66], [-.82, .25], [-.96, -.3]];
const face = (x, y, w, h, id, z = 0) => plate(FACE.map(([a, b]) => [x + a * w, y + b * h]), 3, 1.6, id, z);
/** Para rogów: punkty prawego względem osi. */
const horns = (x, y, pts, r0, r1, id, z = -4) => G([-1, 1].map((s) => horn(pts.map(([a, b]) => [x + s * a, y + b]), r0, r1, id, z)));
const ears = (x, y, w, h, id, z) => G([-1, 1].map((s) => plate([[x + s * w * .7, y - 2], [x + s * (w + h), y - 4], [x + s * w * .75, y + 4]], 1, .4, id, z)));
/** Mała głowa do tłumu, ok. 11×13 px; prosta: maska, rogi, dwa oczy. */
const imp = (x, y, k, z, id, r = 5.2) => G(face(x, y, r, r * 1.05, id + k, z), horns(x, y - r * .6, [[r * .55, 0], [r * 1.05, -r * .45], [r * .95, -r * 1.15]], r * .27, .5, BONE + k, z - 2),
  eyes(Math.round(x), Math.round(y) - 1, r > 4.5 ? ['##', '.#'] : ['#'], 1, r > 4.5 ? SPARK : HOT, z + 8));
const wing = (s, x, y, id, z) => plate([[0, 0], [5, -9], [9, -15], [11, -8], [15, -6], [13, 0], [14, 7], [9, 5], [7, 11], [3, 7], [0, 9]].map(([a, b]) => [x + s * a, y + b]), 1, .6, id, z);
/** Czaszka z rogami (minibos, bos). */
const skull = (x, y, r, z) => { const b = ball(x, y, r, BONE, z); b.scale.set(1, .92, .7);
  const q = r / 9; return G(b, plate([[-5.2, 4], [5.2, 4], [4.4, 11], [-4.4, 11]].map(([a, c]) => [x + a * q, y + c * q]), 3, 1, BONE + 1, z + 3), eyes(x, Math.round(y - 1), r > 9 ? ['###..', '#####', '#####', '.####'] : ['##..', '####', '.###'], 1, INK, z + 20),
    eyes(x, Math.round(y + 1), ['##'], r > 9 ? 2 : 1, HOT, z + 22), px(x - 1, Math.round(y + 4 * q), ['##', '##'], INK, z + 20), px(x - 4, Math.round(y + 8 * q), ['.#.##.#.', '.#.##.#.', '.#.##.#.'], INK, z + 20)); };
const HP = [[8.5, 0], [15, -2], [17.6, -9], [14.6, -17]];

const ICONS = {
  // ---- fale ----
  normal() { return G(imp(11.6, 20, 1, -14, SKIN, 7.4), imp(36.4, 20, 2, -14, SKIN, 7.4), face(24, 34, 9.4, 10, BLOOD, 10), horns(24, 27, [[5, 0], [8, -4], [6, -10]], 2.4, .7, BONE + 3, 8), eyes(24, 31, ['###', '.##'], 2, SPARK, 30), px(21, 38, ['######', '#.##.#'], INK, 30)); },
  swarm() {
    const g = G(); let k = 0;
    for (const [x, y, z] of [[13, 13, 0], [35, 13, 0], [24, 18, 8], [10, 28, 14], [38, 28, 14], [24, 32, 18], [15.4, 40, 28], [32.6, 40, 28]]) {
      const id = k % 3 === 2 ? BLOOD : SKIN; k++;
      g.add(face(x, y, 5.4, 5, id + k, z), px(Math.round(x) - 5, Math.round(y) - 7, ['#........#', '##......##', '.##....##.'], BONE + k, z + 8), px(Math.round(x) - 3, Math.round(y) - 1, ['##..##'], SPARK, z + 9));
    }
    return g;
  },
  horde() {
    const g = G(box(23, 4, 25, 30, 2, GOLD, -14), ball(24, 5, 2, GOLD + 1, -12), plate([[13, 7], [35, 7], [35, 27], [29.5, 23], [24, 27], [18.5, 23], [13, 27]], 1, .6, BLOOD, -10), box(11, 6, 37, 8.4, 3, GOLD + 2, -6));
    g.add(px(20, 10, DEMON, SPARK, 0));
    g.add(imp(11, 31, 1, 4, SKIN, 6), imp(37, 31, 2, 4, SKIN, 6), imp(24, 32, 3, 8, SKIN, 6), imp(17.5, 38, 4, 20, BLOOD, 6), imp(30.5, 38, 5, 20, BLOOD, 6));
    return g;
  },
  elite() {
    const g = G(); for (const a of [-.78, .78]) g.add(turn(G(plate([[22, 1], [24, -3], [26, 1], [26, 38], [22, 38]], 1, .8, STEEL, -20), box(18, 36, 30, 39, 3, GOLD, -18), box(22.6, 39, 25.4, 47, 2, HIDE, -18)), a, 24, 24));
    g.add(face(24, 26, 12.4, 13.4, BLOOD, 0), horns(24, 18, [[6, 0], [10, -3], [10.6, -9], [7, -14]], 3, .8, BONE, 2));
    g.add(eyes(24, 23, ['##...', '####.', '.####'], 2, SPARK, 20), px(18, 32, ['############', '.#..#..#..#.'], INK, 20));
    g.add(plate([[24, 10], [27.4, 14], [24, 19.4], [20.6, 14]], 2, .8, GOLD + 2, 8));
    return g;
  },
  attack() {
    const cx = 22, cy = 26, o = []; for (let i = 0; i < 40; i++) { const r = i % 5 < 2 ? 19 : 15; const a = (i + .5) / 40 * 2 * Math.PI; o.push([cx + r * Math.cos(a), cy + r * Math.sin(a)]); }
    const g = G(plate(o, 4, 1.4, COG, -4), torus(cx, cy, 7, 1.8, GOLD, 4), disc(cx, cy, 5.6, 1, INK, 4, 32, 0));
    for (const [a, b, c, d] of [[30, 3, 10, 36], [39, 6, 19, 43], [45, 16, 30, 45]]) {   // trzy cięcia pazurów
      const l = Math.hypot(c - a, d - b), n = [-(d - b) / l, (c - a) / l], mx = a + (c - a) * .4, my = b + (d - b) * .4;
      const cut = (w, id, z) => flat([[a, b], [mx + n[0] * w, my + n[1] * w], [c, d], [mx - n[0] * w, my - n[1] * w]], id, z);
      g.add(cut(4.2, INK, 18), cut(2.8, HOT, 24));
    }
    return g;
  },
  miniboss() { return G(plate([[6, 13], [15, 14], [24, 10], [33, 14], [42, 13], [41, 28], [35, 38], [24, 45], [13, 38], [7, 28]], 2, 1.6, BLOOD, -20), horns(24, 20, HP, 3.6, .9, SKIN, 0), skull(24, 24, 9.4, 4)); },
  boss() {
    const g = G(wing(-1, 14, 25, SKIN, -30), wing(1, 34, 25, SKIN + 1, -30), horns(24, 24, [[9, 0], [15.6, 0], [18, 7], [13.6, 12]], 3.2, .8, COG, 0), skull(24, 28, 11, 4));
    g.add(plate([[13, 7], [18.5, 11.4], [24, 4], [29.5, 11.4], [35, 7], [33.4, 20], [14.6, 20]], 3, 1, GOLD, 18), box(14.6, 17.6, 33.4, 20.4, 2, GOLD + 1, 22));
    for (const [x, y] of [[13, 7], [24, 4.6], [35, 7]]) g.add(ball(x, y, 1.6, GOLD + 2, 24)); g.add(px(23, 13, ['##', '##', '##'], HOT, 30));
    return g;
  },
  // ---- stwory (data/victims) ----
  light() { return G(horns(24, 18, [[6, 0], [13, -2], [15, -8], [11, -13]], 3.4, .8, BONE), ears(24, 24, 11, 6, BLOOD + 1, -4), face(24, 28, 11.6, 14.4, BLOOD), eyes(24, 25, ['###.', '.###'], 2, SPARK, 20), px(20, 35, ['########', '.#....#.'], INK, 20)); },
  medium() { return G(wing(-1, 17, 26, BLOOD, -20), wing(1, 31, 26, BLOOD + 1, -20), horns(24, 20, [[5, 0], [9, -5], [8, -11], [5, -15]], 2.8, .8, BONE), face(24, 29, 9.8, 13.4, SKIN), eyes(24, 26, ['###', '.##'], 2, SPARK, 20), px(21, 35, ['######', '#.##.#'], INK, 20)); },
  heavy() {
    const g = G(plate([[4, 45], [5, 34], [12, 28], [36, 28], [43, 34], [44, 45]], 4, 1.8, SKIN, -20));
    for (const s of [-1, 1]) { g.add(ball(24 + s * 14.6, 35.4, 7, COG + 1, -8), horn([[24 + s * 15, 31], [24 + s * 18, 24]], 2, .7, STEEL, -4)); }
    g.add(horns(24, 14, [[7, 0], [14, 1], [18, -3], [17, -9]], 4, .9, BONE), face(24, 24, 11.6, 14, SKIN + 1, 4), plate([[13, 11], [35, 11], [35.4, 20], [26, 21], [24, 26], [22, 21], [12.6, 20]], 2, 1, COG, 10));
    g.add(eyes(24, 21, ['####', '.###'], 3, HOT, 22), px(19, 30, ['##########', '#.##..##.#'], INK, 22), box(8, 42, 40, 45, 3, GOLD, 4));
    return g;
  },
  contrite() {
    const h = torus(24, 9, 11, 1.7, GOLD, -6); h.rotation.x = 1.12;
    const g = G(h, horns(24, 21, [[7, 0], [12, -1], [13, -5]], 2.8, 1.4, BONE), ears(24, 28, 9, 6, HIDE + 1, -4), face(24, 30, 11, 13.6, HIDE));
    g.add(eyes(24, 27, ['#...', '####', '.##.'], 2, INK, 20), px(21, 38, ['.####.', '#....#'], INK, 20), px(16, 31, ['.#.', '.#.', '###', '###', '###', '.#.'], GHOST, 22), px(29, 31, ['.#.', '.#.', '###', '.#.'], GHOST + 1, 22));
    return g;
  },
  hardened() {
    const g = G(); for (const s of [-1, 1]) g.add(plate([[24, 45], [24 + s * 5, 30], [24 + s * 15, 10], [24 + s * 17, 24], [24 + s * 21, 45]], 2, 1.4, SKIN + (s > 0), -20));
    g.add(horns(24, 17, [[5, 0], [8, -5], [7, -10], [10, -14]], 2.6, .8, COG), face(24, 24, 9.4, 12.4, BONE, 0), eyes(24, 20, ['##..', '####', '.###'], 1, INK, 20), eyes(24, 21, ['##'], 2, HOT, 22), px(20, 28, ['########', '.#.##.#.'], INK, 20));
    g.add(px(19, 33, ['....##....', '....##....', '...####...', '..######..', '.########.', '##########', '##########', '##########', '.########.', '..######..'], HOT, 26), px(21, 37, ['#', '#'], SPARK, 28));
    return g;
  },
  // ---- stałe ----
  prep() {
    const g = watch(24, 27, 15.6); g.add(px(18, 20, Array(14).fill('####....####'), INK, 14));
    g.add(torus(24, 7, 3, 1.2, STEEL, -4));
    return g;
  },
  break() {
    const cx = 24, cy = 28, g = watch(cx, cy, 14.6, COG); g.add(box(20.6, 3.4, 27.4, 7, 4, BLOOD, 2));
    g.add(turn(box(22.2, 8, 25.8, 13, 3, STEEL + 1, -4), -.72, cx, cy), turn(box(21, 6.6, 27, 9, 4, BLOOD + 1, -2), -.72, cx, cy));
    const s = [[cx, cy]]; for (let i = 0; i <= 16; i++) { const a = i / 16 * Math.PI / 2; s.push([cx + 10.6 * Math.sin(a), cy - 10.6 * Math.cos(a)]); } g.add(flat(s, HOT, 14));
    g.add(px(23, 18, Array(11).fill('##'), INK, 18), px(23, 27, ['###########', '###########'], INK, 18), disc(24, 28, 2.6, 1, GOLD, 22, 24, .8));
    return g;
  },
  reward() {
    const g = G(); [[34, 42, 0], [34.6, 38, 4], [33.6, 34, 8]].forEach(([x, y, z], i) => { const c = mesh(new THREE.CylinderGeometry(9.4, 9.4, 3.6, 48), GOLD + 3 + i); c.rotation.x = .3; g.add(at(c, x, y - 1, z - 24)); });
    g.add(disc(20, 25, 16.4, 3, GOLD, 0, 64, 1.6), torus(20, 25, 14.6, 1.3, GOLD + 1, 4)); const big = DEMON.flatMap((r) => { const q = [...r].map((c) => c + c).join(''); return [q, q]; });
    g.add(px(13, 17, big, INK, 14), px(37, 8, ['..#..', '..#..', '#####', '..#..', '..#..'], SPARK, 14), px(31, 5, ['#'], SPARK, 14));
    return g;
  },
  unknown() {
    const o = []; for (let i = 0; i < 72; i++) { const a = i / 72 * 2 * Math.PI, r = 18.6 + 1.5 * Math.sin(5 * a + .6) + .9 * Math.sin(9 * a); o.push([24 + r * Math.cos(a), 24 + r * Math.sin(a)]); }
    return G(plate(o, 3, 2, BLOOD, -4), torus(24, 24, 13.6, 1.3, BLOOD + 1, 3), px(18, 14, ['..########..', '.##########.', '####....####', '####....####', '........####', '.......####.', '.....#####..', '....#####...', '....####....', '....####....', '............', '............', '....####....', '....####....', '....####....', '....####....'], SPARK, 14));
  },
};
function watch(cx, cy, R, rim = GOLD) {
  const g = G(disc(cx, cy, R, 1, PAPER, 0, 64, 0), torus(cx, cy, R - .4, 2.6, rim, 0), lathe(cx, [[cy - R - 5, 0], [cy - R - 5, 2.6], [cy - R, 2.6], [cy - R, 0]], STEEL, -6));
  for (let i = 0; i < 4; i++) g.add(turn(box(cx - 1, cy - R + 2.4, cx + 1, cy - R + 5, .1, INK, 8), i * Math.PI / 2, cx, cy));
  return g;
}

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
