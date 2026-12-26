// Zaklęcie blood_rain (w grze: więcej monet za zabitych do końca fali). Bez deszczu i bez krwi: chmurka we wnęce
// ciemnieje, wyskakuje z niej moneta, leci nad stworami, uderza w posadzkę, a po fali na stworach odbija się znak nagrody
// (stalowa obręcz z monetą). 1 jednostka = 1 komórka taśmy (2 px), rzut równoległy, klatka = czysta funkcja numeru.
// Shader oddaje numery: R = ton (tabela w pack.py), G = bryła (≥ 128 bez obrysu), B = głębokość.
import * as THREE from 'three';

const MARK = ['V.......V', 'V.......V', 'VV.....VV', '.VVVVVVV.', '.VVVVVVV.', '.V..V..V.', '.V..V..V.', '.VVVVVVV.',
  '..VVVVV..', '..V.V.V..'];                            // rogata czaszka z ikony monety
const seg = (t, a, b) => Math.min(1, Math.max(0, (t - a) / (b - a)));
const lerp = (a, b, u) => a + (b - a) * u, out3 = (u) => 1 - (1 - u) ** 3;
const hash = (i, k = 0) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };
const V3 = (x, y, z) => new THREE.Vector3(x, y, z);

const md = new Uint8Array(17 * 17 * 4);
MARK.forEach((r, j) => [...r].forEach((c, i) => { md[((16 - (j + 3)) * 17 + i + 4) * 4] = c === 'V' ? 255 : 0; }));
const markTex = new THREE.DataTexture(md, 17, 17); markTex.needsUpdate = true;

const VERT = `varying vec3 q, k, rad, wn;
void main(){ q = position; k = normal; vec2 d = length(position.xy) > .001 ? normalize(position.xy) : vec2(0.);
  rad = (modelViewMatrix * vec4(d, 0., 0.)).xyz; wn = normalize(normalMatrix * normal);
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }`;
const DITHER = `
float bayer(vec2 c){ vec2 a = mod(c, 2.), b = mod(floor(c * .5), 2.);
  float f = a.x == a.y ? (a.x > .5 ? 1. : 0.) : (a.x > .5 ? 2. : 3.), g = b.x == b.y ? (b.x > .5 ? 1. : 0.) : (b.x > .5 ? 2. : 3.);
  return (f * 4. + g + .5) / 16.; }
void cut(float v){ if (v < 1. && bayer(floor(gl_FragCoord.xy / 5.)) >= v) discard; }`;
// kind 0: moneta; 1: rampa oświetlona tones[4] (stal, chmura); 2: płaski ton tones.x
const FRAG = `uniform float id, kind, mark, sweep, hot, vis; uniform vec4 tones; uniform sampler2D tex; varying vec3 q, k, rad, wn;
${DITHER}
void main(){ cut(vis); float t = tones.x;
  if (kind < .5) {
    float r = length(q.xy) * 8.35, lit = r > .01 ? (-rad.x + rad.y) / max(length(rad), .001) : 0.;
    t = 3.;
    if (abs(k.z) < .5) t = wn.x * -.7 + wn.y * .7 > .62 ? 3. : 2.;
    else {
      vec2 f = vec2(k.z > 0. ? q.x : -q.x, q.y); float g = (f.x - f.y * .8) - sweep; bool rim = r > 7.1;
      if (rim) t = lit > .75 ? 4. : (lit < -.35 ? 2. : 3.); else if (r > 6.1) t = lit > .5 ? 2. : 3.;
      if (abs(g) < .20) t = rim || abs(g) < .09 ? 5. : 4.;
      if (mark > .5 && texture2D(tex, (f * 8.35 + 8.5) / 17.).r > .5) t = 1.;
    }
    if (hot > .5) t = 5.;
  } else if (kind < 1.5) {
    float l = dot(normalize(wn), normalize(vec3(-.55, .72, .42))) + (bayer(floor(gl_FragCoord.xy / 5.)) - .5) * .22;
    t = l > .80 ? tones.w : l > .38 ? tones.z : l > -.12 ? tones.y : tones.x;
    if (hot > .5) t = 5.;
  }
  gl_FragColor = vec4(t / 255., id / 255., 1. - gl_FragCoord.z, 1.); }`;

