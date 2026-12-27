// Bęben destylacji Alembiku – podmalówka: rama z uszczelką i rurkami, pole kryształu, pole z X, wieniec zębaty,
// koła napędu, zapadka. Jednostka = 100 px ekranu, rzut prostokątny, światło z lewej-góry. Farbę kładzie paint.py.
import * as THREE from 'three';
import { envFrom, makeRenderer, accumulate, rng } from '/transitions/common.js';
import { fbm3, clamp, smooth } from '/bonus_drum/kit.js';

const K = 400;  // px obrazu na jednostkę (4 × ekran)
const SIZE = { frame: [3.6, 3.8], plate: [1.96, 1.62], cross: [1.96, 1.62], ring: [0.26, 1.69], gear: [0.64, 0.64],
  pinion: [0.4, 0.4], pawl: [0.72, 0.4], pipes: [5.19, 9.56] };
const TONE = {  // [ciemny, jasny, szorstkość, metaliczność, młotkowanie, częstość]
  iron: [0x2b2a34, 0x74717f, 0.55, 0.6, 0.006, 7], dark: [0x17161c, 0x35333f, 0.75, 0.35, 0.006, 8],
  copper: [0x3d2822, 0xb07c58, 0.42, 0.75, 0.005, 9], slate: [0x201f29, 0x4a4859, 0.92, 0, 0.012, 5],
  rubber: [0x0d0c10, 0x24222a, 0.6, 0, 0.004, 9], blood: [0x5a0a0d, 0xd4201c, 0.3, 0, 0.006, 6],
  ecto: [0x2f6a3a, 0x9ce89a, 0.16, 0, 0, 5], bone: [0x7a5f5f, 0xe3c6c2, 0.6, 0, 0.004, 9],
};
const GLOW = { ecto: [0x2f9a46, 0.55], blood: [0x4a0604, 0.5] };
const mats = {};
const mat = (k) => mats[k] || (mats[k] = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: TONE[k][2],
  metalness: TONE[k][3], emissive: GLOW[k] ? GLOW[k][0] : 0, emissiveIntensity: GLOW[k] ? GLOW[k][1] : 1 }));

/** Kolor plamami i lekkie wgniecenia. */
function clay(geo, kind, x = 0, y = 0, z = 0) {
  const [a, b, , , ham, fr] = TONE[kind], ca = new THREE.Color(a), cb = new THREE.Color(b), t = new THREE.Color();
  const p = geo.attributes.position, n = geo.attributes.normal, c = new Float32Array(p.count * 3);
  for (let i = 0; i < p.count; i++) {
    const X = p.getX(i) + x, Y = p.getY(i) + y, Z = p.getZ(i) + z;
    const f = fbm3(X * fr + 31, Y * fr + 17, Z * fr + 5), g = fbm3(X * 26 + 3, Y * 26 + 9, Z * 26, 3) - 0.5;
    t.lerpColors(ca, cb, clamp((f - 0.27) * 1.9 + g * 0.5)).toArray(c, i * 3);
    p.setXYZ(i, p.getX(i) + n.getX(i) * g * ham, p.getY(i) + n.getY(i) * g * ham, p.getZ(i) + n.getZ(i) * g * ham);
  }
  geo.setAttribute('color', new THREE.BufferAttribute(c, 3));
  const m = new THREE.Mesh(geo, mat(kind));
  m.position.set(x, y, z);
  m.castShadow = m.receiveShadow = true;
  return m;
}
const octagon = (P, w, h, c) => { [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]
  .forEach(([x, y], i) => (i ? P.lineTo(x, y) : P.moveTo(x, y))); P.closePath(); return P; };
