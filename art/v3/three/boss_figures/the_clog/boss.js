// Zator – topniejąca masa z krzyczącymi kapturami i kołem-oknem w brzuchu. Bryła = pole odległości (SDF) śledzone
// promieniem w fragment shaderze. Proporcje „zabawkowe”: duże kaptury i dłonie, grube palce, koło z nitami.
// Układ: 1 jednostka = 100 px ilustracji autora, x = (px − 900) / 100, y = (880 − py) / 100, z do widza.
import * as THREE from 'three';
import { FRAG } from './shader.js';

export const PPU = 36, W = 552, H = 400, FX = 242, FY = 384; // px na jednostkę, kadr, stopy
export const STATES = { idle: 8, walk: 16, attack: 10, hit: 4, die: 12 };
const YAW = 0.2, PITCH = 0.1, STRIDE = 2.7, STANCE = 0.62;
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const TAU = Math.PI * 2, sin = Math.sin, cos = Math.cos;
const sm = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
const mix = (a, b, k) => a + (b - a) * k;

// ---------- profil masy (y → środek, promień) – z obrysu ilustracji ----------
const PROF = [[0, -0.1, 4.55], [0.8, -0.2, 4.05], [1.8, -0.25, 3.6], [2.8, -0.15, 3.3], [3.8, -0.1, 3.2], [4.8, -0.25, 2.95],
  [5.6, -0.4, 2.35], [6.3, -0.5, 1.6], [7.0, -0.55, 0.95], [7.6, -0.55, 0.7]];
const DEPTH = 0.62;
function skin(x, y) {
  let i = 0; while (i < PROF.length - 2 && PROF[i + 1][0] < y) i++;
  const k = (y - PROF[i][0]) / (PROF[i + 1][0] - PROF[i][0]), c = mix(PROF[i][1], PROF[i + 1][1], k), r = mix(PROF[i][2], PROF[i + 1][2], k);
  return DEPTH * Math.sqrt(Math.max(0, r * r - (x - c) ** 2));
}
// kaptury: x, y, promień; pierwszy = głowa
const HEADS = [[-0.42, 7.0, 1.12], [-2.65, 5.85, 0.72], [-2.15, 3.75, 0.62], [-1.3, 1.75, 0.68], [2.15, 6.0, 0.6], [3.0, 3.3, 0.62], [1.75, 1.15, 0.7]];

// Odwrotna kinematyka: łokieć między barkiem a nadgarstkiem, zgięty w stronę `up`.
function elbow(s, w, a, b, up) {
  const d = w.clone().sub(s); let l = d.length();
  const g = Math.max(1, l / ((a + b) * 0.95)); a *= g; b *= g; // smoła się rozciąga
  const n = d.clone().normalize(), x = (a * a - b * b + l * l) / (2 * l), h = Math.sqrt(Math.max(0, a * a - x * x));
  const u = up.clone().addScaledVector(n, -up.dot(n)).normalize();
  return s.clone().addScaledVector(n, x).addScaledVector(u, h);
}

