// Dużo Zaworów: czerwone koła zaworów (jak ikona licznika) spadają jedno na drugie, największe siada na szczycie i się zakręca.
import * as THREE from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
import * as K from '/kit.js';
import * as M from '/prize/motion.js';
export const FRAMES = Math.round(M.T.end * K.FPS), EVENTS = Object.fromEntries(Object.entries(M.T).map(([k, v]) => [k, Math.round(v * K.FPS)]));
const { T, FLOOR } = M, SIZE = [0.60, 0.55, 0.62, 0.52, 0.58, 0.50, 0.56, 0.52, 0.48];  // jak w plan.mjs
K.environment(new THREE.Color(0.10, 0.02, 0.018), 1.1);

// --- koło zaworu: obręcz z ośmioma garbami, cztery ramiona, ciemna piasta, stalowa nakrętka ---
function wheel() {  // promień 1, oś z
  const A = 160, B = 28, pos = [], uv = [], idx = [];
  for (let i = 0; i <= A; i++) for (let j = 0; j <= B; j++) {
    const a = i / A * 6.28318, b = j / B * 6.28318, bump = 0.5 + 0.5 * Math.cos(a * 8), k = bump ** 1.2, w = 0.125 + 0.048 * k, r = 0.775 + 0.052 * k + w * Math.cos(b), z = (0.125 + 0.012 * k) * Math.sin(b);
    pos.push(Math.sin(a) * r, Math.cos(a) * r, z); uv.push(i / A * 4, j / B);
  }
  for (let i = 0; i < A; i++) for (let j = 0; j < B; j++) { const o = i * (B + 1) + j; idx.push(o, o + 1, o + B + 1, o + 1, o + B + 2, o + B + 1); }
  const rim = new THREE.BufferGeometry(); rim.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); rim.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); rim.setIndex(idx); rim.computeVertexNormals();
  const n = rim.attributes.normal; for (let j = 0; j <= B; j++) { const a = j, b = A * (B + 1) + j; for (const f of ['setX', 'setY', 'setZ']) { const g = f.replace('s', 'g'); const m = (n[g](a) + n[g](b)) / 2; n[f](a, m); n[f](b, m); } }
  const arms = [0, 1, 2, 3].map((i) => { const g = new THREE.LatheGeometry([[0.098, 0.18], [0.078, 0.34], [0.074, 0.48], [0.088, 0.62], [0.115, 0.72]].map(([x, y]) => new THREE.Vector2(x, y)), 24); g.rotateZ(i * Math.PI / 2); return g; });
  const hub = new THREE.LatheGeometry([[0.0, -0.17], [0.23, -0.17], [0.275, -0.13], [0.285, 0.10], [0.255, 0.155], [0.17, 0.165], [0.16, 0.14], [0, 0.14]].map(([x, y]) => new THREE.Vector2(x, y)), 48); hub.rotateX(Math.PI / 2);
  const nut = new THREE.CylinderGeometry(0.128, 0.145, 0.12, 6).toNonIndexed(); nut.computeVertexNormals(); nut.rotateX(Math.PI / 2); nut.translate(0, 0, 0.20);
  const dome = new THREE.SphereGeometry(0.082, 24, 12, 0, 6.2832, 0, 1.5708).toNonIndexed(); dome.scale(1, 0.75, 1); dome.rotateX(Math.PI / 2); dome.translate(0, 0, 0.255);
  const stem = new THREE.CylinderGeometry(0.10, 0.12, 0.10, 6).toNonIndexed(); stem.computeVertexNormals(); stem.rotateX(-Math.PI / 2); stem.translate(0, 0, -0.20);  // trzpień z tyłu
  return { red: mergeGeometries([rim, ...arms]), hub, steel: mergeGeometries([nut, dome, stem]), hull: mergeGeometries([rim, ...arms, hub]) };
}
const paint = (() => {  // lakier: przybrudzenie, obtłuczenia do gołego żeliwa
  const c = document.createElement('canvas'); c.width = 1024; c.height = 512; const x = c.getContext('2d'); x.fillStyle = '#ab1614'; x.fillRect(0, 0, 1024, 512);
  x.globalCompositeOperation = 'multiply'; x.globalAlpha = 0.62; x.drawImage(K.grime(23, 140), 0, 0); x.globalAlpha = 1; x.globalCompositeOperation = 'source-over';
  for (let i = 0; i < 70; i++) { const a = K.h(i, 1) * 1024, b = K.h(i, 2) * 512, s = 3 + 12 * K.h(i, 3) ** 2; x.beginPath(); for (let j = 0; j < 9; j++) { const q = j / 9 * 6.2832, r = s * (0.6 + 0.8 * K.h(i * 9 + j, 4)); x.lineTo(a + Math.cos(q) * r * 1.8, b + Math.sin(q) * r); } x.closePath(); x.fillStyle = i % 3 ? '#4a1110' : '#57514f'; x.fill(); }
  return K.tex(c, true);
})();
const gr = K.tex(K.grime(11, 150)), G = wheel();
const RED = K.P ? K.matte(0x96282a, null, 0.72) : new THREE.MeshPhysicalMaterial({ map: paint, metalness: 0.25, roughness: 0.72, roughnessMap: gr, bumpMap: gr, bumpScale: 1.3, clearcoat: 0.24, clearcoatRoughness: 0.38 });
const HUB = K.P ? K.matte(0x5a2228, null, 0.8) : new THREE.MeshPhysicalMaterial({ color: 0x5c1012, metalness: 0.35, roughness: 0.75, roughnessMap: gr, bumpMap: gr, bumpScale: 0.9 });
const STEEL = K.P ? K.matte(K.P.metal.steel) : new THREE.MeshPhysicalMaterial({ color: 0x8f888c, metalness: 1, roughness: 0.75, roughnessMap: gr, bumpMap: gr, bumpScale: 0.4 });
function make(S, ink) {
  const g = new THREE.Group(); g.scale.setScalar(S);
  for (const [geo, mat] of [[G.red, RED], [G.hub, HUB], [G.steel, STEEL]]) { const m = new THREE.Mesh(geo, mat); m.castShadow = m.receiveShadow = true; g.add(m); }
  const I = K.INK(ink); g.add(new THREE.Mesh(G.hull, I), new THREE.Mesh(G.steel, I)); K.scene.add(g); return g;
}
const mv = await K.moves('/prize/moves.json'), small = SIZE.map((s) => make(s, 0.0125)), hero = make(M.R, 0.016);
hero.rotation.order = 'YXZ';

