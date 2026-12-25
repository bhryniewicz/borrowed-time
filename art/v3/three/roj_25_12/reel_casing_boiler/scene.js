// Obudowa automatu jako kocioł parowy. 1 jednostka = 1 px panelu 519×1080, y w dół jak w grze (Y() odwraca).
// Klatki 0–7 = uruchomienie; 0 = stan spokojny, 7 = stan bitewny. Przebiegi: id (materiał, bryła, głębokość), lit (światło).
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 2, W = 520, H = 1080;               // S próbek na px; komórka = 2 px, więc 4×4 próbki
const M = { iron: 1, brass: 2, red: 3, stone: 4, face: 5, ink: 6, zone: 7, dark: 8, cloth: 9, ember: 10, fluid: 11, bone: 12, cross: 13, plate: 14, needle: 15 };
const CX = 259, PI = Math.PI;
// klatka: obrót koła, ciśnienie (wskazówki), żar, wysunięcie pancerza, gniazdo pierścienia
export const F = [
  { w: 0, p: .12, h: .12, a: 0, seat: 0 }, { w: 6, p: .2, h: .3, a: 0, seat: 0 }, { w: 22, p: .34, h: .5, a: 0, seat: 0 }, { w: 48, p: .5, h: .66, a: 0, seat: 0 },
  { w: 84, p: .64, h: .8, a: .35, seat: 1 }, { w: 128, p: .76, h: .9, a: .75, seat: 1 }, { w: 176, p: .9, h: 1, a: 1.06, seat: 1 }, { w: 228, p: .86, h: 1, a: 1, seat: 1 }];
let scene, meshes, part;
function add(geo, mat, x, y, z, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, -y, z);
  if (o.r) m.rotation.set(...o.r);
  if (o.s) m.scale.set(...o.s);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part };
  m.castShadow = m.receiveShadow = !o.flat;
  scene.add(m); meshes.push(m);
  return m;
}
/** Klocek z fazą: x0,y0,x1,y1 w px panelu, przód na z. */
function block(x0, y0, x1, y1, mat, z, d = 14, b = 2, o = {}) {
  const s = new T.Shape(), w = x1 - x0 - 2 * b, h = y1 - y0 - 2 * b;
  s.moveTo(-w / 2, -h / 2); s.lineTo(w / 2, -h / 2); s.lineTo(w / 2, h / 2); s.lineTo(-w / 2, h / 2);
  return add(new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: b > 0, bevelSize: b, bevelThickness: b, bevelSegments: 1 }), mat, (x0 + x1) / 2, (y0 + y1) / 2, z - d, o);
}
const poly = (pts, d, mat, z, o = {}) => {
  const s = new T.Shape(); pts.forEach(([x, y], i) => (i ? s.lineTo(x, -y) : s.moveTo(x, -y)));
  for (const h of o.holes || []) { const p = new T.Path(); h.forEach(([x, y], i) => (i ? p.lineTo(x, -y) : p.moveTo(x, -y))); s.holes.push(p); }
  const b = o.b ?? 2;
  return add(new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: b > 0, bevelSize: b, bevelThickness: b, bevelSegments: 1, bevelOffset: -b }), mat, 0, 0, z - d, o);
};
const cylY = (r, y0, y1, mat, x, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, y1 - y0, 40), mat, x, (y0 + y1) / 2, z, o);
const cylX = (r, x0, x1, mat, y, z, o = {}) => add(new T.CylinderGeometry(r, r, x1 - x0, 40), mat, (x0 + x1) / 2, y, z, { ...o, r: [0, 0, PI / 2] });
const disc = (r, d, mat, x, y, z, o = {}) => add(new T.CylinderGeometry(o.top ?? r, r, d, o.seg || 48), mat, x, y, z, { ...o, r: [PI / 2, 0, 0] });
const tor = (R, r, mat, x, y, z, o) => add(new T.TorusGeometry(R, r, 14, 80), mat, x, y, z, o);
const rivets = (l, z, r = 3.4, mat = 'iron') => l.forEach(([x, y], i) => add(new T.SphereGeometry(r, 14, 10), mat, x, y, z + 3, { same: i > 0 }));
const line = (x0, y0, x1, y1, n) => Array.from({ length: n }, (_, i) => [x0 + (x1 - x0) * i / (n - 1), y0 + (y1 - y0) * i / (n - 1)]);
/** Rura po punktach [x,y,z] z kolankami. */
function pipe(pts, r, mat = 'iron', bend = 16) {
  const v = pts.map((p) => new T.Vector3(p[0], -p[1], p[2])), c = new T.CurvePath();
  let a = v[0];
  for (let i = 1; i < v.length; i++) {
    if (i === v.length - 1) { c.add(new T.LineCurve3(a, v[i])); break; }
    const u = v[i].clone().add(a.clone().sub(v[i]).setLength(bend)), w = v[i].clone().add(v[i + 1].clone().sub(v[i]).setLength(bend));
    c.add(new T.LineCurve3(a, u)); c.add(new T.QuadraticBezierCurve3(u, v[i], w)); a = w;
  }
  add(new T.TubeGeometry(c, 140, r, 16), mat, 0, 0, 0);
}
const collarY = (x, y, r, z, mat = 'iron', h = 9) => { cylY(r, y - h / 2, y + h / 2, mat, x, z); };

