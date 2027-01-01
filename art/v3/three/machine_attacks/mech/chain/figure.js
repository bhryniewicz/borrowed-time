// Ogniwo łańcucha: 0 – płasko, 1 – bokiem. Łańcuch składa z nich scripts/ui/machine_attacks/horn_crusher.gd.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export function build(t, i) { const { L, add } = kit(); add(new THREE.TorusGeometry(.23, .095, 6, 14), M.steel, [0, 0, 0], [i ? 1.25 : .2, 0, 0], [1.45, .95, 1]); return { L }; }