let scene, n;
const STEEL = [6, 7, 8, 9], RED = [10, 11, 12, 12];
function put(geo, p, o = {}) {
  const soft = o.soft || (o.vis ?? 1) < 1, id = (++n % 120) + (soft ? 130 : 0);
  const m = new THREE.Mesh(geo, new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: FRAG, side: THREE.DoubleSide,
    uniforms: { id: { value: id }, kind: { value: o.kind ?? 2 }, mark: { value: o.mark ? 1 : 0 }, sweep: { value: o.sweep ?? 9 },
      hot: { value: o.hot ? 1 : 0 }, vis: { value: o.vis ?? 1 }, tex: { value: markTex },
      tones: { value: new THREE.Vector4(...(o.tones || [o.t || 12, 0, 0, 0])) } } }));
  m.position.set(...p);
  if (Array.isArray(o.r)) m.scale.set(...o.r); else m.scale.setScalar(o.r || 1);
  if (o.rot) m.rotation.set(...o.rot, 'YXZ');
  (o.to || scene).add(m);
  return m;
}
const COIN = new THREE.CylinderGeometry(1, 1, .34, 72, 1).rotateX(Math.PI / 2).toNonIndexed();
const BALL = new THREE.IcosahedronGeometry(1, 3), CHIP = new THREE.BoxGeometry(1, 1, 1).toNonIndexed();
const coin = (p, r, ang, o = {}) => put(COIN, p, { kind: 0, r, mark: 1, rot: [0, ang, 0],
  sweep: o.sweep ?? 2.6 * Math.sin(ang) * Math.sign(Math.cos(ang)), ...o });
/** Smuga: kulki wzdłuż listy punktów (0 = przy monecie), zwężają się i gasną: czerwień → ciemna czerwień → rozsiane komórki. */
function streak(pts, r, z = -20) {
  pts.forEach(([x, y], i) => {
    const u = i / pts.length;
    put(BALL, [x, y, z - i * .3], { soft: true, r: Math.max(.5, r * (1 - u) ** .8), t: u < .30 ? 12 : u < .62 ? 11 : 10, vis: u < .5 ? 1 : 1.25 - u });
    if (u < .55) put(BALL, [x, y - .3, z + 12 - i * .3], { soft: true, r: Math.max(.45, r * .38 * (1 - u / .55)), t: 9 });
  });
}
/** Iskra kreskowa: cienka bryła od środka na zewnątrz. */
function dash(x, y, a, len, w, o) {
  if (len < .6) return;
  const g = put(CHIP, [x + Math.cos(a) * len / 2, y + Math.sin(a) * len / 2, o.z ?? 30], { soft: true, r: [len, w, w], ...o });
  g.rotation.set(0, 0, a);
}

// --- cast: 64×96 komórek, środek wnęki w (0, 0) = komórka (32, 62) od góry; 9 klatek, moneta odrywa się w 6 ---------------
const LOBES = [[-8, -1, 5.2], [-3.6, 3, 6.3], [3, 3.6, 6.6], [8.4, -.4, 5.4], [0, -1.6, 6.6], [-5, -2.2, 5], [5, -2.4, 5]];
const CLOUD = [[4, 4, 5, 5], [7, 8, 9, 9], [6, 7, 8, 9], [6, 7, 8, 8], [13, 6, 7, 8], [13, 6, 7, 8], [6, 7, 8, 8], [6, 7, 7, 8], [6, 7, 7, 8]];
const COINY = [null, null, null, 6, 22, 40];              // lot monety w górę
function cast(i) {
  const swell = [.86, 1.02, 1.16, 1.26, 1.10, 1.06, 1, .9, .74][i], vis = [1, 1, 1, 1, 1, 1, .8, .5, .22][i];
  const shade = [.25, .5, .75, .8, .7, .55, .4, .2, 0][i];
  // cień we wnęce: łuk z rozsianych ciemnych komórek
  if (shade) {
    const s = new THREE.Shape(); s.moveTo(-14, -22); s.lineTo(14, -22); s.lineTo(14, 8); s.absarc(0, 8, 14, 0, Math.PI, false); s.lineTo(-14, -22);
    put(new THREE.ShapeGeometry(s, 24), [0, 0, -80], { soft: true, t: 13, vis: shade });
  }
  for (const [x, y, r] of LOBES)
    put(BALL, [x * swell, y * swell + 1, -r], { kind: 1, tones: CLOUD[i], r: r * swell, soft: vis < 1, vis });
  if (i === 1 || i === 2) {                               // żar w brzuchu chmury – zbiera się na wyrzut
    const w = i * 3.5;
    put(BALL, [0, -4, 10], { soft: true, t: 11, r: [w, w * .45, 1], vis: .6 });
  }
  if (COINY[i] != null) {
    const y = COINY[i];
    if (i > 3) streak(Array.from({ length: 16 }, (_, j) => [0, lerp(y, 8, j / 16)]), 3.4);
    coin([0, y, 40], 8.35 * [.8, 1, 1][i - 3], [1.1, 2.4, 3.5][i - 3], {});
  }
  if (i >= 3 && i <= 6) for (let j = 0; j < 9; j++) {      // odpryski chmury i iskry z wyskoku
    const a = Math.PI * (.08 + .84 * (j + hash(j) * .5) / 9), d = 12 + (i - 3) * (3 + hash(j, 1) * 4);
    dash(Math.cos(a) * d, 5 + Math.sin(a) * d, a, [4, 3.4, 2.4, 1][i - 3], j % 3 ? 1 : 1.5, { t: j % 3 ? 8 : 12, z: 30 });
  }
}

