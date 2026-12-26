// Szyb windy: warstwy przejścia między piętrami. Jednostka = komórka pikselowa (4 px ekranu). Okres pionowy = 270 komórek (1080 px).
import * as T from 'three';
const SS = 4, P = 270;                                   // próbek na komórkę, okres kafla
let s = 1; const seed = (n) => { s = n; };
const R = () => { s = (s * 1664525 + 1013904223) >>> 0; return s / 4294967296; };
const rr = (a, b) => a + (b - a) * R();
const C = { stone: 0x5d5b72, stone2: 0x4f4d63, iron: 0x3d3c4a, iron2: 0x5a596c, rust: 0x5a2a30, red: 0xa01c28, bone: 0xe0c0bc, dark: 0x17161a,
  cable: 0x2b2a33, paper: 0xc9a9a6, copper: 0x7a4247, wood: 0x4a3036, steel: 0x8a889c };
const mats = {};
const mat = (c, o = {}) => mats[c + JSON.stringify(o)] ??= new T.MeshStandardMaterial({ color: c, roughness: .8, metalness: 0, ...o });
const glow = (c, i = 1) => mat(0x000000, { emissive: c, emissiveIntensity: i });
const add = (g, geo, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) => { const q = new T.Mesh(geo, m); q.position.set(x, y, z); q.rotation.set(rx, ry, rz); q.castShadow = q.receiveShadow = true; g.add(q); return q; };
const box = (g, m, w, h, d, x, y, z, rz = 0, ry = 0) => add(g, new T.BoxGeometry(w, h, d), m, x, y, z, 0, ry, rz);
const cyl = (g, m, r, h, x, y, z, rx = 0, rz = 0, r2 = r, n = 20) => add(g, new T.CylinderGeometry(r, r2, h, n), m, x, y, z, rx, 0, rz);
const tor = (g, m, r, t, x, y, z, arc = Math.PI * 2, rz = 0) => add(g, new T.TorusGeometry(r, t, 8, 28, arc), m, x, y, z, 0, 0, rz);

// ciosany kamień: wielokąt z odłupanymi rogami, fazka
function block(g, w, h, x, y, z, d = 5, tint = C.stone) {
  const c = () => rr(.8, 2.6), k = [c(), c(), c(), c()], a = w / 2 - .7, b = h / 2 - .7, j = () => rr(-.45, .45), sh = new T.Shape();
  [[-a + k[0], b + j()], [rr(-.2, .2) * a, b + j()], [a - k[1], b + j()], [a + j(), b - k[1]], [a + j(), -b + k[2]], [a - k[2], -b + j()], [-a + k[3], -b + j()], [-a + j(), -b + k[3]], [-a + j(), b - k[0]]]
    .forEach((p, i) => (i ? sh.lineTo(...p) : sh.moveTo(...p)));
  const geo = new T.ExtrudeGeometry(sh, { depth: d, bevelEnabled: true, bevelSize: .8, bevelThickness: 1.1, bevelSegments: 1 });
  const col = new T.Color(tint).multiplyScalar(rr(.72, 1.14)); if (R() < .12) col.multiplyScalar(.7);
  const m = add(g, geo, new T.MeshStandardMaterial({ color: col, roughness: .9, flatShading: true }), x, y, z - d + rr(-.6, 1.3), rr(-.03, .03), rr(-.03, .03), 0);
  return m;
}
function courses(g, width, n, skip) {                    // warstwy muru na szerokości, wysokości sumują się do P
  let hs = Array.from({ length: n }, () => rr(.8, 1.25)); const sum = hs.reduce((a, b) => a + b); hs = hs.map((h) => h / sum * P);
  let y = -P / 2;
  for (const h of hs) { let x = -width / 2 - rr(0, 20);
    while (x < width / 2) { const w = rr(20, 40); if (x + w > -width / 2) block(g, w, h, x + w / 2, y + h / 2, 0); x += w; } y += h; }
}
const rivets = (g, m, xs, ys, z, r = 1.1) => xs.forEach((x) => ys.forEach((y) => add(g, new T.SphereGeometry(r, 8, 6), m, x, y, z)));

