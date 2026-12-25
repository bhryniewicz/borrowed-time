// Aparat do piorunów: odcinki kanału jako świecące kapsuły w HDR, potem poświata z kilku poziomów rozmycia
// i zapis samej jasności (jeden kanał, gamma 2). Barwę nadaje dopiero gra (shader, tokeny Pal).
import * as THREE from 'three';

export function rng(seed) {  // mulberry32
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}
export const gauss = (r) => Math.sqrt(-2 * Math.log(r() + 1e-9)) * Math.cos(6.2832 * r());
export const lerp = (a, b, k) => a + (b - a) * k;
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));

/** Łamana od a do b: środkowe punkty odchylane w poprzek, coraz drobniej – postrzępienie na każdej skali;
 *  długie odcinki (> soft) odchylane słabiej, żeby kanał trzymał kierunek. */
export function channel(r, a, b, rough = 0.17, min = 9, soft = 170) {
  let p = [a, b];
  while (true) {
    const q = [p[0]];
    let longest = 0;
    for (let i = 1; i < p.length; i++) {
      const [x0, y0] = p[i - 1], [x1, y1] = p[i], dx = x1 - x0, dy = y1 - y0, l = Math.hypot(dx, dy);
      const o = clamp(gauss(r), -1.9, 1.9) * rough * Math.min(1, soft / l), k = lerp(0.35, 0.65, r());
      q.push([x0 + dx * k - dy * o, y0 + dy * k + dx * o], p[i]);
      longest = Math.max(longest, l * 0.6);
    }
    p = q;
    if (longest < min) return p;
  }
}

/** Kanał z odnogami. Zwraca odcinki {a, b, w szer., i jasność, t chwila narodzin 0…1, lvl, s}. */
export function tree(r, a, b, o = {}) {
  const c = { w: 3.2, rough: 0.17, every: [45, 120], spread: [0.35, 0.95], len: [70, 300], lvl: 3, min: 9, from: 0.04, to: 0.88,
    ...o };
  const out = [];
  const grow = (p, w, i, t0, t1, lvl) => {
    const L = p.slice(1).reduce((s, q, k) => s + Math.hypot(q[0] - p[k][0], q[1] - p[k][1]), 0);
    let s = 0, next = L * c.from + lerp(...c.every, r()) * 0.5;
    for (let k = 1; k < p.length; k++) {
      const [x0, y0] = p[k - 1], [x1, y1] = p[k], d = Math.hypot(x1 - x0, y1 - y0), u = s / L;
      const thin = lvl ? 1 - 0.75 * u : 1;
      const fat = 0.78 + 0.5 * Math.abs(Math.sin(s * 0.043 + w * 9) * Math.sin(s * 0.0171 + w));  // nierówna grubość
      out.push({ a: p[k - 1], b: p[k], w: w * thin * fat, i: i * thin, t: lerp(t0, t1, u), lvl, s: s + lvl * 977 });
      s += d;
      if (s < next || u > c.to || lvl >= c.lvl) continue;
      next = s + lerp(...c.every, r()) * (lvl ? 0.55 : 1);
      // kierunek odnogi: ogólny bieg kanału (nie pojedynczy ząbek) odchylony w bok
      const m = p[Math.min(p.length - 1, k + 6)], n = p[Math.max(0, k - 6)];
      const an = Math.atan2(m[1] - n[1], m[0] - n[0]) + lerp(...c.spread, r()) * (r() < 0.5 ? -1 : 1);
      const len = lerp(...c.len, r() ** 1.6) * (lvl ? 0.45 : 1 - 0.45 * u);
      const q = channel(r, p[k], [x1 + Math.cos(an) * len, y1 + Math.sin(an) * len], c.rough * 1.15, c.min);
      const born = lerp(t0, t1, s / L);
      grow(q, w * lerp(0.35, 0.6, r()), i * lerp(0.35, 0.7, r()), born, Math.min(1, born + len / L * 0.9 + 0.05), lvl + 1);
    }
  };
  grow(channel(r, a, b, c.rough, c.min), c.w, 1, 0, 1, 0);
  return out;
}

const VS = 'varying vec2 vUv; void main(){ vUv = uv; gl_Position = vec4(position.xy, 0., 1.); }';
const LV = 7;

