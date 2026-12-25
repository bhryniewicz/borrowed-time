// Efekty automatu w skórce monet: cięcie linii, zasypanie okna, wybuch, deszcz. Moneta (geometria, shader, znak) jak w
// roj_25_12/anim_coin/scene.js. 1 jednostka = 1 komórka (2 px gry), rzut równoległy z przodu. Shader oddaje numery:
// R = ton, G = numer bryły, B = głębokość; obrys `void` i tokeny – pack.py. Każda taśma jest czystą funkcją klatki.
import * as THREE from 'three';

const TONE = { dark: 1, lo: 2, mid: 3, hi: 4, hot: 5 };  // void, gold-dark, gold, bone-shade, bone
const MARK = ['V.......V', 'V.......V', 'VV.....VV', '.VVVVVVV.', '.VVVVVVV.', '.V..V..V.', '.V..V..V.', '.VVVVVVV.',
  '..VVVVV..', '..V.V.V..'];
const seg = (t, a, b) => Math.min(1, Math.max(0, (t - a) / (b - a)));
const out3 = (u) => 1 - (1 - u) ** 3, smooth = (u) => u * u * (3 - 2 * u), lerp = (a, b, u) => a + (b - a) * u;
function rng(a) {
  return () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}

const md = new Uint8Array(17 * 17 * 4);
MARK.forEach((r, j) => [...r].forEach((c, i) => { md[((16 - (j + 3)) * 17 + i + 4) * 4] = c === 'V' ? 255 : 0; }));
const markTex = new THREE.DataTexture(md, 17, 17); markTex.needsUpdate = true;

const VERT = `varying vec3 q; varying vec3 k; varying vec3 rad; varying vec3 wn;
void main(){ q = position; k = normal; vec2 d = length(position.xy) > .001 ? normalize(position.xy) : vec2(0.);
  rad = (modelViewMatrix * vec4(d, 0., 0.)).xyz; wn = normalize(normalMatrix * normal);
  gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }`;
// lico: q.xy w układzie krążka (promień 1); strefy jak w mapie symbolu (promień 8,35 komórki)
const FRAG = `uniform float flat1, id, mark, sweep, hot, shade, reed; uniform sampler2D tex; varying vec3 q, k, rad, wn;
void main(){ float r = length(q.xy) * 8.35, t = 3.; vec3 v = normalize(mat3(1.) * rad);
  float lit = r > .01 ? (-rad.x + rad.y) / max(length(rad), .001) : 0.;
  if (abs(k.z) < .5) {                                   // bok krążka: karbowany rant
    float a = atan(q.y, q.x) / 6.2832 * reed;
    t = wn.x * -.7 + wn.y * .7 > .62 ? 3. : 2.;
    if (reed > 0. && fract(a) < .4) t = t - 1.;
  } else {
    float s = dot(wn.xy, vec2(-1., .6));
    vec2 f = vec2(k.z > 0. ? q.x : -q.x, q.y);
    float g = (f.x - f.y * .8) - sweep;                   // połysk: ukośny pas po licu
    t = s < -.55 || shade > .5 ? 2. : 3.;
    bool rim = r > 7.1, groove = r > 6.1 && !rim;
    if (rim) { t = lit > .75 ? 4. : (lit < -.35 ? 2. : 3.); if (shade > .5) t = max(2., t - 1.); }
    if (groove) t = lit > .5 ? 2. : t;
    if (abs(g) < .20) t = rim || abs(g) < .09 ? 5. : 4.; else if (g > .30 && g < .42) t = 4.;
    if (hot > .5) t = rim || r > 6.1 ? 5. : 4.;
    if (mark > .5 && texture2D(tex, (f * 8.35 + 8.5) / 17.).r > .5) t = 1.;
  }
  if (hot > 1.5) t = 5.; if (flat1 > .5) t = flat1;
  gl_FragColor = vec4(t / 255., id / 255., 1. - gl_FragCoord.z, 1.); }`;

