// Wspólny kit MALOWANYCH pokazów wygranej wielkiego bębna (jedna scena = jeden plik w scenes/). three.js jest tylko
// aparatem: każda klatka to trzy warstwy z przezroczystością (premultiplied), które maluj.py zamienia w obraz:
//   back  – dym, poświata i sylwetki za tematem (kit.backdrop, kit.puffs('back'));
//   body  – bryły (kit.scene) i gęste płyny (kit.fluid) – najdrobniejszy pędzel;
//   front – mgiełka, iskry i krople na „obiektywie” (kit.puffs('front'), kit.fluid({ layer: 'front' })).
// Jednostka świata = 100 px pola gry w płaszczyźnie z = 0; (0, 0) = środek kadru, y w górę. Kadr 768×600 = 1382×1080 px.
import * as THREE from 'three';
export { THREE };
export { sculpt, front as surfaceZ } from './kit.js';

export const W = 768, H = 600, FPS = 30, VIEW_H = 10.8, VIEW_W = VIEW_H * W / H, FOV = 34;
export const CAM_Z = VIEW_H / 2 / Math.tan(FOV * Math.PI / 360);
// kolory wspólne (liniowe wejście three.js, sRGB): fiolet nocy, krew, łaska, kość, żar
export const PAL = { night: 0x2a2436, mist: 0x4a3c58, violet: 0x8c7ab0, blood: 0x8a1016, alarm: 0xef1a1a, scab: 0x4a0c12,
  grace: 0x71b071, graceDark: 0x2f5a3c, bone: 0xf3d8d8, flesh: 0xb18b8b, ember: 0xff7a3c, iron: 0x2b2933 };

