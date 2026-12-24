// KREW: serce w żelaznej prasie. Zbliżenie na uderzenia serca → docisk śruby, żyły nabrzmiewają i puszczają cienkie
// strużki → ściana serca pęka szwem → wybuch (HIT): strugi, strzępy, mgła w czerwonym świetle, krople na obiektywie →
// zmiażdżone mięso ocieka, kałuża rozlewa się w stronę widza.
import { THREE, stage, PAL, sculpt, surfaceZ, strand, drops, rng, V, clamp, lerp, seg, smooth, inC, outC, kick, fbm } from '../malarski.js';

const T = { hit: 0.80, slow: 0.97, out: 1.53, end: 1.80 };
const CY = 0.95, FLOOR = -2.35, K = 0.082;            // środek serca, posadzka, jednostka bryły serca → świat

// --- bryła serca (jednostki rzeźby ok. ±28)
const ell = (x, y, z, c, r) => { const q = Math.hypot((x - c[0]) / r[0], (y - c[1]) / r[1], (z - c[2]) / r[2]); return (q - 1) * Math.min(...r); };
const sm = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
const cap = (x, y, z, a, b, ra, rb) => { const p = [x - a[0], y - a[1], z - a[2]], d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]];
  const h = clamp((p[0] * d[0] + p[1] * d[1] + p[2] * d[2]) / (d[0] ** 2 + d[1] ** 2 + d[2] ** 2));
  return Math.hypot(p[0] - d[0] * h, p[1] - d[1] * h, p[2] - d[2] * h) - lerp(ra, rb, h); };
const AORTA = [[1, 8, -2], [0, 17, -2], [2, 24, -2], [8, 28, -3], [14, 26, -5], [17, 20, -7]];
const PULM = [[7, 9, 7], [5, 16, 7], [1, 20, 5], [-6, 23, 2], [-12, 25, 0]];
const VEINS = [[[-13, 10, -2], [-13, 19, -2], [-12, 27, -2], 3.4], [[-14, 2, -2], [-17, -5, -3], [-18, -11, -4], 3.2]];
const BRANCH = [[3, 27, 31], [8, 31, 34.5], [12, 29, 33.5]];
const chain = (p, x, y, z, r) => { let d = 99; for (let i = 0; i < p.length - 1; i++) d = sm(d, cap(x, y, z, p[i], p[i + 1], r(i), r(i + 1)), 1.5); return d; };
const tubes = (x, y, z) => { let d = chain(AORTA, x, y, z, () => 4.6);
  d = sm(d, chain(PULM, x, y, z, () => 4.2), 1.6);
  for (const v of VEINS) d = sm(d, Math.min(cap(x, y, z, v[0], v[1], v[3], v[3]), cap(x, y, z, v[1], v[2], v[3], v[3] * 0.95)), 2);
  for (const [bx, y0, y1] of BRANCH) d = sm(d, cap(x, y, z, [bx, y0 - 3, -3], [bx + (bx - 8) * 0.25, y1, -3], 1.9, 1.6), 1.5);
  return d; };
const holes = (x, y, z) => Math.min(cap(x, y, z, [-9, 24, 1], [-15, 26.2, -1], 3, 3), cap(x, y, z, [-12.3, 24, -2], [-11.7, 31, -2], 2.3, 2.3),
  ...BRANCH.map(([bx, , y1]) => cap(x, y, z, [bx + (bx - 8) * 0.2, y1 - 2, -3], [bx + (bx - 8) * 0.3, y1 + 4, -3], 1, 1)));
const muscle = (x, y, z) => { let d = ell(x, y, z, [4, -2, 0], [14.5, 14, 12.5]);        // komora lewa
  d = sm(d, ell(x, y, z, [-6, -1, 3], [12, 12.5, 11]), 4);                            // komora prawa
  d = sm(d, ell(x, y, z, [6, -13, 1], [9.5, 11, 8.5]), 7); d = sm(d, ell(x, y, z, [9, -21, 1.5], [4.5, 6, 4.5]), 6);   // koniuszek
  d = sm(d, ell(x, y, z, [-12, 8, 0], [8, 8, 8.5]), 2.5); d = sm(d, ell(x, y, z, [14, 9, -1], [7.5, 6.5, 7.5]), 2.5);    // uszka
  const gx = lerp(2, 7, clamp((8 - y) / 28)); d += 1.7 * Math.exp(-(((x - gx) / 1.9) ** 2)) * clamp(z / 6);          // bruzda
  d += 1.2 * Math.exp(-(((y - 6.5 + x * 0.12) / 1.6) ** 2));
  return d + Math.sin(x * 0.9 + y * 0.45) * Math.sin(y * 0.5 - x * 0.3 + z * 0.5) * 0.28; };       // włókna
