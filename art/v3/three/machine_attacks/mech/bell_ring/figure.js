// Brązowa obręcz idąca po posadzce od Dzwonnicy: 12 odcinków jednego pierścienia, z biegiem cieńsza, na końcu pęka i zapada się.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
const TILT = Math.asin(.5);
export function build(t, i) { const { L, add, group } = kit(), u = i / 9, R = 1.7 + 9.3 * (1 - (1 - u) ** 1.7), th = lerp(.30, .15, u), full = Math.PI * 2 / 12, gap = [0, 0, 0, 0, 0, .12, .28, .48, .66, .82][i];
  group([0, 0, 0], [TILT - Math.PI / 2, 0, 0], 1, () => { for (let k = 0; k < 12; k++) { const a = full * (1 - gap) + (gap ? 0 : .01); add(new THREE.TorusGeometry(R, th, 6, 10, a), M.bronze, [0, 0, 0], [0, 0, full * k + full * gap / 2], [1, 1, 1.3]); } });
  return { L }; }
