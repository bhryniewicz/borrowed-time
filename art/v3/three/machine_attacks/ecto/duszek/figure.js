// Duszek wyrwany z ciała: leci głową naprzód (+x) do zbiornika, ogon ciągnie się falą, na końcu maleje we wlocie.
import { rura, kula, cz } from '../bryly.js'; import { REST, N } from './ruch.js'; export { REST }; export const pose = () => ({});
const SK = [.55, .8, 1, 1, 1, .94, .72, .42], DL = [1.5, 1.35, 1.15, 1, 1, 1.05, 1.2, 1.35];
export const build = (t, i) => { const f = i / N * Math.PI * 2, s = SK[i], d = DL[i], fala = (x) => .2 * Math.sin(f + x * 1.9) * Math.max(0, -x) * .7;
  const P = (x, y, z) => [x * s * d, (y + fala(x)) * s / Math.sqrt(d), z * s], r = (u) => .035 + .6 * Math.sin(Math.min(1, u / .7) * Math.PI / 2) ** 1.5;
  const el = (R, x, y, z, k) => kula(R * s, P(x, y, z), k);
  const L = [[rura((u) => P(-2.1 + 2.75 * u, 0, 0), (u) => r(u) * s / Math.sqrt(d), { nu: 90, tep: .27 }), 1]];
  for (const k of [1, -1]) L.push([rura((u) => P(-.1 - .62 * u, k * (.42 + .42 * u - .2 * u * u) + .08 * Math.sin(f + k), .28), (u) => (.15 - .05 * u) * s, { nu: 20, tep: .3 }), 2]);
  L.push([el(.115, .2, .2, .56, [.9, 1.35, .5]), 3], [el(.105, .2, -.17, .56, [.9, 1.35, .5]), 3], [el(.12, -.12, .0, .6, [1.5, .95, .4]), 3]);
  return { L: L.map(([g, m], k) => cz(g, m, k + 1)) }; };