/** Płaskownik w obrysie: ośmiokąt minus otwór (tablica [w, h, ścięcie]). */
function band(out, hole, depth, bevel, kind, z = 0) {
  const s = octagon(new THREE.Shape(), ...out);
  if (hole) s.holes.push(octagon(new THREE.Path(), ...hole));
  return clay(new THREE.ExtrudeGeometry(s, { depth, bevelEnabled: true, bevelThickness: bevel, bevelSize: bevel, bevelOffset: -bevel,
    bevelSegments: 3, curveSegments: 24 }), kind, 0, 0, z);
}
const box = (w, h, d, kind, x, y, z, b = 0.012) => {
  const g = new THREE.ExtrudeGeometry(octagon(new THREE.Shape(), w / 2, h / 2, Math.min(w, h) * 0.12),
    { depth: d, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 2 });
  return clay(g, kind, x, y, z);
};
const rivet = (r, x, y, z, kind = 'iron') => {
  const g = new THREE.SphereGeometry(r, 18, 9, 0, Math.PI * 2, 0, Math.PI / 2).rotateX(Math.PI / 2).scale(1, 1, 0.7);
  return clay(g, kind, x, y, z);
};
function bolt(r, x, y, z, a = 0, kind = 'iron') {
  const g = new THREE.Group();
  g.add(clay(new THREE.CylinderGeometry(r * 1.45, r * 1.5, 0.02, 28).rotateX(Math.PI / 2), 'dark', x, y, z + 0.01));
  g.add(clay(new THREE.CylinderGeometry(r * 0.92, r, 0.05, 6).rotateX(Math.PI / 2).rotateZ(a), kind, x, y, z + 0.04));
  return g;
}
const tube = (pts, r, kind, seg = 60, closed = false) => clay(new THREE.TubeGeometry(
  new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), closed), seg, r, 14, closed), kind);
/** Zaciek ektoplazmy: wąska smuga z ciężką kroplą na końcu. */
function drip(x, y, len, r, z, seed) {
  const pts = [], R = rng(seed), wob = R() * 6;
  for (let i = 0; i <= 40; i++) {
    const t = i / 40;
    const w = r * (0.75 * (1 - smooth(0, 0.5, t)) + 0.34) + r * 0.62 * Math.exp(-(((t - 0.9) / 0.1) ** 2));
    pts.push(new THREE.Vector2(i === 40 ? 0.0005 : w * (t > 0.94 ? Math.sqrt(Math.max(0, 1 - ((t - 0.94) / 0.06) ** 2)) : 1), -t * len));
  }
  const g = new THREE.LatheGeometry(pts.reverse(), 18), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) p.setX(i, p.getX(i) + Math.sin(p.getY(i) * 9 + wob) * r * 0.25);
  g.scale(1, 1, 0.7); g.computeVertexNormals();
  return clay(g, 'ecto', x, y, z);
}
function gearShape(ro, ri, n, hub, holes) {
  const s = new THREE.Shape();
  for (let i = 0; i < n; i++) for (const [f, r] of [[-0.29, ri], [-0.17, ro], [0.17, ro], [0.29, ri]]) {
    const a = (i + f) / n * Math.PI * 2;
    s[i || f > -0.29 ? 'lineTo' : 'moveTo'](Math.cos(a) * r, Math.sin(a) * r);
  }
  s.closePath();
  for (let i = 0; i < holes; i++) {
    const a = (i + 0.5) / holes * Math.PI * 2, d = (ri * 0.86 + hub) / 2, h = new THREE.Path();
    h.absarc(Math.cos(a) * d, Math.sin(a) * d, (ri * 0.86 - hub) * 0.4, 0, Math.PI * 2, true);
    s.holes.push(h);
  }
  return s;
}
function cog(ro, ri, n, hub, holes, kind) {
  const g = new THREE.Group();
  g.add(clay(new THREE.ExtrudeGeometry(gearShape(ro, ri, n, hub, holes), { depth: 0.05, bevelEnabled: true, bevelThickness: 0.012,
    bevelSize: 0.01, bevelOffset: -0.01, bevelSegments: 2, curveSegments: 20 }), kind));
  g.add(clay(new THREE.TorusGeometry(ri * 0.9, 0.012, 8, 60), kind, 0, 0, 0.062));
  g.add(clay(new THREE.CylinderGeometry(hub * 0.8, hub, 0.06, 32).rotateX(Math.PI / 2), 'iron', 0, 0, 0.09));
  g.add(bolt(hub * 0.46, 0, 0, 0.12, 0.3, 'copper'));
  return g;
}

