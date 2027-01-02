// Tablica kursu windy. Jednostka = 1 px w grze; (x od lewej, y od góry), z ku widzowi. Rzut równoległy z przodu.
// Przebieg id: R = materiał, G = część, B = symbol na tabliczce. Przebieg lit: samo światło (biały Lambert + cień).
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 8, H = 84, kind = new URLSearchParams(location.search).get('kind');
const W = { link: 12, cap_l: 24, cap_r: 24, here: 28 }[kind] || (/^(floor_)?boss/.test(kind) ? 80 : 64), HH = kind === 'here' ? 24 : H;
const M = { iron: 1, rail: 2, recess: 3, enamel: 4, line: 5, steel: 6, bone: 7, ink: 8, eye: 9, cloth: 10, gold: 11, wood: 12,
  red: 14, leather: 15, rivet: 16, horn: 17, grip: 18, paper: 19, blue: 20, crown: 21, skin: 22, glow: 23, violet: 24, kraft: 25, ghost: 26, stone: 27, light: 28, cord: 29, fur: 30, ear: 31, mist: 32, swirl: 33, heart: 34 };
const scene = new T.Scene(), meshes = [];
let part = 0, sym = 0, keep = false;
function add(geo, mat, x = 0, y = 0, z = 0, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, -y, z);
  if (o.r) m.rotation.set(...o.r);
  if (o.s) m.scale.set(...o.s);
  if (!keep) part += 1;
  m.userData = { mat: M[mat], part: part % 250 + 1, sym };
  m.castShadow = o.cast ?? true; m.receiveShadow = o.shade ?? true;
  scene.add(m); meshes.push(m);
  return m;
}
const same = (f) => { part += 1; keep = true; f(); keep = false; };          // kilka brył = jedna część bez kreski w środku
const box = (x0, y0, x1, y1, d, mat, z, o) => add(new T.BoxGeometry(x1 - x0, y1 - y0, d), mat, (x0 + x1) / 2, (y0 + y1) / 2, z, o);
const disc = (r, d, mat, x, y, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, d, o.seg || 48), mat, x, y, z, { ...o, r: [Math.PI / 2, 0, 0] });
const ball = (r, mat, x, y, z, o) => add(new T.SphereGeometry(r, 40, 28), mat, x, y, z, o);
const tor = (R, r, mat, x, y, z, o) => add(new T.TorusGeometry(R, r, 14, 72), mat, x, y, z, o);
const shape = (p) => { const s = new T.Shape(); p.forEach(([x, y], i) => (i ? s.lineTo(x, -y) : s.moveTo(x, -y))); return s; };
/** Wytłoczka z poduszką: `b` – szerokość zaokrąglenia do środka, `t` – wysokość. Punkty w (x, y w dół). */
const ext = (p, d, b, mat, x, y, z, o = {}) => add(new T.ExtrudeGeometry(o.shape || shape(p), { depth: d, bevelEnabled: b > 0, bevelSize: b, bevelOffset: -b,
  bevelThickness: o.t ?? b, bevelSegments: o.seg ?? 6, curveSegments: 24 }), mat, x, y, z, o);
