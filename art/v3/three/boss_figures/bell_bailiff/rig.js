// Kości i ruch bossa 4 („dzwonnik”): ciężki, zgarbiony, dzwony spóźniają się za krokiem, sztandar kiwa się za barkami.
// Każdy stan = funkcja klatki → poza; poza → listy stożków dla figure.js. Pozy i miejsca dzwonów (bellP, bellR) są te same co w
// ../../bossy/boss_4/rig.js, bo z nich liczy się data/boss_fx/bell_bailiff.json; zmienione są tylko grubości i proporcje.
import * as THREE from 'three';
import { N } from './count.js';

const V = (x, y, z) => new THREE.Vector3(x, y, z);
const TAU = Math.PI * 2;
const lerp = (a, b, t) => a + (b - a) * t;
const key = (t, ks) => { // [[t, wartość]…], miękko
  let i = 0; while (i < ks.length - 2 && t > ks[i + 1][0]) i++;
  const u = Math.max(0, Math.min(1, (t - ks[i][0]) / (ks[i + 1][0] - ks[i][0]))), s = u * u * (3 - 2 * u);
  const a = ks[i][1], b = ks[i + 1][1];
  return Array.isArray(a) ? a.map((x, j) => lerp(x, b[j], s)) : lerp(a, b, s);
};

export const PLAN = { idle: 8, walk: 16, attack: 10, hit: 4, die: 12 };
export const A = 0.27, STANCE = 0.62; // połowa kroku (jednostki), część pętli w podporze – z tego loop_px

const REST = { bob: 0, sway: 0, lean: 0.10, roll: 0, twist: 0, nod: 0.10, turn: 0, footL: [0.20, 0, 0.10], footR: [-0.20, 0, -0.04],
  hand: [-0.98, 1.74, 0.04], elbow: [-0.72, 1.38, -0.06], hand2: [0.80, 0.90, 0.24], elbow2: [0.70, 1.28, -0.02],
  curl: 0.34, curl2: 0.45, aim: [0.16, 1, -0.28], aim2: [0.10, -1, 0.12], bells: [0, 0, 0], bellsF: [0, 0, 0], ban: 0, banF: 0,
  phase: 0, wind: 0, glow: 1, drop: 0 };

function foot(p) { // p 0…1: podpora do tyłu równo z drogą, potem przeniesienie
  p = ((p % 1) + 1) % 1;
  if (p < STANCE) return { z: lerp(A, -A, p / STANCE), y: 0, up: 0 };
  const u = (p - STANCE) / (1 - STANCE), s = u * u * (3 - 2 * u);
  return { z: lerp(-A, A, s), y: Math.sin(Math.PI * Math.pow(u, 0.8)) * 0.17, up: Math.sin(Math.PI * u) };
}

