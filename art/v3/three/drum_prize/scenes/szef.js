// SZEF: rogata czaszka w garniturze Undevil Inc. wychodzi z ciemności → oczy zapalają się po kolei → szczęka opada
// (HIT) i wylewa się fala krwi, kości, monet i udziałów → rogi pękają od żaru i strzelają (HIT2) → szef płonie i ocieka.
import { THREE, stage, sculpt, surfaceZ, drops, rng, V, clamp, lerp, seg, smooth, inC, outC, kick, fbm } from '../malarski.js';
import { BLOOD, LENS, jet, fan, splat } from '../plyny.js';

const T = { hit: 0.90, hit2: 1.50, slow: 1.80, out: 2.30, end: 2.567 };   // out − hit ≥ 1,38 s: taśma gra bez rozciągania
const CY = 1.15, K = 0.082;                          // środek głowy (świat), jednostka rzeźby → świat
const CUT = [0.50, 0.40];                            // gdzie pęka lewy i prawy róg (0 nasada … 1 czubek)

const ell = (x, y, z, c, r) => (Math.hypot((x - c[0]) / r[0], (y - c[1]) / r[1], (z - c[2]) / r[2]) - 1) * Math.min(...r);
const sm = (a, b, k) => { const h = Math.max(k - Math.abs(a - b), 0) / k; return Math.min(a, b) - h * h * k * 0.25; };
const sub = (a, b, k) => -sm(-a, b, k);              // a bez b, miękko
const cap = (x, y, z, a, b, ra, rb) => { const d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]], p = [x - a[0], y - a[1], z - a[2]];
  const h = clamp((p[0] * d[0] + p[1] * d[1] + p[2] * d[2]) / (d[0] ** 2 + d[1] ** 2 + d[2] ** 2));
  return Math.hypot(p[0] - d[0] * h, p[1] - d[1] * h, p[2] - d[2] * h) - lerp(ra, rb, h); };
const crack = (x, y, pts, w) => { let d = 99; for (let i = 0; i < pts.length - 1; i++) { const [a, b] = [pts[i], pts[i + 1]], dx = b[0] - a[0], dy = b[1] - a[1], h = clamp(((x - a[0]) * dx + (y - a[1]) * dy) / (dx * dx + dy * dy)); d = Math.min(d, Math.hypot(x - a[0] - dx * h, y - a[1] - dy * h)); } return Math.max(0, 1 - d / w); };
const CRACKS = [[[-3, 22], [-4.5, 17], [-2.6, 14], [-5, 10], [-4, 7.4]], [[-4.5, 17], [-8, 14.5], [-9, 11]], [[8, 19], [7, 15], [9.4, 12], [8.4, 9]]];

const skullF = (x0, y, z) => { const x = Math.abs(x0);
  let d = ell(x0, y, z, [0, 10, -4], [14.6, 13, 15]);
  d = sm(d, ell(x0, y, z, [0, -5, 4], [8.6, 10.5, 7.6]), 5);                                    // twarzoczaszka
  d = sm(d, cap(x, y, z, [12.4, 7.4, 5.5], [2.2, 2.8, 11.6], 2.9, 2.5), 1.6);                    // groźny łuk brwiowy: w dół do nosa
  d = sm(d, cap(x, y, z, [13.6, 9.6, 5], [16.6, 13, 3.4], 1.6, 0.3), 1.6);                       // kolec brwi
  d = sm(d, cap(x, y, z, [5.4, -5.4, 9.2], [12.6, -2.6, 4], 2.3, 2.3), 1.8); d = sm(d, cap(x, y, z, [12.6, -2.6, 4], [13.4, -0.5, -6], 2.1, 1.6), 1.4);   // kość jarzmowa
  d = sm(d, cap(x, y, z, [0, -13.2, 9.6], [7, -12.6, 5], 2.6, 2.4), 2);                         // dziąsła
  d = sub(d, ell(x, y, z, [17.6, 4, 1], [4.2, 7, 7]), 3);                                       // skroń
  d = sub(d, ell(x, y, z, [10.8, -9.5, 6], [3.4, 5, 7]), 2.4);                                  // zapadnięty policzek
  const ex = x - 6.1, ey = y - 0.4 - ex * 0.3; d = sub(d, ell(ex, ey, z, [0, 0, 12], [4.5, 3.5, 7.6]), 1.2);     // oczodół, ścięty do środka
  d = sub(d, Math.min(ell(x, y, z, [1.7, -6.9, 13], [1.6, 3.1, 5.4]), ell(x0, y, z, [0, -4.4, 13], [1.4, 2.8, 5])), 0.9); // nos
  if (z > 0) for (const c of CRACKS) d += 0.75 * crack(x0, y, c, 0.55);
  return d + Math.sin(x0 * 0.55 + y * 0.4) * Math.sin(y * 0.7 - z * 0.3) * 0.16; };
const jawF = (x0, y, z) => { const x = Math.abs(x0);
  let d = cap(x, y, z, [10.6, -4, -4], [9.2, -14, -0.5], 1.9, 2.4);
  d = sm(d, cap(x, y, z, [9.2, -14, -0.5], [5.8, -18.8, 7.5], 2.5, 2.4), 1.6); d = sm(d, cap(x, y, z, [5.8, -18.8, 7.5], [0, -19.8, 10.4], 2.5, 2.7), 1.6);
  d = sm(d, ell(x0, y, z, [0, -20.8, 10.8], [4.6, 3.0, 3.4]), 2);
  d = sm(d, cap(x, y, z, [3.8, -21.8, 11], [5.6, -26.4, 12.6], 1.7, 0.25), 1.4); d = sm(d, cap(x, y, z, [8.4, -16.4, 2], [12.2, -20.5, 1.4], 1.6, 0.2), 1.2);  // kolce brody i żuchwy
  return d + Math.sin(x0 * 0.7 + y * 0.5) * Math.sin(y * 0.6 + z * 0.4) * 0.14; };
const torsoF = (x0, y, z) => { const x = Math.abs(x0);
  let d = ell(x0, y, z, [0, -58, -8], [33, 27, 14]);
  d = sm(d, cap(x, y, z, [7, -33, -9], [33, -41.5, -9], 7, 8.6), 5); d = sm(d, cap(x, y, z, [36, -45, -9], [42, -76, -7], 9, 8), 3);      // poduszki ramion, rękawy
  const fold = Math.sin(x * 0.5 - y * 0.42) * clamp((x - 20) / 10) * 0.5; return d + fold; };

