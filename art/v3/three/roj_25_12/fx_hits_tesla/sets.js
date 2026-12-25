// Efekty Tesli: zap, slowtime, fear, arc. Dwa przebiegi na klatkę (core = kształt, glow = poświata); łączy je pack.py.
// Scena: 6 px na komórkę (komórka = 2 px gry). Kształty liczone w 3D i rzutowane kamerą three.js.
import * as THREE from 'three';
import { rng, channel, stage, clamp, lerp } from './kit.js';

const U = 6, TAU = Math.PI * 2;
const st = (w, h, mode) => stage(w * U, h * U, mode === 'core'
  ? { edge: 0.01, glow: [0, 0, 0, 0, 0, 0, 0], core: 1.6 } : { edge: 0.01, core: 0, glow: [0, 0.25, 0.5, 0.6, 0.45, 0.15, 0] });
const seg = (a, b, w, i = 1) => ({ a: [a[0] * U, a[1] * U], b: [b[0] * U, b[1] * U], w: w * U, i });
const line = (p, w, i) => p.slice(1).map((b, k) => seg(p[k], b, typeof w === 'function' ? w(k / (p.length - 1)) : w, i));

/** Kamera patrzy z lekkiej góry; zwraca [x, y, głębia] w komórkach. */
function camera(cx, cy, pitch, dist = 170) {
  const q = new THREE.Quaternion().setFromAxisAngle(new THREE.Vector3(1, 0, 0), pitch);
  return (x, y, z) => { const v = new THREE.Vector3(x, y, z).applyQuaternion(q), k = dist / (dist - v.z);
    return [cx + v.x * k, cy - v.y * k, v.z]; };
}

// PORAŻENIE 80x80 komórek: wyładowania pełzną po elipsoidzie wielkości stwora. Stopy stwora = dół klatki.
const ZAP = [[0.8, 0], [1.6, 3], [1.35, 3], [1.1, 3], [0.8, 2], [0, 0]];  // [jasność, ile łuków na ciele]
function zap(mode) {
  const s = st(80, 80, mode), P = camera(40, 45, 0.25), r = rng(77), R = [22, 28, 18];
  const sparks = [...Array(14)].map((_, k) => { const an = (k + r()) / 14 * TAU;
    return { an, v: lerp(9, 15, r()), from: lerp(12, 22, r()), life: lerp(3.4, 6.2, r()) }; });
  const body = (q, lon0, lat0, lon1, lat1, n) => [...Array(n + 1)].map((_, k) => {
    const u = k / n, j = k && k < n ? 1 : 0, lo = lerp(lon0, lon1, u) + j * lerp(-0.2, 0.2, q());
    const la = lerp(lat0, lat1, u) + j * (k % 2 ? 1 : -1) * lerp(0.01, 0.13, q()), m = 1 + j * lerp(-0.05, 0.12, q());
    return P(Math.sin(lo) * Math.cos(la) * R[0] * m, Math.sin(la) * R[1] * m, Math.cos(lo) * Math.cos(la) * R[2] * m); });
  return { frames: 6, render(f) {
    const [I, n] = ZAP[f], out = [], q = rng(410 + f * 17);
    for (let k = 0; k < n; k++) {
      const la = lerp(0.95, -1.0, (k + 0.5) / n) + lerp(-0.12, 0.12, q()), d = k % 2 ? 1 : -1, half = lerp(0.9, 1.35, q()) * (f > 3 ? 0.55 : 1);
      const mid = lerp(-0.3, 0.3, q()) + (f > 3 ? d * 0.7 : 0), p = body(q, mid - d * half, la - 0.2, mid + d * half, la + 0.2, 9);
      out.push(...line(p, (u) => lerp(0.42, 0.72, Math.sin(u * Math.PI)) * (f > 2 ? 0.85 : 1), I));
      const e = p[9], b = p[8], an = Math.atan2(e[1] - b[1], e[0] - b[0]), len = lerp(8, 14, q());  // koniec łuku strzela poza sylwetkę
      if (f < 4) out.push(...line(channel(q, e.slice(0, 2), [e[0] + Math.cos(an) * len, e[1] + Math.sin(an) * len], 0.2, 4), 0.42, I * 0.9));
    }
    if (f < 3) {  // gwiazda w piersi
      const len = [12, 24, 10][f], m = [7, 9, 6][f];
      for (let k = 0; k < m; k++) {
        const an = (k + 0.2 + 0.6 * q()) / m * TAU, l = len * (k % 2 ? 0.62 : 1);
        out.push(...line(channel(q, [40, 42], [40 + Math.cos(an) * l, 42 + Math.sin(an) * l], 0.13, 5), (u) => lerp(0.8, 0.35, u), 1.4));
      }
      out.push(seg([39.8, 42], [40.2, 42], [2.6, 3.4, 1.6][f], 2));
    }
    if (f) for (const c of sparks) {
      if (f > c.life) continue;
      const at = (t) => [40 + Math.cos(c.an) * (c.from + c.v * t * 0.36), 43 + Math.sin(c.an) * (c.from + c.v * t * 0.36) * 1.05 + t * t * 0.45];
      out.push(seg(at(f), at(f - 0.35), 0.5, clamp((c.life - f) / 2 + 0.5) * 1.3));
    }
    return s.draw(out, {});
  } };
}

