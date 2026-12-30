// Jackpot: pancerny sejf Szefa – stal, mosiężne koło, rygle, złoty blask, fontanna monet i lakowa pieczęć firmy.
// Obrazy: `body` (sejf i monety) oraz `glow` (snopy, blask, kurz za nim).
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import * as K from '/kit.js';
import * as M from '/jackpot/motion.js';
import { lights, vec } from '/mat/mat_presets.js';
import { skull } from '/jackpot/skull.js';

export const FRAMES = Math.round(M.T.end * M.FPS), EVENTS = Object.fromEntries(Object.entries(M.T).map(([k, v]) => [k, Math.round(v * M.FPS)]));
const BODY = [1200, 1000], GLOW = [1200, 960];
const scene = new THREE.Scene(), cam = K.camera(...BODY);
scene.environment = K.environment(1.15);
const key = K.sun(0xffe4cc, 3.3, [-4, 6.5, 7], 2048, 3.2), rim = K.sun(0x8ea6d8, 1.6, [6, 2, -3]);
const gold = new THREE.PointLight(0xffb545, 0, 7, 1.3), spill = new THREE.PointLight(0xffc060, 0, 6, 1.5);
scene.add(key, rim);
const { P } = K, dim = P ? P.glow : { light: 1, rays: 1, ring: 1 }, hot = P ? 0.13 : 1;  // preset matowy; hot – ile oślepiającego błysku zostaje
if (P) { lights(P, key, rim, scene, THREE); scene.environmentIntensity = P.light.env; }

const g1 = K.grime(11, 150), g2 = K.grime(77, 70);
const CALM = P && { ...P, tone: { ...P.tone, brush: 0.10 } };  // duże płyty sejfu: spokojniejsza granica tonów niż na małej kapsule
const met = (hex, ...a) => (P ? K.flatMat(hex, null, CALM) : K.metal(...a));
const STEEL = met(P?.metal.steel, 0x74747c, 0.62, g1), DARK = met(P?.metal.steel2, 0x4a4a52, 0.70, g1), EDGE = met('#9094a4', 0xa2a2aa, 0.58, g1), BRASS = met(P?.metal.brass, 0xb98a3f, 0.54, g2), RED = met('#8f1a1a', 0x7c1717, 0.62, g2, { metalness: 0.35 });
let COIN = K.metal(0xe0a63a, 0.44, null, { envMapIntensity: 1.25, bumpScale: 2.2 });

