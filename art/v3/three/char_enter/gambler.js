// HAZARDZISTA: talia wystrzeliwuje wachlarzem z prawego dołu, karty układają się na sobie i zasłaniają kadr (HIT – ostatnia
// karta i kość), po czym podmuch zdmuchuje je w stronę kamery i nowa ilustracja zostaje pod spodem.
import * as THREE from 'three';
import { PAL, rng, envFrom } from '../transitions/common.js';
import { canvas, ctex, fibre, smooth, outCubic } from '../transitions/office.js';
import { rig, V, CAM_Z, axis, swarm, span, lerp } from './aparat.js';

const HIT = 23, CW = 3.3, CH = 4.7, FROM = V(9, -10, 7);

function rounded(w, h, q) { const s = new THREE.Shape(), x = w / 2, y = h / 2; s.moveTo(-x + q, -y); s.lineTo(x - q, -y); s.quadraticCurveTo(x, -y, x, -y + q);
  s.lineTo(x, y - q); s.quadraticCurveTo(x, y, x - q, y); s.lineTo(-x + q, y); s.quadraticCurveTo(-x, y, -x, y - q); s.lineTo(-x, -y + q);
  s.quadraticCurveTo(-x, -y, -x + q, -y); return s; }
function pip(x, k, cx, cy, s, flip = false) {           // 0 pik, 1 kier, 2 karo, 3 trefl
  x.save(); x.translate(cx, cy); if (flip) x.rotate(Math.PI); x.scale(s, s); x.beginPath();
  if (k === 0) { x.moveTo(0, -1); x.bezierCurveTo(0.25, -0.5, 0.95, -0.15, 0.85, 0.35); x.bezierCurveTo(0.75, 0.75, 0.25, 0.7, 0.1, 0.4);
    x.lineTo(0.32, 1); x.lineTo(-0.32, 1); x.lineTo(-0.1, 0.4); x.bezierCurveTo(-0.25, 0.7, -0.75, 0.75, -0.85, 0.35); x.bezierCurveTo(-0.95, -0.15, -0.25, -0.5, 0, -1); }
  if (k === 1) { x.moveTo(0, 1); x.bezierCurveTo(-0.3, 0.4, -1, 0.1, -0.95, -0.4); x.bezierCurveTo(-0.9, -0.95, -0.2, -0.95, 0, -0.42);
    x.bezierCurveTo(0.2, -0.95, 0.9, -0.95, 0.95, -0.4); x.bezierCurveTo(1, 0.1, 0.3, 0.4, 0, 1); }
  if (k === 2) { x.moveTo(0, -1.05); x.quadraticCurveTo(0.25, -0.4, 0.72, 0); x.quadraticCurveTo(0.25, 0.4, 0, 1.05); x.quadraticCurveTo(-0.25, 0.4, -0.72, 0); x.quadraticCurveTo(-0.25, -0.4, 0, -1.05); }
  if (k === 3) { x.arc(0, -0.5, 0.42, 0, 7); x.moveTo(-0.02, 0.2); x.arc(-0.46, 0.2, 0.42, 0, 7); x.moveTo(0.88, 0.2); x.arc(0.46, 0.2, 0.42, 0, 7);
    x.moveTo(0.1, 0); x.lineTo(0.34, 1); x.lineTo(-0.34, 1); x.lineTo(-0.1, 0); }
  x.fill(); x.restore();
}
const PIPS = { 2: [[0, -1], [0, 1]], 3: [[0, -1], [0, 0], [0, 1]], 5: [[-1, -1], [1, -1], [0, 0], [-1, 1], [1, 1]],
  7: [[-1, -1], [1, -1], [0, -0.5], [-1, 0], [1, 0], [-1, 1], [1, 1]], 8: [[-1, -1], [1, -1], [0, -0.5], [-1, 0], [1, 0], [0, 0.5], [-1, 1], [1, 1]],
  9: [[-1, -1], [1, -1], [-1, -0.34], [1, -0.34], [0, 0], [-1, 0.34], [1, 0.34], [-1, 1], [1, 1]] };
