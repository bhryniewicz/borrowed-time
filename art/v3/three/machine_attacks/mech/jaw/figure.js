// Żelazne szczęki na łańcuchu (Kruszarka rogów), lecą w prawo. Klatki: 0 rozwarte, 1 w pół, 2 zwarte z rozpędu, 3 zwarte, 4 uchylone (powrót).
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
const OPEN = [58, 30, -3, 0, 20], R = .82;
export function build(t, i) { const { L, add, group } = kit(), o = OPEN[i] / 57.3;
  const arc = new THREE.TorusGeometry(R, .17, 4, 14, Math.PI * .93);
  group([.1, 0, 0], [.28, -.3, 0], 1, () => { [1, -1].forEach((s) => group([-R, 0, 0], [0, 0, s * o], 1, () => group([R, 0, 0], [s < 0 ? Math.PI : 0, 0, 0], 1, () => {
      add(arc, M.steel, [0, 0, 0], [0, 0, Math.PI * .07], [1, 1, 1.5]);
      [28, 62, 96, 130].forEach((a) => { const r = a / 57.3; add(new THREE.ConeGeometry(.15, .42, 5), M.horn, [Math.cos(r) * (R - .3), Math.sin(r) * (R - .3), 0], [0, 0, r + Math.PI / 2]); });
      add(new THREE.BoxGeometry(.3, .5, .62), M.bordo, [Math.cos(1.95) * R, Math.sin(1.95) * R, 0], [0, 0, 1.95]); })));
    add(new THREE.CylinderGeometry(.27, .27, .8, 10), M.iron, [-R, 0, 0], [Math.PI / 2, 0, 0]);
    add(new THREE.TorusGeometry(.2, .085, 6, 12), M.iron, [-R - .42, 0, 0], [0, 0, 0]); });
  return { L }; }
