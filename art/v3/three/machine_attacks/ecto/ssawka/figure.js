// Ssawka Separatora dusz: żeliwny kielich z gumową wargą na końcu węża; przy zassaniu warga się ugina, w środku ektoplazma.
import { rura, kula, cz, toczona } from '../bryly.js'; import { REST, N } from './ruch.js'; export { REST }; export const pose = () => ({});
export const build = (t, i) => { const s = Math.sin(i / N * Math.PI * 2), x = -.07 * s, r = .78 + .05 * s, TAU = Math.PI * 2;
  const pierscien = (X, R, g) => rura((u) => [X, R * Math.cos(u * TAU), R * Math.sin(u * TAU)], () => g, { ref: [1, 0, 0], tep: .001, nu: 48 });
  const L = [[toczona([[-.02, .01], [-.02, r - .1], [.02, r - .02], [-.18, r], [-.5, .5], [-.72, .31], [-.95, .29], [-.95, .01]]).translate(x, 0, 0), 1], [pierscien(x, r, .125), 2], [pierscien(-.74 + x, .33, .1), 3],
    [toczona([[.04, .01], [.04, r - .14], [0, r - .13]]).translate(x, 0, 0), 4], [kula(.34, [.06 + x, .04 * s, 0], [.85 + .25 * s, 1, 1]), 5]];
  return { L: L.map(([g, m], k) => cz(g.rotateY(-.42), m, k + 1)) }; };
