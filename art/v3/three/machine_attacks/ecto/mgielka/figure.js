// Smuga mgły z twarzą, wciągana do kielicha Kompresora: kłąb na przodzie, dwa pasma z tyłu, przy wlocie wyciąga się i znika.
import { rura, kula, cz } from '../bryly.js'; import { REST, N } from './ruch.js'; export { REST }; export const pose = () => ({});
const ss = (a, b, x) => { x = Math.max(0, Math.min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x); };
export const build = (t, i) => { const q = i / (N - 1), f = i / N * Math.PI * 4, s = (.35 + .65 * ss(0, .25, q)) * (1 - .46 * ss(.62, 1, q)), d = .8 + .75 * q, c = 1 / Math.sqrt(d);
  const P = (x, y, z) => [x * s * d, (y + .16 * Math.sin(f + x * 2.3) * Math.max(0, -x) * .8) * s * c, z * s], pas = (y0, dl, g, z) => rura((u) => P(.25 - dl * (1 - u), y0 * (1 - .5 * u) + .07 * Math.sin(f + y0 * 9), z), (u) => (.03 + g * u ** .8) * s * c, { nu: 36, tep: .16 });
  const L = [[pas(0, 2, .36, 0), 1], [pas(.3, 1.45, .2, -.1), 1], [pas(-.28, 1.7, .2, .05), 1], [kula(.46 * s, P(.15, .02, 0), [1.12 * Math.sqrt(d), c, .9]), 1], [kula(.25 * s, P(-.25, .3, .05)), 1],
    [kula(.085 * s, P(.3, .16, .44), [.95, 1.4, .4]), 2], [kula(.085 * s, P(.3, -.14, .44), [.95, 1.4, .4]), 2], [kula(.085 * s, P(.02, .01, .5), [1.5, 1.05, .4]), 2]];
  return { L: L.map(([g, m], k) => cz(g, m, k + 1)) }; };
