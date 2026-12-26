// Zaklęcie „Piorun” automatu bitewnego: cell, cast, fly, burst, strike, strike2, scorch. Przebiegi na klatkę: core (kanał),
// glow (poświata), scorch ma też soot (sadza). Łączy je pack.py. Komórka = 2 px gry, U = px sceny na komórkę.
import * as THREE from 'three';
import { rng, channel, stage, clamp, lerp } from './kit.js';

const U = 4, TAU = Math.PI * 2, OFF = [0, 0, 0, 0, 0, 0, 0];
const st = (w, h, mode) => stage(w * U, h * U, mode === 'glow'
  ? { edge: 0.01, core: 0, glow: [0, 0.25, 0.5, 0.6, 0.45, 0.15, 0] } : { edge: 0.01, glow: OFF, core: 1.6 });
const seg = (a, b, w, i = 1) => ({ a: [a[0] * U, a[1] * U], b: [b[0] * U, b[1] * U], w: w * U, i });
const line = (p, w, i) => p.slice(1).map((b, k) => seg(p[k], b, typeof w === 'function' ? w(k / (p.length - 1)) : w, i));

/** Kamera three.js z lekkiej góry; punkt 3D -> [x, y] w komórkach. */
function camera(cx, cy, pitch, dist = 220) {
  const q = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(1, 0, 0), pitch);
  return (x, y, z) => { const v = new THREE.Vector3(x, y, z).applyQuaternion(q), k = dist / (dist - v.z);
    return [cx + v.x * k, cy - v.y * k]; };
}
/** Gwiazda ostrych promieni, na zmianę długi/krótki. */
function star(q, x, y, R, n, w, i, sq = 1) {
  const out = [];
  for (let k = 0; k < n; k++) {
    const an = (k + 0.2 + 0.6 * q()) / n * TAU, l = R * (k % 2 ? 0.6 : 1) * lerp(0.8, 1.1, q());
    out.push(...line(channel(q, [x, y], [x + Math.cos(an) * l, y + Math.sin(an) * l * sq], 0.13, 5), (u) => w * (1 - 0.6 * u), i));
  }
  return out;
}
/** Iskry 3D: lecą po łuku i spadają. */
function sparks(r, n, P, v0, up, g) {
  const S = [...Array(n)].map((_, k) => ({ an: (k + r()) / n * TAU, v: lerp(...v0, r()), up: lerp(...up, r()), life: lerp(3, 7.5, r()) }));
  return (t) => S.filter((s) => t > 0 && t < s.life).map((s) => {
    const at = (a) => P(Math.cos(s.an) * s.v * a, s.up * a - g * a * a, Math.sin(s.an) * s.v * a);
    return seg(at(t), at(Math.max(0, t - 0.4)), 0.5, clamp((s.life - t) / 2 + 0.4) * 1.3);
  });
}

