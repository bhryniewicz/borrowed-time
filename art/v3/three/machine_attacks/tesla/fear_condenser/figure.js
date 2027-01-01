import { scena, los, v, zygzak, luk, PRAD } from '../_kit/kit.js';
const PI = Math.PI;
function rysuj(t, i, K) {
  if (t.startsWith('luk')) {
    const z = { a: 11, b: 27, c: 43 }[t.slice(4)], R = los(z * 100 + [0, 0, 1, 1, 2][i]), r = [5, 7.2, 6, 4.8, 4][i], P = zygzak(v(0, 0), v(228, 0), 10, 23, R);
    if (i < 3) { K.prad(P, (u) => r * (1.1 - .25 * u), 1);                                    // lider, pełny łuk, drugi przeskok
      if (i) for (const j of i === 1 ? [2, 5] : [4]) { const s = P[j].y > 0 ? 1 : -1, a = P[j], b = v(a.x + 17, a.y + s * 5), c = v(a.x + 27, a.y + s * (i === 1 ? 14 : 8)); c.y = Math.max(-29, Math.min(29, c.y)); K.prad([a, b, c], (u) => r * (.72 - .4 * u), 1); }
    } else { const cz = i === 3 ? [[0, 2], [3, 5], [6, 8]] : [[1, 2], [5, 6]]; cz.forEach(([a, b], k) => K.prad(P.slice(a, b + 1), (u) => r * (.55 + .45 * Math.sin(u * PI)), k + 1)); }
  }
  if (t === 'pierscien') [0, 1].forEach((k) => { const u = (i - k * 1.3) / 4.6; if (u < 0 || u > 1) return; const R = 12 + 46 * Math.sqrt(u), g = 6.2 * (1 - u) + 2.4, e = [-1.16, 0, 0];
    const c = v(0, k ? -12 : 10, k * -4);
    if (u < .7) K.prad(luk(c, R, e), g, k + 1); else for (let q = 0; q < 5; q++) K.prad(luk(c, R, e, q * 1.257 + k, q * 1.257 + k + .6, 8), g, k * 5 + q + 1); });
  if (t === 'trafienie') {
    const R = los(7), n = 7;
    if (i < 4) { const len = [17, 36, 40, 42][i], od = [0, 0, 14, 28][i], r = [8, 7, 5, 3.6][i];
      if (i < 3) { K.kula(v(0, 0, 10), [13, 15, 8][i], PRAD, 1); K.kula(v(0, 0, 30), [8, 9, 4][i], 2, 1); }
      for (let q = 0; q < n; q++) { const a = q / n * 2 * PI + .3 + (R() - .5) * .5, l = len * (.72 + .28 * R()), s = (x) => v(Math.cos(a) * x, Math.sin(a) * x), m = s((od + l) / 2), w = (q % 2 ? 1 : -1) * 4; m.x -= Math.sin(a) * w; m.y += Math.cos(a) * w;
        K.prad([s(od), m, s(l)], (u) => r * (1 - .72 * u), i < 3 ? 1 : q + 1); } }
    if (i >= 2) { const Q = los(91), s = (i - 1) / 16;                                         // iskry: rzut i spadanie na posadzkę (68 px niżej)
      for (let q = 0; q < 7; q++) { const vx = (Q() - .5) * 190, vy = 60 + Q() * 130, g = 900; let x = Math.cos(q * 2.4) * 20 + vx * s, y = Math.sin(q * 2.4) * 16 + vy * s - g * s * s / 2, dx = vx, dy = vy - g * s; const t0 = (vy + Math.sqrt(vy * vy + 2 * g * 66)) / g;
        if (s > t0) { const w = s - t0; y = Math.max(-67, -66 + 60 * w - g * w * w / 2); dy = 20; }
        const l = Math.hypot(dx, dy) || 1, k = 5.2 * (1 - .42 * s / .5), h = 3 + 4 * Math.min(1, l / 300); if (Math.abs(x) > 54) x = Math.sign(x) * 54; K.prad([v(x - dx / l * h, y - dy / l * h), v(x + dx / l * h, y + dy / l * h)], (u) => k * (.55 + .45 * u), 20 + q, { rdzen: .4 }); } }
  }
}
export const { REST, build } = scena(rysuj);