const OPEN = [1.27, 1.41, 0.27];
const grow = (d) => [OPEN[0] + d, OPEN[1] + d, OPEN[2] + d * 0.6];

function frame() {
  const g = new THREE.Group(), R = rng(5);
  g.add(band([1.62, 1.77, 0.16], grow(0.02), 0.16, 0.03, 'iron', 0));
  g.add(box(0.24, 1.0, 0.10, 'dark', -1.555, 0.12, 0.05, 0.02), box(0.24, 0.66, 0.10, 'dark', 1.56, 0, 0.05, 0.02));
  g.add(band(grow(0.115), grow(0.055), 0.05, 0.014, 'copper', 0.165));              // miedziana listwa
  g.add(band(grow(0.05), grow(-0.005), 0.10, 0.02, 'rubber', 0.02));                // uszczelka
  const o = [[-1, -1], [1, -1], [1, 1], [-1, 1]], seal = [], [w, h, c] = grow(0.0);
  for (const [x, y] of [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]) seal.push([x, y, 0.13]);
  for (let i = 0; i < 8; i++) { const a = seal[i], b = seal[(i + 1) % 8]; g.add(tube([a, b], 0.024, 'rubber', 40)); }
  for (const [sx, sy] of o) {  // okucia rogów
    const s = new THREE.Shape([[1.60, 1.75], [1.10, 1.75], [1.10, 1.56], [1.20, 1.56], [1.42, 1.30], [1.42, 1.14], [1.60, 1.14]].map(([x, y]) => new THREE.Vector2(x * sx, y * sy)));
    const e = new THREE.ExtrudeGeometry(s, { depth: 0.04, bevelEnabled: true, bevelThickness: 0.014, bevelSize: 0.012, bevelOffset: -0.012, bevelSegments: 2 });
    g.add(clay(e, 'dark', 0, 0, 0.19));
    g.add(bolt(0.058, sx * 1.485, sy * 1.635, 0.25, R() * 2), rivet(0.024, sx * 1.17, sy * 1.655, 0.25), rivet(0.024, sx * 1.51, sy * 1.21, 0.25));
  }
  for (const sy of [-1, 1]) for (const x of [-0.9, -0.66, 0.66, 0.9]) g.add(rivet(0.026, x, sy * 1.655, 0.19));
  for (const y of [-1.0, 1.0]) g.add(rivet(0.022, -1.555, y, 0.19));
  for (const y of [-1.0, -0.42, 0.42, 1.0]) g.add(rivet(0.022, 1.565, y, 0.19));
  for (const [x, y0, y1, lvl] of [[-1.475, -0.98, -0.44, 0.62], [1.475, -0.98, -0.44, 0.45]]) {  // rurki poziomu
    const L = y1 - y0, cy = (y0 + y1) / 2;
    g.add(box(0.15, L + 0.06, 0.004, 'rubber', x, cy, 0.185, 0.003));
    g.add(clay(new THREE.CylinderGeometry(0.043, 0.043, L * lvl, 24), 'ecto', x, y0 + L * lvl / 2, 0.22));
    g.add(clay(new THREE.CylinderGeometry(0.018, 0.018, L, 12), 'iron', x + 0.055, cy, 0.24));
    for (const y of [y0, y1, cy + 0.1]) g.add(clay(new THREE.CylinderGeometry(0.066, 0.066, y > y0 && y < y1 ? 0.025 : 0.07, 28), 'copper', x, y, 0.22));
  }
  for (const [x, y] of [[1.475, 0.62], [1.475, 0.71], [1.475, 0.80], [1.475, 0.89], [-1.475, 0.74], [-1.475, 0.82], [-1.475, 0.90]]) {  // żaluzje odpowietrzenia
    g.add(box(0.13, 0.05, 0.01, 'rubber', x, y, 0.185, 0.004), box(0.13, 0.022, 0.03, 'iron', x, y + 0.024, 0.19, 0.008));
  }
  // kołnierz u góry (tu wchodzi rura z herbu), spust u dołu
  g.add(box(0.62, 0.17, 0.07, 'dark', 0, 1.655, 0.18), box(0.34, 0.21, 0.08, 'copper', 0, 1.665, 0.22));
  for (const x of [-0.24, 0.24]) g.add(bolt(0.034, x, 1.655, 0.26, x));
  g.add(box(0.98, 0.16, 0.05, 'dark', 0, -1.655, 0.18));
  g.add(clay(new THREE.CylinderGeometry(0.046, 0.046, 0.72, 24).rotateZ(Math.PI / 2), 'ecto', 0, -1.655, 0.27));
  for (const x of [-0.38, -0.13, 0.13, 0.38]) g.add(clay(new THREE.CylinderGeometry(0.064, 0.064, Math.abs(x) > 0.3 ? 0.08 : 0.03, 28).rotateZ(Math.PI / 2), 'copper', x, -1.655, 0.27));
  // łoże zapadki po prawej, łoże przekładni po lewej
  g.add(box(0.2, 0.46, 0.03, 'dark', 1.53, 0, 0.18), bolt(0.022, 1.53, 0.17, 0.215, 0.4), bolt(0.022, 1.53, -0.17, 0.215, 1.1));
  g.add(box(0.23, 0.88, 0.03, 'rubber', -1.485, 0.12, 0.18));
  // zacieki: spod uszczelki w okno i po ramie
  for (const [x, y, l, r, z] of [[-0.93, 1.40, 0.34, 0.032, 0.17], [-0.80, 1.40, 0.14, 0.024, 0.17], [-0.33, 1.41, 0.20, 0.026, 0.17], [0.55, 1.41, 0.13, 0.022, 0.17], [0.86, 1.40, 0.44, 0.036, 0.17],
    [0.97, 1.39, 0.18, 0.024, 0.17], [0.16, -1.60, 0.21, 0.026, 0.33], [-0.40, -1.58, 0.17, 0.02, 0.33], [-1.50, 1.60, 0.20, 0.02, 0.27], [1.47, 0.58, 0.14, 0.018, 0.2], [-1.49, -1.02, 0.2, 0.022, 0.25], [1.49, -1.0, 0.3, 0.02, 0.25]])
    g.add(drip(x, y, l, r, z, Math.round(x * 100 + 500)));
  return g;
}