// PIORUN 96x240: z góry kadru w pierś stwora (48, 208); posadzka y = 229. Ostre załamania, widlaste odnogi w dół.
const HX = 48, HY = 208, GY = 229;
function bolt(q) {
  const out = [], pts = [[HX + lerp(-14, 14, q()), -4]];
  let y = lerp(5, 12, q()), side = q() < 0.5 ? 1 : -1;
  const sway = [pts[0][0] - HX, lerp(6, 15, q()) * side, -lerp(6, 14, q()) * side, lerp(3, 8, q()) * side, 0];
  const wide = (v) => { const u = clamp(v / HY) * 4, k = Math.min(3, Math.floor(u)); return lerp(sway[k], sway[k + 1], u - k); };
  while (y < HY - 9) {
    pts.push([HX + wide(y) + side * lerp(1, 7, q()), y]);
    if (q() < 0.8) side = -side;
    y += lerp(6, 21, q());
  }
  pts.push([HX, HY]);
  const add = (p, w, i, lvl, t0) => p.slice(1).forEach((b, j) => {
    for (let s = 0; s < 3; s++) {
      const a = p[j], m = (u) => [lerp(a[0], b[0], u), lerp(a[1], b[1], u)];
      out.push({ ...seg(m(s / 3), m((s + 1) / 3), w * (lvl ? 1 - 0.65 * (j + s / 3) / p.length : lerp(0.8, 1.25, q())), i), lvl,
        t: Math.max(t0, m(s / 3)[1] / HY), s: m(s / 3)[1] * (lvl ? 1.7 : 1) + lvl * 31 });
    }
  });
  add(pts, 0.95, 1, 0, 0);
  let last = 0;
  pts.slice(1, -3).forEach((p, k) => {
    if (k - last < 1 || q() < 0.35) return;
    last = k;
    const d = p[0] > HX ? 1 : -1, an = Math.PI / 2 - d * lerp(0.4, 0.95, q()), len = lerp(16, 46, q());
    const e = [clamp(p[0] + Math.cos(an) * len, 4, 92), p[1] + Math.sin(an) * len], c = channel(q, p, e, 0.14, 11);
    add(c, 0.68, 0.85, 1, 0);
    if (len > 26) {
      const m = c[Math.floor(c.length / 2)], l2 = len * 0.45, a2 = an + d * 0.75;
      add(channel(q, m, [clamp(m[0] + Math.cos(a2) * l2, 4, 92), m[1] + Math.sin(a2) * l2], 0.12, 9), 0.5, 0.75, 2, 0);
    }
  });
  return out;
}
// [zasięg, jasność, grubość, odnogi, przerwy, kształt, rozbłysk]
const STR = [[0.5, 0.9, 0.75, 1, 0, 0, 0], [0.86, 1.1, 0.8, 1, 0, 0, 0], [1, 2, 2.1, 1.35, 0, 0, 1], [1, 1.7, 1.6, 1.1, 0, 0, 0.85],
  [1, 0.6, 0.6, 0.6, 0, 0, 0.4], [1, 1.7, 1.55, 1.1, 0, 1, 0.65], [1, 0.8, 0.8, 0.7, 0.2, 1, 0.3], [1, 0.45, 0.6, 0, 0.6, 1, 0],
  [0, 0, 0, 0, 1, 1, 0], [0, 0, 0, 0, 1, 1, 0], [0, 0, 0, 0, 1, 1, 0], [0, 0, 0, 0, 1, 1, 0]];
const BODY = [0, 0, 0, 1, 2, 1, 3, 3, 3, 2, 1, 0];  // ile łuków pełznie po ciele
function strike(mode, seed) {
  const s = st(96, 240, mode), P = camera(HX, HY + 2, 0.25), G = camera(HX, GY, 0.32), R = [20, 22, 15];
  const spark = sparks(rng(seed + 5), 20, G, [3, 6.5], [4, 9], 1);
  return { frames: 12, render(f) {
    const [reach, I, W, br, gap, sh, fl] = STR[f], q = rng(seed * 7 + f * 17), out = [];
    if (reach) for (const c of bolt(rng(seed + sh * 19))) {
      if (c.t > reach || (c.lvl && !br)) continue;
      if (gap && Math.sin(c.s * 0.13 + f) + 0.6 * Math.sin(c.s * 0.057 + f * 2) < lerp(-1, 1, gap)) continue;
      out.push({ ...c, w: c.w * W * (c.lvl ? 0.8 : 1), i: c.i * I * (c.lvl ? br : 1) });
    }
    if (reach < 1 && reach > 0) { const t = out.filter((c) => !c.lvl).at(-1).b; out.push(...star(q, t[0] / U, t[1] / U, 9, 5, 0.5, 1)); }
    if (fl) {
      out.push(...star(q, HX, HY, 34 * (0.45 + 0.55 * fl), 11, 1.3 * fl + 0.25, 1.4, 0.78), seg([HX - 0.2, HY], [HX + 0.2, HY], 5.4 * fl, 2));
    }
    for (let k = 0; k < BODY[f]; k++) {  // łuki po elipsoidzie ciała
      const la = lerp(0.85, -0.95, (k + 0.5) / BODY[f]) + lerp(-0.15, 0.15, q()), d = k % 2 ? 1 : -1;
      const half = lerp(0.8, 1.3, q()) * (f > 7 ? 0.5 : 1), mid = lerp(-0.4, 0.4, q()) + (f > 7 ? d * 0.8 : 0);
      const p = [...Array(9)].map((_, j) => { const u = j / 8, z = j && j < 8 ? 1 : 0, lo = mid + d * lerp(-half, half, u) + z * lerp(-0.2, 0.2, q());
        const a = la + lerp(-0.2, 0.2, u) + z * (j % 2 ? 1 : -1) * lerp(0.02, 0.14, q());
        return P(Math.sin(lo) * Math.cos(a) * R[0], Math.sin(a) * R[1], Math.cos(lo) * Math.cos(a) * R[2]); });
      out.push(...line(p, (u) => lerp(0.4, 0.7, Math.sin(u * Math.PI)), f > 7 ? 0.8 : 1));
    }
    if (f > 2 && f < 9) {  // prąd rozbiega się po posadzce: poszarpany pierścień w 3D
      const rad = [14, 23, 30, 35, 39, 42][f - 3], n = 26, hole = [0, 0, 0.25, 0.4, 0.6, 0.75][f - 3];
      const ring = [...Array(n)].map((_, k) => { const an = k / n * TAU, m = rad * lerp(0.86, 1.12, q()); return G(Math.cos(an) * m, 0, Math.sin(an) * m); });
      ring.forEach((a, k) => { if (q() >= hole) out.push(seg(a, ring[(k + 1) % n], 0.5, f < 5 ? 0.62 : 0.5)); });
    }
    out.push(...spark(f - 2));
    return s.draw(out, {});
  } };
}

