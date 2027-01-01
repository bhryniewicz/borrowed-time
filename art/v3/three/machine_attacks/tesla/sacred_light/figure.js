import { scena, v, luk, PRAD, RDZEN, PRZYGASZONY } from '../_kit/kit.js';
const PI = Math.PI;
function rysuj(t, i, K) {
  const f = i / 8;
  if (t === 'wiazka') {
    K.pret(v(-40, 0), v(136, 0), 5.2, 5.2, PRAD, 1); K.pret(v(-40, 0, 4), v(136, 0, 4), 3, 3, RDZEN, 1);
    for (const s of [0, 1]) { const P = []; for (let x = -40; x <= 136; x += 3) { const a = x / 64 * 2 * PI * (4 / 3) - f * PI + s * PI; P.push(v(x, Math.sin(a) * 9.5, Math.cos(a) * 12)); } K.rura(P, 3.3, PRAD, 2 + s); }
  }
  if (t === 'plamka') { const p = .5 + .5 * Math.sin(f * 2 * PI);
    K.kula(v(0, 0), 12 + 1.6 * p, PRAD, 1); K.kula(v(0, 0, 22), 7 + 1.4 * p, RDZEN, 1);
    K.rura(luk(v(0, 0), 19.5, [f * PI, 1.05, 0]), 2.9, PRAD, 2); }
}
export const { REST, build } = scena(rysuj);
