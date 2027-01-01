// Bryła soli rozpada się na stworze: krótki matowy obłok pyłu i kanciaste odłamki spadające na posadzkę.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export function build(t, i) { const { L, add } = kit(), u = (i + .7) / 16;
  for (let k = 0; k < 7; k++) { const a = k * 1.05 + .3, q = k ? .2 + .55 * ease((i + 1) / 4) * (.7 + .6 * rnd(k + 20)) : 0, s = (k ? [.4, .52, .44, .26, .12, 0, 0, 0] : [.5, .72, .5, 0, 0, 0, 0, 0])[i] * (.7 + .6 * rnd(k)); add(new THREE.IcosahedronGeometry(1, 2), M.dust, [Math.cos(a) * q, Math.sin(a) * q * .8 + i * .03, -.8], [0, 0, 0], s, s > 0); }
  for (let k = 0; k < 8; k++) { const a = (k * 360 / 8 + 20 * rnd(k)) / 57.3, v = 3.4 + 2.1 * rnd(k + 2), big = k % 3 === 0, x = Math.cos(a) * (.25 + v * u), y = Math.max(-1.7 + .2 * rnd(k), Math.sin(a) * (.25 + v * u * .8) + 1.9 * u - 15 * u * u), r = (rnd(k + 9) - .5) * 24 * u;
    add(rock(k, .12, 1, true), M.salt, [x, y, .2 + k * .02], [r + k, r, r], (big ? .25 : .14) * (.85 + .4 * rnd(k + 4)) * cl((8.4 - i) / 2.6)); }
  return { L }; }