// --- fly: smuga leży na torze gry (krzywa jak w _tape.gd), klatka i pokazuje odcinek u = i/10 -------------------------------
const PATH = { a: [1697, 816], b: [1011, -12], c: [326, 440] };   // px ekranu; zgodne z params w fx_fragment.json
const bez = (u) => [0, 1].map((k) => ((1 - u) ** 2 * PATH.a[k] + 2 * u * (1 - u) * PATH.b[k] + u * u * PATH.c[k]) / 2);
function fly(i) {
  const u = (i + .5) / 10, p = bez(u), back = Math.min(.125, u), N = 46, off = [-44, 20];  // moneta w komórce (20, 60)
  const at = (v) => { const s = bez(v); return [off[0] + s[0] - p[0], off[1] - (s[1] - p[1])]; };
  streak(Array.from({ length: N }, (_, j) => at(u - back * j / N)), 4.6);
  for (let j = 0; j < 7; j++) {                           // stalowe drobiny odrywają się od smugi
    const w = ((i * .31 + j / 7) % 1), s = at(u - back * w), t = at(u - back * w - .004), a = Math.atan2(t[1] - s[1], t[0] - s[0]);
    const h = (hash(j, 4) - .5) * 16 * (.4 + w);
    dash(s[0] - Math.sin(a) * h, s[1] + Math.cos(a) * h, a, 4.5 * (1 - w) + .6, 1, { t: j % 2 ? 8 : 12, z: 0 });
  }
  coin([...off, 40], 8.35, i * Math.PI * .4 + .35, {});
}