function gauge(x, y, R, p, z) {
  const pr = [[R - 7, -6], [R - 7, 4], [R - 4, 8], [R - 1, 6], [R, 0], [R, -8]];
  const g = new T.LatheGeometry(pr.map((q) => new T.Vector2(...q)).reverse(), 72); g.rotateX(PI / 2);
  add(g, 'iron', x, y, z);
  tor(R - 6.5, 1.8, 'brass', x, y, z + 7);
  disc(R - 6, 4, 'face', x, y, z, { seg: 72 });
  add(new T.RingGeometry(R - 17, R - 9, 40, 1, -PI / 4, PI * .3 + PI / 4 * .2), 'zone', x, y, z + 3, { flat: true });
  for (let i = 0; i <= 8; i++) {
    const a = (-135 + 270 * i / 8) * PI / 180, L = i % 2 ? 4 : 7, q = R - 9 - L / 2;
    add(new T.BoxGeometry(2, L, .6), 'ink', x + Math.sin(a) * q, y - Math.cos(a) * q, z + 4, { r: [0, 0, -a], same: i > 0, flat: true });
  }
  const a = (-135 + 270 * p) * PI / 180, L = R - 12;
  add(new T.BoxGeometry(3.6, L + 6, 1), 'needle', x + Math.sin(a) * (L / 2 - 3), y - Math.cos(a) * (L / 2 - 3), z + 6, { r: [0, 0, -a], flat: true });
  disc(4.5, 3, 'brass', x, y, z + 8, { seg: 20 });
}
/** Proporzec z krzyżem; brzeg postrzępiony, fałdy z sinusów. */
function banner(x, y, w, h, z) {
  cylX(4, x - w / 2 - 7, x + w / 2 + 7, 'iron', y, z + 6);
  for (const d of [-1, 1]) add(new T.SphereGeometry(5.5, 16, 12), 'brass', x + d * (w / 2 + 8), y, z + 6);
  const n = 48, m = 60, g = new T.PlaneGeometry(1, 1, n, m), q = g.attributes.position;
  for (let i = 0; i < q.count; i++) {
    const u = q.getX(i) + .5, v = .5 - q.getY(i), t = Math.abs(u - .5) * 2;
    const tooth = 7 * Math.abs(((u * 5 + .5) % 1) * 2 - 1);
    const len = h * (1 - .26 * t) - tooth;
    q.setXYZ(i, (u - .5) * w * (1 - .06 * v), -v * len, 4.5 * Math.sin(u * 15 + v * 1.6) * (.35 + v) + 5 * Math.cos((u - .5) * PI));
  }
  g.computeVertexNormals();
  add(g, 'cloth', x, y, z);
  const k = w / 50, cy = y + h * .42, L = [[-3, -20], [3, -20], [3, -6], [13, -6], [13, 0], [3, 0], [3, 20], [-3, 20], [-3, 0], [-13, 0], [-13, -6], [-3, -6]];
  poly(L.map(([a, b]) => [x + a * k, cy + b * k]), 1, 'cross', z + 17, { b: 0, flat: true });
}
/** Szkło wodowskazu z żarem. */
function tube(x, y0, y1, r, z) {
  cylY(r - 3, y0 + 8, y1 - 8, 'fluid', x, z, { flat: true });
  for (const y of [y0 + 5, y1 - 5]) { cylY(r + 3, y - 5, y + 5, 'iron', x, z); }
  for (const d of [-1, 1]) cylY(1.8, y0 + 8, y1 - 8, 'brass', x + d * (r + .5), z + 3, { same: d > 0 });
}
const arch = (hw, top, base, n = 20) => {     // ostrołuk
  const p = [], h = base - top, k = .42 * h, R = ((hw * hw) + (h - k) ** 2) / (2 * hw), y0 = base - k;
  p.push([CX - hw, base]);
  for (let i = 0; i <= n; i++) { const y = y0 - (y0 - top) * i / n; p.push([CX - hw + R - Math.sqrt(R * R - (y0 - y) ** 2), y]); }
  for (let i = p.length - 2; i >= 0; i--) p.push([2 * CX - p[i][0], p[i][1]]);
  return p;
};
function horn(d, a) {                          // róg z żelaza, wysuwa się z kopuły (a = 0..1)
  if (a <= 0) return;
  const pts = [[140, 88], [104, 74], [80, 48], [84, 8]].map(([x, y]) => new T.Vector3(x + 60 * (1 - a), -(y + 60 * (1 - a)), 0));
  const c = new T.CatmullRomCurve3(pts), n = 70, g = new T.TubeGeometry(c, n, 1, 18), q = g.attributes.position, v = new T.Vector3();
  for (let i = 0; i <= n; i++) {
    const o = c.getPointAt(i / n), t = i / n, r = 17 * (1 - t) ** .72 + 1 + (t < .55 && i % 8 < 2 ? 2 : 0);
    for (let j = 0; j <= 18; j++) { const k = i * 19 + j; v.fromBufferAttribute(q, k).sub(o).multiplyScalar(r).add(o); q.setXYZ(k, d < 0 ? v.x : 2 * CX - v.x, v.y, v.z); }
  }
  if (d > 0) { const x = g.index.array; for (let i = 0; i < x.length; i += 3) [x[i], x[i + 1]] = [x[i + 1], x[i]]; }
  g.computeVertexNormals();
  add(g, 'bone', 0, 0, 30);
}
function build(f) {
  const { w, p, a, seat } = f;
  // --- mur za kotłem: duże bloki
  block(-10, -10, 530, 1090, 'stone', -160, 4, 0);
  for (let r = 0; r < 16; r++) for (const c of [0, 1]) {
    const y = r * 70 - 20, j = (r % 2) * 16 - 10;
    block(c ? 440 + j : -20, y + 2, c ? 540 : 62 + j, y + 68, 'stone', -146, 10, 3);
  }
  // --- kocioł: płaszcz i kopuła spłaszczone w z
  cylY(206, 185, 905, 'plate', CX, -118, { s: [1, 1, .5] });
  add(new T.SphereGeometry(206, 72, 40, 0, PI * 2, 0, PI / 2), 'plate', CX, 188, -118, { s: [1, .73, .5] });
  // szwy kopuły
  for (const d of [-1, 1]) { const l = []; for (let i = 0; i < 9; i++) { const t = .22 + i * .115; l.push([CX + d * 188 * Math.sin(t * PI / 2), 188 - 136 * Math.cos(t * PI / 2)]); } rivets(l, -28, 3.2); }
  // --- komin z kołnierzem i gwizdek
  cylY(37, 6, 70, 'iron', CX, -40); cylY(52, 5, 13, 'iron', CX, -40); cylY(44, 13, 19, 'iron', CX, -40, { top: 50 }); cylY(41, 25, 32, 'red', CX, -40);
  cylY(5, 24, 60, 'iron', 334, -20); cylY(11, 40, 45, 'brass', 334, -16); cylY(9, 14, 36, 'brass', 334, -16); add(new T.SphereGeometry(9, 24, 14), 'brass', 334, 14, -16, { same: true });
  cylY(2.4, 0, 14, 'iron', 334, -16); cylY(10, 36, 39, 'ink', 334, -17);
  // --- nisza kaptura: ostrołuk w kopule
  poly(arch(110, 36, 212), 22, 'iron', 6, { holes: [arch(90, 54, 200)], b: 3 });
  poly(arch(92, 52, 200), 1, 'dark', -12, { b: 0, flat: true });
  { const l = arch(100, 45, 192, 14); rivets(l.filter((_, i) => i % 2 === 1 && Math.abs(i - 15) > 1), 7, 3.6, 'brass'); }
  poly([[CX - 13, 38], [CX, 26], [CX + 13, 38], [CX + 10, 54], [CX, 63], [CX - 10, 54]], 8, 'red', 16, { b: 3 });
  // --- manometry po bokach kopuły
  pipe([[62, 210, -20], [62, 160, -20]], 9); pipe([[456, 210, -20], [456, 160, -20]], 9);
  gauge(62, 132, 41, p, 10); gauge(456, 132, 41, Math.max(.04, p - .1), 10);
  horn(-1, a); horn(1, a);
  // --- parapet pod kapturem
  block(150, 196, 368, 206, 'iron', 10, 14, 3);
  // --- obręcz wokół pasa pierścienia (pas x 67–451, y 206–618 zostaje gładki)
  block(56, 206, 66, 620, 'iron', 0, 30, 3); block(452, 206, 462, 620, 'iron', 0, 30, 3);
  rivets([...line(61, 216, 61, 610, 18), ...line(457, 216, 457, 610, 18)], 0, 3);
  if (!seat) {                                 // spokój: żelazna rama okna z czerwoną emalią
    const o = [[94, 213], [424, 213], [424, 591], [94, 591]], h = [[108, 226], [410, 226], [410, 578], [108, 578]];
    poly(o, 10, 'iron', -4, { holes: [h], b: 3 });
    rivets([[101, 220], [417, 220], [101, 584], [417, 584], [101, 340], [101, 464], [417, 340], [417, 464]], -3, 3, 'brass');
    for (const y of [342, 466]) for (const [a0, a1] of [[68, 92], [426, 450]]) { block(a0, y - 5, a1, y + 5, 'iron', -10, 4, 1); rivets(line(a0 + 6, y, a1 - 6, y, 2), -11, 2.6); }
  } else {                                     // walka: gołe gniazdo pod pierścień, tylko cienki rant okna
    // płaszcz kotła zostaje pusty: tu siada pierścień 6 komór
    poly([[104, 222], [414, 222], [414, 582], [104, 582]], 4, 'iron', -8, { holes: [[[108, 226], [410, 226], [410, 578], [108, 578]]], b: 1 });
  }
  // --- boki: proporce, rury, wodowskaz
  pipe([[14, 200, -60], [14, 620, -60]], 9); pipe([[505, 200, -60], [505, 620, -60]], 9);
  for (const [x, y] of [[14, 432], [14, 590], [505, 440], [505, 610]]) collarY(x, y, 13, -60);
  banner(33, 210, 40, 196, 8); banner(486, 210, 40, 158, 8);
  tube(33, 440, 580, 13, 0);
  // --- łoże wajchy: ta sama oś (463, 517)
  block(454, 492, 484, 592, 'iron', 12, 24, 3); cylX(26, 470, 490, 'iron', 542, 4); cylX(20, 486, 500, 'brass', 542, 4); cylX(9, 498, 514, 'iron', 542, 4);
  rivets([[461, 500], [461, 584], [476, 500], [476, 584]], 13, 2.6);
  // --- czerwone obręcze kotła i tabliczka czasu
  for (const [y0, y1] of [[624, 638], [672, 688]]) { block(52, y0, 466, y1, 'red', -4, 14, 3); }
  rivets([...line(64, 631, 148, 631, 5), ...line(370, 631, 454, 631, 5), ...line(64, 680, 454, 680, 15)], -3, 2.8, 'brass');
  poly([[154, 604], [364, 604], [364, 680], [154, 680]], 12, 'iron', 12, { holes: [[[170, 618], [350, 618], [350, 666], [170, 666]]], b: 4 });
  rivets([[162, 612], [356, 612], [162, 672], [356, 672]], 13, 3, 'brass');
  // --- skrzynia walut
  poly([[96, 684], [422, 684], [422, 816], [96, 816]], 14, 'iron', 10, { holes: [[[112, 698], [408, 698], [408, 802], [112, 802]]], b: 4 });
  rivets([[104, 692], [414, 692], [104, 808], [414, 808], [104, 750], [414, 750]], 11, 3.2, 'brass');
  // --- dolne proporce i rury za nimi
  pipe([[10, 620, -70], [10, 940, -70]], 9); pipe([[508, 620, -70], [508, 940, -70]], 9);
  for (const x of [10, 508]) for (const y of [700, 850]) collarY(x, y, 13, -70);
  banner(60, 652, 58, 212, 4); banner(458, 652, 58, 212, 4);
  // --- palenisko: rama drzwi zakładek, ruszt, żar
  poly([[104, 818], [418, 818], [418, 976], [104, 976]], 14, 'iron', 8, { holes: [[[130, 828], [392, 828], [392, 962], [130, 962]]], b: 4 });
  rivets([...line(117, 836, 117, 956, 5), ...line(405, 836, 405, 956, 5)], 9, 3.2);
  block(-10, 900, 530, 1090, 'stone', -30, 20, 0);
  block(120, 982, 400, 1060, 'ember', -8, 2, 0, { flat: true });
  for (let i = 0; i < 12; i++) block(126 + i * 24, 978, 134 + i * 24, 1064, 'iron', 6, 8, 2, { same: i > 0 });
  block(100, 972, 420, 984, 'iron', 14, 18, 3); block(100, 1056, 420, 1068, 'iron', 14, 18, 3);
  block(-10, 1062, 530, 1090, 'iron', 20, 20, 4); rivets(line(16, 1072, 502, 1072, 19), 21, 3);
  // --- silnik: koło zamachowe z lewej, cylinder z prawej, korba i drąg
  const wx = 62, wy = 978, R = 66, an = w * PI / 180, cr = 26, kx = wx + Math.cos(an) * cr, ky = wy + Math.sin(an) * cr;
  tor(R, 7.5, 'iron', wx, wy, 30); tor(R - 9, 1.8, 'brass', wx, wy, 33);
  for (let i = 0; i < 6; i++) { const t = an + i * PI / 3; add(new T.BoxGeometry(R - 6, 8, 5), i ? 'iron' : 'red', wx + Math.cos(t) * (R / 2), wy + Math.sin(t) * (R / 2), 28, { r: [0, 0, -t], same: i > 1 }); }
  disc(15, 12, 'iron', wx, wy, 34); disc(7, 6, 'brass', wx, wy, 42);
  const px = kx + Math.sqrt(250 ** 2 - (1020 - ky) ** 2), dx = px - kx, dy = 1020 - ky;
  add(new T.BoxGeometry(250, 9, 5), 'iron', (kx + px) / 2, (ky + 1020) / 2, 50, { r: [0, 0, -Math.atan2(dy, dx)] });
  disc(8, 6, 'brass', kx, ky, 54, { seg: 24 }); disc(8, 6, 'brass', px, 1020, 54, { seg: 24 });
  cylX(5, px, 430, 'iron', 1020, 44);
  cylX(31, 398, 500, 'iron', 1016, 30); for (const x of [398, 442, 494]) cylX(36, x, x + 9, x === 442 ? 'red' : 'iron', 1016, 30);
  cylX(12, 386, 400, 'brass', 1016, 40);
  pipe([[452, 990, 20], [452, 930, 20], [510, 930, 10], [510, 860, -60]], 8);
  // --- pancerz bitewny: płyty z czerwoną emalią i kolcami poza pasem pierścienia
  if (a > 0) {
    const s = 60 * (1 - a);
    for (const d of [-1, 1]) {
      const X = (x) => (d < 0 ? x : 2 * CX - x), P = (l) => (d < 0 ? l : l.slice().reverse()).map(([x, y]) => [X(x - s), y]);
      poly(P([[2, 174], [30, 186], [66, 184], [66, 246], [42, 226], [10, 222]]), 14, 'red', 34, { b: 4 });
      rivets(P([[16, 192], [58, 194], [22, 212], [50, 214]]), 35, 3, 'brass');
      for (const [x, y] of [[8, 178], [28, 188]]) poly(P([[x - 7, y + 4], [x - 9, y - 26], [x + 8, y + 6]]), 6, 'bone', 32, { b: 2 });
      poly(P([[66, 588], [66, 646], [2, 658], [8, 622], [40, 612]]), 14, 'red', 34, { b: 4 });
      rivets(P([[56, 604], [56, 636], [20, 642], [20, 628]]), 35, 3, 'brass');
      poly(P([[8, 630], [-2, 600], [22, 622]]), 6, 'bone', 32, { b: 2 });
    }
  }
}
const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0); rd.setSize(W * S, H * S, false);
rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
window.api = {
  render(i, pass) {
    for (const m of meshes || []) m.geometry.dispose();
    scene = new T.Scene(); meshes = []; part = 0;
    const cam = new T.OrthographicCamera(0, W, 0, -H, 1, 900); cam.position.set(0, 0, 400);
    build(F[i]);
    if (pass === 'id') for (const m of meshes) m.material = new T.ShaderMaterial({ side: T.DoubleSide,
      uniforms: { a: { value: new T.Vector2((m.userData.mat + 16 * (m.userData.part >> 8)) / 255, (m.userData.part & 255) / 255) } },
      vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-300.)/280.;gl_Position=projectionMatrix*p;}',
      fragmentShader: 'uniform vec2 a;varying float d;void main(){gl_FragColor=vec4(a,1.-clamp(d,0.,1.),1.);}' });
    else {
      for (const m of meshes) m.material = white;
      const key = new T.DirectionalLight(0xffffff, 2.6), c = new T.Vector3(260, -540, 0);
      key.target.position.copy(c); key.position.copy(c).add(new T.Vector3(-330, 480, 420)); key.castShadow = true;
      key.shadow.mapSize.set(4096, 4096); key.shadow.normalBias = .8; key.shadow.intensity = .55;
      Object.assign(key.shadow.camera, { left: -650, right: 650, top: 650, bottom: -650, near: 10, far: 1600 });
      scene.add(new T.HemisphereLight(0xffffff, 0x222222, .6), key, key.target);
    }
    rd.render(scene, cam);
    return rd.domElement.toDataURL('image/png');
  },
};
window.ready = true;
