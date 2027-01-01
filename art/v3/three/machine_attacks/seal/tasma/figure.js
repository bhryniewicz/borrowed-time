// Stan „niewrażliwa”: dwie papierowe taśmy z drukiem oplatają Maszynę na krzyż, na skrzyżowaniu pieczęć z laku. Widać tylko przód –
// końce giną za bryłą. Druk przesuwa się o jeden powtarzalny odcinek na pętlę.
import { Scena, T, RX, RZ, K, lak, znak, plytka, THREE } from '../_bryly.js';
import { REST, N, DRUK, ODCINEK, KRAJ } from './ruch.js';
export { REST };
const R = 1.98, H = .50, luk = (r, h, a, b, n) => new THREE.CylinderGeometry(r, r, h, n, 1, true, a, b - a);
export function build(t, i) {
  const S = new Scena(), u = i / N;
  for (const s of [1, -1]) {
    const V = [K(1, 1, .55), RX(.30), RZ(s * .25), T(0, -.1, s > 0 ? .12 : 0)];
    S.dodaj(luk(R, H, -KRAJ, KRAJ, 64), 1, ...V);
    const ile = Math.ceil(2 * KRAJ / ODCINEK) + 1;
    for (let k = 0; k < ile; k++) for (const [od, dl, wys] of DRUK) {
      const a = Math.max(-KRAJ, -KRAJ + (k - 1 + od + (s > 0 ? u : 1 - u)) * ODCINEK), b = Math.min(KRAJ, a + dl * ODCINEK), jest = a < KRAJ - .02 && -KRAJ + (k - 1 + od + dl + (s > 0 ? u : 1 - u)) * ODCINEK > -KRAJ + .02;
      S.dodaj(luk(R + .014, wys, a, Math.max(b, a + .001), 6), 3, K(jest ? 1 : 0), ...V);
    }
  }
  const P = [RX(Math.PI / 2 - .12), T(0, -.72, 1.75)];
  for (const s of [-1, 1]) S.dodaj(plytka(.24, .72, .04, .02, .01), 4, T(0, -.52, 0), RZ(s * .32), T(s * .05, -.72, 1.45));
  S.dodaj(lak(.50, .16, 2), 5, ...P); znak(S, 6, .235, .10, .038, ...P);
  return { L: S.L };
}