function plate(cross) {
  const g = new THREE.Group(), hw = 0.98, hh = 0.81, seg = new THREE.PlaneGeometry(hw * 2, hh * 2, 260, 210), p = seg.attributes.position;
  for (let i = 0; i < p.count; i++) p.setZ(i, (fbm3(p.getX(i) * 5, p.getY(i) * 5, 2) - 0.5) * 0.05);
  seg.computeVertexNormals();
  g.add(clay(seg, 'slate'));
  g.add(band([0.93, 0.70, 0.10], [0.82, 0.59, 0.10], 0.06, 0.02, 'iron', 0.02));
  g.add(band([0.835, 0.605, 0.11], [0.80, 0.57, 0.11], 0.05, 0.01, 'copper', 0.02));
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) g.add(bolt(0.036, sx * 0.845, sy * 0.615, 0.10, sx + sy));
  for (const x of [-0.5, -0.25, 0, 0.25, 0.5]) for (const sy of [-1, 1]) g.add(rivet(0.017, x, sy * 0.645, 0.10));
  for (const y of [-0.3, 0, 0.3]) for (const sx of [-1, 1]) g.add(rivet(0.017, sx * 0.875, y, 0.10));
  // gniazdo: miska z obręczą i podziałką
  g.add(clay(new THREE.RingGeometry(0.001, 0.53, 60, 24), 'dark', 0, 0, 0.035));
  g.add(clay(new THREE.TorusGeometry(0.535, 0.026, 12, 90), 'copper', 0, 0, 0.05), clay(new THREE.TorusGeometry(0.485, 0.009, 8, 90), 'iron', 0, 0, 0.045));
  for (let i = 0; i < 24; i++) {
    const a = i / 24 * Math.PI * 2, l = i % 6 ? 0.03 : 0.055, m = clay(new THREE.BoxGeometry(l, 0.009, 0.012), 'copper');
    m.position.set(Math.cos(a) * (0.47 - l / 2), Math.sin(a) * (0.47 - l / 2), 0.045); m.rotation.z = a; g.add(m);
  }
  for (let i = 0; i < 4; i++) {  // łapki
    const a = (i + 0.5) / 4 * Math.PI * 2, m = box(0.15, 0.07, 0.03, 'iron', 0, 0, 0.055);
    m.position.set(Math.cos(a) * 0.535, Math.sin(a) * 0.535, 0.055); m.rotation.z = a; g.add(m);
    g.add(rivet(0.018, Math.cos(a) * 0.56, Math.sin(a) * 0.56, 0.095));
  }
  if (cross) for (const s of [-1, 1]) {  // dwa cięcia, w nich krew
    const pts = [], n = 60;
    for (const side of [1, -1]) for (let i = 0; i <= n; i++) {
      const t = (side > 0 ? i : n - i) / n, u = t * 2 - 1, w = 0.088 * (1 - Math.abs(u) ** 3.2) * (1 + 0.25 * (s > 0 ? u : -u)) + 0.006;
      const j = (fbm3(t * 13, side * 3 + s * 7, 1, 3) - 0.5) * 0.04, x = u * 0.40, y = -s * u * 0.40 + 0.03 * (1 - u * u) * s;
      pts.push(new THREE.Vector2(x + side * (w + j) * 0.7, y + side * s * (w + j) * 0.7));
    }
    const mk = (kind, d, z, k) => { const e = new THREE.ExtrudeGeometry(new THREE.Shape(pts), { depth: d, bevelEnabled: true, bevelThickness: 0.03, bevelSize: k, bevelOffset: -k * 0.6, bevelSegments: 4 }); return clay(e, kind, 0, 0, z); };
    g.add(mk('blood', 0.02, 0.05 + s * 0.008, 0.028));
  }
  if (cross) for (const [x, y, l, r] of [[-0.30, -0.30, 0.2, 0.02], [0.27, -0.28, 0.27, 0.024], [0.02, -0.05, 0.24, 0.018]]) {
    const d = drip(x, y, l, r, 0.07, 3); d.geometry = d.geometry.clone(); g.add(clay(d.geometry, 'blood', x, y, 0.08));
  }
  for (const sy of [-1, 1]) {  // wałek na złączu pól (połowa z każdej strony)
    g.add(clay(new THREE.CylinderGeometry(0.075, 0.075, hw * 2, 28, 60).rotateZ(Math.PI / 2), 'dark', 0, sy * hh, 0.06));
    for (const x of [-0.86, -0.43, 0, 0.43, 0.86]) g.add(clay(new THREE.CylinderGeometry(0.092, 0.092, 0.09, 28).rotateZ(Math.PI / 2), 'copper', x, sy * hh, 0.06),
      clay(new THREE.CylinderGeometry(0.1, 0.1, 0.022, 28).rotateZ(Math.PI / 2), 'iron', x, sy * hh, 0.06));
  }
  return g;
}