/** Rzeźba z barwą z wnęk: tam, gdzie obok jest materiał, robi się ciemno (brud, cień). */
function bone(S, f, lo, hi, step, parent, light, dark) {
  const g = sculpt(f, lo, hi, step), p = g.attributes.position, m = g.attributes.normal, n = p.count, col = new Float32Array(n * 3), uv = new Float32Array(n * 2), N = fbm(256, 8, 5, 6);
  const q = (h) => { const c = new THREE.Color(h); return [c.r, c.g, c.b]; }, A = q(light), B = q(dark), R = q(0x4a0c10);
  for (let i = 0; i < n; i++) { const x = p.getX(i), y = p.getY(i), z = p.getZ(i), nx = m.getX(i), ny = m.getY(i), nz = m.getZ(i);
    let o = 1; for (const h of [1.2, 3, 6]) o = Math.min(o, clamp(f(x + nx * h, y + ny * h, z + nz * h) / h)); const v = N[((y * 5 + 512) & 255) * 256 + ((x * 5 + z * 3 + 512) & 255)];
    const k = clamp((1 - o) * 1.5 + (v - 0.5) * 1.7 - 0.04), red = clamp((v - 0.56) * 5) * 0.55;
    for (let c = 0; c < 3; c++) col[i * 3 + c] = lerp(lerp(A[c], B[c], k), R[c], red * (1 - k * 0.5));
    uv[i * 2] = x * 0.03 + z * 0.02; uv[i * 2 + 1] = y * 0.03; }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3)); g.setAttribute('uv', new THREE.BufferAttribute(uv, 2));
  return S.mesh(g, S.mat(0xffffff, { rough: 0.72, metal: 0, bump: 7, rep: 1, stainK: 0.25, vary: 0.7, vertexColors: true }), parent);
}

