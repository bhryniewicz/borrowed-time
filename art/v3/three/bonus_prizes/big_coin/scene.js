// Duże monety: wielka moneta wbija się na sztorc, wiruje, spod niej bije fontanna monet i spada w stos.
import * as THREE from 'three';
import * as K from '/kit.js';
import * as M from '/prize/motion.js';
export const FRAMES = Math.round(M.T.end * K.FPS), EVENTS = Object.fromEntries(Object.entries(M.T).map(([k, v]) => [k, Math.round(v * K.FPS)]));
const { T, FLOOR } = M;
K.environment(new THREE.Color(0.10, 0.062, 0.022), 1.1);

// --- moneta: lico z rogatą czaszką (znak z ikony licznika), rant z ząbkami; atlas: lico 1024×1024, pod nim pas rantu ---
const W = 1024, SIDE = 128;
function skull(x) {
  const P = (a, b) => [W / 2 + a * W / 2, W / 2 - b * W / 2], L = [[-0.455, 0.60], [-0.555, 0.44], [-0.565, 0.27], [-0.50, 0.13], [-0.435, 0.03], [-0.425, -0.12], [-0.37, -0.23], [-0.275, -0.31], [-0.265, -0.57]];
  x.beginPath(); x.moveTo(...P(...L[0]));
  const mid = (a, b) => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
  for (let i = 1; i < 7; i++) { const m = mid(L[i], L[i + 1]); x.quadraticCurveTo(...P(...L[i]), ...P(...m)); }
  x.lineTo(...P(...L[7])); x.lineTo(...P(...L[8]));
  for (const [a, b] of [[-0.165, -0.585], [-0.165, -0.43], [-0.075, -0.43], [-0.075, -0.60], [0.075, -0.60], [0.075, -0.43], [0.165, -0.43], [0.165, -0.585], [0.265, -0.57], [0.275, -0.31]]) x.lineTo(...P(a, b));
  const Rr = L.slice(0, 7).reverse().map(([a, b]) => [-a, b]);
  for (let i = 0; i < 6; i++) { const m = mid(Rr[i], Rr[i + 1]); x.quadraticCurveTo(...P(...Rr[i]), ...P(...m)); }
  x.lineTo(...P(0.455, 0.60));
  x.quadraticCurveTo(...P(0.415, 0.36), ...P(0.33, 0.265)); x.quadraticCurveTo(...P(0.20, 0.205), ...P(0, 0.205)); x.quadraticCurveTo(...P(-0.20, 0.205), ...P(-0.33, 0.265)); x.quadraticCurveTo(...P(-0.415, 0.36), ...P(-0.455, 0.60));
  x.closePath();
  for (const s of [-1, 1]) { const [a, b] = P(s * 0.215, -0.02); x.moveTo(a + 62, b); x.ellipse(a, b, 62, 62, 0, 0, 7); }
  x.moveTo(...P(0, -0.13)); x.lineTo(...P(-0.055, -0.27)); x.lineTo(...P(0.055, -0.27)); x.closePath();
}
function atlas(kind) {
  const c = document.createElement('canvas'); c.width = W; c.height = W + SIDE; const x = c.getContext('2d'), C = W / 2;
  if (kind === 'map') {
    x.fillStyle = '#d6a653'; x.fillRect(0, 0, W, W + SIDE);
    const g = x.createRadialGradient(C, C, 100, C, C, C); g.addColorStop(0, 'rgba(255,226,160,.20)'); g.addColorStop(0.74, 'rgba(120,70,20,.16)'); g.addColorStop(0.80, 'rgba(60,30,8,.55)'); g.addColorStop(0.86, 'rgba(255,220,150,.10)'); g.addColorStop(1, 'rgba(80,44,12,.35)');
    x.fillStyle = g; x.fillRect(0, 0, W, W);
    x.globalAlpha = 0.30; x.globalCompositeOperation = 'multiply'; x.drawImage(K.grime(31, 60, W, W), 0, 0); x.globalAlpha = 1; x.globalCompositeOperation = 'source-over';
    x.save(); x.shadowColor = 'rgba(50,22,6,.8)'; x.shadowBlur = 22; x.fillStyle = '#1c0d0c'; skull(x); x.fill('evenodd'); x.restore();
    x.fillStyle = '#6d4a1c'; for (let i = 0; i < 128; i++) x.fillRect(i * 8, W, 3, SIDE);
  } else {  // wysokość
    x.fillStyle = '#8c8c8c'; x.fillRect(0, 0, W, W + SIDE);
    x.lineWidth = 62; x.strokeStyle = '#e8e8e8'; x.filter = 'blur(6px)'; x.beginPath(); x.arc(C, C, C * 0.885, 0, 7); x.stroke();
    x.lineWidth = 14; x.strokeStyle = '#5a5a5a'; x.beginPath(); x.arc(C, C, C * 0.795, 0, 7); x.stroke();
    x.filter = 'blur(5px)'; x.fillStyle = '#383838'; skull(x); x.fill('evenodd'); x.filter = 'none';
    x.fillStyle = '#303030'; for (let i = 0; i < 128; i++) x.fillRect(i * 8, W, 3, SIDE);
    x.globalAlpha = 0.16; x.drawImage(K.grime(5, 160, W, W), 0, 0); x.globalAlpha = 1;
  }
  return c;
}
const rough = (() => { const c = K.grime(19, 120, W, W + SIDE), x = c.getContext('2d'); x.fillStyle = 'rgba(255,255,255,.75)'; skull(x); x.fill('evenodd'); return c; })();
const metalMap = (() => { const c = document.createElement('canvas'); c.width = W; c.height = W + SIDE; const x = c.getContext('2d'); x.fillStyle = '#fff'; x.fillRect(0, 0, W, W + SIDE); x.fillStyle = '#202020'; skull(x); x.fill('evenodd'); return c; })();
/** Mat: lico w trzech płaskich barwach – pole, rant i czaszka z ciemnym obrysem; bez rys i rysowanych obrączek. */
function flatAtlas() {
  const c = document.createElement('canvas'); c.width = W; c.height = W + SIDE; const x = c.getContext('2d'), C = W / 2;
  x.fillStyle = '#c79f52'; x.fillRect(0, 0, W, W + SIDE);
  x.fillStyle = 'rgba(70,42,16,.26)'; x.beginPath(); x.arc(C, C, C * 0.80, 0, 7); x.fill();
  x.lineWidth = 15; x.strokeStyle = '#3a2412'; x.beginPath(); x.arc(C, C, C * 0.80, 0, 7); x.stroke();
  x.fillStyle = '#1c1214'; x.strokeStyle = '#1c1214'; x.lineJoin = 'round'; x.lineWidth = 8; skull(x); x.stroke(); skull(x); x.fill('evenodd');
  x.fillStyle = '#5a3d1c'; for (let i = 0; i < 64; i++) x.fillRect(i * 16, W, 5, SIDE);
  return c;
}
const gold = K.P ? K.matte(0xffffff, K.tex(flatAtlas(), true)) : new THREE.MeshPhysicalMaterial({ map: K.tex(atlas('map'), true), metalness: 1, metalnessMap: K.tex(metalMap), roughness: 0.62, roughnessMap: K.tex(rough), bumpMap: K.tex(atlas('bump')), bumpScale: 3.2, clearcoat: 0.12, clearcoatRoughness: 0.45, envMapIntensity: 1.05 });
function coin(R, H, seg) {  // profil rantu i wklęsłe lico
  const b = Math.min(H * 0.45, R * 0.05), prof = [[0, H * 0.78], [R * 0.55, H * 0.78], [R * 0.78, H * 0.80], [R * 0.84, H * 0.98], [R - b * 1.4, H], [R - b * 0.4, H - b * 0.35], [R, H - b * 1.2]];
  const pts = [...prof.map(([r, y]) => new THREE.Vector2(r, y)), ...prof.slice().reverse().map(([r, y]) => new THREE.Vector2(r, -y))].reverse();
  const g = new THREE.LatheGeometry(pts, seg), p = g.attributes.position, u = g.attributes.uv, n = pts.length;
  for (let i = 0; i < p.count; i++) {
    const j = i % n, a = Math.floor(i / n) / seg, side = j === n / 2 || j === n / 2 - 1, F = W / (W + SIDE), y = p.getY(i);
    if (side) u.setXY(i, a * (seg > 80 ? 2 : 1), (1 - F) * (0.5 + 0.4 * Math.sign(y)));
    else u.setXY(i, 0.5 + p.getX(i) / R / 2 * Math.sign(y), 1 - F * (0.5 + p.getZ(i) / R / 2));
  }
  return g;
}
const hero = new THREE.Group(), face = new THREE.Group(), hg = coin(M.R, M.HH, 160), hm = new THREE.Mesh(hg, gold);
hm.castShadow = hm.receiveShadow = true; hm.rotation.x = Math.PI / 2; hm.add(new THREE.Mesh(hg, K.INK(0.016))); face.add(hm); hero.add(face); K.scene.add(hero);
hero.rotation.order = 'YZX';
const mv = await K.moves('/prize/moves.json'), sg = coin(0.255, 0.034, 48), small = new THREE.InstancedMesh(sg, gold, mv.count), ink = new THREE.InstancedMesh(sg, K.INK(0.010), mv.count);
small.castShadow = small.receiveShadow = true;
for (const m of [small, ink]) { m.frustumCulled = false; K.scene.add(m); }
ink.instanceMatrix = small.instanceMatrix;
const tone = new THREE.Color(); for (let i = 0; i < mv.count; i++) { const k = K.P ? 0.86 + 0.22 * K.h(i, 41) : 0.80 + 0.34 * K.h(i, 41); small.setColorAt(i, tone.setRGB(k, k * (0.95 + 0.07 * K.h(i, 42)), k * (0.86 + 0.2 * K.h(i, 43)))); }