const curve = (p) => { const s = new T.Shape(), c = new T.CatmullRomCurve3(p.map(([x, y]) => new T.Vector3(x, -y, 0)), true, 'centripetal'); s.setFromPoints(c.getPoints(120).map((q) => new T.Vector2(q.x, q.y))); return s; };
const mirror = (p) => [...p, ...p.slice().reverse().filter(([x]) => x !== 0).map(([x, y]) => [-x, y])];
const oct = (x0, y0, x1, y1, c) => [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]];
function frame(x0, y0, x1, y1, c, w, d, mat, z, b = 1) {                      // ościeżnica: ośmiokąt z otworem
  const s = shape(oct(x0, y0, x1, y1, c)), h = new T.Path();
  oct(x0 + w, y0 + w, x1 - w, y1 - w, c * .72).reverse().forEach(([x, y], i) => (i ? h.lineTo(x, -y) : h.moveTo(x, -y)));
  s.holes.push(h);
  return ext(null, d, b, mat, 0, 0, z, { shape: s, seg: 3 });
}
function horn(pts, r, mat, z, e = .06) {                                      // róg: kule malejące po krzywej
  const c = new T.CatmullRomCurve3(pts.map(([x, y]) => new T.Vector3(x, y, 0)));
  same(() => { for (let i = 0; i <= 70; i++) { const t = i / 70, p = c.getPoint(t); ball(r * (1 - t * (1 - e)) , mat, p.x, p.y, z, {}); } });
}
// ---------------------------------------------------------------- listwa
const TOP = 14, END = 81.5;                                                  // góra i dół listwy
const tube = (x0, x1, y) => add(new T.CylinderGeometry(2.6, 2.6, x1 - x0, 24), 'iron', (x0 + x1) / 2, y, 1, { r: [0, 0, Math.PI / 2] });
function rail(x0, x1) {
  box(x0, TOP, x1, END, 4, 'rail', -2);
  tube(x0, x1, TOP + 3); tube(x0, x1, END - 3);
}
const rivet = (x, y, z = 1) => ball(1.5, 'rivet', x, y, z, { s: [1, 1, .7] });
// ---------------------------------------------------------------- symbole (środek 0,0; ok. 44 wys.)
function at(cx, cy, k, f) { const old = new Set(scene.children); sym = 1; f(); sym = 0; const g = new T.Group(); for (const m of scene.children.filter((q) => !old.has(q))) g.add(m); g.position.set(cx, -cy, 6); g.scale.setScalar(k); scene.add(g); return g; }
function sword(a, z) {
  const n = meshes.length;
  const v = [], tri = (...p) => p.forEach(([x, y, q]) => v.push(x, -y, q)), w = 3.7, h = 3.6, top = -25.5, tip = -19.5, bot = 9;
  for (const s of [-1, 1]) { tri([0, bot, h], [s * w, bot, 0], [0, tip, h]); tri([s * w, bot, 0], [s * w, tip, 0], [0, tip, h]); tri([s * w, tip, 0], [0, top, 0], [0, tip, h]); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(v, 3)); g.computeVertexNormals();
  add(g, 'steel', 0, 0, 0);
  ext(null, 1.6, .9, 'horn', 0, 0, .6,
    { shape: curve([[-8.6, 7], [-5, 8.8], [0, 8.6], [5, 8.8], [8.6, 7], [9.2, 9.4], [5, 12.2], [0, 12.6], [-5, 12.2], [-9.2, 9.4]]) });
  add(new T.CylinderGeometry(1.7, 1.5, 8.5, 20), 'grip', 0, 16.4, 1.4);
  ball(2.7, 'horn', 0, 21.8, 1.4);
  const gr = new T.Group(); for (const m of meshes.slice(n)) gr.add(m); gr.rotation.z = a; gr.position.z = z; scene.add(gr); return gr;
}
/** Boss główny: gruba kościana czaszka w złotej koronie; wielkie rogi wychodzą ponad ramę okienka. */
function king() {
  const Z = 7;
  for (const s of [-1, 1]) horn([[s * 7, -4], [s * 17, -4], [s * 25.5, -9.5], [s * 29.5, -20], [s * 28.4, -31], [s * 25, -38.5]], 6.6, 'horn', 6);
  ext(mirror([[0, -12], [10, -12], [15, -7], [15.4, 1], [12.4, 7.4], [10.4, 9.6], [9.8, 17.6], [6.6, 20.8], [0, 20.8]]), 2, 4, 'bone', 0, 0, Z + 2, { t: 4.4 });
  same(() => { for (const s of [-1, 1]) ext([[s * 2.4, 3.4], [s * 3.4, -1.6], [s * 12.4, -5.4], [s * 12, 2.4], [s * 7.6, 6]], .5, .3, 'ink', 0, 0, Z + 8.4); });
  for (const s of [-1, 1]) ext([[s * 4.4, 2.6], [s * 10.8, -2.2], [s * 9.8, 2], [s * 7, 3.8]], .4, .1, 'eye', 0, 0, Z + 9.4);
  ext([[0, 5.4], [2.8, 10.4], [-2.8, 10.4]], .4, .1, 'ink', 0, 0, Z + 8.4);
  same(() => { ext([[-6.6, 13.4], [6.6, 13.4], [6, 17.2], [-6, 17.2]], .4, 0, 'ink', 0, 0, Z + 8.4); for (const x of [-3, 0, 3]) ext([[x - .8, 13], [x + .8, 13], [x + .8, 17.6], [x - .8, 17.6]], .3, 0, 'bone', 0, 0, Z + 9.2); });
  ext([[-12.6, -8.4], [-14.6, -22], [-7, -16.6], [0, -26], [7, -16.6], [14.6, -22], [12.6, -8.4]], 2, 1.4, 'gold', 0, 0, Z + 9, { t: 1.8 });
}
/** Mini-boss: mały, prosty łeb diabła – klin z krótkimi rogami i zmrużonymi ślepiami. */
function imp() {
  for (const s of [-1, 1]) horn([[s * 8, -7], [s * 14.4, -9.6], [s * 18, -15], [s * 17, -23]], 5, 'horn', 1, .1);
  ext(mirror([[0, -9.4], [8.6, -11.6], [15.4, -6.6], [15, 3], [9.4, 12], [3.4, 19.6], [0, 20]]), 3, 3, 'skin', 0, 0, 3, { t: 3.4 });
  for (const s of [-1, 1]) ext([[s * 2.4, 3.2], [s * 12.6, -4], [s * 12, 2.4], [s * 7.4, 5.6]], .8, .3, 'glow', 0, 0, 9.4);
  ext([[-5, 10.4], [5, 10.4], [0, 14.6]], .5, .2, 'ink', 0, 0, 9.4);
}
/** Boss piętra (mini-boss na końcu trasy): baran – wielkie zakręcone rogi po bokach i długi, ciężki pysk. */
function ram() {
  for (const s of [-1, 1]) {
    const p = [[s * 5, -12]];
    for (let i = 0; i <= 11; i++) { const a = -2 + i * .5, r = 11 - i * .62; p.push([s * (18.4 + Math.cos(a) * r), -3.4 + Math.sin(a) * r * 1.06]); }
    horn(p, 6.4, 'horn', 1, .2);
  }
  ext(mirror([[0, -16], [7.6, -15], [12, -8], [10.8, -1], [8.2, 6], [8.8, 15], [5.6, 20.4], [0, 21.4]]), 3, 3.4, 'skin', 0, 0, 4, { t: 4 });
  for (const s of [-1, 1]) ext([[s * 2, -.6], [s * 9.8, -6.8], [s * 9, -.8], [s * 5.4, 2]], .8, .3, 'glow', 0, 0, 11);
  same(() => { for (const s of [-1, 1]) ext([[s * 1.6, 15.6], [s * 5.4, 11.4], [s * 5.2, 15.4]], .5, .2, 'ink', 0, 0, 11); });
}
function sack() {
  ext(null, 4, 8, 'cloth', 0, 0, 0, { shape: curve([[-3.6, -9], [3.6, -9], [9, -3], [13.4, 5], [15, 13], [13, 18.6], [4, 19.6], [-6, 19.6], [-14, 18.4], [-15.2, 12], [-13, 4], [-8.4, -3.6]]), t: 7 });
  ext(null, 2, 2, 'cloth', 0, 0, 2, { shape: curve([[-4.6, -10], [-7, -14.4], [-11, -18.4], [-5.4, -20.4], [-1, -19], [4, -21.4], [10, -19], [7.4, -14.4], [4.6, -10], [0, -9]]) });
  same(() => { for (const [x, y] of [[-2.4, -17], [2, -16.4]]) ext([[x - .5, y], [x + .5, y + .2], [x * .5 + .2, y + 5]], .3, 0, 'ink', 0, 0, 6.2); });
  same(() => { for (const [a, b, c, d] of [[-5, -6, -8.6, 1], [3.4, -6, 5, .4]]) ext([[a - .5, b], [a + .5, b], [c, d]], .3, 0, 'ink', 0, 0, 10.4); });
  add(new T.TorusGeometry(4.6, 1.7, 14, 40), 'grip', 0, -10, 3, { r: [Math.PI / 2, 0, 0], s: [1, 1, 1] });
  same(() => { horn([[4, -9], [9, -11], [11.4, -7], [7, -6.4]], 1.3, 'grip', 7, .7); horn([[4, -9], [7, -4], [6.4, 1]], 1.2, 'grip', 7, .5); });
  same(() => { disc(8, 2.4, 'gold', 10.4, 13.6, 14); tor(6.9, .7, 'gold', 10.4, 13.6, 15.2); });
  ext([[8.2, 10], [9.4, 11.6], [11.4, 11.6], [12.6, 10], [13.2, 13.4], [11.8, 16.2], [10.4, 17.2], [9, 16.2], [7.6, 13.4]], .5, .2, 'grip', 0, 0, 15);
}
function briefcase() {
  add(new T.TorusGeometry(6, 1.6, 14, 40, Math.PI), 'leather', 0, -13, 1);
  ext([[-15, -15], [13, -17], [16, -6], [-15, -6]], .6, .1, 'paper', 0, 0, 1);
  ext([[-19.5, -11.4], [19.5, -11.4], [21, 17], [-21, 17]], 5, 1.6, 'leather', 0, 0, 0);
  ext([[-19.6, -12], [19.6, -12], [20, 1], [6, 5.4], [-6, 5.4], [-20, 1]], 1, .9, 'leather', 0, 0, 6);
  for (const s of [-1, 1]) ext([[s * 6 - 3, 7], [s * 6 + 3, 7], [s * 6 + 3.4, 15.5], [s * 6, 13.4], [s * 6 - 3.4, 15.5]], .4, .1, s < 0 ? 'blue' : 'red', 0, 0, 8);
  disc(6.4, 2, 'bone', -7.4, 4, 9.4); disc(3.4, 1, 'blue', -7.4, 4, 10.6);
  disc(6.4, 2, 'red', 7.4, 4, 9.6); tor(4, .6, 'red', 7.4, 4, 10.8);
}
/** Węzeł oferty po wyborze: drzwi NIMB (aureola, okrągłe okno) albo Siarki (rogi, okute wrota z żarem). */
function firmDoor(hell) {
  const arch = (w, top, bot) => { const p = [[-w, bot]]; for (let i = 0; i <= 24; i++) { const a = Math.PI * i / 24; p.push([-Math.cos(a) * w, top + w * (1 - Math.sin(a))]); } p.push([w, bot]); return p; };
  if (hell) for (const s of [-1, 1]) horn([[s * 8, -13], [s * 14, -15], [s * 18, -19.5], [s * 16, -25]], 3.4, 'horn', 1);
  else tor(10.5, 1.7, 'bone', 0, -18.6, 6, { s: [1, .36, 1] });
  ext(arch(16.5, -15.5, 20), 3, 1.4, hell ? 'iron' : 'bone', 0, 0, 0);
  ext(arch(12, -11, 20), 3, 1.2, hell ? 'red' : 'blue', 0, 0, 3.4);
  tor(6, 1.4, hell ? 'iron' : 'bone', 0, -1.6, 7); disc(5, 1, hell ? 'eye' : 'paper', 0, -1.6, 7.2);
  if (hell) { for (const x of [-2.2, 2.2]) box(x - .8, -7, x + .8, 3.8, 1, 'iron', 8.4); for (const y of [9, 16.4]) box(-12, y - 1.5, 12, y + 1.5, 1.6, 'iron', 7.4); }
  else { for (const s of [-1, 1]) ext([[s * 6.2 - 3.4, 8], [s * 6.2 + 3.4, 8], [s * 6.2 + 3.4, 17.6], [s * 6.2 - 3.4, 17.6]], .6, .3, 'bone', 0, 0, 6.8); }
}
/** „Co dalej?” (02.01.2027): kamienny łuk portalu na progu, w środku wir mgły – dwa ramiona schodzące się do jasnego serca. */
function portal() {
  const BOT = 17, arc = (w, top) => { const p = [[-w, BOT]]; for (let i = 0; i <= 28; i++) { const a = Math.PI * i / 28; p.push([-Math.cos(a) * w, top + w * (1 - Math.sin(a))]); } p.push([w, BOT]); return p; };
  ext(arc(15.4, -18.4), .6, 0, 'mist', 0, 0, 0);
  for (const turn of [0, Math.PI]) {
    const L = [], R = [], at2 = (t) => { const a = turn + .5 + t * 4.3, r = 3 + 14.5 * t ** 1.15; return [Math.cos(a) * r, .4 + Math.sin(a) * r * 1.16]; };
    for (let i = 0; i <= 60; i++) {
      const t = i / 60, [x, y] = at2(t), [u, v] = at2(t + .01), n = Math.hypot(u - x, v - y), w = .5 + 2.5 * Math.sin(Math.PI * Math.min(1, .12 + t * .72));
      L.push([x + (v - y) / n * w, y - (u - x) / n * w]); R.push([x - (v - y) / n * w, y + (u - x) / n * w]);
    }
    ext([...L, ...R.reverse()], .4, .5, 'swirl', 0, 0, 1, { t: .9 });
  }
  ball(4.1, 'heart', 0, .4, 1.4, { s: [1, 1.12, .5] });
  ext([...arc(20.8, -24), ...arc(14.4, -17.4).reverse()], 4, 1.4, 'crown', 0, 0, 1, { t: 2 });
  ext([[-23.6, 16], [23.6, 16], [23.6, 21.4], [-23.6, 21.4]], 6, 1.2, 'crown', 0, 0, 1, { t: 1.8 });
}
/** Pokój „?” (30.12.2026): sam wielki mosiężny znak zapytania z nitem w kropce; nic nie zdradza, co jest w środku. */
function mystery() {
  const c = new T.CatmullRomCurve3([[-9.4, -8.6], [-8, -14.6], [-.4, -18.2], [7.8, -15], [9.6, -8.4], [5.4, -2], [1, 2.4], [.2, 9]].map(([x, y]) => new T.Vector3(x, y, 0)), false, 'centripetal');
  const L = [], R = [];
  for (let i = 0; i <= 60; i++) { const t = i / 60, p = c.getPoint(t), d = c.getTangent(t), w = 3.5 + .7 * Math.sin(Math.PI * Math.min(1, t * 1.25)); L.push([p.x + d.y * w, p.y - d.x * w]); R.push([p.x - d.y * w, p.y + d.x * w]); }
  ext([...L, ...R.reverse()], 3, 1.8, 'gold', 0, 0, 0, { t: 2.4 });
  ball(4.7, 'gold', .2, 17, 2, { s: [1, 1, .8] });
}
/** Słupek kryształu: sześciokątny graniastosłup z ostrym szpicem, płaskie ścianki. `a` – przechył w prawo. */
function shard(x, y, a, r, h, z, turn = .3) {
  const pts = [[0, 0], [r * .8, 0], [r, h * .62], [0, h]].map(([u, v]) => new T.Vector2(u, v));
  const g = new T.LatheGeometry(pts, 6).toNonIndexed(); g.rotateY(turn); g.computeVertexNormals();
  add(g, 'violet', x, y, z, { r: [0, 0, -a] });
}
/** Kryształarz: ametyst z Alembiku – wielki słupek, niższe po bokach (celowo niesymetrycznie) i odłupana skała z jasnym brzegiem. */
function crystal() {
  shard(-7, 10, -.42, 5.6, 25, 2, .1); shard(8, 10, .5, 4.8, 18, 3, .5); shard(1.6, 12, .14, 8, 35, 5, .28);
  shard(-10.6, 12, -.8, 3.6, 12, 6, .2);
  ext([[-17, 7.6], [-10, 11.6], [-4, 9.4], [3, 12.6], [9, 9.6], [16.6, 8.4], [15, 13], [-15, 13.6]], 3, .8, 'bone', 0, 0, 9.6);
  ext([[-18, 10], [-10, 14], [-4, 12], [3, 15], [9, 12.4], [17.4, 11], [17, 18], [11, 20.8], [-9, 21], [-17, 18.4]], 4, 1.6, 'stone', 0, 0, 10.6);
}
const coin = (r, x, y, z) => same(() => { disc(r, 2.6, 'gold', x, y, z); tor(r * .87, r * .09, 'gold', x, y, z + 1.4); });
/** Otwarta dłoń z boku, palce w lewo, ciemny rękaw ze złotym mankietem. */
function palm() {
  ext(null, 3, 2, 'light', 0, 0, 0, { t: 3, shape: curve([[13, 5], [7, 5.6], [0, 9.4], [-8, 8.6], [-14, 4], [-19, 1.6], [-20.4, 4.4], [-16, 10], [-9, 15.4], [0, 18], [13, 18]]) });
  ext(null, 1.4, 1.6, 'light', 0, 0, 5, { shape: curve([[13, 4.8], [7, 2.4], [1, 2.6], [-5, 1.8], [-6.4, 4.4], [-3, 7.4], [3, 8.8], [6, 12], [13, 13]]) });
  same(() => { for (const [a, b, c, d] of [[-14.6, 7.6, -8, 11.6], [-9.4, 12.2, -3, 14.4]]) ext([[a, b - .5], [c, d - .6], [c, d + .5], [a, b + .3]], .3, 0, 'ink', 0, 0, 6.4); });
  ext([[12, 2], [15.4, 1.4], [15.4, 20.6], [12, 20]], 7, 1, 'gold', 0, 0, 0);
  ext([[15.4, .2], [22.4, -1], [22.4, 22.4], [15.4, 21.6]], 7, 1.2, 'stone', 0, 0, 1);
}
/** Dar A: na dłoni stoi moneta z godłem jak na worku Sklepu, przytrzymana kciukiem. */
function giftPalm() {
  coin(11.8, -4, -8, 1);
  ext([[-8, -14.4], [-5.8, -11.6], [-2.2, -11.6], [0, -14.4], [1, -8.2], [-1.4, -3.4], [-4, -1.6], [-6.6, -3.4], [-9, -8.2]], .5, .2, 'grip', 0, 0, 3);
  palm();
}
/** Dar B: paczka w szarym papierze, sznurek na krzyż z kokardą i lakowa pieczęć. */
function giftParcel() {
  ext([[-16.4, -9], [16.4, -9], [19, -4], [-19, -4]], 3, .6, 'kraft', 0, 0, -1);
  ext([[-19, -4], [19, -4], [18.4, 19], [-18.4, 19]], 6, 1, 'kraft', 0, 0, 0);
  same(() => { ext([[-1.3, -8.6], [1.3, -8.6], [1.6, -4], [1.6, 19], [-1.6, 19], [-1.6, -4]], .8, .5, 'cord', 0, 0, 8); ext([[-18.6, 5.8], [18.6, 5.8], [18.6, 9], [-18.6, 9]], .8, .5, 'cord', 0, 0, 8); });
  for (const s of [-1, 1]) {
    same(() => horn([[s * 1, -9], [s * 5, -15.6], [s * 11.4, -17.4], [s * 12.6, -12.6], [s * 7, -9.4], [s * 1, -8.6]], 1.6, 'cord', 6, .9));
    same(() => horn([[s * 1, -8], [s * 5, -4.6], [s * 9.4, -.6]], 1.5, 'cord', 10, .7));
  }
  ball(2.8, 'cord', 0, -8.8, 10);
  ext(null, 1.6, 1.4, 'red', 0, 0, 9.4, { shape: curve([[0, -.8], [5.6, .4], [8, 4.8], [7.6, 10], [4, 14.8], [-1.6, 15.2], [-6.8, 13], [-8.4, 7.4], [-6.4, 1.6]]) });
  tor(5, .6, 'red', 0, 7.2, 12.6); ext([[0, 3.6], [2.6, 7.2], [0, 10.8], [-2.6, 7.2]], .5, .2, 'cord', 0, 0, 12.4);
}
/** Dar C: ta sama dłoń, nad nią unosi się płomyk Ektoplazmy. */
function giftFlame() {
  ext(null, 2, 2, 'ghost', -4.6, -.4, 1, { t: 3, shape: curve([[0, 3], [-6.6, .6], [-8.6, -5.6], [-5.6, -11], [-4, -15], [1.4, -22], [2.2, -16.4], [7, -11.6], [8.4, -5], [6.2, .8]]) });
  ext(null, .6, .6, 'light', -4.6, -.4, 6, { shape: curve([[0, 1], [-3.2, -1.2], [-2.6, -5], [.6, -10.4], [3.4, -4.8], [3, -1]]) });
  palm();
}
/** Dobry event A: złota podkowa na szczęście, z gwoździami i iskrą w środku. */
function goodHorseshoe() {
  const o = [], n = [];
  for (let i = 0; i <= 40; i++) { const a = Math.PI * (-.2 + 1.4 * i / 40), x = Math.cos(a), y = Math.sin(a); o.push([x * 18, 1 + y * 18.6]); n.push([x * 9.6, 1 + y * 10.4]); }
  const foot = (s, y) => [[s * 16.4, y], [s * 17.4, y - 5.6], [s * 6.2, y - 5.6], [s * 7.2, y]];
  ext([...o, [-13.6, -16.6], [-6.4, -16.6], ...n.reverse(), [6.4, -16.6], [13.6, -16.6]], 3, 1.6, 'gold', 0, 0, 0, { t: 2.4 });
  for (const s of [-1, 1]) ext(foot(s, -13.6), 3, 1.2, 'gold', 0, 0, 2.4);
  for (const a of [.02, .27, .73, .98]) { const q = Math.PI * a; ext(oct(-1.5, -2.2, 1.5, 2.2, .8), .5, .2, 'grip', Math.cos(q) * 13.8, 1 + Math.sin(q) * 14.4, 6, { r: [0, 0, Math.PI / 2 - q] }); }
  spark(0, -2, 8.6, 5);
}
const spark = (x, y, r, z) => { const p = []; for (let i = 0; i < 8; i++) { const a = Math.PI * i / 4, q = i % 2 ? r * .27 : r; p.push([Math.sin(a) * q, -Math.cos(a) * q * 1.12]); } ext(p, .8, .5, 'light', x, y, z); };
/** Dobry event B: czterolistna koniczyna. */
function goodClover() {
  same(() => horn([[0, 1], [2.4, 10], [8.6, 20]], 2.3, 'ghost', -1, .75));
  for (let i = 0; i < 4; i++) {
    const m = ext(null, 2, 2.2, 'ghost', 0, -3.6, i % 2 ? 2 : 0, { t: 2.6, r: [0, 0, Math.PI / 4 + i * Math.PI / 2],
      shape: curve([[0, -1], [-6.4, -6.6], [-9.2, -12.6], [-6.6, -17.6], [-2, -17.6], [0, -14.8], [2, -17.6], [6.6, -17.6], [9.2, -12.6], [6.4, -6.6]]) });
    m.castShadow = false;
  }
  same(() => { for (let i = 0; i < 4; i++) ext([[-.5, -2], [.5, -2], [.3, -10], [-.3, -10]], .4, 0, 'light', 0, -3.6, 8, { r: [0, 0, Math.PI / 4 + i * Math.PI / 2] }); });
}
/** Dobry event C: lakowa pieczęć z iskrą, na wstążkach, pod aureolą. */
function goodHalo() {
  for (const s of [-1, 1]) ext([[s * 1, 8], [s * 9.6, 5], [s * 12.6, 22], [s * 7.4, 19], [s * 4, 23]], 1.4, .6, 'light', 0, 0, 0);
  ext(null, 2.4, 2, 'red', 0, 2.6, 3, { shape: curve([...Array(16)].map((_, i) => { const a = Math.PI * i / 8, r = 13.4 + (i % 2 ? .9 : -.9); return [Math.cos(a) * r, Math.sin(a) * r]; })) });
  tor(8.9, .8, 'red', 0, 2.6, 7.4);
  spark(0, 2.6, 7.4, 7.6);
  tor(12, 1.9, 'gold', 0, -17, 6, { s: [1, .36, 1] });
}
/** Zły event A: czerwona tablica ostrzegawcza z rogami i wykrzyknikiem. */
function badWarning() {
  for (const s of [-1, 1]) horn([[s * 5, -9], [s * 12, -9.4], [s * 17.4, -14], [s * 16.4, -23.4]], 4, 'horn', 0, .08);
  const tri = (k) => curve(mirror([[0, -17], [3.4, -14.6], [11.2, 0], [19.6, 14.8], [18.4, 18.8], [9, 19.4], [0, 19.4]].map(([x, y]) => [x * k, 5 + (y - 5) * k])));
  ext(null, 3, 1.8, 'red', 0, 0, 2, { shape: tri(1), t: 2.4 });
  ext(null, .8, .5, 'light', 0, 0, 7, { shape: tri(.74) });
  ext([[-3.1, -6], [3.1, -6], [1.7, 7.4], [-1.7, 7.4]], .8, .5, 'ink', 0, 0, 8.4);
  ball(2.7, 'ink', 0, 12.2, 8.6, { s: [1, 1, .5] });
}
/** Zły event B: pęknięta czaszka bez żuchwy, w głębi oczodołów żar. */
function badSkull() {
  const K = [1.16, 1.12, 1];
  ext(null, 2, 4, 'bone', 0, 0, 1, { t: 4, s: K, shape: curve(mirror([[0, -18], [8.4, -16.6], [14, -10], [14.4, -2], [11.4, 4], [10.6, 9], [6.6, 11], [6.2, 16.6], [0, 17.6]])) });
  same(() => { for (const s of [-1, 1]) ext(curve([[s * 2.2, .6], [s * 4, -5], [s * 9.4, -5.6], [s * 10.8, -.4], [s * 7.6, 4], [s * 3.4, 4]]).getPoints(4).map((p) => [p.x, -p.y]), .5, .1, 'ink', 0, 0, 7.4, { s: K }); });
  for (const s of [-1, 1]) ball(1.7, 'eye', s * 7.6, -.6, 8.6);
  ext([[0, 4.4], [2.2, 9], [0, 8], [-2.2, 9]], .4, .1, 'ink', 0, 0, 7.4, { s: K });
  same(() => { for (const x of [-3.6, 0, 3.6]) ext([[x - .7, 12], [x + .7, 12], [x + .5, 18], [x - .5, 18]], .4, 0, 'ink', 0, 0, 7.4, { s: K }); });
  ext([[1.6, -19], [6, -18.4], [3.4, -13.4], [7.2, -11.6], [2.4, -5.6], [3.6, -10.4], [-.8, -12]], .4, 0, 'ink', 0, 0, 7.4, { s: K });
}
/** Zły event C: lakowa pieczęć rozłamana zygzakiem na dwie połówki. */
function badSeal() {
  const zig = [[1.6, -19], [-3, -9.6], [4, -2.6], [-3.4, 5.4], [3, 12], [-1.4, 20]];
  for (const s of [-1, 1]) {
    const arc = []; for (let i = 0; i <= 24; i++) { const a = Math.PI * (.5 - i / 24), r = 17.6 + (i % 4 < 2 ? .9 : -.7); arc.push([s * Math.cos(a) * r, Math.sin(a) * r]); }
    ext([...arc, ...zig], 3, 1.2, 'red', s * 3, s * 1.2, 1, { t: 2, r: [0, 0, -s * .12] });
    same(() => { ext([[s * 4.6, -1.6], [s * 12, -6.4], [s * 11.4, .4], [s * 7, 2.2]], .5, .2, 'ink', s * 3, s * 1.2, 7, { r: [0, 0, -s * .12] }); });
  }
}
/** Zły event D: druk firmy rozdarty trzema szponami; rany w papierze krwawią. */
function badClaw() {
  ext([[-16, -21], [9, -21], [16, -14], [16, 21], [10, 18.6], [5, 21.4], [-1, 18.8], [-6, 21], [-11, 18.4], [-16, 20.6]], 1.6, .8, 'light', 0, 0, 0);
  ext([[9, -21], [16, -14], [9, -14]], .8, .4, 'horn', 0, 0, 3);                // zagięty róg
  ext([[-11.6, -16.6], [3, -16.6], [3, -13.4], [-11.6, -13.4]], .4, .1, 'ink', 0, 0, 3);
  for (const [x, y, k] of [[-9.6, -.6, .86], [.4, 1.6, 1.06], [10.6, 3, .86]])
    ext(null, 1.2, .8, 'red', x, y, 6, { t: 1.6, s: [k * .8, k, 1], shape: curve([[8.6, -15.6], [5.8, -4], [2.6, 4], [-1.6, 10.4], [-7.6, 16.4], [-5.4, 7], [-2.8, -1], [1.6, -9]]) });
  for (const [x, y, l] of [[-9.4, 7, 9], [1.8, 9, 9.6]]) ext(null, 1, .8, 'red', x, y, 6, { t: 1.6, shape: curve([[-1.4, -3], [1.4, -3], [1.2, l * .5], [1.9, l * .85], [0, l], [-1.9, l * .85], [-1.2, l * .5]]) });
}
/** Zły event E: zębatka pęknięta na dwie części, po stali spływa krew. */
function badGear() {
  const N = 8, out = (a) => { const f = ((a * N / (2 * Math.PI)) % 1 + 1) % 1; return f > .2 && f < .74 ? 20.6 : 15.4; };
  const piece = (a0, a1, dx, dy, r) => {
    const p = [], q = [];
    for (let i = 0; i <= 160; i++) { const a = a0 + (a1 - a0) * i / 160; p.push([Math.cos(a) * out(a), Math.sin(a) * out(a)]); q.push([Math.cos(a) * 6.8, Math.sin(a) * 6.8]); }
    const zig = (a, s) => [[11.6, .16], [9.4, -.12]].map(([k, d]) => [Math.cos(a + d * s) * k, Math.sin(a + d * s) * k]);
    ext([...p, ...zig(a1, 1), ...q.reverse(), ...zig(a0, 1).reverse()], 3, 1, 'steel', dx, dy, 0, { t: 1.6, r: [0, 0, r] });
  };
  piece(-1.35, .95, 3, -1.4, -.1); piece(.95, 2 * Math.PI - 1.35, -1.2, .8, .02);
  ext(null, 1, 1, 'red', -1.6, 0, 6, { t: 1.6, shape: curve([[-7.4, 3.6], [-4, 5.8], [0, 6.4], [4.4, 5], [6.6, 2.8], [7.4, 7], [5.2, 9.6], [4.4, 14], [2.6, 14], [2, 10.4], [.6, 11], [0, 19], [-2.2, 21.4], [-4.4, 19], [-4.4, 11.4], [-6.4, 10]]) });
}
/** Zły event F: stłuczona klepsydra – z dolnej bańki wylewa się krew zamiast piasku. */
function badHourglass() {
  ext([[-13, -16], [13, -16], [13, -10], [8.6, -4.6], [2.6, -.6], [2.6, 1.4], [6, 4], [3.6, 6.6], [7.6, 8.4], [3.4, 11.6], [6, 16], [-13, 16], [-13, 10.6], [-8.6, 5.2], [-2.6, 1.4], [-2.6, -.6], [-8.6, -4.6], [-13, -10]], 2, 1, 'light', 0, 0, 0);
  ext([[-10, -9.6], [-4, -11], [4, -8.8], [10, -10.2], [7, -5.8], [1.3, -1.8], [1.1, 9], [-1.1, 9], [-1.3, -1.8], [-7, -5.8]], .8, .5, 'red', 0, 0, 4);
  ext([[13.4, 3.4], [15, 9], [10.4, 7.6]], 1.4, .5, 'light', 0, 0, 2);
  ext([[-17.4, -22], [17.4, -22], [17.4, -16], [-17.4, -16]], 6, 1, 'crown', 0, 0, 1);
  ext([[-17.4, 16], [17.4, 16], [17.4, 22], [-17.4, 22]], 6, 1, 'crown', 0, 0, 1);
  ext(null, 1.2, 1, 'red', 0, 0, 9, { t: 1.6, shape: curve([[-11.4, 16.4], [-9, 12], [-3, 8.6], [2, 8], [6.4, 11.4], [12, 13.8], [19.4, 14.6], [21.6, 18], [21.2, 23.6], [18.8, 25], [16.8, 22.4], [15, 19], [12, 19], [10.6, 22.4], [8.6, 22], [7.6, 18.4], [0, 17.2]]) });
}
/** Zły event G: przekrwione oko z pionową źrenicą w stalowych, kolczastych powiekach; płacze krwią. */
function badEye() {
  ext([[-23, 0], [-17.6, -6.6], [-17.4, -14.6], [-10.6, -11], [-7, -20], [-1.6, -12.6], [0, -12.8], [1.6, -12.6], [7, -20], [10.6, -11], [17.4, -14.6], [17.6, -6.6], [23, 0], [15.4, 8.4], [7, 12], [0, 13], [-7, 12], [-15.4, 8.4]], 2, 1.2, 'crown', 0, 0, 0, { t: 2 });
  ext(null, 1, 1.4, 'light', 0, 0, 4, { t: 2, shape: curve([[-18, 0], [-10, -6.4], [0, -8.6], [10, -6.4], [18, 0], [10, 6.6], [0, 8.8], [-10, 6.6]]) });
  disc(8.2, 1.6, 'red', 0, 0, 8); 
  ext(null, .5, .3, 'ink', 0, 0, 9, { shape: curve([[0, -7.4], [2.4, 0], [0, 7.4], [-2.4, 0]]) });
  for (const [x, y, l, w] of [[-9.4, 7.6, 11, 2.2], [5.6, 9.4, 13, 2.6]]) ext(null, 1, .9, 'red', x, y, 8, { t: 1.4, shape: curve([[-w * .7, -1.6], [w * .7, -1.6], [w * .6, l * .5], [w, l * .85], [0, l], [-w, l * .85], [-w * .6, l * .5]]) });
}
// Złe eventy w języku podkowy i mieczy (31.12.2026, druga tura): jedna gruba bryła, 1–2 metale paska, bez czerwieni i krwi; zło jest w kształcie.
/** Zgasła świeca: gruby ogarek w mosiężnym lichtarzu, z knota idzie gruba smuga dymu. */
function badCandle() {
  tor(5, 1.9, 'gold', 17.4, 13.6, 2);
  ext(null, 4, 1.6, 'cloth', 0, 0, 1, { t: 3, shape: shape([[-7.6, -4.4], [-3, -6], [2.6, -4], [7.6, -5.6], [7.6, 14], [-7.6, 14]]) });
  ext(null, 1.4, 1, 'cloth', 0, 0, 7, { t: 1.4, shape: curve([[-7.4, -5], [-2, -6], [3, -4.4], [7.4, -5.4], [7.6, 1], [5.6, 4.6], [3.6, 1], [1, -.4], [-1.4, 5], [-3.6, 7.4], [-5.4, 4], [-7.6, 2]]) });
  ext([[-1.2, -4.4], [-1.4, -9.4], [1.4, -9.4], [1.2, -4.4]], 2, .4, 'ink', 0, 0, 6);
  const c = new T.CatmullRomCurve3([[0, -10], [4.6, -13], [2.6, -17], [-2.4, -20], [-.4, -25.4]].map(([x, y]) => new T.Vector3(x, y, 0)), false, 'centripetal'), L = [], R = [];
  for (let i = 0; i <= 50; i++) { const k = i / 50, q = c.getPoint(k), d = c.getTangent(k), w = .7 + 2.7 * Math.sin(Math.PI * Math.min(1, .12 + k * .88)); L.push([q.x + d.y * w, q.y - d.x * w]); R.push([q.x - d.y * w, q.y + d.x * w]); }
  ext([...L, ...R.reverse()], 2, .6, 'steel', 0, 0, 2, { t: 1.4 });
  ext([[-17, 11.6], [17, 11.6], [14, 19.4], [-14, 19.4]], 6, 1.6, 'gold', 0, 0, 5, { t: 2.4 });
}
/** Pechowa podkowa: ta sama co dobra, ale z żelaza, odwrócona w dół i pęknięta na pół; jedna połowa opada. */
function badHorseshoe() {
  for (const s of [-1, 1]) {
    const o = [], n = [], r = { r: [0, 0, s * .1] }, dx = s * 2.6, dy = s > 0 ? 1.6 : -.6;
    for (let i = 0; i <= 24; i++) { const a = Math.PI * (.5 - .7 * i / 24), x = s * Math.cos(a), y = -Math.sin(a); o.push([x * 18, -1 + y * 18.6]); n.push([x * 9.6, -1 + y * 10.4]); }
    ext([...o, [s * 13.6, 16.6], [s * 6.4, 16.6], ...n.reverse(), [2.4, -13.4], [-2.4, -16]], 3, 1.4, 'crown', dx, dy, 0, { t: 2.2, ...r });
    ext([[s * 16.4, 13.6], [s * 17.4, 19.2], [s * 6.2, 19.2], [s * 7.2, 13.6]], 3, 1.2, 'crown', dx, dy, 2.4, r);
    for (const a of [.02, .27]) { const q = Math.PI * a; ext(oct(-1.5, -2.2, 1.5, 2.2, .8), .5, .2, 'grip', dx + s * Math.cos(q) * 13.8, dy - 1 - Math.sin(q) * 14.4, 6, { r: [0, 0, -s * (Math.PI / 2 - q)] }); }
  }
}
/** Kruk: czarny ptak złej wróżby z profilu, mosiężny dziób, siedzi na drągu. */
function badRaven() {
  ext([[-15, 17.4], [13, 17.4], [13, 21.6], [-15, 21.6]], 4, 1.4, 'horn', 0, 0, 0);
  for (const x of [-4, 3]) ext([[x - 1.4, 10], [x + 1.4, 10], [x + 1.8, 18.6], [x - 2.4, 18.6]], 2, .6, 'gold', 0, 0, 4);
  ext(null, 3, 2.4, 'gold', 0, 0, 0, { t: 2.4, shape: curve([[-8, -17], [-14, -16], [-20, -12], [-23.6, -5.6], [-17, -8], [-8, -7.4]]) });
  ext(null, 4, 4, 'crown', 0, 0, 1, { t: 4, shape: curve([[-14, -11], [-11.6, -18], [-4.6, -21.4], [2.4, -18.6], [6, -11.6], [12.6, -3], [18.6, 7], [23, 18.4], [18, 17.4], [10, 13.4], [1, 14], [-7.4, 11], [-12.4, 4], [-13.2, -4]]) });
  ext(null, 1.6, 1.8, 'crown', 0, 0, 8, { t: 2, shape: curve([[-4.4, -5.4], [2.6, -6], [10, 1.6], [18.4, 14.4], [9, 10.4], [1, 8.4], [-4.4, 2.6]]) });
  ext([[-10.4, -14.6], [-3.4, -12.4], [-5, -9.8], [-8, -10.4]], .5, .2, 'ink', 0, 0, 9.4);
}
/** Czarny kot: sam łeb, spiczaste uszy, zmrużone złote ślepia; czarna sierść (`fur`), wnętrze uszu i nos o ton jaśniejsze (`ear`). */
function badCat() {
  ext(mirror([[0, -9.6], [6.4, -11], [15, -21], [18.6, -6], [18.4, 4], [13.4, 12.6], [6, 17.6], [0, 18.6]]), 3, 3, 'fur', 0, 0, 0, { t: 3.4 });
  same(() => { for (const s of [-1, 1]) ext([[s * 10.4, -10.4], [s * 14, -15], [s * 15.4, -7.4]], .5, .2, 'ear', 0, 0, 6.2); });
  for (const s of [-1, 1]) ext([[s * 2.8, 2.6], [s * 7, -2.6], [s * 14.6, -5], [s * 13.4, 1.4], [s * 8.6, 4.6]], .8, .4, 'gold', 0, 0, 6.6);
  same(() => { for (const s of [-1, 1]) ext([[s * 8.8, -3.4], [s * 10.4, 0], [s * 9, 3.6], [s * 7.4, .4]], .4, .1, 'ink', 0, 0, 8); });
  ext([[-2.8, 7.6], [2.8, 7.6], [0, 11.4]], .5, .2, 'ear', 0, 0, 6.6);
}
/** Zakład: automat trzybębnowy – jedna gruba mosiężna bryła, trzy okienka i dźwignia z czerwoną gałką. */
function wager() {
  ext([[14, 3], [20.4, 3], [20.4, 7], [14, 7]], 2, .8, 'crown', 0, 0, 0);
  ext([[17.6, -9], [21.2, -9], [21.2, 7], [17.6, 7]], 2, .8, 'crown', 0, 0, 1);
  ball(4.3, 'red', 19.4, -12, 4);
  ext([[-17, 20], [-17, -13], [-12, -20], [9, -20], [14, -13], [14, 20]], 5, 2.4, 'gold', 0, 0, 0, { t: 3 });
  ext([[-19.4, 14.4], [16.4, 14.4], [16.4, 21.6], [-19.4, 21.6]], 7, 1.6, 'gold', 0, 0, 2, { t: 2 });
  for (const x of [-10.8, -1.5, 7.8]) {
    ext([[x - 3.7, -10], [x + 3.7, -10], [x + 3.7, 8], [x - 3.7, 8]], .6, .3, 'light', 0, 0, 8);
    ext([[x, -5.6], [x + 2.9, -1], [x, 3.6], [x - 2.9, -1]], .8, .4, 'red', 0, 0, 9);
  }
}
/** Zakład, zapas: gładka rogata moneta w locie, przechylona, widać grubą krawędź. */
function wagerCoin() {
  const oval = (rx, ry) => curve([...Array(24)].map((_, i) => { const a = Math.PI * i / 12, c = Math.cos(.34), q = Math.sin(.34), x = Math.cos(a) * rx, y = Math.sin(a) * ry; return [x * c - y * q, x * q + y * c]; }));
  horn([[-9, -7], [-14.6, -11.4], [-17.4, -17.6], [-13.8, -25]], 5, 'red', -2, .08);
  horn([[7, -10], [13.4, -11.4], [18.4, -16.4], [17.4, -25]], 5, 'red', -2, .08);
  ext(null, 3, 1.4, 'wood', 5.4, 3, 0, { shape: oval(13, 17.4) });                // gruba krawędź
  ext(null, 3, 1.8, 'gold', 0, 0, 3, { shape: oval(13, 17.4), t: 2 });
  ext(null, 1, .8, 'gold', 0, 0, 6.4, { shape: oval(9, 13) });
  ext([[0, -8.4], [4, 0], [0, 8.4], [-4, 0]], .6, .3, 'grip', 0, 0, 8.6, { r: [0, 0, -.34] });
}
/** Przegrupowanie: mosiężna zębatka, a na niej na ukos gruby klucz płaski – przerwa przy Maszynach. */
function regroup() {
  const N = 8, p = [];
  for (let i = 0; i < N; i++) for (const [d, r] of [[-.3, 15.2], [-.2, 20.6], [.2, 20.6], [.3, 15.2]]) { const a = Math.PI * 2 * (i + .5) / N + d; p.push([Math.cos(a) * r, Math.sin(a) * r]); }
  ext(p, 3, 1.4, 'gold', 0, 0, 0, { t: 2 });
  disc(8.6, .8, 'ink', 0, 0, 5.4);
  const jaw = [[4.2, -27], [10, -22.6], [11.4, -14.6], [8, -8.4], [4.4, -5.4], [4.4, 11]];
  const left = jaw.map(([x, y]) => [-x, y]);
  const ring = []; for (let i = 0; i <= 28; i++) { const a = .55 + (Math.PI * 2 - 1.1) * i / 28; ring.push([Math.sin(a) * 8.6, 18 - Math.cos(a) * 8.6]); }
  const turn = { r: [0, 0, -.78] };
  ext([...jaw, ...ring, ...left.reverse(), [-4.2, -18], [0, -14.8], [4.2, -18]], 3, 1.6, 'steel', 0, 0, 8, { t: 2, ...turn });
  disc(3.9, .8, 'ink', -18 * Math.sin(.78), 18 * Math.cos(.78), 14);
}
// ---------------------------------------------------------------- bossowie, 4 zestawy (01.01.2027): ten sam motyw rośnie mini-boss → boss piętra → boss
const eyes = (p, mat, z, x = 0, y = 0) => same(() => { for (const s of [-1, 1]) ext(p.map(([a, b]) => [s * a, b]), .6, .2, mat, x, y, z); });
const sides = (pts, r, mat, z, e) => { for (const s of [-1, 1]) horn(pts.map(([x, y]) => [s * x, y]), r, mat, z, e); };
const fang = (x, y, w, l, z, mat = 'bone') => ext([[x - w, y], [x + w, y], [x + w * .5, y + l * .62], [x, y + l], [x - w * .5, y + l * .62]], 1, .8, mat, 0, 0, z, { t: 1.4 });
/** CZASZKI 1: mała czaszka bez żuchwy, jeden róg cały, drugi ułamany. */
function skullMini() {
  horn([[-7, -7], [-14.6, -8.6], [-19, -14.4], [-17, -23]], 5.4, 'horn', 1, .1);
  ext([[6, -13], [13, -13.6], [15.6, -19.6], [17.6, -14.8], [22, -15.6], [20, -8.6], [14, -3.6], [6, -2]], 3, 1.6, 'horn', 0, 0, 0, { t: 2.4 });
  ext(null, 2, 4, 'bone', 0, 0, 3, { t: 4, shape: curve(mirror([[0, -14], [9.6, -12.6], [15, -5.4], [14.4, 3], [10, 7.6], [9, 15.6], [5, 18.4], [0, 18.6]])) });
  eyes([[2, 3.4], [3.4, -3], [12, -5], [12.6, 1], [8.4, 5]], 'ink', 9.4);
  ext([[0, 6.4], [2.8, 11], [-2.8, 11]], .5, .1, 'ink', 0, 0, 9.4);
  same(() => { for (const x of [-4, 0, 4]) ext([[x - .9, 13.4], [x + .9, 13.4], [x + .9, 17.4], [x - .9, 17.4]], .5, 0, 'ink', 0, 0, 9.4, { cast: false }); });
}
/** CZASZKI 2: długa czaszka byka, szerokie rogi na cały kafel, żar w oczodołach. */
function skullFloor() {
  sides([[6, -10], [17, -9.4], [26.4, -12.6], [31, -20], [29.4, -28.4]], 6.4, 'horn', 1, .06);
  ext(mirror([[0, -16], [9, -15.4], [15.4, -8.6], [13, -.6], [8.4, 5], [7.6, 13], [9.4, 18], [6, 22.4], [0, 22.4]]), 3, 3.6, 'bone', 0, 0, 4, { t: 4 });
  eyes([[3.4, 1], [4, -5], [12.4, -9], [12, -2.4], [8, 1.6]], 'ink', 11);
  eyes([[5.6, -.8], [6, -4], [10.8, -6.2], [10, -2.6]], 'eye', 12);
  eyes([[1.4, 18.4], [1.8, 11.4], [5.4, 15.4], [5, 18.6]], 'ink', 11);
}
/** CZASZKI 3: płonąca czaszka – ogień i rogi wychodzą ponad kafel, płomień w oczodołach. */
function skullBoss() {
  ext(null, 2, 2, 'red', 0, 0, -1, { t: 3, shape: curve([[-17, 4], [-20, -8], [-16.4, -17], [-17.4, -27], [-10.6, -21], [-9, -33], [-3.4, -38], [-1.6, -47], [4.6, -39], [8.4, -30], [11.4, -35.6], [14, -27], [13.4, -21], [17.6, -24], [20, -9], [17, 4]]) });
  ext(null, 1, 1.4, 'gold', 0, 0, 5, { t: 2, shape: curve([[-12, -6], [-13, -16], [-9, -14.6], [-6.6, -24], [-1.6, -28.6], [-.4, -36], [4, -28], [5.6, -21], [9, -24], [10.4, -15.4], [13, -16.6], [12, -6]]) });
  sides([[9, -6], [20, -4.4], [29.4, -9], [34, -19], [32.6, -30], [28, -38]], 6.8, 'horn', 6, .06);
  ext(mirror([[0, -15], [10, -14.4], [16, -8], [16.4, 1], [13, 7.6], [11.6, 18.6], [7.6, 22.6], [0, 22.6]]), 2, 4, 'bone', 0, 0, 9, { t: 4.4 });
  eyes([[2, 4.4], [3, -1.6], [13.6, -7.4], [13.4, 2], [8.6, 6.4]], 'ink', 15.6);
  eyes([[4.4, 3], [6.4, -1], [12.6, -5.6], [11, 1.4], [8, 4.2]], 'eye', 16.6);
  ext([[0, 6.4], [3, 11.6], [-3, 11.6]], .5, .1, 'ink', 0, 0, 15.6);
  same(() => { ext([[-8, 14], [8, 14], [7.4, 19.6], [-7.4, 19.6]], .5, 0, 'ink', 0, 0, 15.6); for (const x of [-4, 0, 4]) ext([[x - 1.2, 13.6], [x + 1.2, 13.6], [x + 1.2, 20], [x - 1.2, 20]], .4, 0, 'bone', 0, 0, 16.4); });
}
/** HEŁMY 1: rogata przyłbica ze stali, w szczelinie żar. */
function helmMini() {
  sides([[9, -7], [15.4, -8.6], [19.4, -14], [18, -22.6]], 5, 'horn', 0, .08);
  ext(mirror([[0, -17], [8, -15.4], [14, -8.4], [14.6, 6], [11, 14.4], [0, 20.6]]), 3, 3.4, 'steel', 0, 0, 2, { t: 4 });
  ext(mirror([[0, 2.6], [4, .8], [13, -4.6], [13, .6], [4.4, 5.6], [0, 6.6]]), .6, .2, 'ink', 0, 0, 9.2);
  eyes([[3.6, 4], [4.4, 1.8], [11.6, -2.4], [11, .6]], 'eye', 10.2);
  same(() => { for (const s of [-1, 1]) for (const x of [3.2, 7.6]) ext([[s * x - .9, 9.6], [s * x + .9, 9], [s * x + .7, 15 - x * .3], [s * x - .7, 15.4 - x * .3]], .5, 0, 'ink', 0, 0, 9.2); });
}
/** HEŁMY 2: hełm z grzebieniem płomieni i ostrymi policzkami. */
function helmFloor() {
  ext([[-10, -6], [-18, -8], [-27, -17], [-19.4, -17.4], [-20.4, -29], [-12.4, -23.4], [-9.4, -38], [-3, -28.4], [2.4, -44], [7, -28.4], [14.6, -36], [14.4, -23.4], [23.4, -27], [20, -16.4], [27, -14], [18, -7], [10, -6]], 2, 1.6, 'red', 0, 0, 5, { t: 2.4 });
  ext([[-9, -12], [-12, -19], [-7, -18], [-4.6, -26], [-.6, -20.6], [2.4, -31], [5.4, -20.6], [10, -25], [10, -18], [13.4, -18], [9, -12]], 1, 1, 'gold', 0, 0, 9, { t: 1.4 });
  ext(mirror([[0, -17], [9.4, -15.4], [16, -8], [17.4, 4], [15, 17.6], [8.4, 22.6], [5, 12], [0, 9.6]]), 3, 3.4, 'steel', 0, 0, 3, { t: 4 });
  ext(mirror([[0, 8], [4, 5], [6.4, 11.4], [9, 22], [0, 20]]), 2, .4, 'ink', 0, 0, 1);
  eyes([[2.6, 3.6], [4, .6], [14.6, -5], [13.8, 1.4], [9, 5]], 'ink', 10);
  eyes([[5, 2.8], [5.8, 1.4], [13, -2.4], [12, .6], [8.8, 3]], 'eye', 11);
  ext([[-3, -16.6], [3, -16.6], [3.4, -4], [2.4, 11.6], [0, 15], [-2.4, 11.6], [-3.4, -4]], 2, 1.2, 'gold', 0, 0, 10, { t: 1.8 });
}
/** HEŁMY 3: czarny hełm władcy – korona wkuta w żelazo, wielkie rogi ponad kafel, zębata krata. */
function helmBoss() {
  sides([[9, -8], [20, -6], [29.6, -11], [34, -21], [32, -32], [26, -41]], 7.2, 'horn', 2, .06);
  ext(mirror([[0, -18], [11, -16.6], [17.4, -9], [18.4, 5], [14.6, 16], [6, 23], [0, 24]]), 3, 3.6, 'grip', 0, 0, 6, { t: 4.4 });
  ext([[-16.4, -7.4], [-19, -25], [-10.4, -18.6], [0, -33], [10.4, -18.6], [19, -25], [16.4, -7.4], [0, -4.4]], 2, 1.5, 'gold', 0, 0, 12, { t: 2 });
  ext([[0, -20], [3.6, -14], [0, -8], [-3.6, -14]], .8, .5, 'eye', 0, 0, 16);
  eyes([[2.6, 5.4], [4, 1.6], [15.4, -3.8], [14.4, 3.4], [9.4, 7]], 'eye', 14.4);
  same(() => { for (const x of [-7.6, 0, 7.6]) ext([[x - 2.2, 11], [x + 2.2, 11], [x * .9, 19.4 - Math.abs(x) * .2]], .8, .3, 'steel', 0, 0, 14.4); });
}
/** BESTIE 1: szponiasta łapa. */
function beastMini() {
  for (const [x0, y0, x1, y1, tx, ty] of [[-9, 6, -17, -1, -19.4, -17], [-4, 2, -6.4, -9, -6.6, -25], [4, 2, 6.4, -9, 6.6, -25], [9, 6, 17, -1, 19.4, -17]]) {
    horn([[x1, y1 - 3], [(x1 + tx) / 2 + Math.sign(x1) * 1.4, (y1 + ty) / 2], [tx - Math.sign(x1) * 1.6, ty]], 4, 'bone', 8, .06);
    horn([[x0, y0], [(x0 + x1) / 2, (y0 + y1) / 2], [x1, y1]], 5.6, 'skin', 3, .95);
  }
  ext(null, 2, 4, 'skin', 0, 0, 2, { t: 5, shape: curve(mirror([[0, 2], [8, 2], [13.4, 7], [12.6, 15], [7, 20], [0, 20.6]])) });
  ext(null, .6, 1, 'leather', 0, 0, 10, { t: 1.2, shape: curve(mirror([[0, 4.4], [5, 6], [7.4, 11], [4.4, 14.4], [0, 13.4]])) });
}
/** BESTIE 2: łeb byka z kółkiem w nosie. */
function beastFloor() {
  sides([[8, -10], [19, -9], [27.4, -13], [30.6, -21.4], [26, -30]], 6.8, 'horn', 1, .06);
  for (const s of [-1, 1]) ext([[s * 12, -5], [s * 22, -5], [s * 24, -1], [s * 17, 3.4], [s * 11, 1]], 2, 1.4, 'skin', 0, 0, 1);
  ext(mirror([[0, -17], [9.6, -16], [15, -9], [14, 1], [11, 8], [0, 12]]), 3, 3.6, 'skin', 0, 0, 4, { t: 4 });
  ext(null, 3, 3, 'cloth', 0, 0, 6, { t: 4, shape: curve(mirror([[0, 3.6], [8, 4.6], [12.4, 10], [10, 17], [0, 19]])) });
  eyes([[3, -1.6], [12.4, -8.4], [12, -2], [7.4, 1]], 'glow', 11.4);
  eyes([[3, 11.4], [5, 8], [8.6, 9], [7.4, 12.6]], 'ink', 13);
  tor(5, 1.9, 'gold', 0, 17.2, 14, { cast: false });
}
/** BESTIE 3: wielka paszcza na cały kafel – kły ponad ramą, ślepia i rogi u góry. */
function beastBoss() {
  sides([[14, -22], [24, -23.4], [31, -30], [30, -40], [25, -46]], 6.4, 'horn', -1, .06);
  ext(mirror([[0, -25], [13, -29], [26, -25], [34, -12], [35, 6], [28, 20], [15, 26], [0, 27]]), 2, 4, 'skin', 0, 0, 1, { t: 5 });
  eyes([[4.6, -12.6], [8, -17.4], [23, -23.4], [22, -15], [14, -11.4]], 'ink', 8);
  eyes([[8.6, -13.6], [11, -16.6], [21, -20.6], [19.6, -15.2], [14, -13]], 'gold', 9);
  ext(mirror([[0, -5], [10, -6.4], [22, -10], [29, -6], [28.4, 7], [21, 17], [10, 21], [0, 21.6]]), .6, .6, 'ink', 0, 0, 8);
  ext(null, .6, 1.6, 'eye', 0, 0, 8.8, { shape: curve(mirror([[0, 9.4], [7, 10], [12, 14], [9, 18.4], [0, 19]])) });
  for (const [x, w, l] of [[0, 3.4, 9], [8.6, 3.6, 11], [19.4, 5, 20]]) for (const s of x ? [-1, 1] : [1]) fang(s * x, -7.4 - x * .1, w, l, 11);
  for (const [x, l] of [[4.6, 9], [13, 12]]) for (const s of [-1, 1]) ext([[s * x - 3.4, 22.6 - x * .2], [s * x + 3.4, 22.6 - x * .3], [s * x + 1.6, 22 - l * .6], [s * x, 22 - l], [s * x - 1.6, 22 - l * .6]], 1, .8, 'bone', 0, 0, 10, { t: 1.4 });
}
/** CIENIE 1: czarny diablik z jednym wielkim okiem. */
const slit = (x, y, k, z) => { ext(null, .8, .6, 'eye', x, y, z, { shape: curve([[-9 * k, 0], [-4.6 * k, -5.4 * k], [0, -6.8 * k], [4.6 * k, -5.4 * k], [9 * k, 0], [4.6 * k, 5.4 * k], [0, 6.8 * k], [-4.6 * k, 5.4 * k]]) }); ext([[0, -6 * k], [2.1 * k, 0], [0, 6 * k], [-2.1 * k, 0]], .5, .1, 'ink', x, y, z + 1.6); };
function shadeMini() {
  sides([[8, -8], [14.6, -10], [18, -15.4], [16.4, -23]], 5, 'horn', 0, .08);
  ext(null, 3, 3.4, 'fur', 0, 0, 2, { t: 4, shape: curve(mirror([[0, -14.6], [11, -13], [17.4, -4.4], [16.4, 8], [9.6, 17], [0, 20]])) });
  slit(0, 1.4, 1.36, 9.4);
}
/** CIENIE 2: ten sam czarny łeb, większy, dwoje ślepi i zębaty uśmiech. */
function shadeFloor() {
  sides([[10, -8], [21, -7], [29, -12], [31.4, -21], [27, -30]], 6.8, 'horn', 5, .06);
  const n = meshes.length;                                                   // łeb przed rogami, rogi przed nitami ramy
  ext(null, 3, 3.4, 'fur', 0, 0, 2, { t: 4, shape: curve(mirror([[0, -15], [11, -15.4], [19, -7], [19, 6], [12, 17.4], [0, 22]])) });
  eyes([[2.6, 2], [6, -3.4], [16.4, -8.4], [15.6, .4], [9, 4.4]], 'eye', 9.4);
  same(() => { for (const x of [-9.4, -3.2, 3.2, 9.4]) { const q = Math.abs(x) > 5; fang(x, q ? 8.4 : 9.4, q ? 2.6 : 2.4, q ? 8 : 5.4, 9.4); } });
  for (const m of meshes.slice(n)) m.position.z += 6;
}
/** CIENIE 3: władca – troje oczu, złota korona i rogi ponad kaflem. */
function shadeBoss() {
  sides([[10, -8], [22, -6], [31, -11.4], [35, -22], [32.6, -33], [27, -42]], 7.2, 'horn', 5, .06);
  const n = meshes.length;                                                   // łeb przed rogami, rogi przed nitami ramy
  ext(null, 3, 3.4, 'fur', 0, 0, 2, { t: 4, shape: curve(mirror([[0, -19], [13, -18], [21, -8], [20.6, 7], [13, 19], [0, 24]])) });
  ext([[-14.6, -15], [-18.4, -33], [-8.6, -25.4], [0, -40], [8.6, -25.4], [18.4, -33], [14.6, -15], [0, -11.6]], 2, 1.5, 'gold', 0, 0, 9, { t: 2 });
  slit(0, -5.6, .74, 9.6);
  eyes([[2.6, 7], [6, 2], [17.4, -3.4], [16.6, 5], [9.6, 9]], 'eye', 9.4);
  same(() => { for (const x of [-9.4, -3.2, 3.2, 9.4]) { const q = Math.abs(x) > 5; fang(x, q ? 12.0 : 13.0, q ? 2.6 : 2.4, q ? 8 : 5.4, 9.4); } });
  for (const m of meshes.slice(n)) m.position.z += 6;
}
const BOSSES = { mini_boss_skull: [1.6, .94, skullMini], floor_boss_skull: [1, 1.04, skullFloor], boss_skull: [0, 1.02, skullBoss],
  mini_boss_helm: [1.4, .94, helmMini], floor_boss_helm: [2, 1, helmFloor], boss_helm: [0, 1.02, helmBoss],
  mini_boss_beast: [2.6, .9, beastMini], floor_boss_beast: [1, 1.04, beastFloor], boss_beast: [1, 1, beastBoss],
  mini_boss_shade: [1.8, .94, shadeMini], floor_boss_shade: [1, 1.02, shadeFloor], boss_shade: [0, 1.02, shadeBoss] };
