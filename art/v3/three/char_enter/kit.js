// Narzędzia renderu: los, szum, tekstury, otoczenie, akumulacja próbek, materiały. Własna kopia (24.12.2026) z przejść ekranów,
// żeby zmiany tamtych nie ruszały gotowych klatek zmiany bohatera.
import * as THREE from 'three';

export const W = 960, H = 540;          // klatka taśmy
export const VIEW_H = 10.8, VIEW_W = 19.2; // płaszczyzna ekranu z = 0 w jednostkach sceny (100 px = 1)
export const PAL = {
  void: 0x1b1a1d, panel: 0x353441, ash: 0x4b4a5a, bone: 0xf3d8d8, flesh: 0xb18b8b, alarm: 0xef1a1a, blood: 0xac1717,
  scab: 0x6e1719, grace: 0x71b071, violet: 0x8460b4, violetHi: 0xcdb6ee, violetLo: 0x2c1c46,
};

export function rng(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) | 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export function fbm(size, seed, base = 4, oct = 6) {
  const r = rng(seed), out = new Float32Array(size * size);
  let amp = 1, sum = 0;
  for (let o = 0, n = base; o < oct; o++, n *= 2, amp *= 0.55) {
    const g = Float32Array.from({ length: n * n }, r);
    for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
      const fx = x / size * n, fy = y / size * n, ix = Math.floor(fx), iy = Math.floor(fy);
      const s = (t) => t * t * (3 - 2 * t), u = s(fx - ix), v = s(fy - iy);
      const at = (i, j) => g[(j % n) * n + (i % n)];
      out[y * size + x] += amp * ((at(ix, iy) * (1 - u) + at(ix + 1, iy) * u) * (1 - v)
        + (at(ix, iy + 1) * (1 - u) + at(ix + 1, iy + 1) * u) * v);
    }
    sum += amp;
  }
  return out.map((v) => v / sum);
}

export function mapTex(size, fn, srgb = false) {
  const d = new Uint8Array(size * size * 4);
  for (let i = 0; i < size * size; i++) {
    const c = fn(i);
    for (let k = 0; k < 3; k++) d[i * 4 + k] = Math.max(0, Math.min(255, c[k] * 255));
    d[i * 4 + 3] = 255;
  }
  const t = new THREE.DataTexture(d, size, size);
  t.wrapS = t.wrapT = THREE.RepeatWrapping;
  t.magFilter = THREE.LinearFilter;
  t.minFilter = THREE.LinearMipmapLinearFilter;
  t.generateMipmaps = true;
  t.anisotropy = 8;
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.needsUpdate = true;
  return t;
}

/** Otoczenie z kilku „okien” – [kolor, moc, pozycja, szer., wys.]. */
export function envFrom(renderer, base, panels) {
  const s = new THREE.Scene();
  s.background = new THREE.Color(base);
  for (const [c, p, pos, w, h] of panels) {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h),
      new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(p), side: THREE.DoubleSide }));
    m.position.set(...pos);
    m.lookAt(0, 0, 0);
    s.add(m);
  }
  const g = new THREE.PMREMGenerator(renderer);
  return g.fromScene(s, 0.02).texture;
}

export function makeRenderer(w = W, h = H) {
  const r = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true,
    premultipliedAlpha: true });
  r.setPixelRatio(1);
  r.setSize(w, h);
  r.setClearColor(0x000000, 0);
  r.toneMapping = THREE.ACESFilmicToneMapping;
  document.body.appendChild(r.domElement);
  return r;
}

/** Średnia z n podpróbek; `step(i, n)` ustawia chwilę/światło i rysuje. */
export function accumulate(renderer, n, step) {
  const gl = renderer.getContext(), w = gl.drawingBufferWidth, h = gl.drawingBufferHeight;
  const buf = new Uint8Array(w * h * 4), sum = new Float32Array(w * h * 4);
  for (let i = 0; i < n; i++) {
    step(i, n);
    gl.bindFramebuffer(gl.FRAMEBUFFER, null);
    gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, buf);
    for (let k = 0; k < sum.length; k++) sum[k] += buf[k];
  }
  for (let k = 0; k < sum.length; k++) sum[k] /= n;
  return { sum, w, h };
}