// WNĘKA 96x104, środek (48, 56): prąd pełznie po obrysie łuku wnęki, zbiega się w symbol i wyskakuje górą.
function cast(mode) {
  const s = st(96, 104, mode), cx = 48, cy = 56, P = camera(cx, cy, 0.2);
  const nook = (u) => { const L = 92, d = clamp(u) * L;  // od lewego dołu, łukiem, do prawego dołu
    if (d < 26) return [cx - 19, cy + 26 - d]; if (d > 66) return [cx + 19, cy + d - 66];
    const a = Math.PI * (1 - (d - 26) / 40); return [cx + Math.cos(a) * 19, cy - Math.sin(a) * 25]; };
  const spark = sparks(rng(91), 16, P, [3, 7], [5, 10], 0.8);
  const RUN = [0.16, 0.34, 0.5, 0.5, 0, 0, 0, 0, 0, 0], BALL = [0, 1.2, 2.4, 3.8, 5.2, 3.4, 2, 1, 0, 0];
  return { frames: 10, render(f) {
    const q = rng(300 + f * 23), out = [];
    if (RUN[f]) for (const d of [0, 1]) {
      const to = RUN[f], from = Math.max(0, to - 0.36), n = 11;
      const p = [...Array(n)].map((_, k) => { const u = lerp(from, to, k / (n - 1)), a = nook(d ? 1 - u : u), j = k % 2 ? 1 : -1;
        return [a[0] + j * lerp(0.4, 3, q()), a[1] + lerp(-1, 1, q())]; });
      out.push(...line(p, (u) => lerp(0.4, 0.95, u), 1.4));
    }
    if (f > 0 && f < 5) for (let k = 0; k < 5; k++) {  // zbieganie do symbolu
      const an = (k + 0.3 + 0.5 * q()) / 5 * TAU, a = [cx + Math.cos(an) * 18, cy + Math.sin(an) * 23], u = [0, 0.45, 0.8, 1, 1][f];
      const p = channel(q, a, [lerp(a[0], cx, u), lerp(a[1], cy, u)], 0.17, 5);
      out.push(...line(p, 0.6, 1.1));
    }
    if (BALL[f]) out.push(seg([cx - 0.2, cy - Math.max(0, f - 4) * 9], [cx + 0.2, cy - Math.max(0, f - 4) * 9], BALL[f], 2));
    if (f === 4) out.push(...star(q, cx, cy, 25, 11, 1.1, 1.5, 1.15));
    if (f > 3 && f < 8) {  // wyskok w górę
      const top = [34, 6, 3, 2][f - 4], bot = [cy, cy - 4, cy - 22, cy - 38][f - 4], p = channel(q, [cx, bot], [cx + lerp(-5, 5, q()), top], 0.15, 7);
      out.push(...line(p, [1.1, 1.5, 0.9, 0.5][f - 4], [1.4, 1.7, 1.2, 0.8][f - 4]));
      for (const d of [-1, 1]) if (f < 7) out.push(...line(channel(q, [cx, bot - 8], [cx + d * lerp(13, 22, q()), bot - lerp(18, 28, q())], 0.16, 6), 0.55, 1));
    }
    out.push(...spark((f - 4) * 1.1));
    return s.draw(out, {});
  } };
}

