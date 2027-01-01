import { scena, v, PRAD, RDZEN } from '../_kit/kit.js';
const PI = Math.PI;
function rysuj(t, i, K) {
  const f = i / 8;
  if (t === 'wiazka') {
    K.pret(v(-40, 0), v(136, 0), 7.4, 7.4, PRAD, 1); K.pret(v(-40, 0, 8), v(136, 0, 8), 4.2, 4.2, RDZEN, 1);
    const P = []; for (let x = -40; x <= 136; x += 3) { const a = (x / 96 - f) * 2 * PI; P.push(v(x, Math.sin(a) * 10.5, Math.cos(a) * 20)); } K.rura(P, 3.1, PRAD, 2);
  }
  if (t === 'plamka') { const p = .5 + .5 * Math.sin(f * 2 * PI);
    K.kula(v(0, 0), 12 + 1.6 * p, PRAD, 1); K.kula(v(0, 0, 22), 7 + 1.4 * p, RDZEN, 1);
    for (let q = 0; q < 6; q++) { const a = (q + f) * PI / 3, l = 17 + 2 * p; K.pret(v(Math.cos(a) * 8, Math.sin(a) * 8, -4), v(Math.cos(a) * l, Math.sin(a) * l, -4), 6.5, 2.2, PRAD, 1); } }
}
export const { REST, build } = scena(rysuj);
