// Stemple klasy `seal`. spada/odbity – ciężki żelazny stempel Generatora; urzad/urzad_odbity – kancelaryjny datownik Archiwum.
import { Scena, T, RX, RZ, K, toczony, walec, plytka } from '../_bryly.js';
import { POZY, REST } from './ruch.js';
export { REST };
export function build(t, i) {
  const S = new Scena(), p = POZY[t][i], gen = t[0] !== 'u', V = [RZ(p.obrot), T(0, p.y, 0), RX(.42)], G = (m) => gen ? [m] : [K(0), m], U = (m) => gen ? [K(0), m] : [m], d = (g, m, l) => S.dodaj(g, m, ...l, ...V);
  // ciężki: stopa z lakiem na brzegu, kołnierz, toczona rączka z gałką
  d(toczony([[0, 0], [.66, 0], [.70, .05], [.70, .12], [0, .12]]), 1, G(T(0, 0, 0)));
  d(toczony([[0, .1], [.74, .1], [.80, .17], [.80, .40], [.72, .50], [.40, .58], [.34, .70], [0, .70]]), 2, G(T()));
  d(toczony([[0, .68], [.36, .68], [.40, .74], [.40, .84], [.34, .90], [0, .90]]), 3, G(T()));
  d(toczony([[0, .88], [.22, .88], [.19, 1.1], [.24, 1.45], [.30, 1.62], [.40, 1.80], [.42, 1.98], [.34, 2.16], [.16, 2.26], [0, 2.28]]), 4, G(T()));
  // datownik: prostokątna stopka, rama i poprzeczna rączka
  d(plytka(.98, .12, .56, .04, .03), 1, U(T(0, .06, 0)));
  d(plytka(1.06, .30, .64, .06, .04), 2, U(T(0, .24, 0)));
  d(plytka(.15, .70, .22, .05, .04), 3, U(T(-.34, .68, 0))); d(plytka(.15, .70, .22, .05, .04), 3, U(T(.34, .68, 0)));
  d(walec(.20, 1.16), 4, [RZ(Math.PI / 2), ...U(T(0, 1.10, 0))]);
  return { L: S.L };
}