// --- tekstury: tabliczka firmy, moneta (korona), pieczęć (sakiewka z koroną jak na stemplach gry) ---
const crown = (x, cx, cy, w) => { const s = w / 2; x.beginPath(); x.moveTo(cx - s, cy - s * 0.55); x.lineTo(cx - s * 0.45, cy - s * 0.05); x.lineTo(cx, cy - s * 0.85); x.lineTo(cx + s * 0.45, cy - s * 0.05); x.lineTo(cx + s, cy - s * 0.55); x.lineTo(cx + s * 0.72, cy + s * 0.55); x.lineTo(cx - s * 0.72, cy + s * 0.55); x.closePath(); x.fill(); };
const coinBump = K.texture(K.canvas(256, 256, (x) => {
  x.fillStyle = '#777'; x.fillRect(0, 0, 256, 256); x.strokeStyle = '#fff'; x.lineWidth = 16; x.beginPath(); x.arc(128, 128, 112, 0, 7); x.stroke();
  x.fillStyle = '#fff'; crown(x, 128, 122, 118); x.fillRect(86, 168, 84, 14);
  x.lineWidth = 4; x.strokeStyle = '#444'; x.beginPath(); x.arc(128, 128, 96, 0, 7); x.stroke();
}));
const coinTint = K.texture(K.canvas(256, 256, (x) => {
  x.fillStyle = '#c9a77a'; x.fillRect(0, 0, 256, 256); x.fillStyle = '#fff'; crown(x, 128, 122, 118); x.fillRect(86, 168, 84, 14); x.strokeStyle = '#fff'; x.lineWidth = 18; x.beginPath(); x.arc(128, 128, 112, 0, 7); x.stroke();
}), true);
COIN.map = coinTint; COIN.bumpMap = coinBump;
if (P) COIN = K.flatMat('#ffffff', K.texture(K.canvas(512, 512, (x) => {  // moneta gry: płaskie lico, rant i rogata czaszka
  x.fillStyle = '#c99c4c'; x.fillRect(0, 0, 512, 512); x.lineWidth = 16; x.strokeStyle = '#7f5f30'; x.beginPath(); x.arc(256, 256, 206, 0, 7); x.stroke();
  x.fillStyle = '#1c0d0c'; skull(x, 256, 252, 268); x.fill('evenodd');
}), true));
const plate = (fg, bg) => K.canvas(1024, 192, (x) => { x.fillStyle = bg; x.fillRect(0, 0, 1024, 192); x.fillStyle = fg; x.font = '118px Stencil'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('UNDEVIL INC.', 512, 102, 900); });
const PLATE = P ? K.flatMat('#ffffff', K.texture(plate('#d9b06a', '#7a1a1a'), true)) : new THREE.MeshStandardMaterial({ map: K.texture(plate('#e6b45c', '#6e1414'), true), bumpMap: K.texture(plate('#fff', '#555')), bumpScale: 1.6, roughness: 0.62, metalness: 0.45 });
const sealArt = (fg, bg, ink) => K.canvas(512, 512, (x) => {
  x.fillStyle = bg; x.fillRect(0, 0, 512, 512); x.fillStyle = x.strokeStyle = fg; x.lineWidth = 15; x.beginPath(); x.arc(256, 256, 186, 0, 7); x.stroke(); x.lineWidth = 6; x.beginPath(); x.arc(256, 256, 164, 0, 7); x.stroke();
  crown(x, 256, 160, 104); x.beginPath(); x.moveTo(224, 204); x.lineTo(288, 204); x.bezierCurveTo(390, 270, 372, 372, 310, 376); x.lineTo(202, 376); x.bezierCurveTo(140, 372, 122, 270, 224, 204); x.fill();
  x.fillStyle = ink; x.beginPath(); x.moveTo(256, 240); x.lineTo(286, 298); x.lineTo(256, 352); x.lineTo(226, 298); x.fill();
});

