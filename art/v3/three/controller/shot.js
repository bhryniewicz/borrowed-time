// Wspólny „aparat” wizyty kontrolera: światło z góry-lewej + kopuła + czerwień alarmu, cień na niewidocznym tle,
// średnia z podpróbek → PNG z alfą (kolor przemnożony).
import * as THREE from 'three';
import { PAL, W, H, FOV, CAM_Z, rng, envFrom, makeRenderer, accumulate } from '../transitions/common.js';

export const SHUTTER = 0.6;

export function studio({ w = W, h = H, key = 3.4, dome = 1.7, exposure = 0.95, shadowZ = -1.1, shadow = 0.6, ortho = 0 }) {
  const renderer = makeRenderer(w, h);
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMappingExposure = exposure;
  const scene = new THREE.Scene();
  const cam = ortho ? new THREE.OrthographicCamera(-ortho * w / h, ortho * w / h, ortho, -ortho, 0.1, 100)
    : new THREE.PerspectiveCamera(FOV, W / H, 0.2, 300);
  cam.position.set(0, 0, CAM_Z);
  scene.environment = envFrom(renderer, 0x0a080c, [[0xe8d8d0, 5, [-9, 11, 10], 8, 5], [PAL.alarm, 3.4, [14, -6, 7], 7, 8],
    [0x8f86a8, 3, [10, 12, 4], 6, 4]]);
  scene.environmentIntensity = 0.45;
  const mk = (c, i) => { const l = new THREE.DirectionalLight(c, i); l.castShadow = true; l.shadow.mapSize.set(2048, 2048);
    const s = l.shadow.camera; s.left = s.bottom = -14; s.right = s.top = 14; s.near = 1; s.far = 90;
    l.shadow.bias = -0.0008; l.shadow.normalBias = 0.04; scene.add(l, l.target); return l; };
  const k = mk(0xfff0e6, key), d = mk(0xb4a8c8, dome);
  const red = new THREE.PointLight(PAL.alarm, 160, 40, 1.8); red.position.set(8, -5, 5); scene.add(red);
  if (shadow > 0) { const m = new THREE.Mesh(new THREE.PlaneGeometry(60, 40), new THREE.ShadowMaterial({ opacity: shadow }));
    m.position.z = shadowZ; m.receiveShadow = true; scene.add(m); }
  function render(pose, f, n, { still = false, scale = 1 } = {}) {
    const r = rng(100 + Math.round(f * 7));
    renderer.setSize(w * scale, h * scale);
    const o = accumulate(renderer, n, (i, m) => {
      pose(still ? f : f + (i + 0.5) / m * SHUTTER);
      k.position.set(-8 + (r() - 0.5) * 3, 11 + (r() - 0.5) * 3, 15 + (r() - 0.5) * 3);
      const a = (i * 0.381966 + r() * 0.1) * Math.PI * 2, e = 0.35 + (i + 0.5) / m;
      d.position.set(Math.cos(a) * Math.cos(e) * 40, Math.sin(a) * Math.cos(e) * 40, Math.sin(e) * 40);
      cam.setViewOffset(w * scale, h * scale, r() - 0.5, r() - 0.5, w * scale, h * scale);
      renderer.render(scene, cam);
    });
    return png(o);
  }
  return { renderer, scene, cam, red, render };
}

/** Bufor przemnożony (dół-góra) → PNG; do pliku idzie kolor podzielony przez alfę (pack.py mnoży z powrotem). */
function png({ sum, w, h }) {
  const c = document.createElement('canvas'); c.width = w; c.height = h;
  const x = c.getContext('2d'), im = x.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let i = 0; i < w; i++) {
    const s = ((h - 1 - y) * w + i) * 4, d = (y * w + i) * 4, a = sum[s + 3];
    for (let k = 0; k < 3; k++) im.data[d + k] = a > 0.5 ? Math.min(255, sum[s + k] / a * 255) : 0;
    im.data[d + 3] = a;
  }
  x.putImageData(im, 0, 0);
  return c.toDataURL('image/png');
}