// ZEGAR POKUTY 48x48: cyferblat leżący jak aureola. Wskazówka szarpie się o jedną kreskę i cofa; po obręczy biegnie iskra.
const JERK = [0, 0, 0.55, 1.05, 0.9, 1.0, 0.5, 0.1];
function slowtime(mode) {
  const s = st(48, 48, mode), P = camera(24, 26, 0.74, 120);
  const on = (an, r) => P(Math.sin(an) * r, 0, -Math.cos(an) * r);  // an = 0 -> godzina 12 (dalej od widza)
  return { frames: 8, render(f) {
    const out = [], N = 48;
    for (let k = 0; k < N; k++) {
      const a = k / N * TAU, b = (k + 1) / N * TAU, near = 0.5 - 0.5 * Math.cos(a);
      const lag = (((a / TAU - f / 8) % 1) + 1) % 1, hot = lag > 0.76 ? (lag - 0.76) / 0.24 : 0;  // ogon iskry biegnącej po obręczy
      out.push(seg(on(a, 20), on(b, 20), lerp(0.62, 0.85, near) + hot * 0.45, 0.62 + hot * 1.2));
    }
    for (let k = 0; k < 12; k++) { const a = k / 12 * TAU, big = k % 3 === 0;
      out.push(seg(on(a, big ? 13.6 : 15.6), on(a, 16.6), big ? 0.85 : 0.6, big ? 1.5 : 0.7)); }
    const h = (-3 + JERK[f] * 0.12) / 12 * TAU, m = (1 + JERK[f]) / 12 * TAU;
    out.push(seg(on(h, 0), on(h, 8), 1.0, 1.7), seg(on(m, 0), on(m, 12.4), 0.72, 1.7), seg(on(0, 0), on(0, 0.2), 1.5, 2));
    const e = on(f / 8 * TAU, 20), q = rng(90 + f);  // czoło iskry
    for (let k = 0; k < 3; k++) { const an = q() * TAU; out.push(seg(e, [e[0] + Math.cos(an) * 3, e[1] + Math.sin(an) * 3], 0.45, 1.2)); }
    return s.draw(out, {});
  } };
}

// STRACH 48x48: trzy wykrzykniki z wyładowania nad głową, każdy drży w swoim rytmie; po kolei rozbłyskują.
const MARKS = [[24, 41, 25, 0, 1], [12.5, 40, 16, -0.42, 0.78], [35.5, 40, 16, 0.42, 0.78]];  // x, dół, wysokość, pochył, grubość
const SHAKE = [[0, 0], [1, 0], [-1, -1], [1, -1], [-1, 0], [0, -1]];
function fear(mode) {
  const s = st(48, 48, mode);
  return { frames: 6, render(f) {
    const out = [];
    MARKS.forEach(([x, y, h, tilt, g], k) => {
      const [dx, dy] = SHAKE[(f + k * 2) % 6], hot = f % 3 === k ? 1.9 : 1.15, c = Math.cos(tilt), n = Math.sin(tilt);
      const at = (u, v) => [x + dx + u * c + v * n, y + dy + u * n - v * c];
      const z = f % 2 ? 1 : -1, w = 1.75 * g;
      out.push(seg(at(-0.2, 0), at(0.2, 0), 1.75 * g, hot + 0.3));                          // kropka
      out.push(seg(at(z * 0.7 * g, h), at(-z * 1.3 * g, h * 0.68), w * 1.15, hot), seg(at(-z * 1.3 * g, h * 0.68), at(z * 1.2 * g, h * 0.55), w, hot),
        seg(at(z * 1.2 * g, h * 0.55), at(0, h * 0.27), w * 0.6, hot));                     // trzon: ząb pioruna zwężany ku dołowi
    });
    return s.draw(out, {});
  } };
}

// ŁUK 80x32, powielany w poziomie: rysuję 3 kopie, pack.py bierze środkową. Węzły pełzną w pętli, błysk biegnie w prawo.
function arc(mode) {
  const s = st(240, 32, mode), q = rng(2024);
  const X = [0, 4, 11, 20, 27, 36, 44, 50, 59, 67, 75, 80], n = X.length;
  const B = X.map((_, k) => ({ y: (k % 2 ? 1 : -1) * lerp(1.6, 5.2, q()), a: lerp(1.5, 3.8, q()), p: q() * TAU, w: lerp(0.5, 0.85, q()) }));
  const forks = [[2, 9, -8], [6, 10, 8], [9, 8, -7]];
  return { frames: 6, render(f) {
    const t = f / 6 * TAU, out = [], node = (k) => [X[k] + (k % (n - 1) ? 1.3 * Math.sin(t + B[k].p * 2) : 0),
      16 + (k % (n - 1) ? B[k].y + B[k].a * Math.sin(t + B[k].p) : 0)];
    const power = (x) => { const d = Math.abs(((x / 80 - f / 6) % 1 + 1.5) % 1 - 0.5); return 1.0 + 1.1 * Math.exp(-d * d * 60); };
    for (let c = -1; c < 4; c++) {
      const o = (p) => [p[0] + c * 80, p[1]];
      for (let k = 0; k < n - 1; k++) {
        const a = node(k), b = node(k + 1);
        for (let j = 0; j < 4; j++) { const u = [j / 4, (j + 1) / 4].map((v) => o([lerp(a[0], b[0], v), lerp(a[1], b[1], v)])), pw = power((u[0][0] + u[1][0]) / 2);
          out.push(seg(u[0], u[1], B[k].w * (0.75 + 0.25 * pw), pw)); }
      }
      forks.forEach(([k, dx, dy], j) => { if (f % 3 !== j) return;            // jedna odnoga naraz
        const a = node(k), e = [a[0] + dx, clamp(a[1] + dy, 5, 27)];
        out.push(...line([a, [lerp(a[0], e[0], 0.55), lerp(a[1], e[1], 0.35)], e].map(o), (u) => 0.5 - 0.12 * u, 0.95)); });
    }
    return s.draw(out, {});
  } };
}

export function make(kind) {
  const [k, mode] = kind.split('_');
  return { zap, slowtime, fear, arc }[k](mode);
}
