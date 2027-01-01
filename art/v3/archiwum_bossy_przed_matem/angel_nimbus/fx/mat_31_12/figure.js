// Matowa bryła anioła: ta sama figura i ruch co ../figure.js, tylko lotki bez zębów na brzegu i z zaokrąglonym szpicem i wąską nasadą, a strzępy szaty łagodniejsze.
import { build as build0, REST, POSE, pose, TAPES } from '../figure.js';
export { REST, POSE, pose, TAPES };
const STRZEPY = .3, SZER = { 9: 1.22, 10: 1.35 };
export function build(name, i) {
  const G = build0(name, i); G.tear = (G.tear ?? 1) * STRZEPY;
  for (const { pos: p, b } of G.L) { if (b[1] >= 166 && b[1] <= 172) {                 // smugi pod szatą: szersze płaty zamiast nitek (17 wierzchołków w przekroju)
      for (let k = 0; k < p.length; k += 51) for (let j = 0; j < 17; j++) if (j !== 8) for (let q = 0; q < 2; q++) p[k + j * 3 + q] = p[k + 24 + q] + (p[k + j * 3 + q] - p[k + 24 + q]) * 1.9; }
    if (b[0] !== 9 && b[0] !== 10) continue;
    const n = p.length / 18, tip = b[0] === 9 ? .13 : .30, W = SZER[b[0]];               // 6 wierzchołków w przekroju: brzeg, pół, grzbiet ×2, pół, brzeg
    for (let k = 0; k < n; k++) { const u = k / (n - 1), e = (u - 1 + tip) / tip, prof = e > 0 ? (e < .35 ? .62 : .62 * (1 - (e - .35) / .65)) : 1, E = Math.max(0, (u - .62) / .38);
      const r = Math.min(1, u / .4), want = Math.sqrt(Math.max(.002, 1 - E * E)) * (.30 + .70 * r * r * (3 - 2 * r)), f = Math.min(12, want / Math.max(prof, .03)) * W;
      for (const [edge, mid, c] of [[0, 1, 2], [5, 4, 3]]) { const E_ = (k * 6 + edge) * 3, M_ = (k * 6 + mid) * 3, C_ = (k * 6 + c) * 3;
        for (let q = 0; q < 3; q++) { const d = (p[M_ + q] - p[C_ + q]) * (q < 2 ? f : 1); p[M_ + q] = p[C_ + q] + d; p[E_ + q] = p[C_ + q] + 2 * d; } } } }
  return G; }