function pose(state, i) {
  const n = STATES[state], u = i / n, ph = u * TAU;
  const P = { lean: 0, dx: 0, sy: 1, wide: 0, wheel: 0, glow: 0.8 + 0.12 * sin(ph), open: 0.72, crawl: 0, crawlAmp: 0.12, melt: 0, lag: 0, hurt: 0, arcs: 1,
    L: V(-4.3, 6.08, 0.9), Lup: V(-1, -0.35, 0), Lcurl: 0, R: V(4.85, 2.55, 1.3), Rcurl: 0.15, Rdir: V(0.4, -1, 0.1), Ldir: V(0.28, 1, 0.1), sway: ph, swayAmp: 0.05 };
  if (state === 'idle') {
    P.sy = 1 + 0.018 * sin(ph); P.wide = -0.05 * sin(ph); P.lean = 0.05 * sin(ph - 0.6);
    P.L.y += 0.18 * sin(ph - 0.5); P.L.x += 0.08 * cos(ph); P.Lcurl = 0.05 + 0.1 * sin(ph - 1);
    P.R.y += 0.14 * sin(ph - 0.9); P.Rcurl += 0.1 * sin(ph - 1.4); P.arcs = i === 2 || i === 3 || i === 6 ? 1 : 0; P.wheel = u * Math.PI / 3; P.open = 0.74 + 0.1 * sin(ph);
  } else if (state === 'walk') {
    // prawa ręka zahacza się o posadzkę i ciągnie masę: podpora jedzie w kadrze równo z marszem (STRIDE na pętlę)
    const st = u / STANCE, sw = (u - STANCE) / (1 - STANCE), x0 = 5.1, x1 = x0 - STRIDE * STANCE;
    if (u < STANCE) P.R = V(mix(x0, x1, st), 0.95, 1.9);
    else P.R = V(mix(x1, x0, sm(0, 1, sw)), 0.95 + 1.6 * sin(Math.PI * Math.min(1, sw)) ** 0.8, 1.7);
    P.Rcurl = u < STANCE ? mix(0.12, 0.3, st) : mix(0.4, 0.05, sm(0.3, 1, sw));
    P.Rdir = u < STANCE ? V(mix(0.95, 0.6, st), -0.42, 0.35) : V(mix(0.6, 0.95, sm(0.4, 1, sw)), mix(-0.42, -1, sin(Math.PI * Math.min(1, sw))), 0.35);
    const pull = cos(ph - 1.9); // najdalej w przód pod koniec ciągnięcia
    P.dx = 0.34 * pull; P.lean = 0.42 * cos(ph - 1.25) + 0.16; P.sy = 1 + 0.045 * sin(ph - 0.35); P.wide = -0.16 * sin(ph - 0.35);
    P.L.x += 0.25 + 0.5 * cos(ph - 2.6); P.L.y += 0.42 * sin(ph - 0.9); P.Lcurl = 0.06 + 0.14 * sin(ph - 1.6);
    P.crawl = u; P.crawlAmp = 0.26; P.wheel = u * TAU / 3; P.glow = 0.78 + 0.2 * Math.max(0, sin(ph - 0.4)); P.open = 0.72 + 0.2 * sin(ph - 0.4);
    P.arcs = [2, 3, 4, 9, 10, 14].includes(i) ? 1 : 0; P.lag = cos(ph - 0.3); P.swayAmp = 0.09;
  } else if (state === 'attack') {
    // zamach 0–5, uderzenie 7
    const w = [0, 0.35, 0.72, 0.93, 1, 1.03, 0.45, 0, 0, 0][i], hit = [0, 0, 0, 0, 0, 0, 0.6, 1, 0.8, 0.35][i];
    P.lean = -0.95 * w + 1.35 * hit; P.dx = -0.35 * w + 0.55 * hit; P.sy = 1 + 0.1 * w - 0.13 * hit; P.wide = -0.25 * w + 0.4 * hit;
    P.R = V(4.85, 2.55, 1.3).lerp(V(3.7, 6.95, 1.4), w).lerp(V(5.1, 0.95, 2.0), hit);
    P.Rdir = V(0.4, -1, 0.1).lerp(V(0.7, 0.9, 0.1), w).lerp(V(0.95, -0.4, 0.3), hit); P.Rcurl = 0.15 - 0.2 * w + 0.05 * hit;
    P.L.add(V(0.35 * w - 0.75 * hit, 0.55 * w - 0.9 * hit, 0)); P.Lcurl = -0.1 * w + 0.1 * hit; P.Ldir = V(0.28, 1, 0.1).lerp(V(-0.55, 0.9, 0.2), hit);
    P.wheel = [0, 0.06, 0.18, 0.36, 0.6, 0.9, 1.3, 1.75, 1.98, TAU / 3][i]; P.glow = 0.8 + 0.9 * w + 1.5 * (i === 7) + 0.9 * (i === 6) + 0.5 * (i === 8);
    P.open = 0.7 + 0.45 * Math.max(w, hit); P.arcs = 1 + 2 * w + 3 * hit; P.lag = -w + 1.6 * hit;
  } else if (state === 'hit') {
    const k = [1, 0.8, 0.42, 0.12][i];
    P.lean = -0.8 * k; P.dx = -0.4 * k; P.sy = 1 - 0.07 * k; P.wide = 0.2 * k; P.open = 0.7 + 0.5 * k; P.hurt = k;
    P.glow = [0.25, 1.3, 0.5, 0.8][i]; P.L.add(V(-0.35 * k, 0.4 * k, 0)); P.Lcurl = -0.3 * k; P.R.add(V(0.35 * k, 0.75 * k, 0)); P.Rcurl = -0.2 * k;
    P.Rdir = V(0.4 + 0.5 * k, -1, 0.1); P.lag = -1.6 * k;
  } else if (state === 'die') {
    const m = [0.0, 0.03, 0.1, 0.22, 0.38, 0.56, 0.74, 0.88, 0.95, 1, 1, 1][i], b = [0.6, 1, 0.8, 0.5, 0.3, 0.2, 0.1, 0, 0, 0, 0, 0][i];
    P.melt = m; P.sy = mix(1, 0.13, m) + 0.05 * b; P.wide = 0.95 * m; P.lean = -0.6 * b + 0.3 * m; P.open = 0.7 + 0.55 * b;
    P.glow = [1.6, 2.4, 1.5, 0.7, 1.4, 0.5, 0.8, 0.3, 0.45, 0.14, 0.06, 0][i]; P.wheel = -[0, 0.1, 0.22, 0.4, 0.62, 0.86, 1.05, 1.16, 1.2, 1.2, 1.2, 1.2][i];
    P.arcs = [4, 5, 4, 2, 2, 1, 1, 0, 0, 0, 0, 0][i]; P.hurt = b;
    P.L = V(-4.3, 6.08, 0.9).add(V(-0.3 * b, 0.5 * b, 0)).lerp(V(-3.5, 0.6, 1.4), sm(0.05, 0.75, m)); P.Lcurl = mix(-0.2, 0.25, m);
    P.Ldir = V(0.28, 1, 0.1).lerp(V(-1, -0.15, 0.2), sm(0.1, 0.7, m)); P.Lup = V(-1, -0.35, 0).lerp(V(0, 1, 0), sm(0.1, 0.5, m));
    P.R = V(4.85, 2.55, 1.3).add(V(0.4 * b, 0.9 * b, 0)).lerp(V(4.8, 0.6, 1.6), sm(0.05, 0.6, m)); P.Rcurl = mix(-0.1, 0.2, m); P.Rdir = V(0.5, -1, 0.1).lerp(V(1, -0.2, 0.2), sm(0.1, 0.6, m));
    P.lag = -b;
  }
  return P;
}