/** Bufor (dół-góra) → PNG data URL; fn(r,g,b,a) → [r,g,b]. */
export function toPng({ sum, w, h }, fn) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  const x = c.getContext('2d'), im = x.createImageData(w, h);
  for (let y = 0; y < h; y++) for (let i = 0; i < w; i++) {
    const s = ((h - 1 - y) * w + i) * 4, d = (y * w + i) * 4;
    const v = fn(sum[s], sum[s + 1], sum[s + 2], sum[s + 3]);
    im.data[d] = v[0]; im.data[d + 1] = v[1]; im.data[d + 2] = v[2]; im.data[d + 3] = 255;
  }
  x.putImageData(im, 0, 0);
  return c.toDataURL('image/png');
}

export const FOV = 42;
export const CAM_Z = VIEW_H / 2 / Math.tan(FOV * Math.PI / 360);

export const lerp = (a, b, t) => a + (b - a) * t;
export const clamp01 = (x) => Math.max(0, Math.min(1, x));
/** Postęp 0..1 między klatkami a i b. */
export const span = (f, a, b) => clamp01((f - a) / (b - a));
export const smooth = (x) => x * x * (3 - 2 * x);
export const inOut = (x) => (x < 0.5 ? 4 * x * x * x : 1 - Math.pow(-2 * x + 2, 3) / 2);
export const outCubic = (x) => 1 - Math.pow(1 - x, 3);

export function canvas(w, h, draw) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h); return c;
}
export function ctex(c, srgb = true) {
  const t = new THREE.CanvasTexture(c); t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}
/** Drobne włókna na powiększonej grafice (mnożenie), żeby z bliska nie była rozmyta. */
export function fibre(x, w, h, amount, seed, stretch = 3) {
  const n = 512, a = fbm(n, seed, 32, 4), b = fbm(n, seed + 1, 64, 3);
  const c = canvas(n, n, (g) => { const d = g.createImageData(n, n);
    for (let i = 0; i < n * n; i++) { const v = 255 * (1 - amount * Math.max(0, 1.1 - (a[i] + b[i]) * 0.9 - 0.1) * 1.6);
      d.data[i * 4] = d.data[i * 4 + 1] = d.data[i * 4 + 2] = v; d.data[i * 4 + 3] = 255; }
    g.putImageData(d, 0, 0); });
  x.save(); if (x.globalCompositeOperation === 'source-over') x.globalCompositeOperation = 'multiply';
  x.scale(stretch * 0.5, 0.5);
  x.fillStyle = x.createPattern(c, 'repeat'); x.fillRect(0, 0, w / stretch * 2, h * 2); x.restore();
}

/** Żelazo / drewno z szumu. */
export function surfaces() {
  const S = 512, a = fbm(S, 3, 4, 7), b = fbm(S, 9, 8, 6), c = fbm(S, 17, 32, 4);
  const bump = mapTex(S, (i) => { const v = a[i] * 0.55 + b[i] * 0.25 + c[i] * 0.2; return [v, v, v]; });
  const rough = mapTex(S, (i) => { const v = 0.36 + b[i] * 0.6; return [v, v, v]; });
  const col = (base, rust, amt) => mapTex(S, (i) => {
    const r = clamp01((b[i] - 0.52) * 7) * amt, m = 0.6 + a[i] * 0.75;
    return base.map((v, k) => (v * (1 - r) + rust[k] * r) * m);
  }, true);
  const std = (base, rep, o = {}) => {
    const { rust = 0.5, rustCol = [0.36, 0.13, 0.12], bumpScale = 4, ...rest } = o;
    const t = [col(base, rustCol, rust), bump.clone(), rough.clone()];
    t.forEach((x) => { x.repeat.set(...(Array.isArray(rep) ? rep : [rep, rep])); x.needsUpdate = true; });
    return new THREE.MeshStandardMaterial({ map: t[0], bumpMap: t[1], bumpScale, roughnessMap: t[2], roughness: 1,
      metalness: 0.7, ...rest });
  };
  return { std };
}