/** Róg wzdłuż krzywej: karby, żarzące się pęknięcia (hot), obcięcie na poszarpanej linii; `tip` – odłamany czubek. */
function horn(S, q, cut, parent) {
  const pts = [[10, 15, -3], [18, 21, -5], [27.5, 23.5, -5], [34, 29.5, -3], [35, 38, 1], [30.5, 45, 5]].map(([x, y, z]) => V(x * q, y, z)), cv = new THREE.CatmullRomCurve3(pts);
  const L = 150, M = 30, g = new THREE.TubeGeometry(cv, L, 1, M), p = g.attributes.position, al = new Float32Array(p.count), an = new Float32Array(p.count);
  for (let i = 0; i <= L; i++) { const s = i / L, c = cv.getPointAt(s), ring = Math.max(0, Math.sin(s * 74 + Math.sin(s * 23) * 0.6)) ** 2 * (1 - s * 0.75), r = 6.3 * (1 - s) ** 0.72 * (1 + 0.13 * ring) + 0.12;
    for (let k = 0; k <= M; k++) { const j = i * (M + 1) + k, a = k / M * 6.283, w = r * (1 + 0.05 * Math.sin(a * 5 + s * 9)); al[j] = s; an[j] = a;
      p.setXYZ(j, c.x + (p.getX(j) - c.x) * w, c.y + (p.getY(j) - c.y) * w, c.z + (p.getZ(j) - c.z) * w); } }
  g.setAttribute('al', new THREE.BufferAttribute(al, 1)); g.setAttribute('an', new THREE.BufferAttribute(an, 1)); g.computeVertexNormals();
  const u = { hot: { value: 0 }, core: { value: 0 }, broke: { value: 0 } }, part = (tip) => { const m = S.mat(0x3a323c, { rough: 0.62, metal: 0.05, bump: 6, rep: 1.6, stain: 0x140a10, stainK: 0.8, side: THREE.DoubleSide }), side = { value: tip };
    m.onBeforeCompile = (s) => { Object.assign(s.uniforms, u, { tip: side });
      s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nattribute float al, an; varying vec2 vH;').replace('#include <begin_vertex>', '#include <begin_vertex>\nvH = vec2(al, an);');
      s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
        uniform float hot, core, broke, tip; varying vec2 vH;
        vec2 hs(vec2 p) { p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3))); return fract(sin(p) * 43758.5453); }
        float vor(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9., b = 9.; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)), c = i + o; c.y = mod(c.y, 6.); vec2 r = o + hs(c) - f; float d = dot(r, r); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return sqrt(b) - sqrt(a); }`)
        .replace('#include <color_fragment>', `#include <color_fragment>
        float jag = ${cut.toFixed(3)} + .022 * sin(vH.y * 3. + 1.) + .014 * sin(vH.y * 7.) + .008 * sin(vH.y * 15.);
        float rel = vH.x - jag; if (broke > .5 && rel * tip < 0.) discard;
        diffuseColor.rgb *= mix(1.25, .75, vH.x);
        float cr = vor(vec2(vH.x * 17., vH.y * 6. / 6.2832 )), wid = .03 + .15 * hot, gl = smoothstep(wid, wid * .25, cr) * hot * smoothstep(1.05, .2, abs(rel) * 1.6);
        float edge = smoothstep(.035, 0., abs(rel)) * core; if (!gl_FrontFacing) { diffuseColor.rgb = vec3(.05, .01, .01); edge = max(edge, core * .8); }`)
        .replace('#include <emissivemap_fragment>', '#include <emissivemap_fragment>\ntotalEmissiveRadiance += mix(vec3(1.0, .07, .02), vec3(1.7, .52, .12), smoothstep(.45, 1., max(gl, edge))) * (gl * 1.5 + edge * 1.5);'); }; return m; };
  const stump = S.mesh(g, part(-1), parent), mid = cv.getPointAt(lerp(cut, 1, 0.4)), tg = g.clone(); tg.translate(-mid.x, -mid.y, -mid.z);
  const tip = S.mesh(tg, part(1), S.scene); tip.scale.setScalar(K);
  return { u, tip, mid, end: cv.getPointAt(cut), cv, stump };
}

/** Płat materiału na bryle f: krawędzie L(v), R(v) → [x, y]; uwypuklony, brzegi schodzą do ciała. */
function drape(S, f, L, R, mat, parent, lift = 0.9, nu = 14, nv = 40) {
  const g = new THREE.PlaneGeometry(1, 1, nu, nv), p = g.attributes.position; for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) { const v = j / nv, u = i / nu, a = L(v), b = R(v), x = lerp(a[0], b[0], u), y = lerp(a[1], b[1], u);
    const e = 1 - Math.max(Math.abs(2 * u - 1), Math.abs(2 * v - 1)) ** 10; p.setXYZ(j * (nu + 1) + i, x, y, surfaceZ(f, x, y) + lift * e); }
  g.computeVertexNormals(); return S.mesh(g, mat, parent); }
const path = (...p) => (v) => { const u = clamp(v) * (p.length - 1.0001), i = Math.floor(u), k = u - i; return [lerp(p[i][0], p[i + 1][0], k), lerp(p[i][1], p[i + 1][1], k)]; };
const mir = (f) => (v) => { const [x, y] = f(v); return [-x, y]; };

function makeBoss(S) {
  const { scene, mat, mesh } = S, head = new THREE.Group(), body = new THREE.Group(); scene.add(head, body); head.scale.setScalar(K); body.scale.setScalar(K);
  const skull = bone(S, skullF, [-19, -18, -21], [19, 26, 17], 0.62, head, 0xa38d78, 0x1a0a10);
  const jaw = new THREE.Group(); jaw.position.set(0, -4, -4); head.add(jaw); const jm = bone(S, jawF, [-17, -31, -8], [17, 0, 16], 0.62, jaw, 0x978170, 0x1a0a10); jm.position.set(0, 4, 4);
  // zęby: górne w głowie, dolne w żuchwie; kły dłuższe, jeden złoty
  const ivory = mat(0xa08664, { rough: 0.42, stain: 0x3a1a12, stainK: 0.8, bump: 3, rep: 1 }), gold = mat(0xb07a2a, { rough: 0.35, metal: 0.7, stainK: 0.2, bump: 2 }), r = rng(4);
  const row = (n, y, up, parent, off, rx, rz, z0) => { for (let i = 0; i < n; i++) { const u = (i + 0.5) / n * 2 - 1, a = u * 1.22, fang = Math.abs(Math.abs(u) - 0.56) < 0.12, h = (fang ? 5.4 : 3.4) + r() * 0.5, w = (fang ? 1.25 : 1.12) * (1 - 0.15 * Math.abs(u));
    const g = new THREE.CylinderGeometry(w * 0.95, fang ? 0.12 : w * 0.72, h, 10, 6); const q = mesh(g, up === 1 && i === 3 ? gold : ivory, parent, Math.sin(a) * rx + off[0], y - up * h / 2 + off[1], Math.cos(a) * rz + z0 + off[2]); q.rotation.set(up > 0 ? 0 : Math.PI, 0, (r() - 0.5) * 0.12 + (up > 0 ? 1 : -1) * u * 0.05); q.scale.z = 0.72; } };
  row(12, -12.8, 1, head, [0, 0, 0], 7.4, 7.6, 3.6); row(12, -19.2, -1, jaw, [0, 4, 4], 7.0, 7.4, 3.4);
  const black = new THREE.MeshBasicMaterial({ color: 0x050104 }); mesh(new THREE.SphereGeometry(1, 24, 16), black, head, 0, -13, -2).scale.set(8.4, 7, 5.6);
  const eyes = [-1, 1].map((q) => { const m = new THREE.MeshBasicMaterial({ color: 0x000000 }), e = mesh(new THREE.SphereGeometry(1.75, 20, 14), m, head, q * 6.0, 0.1, 8.0); e.castShadow = false; const l = new THREE.PointLight(0xff3a18, 0, 2.2, 1.4); l.position.set(q * 6.2, 0, 13.5); head.add(l); return { m, l, e, q }; });
  const mouth = new THREE.PointLight(0xff2a14, 0, 5, 1.5); mouth.position.set(0, -15, 8); head.add(mouth);
  const horns = [-1, 1].map((q, i) => horn(S, q, CUT[i], head));
  // kark z kręgów, garnitur, koszula, krawat, klapy, wpinka firmy
  const vb = mat(0x6d5a56, { rough: 0.8, bump: 6, stainK: 0.8 }); for (let i = 0; i < 6; i++) { const v = mesh(new THREE.CylinderGeometry(3.7, 4.2, 2.3, 14), vb, body, 0, -15 - i * 3.4, -5 + i * 0.3); mesh(new THREE.ConeGeometry(1.1, 5, 8), vb, v, 0, 0, 0).rotation.z = 1.57; }
  const wool = mat(0x24222e, { rough: 0.92, metal: 0, bump: 3, rep: 3, stainK: 0.15, stain: 0x100d14 }), satin = mat(0x34313f, { rough: 0.7, metal: 0.05, bump: 2.5, rep: 2.5, stainK: 0.2, stain: 0x14101a, side: THREE.DoubleSide }), shirt = mat(0x9c919a, { rough: 0.85, metal: 0, bump: 3, stain: 0x4a0c12, stainK: 0.7, side: THREE.DoubleSide }), silk = mat(0x8c0d14, { rough: 0.5, metal: 0, bump: 2, rep: 1.4, stain: 0x3a060a, stainK: 0.5, side: THREE.DoubleSide });
  const tg = sculpt(torsoF, [-54, -80, -26], [54, -22, 12], 1.25); { const p = tg.attributes.position, uv = tg.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) * 0.04, p.getY(i) * 0.04 + p.getZ(i) * 0.03); } mesh(tg, wool, body);
  drape(S, torsoF, path([-10.5, -31], [-0.5, -66]), path([10.5, -31], [0.5, -66]), shirt, body, 0.5);
  const tie = new THREE.Group(); body.add(tie); drape(S, torsoF, path([-2.0, -36], [-3.4, -50], [-4.6, -66]), path([2.0, -36], [3.4, -50], [4.6, -66]), silk, tie, 1.9);
  { const s = new THREE.Shape(); s.moveTo(-3.6, 2.4); s.lineTo(3.6, 2.4); s.lineTo(2.2, -2.6); s.lineTo(-2.2, -2.6); s.closePath(); const g = new THREE.ExtrudeGeometry(s, { depth: 1.6, bevelSize: 0.7, bevelThickness: 0.9, bevelSegments: 3 }); mesh(g, silk, tie, 0, -34.2, surfaceZ(torsoF, 0, -35) + 1.0); }
  for (const w of [(f) => f, mir]) { drape(S, torsoF, w(path([1.6, -30.6], [2.4, -33.6], [5.8, -40.8])), w(path([12, -26.6], [13.6, -31], [6.4, -41])), shirt, body, 3.0);          // kołnierzyk
    drape(S, torsoF, w(path([12.4, -27.5], [8.6, -42], [0.4, -66])), w(path([17.4, -28.5], [20.6, -37.5], [16.6, -39], [22.6, -41.6], [14, -54], [1.4, -67])), satin, body, 1.7); }     // klapa z wcięciem
  const pin = new THREE.Group(); pin.position.set(17.2, -44.4, surfaceZ(torsoF, 17.2, -44.4) + 2.4); pin.rotation.y = 0.35; body.add(pin); mesh(new THREE.TorusGeometry(1.35, 0.42, 8, 20, Math.PI), gold, pin).rotation.z = Math.PI;
  for (const q of [-1, 1]) { mesh(new THREE.CylinderGeometry(0.42, 0.42, 1.8, 8), gold, pin, q * 1.35, 0.9, 0); const c = mesh(new THREE.ConeGeometry(0.5, 1.5, 8), gold, pin, q * 1.75, 2.3, 0); c.rotation.z = -q * 0.55; }     // „U” z rogami
  return { head, body, jaw, tie, eyes, mouth, horns, skull, ivory, gold };
}

/** Rzeczy wyrzucane z ust: monety z rogatym „U”, kości, małe czaszki, świadectwa udziałów. */
function makeLoot(S, r, boss) {
  const R = (a, b) => lerp(a, b, r()), cv = (w, h, f) => { const c = document.createElement('canvas'); c.width = w; c.height = h; f(c.getContext('2d')); const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; return t; };
  const face = cv(128, 128, (x) => { x.fillStyle = '#a8752c'; x.fillRect(0, 0, 128, 128); x.strokeStyle = '#4a2c10'; x.lineWidth = 7; x.beginPath(); x.arc(64, 64, 50, 0, 7); x.stroke(); x.lineWidth = 13; x.beginPath(); x.moveTo(42, 40); x.lineTo(42, 68); x.arc(64, 68, 22, Math.PI, 0, true); x.lineTo(86, 40); x.stroke(); x.lineWidth = 7; x.beginPath(); x.moveTo(42, 40); x.lineTo(30, 26); x.moveTo(86, 40); x.lineTo(98, 26); x.stroke(); });
  const gold = new THREE.MeshStandardMaterial({ color: 0xc08a3a, roughness: 0.4, metalness: 0.55 }), coinM = new THREE.MeshStandardMaterial({ map: face, bumpMap: face, bumpScale: 4, roughness: 0.42, metalness: 0.45 });
  const paper = cv(256, 180, (x) => { x.fillStyle = '#b9a48e'; x.fillRect(0, 0, 256, 180); x.strokeStyle = '#5a3a34'; x.lineWidth = 5; x.strokeRect(11, 11, 234, 158); x.lineWidth = 2; x.strokeRect(19, 19, 218, 142); x.fillStyle = '#3a2426'; x.font = 'bold 25px serif'; x.textAlign = 'center'; x.fillText('UNDEVIL INC.', 128, 54);
    for (let i = 0; i < 5; i++) x.fillRect(36, 74 + i * 14, i === 4 ? 80 : 184, 4); x.fillStyle = '#8a1016'; x.beginPath(); x.arc(196, 132, 21, 0, 7); x.fill(); x.fillStyle = 'rgba(90,8,14,.85)'; for (const [a, b, c] of [[30, 150, 26], [70, 168, 18], [240, 20, 24]]) { x.beginPath(); x.arc(a, b, c, 0, 7); x.fill(); } });
  const pm = new THREE.MeshStandardMaterial({ map: paper, side: THREE.DoubleSide, roughness: 0.9 }), bm = S.mat(0x9a836c, { rough: 0.7, bump: 4, stain: 0x5a0a10, stainK: 0.9, rep: 1 });
  const coinG = new THREE.CylinderGeometry(0.27, 0.27, 0.06, 24), femur = sculpt((x, y, z) => { let d = cap(x, y, z, [0, -7, 0], [0, 7, 0], 1.15, 1.15); for (const [a, b] of [[1.3, 7.8], [-1.3, 7.8], [1.3, -7.8], [-1.3, -7.8]]) d = sm(d, Math.hypot(x - a, y - b, z) - 1.75, 1.2); return d; }, [-5, -11, -4], [5, 11, 4], 0.6);
  const rib = new THREE.TorusGeometry(0.42, 0.055, 7, 20, 2.6), sheet = new THREE.PlaneGeometry(1.15, 0.8, 12, 8); { const p = sheet.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, 0.12 * Math.sin(p.getX(i) * 4.2) + 0.1 * p.getY(i) ** 2 * 3); sheet.computeVertexNormals(); }
  const list = [], put = (m, s, t0, a, sp, z, g, drag) => { m.scale.multiplyScalar(s); m.visible = false; m.castShadow = false; S.scene.add(m); list.push({ m, t0, v: V(Math.sin(a) * sp, Math.cos(a) * sp, z), w: V(R(-9, 9), R(-9, 9), R(-6, 6)), r0: V(R(0, 6), R(0, 6), R(0, 6)), g, drag, dx: R(-0.35, 0.35) }); };
  const side = (a, b) => R(a, b) * (r() < 0.5 ? -1 : 1);     // na boki i w dół – twarz szefa zostaje odsłonięta
  for (let i = 0; i < 58; i++) put(new THREE.Mesh(coinG, [gold, coinM, coinM]), R(0.85, 1.35), (i < 26 ? T.hit : T.hit2) + R(0, i < 26 ? 0.35 : 0.22), side(0.75, 1.9), R(5, 15), R(1, 8), 15, 0.7);
  for (let i = 0; i < 18; i++) put(new THREE.Mesh(femur, bm), R(0.06, 0.1), (i < 11 ? T.hit : T.hit2) + R(0, 0.25), side(0.95, 2.0), R(6, 13), R(1, 7), 15, 0.7);
  for (let i = 0; i < 9; i++) put(new THREE.Mesh(rib, bm), R(0.9, 1.5), T.hit + R(0, 0.5), side(0.95, 2.0), R(6, 12), R(1, 7), 15, 0.7);
  for (let i = 0; i < 4; i++) { const m = new THREE.Mesh(boss.skull.geometry, bm); put(m, R(0.026, 0.034), T.hit + 0.03 + i * 0.09, [-1.15, 1.0, -1.7, 1.6][i], R(8, 12), R(3, 6), 14, 0.7); }
  for (let i = 0; i < 12; i++) put(new THREE.Mesh(sheet, pm), R(0.85, 1.2), (i < 6 ? T.hit : T.hit2) + R(0, 0.2), side(0.55, 1.4), R(11, 20), R(0, 4), 5, 2.2);
  return (t, from) => { for (const o of list) { const a = t - o.t0; o.m.visible = a > 0 && a < 1.6; if (!o.m.visible) continue; const k = (1 - Math.exp(-o.drag * a)) / o.drag; o.m.position.copy(from).addScaledVector(o.v, k); o.m.position.x += o.dx + (o.g < 8 ? Math.sin(a * 5 + o.r0.x) * 0.3 * a : 0); o.m.position.y -= 0.5 * o.g * a * a; o.m.rotation.set(o.r0.x + o.w.x * k, o.r0.y + o.w.y * k, o.r0.z + o.w.z * k); if (o.m.position.y < -7) o.m.visible = false; } };
}

export function make() {
  const S = stage({ tint: 0xb02a14, rim: 0xff4a1e, key: 3.3, exposure: 1.05 }), r = rng(23), R = (a, b) => lerp(a, b, r()), boss = makeBoss(S), loot = makeLoot(S, r, boss);
  S.backdrop({ glow: 0x5a1a14, mist: 0x2c2440, at: [0.5, 0.40], r: 0.34, draw(x, w, h) { x.fillStyle = '#000'; x.strokeStyle = '#000';          // sala zarządu: okna, chorągwie, kolumny
    for (const [a, b] of [[-10, 96], [232, 292], [732, 792], [928, 1040]]) { x.fillRect(a, 0, b - a, h); x.fillRect(a - 14, 150, b - a + 28, 26); x.fillRect(a - 16, h * 0.78, b - a + 32, 50); }
    x.fillRect(0, 0, w, 44); x.lineWidth = 30; for (const [c, rx] of [[164, 74], [512, 226], [860, 74]]) { x.beginPath(); x.ellipse(c, 190, rx, rx > 100 ? 160 : 110, 0, Math.PI, 0); x.stroke(); }
    x.lineWidth = 9; for (const c of [440, 512, 584]) { x.beginPath(); x.moveTo(c, 40); x.lineTo(c, h * 0.8); x.stroke(); } for (const y of [250, 390]) { x.beginPath(); x.moveTo(292, y); x.lineTo(732, y); x.stroke(); }
    for (const c of [164, 860]) { x.beginPath(); x.moveTo(c - 40, 90); x.lineTo(c + 40, 90); x.lineTo(c + 40, 500); x.lineTo(c, 450); x.lineTo(c - 40, 500); x.closePath(); x.fill(); }
    x.fillRect(0, h * 0.84, w, h * 0.16); } });
  const smoke = S.puffs('back', { max: 120 }), glow = S.puffs('back', { max: 40, soft: true, order: -5 }), mist = S.puffs('front', { max: 260 }), spark = S.puffs('front', { max: 700, soft: true, order: 3 });
  const blood = S.fluid({ ...BLOOD, max: 9000 }), gob = S.fluid({ ...LENS, max: 900 });
  const lamp = new THREE.PointLight(0xff4a1c, 0, 16, 1.6); lamp.position.set(0.3, CY + 1.2, -3); S.scene.add(lamp);
  const flash = new THREE.PointLight(0xffa070, 0, 18, 1.5); flash.position.set(0, CY + 2.4, 3.4); S.scene.add(flash);

  // --- krew: wachlarze z ust w dół i na boki (twarz zostaje odsłonięta), przy drugim uderzeniu od nowa, mocniej
  const from = V(0, CY - 1.55, 0.95), gush = [], wave = (at, k) => {
    for (const [a0, a1, sp, m, rr, z0, z1] of [[2.5, 3.8, 13, 9, 0.62, 7, 12], [1.75, 2.7, 17, 8, 0.5, 4, 9], [3.6, 4.55, 17, 8, 0.5, 4, 9], [1.25, 1.85, 20, 7, 0.42, 1, 5], [4.45, 5.05, 20, 7, 0.42, 1, 5]])
      gush.push(fan({ p: from.clone().add(V(Math.sin((a0 + a1) / 2) * 0.3, 0, 0)), a0, a1, sp: sp * k, m, r: rr * k, z: [z0, z1], t0: at + r() * 0.03, dur: R(0.18, 0.3), life: R(0.8, 1.2), tear: R(0.42, 0.6) }, r));
    for (let i = 0; i < 9; i++) { const a = lerp(1.1, 5.2, (i + r()) / 9), sp = R(12, 24) * k; gush.push(jet({ p: from, v: V(Math.sin(a) * sp, Math.cos(a) * sp, R(2, 7)), t0: at + r() * 0.06, dur: R(0.2, 0.4), r: R(0.35, 0.6) * k, tip: 0.18, wob: R(0.2, 0.8), drag: 1.8, g: 22, brk: R(0.12, 0.22), life: R(0.8, 1.2), beads: 3 + r() * 3 }, r)); } };
  wave(T.hit - 0.01, 0.95); wave(T.hit2 - 0.01, 1.1);
  const spray = drops([...Array(520)].map((_, i) => { const a = R(-2.6, 2.6), sp = R(4, 27), two = i > 230; return { p: from.clone().add(V(R(-0.5, 0.5), two ? R(0, 1) : 0, 0.2)), v: V(Math.sin(a) * sp, Math.cos(a) * sp * 0.8, R(-1, 10)), r: 0.035 + 0.28 * r() ** 6, t0: (two ? T.hit2 : T.hit) + r() * 0.12, g: 22, drag: R(0.8, 2.4), life: R(0.5, 1.3), tail: 0.016 }; }));
  // strumień z ust po zębach, brodzie i krawacie; struga za strugą, żywy przez całą scenę
  const falls = [...Array(17)].map((_, i) => ({ x: lerp(-0.56, 0.56, i / 16), z: R(-0.1, 0.35), r: R(0.17, 0.3), ph: i * 0.35 + r() * 0.5, sp: R(1.5, 3), d: R(0, 0.12), l: R(3.2, 5.6), out: R(0.25, 0.8), dx: R(-0.16, 0.16) + (i / 16 - 0.5) * 0.12, fi: r() }));
  const runs = [...Array(16)].map((_, i) => ({ x: R(-3.0, 3.0), y: -28 - 9 * r(), l: R(0.5, 2.2), t0: (i & 1 ? T.hit : T.hit2) + R(0.12, 0.4), v: R(1, 3), r: R(0.06, 0.14), ph: r() * 6 })).map((q) => ({ ...q, x: q.x < 0 ? q.x - 0.4 : q.x + 0.4 }));
  const lens = [[190, 700, 112, 0.09, 200, 0], [1215, 720, 126, 0.11, 200, 0], [70, 400, 40, 0.14, 120, 0], [1330, 470, 36, 0.13, 100, 0], [1180, 175, 104, 0.07, 280, 1], [160, 160, 86, 0.09, 240, 1], [880, 60, 36, 0.12, 90, 1], [430, 70, 44, 0.14, 120, 1]]
    .map(([x, y, s, d, run, two]) => splat({ x, y, s, t: (two ? T.hit2 : T.hit) + d, dir: Math.atan2(y - 520, x - 691), run, drips: s > 60 ? 4 : 2 }, r));
  // --- żar: iskry z rogów, okruchy, dym
  const base = boss.horns.map((h) => h.end.clone().multiplyScalar(K).add(V(0, CY, 0)));
  const ember = [...Array(330)].map((_, i) => { const h = i & 1, a = R(-3.1, 3.1), sp = R(1.5, 15); return { p: base[h].clone().add(V(R(-0.3, 0.3), R(-0.3, 0.5), 0)), v: V(Math.sin(a) * sp + (h ? 2 : -2), Math.cos(a) * sp * 0.9 + 2.5, R(-3, 7)), t0: T.hit2 + r() * 0.05, s: R(0.03, 0.085), life: R(0.35, 1.1), ph: r() * 6 }; });
  const leak = [...Array(70)].map((_, i) => ({ h: i & 1, s: R(0.15, 0.85), t0: R(0.95, 2.3), v: V(R(-0.8, 0.8), R(0.8, 3), R(0, 1.5)), z: R(0.02, 0.05), life: R(0.25, 0.6) }));
  const chipM = S.mat(0x3a323c, { rough: 0.7, bump: 6, stain: 0x140a10, stainK: 0.7, rep: 2 }); chipM.emissive = new THREE.Color(0xff4a10);
  const chips = [...Array(26)].map((_, i) => { const g = new THREE.IcosahedronGeometry(1, 1), q = g.attributes.position; for (let k = 0; k < q.count; k++) { const s = 1 + 0.4 * Math.sin(q.getX(k) * 5 + i * 3) * Math.cos(q.getY(k) * 4 + i); q.setXYZ(k, q.getX(k) * s, q.getY(k) * s * 0.6, q.getZ(k) * s * 0.8); } g.computeVertexNormals(); const m = S.mesh(g, chipM), a = R(-2, 2), sp = R(4, 12), h = i & 1; m.scale.setScalar(R(0.05, 0.19)); m.userData = { p: base[h], v: V(Math.sin(a) * sp + (h ? 3 : -3), Math.cos(a) * sp + 2, R(0, 8)), w: V(R(-12, 12), R(-12, 12), R(-9, 9)) }; return m; });
  const puffy = [...Array(44)].map((_, i) => ({ two: i > 17, h: i & 1, a: R(0, 6.28), d: R(0.4, 2.6), s: R(0.7, 1.9), t: R(0, 0.12), v: Math.floor(r() * 4), rot: R(0, 6), k: R(0.5, 1), z: R(-2, 1) }));
  const haze = [...Array(20)].map((_, i) => ({ x: lerp(-7.5, 7.5, i / 19), y: R(-4.4, -2.6), s: R(1.8, 3.6), v: i & 3, rot: R(0, 6), z: R(-3, 2.4), d: R(-0.5, 0.5) }));
  const veil = [...Array(22)].map((_, i) => ({ x: R(-4.5, 4.5), y: R(-3, 4.4), s: R(1.6, 3.2), v: i & 3, rot: R(0, 6), z: R(2.2, 4), d: R(0.6, 1.3) }));
  const dust = [...Array(90)].map(() => ({ x: R(-7, 7), y: R(-5, 5), z: R(-2, 5), s: R(0.015, 0.05), ph: r() * 6, v: R(0.4, 1.4) }));

  const ON = [0.17, 0.40], jawA = [[0, 0], [0.62, 0], [0.72, 0.05], [0.80, 0.02], [0.875, 0.0], [0.93, 0.80], [1.0, 0.66], [1.12, 0.70], [1.44, 0.58], [1.49, 0.50], [1.55, 0.92], [1.66, 0.74], [2.1, 0.62], [9, 0.56]];
  const track = (k, t) => { for (let i = 1; i < k.length; i++) if (t < k[i][0]) return lerp(k[i - 1][1], k[i][1], smooth((t - k[i - 1][0]) / (k[i][0] - k[i - 1][0]))); return k[k.length - 1][1]; };
  const shiver = (t, f) => Math.sin(t * f) * Math.sin(t * f * 1.7 + 1), P = V(), Q = V();
  const headPos = (t) => { const h1 = kick(t, T.hit, 7), h2 = kick(t, T.hit2, 6), come = outC(seg(t, 0, 0.7)); return V(shiver(t, 90) * 0.03 * seg(t, 0.6, 0.9) * (t < T.hit ? 1 : 0), CY + 0.35 * h1 + 0.22 * h2 - 0.25 * (1 - come), lerp(-2.2, 0, come) + 0.5 * h1); };

  return S.ready(T, (t) => {
    const h = t - T.hit, g = t - T.hit2, b1 = kick(t, T.hit, 7), b2 = kick(t, T.hit2, 6), pre = smooth(seg(t, 0.45, T.hit)), burn = clamp(0.12 * seg(t, 0.35, 0.9) + 0.9 * inC(seg(t, 0.95, T.hit2))), eye = ON.map((o) => (t < o ? 0 : lerp(0.8, 1, 0.5 + 0.5 * Math.sin(t * 31 + o * 9)) * seg(t, o, o + 0.05) + 1.6 * kick(t, o, 11)));
    // kamera: najazd na oczy, odrzut szczęki, drugi odrzut i odjazd do pełnego kadru
    const z = h < 0 ? lerp(0.96, 0.60, smooth(seg(t, 0.05, T.hit))) : g < 0 ? lerp(0.60, 0.84, outC(seg(h, 0, 0.16))) - 0.05 * smooth(seg(t, 1.12, T.hit2)) : lerp(0.79, 1.0, outC(seg(g, 0, 0.18))) + 0.05 * seg(g, 0.15, 1);
    const ly = h < 0 ? lerp(0.35, CY + 0.15, smooth(seg(t, 0, T.hit))) : g < 0 ? lerp(CY + 0.15, 0.55, outC(seg(h, 0, 0.2))) : lerp(0.55, 0, outC(seg(g, 0, 0.22)));
    S.state.look = V(lerp(0.25, 0, pre), ly, 0); S.state.pos = V(lerp(1.5, -0.5, smooth(seg(t, 0, 1.7))), ly + lerp(-1.6, 0.5, smooth(seg(t, 0, 1.6))), z * 17.66);
    const hp = headPos(t); boss.head.position.copy(hp); boss.head.rotation.set(lerp(0.34, 0.04, smooth(seg(t, 0, 0.6))) - 0.3 * b1 - 0.22 * b2 + 0.05 * Math.sin(t * 3), 0.05 * Math.sin(t * 2.2 + 1) + 0.05 * b2, 0.03 * Math.sin(t * 2.7) - 0.05 * b1 + 0.07 * b2);
    boss.body.position.set(0, CY - 0.25 * (1 - outC(seg(t, 0, 0.7))) - 0.12 * b1 - 0.1 * b2, lerp(-2.2, 0, outC(seg(t, 0, 0.7)))); boss.jaw.rotation.x = track(jawA, t) + 0.03 * Math.sin(t * 26) * (h > 0 ? 1 : 0); boss.jaw.position.y = -4 - 2.2 * clamp(boss.jaw.rotation.x / 0.6); boss.tie.rotation.x = -0.05 * b1; boss.tie.rotation.z = 0.05 * Math.sin(t * 9) * (b1 + b2);
    boss.eyes.forEach((e, i) => { const k = eye[i] + (b1 + b2) * 0.8; e.m.color.setRGB(Math.min(3, 2.1 * k), Math.min(1.5, 0.42 * k * k), 0.1 * k * k); e.e.scale.setScalar(0.35 + 0.65 * Math.min(1.15, k)); e.l.intensity = 2.4 * k; }); boss.mouth.intensity = 5 * seg(h, 0, 0.05) + 9 * (b1 + b2);
    for (const q of boss.horns) { q.u.hot.value = g < 0 ? burn : 0.35 + 0.75 * Math.exp(-g * 1.7); q.u.core.value = g < 0 ? inC(seg(t, 1.2, T.hit2)) : 0.55 + 0.9 * Math.exp(-g * 2.2); q.u.broke.value = g >= 0 ? 1 : 0; }
    boss.horns.forEach((q, i) => { const d = i ? 1 : -1, a = Math.max(0, g); q.tip.visible = g >= 0; P.copy(q.mid).multiplyScalar(K).applyEuler(boss.head.rotation).add(hp); q.tip.position.copy(P).add(V(d * 5.2 * a, (i ? 5.6 : 4.4) * a - 7 * a * a, 4.4 * a)); q.tip.rotation.set(-3 * a, d * 2.4 * a, -d * 6.5 * a); });
    chipM.emissiveIntensity = 1.5 * Math.exp(-Math.max(0, g) * 4.5); for (const m of chips) { const u = m.userData; m.visible = g > 0; if (!m.visible) continue; m.position.copy(u.p).addScaledVector(u.v, g * 0.9); m.position.y -= 8 * g * g; m.rotation.set(u.w.x * g, u.w.y * g, u.w.z * g); }
    lamp.intensity = 16 + 14 * pre + 30 * burn + 70 * b1 + 120 * b2; flash.intensity = kick(t, T.hit, 15) * 18 + kick(t, T.hit2, 13) * 46; S.state.key = lerp(0.5, 1, smooth(seg(t, 0.02, 0.45))) + 0.35 * (b1 + b2); S.state.back = 0.95 + 0.3 * pre + 0.5 * burn + 1.0 * (b1 + b2);
    loot(t, from);

    blood.begin(); for (const s of gush) s(blood, t); spray(blood, t);
    if (h > 0) { const tilt = boss.jaw.rotation.x; for (const f of falls) { const a = h - f.d; if (a <= 0) continue; const n = 10, len = Math.min(f.l, 9 * a + 10 * a * a), pulse = 0.75 + 0.35 * b1 + 0.45 * b2 + 0.1 * Math.sin(t * 9 + f.ph), dry = lerp(1, 0.5, smooth(seg(t, 1.7, 2.4))); let ok = false;
        for (let i = 0; i <= n; i++) { const u = i === 0 ? 0 : Math.min(1, (i - 1 + (f.fi + t * 4.3) % 1) / (n - 1)), d = u * len, over = smooth(clamp(d / 0.9)); P.set(f.x * (1 + 0.12 * over) + f.dx * d + Math.sin(d * 1.6 - t * 9 + f.ph) * 0.05 * (0.2 + d * 0.35), hp.y - 1.42 - 0.2 * tilt - d + 0.35 * over, hp.z + 0.62 + f.z + (0.5 + f.out * 0.8) * over * (0.7 + 0.5 * tilt) - 0.05 * d);
          const rr = f.r * pulse * dry * lerp(1.45, 0.4, u ** 1.3) * (0.95 + 0.12 * Math.sin(d * 1.3 - t * 10 + f.fi * 40)); if (ok) blood.put(Q, P, blood.last, rr); Q.copy(P); blood.last = rr; ok = true; } blood.drop(P, blood.last * 1.3); } }
    for (const q of runs) { const l = Math.min(q.l, q.v * Math.max(0, t - q.t0)); if (l <= 0) continue; const n = 7, pt = (k) => { const yy = q.y - l / K * k / n, xx = q.x / K + Math.sin(k * 0.6 + q.ph) * 0.6; return V(xx * K, CY + yy * K, (surfaceZ(torsoF, xx, yy) + 1.2) * K + boss.body.position.z); }; for (let k = 0; k < n; k++) blood.put(pt(k), pt(k + 1), q.r * (1.5 - k / n * 0.8), q.r * (1.5 - (k + 1) / n * 0.8)); blood.drop(pt(n), q.r); }
    if (h > 0.12) for (let i = 0; i < 46; i++) { const x = lerp(-8, 8, i / 45), up = smooth(seg(t, T.hit + 0.12, T.hit + 0.6)) * 1.0 + smooth(seg(t, T.hit2 + 0.05, T.hit2 + 0.4)) * 0.75, y = -6.3 + up + 0.26 * Math.sin(x * 1.3 + t * 5) + 0.18 * Math.sin(x * 2.9 - t * 7) + 0.4 * Math.exp(-(((Math.abs(x) - 9 * (h - 0.1)) / 1.2) ** 2)); blood.drop(V(x, y, 2.2), 0.62); blood.drop(V(x + 0.2, y - 0.7, 2.4), 0.75); }   // fala wzbiera u dołu kadru
    blood.end();
    gob.begin(); for (const q of lens) q(gob, S, t); gob.end();

    const eyeAt = (e) => P.set(e.q * 6.0, 0.1, 10.5).multiplyScalar(K).applyEuler(boss.head.rotation).add(hp).clone(), hornAt = (q, s) => P.copy(boss.horns[q].cv.getPointAt(s)).multiplyScalar(K).applyEuler(boss.head.rotation).add(hp).clone();
    glow.begin(); glow.put({ p: V(0, CY + 0.6, -3.4), s: 5 + b1 * 2 + b2 * 3, a: 0.22 + 0.12 * pre + 0.16 * burn + 0.3 * b1 + 0.45 * b2, c: 0xb03a1a, add: 1 }); glow.put({ p: V(0, CY + 1.4, -3), s: 2.8 + b2 * 2.5, a: 0.10 + 0.14 * burn + 0.25 * b1 + 0.55 * b2, c: 0xff7a3a, add: 1 }); glow.end();
    smoke.begin(); for (const q of haze) smoke.put({ p: V(q.x + q.d * t, q.y + 1.4, q.z - 3), s: q.s * 1.5, rot: q.rot + t * 0.1 * q.d, a: 0.42, c: 0x4a2f48, v: q.v });
    for (const q of puffy) { const a = t - q.t - (q.two ? T.hit2 : T.hit); if (a < 0) continue; const e = outC(seg(a, 0, 0.6)), c = q.two ? base[q.h] : from; smoke.put({ p: V(c.x + Math.cos(q.a) * q.d * e, c.y + Math.sin(q.a) * q.d * 0.8 * e + 0.7 * a, -1.6), s: q.s * (0.6 + e * 1.4), rot: q.rot + a * 0.4, a: q.k * 0.7 * (1 - seg(a, 0.15, 1.0)), c: q.two ? 0x5a2a20 : 0x5a1220, k: 1 + 2 * kick(a, 0, 9), v: q.v, add: 0.1 }); }
    for (let i = 0; i < 26; i++) { const u = (i * 0.618) % 1, c = (t * 1.1 + u) % 1, q = i & 1, s = CUT[q] * (0.6 + 0.4 * ((i * 0.37) % 1)); const p = hornAt(q, s); smoke.put({ p: V(p.x + Math.sin(i + t * 2) * 0.25 * c, p.y + 2.2 * c, p.z - 0.5), s: 0.35 + 0.9 * c, rot: i + t, a: 0.5 * burn * Math.sin(c * 3.14) + (g > 0 ? 0.3 * Math.sin(c * 3.14) : 0), c: 0x5a3a44, v: i & 3 }); } smoke.end();
    mist.begin(); for (const q of haze) mist.put({ p: V(q.x * 0.9 - q.d * t, q.y - 0.7, q.z + 1.5), s: q.s, rot: -q.rot + t * 0.12 * q.d, a: 0.2, c: 0x3a2838, v: q.v });
    for (const q of veil) { const e = seg(t, 0, 0.6); if (e < 1) mist.put({ p: V(q.x * (1 + 1.3 * e * q.d), q.y + 0.6 * e, q.z), s: q.s * (1 + 0.5 * e), rot: q.rot + 0.5 * e, a: 0.42 * (1 - e) ** 1.2, c: 0x2c2338, v: q.v }); }        // ciemność rozstępuje się przed nim
    puffy.forEach((q, i) => { const a = t - q.t - (q.two ? T.hit2 : T.hit); if (a < 0 || i % 3) return; const e = outC(seg(a, 0, 0.45)), c = q.two ? base[q.h] : from; mist.put({ p: V(c.x + Math.cos(q.a + 1) * q.d * e, c.y + Math.sin(q.a + 1) * q.d * 0.7 * e, 2), s: q.s * (0.5 + e), rot: -q.rot, a: q.k * 0.26 * (1 - seg(a, 0.05, 0.5)), c: q.two ? 0x5a2214 : 0x5a0a12, k: 1 + 2 * kick(a, 0, 10), v: q.v, add: 0.25 }); }); mist.end();
    spark.begin(); for (const q of dust) spark.put({ p: V(q.x + Math.sin(t * 2 + q.ph) * 0.2, q.y + q.v * t, q.z), s: q.s, a: 0.75 * (0.5 + 0.5 * Math.sin(t * 6 + q.ph)), c: 0xff8a4a, add: 1 });
    boss.eyes.forEach((e, i) => { const k = eye[i] + (b1 + b2) * 0.7, p = eyeAt(e); if (k <= 0.01) return; spark.put({ p, s: 0.34 + 0.12 * k, a: 0.5 * Math.min(1.6, k), c: 0xff6a24, add: 1 }); spark.put({ p, s: 0.75 + 0.5 * k, a: 0.16 * k, c: 0xd0301a, add: 1 }); });
    for (const q of leak) { const a = t - q.t0; if (a < 0 || a > q.life || (g > 0 && q.s > CUT[q.h])) continue; const p = hornAt(q.h, q.s).addScaledVector(q.v, a); p.z += 0.4; spark.put({ p, s: q.z * (1 - a / q.life) * 1.5, a: 1.4, c: 0xffa050, add: 1 }); }
    if (g > 0) { for (const q of ember) { const a = t - q.t0; if (a < 0 || a > q.life) continue; const k = (1 - Math.exp(-2 * a)) / 2, f = 1 - a / q.life; P.copy(q.p).addScaledVector(q.v, k); P.y -= 3.2 * a * a; P.x += Math.sin(a * 9 + q.ph) * 0.12; spark.put({ p: P, s: q.s * (0.6 + f), a: 1.5 * f, c: f > 0.6 ? 0xffc070 : 0xff6a2a, add: 1 }); }
      for (const q of [0, 1]) { const p = hornAt(q, CUT[q]); spark.put({ p, s: 0.8 + 1.5 * kick(t, T.hit2, 9), a: 0.35 + 0.65 * kick(t, T.hit2, 9), c: 0xff7a34, add: 1 }); } } spark.end();
  });
}
