// Schemat: złożony druk firmowy rozkłada się w trzech ruchach, kreski dorysowują się tuszem, spada pieczątka firmy.
// Arkusz to siatka gięta w procesorze (zagięcia i wygięcie płatów), cienie rzuca żarówka. Rysunek Maszyny kładzie gra (`show.ink`).
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import * as K from '/kit.js';
import * as M from '/schematic/motion.js';
import * as P from '/schematic/paint.js';
import { lights } from '/mat/mat_presets.js';

export const FRAMES = Math.round(M.T.end * M.FPS), EVENTS = Object.fromEntries(Object.entries(M.T).map(([k, v]) => [k, Math.round(v * M.FPS)]));
const BODY = [1000, 1000], GLOW = [1200, 960], { W, H } = M;
const scene = new THREE.Scene(), cam = K.camera(...BODY), env = K.environment(1);
const key = K.sun(0xfff3e6, 2.75, [-3.4, 5.2, 7], 2048, 2.8), hemi = new THREE.HemisphereLight(0xfff8f0, 0xc4b8c0, 1.55), pop = new THREE.PointLight(0xfff2dc, 0, 9, 1.2);
pop.position.set(0, 0.4, 3); scene.add(key, hemi, pop);
const MAT = K.P && { ...K.P, metal: { ...K.P.metal, aces: false } }, dim = MAT ? MAT.glow : { light: 1, rays: 1, ring: 1 }, hot = MAT ? 0.25 : 1;  // preset matowy (scena bez ACES)
const PAPER = MAT && { ...MAT, tone: { ...MAT.tone, k: 1, brush: 0.03, edge: [0.22, 0.45, 0.66], level: [0.50, 0.66, 0.82, 1.0], shade: '#e6dcea', tint: 0 } };  // papier jaśniejszy, z łagodniejszym cieniem
if (MAT) { lights(MAT, key, new THREE.Object3D(), scene, THREE); hemi.intensity = 0; }

const NX = 120, NY = 96, geo = new THREE.PlaneGeometry(W, H, NX, NY), pos = geo.attributes.position, flat = pos.array.slice();
const frontTex = K.texture(P.paint(0, null, 0), true), backTex = K.texture(P.back, true); backTex.repeat.x = -1; backTex.offset.x = 1;
const mat = (map, side) => (MAT ? Object.assign(K.flatMat('#ffffff', map, PAPER), { side, transparent: true, alphaTest: 0.35 }) : new THREE.MeshStandardMaterial({ map, side, roughness: 0.95, metalness: 0, transparent: true, alphaTest: 0.35, envMapIntensity: 0 }));
const paper = new THREE.Group(); scene.add(paper);
for (const m of [mat(frontTex, THREE.FrontSide), mat(backTex, THREE.BackSide)]) { m.shadowSide = THREE.DoubleSide; const s = new THREE.Mesh(geo, m); s.castShadow = s.receiveShadow = true; s.frustumCulled = false; paper.add(s); }

/** Płat o długości d: kąt u nasady `a`, przyrost kąta `k` na jednostkę → [wzdłuż, w górę, kąt]. */
function bend(d, a, k) { let x = 0, z = 0; const n = 14, s = d / n; for (let i = 0; i < n; i++) { const q = Math.min(3.1416, a + k * (i + 0.5) * s); x += Math.cos(q) * s; z += Math.sin(q) * s; } return [x, z, Math.min(3.1416, a + k * d)]; }
function fold(p) {
  const c = H / 6, near = 0.016;
  for (let i = 0; i < pos.count; i++) {
    let x = flat[i * 3], y = flat[i * 3 + 1], z = 0;
    // żywy papier: brzegi oddychają, uderzenie stempla idzie falą
    const ex = Math.max(0, Math.abs(x) / (W / 2) - 0.72) / 0.28, ey = Math.max(0, Math.abs(y) / (H / 2) - 0.72) / 0.28;
    z += p.life * (ex * ex * ey + ey * ey * 0.35 * ex) * (0.13 + 0.05 * Math.sin(p.t * 4.2 + Math.sign(x) * 1.3 + Math.sign(y) * 0.8));
    const r = Math.hypot(x - M.STAMP[0], y - M.STAMP[1]); z += p.jolt * 0.05 * Math.exp(-r * 1.4) * Math.cos(r * 5);
    if (y > c) { const [d, u, q] = bend(y - c, p.top[0], p.top[1]); y = c + d - z * Math.sin(q); z = u + z * Math.cos(q) + near * p.top[0] / Math.PI; }
    else if (y < -c) { const [d, u, q] = bend(-c - y, p.low[0], p.low[1]); y = -c - d + z * Math.sin(q); z = u + z * Math.cos(q) + 2 * near * p.low[0] / Math.PI; }
    if (x > 0) { const [d, u, q] = bend(x, p.right[0], p.right[1]); x = d - z * Math.sin(q); z = u + z * Math.cos(q) + 5 * near * p.right[0] / Math.PI; }
    pos.setXYZ(i, x, y, z);
  }
  pos.needsUpdate = true; geo.computeVertexNormals();
}