function ring() {
  const g = new THREE.Group(), h = 1.69;
  g.add(box(0.25, h + 0.4, 0.04, 'dark', 0, 0, 0));
  for (const s of [-1, 1]) g.add(box(0.035, h + 0.4, 0.08, 'copper', s * 0.108, 0, 0));
  for (let i = -1; i <= 3; i++) {
    const y = (i - 1) * h / 3;
    g.add(box(0.17, 0.27, 0.13, 'iron', 0, y, 0.03, 0.03), rivet(0.025, 0, y, 0.18));
  }
  return g;
}

function pawl() {  // sworzeń w (0, 0) klatki przesuniętej o +0.2
  const g = new THREE.Group(), s = new THREE.Shape(), x0 = 0.18;
  s.moveTo(x0 + 0.02, 0.10); s.lineTo(x0 - 0.16, 0.055); s.lineTo(-0.27, 0.035); s.lineTo(-0.33, -0.005); s.lineTo(-0.25, -0.05); s.lineTo(x0 - 0.14, -0.06); s.lineTo(x0 + 0.02, -0.10);
  s.absarc(x0, 0, 0.105, -Math.PI / 2, Math.PI / 2, false);
  g.add(clay(new THREE.ExtrudeGeometry(s, { depth: 0.05, bevelEnabled: true, bevelThickness: 0.016, bevelSize: 0.012, bevelOffset: -0.012, bevelSegments: 3 }), 'iron'));
  g.add(clay(new THREE.TorusGeometry(0.075, 0.016, 10, 40), 'copper', x0, 0, 0.07), bolt(0.042, x0, 0, 0.065, 0.5, 'copper'));
  g.add(rivet(0.018, -0.1, -0.005, 0.066));
  return g;
}

