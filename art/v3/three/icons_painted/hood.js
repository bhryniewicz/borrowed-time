// Ładunek mocy klasy (29.12.2026): zakapturzona postać z pustką zamiast twarzy – ten sam znak co dotąd, dokładniej:
// zaokrąglony kaptur z fałdami, zawinięty rąbek i narzuta na ramionach. Barwę (czarna tkanina) daje rampa w hood.json.
import * as THREE from 'three';
import { smooth, mirror } from '/kit.js';

const N = 160, R = 40;
const FACE = smooth(mirror([[0, 0.50], [0.17, 0.37], [0.30, 0.14], [0.32, -0.12], [0.22, -0.36], [0, -0.46]]), N);
const HOOD = smooth(mirror([[0, 1.06], [0.10, 0.94], [0.34, 0.68], [0.56, 0.36], [0.63, 0.0], [0.58, -0.38], [0.34, -0.60], [0, -0.66]]), N);

/** Siatka z funkcji (u, v ∈ 0…1) → [x, y, z]. */
function skin(f, nu, nv) {
  const pos = [], idx = [];
  for (let j = 0; j <= nv; j++) for (let i = 0; i <= nu; i++) pos.push(...f(i / nu, j / nv));
  for (let j = 0; j < nv; j++) for (let i = 0; i < nu; i++) {
    const a = j * (nu + 1) + i, b = a + nu + 1;
    idx.push(a, b, a + 1, a + 1, b, b + 1);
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
      const a = (u * 2 - 1), w = 0.36 + 0.60 * Math.pow(v, 0.55);
      return [a * w, -0.42 - 0.64 * v + 0.10 * (1 - a * a) * v - 0.12 * a * a * (1 - v),
        0.42 * Math.sqrt(Math.max(0, 1 - a * a * 0.96)) + 0.16 * v + 0.10 * fold(a * Math.PI, 5, 2) * v - 0.25];
    }, 200, 40), { ramp: 'grey', part: 2, tone: 0.9 });
    // kaptur: od rąbka do zarysu, najwyższy w połowie, z fałdami schodzącymi od czubka
    k.add(skin((u, v) => {
      const i = Math.min(FACE.length - 1, Math.round(u * (FACE.length - 1)));
      const [x0, y0] = FACE[i], [x1, y1] = HOOD[i];
      const x = x0 + (x1 - x0) * v, y = y0 + (y1 - y0) * v;
      const a = Math.atan2(x, y + 0.9);
      const z = 0.42 * Math.sqrt(Math.max(0, 1 - Math.pow(v, 2.2))) + 0.10 * fold(a, 11, 3) * Math.sin(Math.PI * v);
      return [x, y, z + 0.25];
    }, N, R), { ramp: 'grey', part: 1 });
    // pustka i zawinięty rąbek
    k.plate(FACE, { ramp: 'ink', part: 3, h: 0.02, bevel: 0, pos: [0, 0, 0.62] });
    k.tube(FACE.slice(0, -1), 0.055, { ramp: 'grey', part: 4, tone: 1.25, closed: true, pos: [0, 0, 0.70] });
  },
};