// ---------------------------------------------------------------- złożenie
const GAP = .82, MY = 47.75;                                           // okienko mniejsze od listwy: widoczny odstęp dookoła
function windowed(w, boss) {
  const x0 = 0, x1 = w, y0 = 18, y1 = 73.5;
  frame(x0, y0, x1, y1, 8, 5, 6, 'iron', 0, 1.2);
  if (boss) frame(x0 + 3.2, y0 + 3.2, x1 - 3.2, y1 - 3.2, 7, 1.7, 1.4, 'red', 6.4, .4);
  box(x0 + 3, y0 + 3, x1 - 3, y1 - 3, .4, 'recess', 0);
  ext(oct(x0 + 6, y0 + 6, x1 - 6, y1 - 6, 6), 1, 1, 'enamel', 0, 0, .6);
  part += 1; keep = true; frame(x0 + 8.2, y0 + 8.2, x1 - 8.2, y1 - 8.2, 5, .8, .1, 'line', 2.5, 0); keep = false;
  for (const [x, y] of [[x0 + 4.4, y0 + 4.4], [x1 - 4.4, y0 + 4.4], [x0 + 4.4, y1 - 4.4], [x1 - 4.4, y1 - 4.4]]) rivet(x, y, boss ? 9 : 7.4);
}
const mid = 45.8;
if (kind === 'link') { rail(0, W); rivet(6, 28); rivet(6, 64); box(4.8, 34, 7.2, 58, 1.4, 'rail', .6); }
else if (kind.startsWith('cap')) {
  const f = kind === 'cap_l' ? (x) => x : (x) => W - x, q = (a, b) => [Math.min(f(a), f(b)), Math.max(f(a), f(b))];
  rail(...q(12, 24));                                                        // czyste zakończenie: gładka ścięta płyta
  const plate = (x, y0, y1, c, e) => [[e, y0], [x + c, y0], [x, y0 + c], [x, y1 - c], [x + c, y1], [e, y1]].map(([a, b]) => [f(a), b]);
  ext(plate(3, TOP - 1.5, END + 1, 7, 21), 5, 1.4, 'iron', 0, 0, 0, { seg: 3 });
  ext(plate(6.4, TOP + 2, END - 2.5, 5.6, 17.6), .4, .3, 'rail', 0, 0, 6.2);
} else if (kind === 'here') {
  ext([[14, 3.4], [24.2, 13.2], [19.6, 13.2], [19.6, 20], [8.4, 20], [8.4, 13.2], [3.8, 13.2]], 3, 1.6, 'red', 0, 0, 0, { seg: 3 });
  ext([[14, 5.8], [20.4, 12], [17.2, 12], [14, 8.8], [10.8, 12], [7.6, 12]], .4, .2, 'bone', 0, 0, 5);
  ext(oct(5, 14.8, 23, 20.8, 2), 3, 1, 'iron', 0, 0, 3);
  for (const x of [8.6, 19.4]) rivet(x, 17.8, 7.4);
  ball(1.9, 'bone', 14, 17.8, 7.4);
} else {
  const old = new Set(scene.children);
  windowed(W, W === 80);
  if (kind === 'battle') at(W / 2, mid + 1.4, .95, () => { sword(.82, 0); sword(-.82, 5); });
  if (kind === 'mini_boss') at(W / 2, mid + 1.4, .94, imp);
  if (kind === 'floor_boss') at(W / 2, mid - .2, 1.06, ram);
  if (kind === 'boss') at(W / 2, mid + 1, 1.06, king);
  if (BOSSES[kind]) at(W / 2, mid + BOSSES[kind][0], BOSSES[kind][1], BOSSES[kind][2]);
  if (kind === 'shop') at(W / 2 - 1, mid + .4, .92, sack);
  if (kind === 'event') at(W / 2, mid - .2, .9, briefcase);
  if (kind === 'portal') at(W / 2, mid + 1.8, .9, portal);
  if (kind === 'mystery') at(W / 2, mid + 2.2, .77, mystery);
  if (kind === 'crystal') at(W / 2, mid + 2, .9, crystal);
  if (kind === 'gift_palm') at(W / 2 - 1.15, mid - 1.7, .88, giftPalm);
  if (kind === 'gift_parcel') at(W / 2, mid - .8, .86, giftParcel);
  if (kind === 'gift_flame') at(W / 2 - 1.5, mid - .4, .86, giftFlame);
  if (kind === 'wager') at(W / 2 - 2.2, mid + 1.4, .9, wager);
  if (kind === 'wager_coin') at(W / 2 - 1.6, mid + 4.2, .88, wagerCoin);
  if (kind === 'good_horseshoe') at(W / 2, mid + .6, .92, goodHorseshoe);
  if (kind === 'good_clover') at(W / 2, mid + .6, .9, goodClover);
  if (kind === 'good_halo') at(W / 2, mid + .2, .88, goodHalo);
  if (kind === 'bad_warning') at(W / 2, mid + 1.4, .84, badWarning);
  if (kind === 'bad_skull') at(W / 2, mid + 1.4, .92, badSkull);
  if (kind === 'bad_seal') at(W / 2, mid + .6, .9, badSeal);
  if (kind === 'bad_claw') at(W / 2, mid + .8, .88, badClaw);
  if (kind === 'bad_gear') at(W / 2, mid + .6, .9, badGear);
  if (kind === 'bad_hourglass') at(W / 2, mid + .2, .84, badHourglass);
  if (kind === 'bad_eye') at(W / 2, mid + .4, .9, badEye);
  if (kind === 'bad_candle') at(W / 2 - 1.4, mid + 4.2, .9, badCandle);
  if (kind === 'bad_horseshoe') at(W / 2, mid + .8, .9, badHorseshoe);
  if (kind === 'bad_raven') at(W / 2, mid + .4, .88, badRaven);
  if (kind === 'bad_cat') at(W / 2, mid + 2.6, .94, badCat);
  if (kind === 'regroup') at(W / 2, mid + .8, .84, regroup);
  if (kind.startsWith('event_')) at(W / 2, mid + 2.4, .86, () => firmDoor(kind === 'event_sulphur'));
  const g = new T.Group();
  for (const m of scene.children.filter((q) => !old.has(q))) g.add(m);
  g.scale.set(GAP, GAP, 1); g.position.set(W / 2 * (1 - GAP), -MY * (1 - GAP), 0); scene.add(g);
  rail(0, W);
}
const cam = new T.OrthographicCamera(-W / 2, W / 2, HH / 2, -HH / 2, 1, 600);
cam.position.set(W / 2, -HH / 2, 300); cam.lookAt(W / 2, -HH / 2, 0);
const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.setSize(W * S, HH * S); rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const shot = () => { rd.render(scene, cam); return rd.domElement.toDataURL('image/png'); };
const out = {};
for (const m of meshes) m.material = new T.ShaderMaterial({ side: T.DoubleSide,
  uniforms: { a: { value: new T.Vector3(m.userData.mat / 255, m.userData.part / 255, m.userData.sym) } },
  vertexShader: 'void main(){ gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: 'uniform vec3 a; void main(){ gl_FragColor=vec4(a,1.); }' });
out.id = shot();
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
for (const m of meshes) m.material = white;
const key = new T.DirectionalLight(0xffffff, 2.4);
key.position.set(W / 2 - 95, 85, 190); key.target.position.set(W / 2, -HH / 2, 0); key.castShadow = true;
key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .25; key.shadow.radius = 2;
Object.assign(key.shadow.camera, { left: -70, right: 70, top: 70, bottom: -70, near: 10, far: 500 });
scene.add(new T.HemisphereLight(0xffffff, 0x333333, .8), key, key.target);
out.lit = shot();
window.out = out; window.ready = true;
