// Wspólny warsztat gładkich pokazów nagród (jackpot, schemat): renderer, światło otoczenia, metal z brudem, tusz, łuna, zapis.
// Jednostka = 210 px gry przy z = 0. Technika jak w ../demon_capsule/, metal mniej lśniący.
import * as THREE from 'three';
import { loadPreset, matte } from '/mat/mat_presets.js';

/** Preset matowy z adresu (`?mat=mat_b2`) albo null – wtedy wersja błyszcząca. */
export const P = await loadPreset(new URLSearchParams(location.search).get('mat'));

export const PX = 210, SS = 2, D = 12;
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = (u) => u * u * (3 - 2 * u), outC = (u) => 1 - (1 - u) ** 3, lerp = (a, b, k) => a + (b - a) * k;
/** Sprężyna tłumiona 0 → 1 z przestrzałem; `ring` – drganie gasnące wokół zera. */
export const spring = (t, f, d) => (t <= 0 ? 0 : 1 - Math.exp(-t * d) * (Math.cos(t * f * 6.2832) + d / (f * 6.2832) * Math.sin(t * f * 6.2832)));
export const ring = (t, f, d) => (t <= 0 ? 0 : Math.sin(t * f * 6.2832) * Math.exp(-t * d));
export const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };
const noise = /* glsl */`
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*f*(f*(f*6.-15.)+10.); return mix(mix(h21(i), h21(i+vec2(1,0)), f.x), mix(h21(i+vec2(0,1)), h21(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float s = 0., a = .5; for (int i = 0; i < 5; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1; a *= .5; } return s; }`;
export const NOISE = P ? noise.replace('i < 5', `i < ${P.detail.noise}`).replace('return s; }', `return s * ${(0.96875 / (1 - 0.5 ** P.detail.noise)).toFixed(5)}; }`) : noise;

export const R = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: false });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.autoClear = true;
R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap;

/** Ciemna piwnica: ciepła lampa z lewej-góry, zimny pas z prawej. */
export function environment(k = 1) {
  const s = new THREE.Scene(), pm = new THREE.PMREMGenerator(R);
  s.add(new THREE.Mesh(new THREE.SphereGeometry(20, 32, 16), new THREE.ShaderMaterial({ side: THREE.BackSide,
    vertexShader: 'varying vec3 d; void main(){ d = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'varying vec3 d; void main(){ vec3 n = normalize(d); gl_FragColor = vec4(mix(vec3(.014,.012,.018), vec3(.095,.085,.110), smoothstep(-.4,.9,n.y)), 1.); }' })));
  const lamp = (w, hh, c, i, pos) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, hh), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(i * k), side: THREE.DoubleSide })); m.position.set(...pos); m.lookAt(0, 0, 0); s.add(m); };
  lamp(6, 9, 0xffe6cf, 5, [-9, 6, 7]); lamp(2.2, 10, 0x9fb0d8, 2.2, [10, 2, 3]); lamp(9, 2.5, 0xffd9b8, 1.8, [-1, 11, 1]); lamp(4, 6, 0xa8b4d0, 0.8, [4, 1, 11]);
  return pm.fromScene(s, 0.03).texture;
}
/** Kamera dla płótna `w`×`hh` px gry: płaszczyzna z = 0 w skali 1. */
export function camera(w, hh) {
  const c = new THREE.PerspectiveCamera(2 * Math.atan(hh / PX / 2 / D) * 180 / Math.PI, w / hh, 1, 60);
  c.position.z = D; return c;
}
export function sun(color, k, pos, shadow = 0, half = 3) {
  const l = new THREE.DirectionalLight(color, k); l.position.set(...pos);
  if (shadow) { l.castShadow = true; l.shadow.mapSize.set(shadow, shadow); Object.assign(l.shadow.camera, { left: -half, right: half, top: half, bottom: -half, near: 0.5, far: 24 }); l.shadow.radius = 5; l.shadow.bias = -0.0006; l.shadow.normalBias = 0.012; }
  return l;
}
export function canvas(w, hh, paint) {
  const c = document.createElement('canvas'); c.width = w; c.height = hh; const x = c.getContext('2d'); paint(x, w, hh); return c;
}
export function texture(c, srgb = false) {
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t;
}
/** Mapa chropowatości i wypukłości: plamy, rysy, wżery. */
export function grime(seed, scratch) {
  return texture(canvas(1024, 1024, (x) => {
    let s = seed; const r = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
    x.fillStyle = '#8c8c8c'; x.fillRect(0, 0, 1024, 1024);
    for (let i = 0; i < 1400; i++) { const v = r() > 0.5 ? 255 : 0; x.fillStyle = `rgba(${v},${v},${v},${0.012 + 0.04 * r()})`; x.beginPath(); x.ellipse(r() * 1024, r() * 1024, 8 + 60 * r(), 5 + 34 * r(), r() * 3, 0, 7); x.fill(); }
    for (let i = 0; i < scratch; i++) { const v = r() > 0.4 ? 230 : 20; x.strokeStyle = `rgba(${v},${v},${v},${0.08 + 0.20 * r()})`; x.lineWidth = 0.6 + 1.2 * r(); const a = r() * 1024, b = r() * 1024, l = 15 + 90 * r(), q = (r() - 0.5) * 1.6; x.beginPath(); x.moveTo(a, b); x.quadraticCurveTo(a + l * 0.5, b + l * q * 0.5 + 5 * r(), a + l, b + l * q); x.stroke(); }
    for (let i = 0; i < 140; i++) { x.fillStyle = `rgba(0,0,0,${0.15 + 0.3 * r()})`; x.beginPath(); x.arc(r() * 1024, r() * 1024, 0.8 + 2 * r(), 0, 7); x.fill(); }
  }));
}
export const metal = (color, rough, map, o = {}) => new THREE.MeshStandardMaterial({ color, metalness: 0.92, roughness: rough, roughnessMap: map, bumpMap: map, bumpScale: 0.5, envMapIntensity: 0.9, ...o });
/** Matowy materiał presetu w płaskich tonach; `map` – barwa z obrazka, `p` – preset z poprawkami sceny. */
export function flatMat(color, map = null, p = P) {
  const m = matte(THREE, p, color), base = m.onBeforeCompile;
  if (!map) return m;
  m.map = map;
  m.onBeforeCompile = (s) => { base(s); const i = s.fragmentShader.indexOf('const vec3 LW'); s.fragmentShader = s.fragmentShader.slice(0, i) + s.fragmentShader.slice(i).replace(/\bdiffuse\b/g, 'diffuseColor.rgb'); };
  const key = `${m.customProgramCacheKey()}_map_${JSON.stringify(p.tone)}`; m.customProgramCacheKey = () => key;
  return m;
}
/** Kontur tuszem: odwrócona, powiększona kopia. */
export const INK = new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: { w: { value: P ? P.light.ink : 0.013 } },
  vertexShader: `uniform float w; void main(){ vec4 q = vec4(position, 1.); vec3 m = normal;
    #ifdef USE_INSTANCING
      q = instanceMatrix * q; m = mat3(instanceMatrix) * m;
    #endif
    vec4 p = modelViewMatrix * q; p.xy += normalize(normalMatrix * m).xy * w; p.z -= .015; gl_Position = projectionMatrix * p; }`,
  fragmentShader: 'void main(){ gl_FragColor = vec4(.0048, .0045, .0062, 1.); }' });