const W = 396, H = 564;
function grime(x, seed) { const q = rng(seed); fibre(x, W, H, 0.3, seed, 1.4);
  const e = x.createRadialGradient(W / 2, H / 2, H * 0.28, W / 2, H / 2, H * 0.62); e.addColorStop(0, 'rgba(30,18,16,0)'); e.addColorStop(1, 'rgba(22,12,12,.85)');
  x.fillStyle = e; x.fillRect(0, 0, W, H);
  for (let i = 0; i < 5; i++) { const cx = q() * W, cy = q() * H, s = 30 + q() * 90, g = x.createRadialGradient(cx, cy, 0, cx, cy, s);
    g.addColorStop(0, `rgba(48,22,18,${0.12 + q() * 0.22})`); g.addColorStop(1, 'rgba(48,22,18,0)'); x.fillStyle = g; x.fillRect(0, 0, W, H); } }
function face(n, k, seed) { return ctex(canvas(W, H, (x) => {
  x.fillStyle = '#94806f'; x.fillRect(0, 0, W, H); const ink = k === 1 || k === 2 ? '#6e1719' : '#1b1a1d'; x.fillStyle = x.strokeStyle = ink;
  const lab = { 1: 'A', 11: 'J', 12: 'Q', 13: 'K' }[n] || String(n); x.font = '700 74px Grenze'; x.textAlign = 'center';
  for (const f of [0, 1]) { x.save(); if (f) { x.translate(W, H); x.rotate(Math.PI); } x.fillText(lab, 44, 76); pip(x, k, 44, 112, 20); x.restore(); }
  if (n === 1) { x.lineWidth = 3; for (let i = 0; i < 24; i++) { const a = i / 24 * 6.283; x.beginPath(); x.moveTo(W / 2 + Math.cos(a) * 118, H / 2 + Math.sin(a) * 118);
    x.lineTo(W / 2 + Math.cos(a) * (i % 2 ? 142 : 168), H / 2 + Math.sin(a) * (i % 2 ? 142 : 168)); x.stroke(); } pip(x, k, W / 2, H / 2, 98); }
  else if (n > 10) { x.lineWidth = 4; x.strokeRect(86, 66, W - 172, H - 132); x.lineWidth = 2; x.strokeRect(94, 74, W - 188, H - 148);
    for (const f of [0, 1]) { x.save(); x.beginPath(); x.rect(96, 76, W - 192, H / 2 - 76); if (f) { x.translate(W, H); x.rotate(Math.PI); x.beginPath(); x.rect(96, 76, W - 192, H / 2 - 76); } x.clip();
      x.fillStyle = ink; x.beginPath(); x.moveTo(96, H / 2); x.quadraticCurveTo(110, 235, 160, 215); x.quadraticCurveTo(150, 118, W / 2, 98); x.quadraticCurveTo(W - 150, 118, W - 160, 215); x.quadraticCurveTo(W - 110, 235, W - 96, H / 2); x.fill();
      // kaptur bez twarzy
      x.fillStyle = '#94806f'; x.beginPath(); x.moveTo(W / 2, 112); x.quadraticCurveTo(W / 2 + 50, 150, W / 2 + 36, 226); x.lineTo(W / 2 - 36, 226); x.quadraticCurveTo(W / 2 - 50, 150, W / 2, 112); x.fill();
      x.fillStyle = '#100d0e'; x.beginPath(); x.moveTo(W / 2, 124); x.quadraticCurveTo(W / 2 + 38, 156, W / 2 + 26, 220); x.lineTo(W / 2 - 26, 220); x.quadraticCurveTo(W / 2 - 38, 156, W / 2, 124); x.fill();
      x.strokeStyle = '#94806f'; x.lineWidth = 3; for (let i = 0; i < 5; i++) { x.beginPath(); x.moveTo(W / 2 - 70 + i * 35, H / 2); x.lineTo(W / 2 - 24 + i * 12, 232); x.stroke(); } x.restore(); } }
  else for (const [a, b] of PIPS[n]) pip(x, k, W / 2 + a * 74, H / 2 + b * 178, 34, b > 0);
  grime(x, seed); })); }