// Punkt masy (spoczynek) → świat: ta sama deformacja, którą shader odwraca.
function warp(P, x, y, z) {
  const Y = y * P.sy, k = Y / 8;
  return V(x * (1 + P.wide * 0.16 * (1 - k * 0.6)) + P.dx * (0.35 + 0.65 * Math.min(1, k * 2)) + P.lean * k * k * 1.3, Y, z * (1 + P.wide * 0.1));
}

function build(P) {
  const U = { heads: [], open: [], hz: [], caps: [], caps2: [], mats: [] };
  HEADS.forEach(([x, y, r], i) => {
    const a = P.swayAmp * (1 + (i % 3) * 0.4), f = P.sway - i * 1.7, z = i ? skin(x, y) + r * 0.02 : 0.12;
    U.heads.push(new THREE.Vector4(x + a * sin(f) + P.lag * 0.05 * (i ? 1 : 1.6), y + a * 0.6 * cos(f), z, r));
    U.open.push(Math.max(0.25, P.open + 0.16 * sin(P.sway + i * 2.1)));
  });
  // odcinki: a, ra → b, rb, materiał (0 ciało, 1 pazur, 2 rura)
  const cap = (a, ra, b, rb, m = 0) => { U.caps.push(new THREE.Vector4(a.x, a.y, a.z, ra)); U.caps2.push(new THREE.Vector4(b.x, b.y, b.z, rb)); U.mats.push(m); };
  const thin = 1 - 0.55 * P.melt;
  const hand = (w, dir, curl, side, spread, size) => {
    const d = dir.clone().normalize(), across = V(-d.y, d.x, 0).normalize().multiplyScalar(side), front = V(0, 0, 1);
    const palm = w.clone().addScaledVector(d, 0.35 * size);
    cap(w, 0.30 * size, palm, 0.40 * size);
    [[-1.0, 1.0, 0.05], [-0.38, 1.42, 0.2], [0.22, 1.5, 0.1], [0.8, 1.25, -0.1]].forEach(([s, len, z]) => {
      const root = palm.clone().addScaledVector(across, s * 0.32 * size).addScaledVector(front, z);
      const o = d.clone().addScaledVector(across, s * spread).normalize();
      const k1 = root.clone().addScaledVector(o, 0.55 * len * size);
      const bend = o.clone().multiplyScalar(cos(curl * 1.9 + 0.35)).addScaledVector(across, -sin(curl * 1.9 + 0.35) * (s < -0.8 ? -1 : 1));
      const k2 = k1.clone().addScaledVector(bend, 0.45 * len * size);
      const tip = k2.clone().addScaledVector(bend.clone().addScaledVector(across, -0.3).normalize(), 0.42 * len * size);
      cap(root, 0.19 * size, k1, 0.17 * size); cap(k1, 0.19 * size, k2, 0.15 * size); cap(k2, 0.16 * size, tip, 0.035, 1);
    });
  };
  const sag = (e) => { e.y = mix(e.y, Math.min(e.y, 0.35), sm(0.3, 0.95, P.melt)); return e; }; // topniejący łokieć opada
  // lewa – uniesiona, z postrzępionym rękawem
  const LS = warp(P, -2.25, 5.0, 0.35), LW = P.L.clone().add(V(P.dx + P.lean * 0.55 * (1 - P.melt), 0, 0)), LE = sag(elbow(LS, LW, 2.35, 2.5, P.Lup));
  cap(LS, 0.9 * thin, LE, 0.5 * thin); cap(LE, 0.48 * thin, LW, 0.2); hand(LW, P.Ldir, P.Lcurl, 1, 0.66, 1.3);
  // prawa – ta, która ciągnie
  const RS = warp(P, 2.1, 4.75, 0.7), RW = P.R.clone(), RE = sag(elbow(RS, RW, 2.25, 2.35, V(0.75, 1, 0.1)));
  cap(RS, 0.85 * thin, RE, 0.48 * thin); cap(RE, 0.46 * thin, RW, 0.22); hand(RW, P.Rdir, P.Rcurl, -1, 0.6, 1.36);
  // strzępy pod rękawami
  const hang = (a, b, k, len, r, i) => {
    const s = a.clone().lerp(b, k), L = Math.min(len * (1 - 0.8 * P.melt), Math.max(0.1, s.y - 0.1));
    cap(s, r, s.clone().add(V(-0.3 * P.lag + 0.12 * sin(P.sway - 1 - i), -L, 0.05)), r * 0.42);
  };
  hang(LS, LE, 0.45, 2.7, 0.42, 0); hang(LS, LE, 0.95, 2.5, 0.36, 1); hang(LE, LW, 0.32, 2.4, 0.25, 2); hang(LE, LW, 0.62, 1.7, 0.17, 3);
  hang(RS, RE, 0.55, 1.9, 0.36, 4); hang(RE, RW, 0.05, 1.7, 0.3, 5); hang(RE, RW, 0.45, 1.3, 0.2, 6);
  // urwane rury na grzbiecie (z nich biją pioruny)
  const pipe = (pts, r) => { const q = pts.map((p) => warp(P, ...p)); for (let i = 0; i + 1 < q.length; i++) cap(q[i], r, q[i + 1], r, 2); return q.at(-1); };
  const collar = (p, r) => cap(p.clone().add(V(-0.02, 0.08, 0)), r, p.clone().add(V(0.02, -0.08, 0)), r, 2);
  const p1 = pipe([[1.3, 5.2, -0.9], [1.5, 6.4, -1.0], [1.85, 7.0, -1.0], [2.45, 7.25, -1.0], [3.0, 7.0, -0.95], [3.2, 6.55, -0.9]], 0.21); collar(p1, 0.3);
  const p2 = pipe([[-1.6, 5.8, -0.9], [-1.85, 6.9, -1.0], [-2.1, 7.5, -1.0]], 0.17); collar(p2, 0.25);
  const hub = warp(P, 0.62, 4.0, skin(0.62, 4.0));
  U.pts = { hub, pipeR: p1, pipeL: p2, headL: warp(P, -2.6, 6.6, 1), headR: warp(P, 2.0, 5.9, 1), head: warp(P, -0.5, 8.0, 0.3), handL: LW, handR: RW, chest: warp(P, 0.3, 5.6, 2), low: warp(P, 1.7, 1.9, 2.2) };
  return U;
}