export function add(to, geo, mat, pos = [0, 0, 0], ink = true) {
  const m = new THREE.Mesh(geo, mat); m.position.set(...pos); m.castShadow = m.receiveShadow = true; to.add(m);
  if (ink) m.add(new THREE.Mesh(geo, INK));
  return m;
}
export const lathe = (prof, seg = 96, curve = true) => {
  if (prof[0][1] > prof[prof.length - 1][1]) prof = [...prof].reverse();  // od dołu do góry – normalne na zewnątrz
  const c = curve ? new THREE.CatmullRomCurve3(prof.map((p) => new THREE.Vector3(p[0], p[1], 0)), false, 'catmullrom', 0.35).getPoints(70) : prof.map((p) => ({ x: p[0], y: p[1] }));
  return new THREE.LatheGeometry(c.map((p) => new THREE.Vector2(Math.max(p.x, 0.0001), p.y)), seg);
};
export const quad = new THREE.PlaneGeometry(2, 2), flat = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1);
export const PRE = { transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor };
/** Pełnokadrowy shader na płótnie `w`×`hh` px gry; `p` – jednostki sceny. */
export function sheet(w, hh, uniforms, fragmentShader) {
  const m = new THREE.Mesh(quad, new THREE.ShaderMaterial({ ...PRE, uniforms, fragmentShader: `${NOISE} varying vec2 p; ${fragmentShader}`,
    vertexShader: `varying vec2 p; void main(){ p = position.xy * vec2(${(w / PX / 2).toFixed(5)}, ${(hh / PX / 2).toFixed(5)}); gl_Position = vec4(position.xy, 0., 1.); }` }));
  m.frustumCulled = false; return m;
}
/** Punkty światła [x, y, r, jasność] dla shaderów. */
export const spots = (n) => ({ np: { value: 0 }, pt: { value: Array.from({ length: n }, () => new THREE.Vector4()) } });
export function setSpots(u, list) { const n = u.pt.value.length; u.np.value = Math.min(n, list.length); list.slice(0, n).forEach((q, j) => u.pt.value[j].set(...q)); }

export const target = (w, hh) => new THREE.WebGLRenderTarget(w, hh, { type: THREE.HalfFloatType, format: THREE.RGBAFormat, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter });
const post = new THREE.Scene(), postU = { m: { value: null }, tone: { value: 1 } };
post.add(new THREE.Mesh(quad, new THREE.ShaderMaterial({ uniforms: postU, depthTest: false, blending: THREE.NoBlending, vertexShader: 'varying vec2 u; void main(){ u = uv; gl_Position = vec4(position.xy, 0., 1.); }',
  fragmentShader: `uniform sampler2D m; uniform float tone; varying vec2 u; void main(){ vec4 v = texture2D(m, u); vec3 c = v.rgb;
    float M = max(c.r, max(c.g, c.b)), A = clamp(max(v.a, 1. - exp(-M * 1.6)), 0., 1.); if (A < .002) { gl_FragColor = vec4(0.); return; } c /= A;
    if (tone > .5) c = clamp(c * (2.51 * c + .03) / (c * (2.43 * c + .59) + .14), 0., 1.); else c = c / (1. + max(0., max(c.r, max(c.g, c.b)) - .6) * .7);
    c = mix(c * 12.92, 1.055 * pow(max(c, 0.), vec3(1. / 2.4)) - .055, step(.0031308, c)); gl_FragColor = vec4(clamp(c, 0., 1.), A); }` })));
/** Obraz sceny → PNG (barwa prosta z alfą); tone 1 – bryła (ACES), 0 – łuna. */
export function shot(scene, cam, rt, tone) {
  R.setRenderTarget(rt); R.clear(); R.render(scene, cam); R.setRenderTarget(null);
  R.setSize(rt.width, rt.height, false); postU.m.value = rt.texture; postU.tone.value = tone; R.render(post, flat);
  return R.domElement.toDataURL('image/png');
}