export function pose(anim, f) {
  const P = structuredClone(REST), n = PLAN[anim];
  if (anim === 'idle') {
    const w = f / n * TAU, s = Math.sin(w);
    P.bob = -0.012 + 0.014 * s; P.lean += 0.012 * s; P.nod += 0.03 * Math.sin(w - 0.8);
    P.hand[1] += 0.022 * Math.sin(w - 0.5); P.hand2[1] += 0.014 * Math.sin(w - 0.7);
    P.curl += 0.10 * Math.sin(w - 1); P.bells = [0.05, 0.07, 0.10].map((a, i) => a * Math.sin(w - 0.6 * i));
    P.ban = 0.012 * Math.sin(w - 0.9); P.phase = w; P.wind = 0.25 * s; P.glow = 0.95 + 0.08 * s;
  } else if (anim === 'walk') {
    const u = f / n, w = u * TAU, l = foot(u), r = foot(u + 0.5);
    P.footL = [0.19, l.y, 0.03 + l.z]; P.footR = [-0.19, r.y, 0.03 + r.z];
    const over = (u + 0.5 - STANCE / 2) * TAU; // lewa noga pod ciałem przy u = STANCE/2
    P.sway = 0.055 * Math.cos(w - STANCE * Math.PI);           // ciężar nad nogą podporową
    P.bob = -0.040 + 0.040 * Math.cos(2 * (w - STANCE * Math.PI)) - 0.018 * Math.max(0, Math.cos(2 * w - 0.9)); // osiadanie po postawieniu
    P.roll = -0.060 * Math.cos(w - STANCE * Math.PI - 0.35);
    P.lean = 0.17 + 0.035 * Math.cos(2 * w - 0.8);
    P.twist = 0.10 * Math.cos(w + Math.PI); P.nod = 0.12 + 0.06 * Math.cos(2 * w - 1.5); P.turn = -P.twist * 0.7;
    P.hand = [-0.97 + 0.02 * Math.cos(w), 1.71 + 0.045 * Math.cos(2 * w - 2.0), 0.06 + 0.09 * Math.cos(w)];
    P.elbow = [-0.72, 1.35 + 0.02 * Math.cos(2 * w - 1.6), -0.06 + 0.05 * Math.cos(w)];
    P.hand2 = [0.80, 0.90 + 0.03 * Math.cos(2 * w - 1.7), 0.24 - 0.17 * Math.cos(w - 0.25)];
    P.elbow2 = [0.71, 1.27, -0.03 - 0.08 * Math.cos(w - 0.1)];
    P.curl = 0.34 + 0.12 * Math.cos(2 * w - 2);
    P.bells = [0.16, 0.24, 0.32].map((a, i) => a * Math.cos(w - STANCE * Math.PI - 1.1 - 0.55 * i));
    P.bellsF = [0.08, 0.11, 0.15].map((a, i) => 0.05 + a * Math.cos(2 * w - 1.6 - 0.6 * i));
    P.ban = -0.055 * Math.cos(w - STANCE * Math.PI - 1.0); P.banF = -0.04 * Math.cos(2 * w - 1.9);
    P.phase = w; P.wind = 0.5 * Math.sin(w);
  } else if (anim === 'attack') { // szpony zza głowy w dół przed siebie; klatka 5 = uderzenie
    const t = f;
    P.hand = key(t, [[0, REST.hand], [3, [-0.86, 2.02, -0.18]], [4, [-0.62, 2.06, 0.26]], [5, [0.44, 1.16, 0.92]], [6, [0.50, 0.96, 0.88]], [7, [0.42, 1.00, 0.84]], [10, REST.hand]]);
    P.elbow = key(t, [[0, REST.elbow], [3, [-0.72, 1.72, -0.16]], [4, [-0.68, 1.70, 0.12]], [5, [-0.20, 1.38, 0.66]], [7, [-0.20, 1.28, 0.62]], [10, REST.elbow]]);
    P.aim = key(t, [[0, REST.aim], [3, [-0.05, 1, -0.5]], [4, [0.2, 0.7, 0.7]], [5, [0.35, -0.8, 0.6]], [7, [0.4, -0.9, 0.4]], [10, REST.aim]]);
    P.curl = key(t, [[0, 0.34], [3, 0.12], [5, 0.65], [7, 0.75], [10, 0.34]]);
    P.lean = key(t, [[0, 0.10], [3, -0.06], [5, 0.36], [6, 0.38], [10, 0.10]]);
    P.twist = key(t, [[0, 0], [3, -0.34], [5, 0.40], [7, 0.36], [10, 0]]);
    P.nod = key(t, [[0, 0.1], [3, -0.14], [5, 0.26], [10, 0.1]]); P.turn = -P.twist * 0.6;
    P.bob = key(t, [[0, 0], [3, 0.03], [5, -0.09], [7, -0.08], [10, 0]]);
    P.footL = [0.20, 0, key(t, [[0, 0.10], [3, 0.10], [5, 0.30], [7, 0.30], [10, 0.10]])];
    P.footL[1] = t === 4 ? 0.08 : 0;
    P.hand2 = key(t, [[0, REST.hand2], [3, [0.86, 1.02, 0.36]], [5, [0.84, 0.94, -0.12]], [10, REST.hand2]]);
    P.bells = [0, 1, 2].map((i) => key(t - 0.35 * i, [[0, 0], [3, -0.22], [5, 0.10], [6.5, -0.20], [8, -0.24], [10, 0]]));
    P.bellsF = [0, 1, 2].map((i) => key(t - 0.35 * i, [[0, 0], [3, 0.10], [5, 0.25], [6.5, 0.45], [8, 0.10], [10, 0]]));
    P.ban = key(t, [[0, 0], [3, 0.05], [5, -0.08], [7, 0.03], [10, 0]]); P.banF = key(t, [[0, 0], [3, -0.06], [6, 0.12], [10, 0]]);
    P.glow = key(t, [[0, 1], [3, 1.35], [5, 1.4], [10, 1]]); P.phase = f / n * TAU; P.wind = P.twist;
  } else if (anim === 'hit') { // odrzut
    const k = [0.75, 1, 0.55, 0.2][f];
    P.lean = 0.10 - 0.24 * k; P.roll = 0.07 * k; P.twist = -0.16 * k; P.nod = 0.10 - 0.38 * k; P.turn = 0.18 * k; P.bob = -0.05 * k;
    P.hand = [-1.02, 1.74 - 0.06 * k, 0.04 - 0.14 * k]; P.curl = 0.34 - 0.30 * k; P.curl2 = 0.45 - 0.35 * k;
    P.hand2 = [0.80 + 0.10 * k, 0.90 + 0.16 * k, 0.24 + 0.05 * k];
    P.bells = [-0.30 * k, -0.42 * k, -0.55 * k]; P.bellsF = [0.30 * k, 0.45 * k, 0.6 * k]; P.ban = 0.07 * k; P.banF = -0.05 * k; P.phase = f * 0.5;
  } else { // die: przysiada, pada na kolana (klatka 5 = uderzenie o posadzkę), zapada się pod sztandarem
    const t = f;
    P.drop = key(t, [[0, 0.02], [2, 0.10], [5, 0.56], [6, 0.53], [8, 0.60], [11, 0.74]]);
    P.lean = key(t, [[0, -0.12], [2, -0.02], [5, 0.34], [8, 0.62], [11, 0.95]]);
    P.nod = key(t, [[0, -0.28], [2, -0.1], [5, 0.45], [8, 0.62], [11, 0.7]]);
    P.roll = key(t, [[0, 0.05], [5, -0.05], [11, -0.16]]);
    P.hand = key(t, [[0, [-1.0, 1.72, 0.02]], [2, [-0.92, 1.80, 0.20]], [5, [-0.76, 0.56, 0.34]], [7, [-0.78, 0.18, 0.30]], [11, [-0.80, 0.12, 0.28]]]);
    P.elbow = key(t, [[0, REST.elbow], [2, [-0.66, 1.36, 0.1]], [5, [-0.66, 0.72, 0.16]], [7, [-0.64, 0.42, 0.24]], [11, [-0.62, 0.22, 0.26]]]);
    P.aim = key(t, [[0, REST.aim], [2, [0, 1, 0.3]], [5, [-0.4, -0.6, 0.5]], [7, [-0.9, -0.05, 0.3]], [11, [-0.9, -0.02, 0.25]]]);
    P.hand2 = key(t, [[0, REST.hand2], [5, [0.78, 0.26, 0.14]], [7, [0.78, 0.14, 0.10]], [11, [0.78, 0.11, 0.08]]]);
    P.elbow2 = key(t, [[0, REST.elbow2], [5, [0.74, 0.70, 0]], [7, [0.72, 0.48, 0.05]], [11, [0.70, 0.24, 0.05]]]);
    P.aim2 = key(t, [[0, REST.aim2], [5, [0.6, -0.5, 0.25]], [7, [0.9, -0.05, 0.15]], [11, [0.9, -0.02, 0.1]]]);
    P.curl = key(t, [[0, 0.2], [5, 0.3], [11, 0.5]]); P.curl2 = 0.3;
    P.bells = [0, 1, 2].map((i) => key(t - 0.3 * i, [[0, -0.2], [2, 0.2], [5, -0.3], [7, 0.3], [9, -0.1], [11, 0]]));
    P.bellsF = [0, 1, 2].map((i) => key(t - 0.3 * i, [[0, 0.2], [5, 0.3], [6, 0.7], [8, 0.2], [11, 0.1]]));
    P.ban = key(t, [[0, 0.04], [4, -0.03], [5, -0.10], [8, -0.24], [11, -0.44]]); P.banF = key(t, [[0, 0], [5, 0.02], [11, -0.25]]);
    P.glow = key(t, [[0, 1.3], [4, 0.9], [7, 0.45], [9, 0.05], [11, 0]]); P.phase = t * 0.35; P.footR = [-0.22, 0, -0.10];
  }
  return P;
}

