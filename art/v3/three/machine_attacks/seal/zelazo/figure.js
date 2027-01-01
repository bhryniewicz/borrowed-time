// Żelazo do piętnowania z Pieca oczyszczenia: pręt i rozgrzana głowica (koło z krzyżem) – leci głowicą naprzód.
import { Scena, T, RX, RY, RZ, walec, znak, toczony } from '../_bryly.js';
import { REST, N } from './ruch.js';
export { REST };
export function build(t, i) {
  const S = new Scena(), V = [RX(.35)];
  S.dodaj(walec(.085, 1.15), 1, RZ(Math.PI / 2), T(-.95, 0, 0), ...V);
  S.dodaj(toczony([[0, -.28], [.14, -.28], [.16, 0], [.14, .28], [0, .28]]), 2, RZ(Math.PI / 2), T(-1.55, 0, 0), ...V);
  S.dodaj(walec(.15, .22), 1, RZ(Math.PI / 2), T(-.36, 0, 0), ...V);
  znak(S, 3, .34, 0, .10, RZ(-Math.PI / 2), RY(.75), T(-.12, 0, 0), ...V);
  return { L: S.L, q: { heat: 1 + .25 * (i % 2), flick: i / N } };
}
