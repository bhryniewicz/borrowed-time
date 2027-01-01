// Karta akt zabitego: karta (wyskakuje i dostaje czerwony odcisk), lot (obraca się w drodze do szuflady), szuflada (kartki nad kartoteką).
import { Scena, T, RX, RY, RZ, K, plytka, klocek, THREE } from '../_bryly.js';
import { REST, POZY } from './ruch.js';
export { REST };
export function build(t, i) {
  const S = new Scena(), p = POZY[t][i], V = [K(p.k ?? 1), RZ(p.rz || 0), RY(p.ry || 0), RX(p.rx || 0), T(0, p.y || 0, 0)], d = (g, m, ...l) => S.dodaj(g, m, ...l, ...V);
  d(plytka(1.14, 1.46, .05, .06, .015), 1); d(plytka(.46, .2, .05, .05, .015), 2, T(-.28, .80, 0));
  for (const s of [1, -1]) {                                                    // druk po obu stronach, żeby karta była czytelna w obrocie
    const z = s * .035; d(klocek(.36, .40, .012), 3, T(-.30, .36, z));
    for (const [x, y, w] of [[.24, .48, .42], [.24, .30, .42], [0, -.02, .86], [0, -.20, .86]]) d(klocek(w, .065, .012), 3, T(x, y, z));
    const O = [K(p.znak ? 1 : 0), RZ(-.25), T(.16, -.28, z * 1.5)]; d(new THREE.TorusGeometry(.33, .055, 8, 40), 4, K(1, 1, .3), ...O); d(klocek(.60, .10, .03), 4, ...O); d(klocek(.10, .60, .03), 4, ...O);
  }
  return { L: S.L };
}
