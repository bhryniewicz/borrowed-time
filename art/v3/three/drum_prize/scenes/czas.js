// CZAS: zegarek kieszonkowy na łańcuchu (kształt jak symbol na bębnie i stempel Nadgodzin; nigdy klepsydra).
// Wahadło staje w pół ruchu → szkło pęka → wskazówki cofają się coraz szybciej, z koperty bije światło → HIT: koperta
// odskakuje, tarcza rozpada się na kawałki, sypią się koła, sprężyny i złoty pył → `slow`: czas staje, wszystko wisi
// w powietrzu, a kamera obchodzi stop-klatkę → tuż przed `out` wir wciąga części z powrotem i zegarek się zatrzaskuje.
import { THREE, stage, rng, V, clamp, lerp, seg, smooth, inC, outC, kick } from '../malarski.js';

const T = { hit: 0.7334, slow: 0.9, out: 1.5334, end: 1.8 };
const CY = 1.0, R0 = 1.72, PIVOT = 8.8, STOP = 0.34, BACK = 1.30;   // środek i promień zegarka, zawieszenie, zatrzymanie, początek wiru
const TAU = Math.PI * 2, GOLD = 0xf6dc9c;

/** Koło zębate w płaszczyźnie xy, promień 1: `n` zębów, `sp` ramion (0 = pełna tarcza z otworem). */
function gearGeo(n, sp, depth = 0.16) {
  const s = new THREE.Shape(), r0 = 0.84;
  for (let i = 0; i < n; i++) for (const [d, r] of [[-0.27, r0], [-0.15, 1], [0.15, 1], [0.27, r0]]) { const a = (i + d) / n * TAU; s[i || d > -0.27 ? 'lineTo' : 'moveTo'](Math.cos(a) * r, Math.sin(a) * r); }
  s.closePath();
  const c = new THREE.Path(); c.absarc(0, 0, sp ? 0.09 : 0.2, 0, TAU, true); s.holes.push(c);
  for (let i = 0; i < sp; i++) { const w = 0.13, a0 = i / sp * TAU, a1 = (i + 1) / sp * TAU, p = new THREE.Path(), ri = 0.27, ro = 0.66;
    p.absarc(0, 0, ro, a0 + w / ro, a1 - w / ro, false); p.absarc(0, 0, ri, a1 - w / ri, a0 + w / ri, true); p.closePath(); s.holes.push(p); }
  const g = new THREE.ExtrudeGeometry(s, { depth, bevelSize: 0.025, bevelThickness: 0.03, bevelSegments: 1, curveSegments: 10 }); g.translate(0, 0, -depth / 2); return g;
}
/** Sprężyna: spirala naciągu wyciągnięta w stożek (`up` = wysokość) albo zwykły zwój (`coil`). */
function springGeo(turns, r0, r1, up, th) {
  const pts = [...Array(turns * 14 + 1)].map((_, i, q) => { const u = i / (q.length - 1), a = u * turns * TAU, r = lerp(r0, r1, u); return V(Math.cos(a) * r, Math.sin(a) * r, (u - 0.5) * up); });
  return new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), turns * 26, th, 6);
}
const lathe = (pts, seg0 = 72) => { const g = new THREE.LatheGeometry(pts.map(([x, y]) => new THREE.Vector2(x, y)), seg0); g.rotateX(Math.PI / 2); return g; };

