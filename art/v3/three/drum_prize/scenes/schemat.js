// SCHEMAT: nóż przybija zwój do dębowego blatu (HIT) → ciężki pergamin rozwija się w dół w kurzu → krew z ostrza płynie
// rowkami siatki i sama kreśli ramkę rysunku. Środek arkusza zostaje PUSTY: rysunek Maszyny i stempel dokłada gra.
// Od `hit` + 0,6 s kamera stoi na wprost (x, y świata = px pola gry): arkusz (700, 478) ± (380, 308), pole rysunku
// (700, 450) ± (210, 175), pole stempla (790, 695) ± (250, 65). Po `slow` tylko krew dochodzi do rogów i kurz opada.
import { THREE, stage, drops, rng, V, clamp, lerp, seg, smooth, inC, outC, kick, fbm, mapTex, W, H, CAM_Z } from '../malarski.js';

const T = { hit: 0.42, land: 0.97, slow: 1.12, hold: 1.50, out: 1.53, end: 1.80 };
const SW = 7.6, TOP = 3.70, L = 6.15, U0 = 1.2, U1 = L - 0.24;       // arkusz: szerokość, górny brzeg, długość, rozwinięcie od–do
const G = 0.6, X0 = -3.3, X1 = 3.3, Y0 = 2.75, Y1 = -2.05;             // siatka i ramka (rowki)
const PIN = V(2.42, 3.05, 0), BLADE = V(0.62, 0.42, 0.62).normalize();

/** Rozwinięcie arkusza (długość leżąca na blacie). */
function unrolled(t) {
  if (t < T.hit) return U0;
  if (t > T.out) return lerp(U1, 1.0, inC(seg(t, T.out, T.end - 0.02)));
  const a = seg(t, T.hit + 0.07, T.hit + 0.55), e = a < 0.75 ? 0.86 * (a / 0.75) ** 1.7 : lerp(0.86, 1, outC((a - 0.75) / 0.25));
  const b = t - T.hit - 0.55; return lerp(U0, U1, e) - (b > 0 ? 0.16 * Math.exp(-b * 9) * Math.abs(Math.sin(b * 15)) : 0);
}