let ren, mat, scene, cam, ss = 2;
const N = 48;
export async function init() {
  ss = parseFloat(new URLSearchParams(location.search).get('ss') || '2');
  ren = new THREE.WebGLRenderer(); ren.setPixelRatio(1); ren.autoClear = false;
  mat = new THREE.RawShaderMaterial({ glslVersion: THREE.GLSL3, depthTest: false, blending: THREE.NoBlending,
    defines: { N, NP: PROF.length }, vertexShader: 'in vec3 position; void main(){gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: FRAG,
    uniforms: Object.fromEntries(['heads', 'open', 'capA', 'capB', 'capM', 'prof', 'view', 'ppu', 'feet', 'def', 'wheel', 'glow', 'crawl', 'melt', 'hub'].map((k) => [k, { value: null }])) });
  const u = mat.uniforms;
  u.prof.value = PROF.map((p) => V(...p)); u.view.value = new THREE.Vector2(YAW, PITCH);
  u.ppu.value = PPU * ss; u.feet.value = new THREE.Vector2(FX * ss, (H - FY) * ss); u.hub.value = V(0.62, 4.0, skin(0.62, 4.0));
  scene = new THREE.Scene(); cam = new THREE.Camera(); scene.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat)); scene.children[0].frustumCulled = false;
}

