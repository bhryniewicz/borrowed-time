// Kamyki podskakujące przy stopach, gdy przechodzi obręcz dzwonu.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export function build(t, i) { const { L, add } = kit();
  for (let k = 0; k < 7; k++) { const x0 = -1.05 + k * .35, T = .30 + .16 * rnd(k), u = cl(((i + .5) / 16 - .02 * k * .5) / T), h = .6 + .55 * rnd(k + 4), x = x0 * (1 + .25 * u), y = .08 + 4 * h * u * (1 - u), z = rnd(k + 2), out = cl((8 - i) / 2.2);
    add(rock(k, .22, 1), k === 3 ? M.bronze : M.stone, [x, y - z * .12, z], [u * 5, k, u * 7 * (k % 2 ? 1 : -1)], (.11 + .09 * rnd(k + 7)) * out); }
  return { L }; }