function wall() {                                        // jeden okres; świat powiela go w pionie
  const g = new T.Group(); seed(11);
  const B = 112, iron = mat(C.iron, { roughness: .55 }), iron2 = mat(C.iron2, { roughness: .5 }), rust = mat(C.rust);
  box(g, mat(0x141318), 230, P, 2, 0, 0, -5);
  courses(g, 2 * B, 15);
  const side = (sg) => { const w = new T.Group(), L = 190; seed(sg > 0 ? 41 : 77); courses(w, L, 15); box(w, mat(0x141318), L, P, 2, 0, 0, -5);
    const a = Math.PI / 4; w.rotation.y = -sg * a; w.position.set(sg * (B + L / 2 * Math.cos(a)), 0, L / 2 * Math.sin(a)); g.add(w); return w; };
  const wl = side(-1), wr = side(1);
  // żebro narożne i szyna prowadząca kabinę
  for (const sg of [-1, 1]) {
    box(g, iron, 10, P, 6, sg * 111, 0, 4); box(g, iron2, 3, P, 5, sg * 111, 0, 8);
    for (const y of [-90, 0, 90]) { box(g, iron, 20, 10, 5, sg * 108, y, 7); rivets(g, iron2, [sg * 108 - 7, sg * 108 + 7], [y - 2.5, y + 2.5], 10, 1.3); }
  }
  // prowadnice przeciwwagi
  for (const x of [45, 99]) { box(g, iron, 6, P, 3, x, 0, 3); box(g, iron2, 1.8, P, 5, x, 0, 5);
    for (const y of [-112, -22, 68]) { box(g, iron, 11, 7, 4, x, y, 4); rivets(g, iron2, [x - 3.6, x + 3.6], [y], 6.6, 1.1); } }
  // opaska spinająca mur (raz na okres)
  box(g, iron, 212, 9, 3, 0, 118, 3); rivets(g, iron2, Array.from({ length: 15 }, (_, i) => -98 + i * 14), [118], 5, 1.3);
  // lewa ściana: dwie rury z kołnierzami, zawór, krata z zieloną mgłą
  const on = (w, x, z) => { const q = new T.Group(); q.position.set(x, 0, z); w.add(q); return q; };
  const pl = on(wl, 20, 6);
  for (const [x, r, m] of [[0, 4.4, mat(C.copper, { roughness: .5 })], [13, 3, iron2]]) { cyl(pl, m, r, P, x, 0, 0);
    for (const y of [-96, -20, 74]) { cyl(pl, iron, r + 2.2, 3.4, x, y + x, 0); cyl(pl, iron, r + 2.2, 3.4, x, y + x + 5, 0); } }
  tor(pl, mat(C.red), 8, 1.4, 0, 30, 9); box(pl, mat(C.red), 15, 1.6, 1.6, 0, 30, 9); box(pl, mat(C.red), 1.6, 15, 1.6, 0, 30, 9); cyl(pl, iron2, 2.4, 8, 0, 30, 6, Math.PI / 2);
  const gr = on(wl, -34, 0); box(gr, mat(0x0c0d0d), 36, 30, 3, 0, -52, 1); box(gr, glow(0x4f9a5c, .55), 31, 25, 1, 0, -52, 2.4);
  for (let i = -2; i <= 2; i++) box(gr, iron, 2.6, 28, 3, i * 6.6, -52, 5); for (const q of [[0, -36, 40, 4], [0, -68, 40, 4], [-19, -52, 4, 34], [19, -52, 4, 34]]) box(gr, iron, q[2], q[3], 5, q[0], q[1], 4);
  // prawa ściana: wiązka kabli i czerwona lampa w koszu
  const pr = on(wr, -26, 4); seed(5);
  [0, 5, 9.5, 13].forEach((x, i) => { const pts = Array.from({ length: 19 }, (_, k) => new T.Vector3(x + Math.sin(k / 18 * Math.PI * 2 * (1 + i % 2) + i) * 1.6, -P / 2 + k * 15, 0));
    add(pr, new T.TubeGeometry(new T.CatmullRomCurve3(pts), 90, i == 2 ? 2.4 : 1.7, 8), mat(i == 1 ? C.rust : C.cable), 0, 0, 0); });
  for (const y of [-100, -10, 80]) box(pr, iron2, 22, 5, 4, 6, y, 2);
  const la = on(wr, 24, 0); box(la, iron, 18, 26, 4, 0, 46, 3); cyl(la, glow(0xe8283a, 1.5), 4.6, 13, 0, 46, 9, 0, 0, 4.6);
  for (const x of [-5.6, 0, 5.6]) box(la, iron2, 1.3, 19, 1.3, x, 46, 14 - Math.abs(x) * .4); for (const y of [36, 46, 56]) box(la, iron2, 13, 1.4, 5, 0, y, 13);
  // papiery przybite do muru: pismo urzędowe firmy
  seed(9); const pap = mat(C.paper); for (const [x, y, w, h, a] of [[-27, -101, 13, 17, .07], [-12, -106, 11, 14, -.1], [30, 98, 12, 16, -.05]]) { box(g, pap, w, h, .5, x, y, 3.4, a);
    for (let i = 0; i < 3; i++) box(g, mat(C.wood), w * (i == 2 ? .4 : .7), 1.1, .4, x, y + h * .22 - i * 3.3, 3.9, a); add(g, new T.SphereGeometry(1.5, 8, 6), mat(C.red), x + w * .28, y - h * .34, 4); }
  return g;
}
function tileWorld(make) { const w = new T.Group(); for (const k of [-1, 0, 1]) { const g = make(); g.position.y = k * P; w.add(g); } return w; }