// uderzenia kół o posadzkę i o siebie – z fizyki: nagła zmiana prędkości w pionie
const HITS = [];
{ const a = new THREE.Vector3(), b = new THREE.Vector3(), c = new THREE.Vector3(), q = new THREE.Quaternion(), d = 1 / mv.rate;
  for (let i = 0; i < mv.count; i++) { let last = -1; for (let t = mv.born[i] + 3 * d; t < T.hit + 0.6; t += d) { if (!mv.at(t - d, i, a, q) || !mv.at(t, i, b, q) || !mv.at(t + d, i, c, q)) continue; const j = ((c.y - b.y) - (b.y - a.y)) / d; if (j > 3.2 && t - last > 0.12) { last = t; HITS.push({ t, x: b.x, y: b.y - SIZE[i] * 0.4, z: b.z, j }); } } } }
const TOPY = M.REST - M.R, SPK = HITS.map((e, i) => ({ t: e.t, p: [e.x, Math.max(FLOOR + 0.04, e.y), e.z + 0.35], n: Math.round(Math.min(22, 3.0 * e.j)), v: 3.2, up: 3.4, seed: 1000 + i * 37, life: 0.75 }));
SPK.push({ t: T.hit, p: [0, TOPY + 0.05, 0.4], n: 85, v: 5.2, up: 5.6, seed: 100, life: 1.15 });
for (const [i, s] of [[0, -1], [1, 1]]) SPK.push({ t: T.hit + 0.10, over: 0.62, p: [s * 0.62, TOPY + 0.25, 0.42], n: 60, v: 4.6, up: 3.2, dir: s > 0 ? 0.25 : 3.4, fan: 0.9, seed: 300 + i * 100, life: 0.7 });  // koło szlifuje o stertę
SPK.forEach((e) => { e.far = 1.5; });
const p = new THREE.Vector3(), q = new THREE.Quaternion(), LAMP = new THREE.Color(1, 0.55, 0.30);
function pose(t) {
  small.forEach((g, i) => { g.visible = mv.at(t, i, p, q); if (g.visible) { g.position.copy(p); g.quaternion.copy(q); } });
  const b = M.big(t); hero.visible = b.y < 5; hero.position.set(b.x, b.y, M.Z); hero.rotation.set(b.lean, b.yaw, b.roll + b.spin);
  const f = (t0, d) => (t < t0 ? 0 : Math.exp(-(t - t0) * d));
  K.scene.environmentRotation.y = 0.40 * Math.sin((t - T.hit) * 2.1) * K.seg(t, T.hit, T.hit + 0.4);
  K.burst.color.copy(LAMP); K.burst.position.set(0, TOPY + 0.2, 1.7); K.burst.intensity = (K.P ? 0.35 : 1) * (24 * f(T.hit, 6) + 5 * (K.seg(t, T.hit + 0.08, T.hit + 0.2) - K.seg(t, T.hit + 0.5, T.hit + 0.9)));
  K.sparks(t, SPK, FLOOR, LAMP);
}
const DU = HITS.filter((e) => e.j > 6).map((e, i) => ({ t: e.t, p: [e.x, 0, e.z], n: 4, w: 0.7, k: 0.55, seed: 10 + i * 7 })); DU.push({ t: T.hit, p: [0, 0, 0.2], n: 14, w: 1.9, k: 1.0, seed: 400 });
function glow(t) {
  const U = K.glowU, f = (t0, d) => (t < t0 ? 0 : Math.exp(-(t - t0) * d)), [sx, sy] = K.flatOf(0, FLOOR, 0), c = t - T.hit, pile = K.seg(t, 0.2, T.hit);
  U.c0.value.setRGB(0.120, 0.018, 0.016); U.c1.value.setRGB(0.52, 0.135, 0.075); U.dust.value.setRGB(0.100, 0.082, 0.085);
  U.light.value.set(0, -0.15, 0.28 * pile + 0.55 * f(T.hit, 2.4) + (c > 0 ? 0.50 * K.seg(c, 0, 0.2) + 0.07 * Math.sin(t * 5) : 0), 1.3);
  U.rays.value = 0.85 * f(T.hit, 1.8) + 0.42 * K.seg(c, 0, 0.4); U.flash.value = 0.85 * f(T.hit, 8.5);
  U.shadow.value.set(sx, sy + 0.02, 0.62 * pile, 0.7 + 0.75 * pile);
  U.ringA.value.set(sx, sy + 0.1, 0.4 + 2.3 * (1 - Math.exp(-Math.max(0, c) * 4)), c > 0 ? 0.75 * Math.exp(-c * 7.5) : 0);
  K.setPuffs(DU.flatMap((e) => K.dustAt(t, e, FLOOR))); K.setMotes(K.motes(t, T.hit + 0.05, 34, 0.85));
}
export const frame = (i) => K.frame(i, pose, glow);
