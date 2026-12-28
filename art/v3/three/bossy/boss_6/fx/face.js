// Twarz oderwana od bossa 6: jeden kaptur z krzyczącą gardzielą, wlecze się na dwóch rękach, za nią ciągnie się szlam.
// SDF jak w ../shader.js (te same tony i nacieki). 1 jednostka = PPU px kadru, stopy w (FX, FY), zwrot w prawo.
import * as THREE from 'three';
import { FRAG } from './shader.js';

const PPU = 62, W = 296, H = 196, FX = 128, FY = 186;
export const STATES = { walk: 12, attack: 5, hit: 1, die: 6, fly: 1, icon: 1 };
const V = (x, y, z) => new THREE.Vector3(x, y, z);
const TAU = Math.PI * 2, sin = Math.sin, cos = Math.cos;
const mix = (a, b, k) => a + (b - a) * k, sm = (x) => { const t = Math.min(1, Math.max(0, x)); return t * t * (3 - 2 * t); };
const STANCE = 0.6, REACH = [2.05, 1.15]; // podpora: dłoń cofa się równo z marszem

function hand(u) { // jedna ręka w cyklu 0–1
  if (u < STANCE) return V(mix(REACH[0], REACH[1], u / STANCE), 0.12, 0);
  const k = (u - STANCE) / (1 - STANCE);
  return V(mix(REACH[1], REACH[0], sm(k)), 0.12 + 0.75 * sin(Math.PI * k), 0);
}

function pose(state, i) {
  const u = i / STATES[state], ph = u * TAU;
  const P = { lean: 0.25, sy: 1, wide: 0, open: 0.9, glow: 0.8, melt: 0, hurt: 0, arms: 1, yaw: -0.62, crawl: 0, tail: 1, N: hand(0.1), F: hand(0.6) };
  if (state === 'walk') {
    P.N = hand(u); P.F = hand((u + 0.5) % 1);
    P.lean = 0.28 + 0.13 * sin(2 * ph - 0.6); P.sy = 1 + 0.06 * sin(2 * ph + 0.8); P.wide = -0.12 * sin(2 * ph + 0.8);
    P.open = 0.85 + 0.2 * sin(ph); P.glow = 0.75 + 0.2 * sin(ph); P.crawl = u;
  } else if (state === 'attack') {
    const w = [0.6, 1, 0.1, 0, 0.1][i], h = [0, 0, 0.9, 1, 0.4][i];
    P.lean = 0.25 - 0.55 * w + 0.7 * h; P.sy = 1 + 0.16 * w - 0.16 * h; P.wide = -0.15 * w + 0.25 * h; P.open = 0.8 + 0.6 * w; P.glow = 0.8 + 0.8 * w;
    P.N = V(1.4, 0.4, 0).lerp(V(0.9, 2.7, 0), w).lerp(V(2.15, 0.5, 0), h); P.F = V(1.2, 0.3, 0).lerp(V(1.2, 2.4, 0), w).lerp(V(2.0, 0.8, 0), h);
  } else if (state === 'hit') {
    P.lean = -0.45; P.sy = 0.92; P.wide = 0.15; P.open = 1.3; P.glow = 1.5; P.hurt = 1; P.N = V(1.5, 1.1, 0); P.F = V(1.3, 1.5, 0);
  } else if (state === 'die') {
    const m = [0.05, 0.25, 0.5, 0.75, 0.93, 1][i];
    P.melt = m; P.sy = mix(1, 0.14, m); P.wide = 0.85 * m; P.lean = mix(-0.3, 0.2, m); P.open = mix(1.4, 0.7, m); P.glow = [1.8, 1.0, 0.5, 0.2, 0.05, 0][i]; P.hurt = 1 - m;
    P.N = V(1.5, 1.2, 0).lerp(V(2.0, 0.08, 0), sm(m * 1.4)); P.F = V(1.2, 1.6, 0).lerp(V(1.7, 0.08, 0), sm(m * 1.4));
  } else if (state === 'fly') {
    P.arms = 0; P.tail = 0; P.open = 1.25; P.glow = 1.3; P.lean = 0;
  } else { P.arms = 0; P.tail = 0; P.yaw = -0.12; P.open = 1.0; P.glow = 1.1; P.lean = 0; }
  return P;
}