// POLE BĘBNA 64x72, środek (32, 36), kafel ok. 44x50: dwie iskry gonią się po krawędzi, symbol zostaje czytelny.
function cell(mode) {
  const s = st(64, 72, mode), w = 42, h = 48, L = 2 * (w + h), spark = sparks(rng(12), 12, camera(32, 36, 0.2), [4, 7], [3, 7], 0.8);
  const edge = (u) => { let d = ((u % 1) + 1) % 1 * L; const x = 32 - w / 2, y = 36 - h / 2;
    if (d < w) return [x + d, y]; d -= w; if (d < h) return [x + w, y + d]; d -= h; if (d < w) return [x + w - d, y + h]; return [x, y + h - (d - w)]; };
  const LEN = [0.08, 0.2, 0.32, 0.36, 0.3, 0.2, 0.1, 0], I = [1, 1.3, 1.6, 1.5, 1.2, 1, 0.8, 0];
  return { frames: 8, render(f) {
    const q = rng(700 + f * 11), out = [];
    if (LEN[f]) for (const o of [0.02, 0.52]) {
      const head = o + f * 0.11, n = Math.max(4, Math.round(LEN[f] * 34));
      const p = [...Array(n + 1)].map((_, k) => { const a = edge(head - LEN[f] * (1 - k / n)); return [a[0] + lerp(-2.4, 2.4, q()), a[1] + lerp(-2.4, 2.4, q())]; });
      out.push(...line(p, (u) => lerp(0.35, 0.95, u), I[f]));
      const e = p[n];
      out.push(...star(q, e[0], e[1], 7, 5, 0.55, 1.2));
    }
    if (f > 4) out.push(...spark((f - 2) * 1.2));  // wcześniej zasłaniały symbol
    return s.draw(out, {});
  } };
}

// ŁADUNEK 64x64, pętla 8: kula z łukami po powierzchni (obrót w 3D), warkocz w prawo-dół (tor idzie w lewo-górę).
function fly(mode) {
  const s = st(64, 64, mode), P = camera(26, 26, 0.35, 90);
  return { frames: 8, render(f) {
    const q = rng(40 + f * 13), out = [seg([25.8, 26], [26.2, 26], 4.6 + 0.6 * Math.sin(f / 8 * TAU), 2)];
    for (let k = 0; k < 4; k++) {
      const spin = f / 8 * TAU + k * TAU / 4, tilt = [0.5, -0.7, 1.1, -0.2][k], R = 10.5;
      const p = [...Array(9)].map((_, j) => { const a = spin + (j / 8 - 0.5) * 2.1, m = R * (j % 2 ? 1.12 : 0.92) * lerp(0.94, 1.06, q());
        const v = new THREE.Vector3(Math.cos(a) * m, 0, Math.sin(a) * m).applyAxisAngle(new THREE.Vector3(1, 0, 0.4).normalize(), tilt); return P(v.x, v.y, v.z); });
      out.push(...line(p, (u) => lerp(0.35, 0.8, Math.sin(u * Math.PI)), 1.2));
    }
    for (let k = 0; k < 3; k++) {
      const an = 0.64 + (k - 1) * 0.32, l = lerp(24, 36, q()) * (k === 1 ? 1.1 : 0.75);
      out.push(...line(channel(q, [26 + Math.cos(an) * 6, 26 + Math.sin(an) * 6], [26 + Math.cos(an) * l, 26 + Math.sin(an) * l], 0.13, 6), (u) => lerp(k === 1 ? 1.2 : 0.7, 0.3, u), lerp(1.3, 1, k / 2)));
    }
    return s.draw(out, {});
  } };
}