const back = () => ctex(canvas(W, H, (x) => { x.fillStyle = '#8d7a6c'; x.fillRect(0, 0, W, H); x.fillStyle = '#1c2a22'; x.fillRect(20, 20, W - 40, H - 40);
  x.strokeStyle = '#4c6a4e'; x.lineWidth = 3; x.save(); x.beginPath(); x.rect(34, 34, W - 68, H - 68); x.clip();
  for (let i = -20; i < 40; i++) for (const s of [1, -1]) { x.beginPath(); x.moveTo(i * 33, 0); x.lineTo(i * 33 + s * H * 0.7, H); x.stroke(); } x.restore();
  x.lineWidth = 5; x.strokeRect(34, 34, W - 68, H - 68); x.fillStyle = '#1c2a22'; x.beginPath(); x.ellipse(W / 2, H / 2, 92, 124, 0, 0, 7); x.fill(); x.stroke();
  x.fillStyle = '#5f845f'; x.beginPath(); x.moveTo(W / 2, H / 2 - 96); x.quadraticCurveTo(W / 2 + 74, H / 2, W / 2, H / 2 + 96); x.quadraticCurveTo(W / 2 - 74, H / 2, W / 2, H / 2 - 96); x.fill();
  x.fillStyle = '#12100f'; x.beginPath(); x.ellipse(W / 2, H / 2, 13, 58, 0, 0, 7); x.fill(); grime(x, 91); }));