// --- hit: fala wzdłuż linii stóp, 480×100 komórek; uderzenie monety z lewej w x = −216, posadzka y = 0 -----------------------
const X0 = -216, X1 = 226, SQ = .20;                      // SQ = skrót perspektywy posadzki
const FRONT = [0, .16, .36, .56, .74, .89, 1, 1, 1, 1];
function hit(i) {
  const fr = lerp(X0, X1, FRONT[i]), R = fr - X0, life = 1 - seg(i, 6, 9.6);
  // czoło fali: wycinki spłaszczonych pierścieni, stal z czerwonym rdzeniem
  if (i > 0) [[0, 5, 9, 9], [6, 4, 12, 2], [12, 5, 8, 0], [20, 3, 11, 1], [30, 3, 7, -1], [46, 2, 10, -2]].forEach(([back, w, t, z], j) => {
    const r = R - back; if (r < 8) return;
    const a = Math.min(1.2, 95 / r) * (1 - j * .07), v = j === 0 && i < 7 ? 1 : life * (1 - j * .09);
    const g = new THREE.RingGeometry(r - w, r, 90, 1, -a, 2 * a); g.scale(1, SQ, 1);
    put(g, [X0, 0, z * 2], { soft: true, t, vis: v });
  });
  // rysa w posadzce: czerwona linia za czołem, gaśnie od lewej
  for (let j = 0; j < 58; j++) {
    const u = j / 58, x = lerp(X0, X1, u); if (x > fr - 10) break;
    const age = seg(R - (x - X0), 0, 330) + seg(i, 5, 9) * .75; if (age >= .95) continue;
    const g = put(CHIP, [x, (hash(j, 2) - .5) * 5, 8], { soft: true, t: age < .3 ? 12 : age < .6 ? 11 : 10, r: [8.6, lerp(2.4, .8, age), 1], vis: 1.2 - age });
    g.rotation.z = (hash(j, 3) - .5) * .5;
  }
  // płyty posadzki podrzucone przez czoło i opadające
  for (let j = 0; j < 64; j++) {
    const x = lerp(X0 + 6, X1 - 4, (j + hash(j)) / 64), born = FRONT.findIndex((f) => lerp(X0, X1, f) >= x), t = i - born + hash(j, 5) * .6;
    if (born < 0 || i < born || t > 5) continue;
    const z = hash(j, 6) - .5, big = j % 4 === 0, h = (big ? 13 : 19) * (.5 + hash(j, 7)), y = h * (t * 1.05 - .215 * t * t) * .62 + z * 26;
    if (t > 1 && y < z * 26) continue;
    const s = big ? 4.2 + hash(j, 8) * 2.4 : 1.7 + hash(j, 8) * 1.3;
    put(CHIP, [x + t * (3 + hash(j, 9) * 5), y, 20 - z * 30], { kind: 1, tones: STEEL, r: [s * 1.5, s * .7, s], vis: t > 4 ? .5 : 1,
      rot: [t * (1 + hash(j, 10)), .5 + t * hash(j, 11), t * (hash(j, 12) - .5) * 2.5], soft: s < 2.2 });
  }
  // kurz tuż za czołem
  for (let j = 0; j < 40; j++) {
    const x = lerp(X0 + 4, X1 - 6, (j + hash(j, 13)) / 40), born = FRONT.findIndex((f) => lerp(X0, X1, f) >= x), t = i - born + .5;
    if (born < 0 || i < born || t > 4) continue;
    const r = (4 + hash(j, 14) * 4.5) * Math.sin(Math.PI * seg(t, -.6, 4.6));
    put(BALL, [x - t * 2, 2 + t * 3.2 + (hash(j, 15) - .5) * 14, -30], { kind: 1, tones: [6, 6, 7, 8], soft: true, r: [r * 1.35, r * .85, r], vis: .85 - t * .19 });
  }
  if (i < 4) {                                            // punkt uderzenia: moneta wbita w posadzkę, promienie
    for (let j = 0; j < 9; j++) {
      const a = Math.PI * (.05 + .9 * j / 8), d = [5, 11, 16, 20][i];
      dash(X0 + Math.cos(a) * d * .62, Math.sin(a) * d, a, [11, 11, 7, 3][i], j % 2 ? 1.2 : 2.2, { t: j % 2 ? 12 : 9, z: 40 });
    }
    if (i < 3) coin([X0, [4, 15, 20][i], 60], 8.35 * [1, 1, .8][i], [.2, 1.25, 2.2][i], { hot: i === 0, vis: i === 2 ? .5 : 1 });
  }
}

