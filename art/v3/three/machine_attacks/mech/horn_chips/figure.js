// Odpryski rogów po zwarciu szczęk: cztery kawałki rogu i okruchy kości na własnych torach.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export function build(t, i) { const { L, add } = kit(), u = (i + .6) / 16, left = cl((8 - i) / 3.2);
  for (let k = 0; k < 10; k++) { const big = k < 4, a = (big ? [38, 152, 80, 205][k] : 15 + k * 47) / 57.3, v = (big ? 4.6 : 5.6) + rnd(k) * 1.6, x = Math.cos(a) * (.3 + v * u * (1 - u * .9)), y = Math.sin(a) * (.3 + v * u) + 1.1 * u - 11 * u * u, r = (rnd(k + 9) - .5) * 26 * u + k * 1.7;
    const s = Math.min(1, left * 1.2); big ? add(horn(.95, .2, .9 + .3 * rnd(k)), M.horn, [x, y, k * .05], [.4, .3 * k, r], s) : add(rock(k, .3, 0), k % 3 ? M.horn : M.steel, [x, y, .2], [r, r, r], (.1 + .05 * rnd(k + 3)) * s); }
  return { L }; }