/** Płótno w×h: draw(odcinki, {mist, seed, dome}) → dataURL z jasnością. */
export function stage(w, h, look = {}) {
  const L = { core: 1.5, glow: [0.9, 0.62, 0.42, 0.30, 0.22, 0.15, 0.10], exp: 1.0, edge: 26, ...look };
  const ren = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: false });
  ren.setSize(w, h);
  ren.autoClear = false;
  const rt = (a, b) => new THREE.WebGLRenderTarget(a, b, { type: THREE.HalfFloatType, depthBuffer: false });
  const cam = new THREE.OrthographicCamera(0, w, 0, h, -10, 10), quad = new THREE.PlaneGeometry(2, 2);
  const sceneSeg = new THREE.Scene(), full = new THREE.Scene(), hdr = rt(w * 2, h * 2);
  const mat = new THREE.ShaderMaterial({ blending: THREE.CustomBlending, blendEquation: THREE.MaxEquation,
    blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, depthTest: false, side: THREE.DoubleSide,
    vertexShader: `attribute vec4 ab; attribute vec2 wi; varying vec2 vP; varying vec4 vAB; varying vec2 vW;
      void main(){ vec2 d = ab.zw - ab.xy; float l = max(length(d), .001); d /= l; float e = wi.x * 2.0 + 2.0;
        vec2 p = mix(ab.xy, ab.zw, position.x) + d * (position.x * 2. - 1.) * e + vec2(-d.y, d.x) * position.y * e;
        vP = p; vAB = ab; vW = wi; gl_Position = projectionMatrix * viewMatrix * vec4(p, 0., 1.); }`,
    fragmentShader: `varying vec2 vP; varying vec4 vAB; varying vec2 vW;
      void main(){ vec2 a = vP - vAB.xy, b = vAB.zw - vAB.xy; float k = clamp(dot(a, b) / max(dot(b, b), .001), 0., 1.);
        float d = length(a - b * k) / max(vW.x, .35);
        float v = exp(-d * d * 1.6) * vW.y * min(1., vW.x / .35 + .2); gl_FragColor = vec4(v, v, v, 1.); }` });
  const pass = (fs, un) => new THREE.ShaderMaterial({ vertexShader: VS, fragmentShader: fs, uniforms: un, depthTest: false,
    blending: THREE.NoBlending });
  const down = pass(`uniform sampler2D t; uniform vec2 px; varying vec2 vUv; void main(){ vec4 c = vec4(0.);
    for (int x = -1; x < 3; x++) for (int y = -1; y < 3; y++) c += texture2D(t, vUv + (vec2(x, y) - .5) * px);
    gl_FragColor = c / 16.; }`, { t: { value: null }, px: { value: new THREE.Vector2() } });
  const blur = pass(`uniform sampler2D t; uniform vec2 d; varying vec2 vUv; void main(){ float s = 0., n = 0.;
    for (int i = -8; i <= 8; i++) { float g = exp(-float(i * i) / 14.); s += texture2D(t, vUv + d * float(i)).r * g; n += g; }
    gl_FragColor = vec4(vec3(s / n), 1.); }`, { t: { value: null }, d: { value: new THREE.Vector2() } });
  const NOISE = `float hs(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
    float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f * f * (3. - 2. * f);
      return mix(mix(hs(i), hs(i + vec2(1, 0)), f.x), mix(hs(i + vec2(0, 1)), hs(i + vec2(1, 1)), f.x), f.y); }
    float fbm(vec2 p){ float v = 0., a = .5; for (int i = 0; i < 5; i++) { v += a * vn(p); p = p * 2.03 + 7.1; a *= .5; }
      return v; }`;
  const cat = `vec4 bc(sampler2D t, vec2 uv, vec2 s){ vec2 p = uv * s - .5, i = floor(p), f = p - i;
      vec2 w0 = f * (-.5 + f * (1. - .5 * f)) , w1 = 1. + f * f * (-2.5 + 1.5 * f), w2 = f * (.5 + f * (2. - 1.5 * f)),
        w3 = f * f * (-.5 + .5 * f), w12 = w1 + w2; vec2 a = (i - .5) / s, b = (i + .5 + w2 / w12) / s, c = (i + 2.5) / s;
      return max(vec4(0.), texture2D(t, vec2(b.x, a.y)) * w12.x * w0.y + texture2D(t, vec2(a.x, b.y)) * w0.x * w12.y
        + texture2D(t, b) * w12.x * w12.y + texture2D(t, vec2(c.x, b.y)) * w3.x * w12.y
        + texture2D(t, vec2(b.x, c.y)) * w12.x * w3.y); }`;  // gładkie powiększenie poświaty
  const un = { t: { value: null }, sz: { value: new THREE.Vector2(w, h) }, mist: { value: 0 }, seed: { value: 0 },
    dome: { value: new THREE.Vector4() }, scorch: { value: 0 } };
  for (let i = 0; i < LV; i++) un['g' + i] = { value: null };
  const fin = pass(`uniform sampler2D t, ${[...Array(LV).keys()].map((i) => 'g' + i).join(', ')}; uniform vec2 sz;
    uniform float mist, seed, scorch; uniform vec4 dome; varying vec2 vUv; ${NOISE} ${cat}
    void main(){ vec2 p = vec2(vUv.x, 1. - vUv.y) * sz; float c = 0., g = 0., m = mix(1., .35 + 1.3 * fbm(p / 70. + seed), mist);
      vec2 o = .25 / sz; c = (texture2D(t, vUv + o).r + texture2D(t, vUv - o).r + texture2D(t, vUv + o * vec2(1, -1)).r
        + texture2D(t, vUv - o * vec2(1, -1)).r) * .25;
      ${L.glow.map((k, i) => `g += bc(g${i}, vUv, sz / ${(2 ** i).toFixed(1)}).r * ${k.toFixed(3)} * ${i < 3 ? '1.' : 'm'};`)
    .join('\n')}
      vec2 e2 = min(p, sz - p); float vg = smoothstep(0., ${L.edge.toFixed(1)}, min(e2.x, ${L.openY ? '1e3' : 'e2.y'}));
      if (scorch > .5) {  // R – sadza, G – pęknięcia
        vec2 q = (p - sz * .5) / (sz * .5); float r = length(q), an = atan(q.y, q.x);
        float n = fbm(p / 26. + seed) * .55 + fbm(vec2(an * 2.2, r * 2.) + seed) * .6;
        float s = smoothstep(.95, .1, r + (n - .55) * .9) * .85 + g * .9;
        gl_FragColor = vec4(clamp(s * (.7 + .5 * fbm(p / 7. + seed)), 0., 1.) * vg, clamp(c * 1.6 + g * .25, 0., 1.) * vg, 0., 1.);
        return; }
      vec2 dq = (p - dome.xy) / vec2(dome.z, dome.z * .55); g += dome.w * exp(-dot(dq, dq)) * m;
      float v = 1. - exp(-(c * ${L.core.toFixed(2)} + g) * ${L.exp.toFixed(2)});
      v = max(0., v - .0015) * vg; gl_FragColor = vec4(vec3(sqrt(v)), 1.); }`, un);
  const plane = new THREE.Mesh(quad, fin);
  full.add(plane);
  const flat = new THREE.OrthographicCamera(-1, 1, 1, -1, -1, 1);
  const go = (m, to) => { plane.material = m; ren.setRenderTarget(to); ren.render(full, flat); };
  const lv = [...Array(LV).keys()].map((i) => [rt(w >> i, h >> i), rt(w >> i, h >> i)]);
  let mesh = null;
  return {
    draw(segs, o = {}) {
      if (mesh) { sceneSeg.remove(mesh); mesh.geometry.dispose(); }
      const g = new THREE.InstancedBufferGeometry();
      g.setAttribute('position', new THREE.BufferAttribute(new Float32Array([0, -1, 0, 1, -1, 0, 1, 1, 0, 0, 1, 0]), 3));
      g.setIndex([0, 1, 2, 0, 2, 3]);
      const ab = new Float32Array(segs.length * 4), wi = new Float32Array(segs.length * 2);
      segs.forEach((s, i) => { ab.set([...s.a, ...s.b], i * 4); wi.set([s.w, s.i], i * 2); });
      g.setAttribute('ab', new THREE.InstancedBufferAttribute(ab, 4));
      g.setAttribute('wi', new THREE.InstancedBufferAttribute(wi, 2));
      g.instanceCount = segs.length;
      mesh = new THREE.Mesh(g, mat);
      mesh.frustumCulled = false;
      sceneSeg.add(mesh);
      ren.setClearColor(0, 1);
      ren.setRenderTarget(hdr); ren.clear();
      if (segs.length) ren.render(sceneSeg, cam);
      let src = hdr, sw = w * 2, sh = h * 2;
      lv.forEach(([a, b], i) => {
        down.uniforms.t.value = src.texture; down.uniforms.px.value.set(1 / sw, 1 / sh); go(down, a);
        sw = w >> i; sh = h >> i;
        blur.uniforms.t.value = a.texture; blur.uniforms.d.value.set(1 / sw, 0); go(blur, b);
        blur.uniforms.t.value = b.texture; blur.uniforms.d.value.set(0, 1 / sh); go(blur, a);
        un['g' + i].value = a.texture; src = a;
      });
      un.t.value = hdr.texture;
      un.mist.value = o.mist || 0; un.seed.value = o.seed || 0; un.scorch.value = o.scorch ? 1 : 0;
      un.dome.value.set(...(o.dome || [0, 0, 1, 0]));
      go(fin, null);
      return ren.domElement.toDataURL('image/png');
    },
  };
}