export const HEAD = 1.45; // głowa jak u małych demonów: duża, czaszka i rogi czytelne z daleka
const M3 = (rx, ry, rz) => new THREE.Matrix4().makeRotationFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ'));
const m3 = (m) => new THREE.Matrix3().setFromMatrix4(m);
const c4 = (v, r) => new THREE.Vector4(v.x, v.y, v.z, r);

function hand(out, claw, wrist, from, aim, curl, side, size, side0) {
  const d = V(...aim).normalize(), fwd = V(side0 * 0.75, 0, 0.66), across = V().crossVectors(d, fwd).normalize();
  const face = V().crossVectors(across, d).normalize(); // strona, w którą zginają się palce
  const palm = wrist.clone().addScaledVector(d, 0.10 * size);
  out.push([c4(from, 0.066), c4(wrist, 0.062)], [c4(wrist, 0.064), c4(palm, 0.062 * size)]);
  for (let i = 0; i < 3; i++) { // trzy grube palce zamiast czterech cienkich
    const s = i / 2 - 0.5, sp = across.clone().multiplyScalar(s * 0.16 * size);
    const a = palm.clone().add(sp).addScaledVector(d, 0.03);
    const dir = d.clone().addScaledVector(across, s * 1.25).normalize(), len = (0.135 - Math.abs(s) * 0.03) * size;
    const b = a.clone().addScaledVector(dir, len * (1 - curl * 0.25)).addScaledVector(face, len * curl * 0.5);
    const c = b.clone().addScaledVector(dir, len * (1.05 - curl * 0.9)).addScaledVector(face, len * (0.2 + curl * 0.75)).addScaledVector(across, -s * 0.09);
    const m = b.clone().lerp(c, 0.30);
    out.push([c4(a, 0.031 * size), c4(b, 0.027 * size)], [c4(b, 0.028 * size), c4(m, 0.025 * size)]);
    claw.push([c4(m, 0.023 * size), c4(c, 0.009)]);
  }
  const t0 = palm.clone().addScaledVector(across, 0.06 * side * size), t1 = t0.clone().addScaledVector(across, 0.09 * side * size).addScaledVector(d, 0.06).addScaledVector(face, 0.05);
  const t2 = t1.clone().addScaledVector(d, 0.14).addScaledVector(across, -0.02 * side).addScaledVector(face, 0.06);
  out.push([c4(t0, 0.050), c4(t1, 0.045)]); claw.push([c4(t1, 0.042), c4(t2, 0.009)]);
}

