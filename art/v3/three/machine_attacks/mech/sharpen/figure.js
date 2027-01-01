// Ostrzenie sąsiada: dwa ostrza krzyżują się, zsuwają po sobie i sypią opiłkami; na końcu znikają.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
const A = [70, 52, 38, 44, 50, 42, 36, 36, 36, 36], S = [.6, .9, 1.05, 1, 1, 1, 1, .9, .6, .25], X = [.55, .3, .0, .12, .24, .1, 0, 0, 0, 0];
const blade = () => plate([[-.12, -.55], [.12, -.55], [.13, .55], [0, .98], [-.13, .55]], .08, .04);
export function build(t, i) { const { L, add, group } = kit();
  [1, -1].forEach((s) => group([s * X[i], -.1, s * .12], [0, s * .25, s * A[i] / 57.3], S[i], () => { add(blade(), M.steel); add(new THREE.BoxGeometry(.52, .15, .26), M.bordo, [0, -.6, 0]); add(new THREE.CylinderGeometry(.08, .08, .34, 8), M.iron, [0, -.82, 0]); }));
  for (let k = 0; k < 8; k++) { const u = (i - 2 - (k % 3)) / 14, a = (30 + k * 17) / 57.3, v = 1.6 + 1.6 * rnd(k), on = u > 0; add(new THREE.OctahedronGeometry(1), M.steel, [Math.cos(a) * v * u * 1.6, .25 + Math.sin(a) * v * u - 5.5 * u * u, -.6], [0, 0, k + u * 9], [.13 * cl((10 - i) / 2), .05, .05], on); }
  return { L }; }