// ROZŁADOWANIE POD SKLEPIENIEM 240x80, środek (120, 28): ładunek pęka i widełkami rozbiega się nad całą linią.
function burst(mode) {
  const s = st(240, 80, mode), cx = 120, cy = 28;
  const REACH = [0.12, 0.6, 1, 1, 1, 1, 1, 0], FROM = [0, 0, 0, 0.12, 0.34, 0.56, 0.76, 1], I = [1.4, 1.8, 1.5, 1.2, 1.1, 0.9, 0.75, 0];
  return { frames: 8, render(f) {
    const out = [], q = rng(900 + f), fl = [1, 1.25, 0.8, 0.4, 0.15, 0, 0, 0][f];
    const r = rng(61 + (f > 3 ? 5 : 0));
    if (f < 7) for (const d of [-1, 1]) for (let k = 0; k < 3; k++) {
      const len = [112, 84, 58][k] * lerp(0.88, 1, r()), dy = [lerp(-8, 10, r()), lerp(24, 38, r()), lerp(-20, -12, r())][k];
      const p = channel(r, [cx, cy], [cx + d * len, clamp(cy + dy, 4, 74)], 0.12, 11);
      p.slice(1).forEach((b, j) => { const u = j / p.length;
        if (u > REACH[f] || u < FROM[f]) return;
        out.push(seg(p[j], b, [1.3, 0.85, 0.65][k] * (1 - 0.55 * u) * (f < 3 ? 1.25 : 0.9), I[f]));
        if (j % 4 === 2 && f < 5 && f > 0) out.push(...line(channel(rng(j * 7 + k + d), b, [b[0] + d * 12, Math.min(76, b[1] + 15)], 0.14, 6), 0.5, I[f] * 0.75)); });
    }
    if (fl) out.push(seg([cx - 0.2, cy], [cx + 0.2, cy], 6.5 * fl, 2), ...star(q, cx, cy, 24 * fl, 10, 1.1, 1.5));
    return s.draw(out, {});
  } };
}

// PRZYPALENIE 96x40, środek (48, 20): sadza na posadzce i pęknięcia, w których dogasa prąd. Płasko, kamera z góry.
function scorch(mode) {
  const s = st(96, 40, mode), P = camera(48, 20, 0.42), HOT = [1.6, 0.9, 0.6, 0.55, 0.5, 0.5, 0.45, 0.42, 0.4, 0];
  return { frames: 10, render(f) {
    const r = rng(17), out = [];
    for (let k = 0; k < 11; k++) {
      const an = (k + 0.7 * r()) / 11 * TAU, len = lerp(18, 41, r()) * (k % 2 ? 0.75 : 1), n = 6;
      const p = [...Array(n + 1)].map((_, j) => { const a = an + (j ? lerp(-0.16, 0.16, r()) : 0), d = len * j / n; return P(Math.cos(a) * d, 0, Math.sin(a) * d); });
      if (mode === 'soot') { out.push(...line(p, (u) => lerp(8, 2.6, u), 1.4)); continue; }
      p.slice(1).forEach((b, j) => { const u = j / n, live = 1 - f * 0.1;  // żar cofa się do środka i przerywa
        if (u > live || (f > 3 && Math.sin(j * 2.3 + k * 1.7 + f * 1.3) < (f - 6) * 0.3)) return;
        out.push(seg(p[j], b, lerp(0.75, 0.4, u) * (f < 1 ? 1.3 : 1), HOT[f])); });
    }
    if (mode !== 'soot' && f < 2) out.push(seg([45, 20], [51, 20], [3, 1.4][f], 1.8));
    return s.draw(out, {});
  } };
}

export function make(kind) {
  const [k, mode] = kind.split('_');
  return { cell, cast, fly, burst, scorch, strike: (m) => strike(m, 23), strike2: (m) => strike(m, 58) }[k](mode);
}