function rope(g, x, z, r, pitch, m, m2, turns = P / pitch) {
  cyl(g, mat(C.dark), r * .8, P * 1.02, x, 0, z);
  for (let q = 0; q < 3; q++) { const n = Math.round(turns * 14), pts = [];
    for (let i = -14; i <= n + 14; i++) { const t = i / 14 * Math.PI * 2 + q * Math.PI * 2 / 3; pts.push(new T.Vector3(x + Math.cos(t) * r * .55, -P / 2 + i / 14 * pitch, z + Math.sin(t) * r * .55)); }
    add(g, new T.TubeGeometry(new T.CatmullRomCurve3(pts), pts.length * 2, r * .56, 7), q ? m : m2); }
}
function ropes() { const g = new T.Group(), a = mat(C.steel, { roughness: .5 }), b = mat(0x5e5c70), i = mat(C.iron2, { roughness: .5 });
  [[-13, 3], [-4.5, 3], [4.5, 3], [13, 3]].forEach(([x, r], k) => rope(g, x, 0, r, 18, a, b));
  box(g, mat(C.iron), 38, 9, 9, 0, 40, 0); box(g, i, 38, 2, 10, 0, 43, 0); rivets(g, mat(C.steel), [-15, -5, 5, 15], [39], 5, 1.4); return g; }
function ropesCw() { const g = new T.Group(); rope(g, -6, 0, 2.4, 15, mat(C.steel), mat(0x5e5c70)); rope(g, 6, 0, 2.4, 15, mat(C.steel), mat(0x5e5c70)); return g; }

function counterweight() {                               // 50 × 105 komórek; liny wychodzą górą w x = ±6
  const g = new T.Group(), i = mat(C.iron, { roughness: .5 }), i2 = mat(C.iron2, { roughness: .45 }), st = mat(C.steel, { roughness: .4 }); seed(3);
  for (const x of [-6, 6]) { cyl(g, st, 1.7, 12, x, 48, 0); cyl(g, i2, 3.4, 5, x, 42, 0); }
  box(g, i2, 44, 7, 12, 0, 37, 0); box(g, i2, 44, 7, 12, 0, -45, 0);
  for (const x of [-20, 20]) { box(g, i, 5, 84, 11, x, -4, 0); for (const y of [33, -42]) { box(g, st, 5, 9, 8, x * 1.14, y, 0); } }
  for (let k = 0; k < 8; k++) { const y = -36.5 + k * 8.4, col = new T.Color(C.stone2).multiplyScalar(rr(.62, .95)); box(g, new T.MeshStandardMaterial({ color: col, roughness: .7, flatShading: true }), 34 - rr(0, 1.4), 7.3, 11 + rr(0, 1.5), rr(-.5, .5), y, 0); }
  // okrągła pieczęć firmy: rogaty łeb w obręczy, czerwony lak
  cyl(g, i, 11.5, 3, 0, 0, 7.5, Math.PI / 2, 0, 11.5, 28); tor(g, st, 10.4, 1.3, 0, 0, 9.2); cyl(g, mat(C.red), 8.4, 2, 0, 0, 8.8, Math.PI / 2, 0, 8.4, 28);
  const h = new T.Shape(); [[-3.6, -5.2], [3.6, -5.2], [4.8, 0], [4, 2.2], [6, 6.4], [2.2, 4], [-2.2, 4], [-6, 6.4], [-4, 2.2], [-4.8, 0]].forEach((p, k) => (k ? h.lineTo(...p) : h.moveTo(...p)));
  add(g, new T.ExtrudeGeometry(h, { depth: 1, bevelEnabled: false }), mat(C.bone), 0, 0, 10); for (const x of [-2.2, 2.2]) box(g, mat(C.dark), 2, 2, 1, x, -.6, 11);
  rivets(g, st, [-19.5, -10, 10, 19.5], [37, -45], 6.4, 1.3); rivets(g, st, [-20, 20], [20, 4, -12, -28], 5.8, 1.2);
  return g;
}
function beam() {                                        // dźwigar bliżej widza (pełna szerokość, kafluje się też w poziomie co 480)
  const g = new T.Group(), i = mat(C.iron2, { roughness: .5 }), d = mat(C.iron); box(g, d, 500, 16, 6, 0, 0, 0); box(g, i, 500, 5, 14, 0, 12, 0); box(g, i, 500, 5, 14, 0, -12, 0);
  for (let k = -9; k < 10; k++) { const x = k * 30 + 15; box(g, i, 5, 19, 10, x - 15, 0, 0); box(g, i, 26, 2.6, 8, x, 0, 0, k % 2 ? .55 : -.55); rivets(g, mat(C.steel), [x - 15], [-6, 6], 5.5, 1.2); }
  return g;
}