/** Kształtki rur wokół bębna (panel 519×956 px, y w dół): bez szkła i płynu – te rysuje shaders/alembic_pipes.gdshader.
 *  Osie te same co tam: nitki x = 74 i 445, odgałęzienia y = 440 (bęben) i 771 (tabliczki), dół y = 925, zasilanie x = 259. */
function pipes() {
  const g = new THREE.Group(), PX = (x) => (x - 259.5) / 100, PY = (y) => (478 - y) / 100;
  const turn = (x, y, side, prof, kind) => {  // bryła obrotowa na osi rury: profil [wzdłuż, promień] w px
    const geo = new THREE.LatheGeometry(prof.map(([l, r]) => new THREE.Vector2(r / 100, l / 100)), 48);
    if (side) geo.rotateZ(Math.PI / 2);
    return clay(geo, kind, PX(x), PY(y), 0);
  };
  const flat = (a, b, r, e = 2) => [[a, r - 5], [a, r - e], [a + e, r], [b - e, r], [b, r - e], [b, r - 5]];
  const collar = (x, y, side, ears = true) => {  // skręcany kołnierz: dwa talerze, między nimi miedziana opaska
    for (const s of [-1, 1]) g.add(turn(x, y, side, s < 0 ? flat(-10, -3, 18) : flat(3, 10, 18), 'iron'));
    g.add(turn(x, y, side, flat(-4, 4, 15.5, 1.5), 'copper'));
    if (ears) for (const s of [-1, 1]) g.add(rivet(0.022, PX(x + (side ? s * 6.5 : 0)), PY(y + (side ? 0 : s * 6.5)), 0.17));
  };
  collar(259, 197, false, false);
  for (const [x, s] of [[74, 1], [445, -1]]) {
    g.add(turn(x, 226, false, flat(-13, 5, 21, 3), 'iron'), turn(x, 226, false, flat(4, 12, 17), 'copper'));  // gniazdo w głowicy
    for (const y of [314, 566, 680, 872]) collar(x, y, false);
    for (const [y, len] of [[440, 27], [771, 32]]) {  // trójnik; przy bębnie kołnierz przykręcony do ramy
      g.add(turn(x, y, false, flat(-25, 25, 16.5, 1), 'iron'));
      for (const e of [-1, 1]) g.add(turn(x, y, false, e < 0 ? flat(-26, -16, 19) : flat(16, 26, 19), 'iron'),
        turn(x, y, false, e < 0 ? flat(-29, -26, 16, 1) : flat(26, 29, 16, 1), 'copper'));
      g.add(turn(x + s * len / 2, y, true, flat(-len / 2, len / 2, 13.5, 1), 'iron'));
      g.add(turn(x + s * (len - 4), y, true, flat(-3, 5, 19), 'iron'), turn(x + s * (len - 9), y, true, flat(-2, 2, 16, 1), 'copper'));
      g.add(bolt(0.05, PX(x), PY(y), 0.15, 0.3, 'copper'));
    }
    collar(x + s * 53, 925, true);
  }
  g.add(turn(259.5, 925, true, flat(-29, 29, 16.5, 1), 'iron'));  // spotkanie obu nitek
  for (const e of [-1, 1]) g.add(turn(259.5, 925, true, e < 0 ? flat(-30, -19, 19) : flat(19, 30, 19), 'iron'),
    turn(259.5, 925, true, e < 0 ? flat(-33, -30, 16, 1) : flat(30, 33, 16, 1), 'copper'));
  g.add(bolt(0.05, 0, PY(925), 0.15, 0.6, 'copper'));
  return g;
}

