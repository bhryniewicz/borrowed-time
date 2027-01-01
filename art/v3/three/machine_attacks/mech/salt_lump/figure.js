// Bryła soli z Pompy solnej: kanciasty blok z przyrośniętymi kryształami, koziołkuje (pełny obrót w pętli). small – odłamek.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export function build(t, i) { const { L, add, group } = kit(), big = t === 'big', a = -i / (big ? 6 : 4) * 2 * Math.PI;
  group([0, 0, 0], [.5, .35, a], big ? .6 : .27, () => { add(rock(3, .1, 1, true), M.salt, [0, 0, 0], [0, 0, .2]); add(rock(8, .1, 1, true), M.salt, [.72, .5, .2], [.4, .2, .9], .5); add(rock(5, .1, 1, true), M.salt, [-.62, -.62, .3], [.2, .7, .3], .44); });
  return { L }; }
