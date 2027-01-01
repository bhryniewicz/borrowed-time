// Małe ostrze Młyna relikwii: sierp z bordowym okuciem, pełny obrót w pętli. sliver – trzy opiłki.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export const sickle = () => { const P = []; for (let k = 0; k <= 12; k++) { const a = (-30 + 200 * k / 12) / 57.3; P.push([Math.cos(a) * .6, Math.sin(a) * .6]); } for (let k = 12; k >= 0; k--) { const a = (-30 + 200 * k / 12) / 57.3, w = .30 * Math.sin(Math.PI * (k + .6) / 13.2) + .02; P.push([Math.cos(a) * (.6 - w) , Math.sin(a) * (.6 - w)]); } return plate(P, .1, .04); };
export function build(t, i) { const { L, add, group } = kit();
  const s = t === 'sliver', a = -i / (s ? 4 : 8) * 2 * Math.PI; group([0, 0, 0], [.3, .25, a], 1, () => { add(sickle(), M.steel, [0, 0, 0], [0, 0, 0], 1, !s); add(new THREE.BoxGeometry(.24, .4, .28), M.bordo, [.5, -.4, 0], [0, 0, -.5], 1, !s);
    for (let k = 0; k < 3; k++) add(new THREE.OctahedronGeometry(1), M.steel, [[-.32, .3, .05][k], [.1, .22, -.34][k], 0], [0, 0, k * 1.3], [.3, .1, .1], s); });
  return { L }; }