/** Pergamin: plamy, postrzępione brzegi, wyżłobiona siatka; środek czysty. Zwraca [mapa, wypukłość]. */
function parchment(S) {
  const w = 1216, h = 984, r = rng(4), px = (x) => (x + SW / 2) / SW * w, py = (y) => (TOP - y) / L * h, mk = () => { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; };
  const c = mk(), b = mk(), x = c.getContext('2d'), q = b.getContext('2d'), n1 = fbm(512, 31, 4, 6), n2 = fbm(512, 32, 16, 5), N = (n, i, j) => n[(j & 511) * 512 + (i & 511)];
  const im = x.createImageData(w, h), bm = q.createImageData(w, h);
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) {
    const k = (j * w + i) * 4, a = N(n1, i * 0.42, j * 0.42), f = N(n2, i, j), edge = Math.min(i, w - 1 - i, j, h - 1 - j);
    const tear = 5 + 26 * clamp((N(n1, i * 1.1 + 200, j * 1.1) - 0.44) * 3) + 9 * f, al = clamp((edge - tear) / 1.5), old = Math.exp(-Math.max(0, edge - tear) / 34);
    const v = clamp(0.88 + (a - 0.5) * 0.55 + (f - 0.5) * 0.22 - old * 0.42 - clamp((a - 0.60) * 5) * 0.18, 0.08, 1);
    im.data[k] = 206 * v; im.data[k + 1] = 190 * v * (1 - old * 0.12); im.data[k + 2] = 160 * v * (1 - old * 0.22); im.data[k + 3] = 255 * al;
    const g = 150 + (a - 0.5) * 120 + (f - 0.5) * 90; bm.data[k] = bm.data[k + 1] = bm.data[k + 2] = clamp(g, 0, 255); bm.data[k + 3] = 255; }
  x.putImageData(im, 0, 0); q.putImageData(bm, 0, 0); x.globalCompositeOperation = 'source-atop';
  const line = (x0, y0, x1, y1, lw, a) => { for (const [cx, col, wd] of [[x, `rgba(62,24,22,${a})`, lw], [q, `rgba(20,20,20,${Math.min(1, a * 1.6)})`, lw + 1.6]]) {
    cx.strokeStyle = col; cx.lineWidth = wd; cx.beginPath(); cx.moveTo(px(x0), py(y0)); const n = 12;
    for (let i = 1; i <= n; i++) cx.lineTo(px(lerp(x0, x1, i / n)) + (r() - 0.5) * 1.6, py(lerp(y0, y1, i / n)) + (r() - 0.5) * 1.6); cx.stroke(); } };
  for (let i = 0; i <= 11; i++) line(X0 + i * G, Y0, X0 + i * G, Y1, 2.2, 0.26); for (let j = 0; j <= 8; j++) line(X0, Y0 - j * G, X1, Y0 - j * G, 2.2, 0.26);
  line(X0, Y0, X1, Y0, 6, 0.6); line(X0, Y1, X1, Y1, 6, 0.6); line(X0, Y0, X0, Y1, 6, 0.6); line(X1, Y0, X1, Y1, 6, 0.6);
  line(X0, Y0 + 0.36, X1, Y0 + 0.36, 3, 0.45);
  for (let k = 0; k < 7; k++) line(X0 + 0.1, Y0 + 0.29 - (k % 2) * 0.13, X0 + 0.5 + r() * 1.6, Y0 + 0.28 - (k % 2) * 0.13, 2.5, 0.4);     // dopiski kreślarza (bez liter)
  for (const [cx, cy, rr] of CIRC) for (const o of [x, q]) { o.strokeStyle = 'rgba(62,24,22,0.55)'; o.lineWidth = 3.5; o.beginPath(); o.arc(px(cx), py(cy), rr / SW * w, 0, 7); o.stroke(); }
  for (let k = 0; k < 5; k++) { const cx = r() * w, cy = r() * h, rr = 30 + r() * 90, g = x.createRadialGradient(cx, cy, rr * 0.6, cx, cy, rr); g.addColorStop(0, 'rgba(74,52,34,.03)'); g.addColorStop(0.9, 'rgba(74,52,34,.16)'); g.addColorStop(1, 'rgba(74,52,34,0)'); x.fillStyle = g; x.fillRect(0, 0, w, h); }
  const tx = (cv, srgb) => { const t = new THREE.CanvasTexture(cv); t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t; };
  return [tx(c, true), tx(b, false)];
}
const CIRC = [[-2.7, 2.15, 0.42], [-2.7, -1.45, 0.36]];

function makeSheet(S) {
  const [map, bump] = parchment(S), m = new THREE.MeshStandardMaterial({ map, bumpMap: bump, bumpScale: 5, roughness: 0.82, metalness: 0, side: THREE.DoubleSide, alphaTest: 0.5 });
  const NX = 60, NY = 190, g = new THREE.PlaneGeometry(1, 1, NX, NY), p = g.attributes.position, q = S.mesh(g, m);
  const TH = 0.10, R0 = 0.24;
  return { mesh: q, set(u, t, v) {
    const left = Math.max(0, L - u), R = Math.sqrt(R0 * R0 + left * TH / Math.PI);
    for (let j = 0; j <= NY; j++) { const s = j / NY * L; let y, z, on = 0;
      if (s <= u) { y = TOP - s; z = 0.03; on = 1; } else { const k = Math.sqrt(Math.max(0.01, R * R - (s - u) * TH / Math.PI)), a = (R - k) * 2 * Math.PI / TH; y = TOP - u - k * Math.sin(a) ; z = 0.03 + R - k * Math.cos(a); }
      for (let i = 0; i <= NX; i++) { const x = (i / NX - 0.5) * SW, e = Math.abs(x) / (SW / 2), free = clamp(s / 1.2), d = u - s;
        // fala biegnie przed wałkiem, brzegi odstają i osiadają
        const wave = on * free * (0.10 * v * Math.sin(d * 3.2 + x * 0.5) ** 2 * Math.exp(-d * 0.55) + 0.05 * e ** 6 * (1 + v * 2.5) + 0.012 * Math.sin(x * 1.7 + s * 1.3));
        p.setXYZ(j * (NX + 1) + i, x * (1 + 0.004 * Math.sin(s * 3)), y + (on ? 0 : 0.03 * Math.sin(x * 1.3) * v), z + wave); } }
    p.needsUpdate = true; g.computeVertexNormals(); return { y: TOP - u, R }; } };
}