/** Tarcza: porcelana z grubymi kreskami ćwiartek jak na symbolu i stemplu, rysy, zaschnięta krew przy brzegu. */
function dialTex(r) {
  const c = document.createElement('canvas'), n = 1024, x = c.getContext('2d'); c.width = c.height = n; const m = n / 2;
  const g = x.createRadialGradient(m * 0.8, m * 0.7, 60, m, m, m); g.addColorStop(0, '#e4d2c0'); g.addColorStop(0.62, '#cfb6a2'); g.addColorStop(1, '#7c5f58'); x.fillStyle = g; x.fillRect(0, 0, n, n);
  for (let i = 0; i < 260; i++) { x.fillStyle = `rgba(${r() < 0.5 ? '90,58,52' : '244,228,208'},${0.02 + r() * 0.06})`; x.beginPath(); x.ellipse(r() * n, r() * n, 10 + r() * 60, 5 + r() * 24, r() * 6, 0, 7); x.fill(); }
  x.translate(m, m); x.strokeStyle = '#1d1216'; x.lineWidth = 7; x.beginPath(); x.arc(0, 0, m * 0.79, 0, 7); x.stroke(); x.lineWidth = 3; x.beginPath(); x.arc(0, 0, m * 0.735, 0, 7); x.stroke();
  for (let i = 0; i < 60; i++) { x.save(); x.rotate(i / 60 * TAU); x.fillStyle = i % 15 ? '#1d1216' : '#5c1014'; const [w, a, b] = i % 15 === 0 ? [46, 0.47, 0.72] : i % 5 === 0 ? [21, 0.56, 0.72] : [5, 0.74, 0.79]; x.fillRect(-w / 2, -m * b, w, m * (b - a)); x.restore(); }
  x.fillStyle = 'rgba(92,10,14,.85)'; for (let i = 0; i < 26; i++) { const a = 0.75 + r() * 0.5, d = m * (0.5 + r() * 0.36); x.beginPath(); x.ellipse(Math.cos(a) * d, Math.sin(a) * d, 3 + r() ** 3 * 34, 3 + r() ** 3 * 22, a, 0, 7); x.fill(); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 4; return t;
}

export function make() {
  const S = stage({ tint: 0xb08a58, rim: 0xffbe80, key: 3.1, exposure: 1.0 }), r = rng(29), R = (a, b) => lerp(a, b, r());
  const { mat, mesh, scene } = S;
  const steel = mat(0x8d7a76, { stain: 0x4a2420, stainK: 0.55, rough: 0.4, metal: 0.5, bump: 3, rep: 0.8, side: THREE.DoubleSide }), dark = mat(0x2a242c, { rough: 0.7, metal: 0.3, bump: 5, side: THREE.DoubleSide });
  const brass = mat(0xb8944c, { stain: 0x4a2c1a, stainK: 0.5, rough: 0.38, metal: 0.5, bump: 2, rep: 0.9 }), bronze = mat(0x80603c, { stain: 0x2c1a14, stainK: 0.5, rough: 0.45, metal: 0.5, bump: 3, rep: 0.9 });
  const pale = mat(0xb9a294, { stain: 0x4a2420, stainK: 0.4, rough: 0.35, metal: 0.45, bump: 2, rep: 0.9 }), ruby = mat(0xb01418, { rough: 0.2, metal: 0, bump: 0, stainK: 0 }), black = mat(0x17121a, { rough: 0.4, metal: 0.3, bump: 1, stainK: 0 });
  const metals = [brass, brass, pale, bronze];
  const G = { big: gearGeo(30, 5), mid: gearGeo(22, 4, 0.2), small: gearGeo(14, 0, 0.34), fine: gearGeo(40, 3, 0.1) };

  // --- zegarek (promień koperty 1, skala R0)
  const pivot = new THREE.Group(); scene.add(pivot); pivot.position.y = PIVOT;
  const w = new THREE.Group(); pivot.add(w); w.position.y = CY - PIVOT; w.scale.setScalar(R0);
  mesh(lathe([[0, -0.32], [0.5, -0.31], [0.8, -0.25], [0.95, -0.14], [1.0, 0], [0.97, 0.08], [0.87, 0.1], [0.85, 0.06], [0.85, -0.1], [0, -0.1]]), steel, w);
  for (let i = 0; i < 60; i++) { const a = i / 60 * TAU, q = mesh(new THREE.BoxGeometry(0.03, 0.05, 0.13), steel, w, Math.cos(a) * 0.995, Math.sin(a) * 0.995, -0.03); q.rotation.z = a; }     // karbowany brzeg
  mesh(new THREE.CylinderGeometry(0.13, 0.19, 0.2, 20), steel, w, 0, 1.06, -0.04);
  const crown = mesh(new THREE.CylinderGeometry(0.17, 0.17, 0.15, 14, 1), brass, w, 0, 1.2, -0.04); for (let i = 0; i < 14; i++) mesh(new THREE.BoxGeometry(0.03, 0.15, 0.03), brass, crown, Math.cos(i / 14 * TAU) * 0.175, 0, Math.sin(i / 14 * TAU) * 0.175);
  mesh(new THREE.TorusGeometry(0.21, 0.052, 12, 36), steel, w, 0, 1.45, -0.04);
  // mechanizm pod tarczą
  const pc = document.createElement('canvas'), px = pc.getContext('2d'); pc.width = pc.height = 512; px.fillStyle = '#4a3a34'; px.fillRect(0, 0, 512, 512);     // płyta: szlif w pasy, wytoczone gniazda
  for (let i = 0; i < 22; i++) { const q = px.createLinearGradient(i * 24, 0, i * 24 + 24, 0); q.addColorStop(0, '#241a1c'); q.addColorStop(1, '#6a5446'); px.fillStyle = q; px.fillRect(i * 24, 0, 23, 512); }
  for (const [x, y, q] of [[256, 256, 110], [376, 195, 84], [138, 205, 82], [287, 384, 76], [159, 363, 66], [384, 325, 58], [261, 113, 70]]) { px.fillStyle = '#120d11'; px.beginPath(); px.arc(x, y, q, 0, 7); px.fill(); px.strokeStyle = '#7c6450'; px.lineWidth = 4; px.stroke(); }
  const pt = new THREE.CanvasTexture(pc); pt.colorSpace = THREE.SRGBColorSpace;
  const heat = new THREE.MeshStandardMaterial({ map: pt, roughness: 0.8, metalness: 0.2, emissive: 0xffb060, emissiveIntensity: 0 });
  mesh(new THREE.CircleGeometry(0.85, 48), heat, w, 0, 0, -0.095);
  const train = [[0, 0, 0.36, 'big', 1, bronze], [0.47, 0.24, 0.26, 'mid', -1.5, brass], [-0.46, 0.2, 0.25, 'fine', -1.4, brass], [0.12, -0.5, 0.24, 'mid', -1.5, bronze], [-0.38, -0.42, 0.2, 'small', 2, pale], [0.5, -0.27, 0.17, 'small', 2, brass], [0.02, 0.56, 0.21, 'big', -1.7, bronze]]
    .map(([x, y, s, g, v, m], i) => { const q = mesh(G[g], m, w, x, y, -0.055 + (i % 3) * 0.022); q.scale.set(s, s, s * 0.7); mesh(new THREE.SphereGeometry(0.035, 10, 8), ruby, w, x, y, 0.01 + (i % 3) * 0.02); return { q, v }; });
  // tarcza w kawałkach: przed wybuchem leżą dokładnie na swoim miejscu
  const dm = new THREE.MeshStandardMaterial({ map: dialTex(r), roughness: 0.42, metalness: 0, side: THREE.DoubleSide }), edge = new THREE.MeshStandardMaterial({ color: 0xcdb39c, roughness: 0.6 });
  const shards = []; for (const [ri, ro, n, o] of [[0.07, 0.44, 5, 0.3], [0.44, 0.85, 11, 0]]) { const an = [...Array(n)].map((_, i) => (i + o + R(-0.28, 0.28)) / n * TAU), mid = [...Array(n)].map(() => R(-0.05, 0.05));
    for (let i = 0; i < n; i++) { const a = an[i], b = i + 1 < n ? an[i + 1] : an[0] + TAU, ps = [], steps = 6, bend = (k) => (ri > 0.2 ? mid[k] : 0) * 1.6;
      for (let k = 0; k <= steps; k++) { const q = lerp(a, b, k / steps); ps.push([Math.cos(q) * ro, Math.sin(q) * ro]); }
      const m1 = (i + 1) % n, jag = (q, k) => [Math.cos(q + bend(k)) * (ri + ro) / 2, Math.sin(q + bend(k)) * (ri + ro) / 2];
      ps.push(jag(b, m1)); for (let k = steps; k >= 0; k--) { const q = lerp(a, b, k / steps); ps.push([Math.cos(q) * ri, Math.sin(q) * ri]); } ps.push(jag(a, i));
      const c = (a + b) / 2, rc = (ri + ro) / 2, cx = Math.cos(c) * rc, cy = Math.sin(c) * rc, s = new THREE.Shape(ps.map(([x, y]) => new THREE.Vector2(x, y)));
      const g = new THREE.ExtrudeGeometry(s, { depth: 0.035, bevelEnabled: false }), p = g.attributes.position, uv = g.attributes.uv; for (let k = 0; k < p.count; k++) uv.setXY(k, p.getX(k) / 2 + 0.5, p.getY(k) / 2 + 0.5);
      g.translate(-cx, -cy, 0); const m = mesh(g, [dm, edge], w), far = ri > 0.2 ? R(1.6, 2.25) : R(1.05, 1.6);
      shards.push({ m, h: V(cx, cy, 0.03), d: V(Math.cos(c) * far, Math.sin(c) * far * 0.92, R(0.5, 1.7)), w: V(R(-1.1, 1.1), R(-1.1, 1.1), R(-0.8, 0.8)), s: 1, lag: R(0, 0.06) }); } }
  // wskazówki zostają nad mechanizmem – z nich czyta się „zegar”, gdy tarcza wisi w kawałkach
  const hand = (pts, m) => { const s = new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y))), g = new THREE.ExtrudeGeometry(s, { depth: 0.02, bevelSize: 0.008, bevelThickness: 0.008, bevelSegments: 1 }); return mesh(g, m, w); };
  const hour = hand([[-0.04, -0.12], [0.04, -0.12], [0.05, 0.2], [0.115, 0.3], [0, 0.5], [-0.115, 0.3], [-0.05, 0.2]], black), minute = hand([[-0.033, -0.16], [0.033, -0.16], [0.04, 0.5], [0, 0.74], [-0.04, 0.5]], black), second = hand([[-0.013, -0.26], [0.013, -0.26], [0.008, 0.7], [-0.008, 0.7]], ruby);
  const cap = mesh(new THREE.SphereGeometry(0.075, 16, 12), brass, w), blurM = [0, 1, 2].map((i) => { const q = new THREE.Mesh(new THREE.RingGeometry(0.1, [0.74, 0.7, 0.5][i], 40, 1, Math.PI / 2 - [2.2, 3.4, 1.1][i], [2.2, 3.4, 1.1][i]),
    new THREE.MeshBasicMaterial({ color: [0x2a1a1c, 0x7a1418, 0x2a1a1c][i], transparent: true, opacity: 0, depthWrite: false })); w.add(q); return q; });
  // koperta (pierścień ze szkłem) na zawiasie z lewej
  const lid = new THREE.Group(); w.add(lid); lid.position.set(-0.98, 0, 0.09);
  const ring = new THREE.Group(); lid.add(ring); ring.position.set(0.98, 0, -0.09);
  mesh(lathe([[0.84, 0.09], [0.845, 0.2], [0.9, 0.245], [0.96, 0.19], [1.0, 0.11], [0.84, 0.09]]), steel, ring);
  mesh(new THREE.CylinderGeometry(0.05, 0.05, 0.34, 12), brass, lid); 
  const glassM = (o, c = 0xc9bcd0) => new THREE.MeshStandardMaterial({ color: c, transparent: true, opacity: o, roughness: 0.12, metalness: 0.1, side: THREE.DoubleSide, depthWrite: false });
  const pane = new THREE.Mesh(new THREE.CircleGeometry(0.85, 48), glassM(0.07)); pane.position.z = 0.19; ring.add(pane);
  const shine = new THREE.Mesh(new THREE.RingGeometry(0.6, 0.78, 30, 1, 1.75, 1.25), new THREE.MeshBasicMaterial({ color: 0xe9dce6, transparent: true, opacity: 0.34, depthWrite: false })); shine.position.z = 0.2; ring.add(shine);
  // pęknięcia: odcinki posortowane od miejsca uderzenia, odsłaniane przez drawRange
  const O = [0.3, 0.32], cr = []; const crack = (x, y, a, l, th) => { let d = Math.hypot(x - O[0], y - O[1]); for (let i = 0; i < 14 && l > 0; i++) { const s = R(0.08, 0.2), nx = x + Math.cos(a) * s, ny = y + Math.sin(a) * s; if (Math.hypot(nx, ny) > 0.85) break;
    cr.push([d, x, y, nx, ny, th]); d += s; x = nx; y = ny; l -= s; a += R(-0.2, 0.2); th *= 0.86; if (r() < 0.22) crack(x, y, a + R(0.5, 1.1) * (r() < 0.5 ? 1 : -1), l * 0.5, th * 0.7); } };
  for (let i = 0; i < 9; i++) crack(O[0], O[1], (i + R(-0.3, 0.3)) / 9 * TAU, 1.5, 0.017);
  for (const rr of [0.13, 0.27]) for (let i = 0; i < 9; i++) if (r() < 0.75) { const a = i / 9 * TAU, b = (i + 1) / 9 * TAU; cr.push([rr, O[0] + Math.cos(a) * rr, O[1] + Math.sin(a) * rr, O[0] + Math.cos(b) * rr * 0.92, O[1] + Math.sin(b) * rr * 0.92, 0.009]); }
  cr.sort((a, b) => a[0] - b[0]); const cg = new THREE.BufferGeometry(), cp = []; for (const [, x, y, a, b, th] of cr) { const l = Math.hypot(a - x, b - y) || 1, nx = -(b - y) / l * th / 2, ny = (a - x) / l * th / 2; cp.push(x - nx, y - ny, 0, x + nx, y + ny, 0, a + nx, b + ny, 0, x - nx, y - ny, 0, a + nx, b + ny, 0, a - nx, b - ny, 0); }
  cg.setAttribute('position', new THREE.Float32BufferAttribute(cp, 3)); const cracks = new THREE.Mesh(cg, new THREE.MeshBasicMaterial({ color: 0xfff0e4, side: THREE.DoubleSide, transparent: true, opacity: 0.92 })); cracks.position.z = 0.21; cracks.frustumCulled = false; ring.add(cracks);

  // --- łańcuch: ogniwa na przemian, po szarpnięciu biegnie nim fala
  const linkG = new THREE.TorusGeometry(0.15, 0.047, 10, 22); linkG.scale(0.82, 1.35, 1); const links = [...Array(26)].map((_, i) => { const q = mesh(linkG, i % 5 === 3 ? brass : steel, scene); q.rotation.order = 'ZYX'; return q; });

  // --- części wylatujące z mechanizmu
  const loose = []; const part = (m, o) => loose.push({ m, h: V(R(-0.35, 0.35), R(-0.35, 0.35), -0.02), lag: R(0, 0.09), ...o });
  const aim = (a, d, z) => V(Math.cos(a) * d * 1.08, Math.sin(a) * d * 0.8, z);
  const keys = ['big', 'mid', 'fine', 'small'];
  for (let i = 0; i < 26; i++) { const a = i * 2.39996 + R(-0.2, 0.2), d = R(1.55, 3.2), s = i % 4 ? R(0.13, 0.27) : R(0.34, 0.5); const m = mesh(G[keys[i % 4]], metals[i % 4], w); part(m, { d: aim(a, d, R(-1.2, 1.7)), s, w: V(R(-0.95, 0.95), R(-0.95, 0.95), R(-4, 4)) }); }
  for (const [x, y, z, s, k] of [[-2.5, 1.2, 4.0, 0.62, 'big'], [2.55, -1.15, 3.8, 0.5, 'mid'], [2.1, 1.65, 3.2, 0.36, 'fine'], [-2.3, -1.2, 3.4, 0.3, 'small']]) part(mesh(G[k], k === 'big' ? bronze : brass, w), { d: V(x, y, z), s, w: V(R(-0.5, 0.5), R(-0.6, 0.6), R(-2, 2)), lag: 0.02 });   // blisko obiektywu
  for (let i = 0; i < 4; i++) part(mesh(springGeo(5, 0.1, 0.62, 0.9, 0.022), i % 2 ? pale : brass, w), { d: aim([0.62, 2.45, 3.75, 5.6][i], [2.35, 2.15, 2.5, 2.2][i], R(0.2, 1.4)), s: R(0.5, 0.72), w: V(R(-2, 2), R(-2, 2), R(-3, 3)), spring: true });
  for (let i = 0; i < 6; i++) part(mesh(springGeo(7, 0.13, 0.13, 1.1, 0.028), i % 2 ? brass : pale, w), { d: aim(i * 1.05 + 0.3, R(1.7, 2.9), R(-0.6, 1.8)), s: R(0.36, 0.58), w: V(R(-5, 5), R(-5, 5), R(-3, 3)), spring: true });
  const screwG = new THREE.CylinderGeometry(0.5, 0.5, 0.4, 14), rodG = new THREE.CylinderGeometry(0.22, 0.2, 1.3, 10); rodG.translate(0, -0.8, 0);
  for (let i = 0; i < 13; i++) { const m = mesh(screwG, i % 3 ? pale : brass, w); if (i % 4) mesh(rodG, brass, m); part(m, { d: aim(R(0, TAU), R(1.4, 3.3), R(-1, 2.6)), s: R(0.07, 0.12), w: V(R(-6, 6), R(-6, 6), R(-6, 6)) }); }
  for (let i = 0; i < 9; i++) part(mesh(new THREE.OctahedronGeometry(1, 1), ruby, w), { d: aim(R(0, TAU), R(1.3, 2.8), R(0, 2.4)), s: R(0.05, 0.08), w: V(3, 2, 1) });
  // odłamki szkła
  for (let i = 0; i < 46; i++) { const a = R(0, TAU), n = 3 + (i & 1), ps = [...Array(n)].map((_, k) => new THREE.Vector2(Math.cos(k / n * TAU + R(-0.4, 0.4)), Math.sin(k / n * TAU + R(-0.4, 0.4)) * R(0.4, 1)));
    const m = new THREE.Mesh(new THREE.ShapeGeometry(new THREE.Shape(ps)), glassM(R(0.3, 0.62), 0xe8dcea)); w.add(m); part(m, { h: V(Math.cos(a) * 0.5, Math.sin(a) * 0.5, 0.2), d: aim(a, R(1.3, 3.4), R(0.4, 4.2)), s: R(0.05, 0.19), w: V(R(-4, 4), R(-4, 4), R(-4, 4)), lag: 0 }); }

  // --- tło: wielkie koła zegara wieżowego w mroku, łańcuchy
  S.backdrop({ glow: 0x5e4c34, mist: 0x2a2440, at: [0.54, 0.40], r: 0.36, draw(x, W, H) { x.fillStyle = x.strokeStyle = '#000';
    for (const [a, b] of [[-20, 105], [925, 1050]]) { x.fillRect(a, 0, b - a, H * 0.86); x.fillRect(a - 18, H * 0.8, b - a + 36, 60); }
    x.lineWidth = 30; x.beginPath(); x.ellipse(512, 210, 412, 250, 0, Math.PI, 0); x.stroke(); x.fillRect(0, 0, W, 26);
    const cog = (cx, cy, rr, n, sp) => { x.lineWidth = rr * 0.17; x.beginPath(); x.arc(cx, cy, rr * 0.86, 0, 7); x.stroke(); for (let i = 0; i < n; i++) { x.save(); x.translate(cx, cy); x.rotate(i / n * TAU); x.fillRect(rr * 0.88, -rr * 0.06, rr * 0.2, rr * 0.12); x.restore(); }
      for (let i = 0; i < sp; i++) { x.save(); x.translate(cx, cy); x.rotate(i / sp * TAU + 0.3); x.fillRect(0, -rr * 0.05, rr * 0.85, rr * 0.1); x.restore(); } x.beginPath(); x.arc(cx, cy, rr * 0.2, 0, 7); x.fill(); };
    cog(150, 640, 150, 22, 6); cog(905, 690, 185, 26, 6);
    for (const [cx, y1] of [[238, 330], [800, 250], [742, 120], [300, 110]]) { x.lineWidth = 6; for (let y = 0, i = 0; y < y1; y += 22, i++) { x.beginPath(); x.ellipse(cx, y, i % 2 ? 3 : 9, 15, 0, 0, 7); x.stroke(); } } } });
  const tower = [[-4.9, 2.9, -4.2, 2.5, 'big', 1], [5.2, 0.2, -4.6, 3.0, 'fine', -0.8], [-3.6, -2.7, -3.6, 1.9, 'mid', -1.3], [3.3, 5.0, -5, 1.9, 'mid', 1.4]].map(([x, y, z, s, g, v]) => { const q = mesh(G[g], dark, scene, x, y, z); q.scale.set(s, s, s * 1.1); q.castShadow = false; return { q, v }; });

  const inner = new THREE.PointLight(0xffa85c, 0, 16, 1.5), front = new THREE.PointLight(0xffd8a8, 0, 18, 1.4); scene.add(inner, front); inner.position.set(0, CY, 1.0); front.position.set(0.6, CY + 0.6, 5);
  const smoke = S.puffs('back', { max: 90 }), glow = S.puffs('back', { max: 320, soft: true, order: -5 }), mist = S.puffs('front', { max: 80 }), spark = S.puffs('front', { max: 1100, soft: true, order: 3 });
  const haze = [...Array(16)].map((_, i) => ({ x: lerp(-7, 7, i / 15), y: R(-3.4, -1.8), s: R(1.8, 3.4), v: i & 3, rot: R(0, 6), z: R(-3, 2.4), d: R(-0.5, 0.5) }));
  const puffy = [...Array(30)].map(() => ({ a: R(0, TAU), d: R(1.2, 4.6), s: R(0.9, 2.1), v: Math.floor(r() * 4), rot: R(0, 6), k: R(0.4, 1) }));
  // złoty pył: trzy ramiona wiru
  const dust = [...Array(620)].map((_, i) => { const d = 0.9 + 5.4 * r() ** 0.8, big = r() ** 4; return { a: (i % 3) / 3 * TAU + d * 0.42 + R(-0.55, 0.55) * (0.5 + r()), d, z: R(-1.4, 2.8), s: 0.018 + 0.03 * r() + 0.075 * big, b: R(0.35, 1), lag: R(0, 0.08), c: r() < 0.3 ? 0xf6ecd4 : GOLD }; });
  const motes = [...Array(46)].map(() => ({ x: R(-7, 7), y: R(-4, 5), z: R(-2, 4), s: R(0.015, 0.04), ph: r() * 6, v: R(0.2, 0.8) }));

  // warstwa `front` ma zostać cienka (krycie < 0,5 w każdej klatce) – powyżej maluj.py zmienia pędzel i pył migocze
  // --- czas sceny: „zegar świata” staje po raz pierwszy przy STOP i zastyga w `slow`
  const out = (t, lag) => { const u = seg(t, T.hit + lag * 0.4, T.slow); return 1 - (1 - u) ** 2.2; };                          // rozlot
  const back = (t, lag) => inC(seg(t, BACK + lag * 1.6, 1.66));                                                                 // powrót
  const P = V(), swing = (t) => (t < STOP ? 0.2 * Math.sin(Math.PI * t / STOP) : 0) + (t > STOP ? 0.05 * Math.sin((t - STOP) * 40) * Math.exp(-(t - STOP) * 14) : 0);
  const wind = (t) => { const u = seg(t, STOP + 0.03, T.hit + 0.03); return u * u * 0.6 + u ** 4 * 0.4; };
  const place = (q, t, k0) => { const e = out(t, q.lag), b = back(t, q.lag), k = e * (1 - b) + 0.025 * seg(t, T.slow, T.out) * (1 - b), a = b * 1.9 - (1 - e) * 0.35, c = Math.cos(a), s = Math.sin(a);
    P.set(q.d.x * c - q.d.y * s, q.d.x * s + q.d.y * c, q.d.z); q.m.position.lerpVectors(q.h, P, k); q.m.rotation.set(q.w.x * k, q.w.y * k, q.w.z * k); const z = k0 ? clamp(k * (b > 0 ? 1.7 : 3.2)) : 1; q.m.scale.setScalar(Math.max(q.s * z, 1e-4)); if (q.spring) q.m.scale.z *= 0.25 + 0.75 * k; q.m.visible = k > 0.004 || !k0; };

  return S.ready(T, (t) => {
    const h = t - T.hit, boom = kick(t, T.hit, 7), pre = smooth(seg(t, STOP, T.hit)), live = seg(h, 0, 0.12) * (1 - back(t, 0.03)), wd = wind(t), lit = pre * (1 - seg(h, 0, 0.1)), stopF = kick(t, T.slow - 0.02, 9), shut = kick(t, 1.665, 9);
    // kamera: najazd na pękające szkło, odrzut, potem łuk wokół zastygłej chwili i lekki dojazd w wir
    const orb = smooth(seg(t, T.hit, T.out + 0.1)), z = h < 0 ? lerp(1.0, 0.56, smooth(seg(t, 0.05, T.hit))) : lerp(0.56, 1.0, outC(seg(h, 0, 0.16))) - 0.07 * smooth(seg(t, T.slow, T.end)), d = 17.66 * z, yaw = h < 0 ? lerp(-0.1, -0.2, seg(t, 0, T.hit)) : lerp(-0.2, 0.2, orb);
    const look = V(0, h < 0 ? lerp(0.15, 1.0, smooth(seg(t, 0.05, T.hit))) : lerp(1.0, 0.0, outC(seg(h, 0, 0.18))), 0);
    if (h > 0) { const j = boom * 0.09; look.x += Math.sin(t * 90) * j; look.y += Math.cos(t * 77) * j; }
    S.state.look = look; S.state.pos = V(look.x + Math.sin(yaw) * d, look.y + lerp(0.5, 1.5, orb), Math.cos(yaw) * d);

    const sw = swing(t); pivot.rotation.z = sw; w.rotation.set(-0.05 * boom, t < STOP ? 0.35 * Math.sin(t * 9 + 0.4) * (1 - 0.6 * seg(t, 0.2, STOP)) : 0.05, -sw * 0.35 + Math.sin(t * 160) * 0.012 * pre * (h < 0 ? 1 : 0));
    // łańcuch
    const top = V(Math.sin(sw) * -0, 1.45 * R0 + 0.42, -0.07); links.forEach((q, i) => { const y = top.y + i * 0.335, wave = (h > 0 ? 0.13 * Math.sin(i * 0.75 - Math.min(h, 0.17) * 42) * Math.exp(-i * 0.05) * seg(h, 0, 0.07) * (1 - back(t, 0)) : 0), L = PIVOT - CY - y;
      q.position.set(Math.sin(sw) * L + wave, PIVOT - Math.cos(sw) * L, top.z); q.rotation.set(0, i % 2 ? 1.35 : 0.25, sw + (h > 0 ? wave * 1.4 : 0)); });

    // wskazówki: stoją po STOP, potem cofają się coraz szybciej; zastygają na 4:00 jak na stemplu
    const tick = Math.floor(Math.min(t, STOP) * 12) / 12, lift = live * 0.34, spin = wd * TAU, set = (q, a, zz) => { q.rotation.z = a; q.position.z = zz + lift; };
    set(hour, -TAU / 3 + spin, 0.075); set(minute, spin * 4, 0.1); set(second, 1.05 - tick * 0.5 + spin * 7 + 1.05 * wd, 0.125); cap.position.z = 0.13 + lift;
    const sp = seg(wd, 0.02, 0.45) * (h < 0.03 ? 1 : 0); blurM.forEach((q, i) => { q.material.opacity = sp * [0.36, 0.5, 0.3][i]; q.position.z = 0.07 + i * 0.01; q.rotation.z = [minute, second, hour][i].rotation.z; q.visible = sp > 0.01; });

    black.emissive.set(0xffdcae).multiplyScalar(live * 0.75);          // gdy tarczy nie ma, wskazówki świecą
    // koperta, szkło, tarcza, mechanizm
    const open = 0.16 * inC(seg(t, 0.52, T.hit)) + outC(seg(h, 0, 0.13)) * 2.15, close = smooth(seg(t, 1.42, 1.65)); lid.rotation.y = -open * (1 - close) - 0.04 * boom;
    pane.visible = shine.visible = h < 0 || t > 1.62; cracks.visible = t > STOP; cracks.geometry.setDrawRange(0, h > 0 ? 0 : 6 * Math.round(cr.length * outC(seg(t, STOP, STOP + 0.1)) * (0.45 + 0.55 * seg(t, STOP + 0.08, 0.62))));
    for (const q of shards) place(q, t, false); for (const q of loose) place(q, t, true);
    const run = t < STOP ? t * 2 : STOP * 2 - wd * 9 - Math.min(Math.max(h, 0), 0.17) * 6 + 9 * back(t, 0); for (const g of train) g.q.rotation.z = -run * g.v * 1.6; for (const g of tower) g.q.rotation.z = run * 0.09 * g.v;
    heat.emissiveIntensity = 0.12 * lit + live * 0.004 + kick(t, T.hit, 18) * 0.6 + shut * 0.25;

    inner.intensity = lit * 9 + boom * (2 + 34 * seg(h, 0.02, 0.09)) + live * 9 + shut * 7; inner.position.z = 1.2 + 1.7 * live; front.intensity = boom * 7 + stopF * 12 + live * 7; S.state.key = 1 + 0.25 * boom; S.state.back = 0.8 + 0.5 * pre + 0.9 * boom + 0.25 * live;

    // poświata; w stop-klatce wielka tarcza ze światła: 12 kresek i pierścień
    glow.begin(); glow.put({ p: V(0, CY, -3), s: 4.2 + boom * 3, a: 0.16 + 0.12 * pre + boom * 0.34 + live * 0.13 + shut * 0.3, c: 0xb06c3c, add: 1 }); glow.put({ p: V(0, CY, -2.6), s: 2.7 + boom * 2, a: 0.18 * pre + boom * 0.55 + live * 0.2 + shut * 0.5, c: 0xffb878, add: 1 });
    glow.end();
    const tw = Math.min(t, T.slow) + 0.15 * Math.max(0, t - T.slow);           // dym i drobiny też stają
    smoke.begin(); for (const q of haze) smoke.put({ p: V(q.x + q.d * tw, q.y + 0.5, q.z - 3), s: q.s * 1.5, rot: q.rot + tw * 0.1 * q.d, a: 0.4, c: 0x4a3a52, v: q.v });
    if (h > 0) for (const q of puffy) { const e = out(t, 0.02), b = back(t, 0); smoke.put({ p: V(Math.cos(q.a + b) * q.d * e * (1 - b), CY + Math.sin(q.a + b) * q.d * 0.85 * e * (1 - b), -2), s: q.s * (0.6 + e), rot: q.rot + tw, a: q.k * 0.42 * seg(h, 0, 0.05) * (1 - b), c: 0x5c4038, k: 1 + 1.6 * boom, v: q.v, add: 0.15 }); } smoke.end();
    mist.begin(); for (const q of haze) mist.put({ p: V(q.x * 0.8 - q.d * tw, q.y - 0.7, q.z + 1.5), s: q.s, rot: -q.rot + tw * 0.12 * q.d, a: 0.16, c: 0x3a2c3c, v: q.v }); mist.end();
    spark.begin(); for (const q of motes) spark.put({ p: V(q.x + Math.sin(tw * 2 + q.ph) * 0.15, q.y + q.v * tw, q.z), s: q.s, a: 0.55 * (0.5 + 0.5 * Math.sin(tw * 5 + q.ph)), c: 0xffb878, add: 1 });
    if (h > 0) for (const q of dust) { const e = out(t, q.lag), b = back(t, q.lag * (0.3 + q.d * 0.12)), k = e * (1 - b), a = q.a + b * 2.6 - (1 - e) * 1.1; if (k > 0.01) spark.put({ p: V(Math.cos(a) * q.d * k, CY + Math.sin(a) * q.d * 0.85 * k, q.z * k + 0.3), s: q.s * (0.6 + 0.4 * k), a: q.b * (0.95 + 0.6 * stopF), k: 1.7, c: q.c, add: 1 }); }
    if (h < 0 && t > 0.5) for (let i = 0; i < 72; i++) { const a = i / 72 * TAU, g = inC(seg(t, 0.5, T.hit)), l = 0.7 + 0.3 * Math.sin(i * 0.61 + t * 20) * Math.sin(i * 0.27); spark.put({ p: V(Math.cos(a) * R0 * 1.0, CY + Math.sin(a) * R0 * 1.0, 0.5), s: [0.5 * l * g, 0.22], rot: a, a: 0.3 * g, c: 0xffd49a, add: 1 }); }   // światło ze szczeliny koperty
    if (h > 0) { const e = out(t, 0) * (1 - back(t, 0.02)), rr = lerp(1.6, 4.1, e), a0 = 0.22 * back(t, 0.02) * 6, fl = 0.55 + 1.5 * stopF; for (let i = 0; i < 12; i++) { const a = i / 12 * TAU + a0, q = i % 3 === 0; spark.put({ p: V(Math.cos(a) * rr, CY + Math.sin(a) * rr, -0.6), s: q ? [1.0, 0.3] : [0.6, 0.2], rot: a, a: Math.min(1, fl * (q ? 0.8 : 0.6)) * e, c: 0xffe2ba, add: 1 }); }
      for (let i = 0; i < 200; i++) { const a = i / 200 * TAU; spark.put({ p: V(Math.cos(a) * rr * 1.16, CY + Math.sin(a) * rr * 1.16, -0.6), s: [0.22, 0.24], rot: a, a: 0.12 * fl * e, c: 0xffdcae, add: 1 }); } }
    if (h >= 0) spark.put({ p: V(0, CY, 1.6), s: 3.4, a: kick(t, T.hit, 26) * 0.34, c: 0xffcf98, add: 1 }); if (shut > 0.02) spark.put({ p: V(0, CY, 1.6), s: 1.9, a: shut * 0.4, c: 0xffcf98, add: 1 }); spark.end();
  });
}