function limbs(P) {
  const A = [], B = [], M = [];
  const cap = (a, ra, b, rb, m = 0) => { A.push(new THREE.Vector4(a.x, a.y, a.z, ra)); B.push(new THREE.Vector4(b.x, b.y, b.z, rb)); M.push(m); };
  const arm = (w, z, k) => {
    const S = V(0.35 + P.lean * 0.3, 1.0 * P.sy, z * 0.55), W0 = V(w.x, w.y, z), d = W0.clone().sub(S);
    const E = S.clone().addScaledVector(d, 0.5).add(V(0.05, (0.62 - 0.12 * d.length()) * (1 - P.melt), z * 0.35));
    E.y = Math.max(0.1, E.y);
    cap(S, 0.32 * k, E, 0.2 * k); cap(E, 0.2 * k, W0, 0.12 * k);
    const f = W0.clone().sub(E).normalize(), low = w.y < 0.3;
    const dir = low ? V(0.95, -0.12, 0.1) : V(f.x + 0.5, f.y * 0.8, 0.1).normalize();
    [-0.55, 0, 0.55].forEach((s) => {
      const o = V(dir.x, dir.y + (low ? 0.12 : s * 0.6), s * (low ? 0.8 : 0.35)).normalize();
      const k1 = W0.clone().addScaledVector(o, 0.26).add(V(0, low ? 0.1 : 0, 0)), t = k1.clone().addScaledVector(o, 0.24).add(V(0, low ? -0.16 : -0.06, 0));
      cap(W0, 0.085 * k, k1, 0.06 * k); cap(k1, 0.062 * k, t, 0.008, 1);
    });
  };
  if (P.arms) { arm(P.N, 0.75, 1); arm(P.F, -0.7, 0.92); }
  return { A, B, M };
}

let ren, mat, scene, cam, ss;
const N = 16;
export async function init() {
  ss = parseFloat(new URLSearchParams(location.search).get('ss') || '2');
  ren = new THREE.WebGLRenderer({ alpha: true, premultipliedAlpha: false, preserveDrawingBuffer: true, antialias: false });
  ren.setSize(W * ss, H * ss, false); ren.setClearColor(0, 0); ren.outputColorSpace = THREE.LinearSRGBColorSpace;
  const tex = await new THREE.TextureLoader().loadAsync('/paint.png'); tex.wrapS = tex.wrapT = THREE.MirroredRepeatWrapping; tex.colorSpace = THREE.NoColorSpace;
  mat = new THREE.ShaderMaterial({ glslVersion: THREE.GLSL3, depthTest: false, blending: THREE.NoBlending, defines: { N },
    vertexShader: 'void main(){gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: FRAG,
    uniforms: Object.fromEntries(['capA', 'capB', 'capM', 'paint', 'ppu', 'feet', 'view', 'def', 'open', 'glow', 'melt', 'hurt', 'crawl', 'tail', 'air'].map((k) => [k, { value: null }])) });
  mat.uniforms.paint.value = tex; mat.uniforms.ppu.value = PPU * ss; mat.uniforms.feet.value = new THREE.Vector2(FX * ss, (H - FY) * ss);
  scene = new THREE.Scene(); cam = new THREE.Camera(); scene.add(new THREE.Mesh(new THREE.PlaneGeometry(2, 2), mat)); scene.children[0].frustumCulled = false;
}

export function frame(state, i) {
  const P = pose(state, i), L = limbs(P), u = mat.uniforms;
  while (L.A.length < N) { L.A.push(new THREE.Vector4(0, -50, 0, 0.01)); L.B.push(new THREE.Vector4(0, -51, 0, 0.01)); L.M.push(0); }
  u.capA.value = L.A; u.capB.value = L.B; u.capM.value = L.M;
  u.def.value = V(P.lean, P.sy, P.wide); u.view.value = new THREE.Vector2(P.yaw, 0.12);
  for (const k of ['open', 'glow', 'melt', 'hurt', 'crawl', 'tail']) u[k].value = P[k];
  u.air.value = state === 'fly' || state === 'icon' ? 1 : 0;
  ren.clear(); ren.render(scene, cam); ren.getContext().finish();
  return { png: ren.domElement.toDataURL('image/png'), pts: { glow: P.glow, hurt: P.hurt, melt: P.melt, mouth: [FX + 30, FY - 85 * P.sy] } };
}