/** Rzeźnicki nóż: ostrze ze szlifem, jelec, drewniana rękojeść z nitami. Czubek w (0,0,0), oś +Y. */
function makeKnife(S) {
  const g = new THREE.Group(), steel = S.mat(0x8f8794, { stain: 0x5a0a10, stainK: 1, rough: 0.34, metal: 0.65, bump: 2.5, rep: 0.6 }), iron = S.mat(0x3a3440, { stainK: 0.6, rough: 0.5, metal: 0.5, bump: 4 }), wood = S.mat(0x4a3630, { stain: 0x1c0c0c, stainK: 0.8, rough: 0.6, metal: 0, bump: 9, rep: 0.7 });
  const s = new THREE.Shape(); s.moveTo(0.02, -0.3); s.quadraticCurveTo(0.42, 0.35, 0.40, 1.1); s.lineTo(0.36, 2.15); s.lineTo(-0.26, 2.15); s.lineTo(-0.27, 0.8); s.quadraticCurveTo(-0.22, 0.1, 0.02, -0.3);
  const b = new THREE.ExtrudeGeometry(s, { depth: 0.02, bevelSize: 0.13, bevelThickness: 0.075, bevelSegments: 2, bevelOffset: -0.13, curveSegments: 20 }); b.translate(0, 0, -0.01); S.mesh(b, steel, g);
  const guard = S.mesh(new THREE.CapsuleGeometry(0.13, 0.85, 6, 14), iron, g, 0.05, 2.24, 0); guard.rotation.z = Math.PI / 2; guard.scale.z = 1.3;
  const prof = [[0.17, 0], [0.24, 0.12], [0.21, 0.5], [0.26, 0.95], [0.21, 1.35], [0.27, 1.65], [0.30, 1.85], [0.22, 2.0], [0, 2.04]].map(([x, y]) => new THREE.Vector2(x, y));
  const h = S.mesh(new THREE.LatheGeometry(new THREE.SplineCurve(prof).getPoints(40), 24), wood, g, 0.05, 2.32, 0); h.scale.z = 0.8;
  for (const y of [2.75, 3.25, 3.8]) { const n = S.mesh(new THREE.SphereGeometry(0.075, 12, 8), steel, g, 0.05, y, 0.19); n.scale.z = 0.6; }
  const y = BLADE.clone(), z = V(0, 0, 1).addScaledVector(y, -y.z).normalize(), x = y.clone().cross(z); g.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, y, z)); g.userData.q = g.quaternion.clone();
  g.scale.setScalar(0.9); S.scene.add(g); return g;
}

/** Blat z dębowych desek; gaśnie ku brzegom kadru (maska w układzie ekranu). */
function makeTable(S) {
  const n1 = fbm(512, 41, 4, 6), n2 = fbm(512, 42, 32, 4), grain = (i, x, y) => { const w = n1[(y >> 1) * 512 + (x >> 2)] * 5 + y / 512 * 7, l = 0.5 + 0.5 * Math.sin(w * 5 + n1[i] * 3), f = n2[((y * 5) & 511) * 512 + (x >> 3)]; return clamp(0.2 + l * 0.34 + f * 0.42); };
  const map = mapTex(512, (i, x, y) => { const g = grain(i, x, y), k = 0.45 + g * 0.7; return [0.300 * k, 0.262 * k, 0.285 * k]; }, true), bump = mapTex(512, (i, x, y) => { const g = grain(i, x, y); return [g, g, g]; });
  const m = new THREE.MeshStandardMaterial({ map, bumpMap: bump, bumpScale: 5, roughness: 0.8, metalness: 0, transparent: true });
  m.onBeforeCompile = (s) => { s.fragmentShader = s.fragmentShader.replace('#include <opaque_fragment>', `#include <opaque_fragment>
    vec2 e = min(gl_FragCoord.xy, vec2(${W}., ${H}.) - gl_FragCoord.xy); float nz = sin(gl_FragCoord.x * .031 + 1.) * 9. + sin(gl_FragCoord.y * .043) * 9. + sin((gl_FragCoord.x + gl_FragCoord.y) * .09) * 5.;
    float fk = smoothstep(4., 105., e.x + nz) * smoothstep(4., 80., e.y + nz); gl_FragColor.a *= fk; gl_FragColor.rgb *= mix(.55, 1., fk);`); };
  const r = rng(8), nail = S.mat(0x3d3742, { stainK: 0.7, rough: 0.5, metal: 0.5, bump: 5 });
  for (let k = 0; k < 10; k++) { const h = 1.70, y = -8 + k * 1.78, g = new THREE.BoxGeometry(22, h, 0.5, 40, 18, 1), p = g.attributes.position, uv = g.attributes.uv, o = r(), d = r() * 0.05;
    for (let i = 0; i < p.count; i++) { const ex = Math.abs(p.getY(i)) / (h / 2); if (p.getZ(i) > 0) p.setZ(i, 0.25 - 0.16 * smooth(clamp((ex - 0.78) / 0.22)) - 0.02 * Math.sin(p.getX(i) * 0.9 + k)); uv.setXY(i, p.getX(i) / 9 + o, p.getY(i) / h * 0.92 + 0.5 + k * 0.37); }
    g.computeVertexNormals(); S.mesh(g, m, S.scene, 0, y, -0.29 - d);
    for (const x of [-5.9, 5.7]) { const q = S.mesh(new THREE.SphereGeometry(0.15, 14, 8), nail, S.scene, x + r() * 0.3, y + 0.35 * (k % 2 ? 1 : -1), -0.05); q.scale.z = 0.5; } }
}

