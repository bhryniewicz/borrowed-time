// Znak „osłabiony” nad głową: pęknięta tarcza w macie.
import { kit, M, THREE, rnd, lerp, cl, ease, rock, horn, plate } from '../_wspolne/kit.mjs';
export { REST } from './ruch.js';
export function build() { const { L, add } = kit(), c = [[.03, .22], [-.06, .08], [.07, -.06], [-.03, -.2]];
  add(plate([[-.33, .33], [-.04, .33], ...c, [.0, -.38], [-.2, -.22], [-.33, .02]], .1, .03), M.horn, [-.045, 0, 0], [0, -.35, .1]);
  add(plate([[.33, .33], [.33, .02], [.2, -.22], [.0, -.38], ...[...c].reverse(), [-.04, .33]], .1, .03), M.horn, [.05, -.02, 0], [0, .35, -.14]); return { L }; }