export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const lerp = (a, b, k) => a + (b - a) * k;
export const seg = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = (u) => u * u * (3 - 2 * u);
export const inC = (u) => u * u * u;
export const outC = (u) => 1 - (1 - u) ** 3;
export const V = (x = 0, y = 0, z = 0) => new THREE.Vector3(x, y, z);
/** Uderzenie: 0 przed `at`, skok do 1 i wygaśnięcie z tłumieniem `d`. */
export const kick = (t, at, d = 8) => (t < at ? 0 : Math.exp(-(t - at) * d));
export function rng(seed) {
  let a = seed >>> 0;
  return () => { a = (a + 0x6d2b79f5) | 0; let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
}
export function fbm(size, seed, base = 4, oct = 6) {
  const r = rng(seed), out = new Float32Array(size * size);
  let amp = 1, sum = 0;
  for (let o = 0, n = base; o < oct; o++, n *= 2, amp *= 0.55) {
    const g = Float32Array.from({ length: n * n }, r), s = (t) => t * t * (3 - 2 * t);
    for (let y = 0; y < size; y++) for (let x = 0; x < size; x++) {
      const fx = x / size * n, fy = y / size * n, ix = Math.floor(fx), iy = Math.floor(fy), u = s(fx - ix), v = s(fy - iy);
      const at = (i, j) => g[(j % n) * n + (i % n)];
      out[y * size + x] += amp * ((at(ix, iy) * (1 - u) + at(ix + 1, iy) * u) * (1 - v)
        + (at(ix, iy + 1) * (1 - u) + at(ix + 1, iy + 1) * u) * v);
    }
    sum += amp;
  }
  return out.map((v) => v / sum);
}
/** Tekstura z funkcji piksela: fn(i, x, y) → [r, g, b, a?] 0…1. */
export function mapTex(size, fn, srgb = false, wrap = true) {
  const d = new Uint8Array(size * size * 4);
  for (let i = 0; i < size * size; i++) { const c = fn(i, i % size, Math.floor(i / size));
    for (let k = 0; k < 4; k++) d[i * 4 + k] = clamp((c[k] ?? 1) * 255, 0, 255); }
  const t = new THREE.DataTexture(d, size, size);
  t.wrapS = t.wrapT = wrap ? THREE.RepeatWrapping : THREE.ClampToEdgeWrapping;
  t.magFilter = THREE.LinearFilter; t.minFilter = THREE.LinearMipmapLinearFilter; t.generateMipmaps = true; t.anisotropy = 4;
  if (srgb) t.colorSpace = THREE.SRGBColorSpace;
  t.needsUpdate = true;
  return t;
}

const QUAD_V = 'varying vec2 vUv; void main() { vUv = uv; gl_Position = vec4(position.xy, 0., 1.); }';
const PRE = { blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.OneFactor,
  blendDst: THREE.OneMinusSrcAlphaFactor, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneMinusSrcAlphaFactor };
const ADD = { blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.OneFactor,
  blendDst: THREE.OneFactor, blendSrcAlpha: THREE.OneFactor, blendDstAlpha: THREE.OneFactor };
const rgb = (c) => { const q = new THREE.Color(c); return [q.r, q.g, q.b]; };

/** Scena. opt: tint (barwa poświaty za tematem), key (moc światła z lewej-góry), rim (barwa światła z tyłu), exposure. */
export function stage({ tint = PAL.blood, rim = tint, key: keyI = 3.2, exposure = 1.0 } = {}) {
  const renderer = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
  renderer.setPixelRatio(1); renderer.setSize(W, H); renderer.setClearColor(0, 0); renderer.autoClear = false;
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
  document.body.appendChild(renderer.domElement);
  const cam = new THREE.PerspectiveCamera(FOV, W / H, 0.5, 60);
  const scene = new THREE.Scene(), layers = { back: new THREE.Scene(), front: new THREE.Scene() };

  // --- światło: chłodny klucz z lewej-góry, barwna poświata zza tematu, fioletowe dopełnienie
  const key = new THREE.DirectionalLight(0xd9cfe6, keyI), keyPos = V(-6.5, 9.5, 8);
  key.castShadow = true; key.shadow.mapSize.set(1024, 1024); key.shadow.bias = -0.0006; key.shadow.normalBias = 0.035;
  { const s = key.shadow.camera; s.left = s.bottom = -8; s.right = s.top = 8; s.near = 1; s.far = 40; }
  const back = new THREE.DirectionalLight(rim, 2.2); back.position.set(3.5, 3, -7);
  const back2 = new THREE.DirectionalLight(rim, 1.6); back2.position.set(-5, 1.5, -6);
  scene.add(key, key.target, back, back2, new THREE.HemisphereLight(0x6f6390, 0x1a1016, 0.75));
  const env = new THREE.Scene(); env.background = new THREE.Color(0x07060a);
  for (const [c, p, pos, w, h] of [[0xbdb2cc, 4, [-9, 11, 9], 9, 4], [0x6b5a8c, 2, [13, 4, 7], 5, 9], [rim, 3, [4, -10, -7], 14, 6]]) {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h),
      new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(p), side: THREE.DoubleSide }));
    m.position.set(...pos); m.lookAt(0, 0, 0); env.add(m); }
  scene.environment = new THREE.PMREMGenerator(renderer).fromScene(env, 0.03).texture; scene.environmentIntensity = 0.6;

  // --- cele renderu
  const HF = { type: THREE.HalfFloatType, format: THREE.RGBAFormat, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter };
  const bodyRT = new THREE.WebGLRenderTarget(W, H, { ...HF, depthTexture: new THREE.DepthTexture(W, H) });
  const acc = { back: 0, body: 0, front: 0 }; for (const k in acc) acc[k] = new THREE.WebGLRenderTarget(W, H, { ...HF, depthBuffer: false });
  const tmpRT = new THREE.WebGLRenderTarget(W, H, { ...HF, depthBuffer: false });
  const outRT = new THREE.WebGLRenderTarget(W, H, { depthBuffer: false });
  const flat = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), fsq = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); fsq.frustumCulled = false;
  const pass = (m, rt) => { fsq.material = m; renderer.setRenderTarget(rt); renderer.render(fsq, flat); };
  const sh = (frag, uniforms, o = {}) => new THREE.ShaderMaterial({ vertexShader: QUAD_V, fragmentShader: 'varying vec2 vUv;\n' + frag,
    uniforms, depthTest: false, depthWrite: false, transparent: true, toneMapped: false, ...o });
  const addM = sh('uniform sampler2D a; uniform float k; void main() { gl_FragColor = texture2D(a, vUv) * k; }', { a: { value: null }, k: { value: 1 } }, ADD);
  const outM = sh(`uniform sampler2D a; uniform float e, solid;
    vec3 aces(vec3 x) { return clamp(x * (2.51 * x + .03) / (x * (2.43 * x + .59) + .14), 0., 1.); }
    vec3 g(vec3 q) { return pow(aces(q * e), vec3(1. / 2.2)); }
      void main() { vec4 c = texture2D(a, vUv); float al = clamp(c.a, 0., 1.);
      gl_FragColor = vec4(solid > .5 ? g(c.rgb / max(al, .004)) * al : g(c.rgb), al); }`,   // światło bez krycia nie może się dzielić przez alfę
  { a: { value: null }, solid: { value: 1 }, e: { value: exposure } }, { blending: THREE.NoBlending });

  // --- miękkie kleksy dymu i światła: instancje na płaszczyznach zwróconych do kamery
  const n1 = fbm(256, 71, 4, 6), n2 = fbm(256, 72, 5, 6), puffTex = mapTex(512, (i, x, y) => {
    const q = (x >> 8) + 2 * (y >> 8), u = x & 255, v = y & 255, dx = (u - 127.5) / 127.5, dy = (v - 127.5) / 127.5;
    const n = (q & 1 ? n2 : n1)[((v + q * 40) & 255) * 256 + ((u + q * 90) & 255)], m = (q & 1 ? n1 : n2)[v * 256 + ((u + q * 60) & 255)];
    const d = Math.hypot(dx + (n - 0.5) * 0.7, dy + (m - 0.5) * 0.7), e = clamp(1.15 - Math.hypot(dx, dy)) ;
    const a = smooth(clamp(1.0 - d)) * clamp(0.25 + (n - 0.3) * 2.2) * smooth(clamp(e * 3));
    return [a, a, a, a]; }, false, false);
  const softTex = mapTex(128, (i, x, y) => { const d = Math.hypot(x - 63.5, y - 63.5) / 63.5, a = clamp(1 - d) ** 2.2; return [a, a, a, a]; }, false, false);

  /** Kleksy: api.put({ p, s (px świata, liczba albo [x, y]), rot, a, c, add (0 = zasłania, 1 = samo światło) }). */
  function puffs(layer = 'back', { max = 400, soft = false, order = 0 } = {}) {
    const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3));
    g.setIndex([0, 1, 2, 0, 2, 3]);
    const at = {}; for (const [n, k] of [['iP', 3], ['iS', 4], ['iC', 4]]) { at[n] = new THREE.InstancedBufferAttribute(new Float32Array(max * k), k); g.setAttribute(n, at[n]); }
    const m = new THREE.ShaderMaterial({ uniforms: { t: { value: soft ? softTex : puffTex }, dep: { value: bodyRT.depthTexture },
      res: { value: new THREE.Vector2(W, H) }, nf: { value: new THREE.Vector2(cam.near, cam.far) }, chk: { value: layer === 'front' ? 1 : 0 }, at: { value: soft ? 1 : 0.5 } },
    vertexShader: `attribute vec3 iP; attribute vec4 iS, iC; varying vec2 vUv; varying vec4 vC; varying float vA, vZ; uniform float at;
      void main() { vC = iC; float add = fract(iS.w) * 1.001; vA = add; float cell = floor(iS.w);
        vUv = (position.xy * .5 + .5) * at + vec2(mod(cell, 2.), floor(cell / 2.)) * at * step(at, .9);
        vec4 q = viewMatrix * vec4(iP, 1.); float c = cos(iS.z), s = sin(iS.z); vec2 o = position.xy * iS.xy;
        q.xy += vec2(o.x * c - o.y * s, o.x * s + o.y * c); vZ = -q.z; gl_Position = projectionMatrix * q; }`,
    fragmentShader: `uniform sampler2D t, dep; uniform vec2 res, nf; uniform float chk; varying vec2 vUv; varying vec4 vC; varying float vA, vZ;
      void main() { float a = texture2D(t, vUv).a * vC.a;
        if (chk > .5) { float d = texture2D(dep, gl_FragCoord.xy / res).x * 2. - 1.; float z = 2. * nf.x * nf.y / (nf.y + nf.x - d * (nf.y - nf.x));
          a *= clamp((z - vZ) / .8 + .5, 0., 1.); }
        gl_FragColor = vec4(vC.rgb * a, a * (1. - vA)); }`, transparent: true, depthTest: false, depthWrite: false, ...PRE });
    const q = new THREE.Mesh(g, m); q.frustumCulled = false; q.renderOrder = order; layers[layer].add(q);
    let n = 0;
    return { begin() { n = 0; }, put({ p, s = 1, rot = 0, a = 1, c = PAL.mist, k = 1, add = 0, v = 0 }) {
      if (n >= max || a <= 0.002) return; const [sx, sy] = Array.isArray(s) ? s : [s, s], [r, gg, b] = Array.isArray(c) ? c : rgb(c);
      at.iP.setXYZ(n, p.x, p.y, p.z); at.iS.setXYZW(n, sx, sy, rot, (v & 3) + clamp(add, 0, 0.998)); at.iC.setXYZW(n++, r * k, gg * k, b * k, a); },
    end() { g.instanceCount = n; for (const k in at) at[k].needsUpdate = true; } };
  }

  // --- gęsty płyn: odcinki o zmiennej grubości zlewają się w jedną mokrą powierzchnię (wysokość → normalna → światło)
  const fluids = []; let fluidNoise = null;
  /** put(a, b, ra, rb, heat) – odcinek świata; heat 0…1 rozjaśnia. opt: deep/thin/spec/glow – barwy, layer, bump, cut.
   *  gore: 1 – krew: barwa od `deep` (cień) do `thin` (światło), nigdy jaśniej; warp (px) i rag – postrzępiony brzeg plam. */
  function fluid({ layer = 'body', max = 2600, deep = 0x260205, thin = 0x860c10, spec = 0xe6cfd6, glow = 0xef1a1a, back: bk = 0.6,
    bump = 1, cut = 0.3, alpha = 1, specK = 1, gore = 0, warp = 0, rag = 0 } = {}) {
    const g = new THREE.InstancedBufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute([-1, -1, 0, 1, -1, 0, 1, 1, 0, -1, 1, 0], 3));
    g.setIndex([0, 1, 2, 0, 2, 3]);
    const A = new THREE.InstancedBufferAttribute(new Float32Array(max * 4), 4), B = new THREE.InstancedBufferAttribute(new Float32Array(max * 4), 4),
      C = new THREE.InstancedBufferAttribute(new Float32Array(max), 1);
    g.setAttribute('iA', A); g.setAttribute('iB', B); g.setAttribute('iH', C);
    const m = new THREE.ShaderMaterial({ uniforms: { dep: { value: bodyRT.depthTexture }, res: { value: new THREE.Vector2(W, H) },
      nf: { value: new THREE.Vector2(cam.near, cam.far) }, chk: { value: layer === 'body' ? 1 : 0 } },
    vertexShader: `attribute vec4 iA, iB; attribute float iH; uniform vec2 res; varying vec2 vP, vA, vB; varying vec3 vR; varying vec2 vZ;
      void main() { vec4 a = viewMatrix * vec4(iA.xyz, 1.), b = viewMatrix * vec4(iB.xyz, 1.); float f = projectionMatrix[1][1] * res.y * .5;
        vec4 ca = projectionMatrix * a, cb = projectionMatrix * b;
        vA = (ca.xy / ca.w * .5 + .5) * res; vB = (cb.xy / cb.w * .5 + .5) * res; float ra = max(iA.w * f / -a.z, .9), rb = max(iB.w * f / -b.z, .9);
        vR = vec3(ra, rb, iH); vZ = vec2(-a.z - iA.w, -b.z - iB.w);
        vec2 d = vB - vA; float l = length(d); d = l < .01 ? vec2(1., 0.) : d / l; vec2 n = vec2(-d.y, d.x); float r = max(ra, rb) + 1.;
        vP = mix(vA, vB, position.x * .5 + .5) + d * position.x * r + n * position.y * r;
        gl_Position = vec4(vP / res * 2. - 1., 0., 1.); if (a.z > -.6 || b.z > -.6) gl_Position = vec4(9., 9., 0., 1.); }`,
    fragmentShader: `uniform sampler2D dep; uniform vec2 res, nf; uniform float chk; varying vec2 vP, vA, vB; varying vec3 vR; varying vec2 vZ;
      void main() { vec2 d = vB - vA; float t = clamp(dot(vP - vA, d) / max(dot(d, d), .0001), 0., 1.);
        float r = mix(vR.x, vR.y, t), q = distance(vP, vA + d * t) / r; if (q > 1.) discard;
        if (chk > .5) { float z = texture2D(dep, gl_FragCoord.xy / res).x * 2. - 1.; z = 2. * nf.x * nf.y / (nf.y + nf.x - z * (nf.y - nf.x));
          if (z < mix(vZ.x, vZ.y, t)) discard; }
        float f = (1. - q * q); f *= f; float h = f * min(r / 5., 3.); gl_FragColor = vec4(f, h, f * vR.z, 1.); }`,
    transparent: true, depthTest: false, depthWrite: false, ...ADD });
    const q = new THREE.Mesh(g, m), s = new THREE.Scene(); q.frustumCulled = false; s.add(q);
    const c3 = (c) => ({ value: new THREE.Vector3(...rgb(c)) });
    const res = sh(`uniform sampler2D a; uniform vec2 px; uniform vec3 deep, thin, spec, glow; uniform float bk, bump, cut, al, sk, gore, warp, rag; uniform sampler2D nz;
      float ht(vec2 u) { vec4 c = texture2D(a, u); return sqrt(c.g + .0001) * 5.; }
      void main() { vec2 vv = vUv; float ct = cut;
        if (warp > 0.) { vec2 q = vUv * vec2(3.2, 2.5); vec4 k1 = texture2D(nz, q), k2 = texture2D(nz, q * 3.1 + .37);
          vv += ((k1.rg - .5) * 3. + (k2.rg - .5) * 1.4) * warp * px; ct = max(.12, cut + (k2.r - .5) * 1.6 * rag); }
        vec4 c = texture2D(a, vv); float m = smoothstep(ct, ct + .14, c.r); if (m < .003) discard;
        vec2 g = vec2(0.); for (int i = 1; i <= 3; i++) { float s = float(i); g += vec2(ht(vv + vec2(px.x * s, 0.)) - ht(vv - vec2(px.x * s, 0.)),
          ht(vv + vec2(0., px.y * s)) - ht(vv - vec2(0., px.y * s))) / (2. * s); } g /= 3.;
        vec3 n = normalize(vec3(-g * bump, 1.)); vec3 L = normalize(vec3(-.5, .68, .55)), Hh = normalize(L + vec3(0., 0., 1.));
        float th = smoothstep(.1, 1.3, c.g), heat = c.b / max(c.r, .001);
        vec3 col = mix(thin, deep, th * .85) * (.22 + 1.1 * max(dot(n, L), 0.)) * (1. + heat * 1.6);
        float s = pow(max(dot(n, Hh), 0.), 48.); col += spec * s * .38 * sk; float r = pow(1. - n.z, 1.6);
        col += glow * r * bk * (.35 + .65 * smoothstep(-.2, .8, -n.y + abs(n.x) * .6)); col += glow * heat * .12;
        if (gore > .5) { float lt = max(dot(n, L), 0.); col = mix(deep, thin, smoothstep(.12, .95, lt)) * (1. + heat * .6);
          col += spec * pow(max(dot(n, Hh), 0.), 70.) * .3 * sk + glow * r * bk * smoothstep(-.1, .9, -n.y + abs(n.x) * .5); }
        float o = m * al; gl_FragColor = vec4(col * o, o); }`,
    { a: { value: null }, px: { value: new THREE.Vector2(1 / W, 1 / H) }, deep: c3(deep), thin: c3(thin), spec: c3(spec), glow: c3(glow), bk: { value: bk },
      bump: { value: bump }, cut: { value: cut }, al: { value: alpha }, sk: { value: specK }, gore: { value: gore },
      warp: { value: warp }, rag: { value: rag }, nz: { value: warp > 0 ? (fluidNoise ||= mapTex(256, (i) => [n1[i], n2[i], 0])) : null } }, PRE);
    let n = 0;
    const o = { layer, s, res, begin() { n = 0; }, put(a, b, ra, rb = ra, h = 0) { if (n >= max || Math.max(ra, rb) < 0.004) return;
      A.setXYZW(n, a.x, a.y, a.z, ra); B.setXYZW(n, b.x, b.y, b.z, rb); C.setX(n++, h); },
    drop(p, r, h = 0) { o.put(p, p, r, r, h); }, end() { g.instanceCount = n; A.needsUpdate = B.needsUpdate = C.needsUpdate = true; } };
    fluids.push(o);
    return o;
  }

  /** Punkt świata leżący „na obiektywie” (x, y w pikselach pola gry 0…1382 × 0…1080). */
  const lens = (x, y, z = 3) => { cam.updateMatrixWorld(); return V(x / 691 - 1, 1 - y / 540, 0.5).unproject(cam).sub(cam.position).normalize()
    .multiplyScalar(z / Math.cos(FOV * Math.PI / 360 * 0.6)).add(cam.position); };

  /** Tło jak w ilustracjach: mgła z poświatą i ciemne sylwetki. draw(ctx, w, h) – sylwetki czernią na 1024×800. */
  function backdrop({ glow = tint, mist = PAL.night, at = [0.5, 0.42], r = 0.42, draw = null, z = -7, k = 1 } = {}) {
    const S = 512, a = fbm(S, 21, 3, 5), b = fbm(S, 22, 6, 5), c = document.createElement('canvas'); c.width = 1024; c.height = 800;
    const x = c.getContext('2d'); if (draw) draw(x, 1024, 800);
    const sil = x.getImageData(0, 0, 1024, 800).data, G = rgb(glow), M = rgb(mist), cov = (S1, u, v) => sil[(Math.min(799, Math.floor(v * 800)) * 1024 + Math.min(1023, Math.floor(u * 1024))) * 4 + 3] / 255;
    const tx = mapTex(S, (i, px, py) => { const u = px / S, v = 1 - py / S, n = a[i] * 0.6 + b[i] * 0.4;
      const d = Math.hypot((u - at[0]) * 1.28, v - at[1]) / r, l = Math.exp(-d * d * 1.6) * clamp(0.1 + (n - 0.3) * 2.4) * 1.3, f = clamp(0.35 + (n - 0.35) * 1.6);
      const s = 1 - cov(0, u, v) * (0.93 - 0.25 * smooth(v)); return [0, 1, 2].map((q) => (M[q] * f * 0.55 + G[q] * l) * s).map((q) => clamp(q * k) ** (1 / 2.2)); }, true, false);
    const q = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: tx, toneMapped: false, depthTest: false, depthWrite: false, transparent: true, ...PRE }));
    const w = (CAM_Z - z) / CAM_Z * 1.12; q.scale.set(VIEW_W * w, VIEW_H * w, 1); q.position.z = z; q.renderOrder = -10; layers.back.add(q);
    return q;
  }

  /** Mokra kałuża na posadzce: r(t) – promień; kształt z fal, odbicie światła. y – wysokość posadzki. */
  function puddle({ y, x = 0, z = 0.5, color = 0x2a0306, sheen = 0x8f1a20, spec = 0xd8c2cc }) {
    const nt = mapTex(256, (i) => [n1[i], n2[i], 0]);
    const m = new THREE.ShaderMaterial({ uniforms: { r: { value: 0 }, n: { value: nt }, col: { value: new THREE.Vector3(...rgb(color)) }, sh: { value: new THREE.Vector3(...rgb(sheen)) },
      sp: { value: new THREE.Vector3(...rgb(spec)) }, rip: { value: 0 } }, transparent: true, depthWrite: false, ...PRE,
    vertexShader: 'varying vec2 p; void main() { p = position.xy; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: `uniform float r, rip; uniform sampler2D n; uniform vec3 col, sh, sp; varying vec2 p;
      void main() { float d = length(p), an = texture2D(n, p * .035 + .5).r * 2.4 + texture2D(n, p * .11).g * .7;
        float e = r * (.42 + .42 * an) - d; float m = smoothstep(0., .1, e) * step(.02, r); if (m < .01) discard;
        float w = texture2D(n, p * vec2(.05, .13) + rip * .02).r + .35 * sin(d * 5. - rip * 14.) * exp(-d * .5) * .3;
        float rim = smoothstep(.4, .0, e); vec3 c = col * (.5 + w) + sh * smoothstep(.5, .72, w) * .4 + sh * rim * .35 + sp * smoothstep(.72, .84, w) * .16;
        gl_FragColor = vec4(c * m, m); }` });
    const q = new THREE.Mesh(new THREE.PlaneGeometry(26, 26), m); q.rotation.x = -Math.PI / 2; q.position.set(x, y, z); q.renderOrder = 5; scene.add(q);
    return (radius, t) => { m.uniforms.r.value = radius; m.uniforms.rip.value = t; };
  }

  // --- materiały brył: żelazo / drewno / kość / skóra z szumem, matowe jak w ilustracjach
  const sa = fbm(512, 3, 4, 7), sb = fbm(512, 9, 8, 6), sc = fbm(512, 17, 32, 4);
  const bumpT = mapTex(512, (i) => { const v = sa[i] * 0.5 + sb[i] * 0.3 + sc[i] * 0.2; return [v, v, v]; });
  function mat(color, { stain = PAL.scab, stainK = 0.4, rough = 0.6, metal = 0.2, bump = 3, rep = 0.4, vary = 0.8, ...rest } = {}) {
    const c = rgb(color), s = rgb(stain), t = mapTex(512, (i) => { const r = clamp((sb[i] - 0.52) * 7) * stainK, m = 1 - vary / 2 + sa[i] * vary;
      return c.map((v, k) => ((v * (1 - r) + s[k] * r) * m) ** (1 / 2.2)); }, true), b = bumpT.clone();
    for (const x of [t, b]) { x.repeat.set(rep, rep); x.needsUpdate = true; }
    return new THREE.MeshStandardMaterial({ map: t, bumpMap: b, bumpScale: bump, roughness: rough, metalness: metal, ...rest });
  }
  const mesh = (g, m, parent = scene, x = 0, y = 0, z = 0) => { const q = new THREE.Mesh(g, m); q.position.set(x, y, z); q.castShadow = q.receiveShadow = true; parent.add(q); return q; };

  const state = { key: 1, back: 1, look: V(), pos: V(0, 0, CAM_Z), exposure: 1, fade: 1 };
  const dirty = [];
  let pose = () => {};
  function shot(t, j) {
    state.fade = 1; pose(t);
    cam.position.copy(state.pos); cam.lookAt(state.look); cam.setViewOffset(W, H, j[0], j[1], W, H); cam.updateMatrixWorld();
    key.intensity = keyI * state.key; back.intensity = 2.2 * state.back; back2.intensity = 1.6 * state.back;
    key.position.copy(keyPos).add(V(j[0] * 2, j[1] * 2, j[0]));
    renderer.setRenderTarget(bodyRT); renderer.clear(); renderer.render(scene, cam);
    for (const f of fluids.filter((q) => q.layer === 'body')) drawFluid(f, bodyRT);
  }
  function drawFluid(f, rt) {
    renderer.setRenderTarget(tmpRT); renderer.clear(); renderer.render(f.s, cam);
    f.res.uniforms.a.value = tmpRT.texture; pass(f.res, rt);
  }
  const layRT = new THREE.WebGLRenderTarget(W, H, { ...HF, depthBuffer: false });
  function frame(i, n) {
    const r = rng(500 + i);
    for (const k in acc) { renderer.setRenderTarget(acc[k]); renderer.clear(); }
    for (let s = 0; s < n; s++) {
      shot(Math.max(0, (i + 0.55 * (s + r()) / n) / FPS), [r() - 0.5, r() - 0.5]);
      const add = (tex, to) => { addM.uniforms.a.value = tex; addM.uniforms.k.value = 1 / n; pass(addM, to); };
      add(bodyRT.texture, acc.body);
      for (const k of ['back', 'front']) { renderer.setRenderTarget(layRT); renderer.clear(); renderer.render(layers[k], cam);
        if (k === 'front') for (const f of fluids.filter((q) => q.layer === 'front')) drawFluid(f, layRT);
        add(layRT.texture, acc[k]); }
    }
    const buf = new Uint8Array(W * H * 12), one = new Uint8Array(W * H * 4);
    ['back', 'body', 'front'].forEach((k, q) => { outM.uniforms.a.value = acc[k].texture; outM.uniforms.solid.value = k === 'body' ? 1 : 0; outM.uniforms.e.value = exposure * state.exposure; pass(outM, outRT);
      renderer.readRenderTargetPixels(outRT, 0, 0, W, H, one); buf.set(one, q * W * H * 4); });
    renderer.setRenderTarget(null);
    let s = ''; for (let k = 0; k < buf.length; k += 32768) s += String.fromCharCode.apply(null, buf.subarray(k, k + 32768));
    return btoa(s);
  }
  return { scene, cam, layers, key, state, puffs, fluid, lens, backdrop, puddle, mat, mesh, dirty,
    /** T – zdarzenia (s): hit, slow, out, end; fn(t) – cała poza sceny jako czysta funkcja czasu. */
    ready(T, fn) { pose = fn; return { T, frames: Math.round(T.end * FPS), frame }; } };
}

// --- strugi: kolejne porcje wyrzucane z jednego miejsca, spięte w linę, która się rozciąga i rwie
export function strand(o, r) {
  const n = o.n || 24, kn = [...Array(6)].map(() => [r() - 0.5, r() - 0.5, r() - 0.5, r()]), wave = (i, c) => { const u = i / n * 4.999, k = Math.floor(u); return lerp(kn[k][c], kn[k + 1][c], smooth(u - k)); };
  // odchylenie płynne wzdłuż strugi (sąsiednie porcje lecą razem) – inaczej robi się z niej kłąb
  const q = [...Array(n + 1)].map((_, i) => ({ dv: V(wave(i, 0), wave(i, 1), wave(i, 2)).multiplyScalar(o.wob * 2), k: 0.65 + wave(i, 3) * 0.7 + r() * 0.15, sp: 1 - 0.4 * i / n }));
  const at = (i, t, out) => { const born = o.t0 + o.dur * i / n, a = t - born; if (a < 0) return null;
    const d = (1 - Math.exp(-o.drag * a)) / o.drag, p = q[i], w = Math.sin(i * 0.9 + (o.ph || 0)) * o.wob * 0.25;
    return out.copy(typeof o.p === 'function' ? o.p(born) : o.p).addScaledVector(o.v, d * p.sp).addScaledVector(p.dv, d * 0.4).add(V(w * d, -0.5 * o.g * a * a, w * d)); };
  const A = V(), B = V();
  /** Rysuje strugę w płynie `f`; floor – wysokość posadzki (nie przechodzi przez nią). */
  return (f, t, floor = -99) => {
    for (let i = 0; i < n; i++) { const b = at(i, t, B); if (!b) continue; const a0 = at(i + 1, t, A) || (t < o.t0 + o.dur ? A.copy(typeof o.p === 'function' ? o.p(t) : o.p) : null);
      const age = t - o.t0 - o.dur * i / n, life = clamp(1 - (age - o.life * q[i].k) / 0.25); if (life <= 0 || b.y < floor) continue;
      const base = o.r * q[i].k * (1 - 0.5 * i / n) * life;
      if (a0 && a0.y > floor) { const L = a0.distanceTo(b), k = clamp(1.25 - L / (o.snap || 1.1)); if (k > 0.05) { f.put(a0, b, base * (0.35 + 0.65 * k), base * (0.35 + 0.65 * k), o.heat || 0); continue; } }
      f.drop(b, base * 0.9, o.heat || 0); } };
}
/** Krople rozbryzgu: lecą po łuku, wydłużone wzdłuż lotu. list = [{ p, v, r, t0, g, drag, life }] */
export function drops(list) {
  const P = V(), Q = V(), at = (d, a, o) => { const k = (1 - Math.exp(-d.drag * a)) / d.drag; return o.copy(d.p).addScaledVector(d.v, k).add(V(0, -0.5 * d.g * a * a, 0)); };
  return (f, t, floor = -99) => { for (const d of list) { const a = t - d.t0; if (a < 0 || a > d.life) continue;
    at(d, a, P); if (P.y < floor) continue; at(d, Math.max(0, a - (d.tail ?? 0.02)), Q); const s = d.r * smooth(clamp((d.life - a) / 0.15)); f.put(P, Q, s, s * 0.35, d.heat || 0); } };
}