/** Rzeczy na blacie: świeca, cyrkiel, zwoje w cieniu. */
function makeProps(S) {
  const wax = S.mat(0x7d7266, { stain: 0x3a2c2c, stainK: 0.5, rough: 0.5, metal: 0, bump: 4 }), iron = S.mat(0x55505e, { stain: 0x4a1a1c, stainK: 0.6, rough: 0.42, metal: 0.6, bump: 3 }), old = S.mat(0x5c5450, { stain: 0x2a2226, stainK: 0.4, rough: 0.85, metal: 0, bump: 8, rep: 0.6 });
  const c = new THREE.Group(); S.scene.add(c); c.position.set(-5.2, 3.0, 0);
  const pts = [[1.0, 0], [0.95, 0.05], [0.66, 0.16], [0.5, 0.3], [0.44, 0.7], [0.42, 1.3], [0.45, 1.5], [0.36, 1.52], [0.26, 1.40], [0, 1.36]].map(([x, y]) => new THREE.Vector2(x, y)), lg = new THREE.LatheGeometry(pts, 40), p = lg.attributes.position;
  for (let i = 0; i < p.count; i++) { const a = Math.atan2(p.getZ(i), p.getX(i)), y = p.getY(i), k = 1 + (0.07 * Math.sin(a * 3 + 1) + 0.05 * Math.sin(a * 7)) * clamp(1.4 - y); p.setX(i, p.getX(i) * k); p.setZ(i, p.getZ(i) * k); }
  lg.computeVertexNormals(); lg.rotateX(Math.PI / 2); S.mesh(lg, wax, c);
  const wick = S.mesh(new THREE.CylinderGeometry(0.03, 0.03, 0.25, 8), S.mat(0x120c0c), c, 0, 0, 1.45); wick.rotation.x = Math.PI / 2;
  // płomień: wydłużony ku górze ekranu (widok z góry), dwie skorupy – żar i jasny rdzeń
  const fire = new THREE.Group(); c.add(fire); fire.position.set(0, 0, 1.5); fire.quaternion.setFromUnitVectors(V(0, 1, 0), V(-0.35, 0.75, 0.55).normalize());
  const drop = [[0, 0], [0.13, 0.06], [0.2, 0.24], [0.16, 0.5], [0.07, 0.82], [0, 1.1]].map(([x, y]) => new THREE.Vector2(x, y)), fg = new THREE.LatheGeometry(new THREE.SplineCurve(drop).getPoints(24), 18);
  for (const [k, hex, m] of [[1, 0xff6a1c, 1.5], [0.62, 0xffe0a0, 3]]) { const q = new THREE.Mesh(fg, new THREE.MeshBasicMaterial({ color: new THREE.Color(hex).multiplyScalar(m), depthTest: k === 1, transparent: k < 1, side: THREE.DoubleSide })); q.scale.set(k, k, k); q.renderOrder = k < 1 ? 20 : 0; fire.add(q); }
  const d = new THREE.Group(); S.scene.add(d); d.position.set(-5.35, 0.75, 0.12); d.rotation.z = 0.10;
  for (const q of [-1, 1]) { const l = new THREE.Group(); d.add(l); l.rotation.z = q * 0.19; S.mesh(new THREE.CylinderGeometry(0.12, 0.09, 1.5, 12), iron, l, 0, -0.8, 0); S.mesh(new THREE.ConeGeometry(0.085, 1.7, 12), iron, l, 0, -2.35, 0).rotation.z = Math.PI; S.mesh(new THREE.TorusGeometry(0.12, 0.035, 8, 16), iron, l, 0, -1.5, 0).rotation.x = Math.PI / 2; }
  const j = S.mesh(new THREE.CylinderGeometry(0.27, 0.27, 0.3, 20), iron, d); j.rotation.x = Math.PI / 2; S.mesh(new THREE.CylinderGeometry(0.09, 0.09, 0.6, 12), iron, d, 0, 0.45, 0);
  for (const [x, y, a, l, r] of [[5.75, -0.6, 0.12, 5.2, 0.34], [6.35, -0.2, 0.05, 5.6, 0.4]]) { const s = S.mesh(new THREE.CylinderGeometry(r, r * 0.94, l, 26, 8), old, S.scene, x, y, r); s.rotation.z = a; }
  return { at: c.position.clone().add(V(-0.02, 0.03, 1.72)), fire };
}