// --- mark / floor: stalowa obręcz z monetą spada na cel, odbija się, gaśnie; 11 klatek, uderzenie w 2 -----------------------
const HOOP = new THREE.TorusGeometry(1, .125, 10, 72), HALO = (r, w) => new THREE.RingGeometry(Math.max(.1, r - w), r, 72);
function badge(i, lying) {
  const s = [1.55, 1.3, .94, 1.08, 1, 1, 1, 1, 1, 1.02, 1.06][i], tilt = [.9, .5, 0, 0, 0, 0, 0, 0, 0, 0, 0][i];
  const vis = [.55, 1, 1, 1, 1, 1, 1, 1, .72, .42, .14][i], G = new THREE.Group();
  const R = 18 * s, hot = i === 2;
  scene.add(G); G.rotation.set(-tilt * (lying ? 0 : 1), tilt * .7, [.8, .35, 0, 0, 0, 0, 0, 0, 0, 0, 0][i]);
  G.position.set(0, lying ? 0 : [2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0][i], lying ? [14, 9, 0, 0, 0, 0, 0, 0, 0, 0, 0][i] : 0);
  const k = lying ? .12 : 1, o = { to: G, vis };
  put(HOOP, [0, 0, 0], { ...o, kind: 1, tones: STEEL, r: [R, R, R], hot });
  if (i > 0) put(HALO(R * .86, R * .055), [0, 0, -2 * k], { ...o, soft: true, t: i < 5 ? 12 : i < 8 ? 11 : 10 });
  for (let j = 0; j < 4; j++) {                           // cztery krótkie zęby do środka (bez szprych – inaczej czyta się jak koło zaworu) + nity na obręczy
    const a = Math.PI / 4 + j * Math.PI / 2, c = Math.cos(a), d = Math.sin(a), g = i > 1 ? 0 : 5 * s;
    const claw = put(CHIP, [c * (R * .84 + g), d * (R * .84 + g), 3 * k], { ...o, kind: 1, tones: STEEL, r: [R * .2, 4.2, 3], hot }); claw.rotation.z = a;
    const rv = put(CHIP, [c * (R + 1), d * (R + 1), 6 * k], { ...o, kind: 1, tones: STEEL, r: 5.4, hot }); rv.rotation.z = a;
  }
  if (i > 0) put(COIN, [0, 0, 12 * k], { kind: 0, r: 8.35 * [0, 1.3, 1, 1.12, 1, 1, 1, 1, 1, 1, 1][i] * (lying ? 1.1 : 1), mark: !hot, hot, vis, to: G,
    rot: [0, i === 1 ? 1.1 : 0, 0], sweep: i >= 4 && i <= 8 ? lerp(-1.6, 1.6, (i - 4) / 4) : 9 });
  if (i >= 2 && i <= 6) {                                 // odbicie: czerwony pierścień i krótkie promienie
    const u = seg(i, 1, 7), r = lerp(17, 31, out3(u));
    put(HALO(r, 4.6 * (1 - u) + .5), [0, 0, -30 * k], { soft: true, t: i < 4 ? 12 : i < 6 ? 11 : 10, vis: i < 5 ? 1 : .55 });
    if (i < 5) for (let j = 0; j < 12; j++) {
      const a = (j + .5) * Math.PI / 6;
      dash(Math.cos(a) * (r - 2), Math.sin(a) * (r - 2), a, [8, 5.5, 2.5][i - 2] * (j % 2 ? .6 : 1), 1.3, { t: j % 2 ? 9 : 8, z: -20 * k });
    }
  }
}
const mark = (i) => badge(i, false), floor = (i) => badge(i, true);

// [szerokość, wysokość, klatek, funkcja, kąt kamery z góry, środek kadru x, y] w komórkach
const TAPES = { cast: [64, 96, 9, cast, 0, 0, 14], fly: [128, 160, 10, fly, 0, 0, 0], hit: [480, 100, 10, hit, 0, 0, 20],
  mark: [64, 64, 11, mark, 0, 0, 0], floor: [96, 64, 11, floor, .95, 0, 6] };
const SS = 5, rr = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rr.setClearColor(0, 0);
rr.outputColorSpace = THREE.LinearSRGBColorSpace;
document.body.appendChild(rr.domElement);
window.api = {
  tapes: Object.fromEntries(Object.entries(TAPES).map(([k, v]) => [k, v.slice(0, 3)])),
  render(kind, i) {
    const [w, h, , f, pitch, cx, cy] = TAPES[kind];
    rr.setSize(w * SS, h * SS, false);
    scene = new THREE.Scene(); n = 0; f(i);
    // moneta i obręcz mają nieparzystą szerokość: kadr przesunięty o pół komórki
    const o = .5, cam = new THREE.OrthographicCamera(-w / 2 + cx + o, w / 2 + cx + o, h / 2 + cy - o, -h / 2 + cy - o, 1, 600);
    if (pitch) scene.rotation.x = -pitch;                 // znak leży na posadzce
    cam.position.z = 300; rr.render(scene, cam);
    return rr.domElement.toDataURL('image/png');
  },
};
window.ready = true;
