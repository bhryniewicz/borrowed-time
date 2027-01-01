// Serce dzwonu na trzonku: wychyla się spod klosza jak wahadło i wygasa. Kotwica = zawias.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
const A = [-20, 42, 58, 30, -24, -44, -18, 20, 26, 6], S = [.7, 1, 1, 1, 1, 1, 1, 1, .85, .5];
export function build(t, i) { const { L, add, group } = kit();
  group([0, 0, 0], [0, 0, A[i] / 57.3], S[i] * 1.2, () => { add(new THREE.CylinderGeometry(.09, .12, 1.0, 8), M.iron, [0, -.5, 0]); add(new THREE.SphereGeometry(.34, 16, 12), M.bronze, [0, -1.12, 0], [0, 0, 0], [1, 1.12, 1]); add(new THREE.CylinderGeometry(.24, .2, .12, 12), M.bronze, [0, -.74, .0]); add(new THREE.CylinderGeometry(.13, .09, .2, 8), M.bronze, [0, -1.53, 0]); });
  return { L }; }