const heartF = (x, y, z) => Math.max(sm(muscle(x, y, z), tubes(x, y, z), 1.8), -holes(x, y, z));

function makeHeart(S) {
  const { scene, mat } = S, g = new THREE.Group(); scene.add(g); g.position.y = CY; g.scale.setScalar(K);
  const geo = sculpt(heartF, [-27, -30, -16], [26, 38, 17], 0.72), p = geo.attributes.position, n = p.count, col = new Float32Array(n * 3), uv = new Float32Array(n * 2);
  const N = fbm(256, 5, 6, 5), c = (h) => { const q = new THREE.Color(h); return [q.r, q.g, q.b]; };
  const RED = c(0xa01a1e), DARK = c(0x4c0a12), FAT = c(0xb98a72), TUBE = c(0x7c3034), BLUE = c(0x46203a);
  for (let i = 0; i < n; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), v = N[(((y * 4 + 512) & 255) * 256 + ((x * 4 + z * 2 + 512) & 255))];
    const tu = clamp((muscle(x, y, z) - tubes(x, y, z)) / 3 + 0.4), gx = lerp(2, 7, clamp((8 - y) / 28));
    const fat = clamp(Math.exp(-(((y - 7) / 3.4) ** 2)) * 1.1 + Math.exp(-(((x - gx) / 2.4) ** 2)) * 0.7 * clamp(z / 4) - 0.35 + (v - 0.5) * 2.2) * (1 - tu) * 0.8;
    const vein = VEINS.some((q) => cap(x, y, z, q[0], q[1], q[3], q[3]) < 0.8 || cap(x, y, z, q[1], q[2], q[3], q[3]) < 0.8);
    for (let k = 0; k < 3; k++) { let q = lerp(RED[k], DARK[k], clamp((v - 0.42) * 3)); q = lerp(q, vein ? BLUE[k] : TUBE[k], tu); col[i * 3 + k] = lerp(q, FAT[k], fat); }
    uv[i * 2] = x * 0.05; uv[i * 2 + 1] = y * 0.02 + z * 0.04; }
  geo.setAttribute('color', new THREE.BufferAttribute(col, 3)); geo.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  const u = { open: { value: 0 }, hot: { value: 0 } };
  const cut = (m) => { m.onBeforeCompile = (s) => { Object.assign(s.uniforms, u);
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute vec3 rest; varying vec3 vRest;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvRest = rest;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nuniform float open, hot; varying vec3 vRest;')
      .replace('#include <color_fragment>', `#include <color_fragment>
        float jag = sin(vRest.y * .55) * 1.5 + sin(vRest.y * 1.17 + 1.) * .8 + sin(vRest.y * 2.9 + sin(vRest.y)) * .3;
        float sx = vRest.x - (1. + jag - vRest.y * .16), env = smoothstep(-23., -11., vRest.y) * smoothstep(15., 5., vRest.y);
        float gap = open * env * 8.5 - abs(sx); if (vRest.z > 0. && gap > 0.) discard;
        float lip = smoothstep(-3., 0., gap) * step(.01, open) * step(0., vRest.z); diffuseColor.rgb = mix(diffuseColor.rgb, vec3(.5, .02, .025), lip * .85);
        if (!gl_FrontFacing) diffuseColor.rgb = vec3(.16, .008, .012);`)
      .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance += vec3(.9, .05, .03) * (lip * .3 + .06) * hot;'); }; return m; };
  const wet = cut(mat(0xffffff, { rough: 0.42, metal: 0, bump: 9, rep: 1, stainK: 0.35, vary: 0.9, vertexColors: true, side: THREE.DoubleSide }));
  const m = S.mesh(geo, wet, g), rest = p.array.slice();
  geo.setAttribute('rest', new THREE.BufferAttribute(rest, 3));
  // naczynia wieńcowe: wypukłe rurki prowadzone po powierzchni
  const line = (pts, r0, r1, hex) => { const cv = new THREE.CatmullRomCurve3(pts.map(([x, y]) => V(x, y, surfaceZ((a, b, d) => muscle(a, b, d), x, y) + 0.1)));
    const seg0 = pts.length * 8, tg = new THREE.TubeGeometry(cv, seg0, 1, 8), q = tg.attributes.position;
    for (let i = 0; i <= seg0; i++) { const ce = cv.getPointAt(i / seg0), r = lerp(r0, r1, i / seg0); for (let k = 0; k <= 8; k++) { const j = i * 9 + k; q.setXYZ(j, ce.x + (q.getX(j) - ce.x) * r, ce.y + (q.getY(j) - ce.y) * r, ce.z + (q.getZ(j) - ce.z) * r); } }
    tg.computeVertexNormals(); tg.setAttribute('rest', new THREE.BufferAttribute(q.array.slice(), 3));
    return S.mesh(tg, cut(mat(hex, { rough: 0.3, metal: 0, bump: 1, stainK: 0, side: THREE.DoubleSide })), g); };
  const V0 = 0xb01c1e, B0 = 0x4a1c34;
  const lines = [line([[3, 9], [3.2, 4], [5, -3], [6, -10], [8, -17], [9, -23]], 1.15, 0.45, V0), line([[1.4, 6], [1, 0], [3.4, -7], [5, -14]], 0.8, 0.3, B0),
    line([[4, 0], [9, -3], [13, -8], [14.5, -13]], 0.75, 0.25, V0), line([[5, -6], [10, -11], [12, -17]], 0.6, 0.2, V0), line([[3.4, 3], [9, 3], [14, 0], [16, -4]], 0.7, 0.25, V0),
    line([[2.6, 1], [-3, -3], [-8, -4], [-12, -9]], 0.7, 0.2, V0), line([[4.4, -5], [-1, -9], [-4, -13]], 0.55, 0.2, V0), line([[-3, 7.5], [-9, 4], [-14, 1], [-15, -4]], 0.95, 0.3, B0),
    line([[-8, 4.6], [-6, -1], [-9, -7]], 0.5, 0.2, B0)];
  const all = [m, ...lines];
  /** J – pół odstępu szczęk (jedn. rzeźby), b – skurcz, up – ile mięsa ucieka w górę, sag – opad po zmiażdżeniu. */
  const at = (x, y, z, J, b, up, sag, o) => { const wall = clamp((16 - y) / 6), jj = lerp(60, J, smooth(wall)), k = Math.min(1, J / 18);
    const sq = 1 - k, X = jj * Math.tanh(x / jj), body = clamp((12 - y) / 20);
    return o.set(X * (1 - 0.05 * b * body), (y + 2) * (1 + 0.12 * sq * up + 0.03 * b) - 2 + sq * up * 3.5 * clamp((y + 10) / 25) - sag * (8 + y * 0.35 + 6 * Math.sin(x * 0.4) ** 2) * clamp((y + 24) / 30),
      z * (1 + 0.52 * sq * (1 - sag * 0.5) + 0.05 * b)); };
  const o = V();
  return { g, u, all, at: (x, y, z, s) => at(x, y, z, ...s, V()).multiplyScalar(K).add(g.position), shape(s) {
    for (const q of all) { const a = q.geometry.attributes.position, r = q.geometry.attributes.rest.array;
      for (let i = 0; i < a.count; i++) { at(r[i * 3], r[i * 3 + 1], r[i * 3 + 2], ...s, o); a.setXYZ(i, o.x, o.y, o.z); }
      a.needsUpdate = true; q.geometry.computeVertexNormals(); } } };
}

/** Prasa: ława na posadzce, dwie szczęki z zębami, gwint i korba; prawa szczęka jedzie po śrubie. */
function makePress(S) {
  const { scene, mat, mesh } = S, iron = mat(0x3a3644, { stain: 0x3c1518, stainK: 0.7, rough: 0.55, metal: 0.45, bump: 5 }), worn = mat(0x6a6070, { stain: 0x4a1a1c, stainK: 0.5, rough: 0.45, metal: 0.5, bump: 3 });
  const dark = mat(0x201d26, { rough: 0.8, bump: 6 }), bev = (w, h, d, r = 0.08) => { const s = new THREE.Shape(), a = w / 2 - r, b = h / 2 - r;
    s.moveTo(-a, -b - r); s.lineTo(a, -b - r); s.lineTo(a + r, -b); s.lineTo(a + r, b); s.lineTo(a, b + r); s.lineTo(-a, b + r); s.lineTo(-a - r, b); s.lineTo(-a - r, -b); s.closePath();
    const g = new THREE.ExtrudeGeometry(s, { depth: d - 2 * r, bevelSize: r, bevelThickness: r, bevelSegments: 1, bevelOffset: -r }); g.translate(0, 0, -d / 2 + r); return g; };
  mesh(bev(8.6, 0.8, 3.4, 0.16), iron, scene, 0.2, FLOOR + 0.4, -0.1); mesh(bev(7.2, 0.32, 2.4), worn, scene, 0.2, FLOOR + 0.92, -0.1);
  for (const x of [-3.3, 3.9]) { mesh(bev(1.0, 0.36, 3.9), dark, scene, x, FLOOR + 0.18, -0.1); for (const z of [1.35]) mesh(new THREE.CylinderGeometry(0.17, 0.2, 0.14, 6), worn, scene, x, FLOOR + 0.86, z); }
  // rama tylna: dwa słupy i belka – ciemna sylwetka
  for (const x of [-4.0, 4.5]) mesh(bev(0.62, 5.6, 0.8, 0.12), dark, scene, x, FLOOR + 3.4, -1.5);
  const beam = mesh(bev(9.8, 0.6, 0.9, 0.14), dark, scene, 0.25, FLOOR + 6.0, -1.5); beam.rotation.z = 0.012;
  const jaws = [-1, 1].map((q) => { const j = new THREE.Group(); scene.add(j);
    const side = new THREE.Shape(); side.moveTo(-1.5, -2.35); side.lineTo(1.35, -2.35); side.lineTo(1.35, 0.9); side.lineTo(0.95, 1.65); side.lineTo(-0.9, 1.65); side.lineTo(-1.5, 0.7); side.closePath();
    const g = new THREE.ExtrudeGeometry(side, { depth: 0.8, bevelSize: 0.1, bevelThickness: 0.1, bevelSegments: 2 }); g.translate(0, 0, -0.4); g.rotateY(-Math.PI / 2);
    mesh(g, iron, j, q * 0.62, 0, 0); mesh(bev(0.3, 3.1, 2.5, 0.05), worn, j, q * 0.1, -0.35, 0);                  // płyta dociskowa
    for (let i = 0; i < 6; i++) { const w = mesh(new THREE.ConeGeometry(0.21, 0.4, 4), worn, j, -q * 0.12, 0.95 - i * 0.52, 1.0); w.rotation.z = q * Math.PI / 2; const w2 = mesh(new THREE.ConeGeometry(0.21, 0.4, 4), worn, j, -q * 0.12, 0.7 - i * 0.52, 0.25); w2.rotation.z = q * Math.PI / 2; }
    for (const y of [1.0, -1.7]) { const b = mesh(new THREE.CylinderGeometry(0.19, 0.19, 0.16, 6), worn, j, q * 0.62, y, 1.52); b.rotation.x = Math.PI / 2; }
    return j; });
  // śruba z gwintem (rowek spiralny z przesunięcia wierzchołków)
  const screw = new THREE.Group(); scene.add(screw); const sg = new THREE.CylinderGeometry(0.42, 0.42, 5, 28, 150, true), a = sg.attributes.position;
  for (let i = 0; i < a.count; i++) { const an = Math.atan2(a.getZ(i), a.getX(i)), h = 0.5 + 0.5 * Math.sin(a.getY(i) * 14 + an), r = 0.34 + 0.13 * smooth(h); a.setX(i, Math.cos(an) * r); a.setZ(i, Math.sin(an) * r); }
  sg.computeVertexNormals(); sg.rotateZ(Math.PI / 2); mesh(sg, worn, screw, 2.5, 0, 0);
  const hub = mesh(new THREE.CylinderGeometry(0.6, 0.6, 0.55, 12), iron, screw, 4.2, 0, 0); hub.rotation.z = Math.PI / 2;
  const bar = mesh(new THREE.CylinderGeometry(0.17, 0.17, 4.4, 12), worn, screw, 4.2, 0, 0); for (const q of [-1, 1]) mesh(new THREE.SphereGeometry(0.34, 16, 12), iron, screw, 4.2, q * 2.2, 0);
  const nut = mesh(bev(0.9, 1.5, 1.7, 0.16), iron, scene, 4.5, CY - 0.1, -0.2);
  return { set(J, turn, jolt) { const x = J * K; jaws[0].position.set(-x - 0.32 - jolt * 0.05, CY - 0.05, 0); jaws[1].position.set(x + 0.32 + jolt * 0.05, CY - 0.05, 0);
    screw.position.set(x + 0.9, CY - 0.1, 0); screw.rotation.x = turn; bar.visible = true; nut.position.x = 4.0; } };
}

export function make() {
  const S = stage({ tint: 0xb81420, rim: 0xff2a20, key: 3.4, exposure: 1.05 }), r = rng(11), R = (a, b) => lerp(a, b, r());
  const heart = makeHeart(S), press = makePress(S);
  S.backdrop({ glow: 0x4c0f20, mist: 0x2c2440, at: [0.5, 0.42], r: 0.3, draw(x, w, h) { x.fillStyle = '#000'; x.strokeStyle = '#000';
    for (const [a, b, top] of [[-20, 120, 0], [210, 285, 0], [735, 812, 0], [905, 1050, 0]]) { x.fillRect(a, top, b - a, h * 0.8); x.fillRect(a - 16, h * 0.74, b - a + 32, 40); }
    x.lineWidth = 34; for (const cx of [165, 510, 860]) { x.beginPath(); x.ellipse(cx, 170, cx === 510 ? 226 : 62, cx === 510 ? 150 : 100, 0, Math.PI, 0); x.stroke(); } x.fillRect(0, 0, w, 34);
    const ch = (cx, y1) => { x.lineWidth = 7; for (let y = 0, i = 0; y < y1; y += 24, i++) { x.beginPath(); x.ellipse(cx, y, i % 2 ? 3 : 10, 17, 0, 0, 7); x.stroke(); }
      x.lineWidth = 10; x.beginPath(); x.arc(cx - 14, y1 + 22, 18, -0.4, 3.4); x.stroke(); }; ch(330, 210); ch(690, 150); ch(655, 300); ch(120, 330); } });
  const floor = S.mesh(new THREE.CircleGeometry(9, 48), S.mat(0x211c29, { stainK: 0.3, rough: 0.85, bump: 8, rep: 5 })); floor.rotation.x = -Math.PI / 2; floor.position.y = FLOOR; floor.scale.y = 0.8;
  floor.material.transparent = true; floor.material.onBeforeCompile = (s) => { s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec2 vQ;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvQ = position.xy;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\nvarying vec2 vQ;').replace('#include <opaque_fragment>', '#include <opaque_fragment>\nfloat fk = smoothstep(8.8, 3., length(vQ) + sin(atan(vQ.y, vQ.x) * 7.) * .5); gl_FragColor.a *= fk;'); };
  const pool = S.puddle({ y: FLOOR + 0.02, x: 0.1, z: 1.9 });
  const smoke = S.puffs('back', { max: 90 }), glow = S.puffs('back', { max: 30, soft: true, order: -5 }), mist = S.puffs('front', { max: 260 }), spark = S.puffs('front', { max: 160, soft: true, order: 3 });
  const blood = S.fluid({ max: 3600, bump: 0.8, thin: 0xa81014, deep: 0x300306 }), gob = S.fluid({ layer: 'front', max: 500, deep: 0x2a0205, thin: 0x5a060a, glow: 0x8a0c10, bump: 0.16, back: 0.25, specK: 0.2, cut: 0.4, alpha: 0.88 });
  const lamp = new THREE.PointLight(0xff3020, 0, 14, 1.6); lamp.position.set(0.4, CY + 0.3, -2.6); S.scene.add(lamp);
  const flash = new THREE.PointLight(0xffb090, 0, 16, 1.5); flash.position.set(0, CY + 0.8, 2.6); S.scene.add(flash);

  // --- wybuch: grube strugi z pękniętej ściany, tętnic i między szczękami
  const top = V(0, CY + 0.5, 0.7), gush = [];
  for (let i = 0; i < 34; i++) { const a = lerp(-1.25, 1.25, (i + r()) / 34), sp = R(11, 27) * (1 - 0.2 * Math.abs(a)), z = R(-0.5, 4.5);
    gush.push(strand({ p: top.clone().add(V(a * 0.5, R(-1, 1), R(-0.3, 0.4))), v: V(Math.sin(a) * sp, Math.cos(a) * sp * 0.95, z), t0: T.hit - 0.015 + r() * 0.05, dur: R(0.12, 0.42), n: 26, r: R(0.07, 0.21), wob: R(0.3, 1.4), drag: 1.9, g: 27, life: R(0.3, 0.75), snap: R(0.7, 1.5), ph: r() * 6, heat: R(0, 0.35) }, r)); }
  for (let i = 0; i < 9; i++) { const a = R(0.95, 1.75) * (i % 2 ? 1 : -1), sp = R(5, 12);              // boczne, nisko, ku widzowi
    gush.push(strand({ p: top.clone().add(V(0, R(-1.6, -0.3), 0.7)), v: V(Math.sin(a) * sp * 0.8, Math.cos(a) * sp * 0.6 + 2, R(4, 10)), t0: T.hit + r() * 0.04, dur: R(0.1, 0.24), n: 20, r: R(0.08, 0.16), wob: 1.2, drag: 0.6, g: 27, life: R(0.35, 0.6), snap: 1.1, ph: r() * 6 }, r)); }
  // tętnice pompują dalej: dwa gasnące łuki
  const art = [[-12, 27, -1, -2.4, 7.5], [8, 30, -2, 1.7, 8.5]].flatMap(([x, y, z, vx, vy]) => [0, 0.26, 0.5].map((d, k) => strand({ p: V(x * K * 0.45, CY + (y - 9) * K, 0.3), v: V(vx, vy * (1 - k * 0.24), 1.8), t0: T.hit + 0.1 + d, dur: 0.17, n: 18, r: 0.12 - k * 0.02, wob: 0.35, drag: 0.7, g: 15, life: 0.8, snap: 1.1, ph: k }, r)));
  // cienkie przecieki przed wybuchem (z żył pod naciskiem)
  const leaks = [[-9, 3, 0.45, -5, 3.4], [12, -7, 0.57, 5.5, 2], [2, 9, 0.63, 0.8, 6.5], [-7, -4, 0.68, -4, 4.5], [6, -12, 0.71, 3.4, 5], [1, 0, 0.73, -1.2, 5]].map(([x, y, t0, vx, vy]) =>
    ({ x, y, s: strand({ p: (t) => heart.at(x, y, surfaceZ(muscle, x, y), shape(t)), v: V(vx, vy, 5), t0, dur: T.hit - t0 + 0.05, n: 22, r: 0.055, wob: 0.5, drag: 1.2, g: 15, life: 0.45, snap: 0.9 }, r) }));
  const spray = drops([...Array(560)].map(() => { const a = R(-1.75, 1.75), sp = R(3, 30) * (1 - 0.2 * Math.abs(a)); return { p: top.clone().add(V(R(-0.4, 0.4), R(-1.2, 0.8), 0.2)), v: V(Math.sin(a) * sp, Math.cos(a) * sp, R(-3, 10)), r: 0.03 + 0.12 * r() ** 3, t0: T.hit + r() * 0.12, g: 26, drag: R(0.6, 1.8), life: R(0.4, 1.0), tail: 0.028, heat: r() * 0.4 }; }));
  // zacieki po szczękach i ławie
  const runs = [...Array(26)].map((_, i) => ({ q: i % 2 ? 1 : -1, dx: R(0.18, 1.05), y: R(0.2, 1.5), l: R(0.7, 2.9), t0: T.hit + R(0.02, 0.3), v: R(1.2, 4), r: R(0.05, 0.12), ph: r() * 6 }));
  // strzępy mięsa
  const meat = S.mat(0x7a1216, { rough: 0.35, bump: 6, stainK: 0.6, rep: 1.4 }), bits = [...Array(20)].map((_, i) => { const g = new THREE.IcosahedronGeometry(1, 3), q = g.attributes.position;
    for (let k = 0; k < q.count; k++) { const x = q.getX(k), y = q.getY(k), z = q.getZ(k), s = 1 + 0.3 * Math.sin(x * 3 + i) * Math.sin(y * 4 + i * 2) + 0.22 * Math.sin(z * 6 + i); q.setXYZ(k, x * s, y * s * 0.7, z * s * 0.55); } g.computeVertexNormals();
    const m = S.mesh(g, meat), a = R(-1.4, 1.4), sp = R(5, 13); m.scale.setScalar(R(0.13, 0.42)); m.userData = { v: V(Math.sin(a) * sp, Math.cos(a) * sp, R(0, 8)), w: V(R(-9, 9), R(-9, 9), R(-9, 9)), p: top.clone().add(V(R(-0.5, 0.5), R(-0.8, 0.6), 0)), g: 19 }; return m; });
  // krople na obiektywie: plama z odnogami, potem powoli spływa
  const lens = [[230, 250, 58, 0.05], [1130, 180, 74, 0.075], [1225, 560, 44, 0.1], [140, 620, 66, 0.09], [905, 90, 34, 0.11], [420, 110, 30, 0.13], [1010, 700, 26, 0.12], [330, 760, 24, 0.15], [1290, 330, 24, 0.16]].map(([x, y, s, d]) => ({ x, y, s, t: T.hit + d,
    arm: [...Array(9)].map((_, k) => ({ a: k / 9 * 6.28 + R(-0.3, 0.3), l: R(0.6, 1.8), w: R(0.1, 0.26), f: R(0.6, 1) })), run: R(20, 120) }));
  const puffy = [...Array(46)].map(() => ({ a: R(0, 6.28), d: R(0.6, 5.2), s: R(0.8, 2.3), t: T.hit + R(0, 0.09), v: Math.floor(r() * 4), rot: R(0, 6), k: R(0.4, 1), z: R(-2, 2) }));
  const haze = [...Array(16)].map((_, i) => ({ x: lerp(-7, 7, i / 15), y: R(-2.6, -1.2), s: R(1.8, 3.4), v: i & 3, rot: R(0, 6), z: R(-3, 2.4), d: R(-0.5, 0.5) }));
  const dust = [...Array(60)].map(() => ({ x: R(-7, 7), y: R(-4, 5), z: R(-2, 4), s: R(0.015, 0.045), ph: r() * 6, v: R(0.2, 0.8) }));

  const beatAt = [0.10, 0.30, 0.47, 0.60, 0.70], beat = (t) => beatAt.reduce((q, b) => q + (t < b ? 0 : Math.exp(-(t - b) * 14) * Math.min(1, (t - b) * 40)), 0);
  const JAW = [[0, 17.5], [0.18, 17.5], [0.30, 14.2], [0.42, 14.2], [0.54, 10.6], [0.64, 10.6], [0.80, 7.0], [0.86, 3.1], [0.95, 3.3], [9, 3.3]];
  const gap = (t) => { for (let i = 1; i < JAW.length; i++) if (t < JAW[i][0]) { const [a, x] = JAW[i - 1], [b, y] = JAW[i]; return lerp(x, y, smooth((t - a) / (b - a))); } return 3.3; };
  function shape(t) { const after = seg(t, T.hit, T.hit + 0.12); return [gap(t), beat(t) * (1 - after), 1 - 0.75 * after, smooth(seg(t, T.hit, T.hit + 0.35)) * 0.8 + 0.2 * seg(t, 1.1, 1.8)]; }

  return S.ready(T, (t) => {
    const J = gap(t), b = beat(t), h = t - T.hit, boom = kick(t, T.hit, 6), pre = smooth(seg(t, 0.4, T.hit));
    // kamera: wjazd z niska w serce, odrzut w wybuchu, potem wolny odjazd do pełnego kadru
    const z = h < 0 ? lerp(1.02, 0.60, smooth(seg(t, 0, T.hit))) : lerp(0.60, 1.0, outC(seg(h, 0, 0.14))) + 0.03 * seg(h, 0.16, 1);
    const look = V(lerp(0.15, 0, pre), h < 0 ? lerp(0.2, 0.95, smooth(seg(t, 0, T.hit))) : lerp(0.95, 0, outC(seg(h, 0, 0.16))), 0);
    S.state.look = look; S.state.pos = V(look.x + lerp(-1.5, 0.3, smooth(seg(t, 0, 1.6))), look.y + lerp(0.6, 1.9, seg(t, 0, 1.2)), z * (0.4 + 0.6) * 17.66);
    heart.shape(shape(t)); heart.u.open.value = h < 0 ? 0.34 * inC(seg(t, 0.6, T.hit)) : lerp(0.34, 2.2, outC(seg(h, 0, 0.07))); heart.u.hot.value = 0.5 * pre + boom * 1.4;
    press.set(J, -(17.5 - J) * 0.95 + 0.5, b * 0.4 + boom);
    lamp.intensity = 11 + b * 26 + pre * 14 + boom * 95; flash.intensity = kick(t, T.hit, 9) * 42; S.state.key = 1 + boom * 0.5; S.state.back = 0.75 + 0.35 * b + 1.4 * boom;

    blood.begin(); for (const s of gush) s(blood, t, FLOOR); for (const s of art) s(blood, t, FLOOR); for (const l of leaks) l.s(blood, t, FLOOR); spray(blood, t, FLOOR);
    if (h > 0) {                                                                        // miazga i zacieki
      const w = J * K; for (const q of runs) { const l = Math.min(q.l, q.v * Math.max(0, t - q.t0)); if (l <= 0) continue; const x = q.q * (w + q.dx), n = 8, pt = (k) => V(x + Math.sin(k * 0.8 + q.ph) * 0.03, CY + q.y - l * k / n, 1.52);
        for (let k = 0; k < n; k++) blood.put(pt(k), pt(k + 1), q.r * (0.55 + 0.45 * k / n), q.r * (0.55 + 0.45 * (k + 1) / n)); blood.drop(pt(n), q.r * 1.7); }
      const m = seg(h, 0, 0.1); for (let i = 0; i < 16; i++) { const y = lerp(1.5, -1.9, i / 15); blood.drop(V(Math.sin(i * 2.3) * w * 0.7, CY + y, 1.15 + Math.sin(i * 1.7) * 0.2), (0.2 + 0.1 * Math.sin(i * 3.1)) * m); }
      for (let i = 0; i < 7; i++) { const x = Math.sin(i * 2.1) * 0.5, l = 2.2 * outC(seg(h, 0.05 + i * 0.04, 0.5 + i * 0.05)); blood.put(V(x, CY - 1.3, 1.45), V(x * 1.2, CY - 1.3 - l, 1.75), 0.13, 0.07); }  // cieknie z ławy
    }
    blood.end();
    pool(5.2 * outC(seg(h, 0.02, 0.95)) + 0.5 * seg(t, 1.2, 1.8), t);

    gob.begin(); if (h > 0) for (const q of lens) { const a = t - q.t; if (a < 0) continue; const k = outC(seg(a, 0, 0.07)), s = q.s / 100 * 0.6, slide = q.run * smooth(seg(a, 0.18, 1.1)), P = (x, y) => S.lens(x, y, 9);
      for (const m of q.arm) { const c = V(Math.cos(m.a), Math.sin(m.a)), e = q.s * 0.62 * m.l * k; gob.drop(P(q.x + c.x * e, q.y + c.y * e + slide * m.f), s * m.w * 2.7 * k);     // nierówny brzeg plamy
        if (m.l > 1.2) gob.drop(P(q.x + c.x * e * 2.2, q.y + c.y * e * 2.2 + slide * 0.2), s * m.w * 1.1 * k); }                                                                     // odpryski
      gob.drop(P(q.x, q.y + slide), s * 0.85 * k); gob.put(P(q.x + q.s * 0.2, q.y), P(q.x + q.s * 0.2, q.y + slide * 1.9), s * 0.22, s * 0.34); }
    gob.end();

    for (const m of bits) { const u = m.userData, k = (1 - Math.exp(-1.3 * Math.max(h, 0))) / 1.3; m.visible = h > 0; m.position.copy(u.p).addScaledVector(u.v, k); m.position.y -= 0.5 * u.g * h * h; if (m.position.y < FLOOR + 0.1) m.position.y = FLOOR + 0.1; m.rotation.set(u.w.x * k, u.w.y * k, u.w.z * k); }

    glow.begin(); glow.put({ p: V(0, CY + 0.4, -3), s: 4.4 + b * 0.7 + boom * 3, a: 0.13 + 0.16 * b + 0.1 * pre + boom * 0.5, c: 0xb01a20, add: 1 }); glow.put({ p: V(0, CY + 0.6, -3), s: 2.6 + boom * 2.5, a: 0.16 * pre + boom * 0.75, c: 0xff5a38, add: 1 }); glow.end();
    smoke.begin(); for (const q of haze) smoke.put({ p: V(q.x + q.d * t, q.y + 0.5, q.z - 3), s: q.s * 1.5, rot: q.rot + t * 0.1 * q.d, a: 0.4, c: 0x4a2f48, v: q.v });
    for (const q of puffy) { const a = t - q.t; if (a < 0) continue; const e = outC(seg(a, 0, 0.5)); smoke.put({ p: V(Math.cos(q.a) * q.d * e, CY + 0.7 + Math.sin(q.a) * q.d * 0.8 * e, -2), s: q.s * (0.7 + e * 1.5), rot: q.rot + a * 0.4, a: q.k * 0.7 * (1 - seg(a, 0.1, 0.8)), c: 0x5a1220, k: 1 + 2 * kick(t, T.hit, 10), v: q.v, add: 0.1 }); } smoke.end();
    mist.begin(); for (const q of haze) mist.put({ p: V(q.x * 0.8 - q.d * t, q.y - 0.7, q.z + 1.5), s: q.s, rot: -q.rot + t * 0.12 * q.d, a: 0.2, c: 0x3a2838, v: q.v });
    puffy.forEach((q, i) => { const a = t - q.t - 0.01; if (a < 0 || i % 2) return; const e = outC(seg(a, 0, 0.45)); mist.put({ p: V(Math.cos(q.a + 1) * q.d * 0.8 * e, CY + 0.4 + Math.sin(q.a + 1) * q.d * 0.6 * e, 1.6), s: q.s * (0.5 + e * 1.1), rot: -q.rot, a: q.k * 0.34 * (1 - seg(a, 0.05, 0.5)), c: 0x5a0a12, k: 1 + 2.4 * kick(t, T.hit, 10), v: q.v, add: 0.2 }); }); mist.end();
    spark.begin(); for (const q of dust) spark.put({ p: V(q.x + Math.sin(t * 2 + q.ph) * 0.15, q.y + q.v * t, q.z), s: q.s, a: 0.7 * (0.5 + 0.5 * Math.sin(t * 5 + q.ph)), c: 0xff7a50, add: 1 });
    if (boom > 0.02) spark.put({ p: V(0, CY + 0.5, 1.6), s: 4.2, a: kick(t, T.hit, 24) * 0.55, c: 0xff7a58, add: 1 }); spark.end();
  });
}