const G = {};
function coinGeo(th) {                                    // promień 1, grubość th, oś z
  return G[th] ||= new THREE.CylinderGeometry(1, 1, th, 72, 1).rotateX(Math.PI / 2).toNonIndexed();
}
let scene, n;
function put(geo, p, o = {}) {
  const m = new THREE.Mesh(geo, new THREE.ShaderMaterial({ vertexShader: VERT, fragmentShader: FRAG, side: THREE.DoubleSide,
    uniforms: { flat1: { value: o.tone || 0 }, id: { value: o.id || (n++ % 239) + 1 }, mark: { value: o.mark ? 1 : 0 },
      sweep: { value: o.sweep ?? 9 }, hot: { value: o.hot || 0 }, shade: { value: o.shade ? 1 : 0 }, reed: { value: o.reed || 0 },
      tex: { value: markTex } } }));
  m.position.set(...p); m.scale.setScalar(o.r || 1);
  if (o.rot) m.rotation.set(...o.rot, 'YXZ');
  scene.add(m);
  return m;
}
/** Płaski kształt z punktów [x, y]; `tone` = numer tonu, wspólne `id` = bez kreski między warstwami. */
function flat(pts, z, tone, id) {
  put(new THREE.ShapeGeometry(new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y)))), [0, 0, z], { tone, id });
}
/** Iskra: czteroramienna gwiazda o ramieniu `a`. */
function spark(x, y, a, z = 70) {
  if (a < .4) return;
  const c = Math.max(.5, a * .16), p = [];
  for (let i = 0; i < 4; i++) {
    const t = i * Math.PI / 2;
    p.push([x + Math.cos(t) * (a + .5), y + Math.sin(t) * (a + .5)], [x + Math.cos(t + Math.PI / 4) * c * 1.42, y + Math.sin(t + Math.PI / 4) * c * 1.42]);
  }
  flat(p, z, 5, 250);
}
const TH = .36;
/** Lecąca moneta: znak tylko, gdy stoi prawie przodem. */
function coin(x, y, z, r, rot, o = {}) {
  const face = Math.abs(Math.cos(rot[0]) * Math.cos(rot[1]));
  put(coinGeo(TH), [x, y, z], { r, rot, mark: r > 7 && face > .8, reed: r > 6 ? 22 : 0,
    sweep: face > .55 && face < .93 ? 1.4 * Math.sin(rot[1] * 2) : 9, ...o });
}

// --- cięcie linii: 8 klatek 300×42, głowica od lewej, uderzenie w 2 ------------------------------------------------
const sr = rng(23), HX = 100;   // połowa ostrza: 400 px gry = okno bębnów + wystające końce (przekątna)
const HEAD = [-45, 35, HX, HX, HX, HX, HX, HX], TAIL = [-HX, -HX, -HX, -HX, -HX, -HX, -HX, -HX];
const WID = [3.4, 4.8, 6.4, 4.8, 3.3, 2.2, 1.4, 0], CORE = [.62, .62, .66, .40, .22, 0, 0, 0];
const THROWN = Array.from({ length: 17 }, (_, i) => {
  const x = lerp(-90, 90, (i + .5) / 17) + (sr() - .5) * 8;
  return { x, up: i % 2 ? -1 : 1, t: Math.max(.3, (x + HX) / 90), v: 4.2 + sr() * 1.6, vx: (sr() - .2) * 3.4,
    r: [4.6, 6.4, 5.2, 7.4][i % 4] * .92, s: sr() * 6, w: .7 + sr() * .5 };
});
function blade(a, b, w, core, i) {
  // wrzeciono: ostre końce, zadarta krawędź (drzazgi światła), trzy tony od brzegu do rdzenia
  const jag = (x, k) => 1 + .16 * Math.sin(x * .21 + i * 2.1 + k) + .10 * Math.sin(x * .53 - i * 1.3 + k * 2);
  const body = (s, z, tone, l) => {
    const up = [], dn = [];
    for (let q = 0; q <= 60; q++) {
      const u = q / 60, x = lerp(a + l, b - l * .3, u), h = w * s * Math.pow(Math.sin(Math.PI * Math.min(1, u ** .8)), .55);
      up.push([x, h * jag(x, 0) + .2]); dn.unshift([x, -h * .85 * jag(x, 2) - .2]);
    }
    flat([...up, ...dn], z, tone, 251);
  };
  body(1, 20, 2, 0); body(.72, 21, 3, 4);
  if (core) { body(core, 22, 4, 9); body(core * .62, 23, 5, 14); }
}
function slash(i) {
  if (i < 6) blade(TAIL[i], HEAD[i], WID[i], CORE[i], i);
  else if (i === 6) for (let x = -84, k = 0; x < 84; x += 24 + (k * 7) % 11, k++) {     // linia pęka na kreski
    const l = 5 + (k * 5) % 8;
    flat([[x - l, 0], [x, 1.5], [x + l, 0], [x, -1.5]], 20, k % 3 ? 3 : 2, 251);
  }
  if (i < 3) {                                            // głowica: gwiazda i ostrze w przód
    const h = HEAD[i], a = [9, 12, 17][i];
    spark(Math.min(h - 3, HX - 6), 0, a); if (i === 2) { spark(-50, 0, 7); spark(50, 0, 7); }
  }
  for (const c of THROWN) {
    const d = i - c.t; if (d < 0) continue;
    const y = c.up * 3 + c.up * c.v * d * (c.up > 0 ? 1 : .55) - (c.up > 0 ? .8 : .1) * d * d, x = c.x + c.vx * d;
    if (Math.abs(y) + c.r > 20.5) continue;
    const k = i === 7 ? .72 : i === 6 ? .9 : 1;
    coin(x, y, c.up > 0 ? 40 : 10, c.r * k, [.35 + c.w * d, c.s + c.w * d * 1.1, 0]);
  }
  for (const [x, y, t] of [[-76, 9, 3], [-30, -10, 4], [28, 11, 3], [70, -7, 4], [88, 8, 5], [-54, 5, 5]]) spark(x, y, [3, 5, 3, 1][i - t] || 0);
}