export async function make(kind) {
  const [sw, sh] = SIZE[kind], w = Math.round(sw * K), h = Math.round(sh * K), r = makeRenderer(w, h);
  r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  const scene = new THREE.Scene();
  scene.environment = envFrom(r, 0x0a090d, [[0xf3e6e8, 5, [-4, 7, 6], 7, 3], [0x9d97c4, 2.2, [8, 2, 5], 2, 7], [0x58c070, 1.6, [0, -8, 5], 8, 2]]);
  scene.environmentIntensity = 0.8;
  const spin = kind === 'gear' || kind === 'pinion';  // koła się kręcą: światło prawie na wprost
  scene.add({ frame, pipes, plate: () => plate(false), cross: () => plate(true), ring, pawl, gear: () => cog(0.27, 0.215, 14, 0.085, 5, 'copper'),
    pinion: () => cog(0.155, 0.112, 8, 0.05, 0, 'iron') }[kind]());
  const cam = new THREE.OrthographicCamera(-sw / 2, sw / 2, sh / 2, -sh / 2, 0.1, 12); cam.position.z = 6;
  const mk = (c, i) => { const l = new THREE.DirectionalLight(c, i); l.castShadow = true; l.shadow.mapSize.set(2048, 2048);
    const q = kind === 'pipes' ? 5.2 : 2.6;
    Object.assign(l.shadow.camera, { left: -q, right: q, top: q, bottom: -q, near: 0.5, far: 16 }); l.shadow.bias = -0.002; l.shadow.normalBias = 0.006; scene.add(l, l.target); return l; };
  const key = mk(0xfff0ea, 2.9), dome = mk(0xb4aedc, 1.3), R = rng(9);
  return { frames: 1, render: (f, s) => {
    const buf = accumulate(r, s || 40, () => {
      key.position.set(spin ? R() * 2 - 1 : -3.2 + R(), spin ? R() * 2 - 1 : 4.6 + R(), 4.4);
      const a = R() * Math.PI * 2, q = Math.sqrt(R()); dome.position.set(Math.cos(a) * q * 6, Math.sin(a) * q * 6, 6 * Math.sqrt(1 - q * q) + 0.5);
      cam.setViewOffset(w, h, R() - 0.5, R() - 0.5, w, h);
      r.render(scene, cam);
    });
    const c = document.createElement('canvas'); c.width = w; c.height = h;
    const x = c.getContext('2d'), im = x.createImageData(w, h);
    for (let y = 0; y < h; y++) for (let i = 0; i < w; i++) {
      const o = ((h - 1 - y) * w + i) * 4, d = (y * w + i) * 4, al = buf.sum[o + 3];
      for (let k = 0; k < 3; k++) im.data[d + k] = al > 0 ? Math.min(255, buf.sum[o + k] * 255 / al) : 0;
      im.data[d + 3] = al;
    }
    x.putImageData(im, 0, 0);
    return { [kind]: c.toDataURL('image/png') };
  } };
}
