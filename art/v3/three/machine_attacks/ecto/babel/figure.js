// Pęcherz ektoplazmy z kotła Destylatora: galaretowata kula z mniejszym pęcherzem i jednym jasnym jądrem.
import { kula, cz } from '../bryly.js'; import { REST, N } from './ruch.js'; export { REST }; export const pose = () => ({});
export const build = (t, i) => { const s = Math.sin(i / N * Math.PI * 2), c = Math.cos(i / N * Math.PI * 2);
  return { L: [[kula(.44, [0, 0, 0], [1 + .12 * s, 1 - .12 * s, 1]), 1], [kula(.2, [-.42 - .04 * s, .28 + .05 * c, .1]), 1], [kula(.11, [-.52, -.3 + .05 * s, 0]), 1], [kula(.12, [-.14, .15, .42], [1.3, .85, .4]), 2]].map(([g, m], k) => cz(g, m, k + 1)) }; };