const LAMP = new THREE.Color(1, 0.72, 0.34), F = [0, FLOOR + 0.05, 0.1];
const SP = [{ t: T.drop, p: F, n: 46, v: 4.2, up: 4.6, seed: 100 }, { t: T.drop + 0.1, over: T.hit - T.drop - 0.1, p: F, n: 40, v: 3.4, up: 2.4, seed: 300, life: 0.7 }, { t: T.hit, p: F, n: 70, v: 3.6, up: 8.5, seed: 500 }, { t: T.land, p: [0, FLOOR + 0.35, 0.3], n: 34, v: 4, up: 3.6, seed: 700 }];
const p = new THREE.Vector3(), q = new THREE.Quaternion(), m4 = new THREE.Matrix4(), one = new THREE.Vector3(1, 1, 1), none = new THREE.Matrix4().makeScale(0, 0, 0);
function pose(t) {
  const b = M.big(t);
  hero.position.set(b.x, b.y, 0); hero.rotation.set(b.lean, b.yaw, b.roll);
  for (let i = 0; i < mv.count; i++) small.setMatrixAt(i, mv.at(t, i, p, q) ? m4.compose(p, q, one) : none);
  small.instanceMatrix.needsUpdate = true;
  const f = (t0, d) => (t < t0 ? 0 : Math.exp(-(t - t0) * d));
  K.scene.environmentRotation.y = (0.30 + 0.16 * Math.sin((t - T.land) * 3.4)) * K.seg(t, T.drop, T.land);  // odblask przechodzi po stosie
  K.burst.color.copy(LAMP); K.burst.position.set(0.1, FLOOR + 0.5 + 0.8 * K.seg(t, T.hit, T.hit + 0.3), 1.5); K.burst.intensity = (K.P ? 0.35 : 1) * (9 * f(T.drop, 9) + 26 * f(T.hit, 4.2) + 7 * f(T.land, 6));
  K.sparks(t, SP, FLOOR, LAMP);
}
const DU = [{ t: T.drop, p: F, n: 9, w: 1.3, k: 0.95, seed: 10 }, { t: T.hit, p: F, n: 12, w: 1.5, k: 0.85, seed: 40 }, { t: T.land, p: F, n: 9, w: 1.7, k: 0.55, seed: 70 }];
function glow(t) {
  const U = K.glowU, f = (t0, d) => (t < t0 ? 0 : Math.exp(-(t - t0) * d)), [sx, sy] = K.flatOf(0, FLOOR, 0), pile = K.seg(t, T.hit + 0.5, T.land + 0.5), near = K.clamp(1 - (M.big(t).y - M.R - FLOOR) / 4) ** 2;
  U.c0.value.setRGB(0.145, 0.076, 0.020); U.c1.value.setRGB(0.62, 0.38, 0.12); U.dust.value.setRGB(0.105, 0.085, 0.080);
  const on = K.seg(t, 0, T.drop);
  U.light.value.set(0, -0.35 + 0.35 * K.seg(t, T.hit, T.hit + 0.3), 0.30 * on + 0.75 * f(T.hit, 2.2) + 0.55 * K.seg(t, T.hit, T.land) + 0.08 * Math.sin(t * 5) * pile, 1.25);
  U.rays.value = 0.95 * f(T.hit, 1.8) + 0.45 * pile; U.flash.value = 0.45 * f(T.drop, 11) + 1.0 * f(T.hit, 8) + 0.35 * f(T.land, 9);
  U.shadow.value.set(sx, sy + 0.02, 0.35 * near + 0.45 * pile, 0.75 + 0.75 * pile);
  const a = t - T.hit, c = t - T.drop, w = a > 0 ? a : Math.max(0, c); U.ringA.value.set(sx, sy, 0.3 + 2.4 * (1 - Math.exp(-w * 4)), (c > 0 ? 0.55 : 0) * Math.exp(-w * 7.5) * (a > 0 ? 1.3 : 0.8));
  K.setPuffs(DU.flatMap((e) => K.dustAt(t, e, FLOOR))); K.setMotes(K.motes(t, T.hit + 0.05, 44, 0.9));
}
export const frame = (i) => K.frame(i, pose, glow);