// --- sejf: korpus z otwartym przodem, zawias z lewej ---
const all = new THREE.Group(), safe = new THREE.Group(); scene.add(all); all.add(safe);
const W = 2.30, H = 2.36, DZ = 1.5, OW = 1.62, OH = 1.62, F = 0.75;  // F – płaszczyzna przodu, OW×OH – otwór
safe.position.set(0.28, M.FLOOR + 0.14 + H / 2, 0); safe.rotation.set(0.10, 0.20, 0, 'XYZ');
const rrect = (w, hh, r, S = THREE.Shape) => { const s = new S(), x = w / 2, y = hh / 2; s.moveTo(-x + r, -y); s.lineTo(x - r, -y); s.quadraticCurveTo(x, -y, x, -y + r); s.lineTo(x, y - r); s.quadraticCurveTo(x, y, x - r, y); s.lineTo(-x + r, y); s.quadraticCurveTo(-x, y, -x, y - r); s.lineTo(-x, -y + r); s.quadraticCurveTo(-x, -y, -x + r, -y); return s; };
const extr = (s, d, b) => new THREE.ExtrudeGeometry(s, { depth: d - 2 * b, bevelSize: b, bevelThickness: b, bevelSegments: 4, curveSegments: 12 });
const uvFix = (geo, k = 0.4) => { const p = geo.attributes.position, u = geo.attributes.uv; for (let i = 0; i < p.count; i++) u.setXY(i, p.getX(i) * k + 0.5, p.getY(i) * k + p.getZ(i) * k + 0.5); return geo; };
const OY = -0.10;  // otwór lekko niżej – nad nim tabliczka
{ const s = rrect(W - 0.08, H - 0.08, 0.10), hole = rrect(OW, OH, 0.07, THREE.Path); s.holes.push(new THREE.Path(hole.getPoints(8).map((v) => new THREE.Vector2(v.x, v.y + OY))));
  K.add(safe, uvFix(extr(s, 0.30, 0.04)), STEEL, [0, 0, F - 0.30 + 0.04]); }
{ const s = rrect(W - 0.08, H - 0.08, 0.10), hole = rrect(OW + 0.1, OH + 0.1, 0.05, THREE.Path); s.holes.push(new THREE.Path(hole.getPoints(6).map((v) => new THREE.Vector2(v.x, v.y + OY)))); K.add(safe, uvFix(extr(s, DZ - 0.30, 0.04)), DARK, [0, 0, F - DZ + 0.04]); }
const inU = { gold: { value: 0 }, t: { value: 0 } };
const inside = new THREE.ShaderMaterial({ uniforms: inU, side: THREE.BackSide, vertexShader: 'varying vec3 p; void main(){ p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: `${K.NOISE} uniform float gold, t; varying vec3 p; void main(){ float d = clamp((p.z + .6) / 1.2, 0., 1.), k = .35 + .65 * smoothstep(1., -.5, p.y); float n = .85 + .3 * fbm(p.xy * 3. + p.z + vec2(t * .4, -t));
    gl_FragColor = vec4(vec3(.012, .010, .014) + gold * n * mix(vec3(1.05, .56, .14), vec3(.42, .15, .03), d) * k, 1.); }` });
if (P) inside.fragmentShader = `${K.NOISE} uniform float gold, t; varying vec3 p; void main(){ float d = clamp((p.z + .6) / 1.2, 0., 1.), v = gold * (1.15 - .75 * d) * (.6 + .4 * smoothstep(1., -.5, p.y)) + (fbm(p.xy * 2.2 + p.z + vec2(t * .2, -t * .5)) - .5) * .25 * gold;
    vec3 c = mix(${vec('#1a171d')}, ${vec('#4d3620')}, smoothstep(.10, .16, v)); c = mix(c, ${vec('#7f5f30')}, smoothstep(.34, .40, v)); c = mix(c, ${vec('#b98f48')}, smoothstep(.62, .68, v)); gl_FragColor = vec4(c, 1.); }`;
const box = new THREE.Mesh(new THREE.BoxGeometry(OW + 0.06, OH + 0.06, 1.2), inside); box.position.set(0, OY, F - 0.72); safe.add(box);
for (const [x, y] of [[-1, -1], [1, -1]]) K.add(safe, new RoundedBoxGeometry(0.40, 0.16, 0.42, 3, 0.03), DARK, [x * 0.86, -H / 2 - 0.06, F - 0.24]);
K.add(safe, new RoundedBoxGeometry(1.36, 0.235, 0.06, 3, 0.02), BRASS, [0, H / 2 - 0.235, F + 0.015]);
K.add(safe, new THREE.PlaneGeometry(1.29, 0.17), PLATE, [0, H / 2 - 0.235, F + 0.047], false);
if (!P || P.detail.rivets) for (const x of [-1, 1]) for (const y of [-1, -0.36, 0.30, 0.94]) K.add(safe, new THREE.SphereGeometry(0.036, 16, 12), EDGE, [x * (W / 2 - 0.115), y, F + 0.01]).scale.z = 0.6;
// szczelina: światło wokół drzwi, zanim puszczą
const leak = K.sheet(1, 1, { k: { value: 0 }, t: inU.t }, `uniform float k, t; varying vec2 q; void main(){ vec2 b = abs(q) - vec2(${(OW / 2).toFixed(3)}, ${(OH / 2).toFixed(3)}); float d = abs(length(max(b, 0.)) + min(max(b.x, b.y), 0.)); float n = .55 + .9 * vn(vec2(atan(q.y, q.x) * 5., t * 14.));
  vec3 c = (vec3(3.2, 2.0, .75) * exp(-d * 75.) + vec3(1., .42, .08) * exp(-d * 11.) * ${(0.55 * hot).toFixed(3)}) * k * n * ${P ? '.55' : '1.'}; gl_FragColor = vec4(c, 0.); }`);
leak.material.vertexShader = 'varying vec2 p, q; void main(){ p = q = position.xy * 1.3; gl_Position = projectionMatrix * modelViewMatrix * vec4(q, 0., 1.); }'; leak.material.depthTest = true;
leak.position.set(0, OY, F + 0.10); leak.renderOrder = 5; safe.add(leak);

const door = new THREE.Group(); door.position.set(-OW / 2 - 0.02, OY, F + 0.02); safe.add(door);
const DX = OW / 2 + 0.02, DW = OW + 0.10, DH = OH + 0.10;
K.add(door, uvFix(extr(rrect(DW - 0.08, DH - 0.08, 0.07), 0.16, 0.04)), STEEL, [DX, 0, 0.02]);
K.add(door, uvFix(extr(rrect(OW - 0.10, OH - 0.10, 0.05), 0.20, 0.03)), DARK, [DX, 0, -0.19]);  // stopień wchodzący w otwór
{ const s = rrect(DW - 0.22, DH - 0.22, 0.05); s.holes.push(new THREE.Path(rrect(DW - 0.32, DH - 0.32, 0.04).getPoints(6))); K.add(door, new THREE.ExtrudeGeometry(s, { depth: 0.012, bevelSize: 0.008, bevelThickness: 0.008, bevelSegments: 2 }), BRASS, [DX, 0, 0.145]); }
// wewnętrzna strona drzwi: płyta z nitami i wieniec rygli
{ const s = rrect(OW - 0.34, OH - 0.34, 0.05); K.add(door, extr(s, 0.06, 0.02), EDGE, [DX, 0, -0.24]); K.add(door, new THREE.TorusGeometry(0.34, 0.045, 14, 48), BRASS, [DX, 0, -0.25]);
  for (let i = 0; i < 8; i++) { const a = i / 8 * 6.2832; const m = K.add(door, new THREE.CylinderGeometry(0.028, 0.028, 0.62, 12), BRASS, [DX + Math.cos(a) * 0.42, Math.sin(a) * 0.42, -0.25]); m.scale.y = 0.62; m.rotation.z = a + Math.PI / 2; } }
for (const y of [-0.58, 0.58]) { K.add(safe, new THREE.CylinderGeometry(0.075, 0.075, 0.36, 24), BRASS, [-OW / 2 - 0.09, OY + y, F + 0.09]); for (const e of [-0.2, 0.2]) K.add(safe, new THREE.SphereGeometry(0.06, 16, 12), BRASS, [-OW / 2 - 0.09, OY + y + e, F + 0.09]); }
// tarcza z podziałką i koło
K.add(door, new THREE.CylinderGeometry(0.60, 0.64, 0.07, 72), EDGE, [DX, 0, 0.18]).rotation.x = Math.PI / 2;
const dialMap = K.texture(K.canvas(1024, 1024, (x) => { x.fillStyle = '#17161c'; x.fillRect(0, 0, 1024, 1024); x.translate(512, 512); x.fillStyle = '#d9c9b4'; for (let i = 0; i < 60; i++) { const L = i % 5 ? 34 : 66; if (!P) x.fillRect(-4, -486, i % 5 ? 6 : 11, L); else if (i % 5 === 0) x.fillRect(-10, -480, 20, 70); x.rotate(Math.PI / 30); } }), true);
const dial = P ? K.flatMat('#ffffff', dialMap) : new THREE.MeshStandardMaterial({ roughness: 0.75, metalness: 0.3, map: dialMap });
K.add(door, new THREE.CircleGeometry(0.575, 72), dial, [DX, 0, 0.217], false);
const wheel = new THREE.Group(); wheel.position.set(DX, 0, 0.32); door.add(wheel);
K.add(wheel, new THREE.TorusGeometry(0.40, 0.050, 20, 72), BRASS);
for (let i = 0; i < 5; i++) { const a = i / 5 * 6.2832, c = Math.cos(a), s = Math.sin(a); const m = K.add(wheel, new THREE.CylinderGeometry(0.030, 0.040, 0.52, 16), BRASS, [c * 0.28, s * 0.28, 0]); m.rotation.z = a - Math.PI / 2; K.add(wheel, new THREE.SphereGeometry(0.066, 20, 16), i ? BRASS : RED, [c * 0.565, s * 0.565, 0]); }
K.add(wheel, K.lathe([[0.0, 0.13], [0.07, 0.125], [0.11, 0.08], [0.13, 0.0], [0.15, -0.12]], 40), BRASS).rotation.x = Math.PI / 2;
// rygle z prawej: trzpień chowa się w tuleję na drzwiach
const bolts = [0.52, 0, -0.52].map((y) => {
  K.add(door, new RoundedBoxGeometry(0.17, 0.20, 0.13, 3, 0.03), BRASS, [DX + DW / 2 - 0.12, y, 0.20]);
  K.add(safe, new RoundedBoxGeometry(0.13, 0.22, 0.17, 3, 0.03), DARK, [W / 2 - 0.115, OY + y, F + 0.10]).position.x += 0.01;
  const m = K.add(door, new THREE.CylinderGeometry(0.052, 0.052, 0.36, 20), EDGE, [0, y, 0.20]); m.rotation.z = Math.PI / 2; return m;
});

// --- monety: stos w sejfie, sztabki, fontanna ---
const coinGeo = K.lathe([[0.0, 0.017], [0.132, 0.017], [0.140, 0.027], [0.158, 0.027], [0.165, 0.018], [0.165, -0.018], [0.158, -0.027], [0.140, -0.027], [0.132, -0.017], [0, -0.017]], 40, false);
{ const p = coinGeo.attributes.position, u = coinGeo.attributes.uv; for (let i = 0; i < p.count; i++) u.setXY(i, p.getX(i) / 0.34 + 0.5, p.getZ(i) / 0.34 + 0.5); }
const swarm = (n, to) => { const m = new THREE.InstancedMesh(coinGeo, COIN, n), o = new THREE.InstancedMesh(coinGeo, K.INK, n); m.instanceMatrix = o.instanceMatrix; m.castShadow = m.receiveShadow = true; m.frustumCulled = o.frustumCulled = false; to.add(m, o); return m; };
const Q = new THREE.Object3D(), put = (m, i, c) => { if (!c) Q.scale.setScalar(0.0001); else { Q.position.set(c[0], c[1], c[2]); Q.rotation.set(c[3], c[4], c[5]); Q.scale.setScalar(Math.max(0.0001, c[6])); } Q.updateMatrix(); m.setMatrixAt(i, Q.matrix); };
const heap = swarm(170, safe);
for (let i = 0; i < 170; i++) { const u = K.h(i, 1), x = (u - 0.5) * (OW - 0.22), z = F - 0.95 + 0.72 * K.h(i, 2), top = 0.62 * (1 - 0.55 * Math.abs(x)) * (1 - 0.65 * (z - F + 0.95)) + 0.05; put(heap, i, [x, OY - OH / 2 + 0.05 + top * Math.sqrt(K.h(i, 3)), z, (K.h(i, 4) - 0.5) * 1.1, 0, (K.h(i, 5) - 0.5) * 1.1, 1]); }
const flying = swarm(M.N, scene);

// --- pieczęć: nieregularny wosk z wciśniętym znakiem i dwie wstęgi ---
const seal = new THREE.Group(); scene.add(seal);
const WAX = P ? K.flatMat('#a31b1b') : new THREE.MeshPhysicalMaterial({ color: 0x86100f, roughness: 0.46, metalness: 0, clearcoat: 0.35, clearcoatRoughness: 0.4, envMapIntensity: 0.9 });
const blob = new THREE.Shape(); for (let i = 0; i <= 90; i++) { const a = i / 90 * 6.2832, r = 0.43 + 0.030 * Math.sin(a * 3 + 1) + 0.022 * Math.sin(a * 7 + 2) + 0.012 * Math.sin(a * 11); blob[i ? 'lineTo' : 'moveTo'](Math.cos(a) * r, Math.sin(a) * r); }
const wax = K.add(seal, new THREE.ExtrudeGeometry(blob, { depth: 0.05, bevelSize: 0.05, bevelThickness: 0.055, bevelSegments: 8 }), WAX, [0, 0, 0]);
const FACE = P ? K.flatMat('#ffffff', K.texture(sealArt('#d4564a', '#971a1a', '#971a1a'), true)) : WAX.clone(); if (!P) { FACE.map = K.texture(sealArt('#ff8a78', '#c04040', '#c04040'), true); FACE.color.set(0xb01717); FACE.bumpMap = K.texture(sealArt('#fff', '#555', '#555')); FACE.bumpScale = 5; }
const dish = K.add(seal, new THREE.CircleGeometry(0.375, 72), FACE, [0, 0, 0.108], false);
dish.geometry.attributes.uv.array.forEach((v, i, a) => { a[i] = (v - 0.5) * 0.86 + 0.5; });
K.add(seal, new THREE.TorusGeometry(0.375, 0.026, 14, 80), WAX, [0, 0, 0.105], false);
for (const s of [-1, 1]) { const r = new THREE.Shape(); r.moveTo(-0.11, 0); r.lineTo(0.11, 0); r.lineTo(0.13, -0.72); r.lineTo(0, -0.60); r.lineTo(-0.13, -0.72); const m = K.add(seal, new THREE.ExtrudeGeometry(r, { depth: 0.012, bevelEnabled: false }), RED, [s * 0.10, -0.22, -0.02 - 0.01 * s]); m.rotation.z = s * 0.30; m.userData.tail = s; }

// --- blask przed otworem (dodawany na bryłę) i łuna za sejfem ---
const mist = K.sheet(...BODY, { gold: inU.gold, flash: { value: 0 }, t: inU.t, c: { value: new THREE.Vector2() } }, `uniform float gold, flash, t; uniform vec2 c;
  void main(){ vec2 v = (p - c) * vec2(1., 1.05); float r2 = dot(v, v); vec3 k = vec3(1., .56, .15) * (exp(-r2 * 1.7) * gold * ${(0.26 * hot).toFixed(3)} + exp(-r2 * .8) * flash * ${(0.55 * hot).toFixed(3)}) + vec3(1., .90, .62) * exp(-r2 * 2.6) * flash * ${(1.05 * hot).toFixed(3)};
    gl_FragColor = vec4(k, 0.); }`);
mist.renderOrder = 20; scene.add(mist);
const glowScene = new THREE.Scene(), sparks = K.spots(90);
const gu = { gold: inU.gold, flash: mist.material.uniforms.flash, slam: { value: 0 }, leak: leak.material.uniforms.k, t: inU.t, a: { value: 0 }, c: mist.material.uniforms.c, ...K.spots(40), ns: sparks.np, sp: sparks.pt };
glowScene.add(K.sheet(...GLOW, gu, `uniform float gold, flash, slam, leak, t, a; uniform vec2 c; uniform int np, ns; uniform vec4 pt[40], sp[90];
  void main(){ vec2 q = p - c; float r = length(q * vec2(.95, 1.)), th = atan(q.y, q.x); float fade = smoothstep(1., .18, length(p / vec2(${(GLOW[0] / 420).toFixed(3)}, ${(GLOW[1] / 420).toFixed(3)})));
    vec3 A = ${P ? 'vec3(.30, .17, .05), B = vec3(.66, .43, .15)' : 'vec3(.42, .19, .035), B = vec3(1., .60, .17)'}, W = vec3(1., .93, .72);
    vec3 L = A * exp(-r * .8) * gold * 1.5 + B * exp(-r * r * .85) * gold * .42 + mix(B, W, .4) * exp(-r * .9) * flash * ${(P ? 0.5 : 1.5).toFixed(2)} + A * exp(-r * 1.6) * leak * .7;
    L *= ${dim.light.toFixed(3)};
    float ry = 0.; for (int i = 0; i < 3; i++) { float f = float(i); vec2 u = vec2(cos(th + f + t * .10 * (f - .8)), sin(th + f + t * .10 * (f - .8))) * (1.9 + 1.6 * f); ry += pow(.55 * vn(u * 2. + f * 9.) + .45 * vn(u * 3.4 - vec2(t * .5, f * 5.)), 3.) * 1.7 * (1. - .22 * f); }
    L += mix(A, B, .6) * ry * exp(-r * .52) * (gold * 1.9 + flash * 2.8) * ${dim.rays.toFixed(3)};
    if (a > 0.) { float rr = .5 + 3.3 * (1. - exp(-a * 4.)), w = .05 + .45 * a; L += mix(B, W, .5) * exp(-pow((r - rr) / w, 2.)) * exp(-a * 5.5) * ${(1.1 * dim.ring).toFixed(3)}; }
    L += vec3(.60, .035, .03) * exp(-r * 1.1) * slam * 1.0;
    float d = 0.; vec2 wv = vec2(fbm(p * 2.4 + t), fbm(p * 2.4 - t + 7.)) - .5; for (int i = 0; i < 40; i++) { if (i >= np) break; vec2 v = (p + wv * .55 - pt[i].xy) / pt[i].z; float e = dot(v, v); if (e < 5.) d += pt[i].w * exp(-e * 1.9); }
    d = d > .01 ? smoothstep(.05, 3.0, d * (.15 + 1.75 * fbm(p * 3.6 + wv * 3.))) : 0.; float S = d * .75; vec3 C = mix(vec3(.030, .028, .040), vec3(.20, .17, .17), d) * S;
    C += L * fade * (1. - S * .5);
    for (int i = 0; i < 90; i++) { if (i >= ns) break; vec2 v = p - sp[i].xy; float e = dot(v, v) / (sp[i].z * sp[i].z); if (e < 60.) C += (vec3(1., .88, .55) * exp(-e * 1.2) + vec3(1., .5, .1) * exp(-e * .16) * .35) * sp[i].w; } C += (h21(gl_FragCoord.xy + t) - .5) * .0016 * step(.0005, C.r); gl_FragColor = vec4(max(C, 0.), S * fade); }`));

const bodyRT = K.target(BODY[0] * K.SS, BODY[1] * K.SS), glowRT = K.target(1000, 800);
gold.position.set(0.1, OY - 0.1, F + 0.05); safe.add(gold); spill.position.set(0.3, -0.6, 2.4); scene.add(spill);
export const ready = Promise.resolve();
export function frame(i) {
  const p = M.pose(i / M.FPS), b = M.FLOOR;
  all.position.set(p.x, p.y + b, 0); all.scale.set(1 + p.sq * 0.6, 1 - p.sq, 1); all.rotation.z = p.rot; safe.position.y = 0.14 + H / 2;
  door.rotation.y = -p.door; wheel.rotation.z = p.wheel;
  bolts.forEach((m, k) => { m.position.x = DX + DW / 2 + 0.06 - 0.20 * p.bolts[k]; });
  inU.gold.value = p.gold; inU.t.value = p.t; leak.material.uniforms.k.value = p.leak; leak.visible = p.leak > 0.01 && p.a < 0.12;
  gold.intensity = 15 * p.gold + 34 * hot * p.flash; spill.intensity = 3.2 * p.gold + 10 * hot * p.flash;
  M.coins[i].forEach((c, k) => put(flying, k, c)); flying.instanceMatrix.needsUpdate = true;
  mist.material.uniforms.flash.value = p.flash; mist.material.uniforms.c.value.set(0.34, b + 1.2); K.setSpots(sparks, p.motes);
  seal.visible = !!p.seal;
  if (p.seal) { const s = p.seal; seal.position.set(1.04 * (1 - 0.105 * s.z), b + 0.64 + s.y + (p.s > 0 ? p.y : 0), 1.45 + s.z); seal.rotation.set(0.06, 0.16, s.rot + p.rot); seal.scale.set(s.k * (0.86 + 0.14 * s.spread), s.k * (0.86 + 0.14 * s.spread), 1.5 - 0.5 * s.spread);
    seal.children.forEach((m) => { if (m.userData.tail) m.rotation.x = -0.5 * (1 - s.spread) + 0.05 * Math.sin(p.t * 7 + m.userData.tail) * Math.exp(-Math.max(0, p.s) * 1.2); }); }
  gu.slam.value = p.slam; gu.a.value = Math.max(0, p.a); K.setSpots(gu, p.dust);
  return { body: K.shot(scene, cam, bodyRT, 1), glow: K.shot(glowScene, K.flat, glowRT, 0) };
}