// --- zasypanie okna: 10 klatek 210×164, pełne w 9 -------------------------------------------------------------------
const fr = rng(77), FW = 105, FH = 82, WALL = [];
const surf = (x) => 7 * Math.cos(x * .045 + .5) + 4 * Math.sin(x * .11);          // nierówny szczyt kopca
const FILL = [-9, -1, 13, 34, 58, 84, 112, 138, 160, 190];                         // wysokość kopca od dołu okna
const when = (h) => { let k = 0; while (k < 9 && FILL[k + 1] < h) k++; return k + (h - FILL[k]) / (FILL[k + 1] - FILL[k]); };
for (let row = 0; row < 17; row++) for (let q = -8; q <= 8; q++) {
  const x = q * 14 + (row % 2 ? 7 : 0) + (fr() - .5) * 6, h = row * 10.4 + 2 + (fr() - .5) * 4;
  if (Math.abs(x) > FW + 8) continue;
  WALL.push({ x, h, t: when(h - surf(x) + 9) + fr() * .5, r: 8.1 + fr() * 1.4, z: 20 - row * .9 + (fr() - .5) * 14,
    rot: [-.15 - fr() * .75, (fr() - .5) * 1.3, (fr() - .5) * .8], w: .6 + fr() * .7, dx: (fr() - .5) * 5, dark: fr() < .13, g: fr() });
}
function flood(i) {
  const top = FILL[i] - 6;
  if (top > 0) {                                          // ciemne dno między monetami
    const p = [[-FW - 2, -FH - 2]];
    for (let x = -FW - 2; x <= FW + 2; x += 5) p.push([x, -FH + Math.min(2 * FH + 4, Math.max(-2, top + surf(x) - 5))]);
    p.push([FW + 2, -FH - 2]); flat(p, -40, 1, 252);
  }
  for (const c of WALL) {
    const d = c.t - i, y0 = -FH + c.h;
    if (d <= 0) {
      const push = d > -1 ? 1.5 : 0;                      // świeżo siadła: odbicie
      const glint = i === 9 ? Math.abs(c.x * .8 + c.h * .7 - 58) < 13 : (Math.floor(c.g * 9) === i);
      coin(c.x, y0 + push, c.z, c.r, c.rot, { shade: c.dark, mark: c.g < .3, sweep: glint ? -.1 : 9 });
      continue;
    }
    const y = y0 + 15 * d + 10 * d * d;
    if (d > 4.2 || y > FH + 12) continue;
    coin(c.x + c.dx * d, y, 45 + c.z * .5, c.r, [c.rot[0] + c.w * d * 1.4, c.rot[1] + c.w * d, c.rot[2]], { mark: c.g < .3, shade: c.dark });
  }
  for (const [x, y, t] of [[-62, -48, 3], [38, -30, 4], [-20, 2, 6], [70, 20, 7], [-74, 44, 8], [22, 52, 9], [-30, -40, 9], [66, -44, 9]])
    spark(x, y, [6, 4, 2][i - t] || 0, 85);
}

