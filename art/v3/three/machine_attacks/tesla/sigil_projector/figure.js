import { scena, los, v, zygzak, luk, THREE, PRAD, RDZEN, PRZYGASZONY } from '../_kit/kit.js';
const PI = Math.PI;
function rysuj(t, i, K) {
  if (t === 'iskra') { const R = los(300 + i), y = 3 + 2 * Math.sin(i / 6 * 2 * PI);
    K.kula(v(0, y, 10), 9, PRAD, 1); K.kula(v(0, y, 30), 5, RDZEN, 1);
    for (let q = 0; q < 3; q++) { const d = q === 2 ? (i % 2 ? 1 : -1) : q ? 1 : -1, l = 15 + 11 * R(), e = q === 2 ? 2 : -4; K.prad(zygzak(v(d * 5, y - 2), v(d * l, e - 1), 4, 4.5, R), (u) => 4.4 - 1.5 * u, 1); } }
  if (t === 'obrecz') { const u = i / 6, r = 64 + 30 * Math.sin(Math.min(1, u * 1.3) * PI / 2), y = 4 + 40 * u * u * (3 - 2 * u), g = 7 * (1 - .4 * u), e = [-1.2 + .5 * u, 0, 0];
    const o = { mat: PRZYGASZONY, rdzen: .2 }; // ciszej niż uderzenia: jasny tylko cienki rdzeń
    if (i < 5) K.prad(luk(v(0, y), r, e), g, 1, o); else for (let q = 0; q < 6; q++) K.prad(luk(v(0, y), r, e, q * PI / 3, q * PI / 3 + (i === 5 ? .7 : .4), 8), g, q + 1, o); }
  if (t === 'tarcza') for (let k = 0; k < 3; k++) { const ph = (i / 8 + k) * 2 * PI / 3, n = v(Math.sin(.8) * Math.cos(ph), Math.sin(.8) * Math.sin(ph), Math.cos(.8)), q = new THREE.Quaternion().setFromUnitVectors(v(0, 0, 1), n);
    const P = Array.from({ length: 65 }, (_, j) => v(Math.cos(j / 64 * 2 * PI) * 70, Math.sin(j / 64 * 2 * PI) * 70).applyQuaternion(q)); K.rura(P, 4.2, PRZYGASZONY, k + 1);
    for (const s of [0, 1]) { const a = s * PI + ph / 2, p = v(Math.cos(a) * 70, Math.sin(a) * 70).applyQuaternion(q); K.kula(p, 7, PRAD, 10 + k * 2 + s); K.kula(v(p.x, p.y, p.z + 9), 3.6, RDZEN, 10 + k * 2 + s); } }
}
export const { REST, build } = scena(rysuj);
