// Sylwetka demona (canvas 2D → tekstura): R = ciało, G = oczy i paszcza, B = światło krawędzi. Układ 192×184 px naczynia.
import * as THREE from 'three';

export const W = 192, H = 184;
const K = 6;
const TAU = Math.PI * 2;

function poly(c, pts) { c.beginPath(); pts.forEach(([x, y], i) => (i ? c.lineTo(x, y) : c.moveTo(x, y))); c.closePath(); c.fill(); }
function blob(c, pts) { // gładka zamknięta krzywa przez środki odcinków
  const n = pts.length, m = (i) => { const a = pts[i % n], b = pts[(i + 1) % n]; return [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2]; };
  c.beginPath(); c.moveTo(...m(0)); for (let i = 1; i <= n; i++) c.quadraticCurveTo(...pts[i % n], ...m(i)); c.fill();
}
function horn(c, s, rage) { // lira: w bok, potem ostro w górę
  const L = 1 + 0.35 * rage, N = 24, a = [], b = [];
  for (let i = 0; i <= N; i++) {
    const t = i / N, x = s * (0.3 + 0.62 * Math.sin(t * 1.75) - 0.16 * t * t), y = -0.3 - (0.16 * t + 1.0 * t ** 1.9) * L, w = 0.2 * (1 - t) ** 0.8 + 0.012;
    const dx = s * (0.62 * 1.75 * Math.cos(t * 1.75) - 0.32 * t), dy = -(0.16 + 1.9 * t ** 0.9) * L, m = Math.hypot(dx, dy) || 1;
    a.push([x - (dy / m) * w, y + (dx / m) * w]); b.unshift([x + (dy / m) * w, y - (dx / m) * w]);
  }
  poly(c, [...a, ...b]);
}
function head(c, rage) {
  horn(c, -1, rage); horn(c, 1, rage);
  const half = [[0.0, -0.5], [0.16, -0.62], [0.24, -0.46], [0.42, -0.42], [0.5, -0.16], [0.74, -0.24], [0.5, 0.08], [0.42, 0.3], [0.24, 0.56], [0.1, 0.74]];
  poly(c, [...half, [0, 0.8], ...half.slice().reverse().map(([x, y]) => [-x, y])]);
}
function face(c, rage, eye) {
  for (const s of [-1, 1]) { // skośne szparki; im wścieklejszy, tym większe
    const h = 0.055 + 0.05 * rage; c.globalAlpha = eye;
    poly(c, [[s * 0.07, 0.07], [s * 0.2, 0.01 - h * 0.6], [s * 0.38, -0.12 - h], [s * 0.34, 0.03 + h * 0.5], [s * 0.18, 0.09 + h * 0.4]]);
  }
  if (rage > 0.45) { // zębata paszcza
    const g = (rage - 0.45) / 0.55, n = 7, top = [], bot = [];
    for (let i = 0; i <= n; i++) { const x = -0.27 + (0.54 * i) / n, k = 1 - (x / 0.3) ** 2; top.push([x, 0.3 + (i % 2 ? 0.07 : 0) - 0.05 * (1 - k)]); bot.unshift([x, 0.34 + 0.24 * g * k - (i % 2 ? 0 : 0.07)]); }
    c.globalAlpha = eye * 0.95; poly(c, [...top, ...bot]);
  }
  c.globalAlpha = 1;
}
/** dłoń wnętrzem do widza: środek x,y, promień r, obrót, rozcapierzenie */
function hand(c, x, y, r, rot, curl = 0) {
  c.save(); c.translate(x, y); c.rotate(rot); c.scale(r, r);
  blob(c, [[-0.5, 0.45], [-0.55, -0.05], [-0.4, -0.5], [0, -0.58], [0.42, -0.5], [0.55, 0], [0.45, 0.5], [0, 0.62]]);
  const F = [[-0.42, -0.35, -0.62, 1.05], [-0.14, -0.5, -0.2, 1.28], [0.17, -0.48, 0.16, 1.24], [0.42, -0.32, 0.55, 1.02], [-0.48, 0.2, -1.45, 0.9]];
  for (const [fx, fy, a, l] of F) { // dwa człony + szpon zagięty do środka
    const d = (k) => [Math.sin(k), -Math.cos(k)], a1 = a * 1.15, a2 = a * (0.75 - curl * 0.5), a3 = a * 0.2 + (a < 0 ? 0.25 : -0.25);
    const p1 = [fx + d(a1)[0] * l * 0.48, fy + d(a1)[1] * l * 0.48], p2 = [p1[0] + d(a2)[0] * l * 0.36, p1[1] + d(a2)[1] * l * 0.36], p3 = [p2[0] + d(a3)[0] * l * 0.5, p2[1] + d(a3)[1] * l * 0.5];
    c.lineCap = 'round'; c.lineJoin = 'round'; c.lineWidth = 0.33; c.beginPath(); c.moveTo(fx, fy); c.lineTo(...p1); c.stroke();
    c.lineWidth = 0.26; c.beginPath(); c.moveTo(...p1); c.lineTo(...p2); c.stroke();
    const n = [-(p3[1] - p2[1]), p3[0] - p2[0]], m = Math.hypot(...n); poly(c, [[p2[0] + (n[0] / m) * 0.16, p2[1] + (n[1] / m) * 0.16], p3, [p2[0] - (n[0] / m) * 0.16, p2[1] - (n[1] / m) * 0.16]]);
  }
  c.restore();
}
function arm(c, from, to, w0, w1) { // gruby łokieć poniżej linii bark–dłoń
  const m = [(from[0] + to[0]) / 2 + (to[0] - from[0]) * 0.25, Math.max(from[1], to[1]) + w0 * 1.2]; const n = 20;
  for (let i = 0; i <= n; i++) { const t = i / n, u = 1 - t, x = u * u * from[0] + 2 * u * t * m[0] + t * t * to[0], y = u * u * from[1] + 2 * u * t * m[1] + t * t * to[1]; c.beginPath(); c.arc(x, y, w0 + (w1 - w0) * t, 0, TAU); c.fill(); }
}
function canvas() { const q = document.createElement('canvas'); q.width = W * K; q.height = H * K; const c = q.getContext('2d'); c.setTransform(K, 0, 0, K, 0, 0); return [q, c]; }
const inked = (c) => { c.fillStyle = '#fff'; c.strokeStyle = '#fff'; };

