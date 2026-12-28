// Ładunek mocy klasy (29.12.2026): zakapturzona postać z pustką zamiast twarzy – ten sam znak co dotąd, dokładniej:
// zaokrąglony kaptur z fałdami, zawinięty rąbek i narzuta na ramionach. Barwę (czarna tkanina) daje rampa w hood.json.
import * as THREE from 'three';
import { smooth, mirror } from '/kit.js';

const N = 160, R = 40;
const FACE = smooth(mirror([[0, 0.60], [0.22, 0.40], [0.41, 0.10], [0.43, -0.18], [0.28, -0.46], [0, -0.54]]), N);
const HOOD = smooth(mirror([[0, 1.06], [0.16, 0.92], [0.44, 0.62], [0.68, 0.28], [0.76, -0.06], [0.70, -0.42], [0.44, -0.68], [0, -0.74]]), N);

/** Siatka z funkcji (u, v ∈ 0…1) → [x, y, z]; `flip` – lico po drugiej stronie (musi patrzeć na widza). */
function skin(f, nu, nv, flip = false) {
  const pos = [], idx = [];
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) pos.push(...f(i / nu, j / nv));
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
    const a = j * (nu + 1) + i, b = a + nu + 1;
    if (flip) idx.push(a, a + 1, b, a + 1, b + 1, b);
    else idx.push(a, b, a + 1, a + 1, b, b + 1);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  g.computeVertexNormals();
  return g;
}

const fold = (a, k, sharp) => Math.pow(0.5 + 0.5 * Math.cos(a * k), sharp); // wąski grzbiet fałdy

export const ICONS = {
  hood(k) {
    // narzuta: od szyi w dół i na boki, fałdy zbiegają się pod brodą
    k.add(skin((u, v) => {
      const a = u * 2 - 1, w = 0.60 + 0.36 * Math.pow(v, 0.6);
      return [a * w, -0.44 - 0.62 * v - 0.22 * a * a * (1 - v),
        0.50 * Math.sqrt(Math.max(0, 1 - a * a * 0.96)) + 0.12 * v + 0.16 * fold(a * Math.PI, 4, 1.5) * v - 0.25];
    }, 200, 40), { ramp: 'grey', part: 2, tone: 0.8 });
    // kaptur: od rąbka do zarysu, najwyższy w połowie, z fałdami schodzącymi od czubka
    k.add(skin((u, v) => {
      const i = Math.min(FACE.length - 1, Math.round(u * (FACE.length - 1)));
      const [x0, y0] = FACE[i], [x1, y1] = HOOD[i];
      const x = x0 + (x1 - x0) * v, y = y0 + (y1 - y0) * v;
      const a = Math.atan2(x, y + 0.9);
      const z = 0.42 * Math.sqrt(Math.max(0, 1 - Math.pow(v, 2.2))) + 0.15 * fold(a, 14, 2) * Math.sin(Math.PI * v);
      return [x, y, z + 0.25];
    }, N, R, true), { ramp: 'grey', part: 1, tone: 0.72 });
    // pustka i zawinięty rąbek
    k.plate(FACE, { ramp: 'ink', part: 3, h: 0.02, bevel: 0, pos: [0, 0, 0.62] });
    k.tube(FACE.slice(0, -1), 0.062, { ramp: 'grey', part: 4, tone: 1.3, closed: true, pos: [0, 0, 0.70] });
  },
};