// --- stempel: drewniany trzonek, stalowa obejma, poduszka z tuszem (jak assets/ui/stamp/undevil_stamp_tool.png) ---
const tool = new THREE.Group(), g1 = K.grime(23, 90); scene.add(tool);
const std = (color, roughness, metalness, hex) => (MAT ? K.flatMat(hex, null, MAT) : new THREE.MeshStandardMaterial({ color, roughness, metalness, bumpMap: g1, bumpScale: 0.5, envMap: env, envMapIntensity: 0.9 }));
const WOOD = std(0x6a2f22, 0.55, 0, '#8a4635'), STEEL = std(0x8c8e9a, 0.55, 0.9, MAT?.metal.steel), BASE = std(0x2c2a35, 0.8, 0.1, '#3f3e49'), PAD = std(0xb01518, 0.6, 0, '#a31b1b');
K.add(tool, new RoundedBoxGeometry(1.14, 0.06, 0.56, 3, 0.02), PAD, [0, 0.03, 0]); K.add(tool, new RoundedBoxGeometry(1.18, 0.20, 0.60, 4, 0.04), BASE, [0, 0.15, 0]); K.add(tool, new RoundedBoxGeometry(0.94, 0.09, 0.46, 4, 0.03), STEEL, [0, 0.28, 0]);
K.add(tool, K.lathe([[0.21, 0.31], [0.21, 0.42], [0.17, 0.45]], 48, false), STEEL);
K.add(tool, K.lathe([[0.17, 0.44], [0.13, 0.52], [0.095, 0.72], [0.10, 0.92], [0.17, 1.12], [0.215, 1.30], [0.195, 1.46], [0.11, 1.56], [0.0, 1.585]], 64), WOOD);

