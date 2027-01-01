import { scena, los, v, luk, THREE, PRAD, RDZEN, PRZYGASZONY, STAL, TARCZA, CZERN } from '../_kit/kit.js';
const PI = Math.PI, PL = .36, pod = (a, r, z = 0) => v(Math.cos(a) * r, Math.sin(a) * r * PL, -Math.sin(a) * r * .9 + z);
function rysuj(t, i, K) {
  if (t === 'pole') { const u = (i + 1) / 14, r = 34 + 146 * (1 - (1 - u) ** 2), g = i < 2 ? 4 + i : 6.2 - 3.4 * u, kr = Math.floor(i / 2) * PI / 24;   // skok co 2 klatki
    const czesc = u < .7 ? 1 : 1 - (u - .7) / .3 * .75;
    for (let q = 0; q < 12; q++) { const a = PI / 2 - q * PI / 6 - kr, d = q % 3 ? 8 : 15; K.prad([pod(a, r - d * .9), pod(a, r + 2)], g * (q % 3 ? .85 : 1.15), q + 1);
      const w = PI / 6 * czesc; K.rura(Array.from({ length: 7 }, (_, j) => pod(a - w / 2 + w * j / 6, r + 1, -6)), g * .62, PRZYGASZONY, u < .7 ? 20 : 20 + q); } }
  if (t.startsWith('ogniwa')) { const tyl = t.endsWith('tyl'), zam = Math.min(1, (i + 1) / 3), R = los(50 + i), zan = i > 7 ? (i - 7) / 3 : 0, n = 5;
    for (let q = 0; q < n; q++) { const s = (q + .5) / n * 2 - 1; if (Math.abs(s) < 1 - zam - .05 || (zan && (q + i) % 2)) continue;           // domyka się od boków ku środkowi
      const a = (tyl ? 1 : -1) * (PI / 2) + s * 1.28 * (tyl ? -1 : 1), p = v(Math.cos(a) * 30, Math.sin(a) * 9 + (i > 2 && i < 8 ? (R() - .5) * 2.4 : 0)), g = 3.3 * (1 - zan * .4), b = Math.atan2(Math.cos(a) * 9, -Math.sin(a) * 30);
      const e = Array.from({ length: 21 }, (_, j) => { const w = j / 20 * 2 * PI, x = Math.cos(w) * 8.2, y = Math.sin(w) * (q % 2 ? 2 : 5.6); return v(p.x + x * Math.cos(b) - y * Math.sin(b), p.y + x * Math.sin(b) + y * Math.cos(b), q % 2 ? 6 : 0); });
      K.rura(e, g, tyl ? PRZYGASZONY : PRAD, q + 1); if (q % 2) K.pret(v(e[0].x, e[0].y, 14), v(e[10].x, e[10].y, 14), 1.5, 1.5, tyl ? PRAD : RDZEN, q + 1); } }
  if (t === 'znak') { const c = v(0, 14); K.bryla(new THREE.CylinderGeometry(9, 9, 4, 32).rotateX(PI / 2).translate(0, 14, 0), TARCZA, 1); K.rura(luk(v(0, 14, 3), 11.2, [0, 0, 0]), 2.7, PRAD, 2);
    K.pret(v(0, 14, 8), v(0, 20, 8), 1.1, 1.1, CZERN, 1); K.pret(v(0, 14, 8), v(4.6, 12, 8), 1.1, 1.1, CZERN, 1); K.kula(v(0, 14, 8), 1.4, CZERN, 1); }
}
export const { REST, build } = scena(rysuj);