const X0 = 0.45; // oś kadru w układzie bryły
function toPx(p) { // rzut równoległy jak w shaderze → px taśmy
  const q = p.clone().sub(V(X0, 0, 0)).applyAxisAngle(V(0, 1, 0), YAW).applyAxisAngle(V(1, 0, 0), PITCH);
  return [FX + q.x * PPU, FY - q.y * PPU];
}
// meta w formacie kitu; punkty dla wyładowań i krwi dokłada farba.py
export function meta() {
  return { px: PPU * 2, tapes: Object.entries(STATES).map(([name, frames]) => ({ name, frames, view: [-FX / PPU, (FY - H) / PPU, (W - FX) / PPU, FY / PPU],
    info: Array.from({ length: frames }, (_, i) => { const P = pose(name, i), B = build(P);
      return { glow: [1, 1], arcs: P.arcs, hurt: P.hurt, melt: P.melt, pts: Object.fromEntries(Object.entries(B.pts).map(([k, v]) => [k, toPx(v)])) }; }) })) };
}

export async function frame(state, i) {
  const P = pose(state, i), B = build(P), u = mat.uniforms;
  while (B.caps.length < N) { B.caps.push(new THREE.Vector4(0, -50, 0, 0.01)); B.caps2.push(new THREE.Vector4(0, -51, 0, 0.01)); B.mats.push(0); }
  if (B.caps.length > N) throw new Error('caps ' + B.caps.length);
  u.heads.value = B.heads; u.open.value = B.open; u.capA.value = B.caps; u.capB.value = B.caps2; u.capM.value = B.mats;
  u.def.value = new THREE.Vector4(P.lean, P.dx, P.sy, P.wide); u.wheel.value = P.wheel; u.glow.value = P.glow;
  u.crawl.value = new THREE.Vector2(P.crawl, P.crawlAmp); u.melt.value = P.melt;
  const w = Math.round(W * ss), h = Math.round(H * ss), T = 184, r = new THREE.WebGLRenderTarget(w, h, { count: 3, type: THREE.FloatType, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: false });
  ren.setRenderTarget(r); r.scissorTest = true;
  for (let y = 0; y < h; y += T) for (let x = 0; x < w; x += T) { r.scissor.set(x, y, T, T); ren.setRenderTarget(r); ren.render(scene, cam); ren.getContext().finish(); }
  for (let k = 0; k < 3; k++) { const b = new Float32Array(w * h * 4); ren.readRenderTargetPixels(r, 0, 0, w, h, b, undefined, k); await fetch(`/save/${state}_${i}_${k}?ss=${ss}`, { method: 'POST', body: b.buffer }); }
  r.dispose();
}