export function rig(P) {
  const g = { ARM: [], HAND: [], CLAW: [], CUFF: [], HORN: [], RAG: [], LEG: [], TOE: [], CHAIN: [] }, u = {};
  const hy = 0.93 + P.bob - P.drop;
  const hip = V(P.sway, hy, 0), tR = M3(P.lean, P.twist, P.roll);
  const tor = (x, y, z) => V(x, y, z).applyMatrix4(tR).add(hip);
  u.hip = hip; u.skirtTop = Math.max(0.22, hy + 0.10); u.torsoP = hip; u.torsoR = m3(tR); u.sink = -P.drop * 0.3;
  const fl = V(...P.footL), fr = V(...P.footR);
  u.hem = V((fl.x + fr.x) * 0.35 + P.sway * 0.4 - Math.sin(P.wind) * 0.02, 0, (fl.z + fr.z) * 0.35 - 0.01);
  for (const [ft, x] of [[fl, 0.13], [fr, -0.13]]) {
    const top = V(hip.x + x, Math.max(0.16, hy - 0.05), 0);
    const an = V(ft.x, ft.y + 0.13, ft.z), kn = top.clone().lerp(an, 0.52).add(V(x * 0.35, 0.02, 0.15 + ft.y * 0.6));
    const pitch = Math.max(0, ft.y) * 0.5;
    g.LEG.push([c4(top, 0.14), c4(kn, 0.135)], [c4(kn, 0.13), c4(an, 0.088)]);
    const heel = V(ft.x, ft.y + 0.075, ft.z), ball = V(ft.x + x * 0.2, ft.y + 0.072 - pitch * 0.4, ft.z + 0.19);
    g.LEG.push([c4(an, 0.088), c4(heel, 0.078)], [c4(heel, 0.078), c4(ball, 0.088)]);
    for (const s of [-1, 0, 1]) g.TOE.push([c4(ball.clone().add(V(s * 0.068, -0.022, 0.035)), 0.045), c4(ball.clone().add(V(s * 0.095, -0.052, 0.17 - Math.abs(s) * 0.03)), 0.012)]);
  }
  // ramiona
  const shR = tor(-0.36, 0.64, -0.02), shL = tor(0.40, 0.70, -0.02);
  const body = (a) => V(a[0] + P.sway, a[1] + (P.bob), a[2]);
  const eR = body(P.elbow), wR = body(P.hand), eL = body(P.elbow2), wL = body(P.hand2);
  g.ARM.push([c4(shR, 0.140), c4(eR, 0.098)], [c4(eR, 0.100), c4(wR, 0.066)], [c4(shL, 0.190), c4(shL.clone().lerp(eL, 0.55), 0.135)],
    [c4(shL.clone().lerp(eL, 0.5), 0.135), c4(eL, 0.092)], [c4(eL, 0.096), c4(eL.clone().lerp(wL, 0.4), 0.108)], [c4(eL.clone().lerp(wL, 0.4), 0.106), c4(wL, 0.066)]);
  hand(g.HAND, g.CLAW, wR, eR.clone().lerp(wR, 0.8), P.aim, P.curl, 1, 1.75, 0.35);
  hand(g.HAND, g.CLAW, wL, eL.clone().lerp(wL, 0.8), P.aim2, P.curl2, 1, 1.75, -0.3);
  for (const [e, w] of [[eR, wR], [eL, wL]]) g.CUFF.push([c4(e.clone().lerp(w, 0.70), 0.100), c4(e.clone().lerp(w, 0.93), 0.092)]);
  // strzępy rękawów: wiszą pionowo, spóźniają się za ręką
  const strip = (a, len, r, sx) => { const y = Math.max(0.03, a.y - len), k = Math.min(1, (a.y - y) / len);
    const b = V(a.x + sx + 0.03 * Math.sin(P.phase + a.x * 9), y, a.z - 0.03);
    const m = a.clone().lerp(b, 0.55).add(V(0.012 * Math.sin(P.phase * 1 + a.x * 14), 0, 0));
    g.RAG.push([c4(a, r), c4(m, r * 0.85)], [c4(m, r * 0.85), c4(b, k < 1 ? r * 0.4 : 0.014)]); };
  g.RAG.push([c4(shR, 0.175), c4(eR.clone().lerp(shR, 0.12), 0.150)]);   // rękaw uniesionej ręki; drugi bark jest nagi
  const lag = -P.twist * 0.18 - P.roll * 0.5;
  const La = [0.50, 0.74, 0.52, 0.84, 0.48, 0.44], Ra = [0.15, 0.36, 0.56, 0.76, 0.93, 1.05];
  Ra.forEach((t, i) => { const a = t < 1 ? shR.clone().lerp(eR, t) : eR.clone().lerp(wR, (t - 1) * 3); strip(a.add(V(0, -0.03, 0)), La[i], 0.070, lag); });
  [[0.35, 0.50], [0.6, 0.78], [0.82, 0.50], [1.0, 0.60], [1.2, 0.36]].forEach(([t, l]) => {
    const a = t <= 1 ? shL.clone().lerp(eL, t) : eL.clone().lerp(wL, (t - 1)); strip(a.add(V(-0.02, -0.03, -0.03)), l, 0.066, lag); });
  // głowa i rogi
  const hR = tR.clone().multiply(M3(P.nod - P.lean * 0.7 + 0.06, P.turn - 0.10, -P.roll * 0.8 - 0.04));
  u.headP = tor(0, 1.02, 0.20); u.headR = m3(hR);
  const hp = (x, y, z) => V(x, y, z).multiplyScalar(HEAD).applyMatrix4(hR).add(u.headP);
  for (const s of [-1, 1]) {
    const pts = [[0.10, 0.08, -0.03, 0.082], [0.21, 0.07, -0.05, 0.084], [0.295, 0.15, -0.05, 0.072], [0.285, 0.25, -0.03, 0.055], [0.23, 0.33, 0.0, 0.038], [0.225, 0.40, 0.02, 0.012]];
    for (let i = 0; i < 5; i++) g.HORN.push([c4(hp(s * pts[i][0], pts[i][1], pts[i][2]), pts[i][3]), c4(hp(s * pts[i + 1][0], pts[i + 1][1], pts[i + 1][2]), pts[i + 1][3])]);
  }
  // dzwony: wahadła jeden pod drugim, przed szatą
  let at = tor(0.03, 0.56, 0.33); u.bellP = []; u.bellR = [];
  for (let i = 0; i < 3; i++) {
    const R = M3(-P.bellsF[i], 0, P.bells[i]);
    at = at.clone(); at.z = Math.max(at.z, hip.z + 0.33 + 0.045 * i); at.y = Math.max(at.y, 0.27);
    u.bellP.push(at); u.bellR.push(m3(R));
    at = V(0.012, -0.285, 0).applyMatrix4(R).add(at);
  }
  // sztandar na plecach
  const bR = tR.clone().multiply(M3(P.banF - P.lean * 0.75 - 0.04, 0, P.ban + 0.05));
  u.banP = tor(0.10, 0.36, -0.30); u.banR = m3(bR);
  // łańcuch z dłoni
  let c = wL.clone().add(V(0.09, 0.05, 0.10)); const cs = 0.25 * (0.24 - P.hand2[2]);
  for (let i = 0; i < N.CHAIN; i++) { const d = V(0.16 - 0.05 * i + cs * 0.4, -1, 0.02).normalize(), e = c.clone().addScaledVector(d, 0.118); if (e.y < 0.03) { e.y = 0.03; e.x += 0.07; }
    g.CHAIN.push([c4(c, 0.040), c4(e, 0.044)]); c = e; }
  for (const k of ['HAND', 'CLAW']) for (const v of g[k].flat()) v.y = Math.max(v.y, v.w * 0.8);   // dłonie leżą na posadzce, nie pod nią
  for (const k in g) {
    if (g[k].length !== N[k]) throw new Error(`${k}: ${g[k].length} zamiast ${N[k]}`);
    u[`${k}_A`] = g[k].map((x) => x[0]); u[`${k}_B`] = g[k].map((x) => x[1]);
    const b = new THREE.Box3(); g[k].flat().forEach((v) => b.expandByPoint(V(v.x, v.y, v.z)));
    const m = b.getCenter(V()); u[`${k}_S`] = c4(m, Math.max(...g[k].flat().map((v) => V(v.x, v.y, v.z).distanceTo(m) + v.w)) + (k === 'CHAIN' ? 0.05 : 0));
  }
  u.phase = P.phase; u.wind = P.wind; u.glow = P.glow;
  return u;
}
