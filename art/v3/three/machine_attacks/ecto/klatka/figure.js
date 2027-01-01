// Klatka rezonansu: trzy śliskie obręcze ektoplazmy wokół trzymanego stwora; zgrubienia płyną dookoła, z dołu zwisają krople.
import { rura, kula, cz, NIC } from '../bryly.js'; import { REST, N } from './ruch.js'; export { REST }; export const pose = () => ({});
const TAU = Math.PI * 2, OBR = [[.62, 1.5, 1, .2], [1.98, 1.68, -1, .18], [3.3, 1.42, 1, .165]], SPL = .3;   // wysokość, promień, kierunek, grubość
export const build = (t, i) => { const f = i / N * TAU, L = [], przod = t === 'przod'; let nr = 1;
  OBR.forEach(([y, R, d, g], k) => { const w = (a) => g * (1 + .24 * Math.sin(3 * a + d * f + k * 2)), yy = y + .035 * Math.sin(f + k * 2.1), prz = .05 * (k % 2 ? 1 : -1);
    const P = (a) => [R * Math.cos(a), yy + R * SPL * -Math.sin(a) + prz * R * Math.cos(a) * 2, R * Math.sin(a)];       // a 0…π = przód
    for (const pr of [true, false]) { const a0 = pr ? -.1 : Math.PI + .02, a1 = pr ? Math.PI + .1 : TAU - .02, A = (u) => a0 + (a1 - a0) * u, g2 = rura((u) => P(A(u)), (u) => w(A(u)) * (pr ? 1 : .86), { nu: 60, ref: [0, 1, 0], tep: .05 });
      if (pr !== przod) g2.translate(NIC, 0, 0); L.push(cz(g2, pr ? 1 : 2, nr++)); }
    for (const q of [0, 1]) { const a = (q ? 2.25 : .85) + k * .25, [x, yb, z] = P(a), s = ((i / N + k * .37 + q * .5) % 1), dl = .2 + .3 * s, gg = rura((u) => [x, yb - w(a) * .6 - dl * u, z + .06], (u) => .07 + .06 * u ** 3, { nu: 16, nv: 14, tep: .2 });
      if (!przod) gg.translate(NIC, 0, 0); L.push(cz(gg, 1, nr++)); }
    { const a = (d > 0 ? .5 : 2.6) + d * .28 * Math.sin(f + k), [x, yb, z] = P(a), b = kula(.085, [x, yb + .05, z + w(a) * .75], [2, .5, .5]); if (!przod) b.translate(NIC, 0, 0); L.push(cz(b, 3, nr++)); } });
  return { L }; };
