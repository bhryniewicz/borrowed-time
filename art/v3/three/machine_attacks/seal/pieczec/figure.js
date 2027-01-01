// Odcisk w laku na posadzce: rozlew (wypływa spod stempla), stoi (gotowy), mala (pieczątka na końcu wstęgi Rozdzielacza).
import { Scena, T, RX, RY, K, lak, znak, THREE } from '../_bryly.js';
import { POZY, REST, KROPLE } from './ruch.js';
export { REST };
export function build(t, i) {
  const S = new Scena(), p = POZY[t][i], V = [K(p.r, p.h, p.r), RY(p.obrot || 0), T(0, 0, 0), RX(.56)];
  S.dodaj(lak(1, .2), 1, ...V); znak(S, 2, .47, .13, .055, K(p.znak ? 1 : 0), ...V);
  for (const [f, d, r] of KROPLE) S.dodaj(new THREE.SphereGeometry(r, 20, 12), 1, K(p.krople, p.krople * .55, p.krople), T(Math.cos(f) * d * p.rzut, .03, Math.sin(f) * d * p.rzut), RX(.56));
  return { L: S.L };
}