export async function make() {
  const R = rig({ exposure: 0.95, keyInt: 3.1, domeInt: 1.5, keyCol: 0xf0ddd0 }), { scene, state } = R, r = rng(23);
  const font = new FontFace('Grenze', 'url(/game/assets/fonts/GrenzeGotisch-Variable.ttf)', { weight: '100 900' }); document.fonts.add(await font.load());
  scene.environment = envFrom(R.renderer, 0x070807, [[0xc9bcb0, 4, [-9, 11, 9], 9, 5], [PAL.grace, 3, [13, 1, 7], 5, 9]]);
  scene.environmentIntensity = 0.45;
  R.point(PAL.grace, 34, 20, [9, 5, 4]);
  const mat = (map) => new THREE.MeshStandardMaterial({ map, roughness: 0.78, metalness: 0 });
  const backM = mat(back()), rim = new THREE.MeshStandardMaterial({ color: 0x5d4d43, roughness: 0.95 });
  const faces = [[1, 0], [12, 1], [7, 3], [13, 0], [9, 2], [5, 0], [11, 3], [3, 1], [8, 0], [1, 1], [2, 2], [13, 1]].map(([n, k], i) => mat(face(n, k, 50 + i)));
  // karta lekko wygięta; z = lico, tył osobną siatką
  const flat = (geo) => { const p = geo.attributes.position, uv = geo.attributes.uv; for (let i = 0; i < p.count; i++) { uv.setXY(i, p.getX(i) / CW + 0.5, p.getY(i) / CH + 0.5); } return geo; };
  const grid = () => { const s = rounded(CW, CH, 0.24), g = new THREE.PlaneGeometry(CW, CH, 10, 14), p = g.attributes.position, q = 0.24;
    for (let i = 0; i < p.count; i++) { let x = p.getX(i), y = p.getY(i); const dx = Math.abs(x) - (CW / 2 - q), dy = Math.abs(y) - (CH / 2 - q);
      if (dx > 0 && dy > 0) { const L = Math.hypot(dx, dy); if (L > q) { x = Math.sign(x) * (CW / 2 - q + dx / L * q); y = Math.sign(y) * (CH / 2 - q + dy / L * q); } } p.setXY(i, x, y); } s; return flat(g); };
  const bend = (g, k, tw) => { const p = g.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, p.getZ(i) + k * p.getX(i) ** 2 + tw * p.getX(i) * p.getY(i)); g.computeVertexNormals(); return g; };
  const shapes = [[0.02, 0.006], [-0.018, 0.01], [0.012, -0.012], [0.035, 0], [-0.03, -0.006]].map(([k, t]) => { const f = bend(grid(), k, t), b = bend(grid(), k, t);
    const ix = b.index.array; for (let i = 0; i < ix.length; i += 3) { const q = ix[i]; ix[i] = ix[i + 1]; ix[i + 1] = q; } b.computeVertexNormals(); const q = b.attributes.position; for (let i = 0; i < q.count; i++) q.setZ(i, q.getZ(i) - 0.022);
    return [f, b]; });
  const mk = (i, fm) => { const g = new THREE.Group(), [f, b] = shapes[i % shapes.length];
    for (const [q, m] of [[f, fm], [b, backM]]) { const e = new THREE.Mesh(q, m); e.castShadow = e.receiveShadow = true; g.add(e); } scene.add(g); return g; };

  // --- docelowe miejsca: gęsta zakładka 9 × 4 (pełne krycie) + druga warstwa na wierzchu
  const cards = []; let id = 0;
  const layer = (nx, ny, sx, sy, z0, jit) => { for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) {
    const p = V((i - (nx - 1) / 2) * sx + (r() - 0.5) * jit + (j % 2) * 0.5, (j - (ny - 1) / 2) * sy + (r() - 0.5) * jit, 0);
    const fan = Math.atan2(p.x - 9, p.y + 12) * -0.75; const faceUp = r() < 0.58;
    cards.push({ g: mk(id, faces[(id * 5 + 1) % faces.length]), p, z0, a: fan + (r() - 0.5) * 0.5, up: faceUp, r: r(), r2: r(), ax: axis(r), i: id++ }); } };
  layer(9, 5, 2.35, 2.75, 0.1, 0.5); layer(6, 3, 3.5, 3.6, 0.9, 1.6);
  const dist = (p) => p.distanceTo(V(9.6, -5.4, 0)), dm = Math.max(...cards.map((c) => dist(c.p)));
  cards.forEach((c, k) => { const u = dist(c.p) / dm; c.t0 = c.z0 > 0.5 ? 5 + u * 7 : u * 9 + c.r * 1.2; c.t1 = c.t0 + 8 + c.r2 * 2; c.z = c.z0 + (k % 9) * 0.035 + u * 0.25 + c.r * 0.12;
    const d = c.p.clone().sub(V(5, -3, 0)), L = d.length() || 1; c.o0 = 25 + c.p.distanceTo(V(2.2, 0, 0)) * 0.42 - (c.z0 > 0.5 ? 1.5 : 0) + c.r * 1.2; d.multiplyScalar(1 / L);
    c.v = V(-9 - c.r * 15 + d.x * 9, 6 + c.r2 * 13 + d.y * 12, 20 + c.r * 26); c.w = 5 + c.r2 * 9; });
  // --- kości: jedna duża wpada na wierzch, druga mniejsza
  const bone = new THREE.MeshStandardMaterial({ color: 0x8c7767, roughness: 0.6 }), dot = new THREE.MeshStandardMaterial({ color: 0x3a0b0c, roughness: 0.5 });
  const die = (s) => { const g = new THREE.Group(), e = new THREE.BoxGeometry(1, 1, 1, 10, 10, 10), p = e.attributes.position;
    for (let i = 0; i < p.count; i++) { const v = V(p.getX(i), p.getY(i), p.getZ(i)), c = v.clone().clampScalar(-0.36, 0.36), d = v.clone().sub(c); if (d.length() > 0.14) d.setLength(0.14); v.copy(c).add(d); p.setXYZ(i, v.x, v.y, v.z); }
    e.computeVertexNormals(); const m = new THREE.Mesh(e, bone); m.castShadow = m.receiveShadow = true; g.add(m);
    const P = { 1: [[0, 0]], 2: [[-1, -1], [1, 1]], 3: [[-1, -1], [0, 0], [1, 1]], 4: [[-1, -1], [1, 1], [1, -1], [-1, 1]], 5: [[-1, -1], [1, 1], [1, -1], [-1, 1], [0, 0]], 6: [[-1, -1], [1, 1], [1, -1], [-1, 1], [-1, 0], [1, 0]] };
    [[6, 0, 0], [1, Math.PI, 0], [3, 0, Math.PI / 2], [4, 0, -Math.PI / 2], [5, Math.PI / 2, 0], [2, -Math.PI / 2, 0]].forEach(([n, rx, ry]) => { const h = new THREE.Group(); h.rotation.set(rx, ry, 0);
      for (const [a, b] of P[n]) { const q = new THREE.Mesh(new THREE.SphereGeometry(0.095, 14, 9), dot); q.scale.z = 0.3; q.position.set(a * 0.25, b * 0.25, 0.488); q.receiveShadow = true; h.add(q); } g.add(h); });
    g.scale.setScalar(s); scene.add(g); return g; };
  const dice = [{ g: die(1.9), to: V(2.6, 0.4, 2.3), w: 9, v: V(-6, 7, 38), ax: V(1, 0.6, 0.3).normalize() }, { g: die(1.35), to: V(-1.6, -1.9, 2.1), w: -11, v: V(-16, 3, 33), ax: V(0.4, 1, -0.5).normalize() }];
  const bitG = new THREE.PlaneGeometry(0.16, 0.11);
  const bits = swarm(scene, bitG, new THREE.MeshStandardMaterial({ color: 0x8c7868, side: THREE.DoubleSide, roughness: 1 }), [...Array(90)].map(() => ({ born: 21 + r() * 9,
    p: V((r() - 0.5) * 18, (r() - 0.5) * 10, 1), v: V(-14 * r(), 4 + 10 * r(), 5 + 22 * r()), axis: axis(r), w: 8 + 14 * r(), g: 16, drag: 1, s: 0.4 + r() * 1.3 })));

  return R.api((f) => {
    // stara ilustracja znika pod pełną zakładką, nowa jest już pod kartami, gdy odlatują
    state.whole = f < HIT; R.whole.visible = f < HIT; state.oldLit = smooth(span(f, 0, 6)); state.newLit = 0.95 * (1 - smooth(span(f, 36, 47)));
    for (const c of cards) { const g = c.g, u = span(f, c.t0, c.t1), e = outCubic(u); g.visible = f > c.t0;
      const rest = new THREE.Quaternion().setFromEuler(new THREE.Euler(0, c.up ? 0 : Math.PI, 0)); rest.premultiply(new THREE.Quaternion().setFromAxisAngle(V(0, 0, 1), c.a));
      if (f < c.o0) { g.position.copy(FROM).lerp(c.p.clone().setZ(c.z), e); g.position.z += Math.sin(Math.PI * e) * (2.2 + c.r * 2); g.position.x += Math.sin(Math.PI * e) * (c.r2 - 0.5) * 4;
        const spin = new THREE.Quaternion().setFromAxisAngle(c.ax, (1 - e) * (3 + c.r * 5)); g.quaternion.copy(rest).multiply(spin); }
      else { const t = (f - c.o0) / 60; g.position.copy(c.p).setZ(c.z).addScaledVector(c.v, t * (0.35 + Math.min(1, t * 7) * 0.9)); g.position.y -= 7 * t * t;
        g.quaternion.setFromAxisAngle(c.ax, c.w * t * Math.min(1.4, 0.3 + t * 5)).multiply(rest); }
      if (g.position.z > CAM_Z - 1.6) g.visible = false; }
    dice.forEach((d, i) => { const t0 = 11 + i * 1.5, t1 = HIT - 1 + i, u = span(f, t0, t1), e = u * (2 - u), q = Math.max(0, (f - 26 - i) / 60); d.g.visible = f > t0;
      d.g.position.copy(V(11, -3, 9)).lerp(d.to, e); d.g.position.z += Math.abs(Math.cos(u * 4.71)) * (1 - u) * 3; d.g.position.addScaledVector(d.v, q);
      d.g.quaternion.setFromAxisAngle(d.ax, (1 - e) * d.w + 0.5 + i + q * d.w); if (d.g.position.z > CAM_Z - 1.6) d.g.visible = false; });
    bits(f);
  });
}