// ---- mijane okna pięter: łuk z kratą, za nim oświetlone wnętrze ----
const OW = 34, OS = 30, OY = -52;                        // pół-szerokość otworu, wezgłowie łuku, próg
function archShape(w, y0, ys) { const q = new T.Shape(); q.moveTo(-w, y0); q.lineTo(w, y0); q.lineTo(w, ys); q.absarc(0, ys, w, 0, Math.PI, false); q.lineTo(-w, y0); return q; }
function win(kind) {
  const g = new T.Group(), i = mat(C.iron, { roughness: .5 }), i2 = mat(C.iron2, { roughness: .45 }); seed(21 + kind.charCodeAt(0));
  // obramienie: słupki i klińce
  for (const sg of [-1, 1]) { let y = OY; for (const h of [17, 14, 18, 15, 18]) { block(g, 11, h, sg * (OW + 5.5), y + h / 2, 3, 12, C.iron2); y += h; } }
  for (let k = 0; k < 9; k++) { const a = (k + .5) / 9 * Math.PI, q = block(g, 12, k == 4 ? 16 : 11.5, 0, 0, k == 4 ? 5 : 3, 12, C.iron2); const r = OW + (k == 4 ? 8 : 6); q.position.x = Math.cos(a) * r; q.position.y = OS + Math.sin(a) * r; q.rotation.set(0, 0, a - Math.PI / 2); }
  block(g, 98, 9, 0, OY - 4, 7, 14, C.iron2); box(g, i2, 74, 2.5, 6, 0, OY + 1.5, 5);
  // pusta tabliczka na numer piętra
  box(g, i, 46, 15, 4, 0, OS + OW + 24, 5); box(g, i2, 46, 1.8, 5, 0, OS + OW + 31, 6); box(g, mat(0x201f24), 41, 10, 3, 0, OS + OW + 23.5, 7); rivets(g, mat(C.steel), [-21.5, 21.5], [OS + OW + 24], 8, 1.2);
  // wnętrze: ościeże, pokój
  const D = 90, W2 = 42, H2 = 118, room = mat({ a: 0x4a5c52, b: 0x5e4048, c: 0x6a5a62 }[kind], { side: T.DoubleSide });
  const hole = new T.Shape([[-50, -60], [50, -60], [50, 70], [-50, 70]].map((q) => new T.Vector2(...q))); hole.holes.push(new T.Path(archShape(OW, OY, OS).getPoints(24)));
  add(g, new T.ExtrudeGeometry(hole, { depth: 9, bevelEnabled: false }), mat(C.stone2), 0, 0, -11).name = 'mask';
  box(g, room, 2 * W2, H2 + 50, 2, 0, 0, -D); for (const sg of [-1, 1]) box(g, room, 2, 150, D, sg * W2, 0, -D / 2 - 8); box(g, room, 2 * W2, 2, D, 0, OY - 1, -D / 2 - 8);
  for (let k = 0; k < 7; k++) box(g, mat(0x25242c), 2 * W2, 1, 1, 0, OY + 14 + k * 15, -D + 1.3);
  const lamp = (c, p, x, y, z) => { const l = new T.PointLight(c, p, 0, 1.4); l.position.set(x, y, z); l.castShadow = true; l.shadow.mapSize.set(512, 512); l.shadow.bias = -.004; g.add(l); };
  if (kind === 'a') {                                    // skład ektoplazmy: regał ze słojami, pracownik w kapturze z latarnią
    const gl = glow(0x7fd488, .95), wd = mat(C.wood);
    for (const x of [-27, 25]) for (let k = 0; k < 4; k++) { box(g, wd, 30, 2.5, 14, x, OY + 12 + k * 20, -64); for (const dx of [-9, 0, 9]) if (R() < .82) { const h = rr(8, 12); cyl(g, gl, 3.3, h, x + dx, OY + 13 + k * 20 + h / 2, -62); cyl(g, i, 3, 2, x + dx, OY + 14 + k * 20 + h, -62); } }
    const m = mat(0x1d1c22); cyl(g, m, 5, 42, 2, OY + 21, -30, 0, 0, 13, 10); add(g, new T.SphereGeometry(7.6, 12, 10), m, 2, OY + 46, -30); add(g, new T.ConeGeometry(6, 11, 10), m, 1, OY + 53, -31); box(g, m, 4, 18, 4, 12, OY + 32, -28, .9);
    cyl(g, glow(0xd6ffd0, 1.3), 3.8, 8, 20, OY + 22, -26); tor(g, i2, 3.8, .9, 20, OY + 28, -26); lamp(0x7fe08a, 1500, 20, OY + 24, -18); lamp(0x6fd07c, 1900, 0, 40, -45);
  } else if (kind === 'b') {                             // kotłownia: piec z okrągłymi drzwiami, rury, szufla
    const f = mat(0x3a2f38); cyl(g, f, 27, 34, 0, OY + 34, -60, Math.PI / 2, 0, 27, 32); tor(g, i2, 26, 2.4, 0, OY + 34, -42); cyl(g, glow(0xff3a34, 1.25), 15.5, 3, 0, OY + 32, -43, Math.PI / 2, 0, 15.5, 28); cyl(g, glow(0xffb89a, 1.1), 7.5, 3.4, 0, OY + 27, -42.6, Math.PI / 2, 0, 7.5, 24);
    tor(g, i, 16.5, 2.6, 0, OY + 32, -41); for (const x of [-8, 0, 8]) box(g, i, 2.4, 31, 2.4, x, OY + 32, -39); box(g, f, 50, 9, 34, 0, OY + 5, -60);
    cyl(g, f, 8, 60, 0, OY + 88, -62); for (const x of [-34, 34]) { cyl(g, mat(C.copper), 4.4, 130, x, 0, -56); cyl(g, i2, 6.4, 4, x, 10, -56); }
    tor(g, mat(C.red), 6, 1.4, 34, OY + 44, -48); add(g, new T.ConeGeometry(12, 9, 8), mat(C.dark), -23, OY + 4, -26); add(g, new T.ConeGeometry(8, 6, 8), mat(C.dark), 25, OY + 3, -24);
    lamp(0xff3838, 3000, 0, OY + 34, -24); lamp(0xff5a48, 700, 0, 44, -20);
  } else {                                               // biuro: kartoteka, biurko ze stertą zleceń, lampa z kloszem, zegar
    const cb = mat(0x54414a); for (let c = 0; c < 2; c++) for (let k = 0; k < 6; k++) { box(g, cb, 15, 9.4, 12, -31 + c * 16, OY + 7 + k * 10.4, -72); box(g, mat(C.paper), 6, 3, 1, -31 + c * 16, OY + 8 + k * 10.4, -65.6); }
    box(g, mat(C.wood), 52, 4, 20, 10, OY + 23, -34); for (const x of [-12, 32]) box(g, mat(C.wood), 5, 22, 16, x, OY + 11, -34);
    for (const [x, n] of [[-7, 5], [28, 9], [17, 3]]) for (let k = 0; k < n; k++) box(g, mat(C.bone), 11, 1.7, 9, x + rr(-1, 1), OY + 26 + k * 2, -32, rr(-.04, .04));
    const m = mat(0x1d1c22); cyl(g, m, 5, 26, 8, OY + 34, -50, 0, 0, 11, 10); add(g, new T.SphereGeometry(6.6, 12, 10), m, 8, OY + 50, -50); box(g, m, 15, 1.8, 13, 8, OY + 54, -50); cyl(g, m, 4.6, 8, 8, OY + 58, -50);
    cyl(g, i, .7, 40, 8, 56, -34); cyl(g, mat(C.red), 3, 8, 8, 38, -34, 0, 0, 13, 16); cyl(g, glow(0xfff0dc, 1.4), 5.2, 3, 8, 33.5, -34);
    cyl(g, mat(C.bone), 8, 2, 31, 22, -86, Math.PI / 2, 0, 8, 20); tor(g, i, 8, 1.4, 31, 22, -85); box(g, mat(C.dark), 1.3, 6, 1, 31, 25, -84.4); box(g, mat(C.dark), 5, 1.3, 1, 33, 22, -84.4);
    lamp(0xffd8b8, 2300, 8, 27, -30); lamp(0xffc8b0, 700, -8, 30, -40);
  }
  // krata harmonijkowa: dwa skrzydła, lewe rozsunięte szerzej
  const kr = new T.Group(), dk = mat(0x24232a, { roughness: .4 }), clipTop = (x) => OS + Math.sqrt(Math.max(0, OW * OW - x * x));
  for (const x of [-34, -12, 12, 34]) { const t = clipTop(Math.min(33.5, Math.abs(x))), h = t - OY; box(kr, dk, 1.9, h, 2, x, OY + h / 2, -4); }
  for (const sg of [-1, 1]) for (let y = OY; y < 30; y += 20) for (const a of [1, -1]) box(kr, dk, Math.hypot(22, 20), 1, 1, sg * 23, y + 10, -4 + a * .4, a * Math.atan2(20, 22));
  box(kr, dk, 68, 2.4, 2.6, 0, OY + 40, -3.6); g.add(kr); return g;
}