const glowScene = new THREE.Scene(), gu = { glow: { value: 0 }, flash: { value: 0 }, slam: { value: 0 }, a: { value: 0 }, t: { value: 0 }, bx: { value: new THREE.Vector4() }, ...K.spots(90) };
glowScene.add(K.sheet(...GLOW, gu, `uniform float glow, flash, slam, a, t; uniform vec4 bx; uniform int np; uniform vec4 pt[90];
  void main(){ vec2 q = p - bx.xy, b = abs(q) - bx.zw; float d = length(max(b, 0.)) + min(max(b.x, b.y), 0.), dd = max(d, 0.), th = atan(q.y, q.x), r = length(q); float fade = smoothstep(1., .25, length(p / vec2(${(GLOW[0] / 420).toFixed(3)}, ${(GLOW[1] / 420).toFixed(3)})));
    vec3 A = vec3(.20, .155, .135), B = vec3(.62, .52, .44), W = vec3(1., .95, .88);
    float ry = 0.; for (int i = 0; i < 3; i++) { float f = float(i); vec2 u = vec2(cos(th + f), sin(th + f)) * (1.8 + 1.5 * f); ry += pow(.55 * vn(u * 2. + vec2(f * 9., t * .5)) + .45 * vn(u * 3.4 - vec2(t * .5, f * 5.)), 3.1) * 1.6 * (1. - .22 * f); }
    vec3 L = (A * exp(-dd * 1.5) * glow * .9 + B * exp(-dd * 6.) * glow * .38) * ${dim.light.toFixed(3)} + mix(A, B, .5) * ry * exp(-dd * 1.2) * (glow * .8 + flash * 2.) * ${dim.rays.toFixed(3)} + W * exp(-dd * 4.) * flash * ${(0.7 * hot).toFixed(3)} + vec3(.42, .03, .03) * exp(-dd * 2.2) * slam * .8;
    if (a > 0.) { float rr = 1.2 + 2.6 * (1. - exp(-a * 4.)), w = .05 + .4 * a; L += B * exp(-pow((r - rr) / w, 2.)) * exp(-a * 7.) * ${(0.9 * dim.ring).toFixed(3)}; }
    vec2 bs = abs(q - vec2(.07, -.11)) - bx.zw; float ds = length(max(bs, 0.)) + min(max(bs.x, bs.y), 0.); float S = .55 * smoothstep(.22, -.04, ds);   // cień arkusza
    vec3 C = L * fade * pow(1. - S, 2.5); for (int i = 0; i < 90; i++) { if (i >= np) break; vec2 v = p - pt[i].xy; float e = dot(v, v) / (pt[i].z * pt[i].z); if (e < 60.) C += (W * exp(-e * 1.5) + B * exp(-e * .16) * .3) * pt[i].w * fade; }
    C += (h21(gl_FragCoord.xy + t) - .5) * .0016 * step(.0005, C.r); gl_FragColor = vec4(max(C, 0.), S); }`));

const bodyRT = K.target(BODY[0] * K.SS, BODY[1] * K.SS), glowRT = K.target(1000, 800);
let stamp = null;
export const ready = new Promise((ok, no) => { const im = new Image(); im.onerror = no; im.onload = () => {  // sam odcisk, bez pustych brzegów pliku
  const c = K.canvas(im.width, im.height, (x) => x.drawImage(im, 0, 0)), d = c.getContext('2d').getImageData(0, 0, im.width, im.height).data; let y0 = im.height, y1 = 0; for (let i = 3; i < d.length; i += 4) if (d[i] > 20) { const y = Math.floor(i / 4 / im.width); y0 = Math.min(y0, y); y1 = Math.max(y1, y); }
  stamp = K.canvas(im.width, y1 - y0 + 1, (x) => x.drawImage(im, 0, -y0)); ok(); }; im.src = '/game/ui/stamp/undevil_stamp.png'; });
export function frame(i) {
  const p = M.pose(i / M.FPS);
  fold(p); paper.position.set(p.x * p.scale, p.y, 0); paper.rotation.z = p.rot; paper.scale.setScalar(p.scale);
  P.paint(p.marks, p.stamped ? stamp : null, Math.exp(-Math.max(0, p.s) * 3)); frontTex.needsUpdate = true;
  key.position.x = -3.4 + 1.5 * Math.sin(p.t * 2.7); pop.intensity = 26 * p.flash;
  tool.visible = !!p.tool;
  if (p.tool) { const q = p.tool; tool.position.set(M.STAMP[0] + q.x, M.STAMP[1] - 0.16 + q.y, 0.30 + q.z); tool.rotation.set(q.tilt, 0, q.roll); tool.scale.set(0.98 * (1 + 0.03 * q.press), 0.98 * (1 - 0.09 * q.press), 0.98); }
  geo.computeBoundingBox(); const b = geo.boundingBox, s = p.scale;
  Object.assign(gu.glow, { value: p.glow }); gu.flash.value = p.flash; gu.slam.value = p.slam; gu.a.value = Math.max(0, p.a); gu.t.value = p.t;
  gu.bx.value.set((b.min.x + b.max.x) / 2 * s + p.x * s, (b.min.y + b.max.y) / 2 * s + p.y, (b.max.x - b.min.x) / 2 * s, (b.max.y - b.min.y) / 2 * s); K.setSpots(gu, p.motes);
  return { body: K.shot(scene, cam, bodyRT, 0), glow: K.shot(glowScene, K.flat, glowRT, 0) };
}