// --- wybuch: 8 klatek 100×100, uderzenie w 1 ------------------------------------------------------------------------
const br = rng(5), SHOT = Array.from({ length: 22 }, (_, i) => {
  const a = i * 2.39996 + br() * .4;
  return { a, R: 7 + 38 * Math.sqrt((i + .5) / 22), r: [8.35, 5.6, 6.8, 4.6][i % 4], s: br() * 6, w: .55 + br() * .6, z: (br() - .5) * 60 };
});
function burst(i) {
  if (i < 4) {                                            // rozbłysk: gwiazda 8-ramienna, potem rozchodzący się pierścień
    const big = [13, 40, 30, 0][i], sm = [8, 25, 15, 0][i], base = [6, 14, 8, 0][i];
    if (big) for (const [k, tone, z] of [[1, 3, 2], [.78, 4, 3], [.56, 5, 4]]) {
      const p = [];
      for (let j = 0; j < 16; j++) {
        const a = j * Math.PI / 8, R = (j % 2 ? base : j % 4 ? sm : big) * k;
        p.push([Math.cos(a) * R, Math.sin(a) * R]);
      }
      flat(p, z + (i < 2 ? 50 : -30), tone, 251);
    }
  }
  if (i >= 1 && i <= 4) {
    const R = [0, 22, 33, 40, 44, 46.5][i], w = [0, 4.5, 3.2, 1.9, .9, 0][i];
    put(new THREE.RingGeometry(R - w, R, 72), [0, 0, -50], { tone: i < 3 ? 5 : i < 5 ? 3 : 2, id: 253 });
  }
  for (const c of SHOT) {
    if (i === 0) { if (c.r > 6) coin(Math.cos(c.a) * 9, Math.sin(c.a) * 7, c.z * .3, c.r * .8, [c.s, c.s * .7, 0]); continue; }
    const u = 1 - (1 - i / 7) ** 2.3, l = lerp(Math.min(9, c.R), c.R, u), k = [1, 1, 1, 1, .95, .82, .62, .4][i];
    const x = Math.cos(c.a) * l, y = Math.sin(c.a) * l * .95 + 3 * Math.sin(u * 3) - .32 * i * i * (c.R > 34 ? .35 : 1);
    if (Math.hypot(x, y) > 48 - c.r * k * .6) continue;
    if (i === 7 && c.r < 6) { spark(x, y, 1); continue; }
    coin(x, y, c.z * .6, c.r * k, [c.s + c.w * i * .8, c.s * .7 + c.w * i, 0]);
  }
  for (const [x, y, t] of [[-30, 22, 3], [27, 30, 4], [34, -18, 3], [-24, -30, 5], [4, 8, 5], [-38, -4, 6], [12, -36, 6]]) spark(x, y, [4, 6, 3, 1][i - t] || 0);
}

// --- deszcz: pętla 8 klatek 120×160, bez szwu także w pionie --------------------------------------------------------
const rr0 = rng(9), DROPS = [];
[[7, 80, 7.6, 30], [8, 160 / 3, 4.9, -30]].forEach(([cols, S, r, z], L) => {
  for (let c = 0; c < cols; c++) DROPS.push({ L, S, z: z + c, r: r + rr0() * .9, x: lerp(-51, 51, c / (cols - 1)) + (rr0() - .5) * 5,
    y: ((c * (L ? .382 : .618)) % 1) * S, turn: rr0() < .5 ? 1 : -1, a: rr0() * 6, t: rr0() * .5 + .2 });
});
function rain(i) {
  for (const d of DROPS) for (let y = 80 + d.S; y > -80 - d.S; y -= d.S) {
    const Y = y - d.y - d.S * i / 8, a = d.a + d.turn * Math.PI * 2 * i / 8;                    // pełny obrót na pętlę
    coin(d.x, Y, d.z, d.r, [d.t, a, .2 * d.turn], { shade: d.L === 1, sweep: d.L ? 9 : 1.9 * Math.sin(a) });
  }
}

const TAPES = { slash: [300, 42, 8, slash], flood: [210, 164, 10, flood], burst: [100, 100, 8, burst], rain: [120, 160, 8, rain] };
const SS = 5, gl = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
gl.setClearColor(0, 0);
document.body.appendChild(gl.domElement);
window.api = {
  tapes: Object.fromEntries(Object.entries(TAPES).map(([k, v]) => [k, v.slice(0, 3)])),
  render(kind, i) {
    const [w, h, , f] = TAPES[kind];
    gl.setSize(w * SS, h * SS, false);
    scene = new THREE.Scene(); n = 0;
    f(i);
    const cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 201); cam.position.z = 100;
    gl.render(scene, cam);
    return gl.domElement.toDataURL('image/png');
  },
};
window.ready = true;
