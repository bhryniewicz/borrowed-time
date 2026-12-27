// Moneta (wzór dla grup): ten sam rysunek co dotąd – krążek, rant, wybity znak firmy: czaszka z rogami i trzema zębami.
// `coin_s` – osobna, prostsza podmalówka na kadry ≤ 26 px (grubszy znak, bez rowka i nosa).
import { mirror } from '/kit.js';

const HEAD = mirror([[0, 0.22], [0.22, 0.23], [0.35, 0.29], [0.40, 0.44], [0.41, 0.64], [0.52, 0.56], [0.58, 0.36], [0.54, 0.14],
  [0.43, 0.02], [0.42, -0.18], [0.34, -0.29], [0.27, -0.33], [0.26, -0.58],
  [0.16, -0.60], [0.16, -0.42], [0.07, -0.42], [0.07, -0.60], [0, -0.60]]);
const EYE = [[0.09, -0.03], [0.14, 0.07], [0.31, 0.12], [0.32, -0.04], [0.24, -0.14], [0.12, -0.12]];
const NOSE = [[0, -0.11], [0.08, -0.29], [0, -0.25], [-0.08, -0.29]];
const flip = (p) => p.map(([x, y]) => [-x, y]).reverse();
const FACE = Array.from({ length: 13 }, (_, i) => [0.76 * i / 12, 0.02 + 0.26 * (1 - (i / 12) ** 2)]); // lekko wypukłe lico

export const ICONS = {
  coin(k) {
    k.turn([...FACE, [0.80, 0.02], [0.84, 0.13], [0.93, 0.14], [0.985, 0.06], [1, -0.05]], { ramp: 'gold', part: 1, rough: 0.4 });
    k.ring(0.785, 0.02, { ramp: 'gold', part: 1, tone: 0.3, pos: [0, 0, 0.03] });
    k.plate(HEAD, { ramp: 'dark', h: 0.2, bevel: 0.03, pos: [0, 0, 0.1], holes: [EYE, flip(EYE), NOSE] });
  },
  coin_s(k) {
    k.turn([[0, 0.26], [0.25, 0.24], [0.5, 0.16], [0.78, 0.0], [0.86, 0.14], [0.94, 0.12], [1, -0.05]], { ramp: 'gold', part: 1 });
    const big = (p) => p.map(([x, y]) => [x * 1.12, y * 1.12]);
    const eye = [[0.10, -0.10], [0.10, 0.12], [0.34, 0.14], [0.34, -0.10]];
    k.plate(big(HEAD), { ramp: 'ink', part: 1, h: 0.2, bevel: 0.02, pos: [0, 0, 0.1], holes: [eye, flip(eye)] });
  },
};