const L = { wall: [480, 270], ropes: [40, 270], ropes_cw: [24, 270], counterweight: [50, 105], beam: [480, 40], window_a: [160, 200], window_b: [160, 200], window_c: [160, 200] };
const ren = new T.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true }); ren.shadowMap.enabled = true; ren.shadowMap.type = T.PCFShadowMap; ren.setClearColor(0, 0);
const dmat = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying float z;varying vec3 n;void main(){vec4 w=modelMatrix*vec4(position,1.);z=w.z;n=normalize(mat3(modelMatrix)*normal);gl_Position=projectionMatrix*viewMatrix*w;}',
  fragmentShader: 'varying float z;varying vec3 n;void main(){float d=clamp((z+100.)/256.,0.,1.)*255.;gl_FragColor=vec4(floor(d)/255.,fract(d),n.x*.5+.5,1.);}' });
function render(k) {
  const [w, h] = L[k], sc = new T.Scene(), isWin = k.startsWith('window');
  sc.add(k === 'wall' ? tileWorld(wall) : k === 'ropes' ? tileWorld(ropes) : k === 'ropes_cw' ? tileWorld(ropesCw) : k === 'counterweight' ? counterweight() : k === 'beam' ? beam() : win(k.slice(-1)));
  const sun = new T.DirectionalLight(0xdfe0ff, 2.3); sun.position.set(-120, 210, 230); sun.castShadow = true; Object.assign(sun.shadow.camera, { left: -330, right: 330, top: 420, bottom: -420, near: 1, far: 900 }); sun.shadow.mapSize.set(4096, 4096); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  sc.add(sun, new T.HemisphereLight(0x8a8ab0, 0x3a2a38, isWin ? .7 : 1.15));
  if (k === 'wall') for (const j of [-1, 0, 1]) { const a = new T.PointLight(0xff2c3c, 2600, 0, 1.55), b = new T.PointLight(0x74d884, 1700, 0, 1.55); a.position.set(182, 46 + j * P, 118); b.position.set(-190, -52 + j * P, 128); sc.add(a, b); }
  let cam; if (isWin) { const d = 330, oy = 18; cam = new T.PerspectiveCamera(2 * Math.atan(h / 2 / d) * 180 / Math.PI, w / h, 10, 800); cam.position.set(0, oy, d); } else { cam = new T.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 900); cam.position.z = 400; }
  ren.setSize(w * SS, h * SS, false); ren.toneMapping = T.NoToneMapping; const r = {};
  ren.render(sc, cam); r.c = ren.domElement.toDataURL('image/png');
  sc.overrideMaterial = dmat; ren.outputColorSpace = T.LinearSRGBColorSpace; ren.render(sc, cam); r.d = ren.domElement.toDataURL('image/png'); ren.outputColorSpace = T.SRGBColorSpace;
  return r;
}
window.api = { layers: Object.keys(L), render }; window.ready = true;