export function make() {
  const S = stage({ tint: 0xb8602c, rim: 0xffa870, key: 2.5, exposure: 1.0 }), r = rng(23), R = (a, b) => lerp(a, b, r());
  makeTable(S); const { at: flame, fire } = makeProps(S), sheet = makeSheet(S), knife = makeKnife(S);
  const lamp = new THREE.PointLight(0xffc07c, 60, 16, 1.7); lamp.position.copy(flame).add(V(0.5, -0.5, 1.5)); S.scene.add(lamp);
  const thud = new THREE.PointLight(0xffe0c0, 0, 8, 1.6); thud.position.copy(PIN).add(V(-0.4, 0.2, 1.6)); S.scene.add(thud);
  const blood = S.fluid({ max: 2600, bump: 0.75, thin: 0xb01216, deep: 0x480408, glow: 0xff4a28, back: 0.35, specK: 0.9 });
  const gob = S.fluid({ layer: 'front', max: 200, deep: 0x2a0205, thin: 0x5a060a, glow: 0x8a0c10, bump: 0.16, back: 0.25, specK: 0.2, cut: 0.4, alpha: 0.85 });
  const dust = S.puffs('front', { max: 330 }), glow = S.puffs('front', { max: 200, soft: true, order: 3 });

  // --- krew w rowkach: [od, do, start (s)] – drogi idą po siatce od noża, najpierw górą, potem bokami w dół
  const SP = 13, start = T.hit + 0.13, way = [], P = (x, y) => V(x, y, 0.045);
  const path = (pts, t0, w, sp = SP) => { let t = t0; for (let i = 1; i < pts.length; i++) { const a = pts[i - 1], b = pts[i], l = a.distanceTo(b); way.push({ a, b, l, t0: t, sp, w, ph: r() * 6, last: i === pts.length - 1 }); t += l / sp; } return t; };
  const wx = 2.1, tl = start + (wx - X0) / SP, tr = start + (X1 - wx) / SP;
  path([PIN.clone().setZ(0.045), P(wx, Y0)], start - 0.05, 0.10); path([P(wx, Y0), P(X0, Y0), P(X0, Y1), P(-1.9, Y1)], start, 0.075); path([P(wx, Y0), P(X1, Y0), P(X1, Y1), P(-1.4, Y1)], start, 0.072, 12);
  path([PIN.clone().setZ(0.045), P(2.7, Y0), P(2.7, 0.35)], start, 0.085, 5.2); path([P(X0, Y0), P(X0, Y0 + 0.36), P(-1.2, Y0 + 0.36)], tl, 0.032); path([P(X1, 1.55), P(2.7, 1.55)], tr + 0.17, 0.035);
  for (let j = 1; j < 8; j++) path([P(X0, Y0 - j * G), P(X0 + (j % 2 ? 0.28 : 0.6), Y0 - j * G)], tl + j * G / SP + 0.02, 0.034, 5);     // kreski podziałki
  for (let j = 3; j < 8; j++) path([P(X1, Y0 - j * G), P(X1 - (j % 2 ? 0.28 : 0.55), Y0 - j * G)], tr + j * G / 12 + 0.02, 0.034, 5);
  for (const [cx, cy, q] of CIRC) { const n = 18, t0 = tl + (Y0 - cy) / SP + 0.03, at = (k) => P(cx - Math.cos(k / n * 6.2832) * q, cy + Math.sin(k / n * 6.2832) * q); path([...Array(n + 1)].map((_, k) => at(k)), t0, 0.036, 7);
    path([P(cx - q - 0.18, cy), P(cx + q + 0.18, cy)], t0 + 0.05, 0.026, 6); path([P(cx, cy + q + 0.18), P(cx, cy - q - 0.18)], t0 + 0.09, 0.026, 6); }
  const spray = drops([...Array(120)].map(() => { const a = R(0, 6.283), sp = R(1.5, 13); return { p: PIN.clone().add(V(0, 0, 0.2)), v: V(Math.cos(a) * sp, Math.sin(a) * sp, R(2, 9)), r: 0.02 + 0.06 * r() ** 3, t0: T.hit + r() * 0.03, g: 5, drag: 3.2, life: R(0.18, 0.5), tail: 0.03 }; }));
  // rozbryzg, który został na arkuszu (tylko przy nożu, nad ramką i z prawej)
  const spots = [...Array(46)].map(() => { const a = R(-0.7, 3.4), d = 0.25 + 1.5 * r() ** 1.6; return { x: PIN.x + Math.cos(a) * d, y: PIN.y + Math.sin(a) * d * 0.55, r: 0.018 + 0.07 * r() ** 3, t: T.hit + 0.03 + d * 0.05, dx: Math.cos(a), dy: Math.sin(a) }; }).filter((q) => q.x < 3.65 && q.y < 3.55);
  const lens = [[1210, 210, 40, 0.06], [1130, 90, 24, 0.09], [215, 940, 30, 0.12]];
  const ring = [...Array(26)].map(() => ({ a: R(0, 6.283), d: R(0.7, 2.7), s: R(0.45, 1.1), v: Math.floor(r() * 4), rot: R(0, 6), k: R(0.5, 1) }));
  const trail = [...Array(84)].map((_, i) => ({ x: R(-4.1, 4.1), f: (i + r()) / 84, s: R(0.4, 1.15), v: i & 3, rot: R(0, 6), k: R(0.35, 1), dy: R(-1.1, -0.2), dx: R(-0.4, 0.4), z: R(0.2, 1.1) }));
  const thump = [...Array(44)].map((_, i) => ({ x: lerp(-4.3, 4.3, (i + r()) / 44), s: R(0.5, 1.3), v: i & 3, rot: R(0, 6), k: R(0.4, 1), vy: R(-0.5, 2.1), y0: R(-0.3, 0.5) }));
  const haze = [...Array(14)].map((_, i) => ({ x: lerp(-6.4, 6.4, i / 13), y: (i % 2 ? -1 : 1) * R(3.6, 4.8), s: R(1.5, 2.6), v: i & 3, rot: R(0, 6), d: R(-0.6, 0.6) }));
  const motes = [...Array(64)].map(() => ({ x: R(-6.5, 6.5), y: R(-4.8, 4.8), z: R(0.8, 4), s: R(0.014, 0.04), ph: R(0, 6), v: R(-0.35, 0.25) }));
  const tEnd = T.land, uAt = (f) => { let a = T.hit + 0.05, b = tEnd; for (let k = 0; k < 14; k++) { const m = (a + b) / 2; if (unrolled(m) < lerp(U0, U1, f)) a = m; else b = m; } return a; };
  for (const q of trail) q.t = uAt(q.f);

  return S.ready(T, (t) => {
    const h = t - T.hit, u = unrolled(t), v = clamp((unrolled(t + 0.012) - unrolled(t - 0.012)) / 0.024 / 14), boom = kick(t, T.hit, 9), land = kick(t, tEnd, 8);
    // kamera: nisko nad zwojem, wstrząs, odjazd w górę nad arkusz – od T.hit + 0,62 stoi na wprost
    const k = smooth(seg(t, T.hit + 0.03, T.hit + 0.62)), near = lerp(0.70, 0.52, smooth(seg(t, 0, T.hit)));
    const lk = V(lerp(lerp(-0.1, 1.0, smooth(seg(t, 0, T.hit))), 0, k), lerp(3.25, 0, k), 0), jx = Math.sin(t * 90) * 0.05 * (boom + land * 0.35), jy = Math.cos(t * 77) * 0.09 * (boom + land * 0.5);
    lk.x += jx; lk.y += jy; S.state.look = lk; S.state.pos = V(lk.x - 1.6 * (1 - k), lk.y - 4.6 * (1 - k), CAM_Z * lerp(near, 1, k) - boom * 0.35);
    const fl = 1 + 0.12 * Math.sin(t * 31) + 0.08 * Math.sin(t * 53 + 1); lamp.intensity = 40 * fl * (1 - 0.35 * boom); thud.intensity = kick(t, T.hit, 14) * 14;

    fire.scale.set(1 + 0.1 * Math.sin(t * 43), fl + 0.06 * Math.sin(t * 71), 1); fire.children[0].position.x = 0.03 * Math.sin(t * 37);
    const roll = sheet.set(u, t, v);
    // nóż: spada wzdłuż ostrza, wbija się i drży
    const f = seg(t, 0.17, T.hit), far = (1 - inC(f)) * 7.5, wob = h > 0 ? Math.sin(h * 62) * 0.10 * Math.exp(-h * 9) : 0;
    knife.visible = t > 0.12; knife.position.copy(PIN).addScaledVector(BLADE, far).add(V(0, 0, 0.02)); knife.quaternion.setFromAxisAngle(V(0.4, -0.8, 0.3).normalize(), wob).multiply(knife.userData.q);

    blood.begin();
    if (h < 0) { for (let i = 0; i < 5; i++) blood.put(knife.position.clone().add(V(i * 0.05 - 0.1, 0.1 + i * 0.12, 0.12)), knife.position.clone().add(V(i * 0.05 - 0.1, i * 0.16 - 0.3 - i * 0.05, 0.1)), 0.05, 0.02); }
    else {
      const y1 = TOP - u + 0.12, clipY = (p) => p.y > y1;
      // kałuża pod ostrzem i krew na ostrzu
      const p = outC(seg(h, 0, 0.5)); for (let i = 0; i < 15; i++) { const a = i * 2.4, d = 0.30 * Math.sqrt(i / 15) * p; blood.drop(V(PIN.x + Math.cos(a) * d * 1.25 + 0.03, PIN.y + Math.sin(a) * d * 0.8 - 0.03, 0.05), (0.13 + 0.05 * Math.sin(i * 1.9)) * p); }
      for (const [e, w0, s0] of [[0.02, 0.055, 1.0], [0.2, 0.04, 0.7], [-0.12, 0.035, 1.35]]) { const x = V(1, 0, 0).applyQuaternion(knife.userData.q).multiplyScalar(e), z = V(0, 0, 1).applyQuaternion(knife.userData.q).multiplyScalar(0.10), s = V().copy(PIN).add(x).add(z); blood.put(s.clone().addScaledVector(BLADE, s0), s.clone().addScaledVector(BLADE, 0.05), w0 * 0.7, w0 * 1.3); }
      for (const q of way) { const a = t - q.t0; if (a <= 0) continue; const l = Math.min(q.l, a * q.sp), n = Math.max(1, Math.ceil(l / 0.14)), at = (i) => q.a.clone().lerp(q.b, l * i / n / q.l), full = 0.65 + 0.35 * smooth(seg(a, 0, 0.35));
        const w = (i) => { const d = l * i / n; return q.w * full * (1 + 0.24 * Math.sin(d * 7 + q.ph) + 0.16 * Math.sin(d * 17 + q.ph * 2)); };
        for (let i = 0; i < n; i++) { const A = at(i), B = at(i + 1); if (!clipY(B) || !clipY(A)) break; A.x += 0.010 * Math.sin(A.y * 13 + q.ph); B.x += 0.010 * Math.sin(B.y * 13 + q.ph); blood.put(A, B, w(i), w(i + 1)); }
        if ((l < q.l || q.last) && clipY(at(n))) blood.drop(at(n), q.w * (l < q.l ? 1.9 : 1.55)); }                    // ciężka kropla prowadzi kreskę
      for (const q of spots) if (t > q.t && clipY(q)) blood.put(V(q.x, q.y, 0.045), V(q.x + q.dx * q.r * 1.6, q.y + q.dy * q.r * 1.6, 0.045), q.r, q.r * 0.6);
      spray(blood, t);
    }
    blood.end();
    gob.begin(); if (h > 0) for (const [x, y, s, d] of lens) { const a = t - T.hit - d; if (a < 0) continue; const e = outC(seg(a, 0, 0.07)), z = (q, w) => S.lens(q, w, 9); for (let i = 0; i < 9; i++) { const an = i * 0.7 + x, l = s * (0.5 + 0.35 * Math.sin(i * 2.7 + y)); gob.drop(z(x + Math.cos(an) * l, y + Math.sin(an) * l), s / 100 * 0.6 * (0.3 + 0.2 * Math.sin(i * 4)) * e); } gob.drop(z(x, y), s / 100 * 0.5 * e); }
    gob.end();

    const D = 0x7a6c68; dust.begin();
    for (const q of haze) dust.put({ p: V(q.x + q.d * t, q.y, 1.2), s: q.s, rot: q.rot + t * 0.1 * q.d, a: 0.26, c: 0x33253a, v: q.v });
    if (h > 0) for (const q of ring) { const e = outC(seg(h, 0, 0.45)); dust.put({ p: V(PIN.x + Math.cos(q.a) * q.d * e, PIN.y + Math.sin(q.a) * q.d * 0.8 * e, 0.4 + e * 0.5), s: q.s * (0.4 + e * 0.9), rot: q.rot + h, a: q.k * 0.5 * (1 - seg(h, 0.06, 0.6)), c: D, k: 1 + boom * 1.2, v: q.v, add: 0.15 }); }
    for (const q of trail) { const a = t - q.t; if (a < 0 || t > T.out + 0.2) continue; const e = outC(seg(a, 0, 0.5)); dust.put({ p: V(q.x + q.dx * e, TOP - lerp(U0, U1, q.f) - 0.35 + q.dy * e, q.z + e * 0.4), s: q.s * (0.35 + e * 0.9), rot: q.rot + a * 0.6, a: q.k * 0.42 * smooth(seg(a, 0, 0.04)) * (1 - seg(a, 0.05, 0.42)), c: D, v: q.v, add: 0.1 }); }
    if (t > tEnd - 0.09) for (const q of thump) { const a = t - tEnd + 0.09, e = outC(seg(a, 0, 0.7)); dust.put({ p: V(q.x * (1 + 0.16 * e), TOP - L - 0.1 + q.y0 - q.vy * e, 0.5), s: q.s * (0.4 + e * 1.0), rot: q.rot + a * 0.5, a: q.k * 0.55 * smooth(seg(a, 0, 0.05)) * (1 - 0.85 * smooth(seg(a, 0.08, 0.8))), c: D, k: 1.1, v: q.v, add: 0.12 }); }
    if (t > T.out) for (const q of trail) if (q.f > 0.4) { const e = seg(t, T.out, T.end); dust.put({ p: V(q.x, roll.y - 0.3 - q.dy, q.z), s: q.s * (0.4 + e), rot: q.rot + e, a: q.k * 0.4 * e, c: D, v: q.v }); }
    dust.end();
    glow.begin(); glow.put({ p: flame.clone().add(V(-0.15, 0.35, 0.2)), s: 1.7 * fl, a: 0.30, c: 0xff4a1a, add: 1 });
    for (const q of motes) glow.put({ p: V(q.x + Math.sin(t * 1.4 + q.ph) * 0.2, q.y + q.v * t, q.z), s: q.s, a: 0.55 * (0.5 + 0.5 * Math.sin(t * 4 + q.ph)), c: 0xffb078, add: 1 });
    if (boom > 0.03) for (let i = 0; i < 22; i++) { const a = i * 2.39, d = (0.4 + (i % 5) * 0.35) * outC(seg(h, 0, 0.25)); glow.put({ p: V(PIN.x + Math.cos(a) * d * 1.6, PIN.y + Math.sin(a) * d, 0.7), s: [0.02, 0.09], rot: a - 1.57, a: boom * 0.8, c: 0xffc890, add: 1 }); }
    glow.end();
  });
}
