// Kopczyk soli na posadzce: 3 klatki narasta, stoi, na końcu się rozsypuje na płasko.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export function build(t, i) { const { L, add } = kit(), g = [.55, .8, 1.08, 1, 1, 1, 1, 1, 1, .85, .7, .55][i], w = [.55, .85, 1, 1, 1, 1, 1, 1, 1, 1.02, .9, .6][i];
  const c = new THREE.ConeGeometry(.86, .62, 9, 2), p = c.attributes.position; for (let k = 0; k < p.count; k++) if (p.getY(k) < .3) p.setX(k, p.getX(k) * (1 + .18 * Math.sin(Math.round(p.getX(k) * 9) + Math.round(p.getZ(k) * 9))));
  add(c, M.salt, [0, .27 * g, 0], [.25, .3, 0], [w, g, .6]);
  [[-.78, .06, .15], [.72, .05, .18], [.3, .08, .13]].forEach(([x, y, s], k) => add(rock(k, .12, 1, true), M.salt, [x * (.6 + .4 * w), y, .7], [k, k * 2, k], s * cl(g * 1.6)));
  return { L }; }