/** o = {x, y, s: szerokość głowy/2, rage 0–1, eye, tilt, shoulders, hands: [[x, y, r, rot]], crouch} → {body, eyes, out} */
export function demon(o) {
  const [q, c] = canvas(), [e, ce] = canvas(), [u, cu] = canvas(); inked(c); inked(ce); inked(cu);
  const s = o.s, hx = o.x, hy = o.y, sh = o.shoulders ?? 1.05;
  // tułów: kaptury barków, wąska talia, dół niknie we mgle; ręce bez podanej dłoni wiszą z prześwitem przy boku
  const y0 = hy + s * 0.62, L = [[0, -0.35], [0.45, -0.3], [0.8, -0.3], [1.25, -0.5], [1.62, -0.25], [1.78, 0.25], [1.5, 0.75], [1.12, 1.0], [0.95, 1.7], [0.72, 2.5], [0.9, 3.4], [1.1, 5.4]];
  blob(c, [...L, ...L.slice().reverse().map(([x, y]) => [-x, y])].map(([x, y]) => [hx + x * s * sh, y0 + y * s]));
  for (const g of [-1, 1]) for (const [x, y, l, w] of [[1.7, -0.1, 0.62, 0.5], [1.45, -0.35, 0.55, 1.1], [1.05, -0.38, 0.42, 1.5], [1.82, 0.3, 0.5, 0.1]]) { // kolce sierści na barkach
    const X = hx + g * x * s * sh, Y = y0 + y * s, dx = g * Math.cos(w) * l * s, dy = -Math.sin(w) * l * s; poly(c, [[X - dy * 0.55, Y + dx * 0.55], [X + dx, Y + dy], [X + dy * 0.55, Y - dx * 0.55]]); }
  for (const g of [-1, 1]) if (!(o.hands || []).some(([x]) => Math.sign(x - hx) === g)) {
    const A = [hx + g * 1.5 * s * sh, y0 + 0.3 * s], B = [hx + g * 2.05 * s * sh, y0 + 1.5 * s], C = [hx + g * 1.62 * s * sh, y0 + 2.6 * s];
    for (let i = 0; i <= 24; i++) { const t = i / 24, u = 1 - t, x = u * u * A[0] + 2 * u * t * B[0] + t * t * C[0], y = u * u * A[1] + 2 * u * t * B[1] + t * t * C[1]; c.beginPath(); c.arc(x, y, s * (0.42 - 0.2 * t), 0, TAU); c.fill(); }
    hand(c, C[0], C[1] + s * 0.2, s * 0.44, Math.PI - g * 0.15, 0.5);
  }
  for (const [x, y, r, rot, out] of o.hands || []) { const side = Math.sign(x - hx); arm(c, [hx + side * s * 1.4 * sh, y0 + s * 0.25], [x - Math.sin(rot) * r * 0.5, y + r * 0.6], s * 0.42, r * 0.36); hand(c, x, y, r, rot, o.rage * 0.4); if (out) hand(cu, x, y, r, rot, o.rage * 0.4); }
  for (const [cc, f] of [[c, () => head(c, o.rage)], [ce, () => face(ce, o.rage, o.eye)]]) { cc.save(); cc.translate(hx, hy); cc.rotate(o.tilt || 0); cc.scale(s, s); f(); cc.restore(); }
  return [q, e, u].map((v) => { const t = new THREE.CanvasTexture(v); t.minFilter = THREE.LinearFilter; t.generateMipmaps = false; return t; });
}
