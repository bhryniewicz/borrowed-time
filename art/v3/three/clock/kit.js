// Płótno → tekstura i metal / kamień z szumu (kopia z transitions/office.js z 23.12.2026 – tam pomocniki się zmieniają).
import * as THREE from 'three';
import { fbm, mapTex } from '../transitions/common.js';

const clamp01 = (x) => Math.max(0, Math.min(1, x));

export function canvas(w, h, draw) {
  const c = document.createElement('canvas');
  c.width = w;
  c.height = h;
  draw(c.getContext('2d'), w, h);
  return c;
}
export function ctex(c, srgb = true) {
  const t = new THREE.CanvasTexture(c);
  t.anisotropy = 8;
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  return t;
}

/** Żelazo / drewno z szumu. */
export function surfaces() {
  const S = 512,
    a = fbm(S, 3, 4, 7),
    b = fbm(S, 9, 8, 6),
    c = fbm(S, 17, 32, 4);
  const bump = mapTex(S, (i) => {
    const v = a[i] * 0.55 + b[i] * 0.25 + c[i] * 0.2;
    return [v, v, v];
  });
  const rough = mapTex(S, (i) => {
    const v = 0.36 + b[i] * 0.6;
    return [v, v, v];
  });
  const col = (base, rust, amt) =>
    mapTex(
      S,
      (i) => {
        const r = clamp01((b[i] - 0.52) * 7) * amt,
          m = 0.6 + a[i] * 0.75;
        return base.map((v, k) => (v * (1 - r) + rust[k] * r) * m);
      },
      true,
    );
  const std = (base, rep, o = {}) => {
    const { rust = 0.5, rustCol = [0.36, 0.13, 0.12], bumpScale = 4, ...rest } = o;
    const t = [col(base, rustCol, rust), bump.clone(), rough.clone()];
    t.forEach((x) => {
      x.repeat.set(...(Array.isArray(rep) ? rep : [rep, rep]));
      x.needsUpdate = true;
    });
    return new THREE.MeshStandardMaterial({
      map: t[0],
      bumpMap: t[1],
      bumpScale,
      roughnessMap: t[2],
      roughness: 1,
      metalness: 0.7,
      ...rest,
    });
  };
  return { std };
}
