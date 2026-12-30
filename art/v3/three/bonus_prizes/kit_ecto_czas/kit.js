// Wspólny warsztat gładkich pokazów Ektoplazmy (big_souls) i Czasu (big_sand): światło, metal, tusz, płaszczyzny 2D, zapis klatek.
// Przeniesione z ../../demon_capsule/scene.js (ten sam wygląd); połysk metalu nieco słabszy. Jednostka = 210 px gry przy z = 0.
import * as THREE from 'three';
import * as MAT from '/mat_presets.js';
export { THREE };
/** Preset wyglądu matowego (`--mat=mat_b2`, ../../demon_capsule/mat_presets.json); null = wersja lśniąca. */
export const P = await MAT.loadPreset(new URLSearchParams(location.search).get('mat')), DT = P ? P.detail : null, GL = P ? { ...P.glow, rays: P.glow.rays * 0.35 } : { light: 1, rays: 1, ring: 1 };
export const PX = 210, SS = 2, GLOW = [1200, 960], GLOW_K = 1000 / 1200;  // glow: 1000×800 → pack.py 500×400
export const col = (v) => new THREE.Color(v);
export const R = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: false });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.autoClear = true;
export const NOISE = /* glsl */`
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*f*(f*(f*6.-15.)+10.); return mix(mix(h21(i), h21(i+vec2(1,0)), f.x), mix(h21(i+vec2(0,1)), h21(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float s = 0., a = .5; for (int i = 0; i < 5; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1; a *= .5; } return s; }`;
function environment() {
  const s = new THREE.Scene(), pm = new THREE.PMREMGenerator(R);
  const room = new THREE.Mesh(new THREE.SphereGeometry(20, 32, 16), new THREE.ShaderMaterial({ side: THREE.BackSide,
    vertexShader: 'varying vec3 d; void main(){ d = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'varying vec3 d; void main(){ vec3 n = normalize(d); vec3 c = mix(vec3(.012,.010,.016), vec3(.085,.080,.105), smoothstep(-.4,.9,n.y)); c += vec3(.02,.05,.03) * smoothstep(.2,-1.,n.y); gl_FragColor = vec4(c, 1.); }' }));
  s.add(room);
  const lamp = (w, hh, c, k, pos) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, hh), new THREE.MeshBasicMaterial({ color: col(c).multiplyScalar(k), side: THREE.DoubleSide })); m.position.set(...pos); m.lookAt(0, 0, 0); s.add(m); };
  lamp(5, 9, 0xffe6cf, 7, [-9, 6, 7]);
  lamp(2.2, 10, 0x9fb0d8, 2.6, [10, 2, 3]);
  lamp(9, 2.5, 0xffd9b8, 2.0, [-1, 11, 1]);
  lamp(3, 6, 0xa8b4d0, 1.0, [4, 1, 11]);
  return pm.fromScene(s, 0.02).texture;
}
function grime(seed, scratch) {  // mapa chropowatości i wypukłości: plamy, rysy, wżery
  const c = document.createElement('canvas'); c.width = 1024; c.height = 512; const x = c.getContext('2d');
  let s = seed; const r = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
  x.fillStyle = '#808080'; x.fillRect(0, 0, 1024, 512);
  for (let i = 0; i < 900; i++) { const v = r() > 0.5 ? 255 : 0; x.fillStyle = `rgba(${v},${v},${v},${0.015 + 0.05 * r()})`; x.beginPath(); x.ellipse(r() * 1024, r() * 512, 6 + 50 * r(), 3 + 22 * r(), r() * 3, 0, 7); x.fill(); }
  for (let i = 0; i < scratch; i++) { const v = r() > 0.4 ? 230 : 20; x.strokeStyle = `rgba(${v},${v},${v},${0.10 + 0.25 * r()})`; x.lineWidth = 0.6 + 1.2 * r(); const a = r() * 1024, b = r() * 512, l = 15 + 90 * r(), q = (r() - 0.5) * 1.2; x.beginPath(); x.moveTo(a, b); x.quadraticCurveTo(a + l * 0.5, b + l * q * 0.5 + 5 * r(), a + l, b + l * q); x.stroke(); }
  for (let i = 0; i < 160; i++) { x.fillStyle = `rgba(0,0,0,${0.2 + 0.4 * r()})`; x.beginPath(); x.arc(r() * 1024, r() * 512, 0.8 + 2.2 * r(), 0, 7); x.fill(); }
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; return t;
}
const map1 = grime(11, 130), map2 = grime(77, 60);
export { map1, map2 };
export const metal = (color, rough, map, bump = 0.5) => new THREE.MeshPhysicalMaterial({ color, metalness: 1, roughness: rough, roughnessMap: map, bumpMap: map, bumpScale: bump, clearcoat: 0.08, clearcoatRoughness: 0.6, side: THREE.DoubleSide });
export const paint = (color, rough, map = map2) => new THREE.MeshPhysicalMaterial({ color, metalness: 0, roughness: rough, roughnessMap: map, bumpMap: map, bumpScale: 0.6, side: THREE.DoubleSide });
export const flat3 = (color, map = null) => MAT.matte(THREE, P, color, map);  // materiał matowy – tylko z presetem
/** Jak flat3, ale z równą granicą tonów – na duże płaskie powierzchnie (nierówna robiłaby na nich plamy). */
export const even = (color) => MAT.matte(THREE, { ...P, name: `${P.name}_even`, tone: { ...P.tone, brush: 0.05 } }, color);
export const STEEL = P ? flat3(P.metal.steel) : metal(0xaeadb6, 0.68, map1), STEEL2 = P ? flat3(P.metal.steel2) : metal(0x7f7e8a, 0.70, map1), BRASS = P ? flat3(P.metal.brass) : metal(0xcf9a4c, 0.56, map2, 0.4), DARK = P ? flat3('#26262e') : metal(0x24242c, 0.9, map2);
export const INK = new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: { w: { value: P ? P.light.ink : 0.0125 }, dz: { value: P ? 0.035 : 0.01 } },
  vertexShader: 'uniform float w, dz; void main(){ vec4 p = modelViewMatrix * vec4(position, 1.); vec3 n = normalize(normalMatrix * normal); p.xy += n.xy * w; p.z -= dz; gl_Position = projectionMatrix * p; }',
  fragmentShader: 'void main(){ gl_FragColor = vec4(.0048, .0045, .0062, 1.); }' });
export function add(to, geo, mat, x = 0, y = 0, z = 0, ink = true) {
  const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); to.add(m);
  if (ink) { const o = new THREE.Mesh(geo, INK); m.add(o); }
  return m;
}
/** Profil [promień, y] obrócony wokół osi Y. */
export const lathe = (to, prof, mat, x = 0, y = 0, ink = true) => {  // gładki profil przez punkty
  const c = new THREE.CatmullRomCurve3(prof.map((p) => new THREE.Vector3(p[0], p[1], 0)), false, 'catmullrom', 0.35).getPoints(90);
  return add(to, new THREE.LatheGeometry(c.map((p) => new THREE.Vector2(Math.max(p.x, 0.0001), p.y)), 128), mat, x, y, 0, ink);
};
export const hoop = (to, y, r, w, mat = BRASS) => { if (P && !DT.thin && w < 0.03) return null; const m = add(to, new THREE.TorusGeometry(r, w, 28, 160), mat, 0, y); m.rotation.x = Math.PI / 2; return m; };
export const rivets = (to, n, r, y, s, mat) => { if (P && !DT.rivets) return; for (let i = 0; i < n; i++) { const a = (i + 0.5) / n * Math.PI * 2; add(to, new THREE.SphereGeometry(s, 16, 12), mat, Math.sin(a) * r, y, Math.cos(a) * r); } };
export const quad = new THREE.PlaneGeometry(2, 2);
export const PLANE = (hx, hy) => `varying vec2 p; void main(){ p = position.xy * vec2(${hx.toFixed(5)}, ${hy.toFixed(5)}); gl_Position = vec4(position.xy, 0., 1.); }`;
export const PRE = { transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor };
export const SMOKE = /* glsl */`uniform int np; uniform vec4 pf[40]; uniform float seed[40]; uniform float t;
  float dens(vec2 p){ vec2 w = vec2(fbm(p * 2.3 + vec2(0., -t * 1.3)), fbm(p * 2.3 + vec2(9., t * 1.1))) - .5; float s = 0.; p += w * .34;
    for (int i = 0; i < 40; i++) { if (i >= np) break; vec2 v = (p - pf[i].xy) / pf[i].z; float d = dot(v, v); if (d < 5.) s += pf[i].w * exp(-d * 1.9); }
    if (s < .01) return 0.;
    float f = fbm(p * 4.6 + w * 2.4 + vec2(0., -t * 1.9)); return smoothstep(.12, 1.75, s * (.40 + 1.45 * f) - (1. - f) * .38); }
  vec4 smoke(vec2 p, float glow){ float d = dens(p); if (d <= 0.) return vec4(0.); float l = d - dens(p + vec2(-.075, .085)), b = d - dens(p + vec2(.05, -.11));
    vec3 c = vec3(.007, .015, .009) + vec3(.040, .105, .044) * d + vec3(.17, .32, .15) * clamp(l * 1.7, 0., 1.) + vec3(.05, .20, .06) * clamp(b * 1.3, 0., 1.) * (.6 + glow);
    float A = clamp(d * 1.25, 0., .93); return vec4(c * A, A); }`;
export const pfU = (t) => ({ np: { value: 0 }, pf: { value: Array.from({ length: 40 }, () => new THREE.Vector4()) }, seed: { value: new Array(40).fill(0) }, t });
const V4 = (n) => Array.from({ length: n }, () => new THREE.Vector4());
export const vecs = V4;

/** Scena bryły na płótnie size [px gry]: kamera, światła jak w kapsule. */
export function stage(size) {
  const scene = new THREE.Scene(), D = 12, hx = size[0] / PX / 2, hy = size[1] / PX / 2;
  scene.environment = environment();
  const cam = new THREE.PerspectiveCamera(2 * Math.atan(hy / D) * 180 / Math.PI, size[0] / size[1], 1, 40); cam.position.z = D;
  const key = new THREE.DirectionalLight(0xffe4cc, 1.7), rim = new THREE.DirectionalLight(0x8ea6d8, 0.9);
  key.position.set(-4, 6, 6); rim.position.set(6, 2, -3); scene.add(key, rim); if (P) MAT.lights(P, key, rim, scene, THREE);
  const body = rt(size[0] * SS, size[1] * SS), glow = rt(GLOW[0] * GLOW_K, GLOW[1] * GLOW_K), glowScene = new THREE.Scene();
  const at = (o, v = [0, 0, 0]) => { const q = o.localToWorld(new THREE.Vector3(...v)).project(cam); return [q.x * hx, q.y * hy]; };  // punkt bryły na płaszczyźnie obrazu
  const layer = (uniforms, fragmentShader, order) => { const m = new THREE.Mesh(quad, new THREE.ShaderMaterial({ ...PRE, uniforms, vertexShader: PLANE(hx, hy), fragmentShader })); m.frustumCulled = false; m.renderOrder = order; scene.add(m); return m; };
  const back = (uniforms, fragmentShader) => glowScene.add(new THREE.Mesh(quad, new THREE.ShaderMaterial({ ...PRE, uniforms, vertexShader: PLANE(GLOW[0] / PX / 2, GLOW[1] / PX / 2), fragmentShader })));
  const shot = () => { R.setRenderTarget(body); R.clear(); R.render(scene, cam); const b = save(body, 1); R.setRenderTarget(glow); R.clear(); R.render(glowScene, flat); return { body: b, glow: save(glow, 0) }; };
  return { scene, cam, hx, hy, at, layer, back, shot };
}

// --- zapis: premultiplikowany HDR → tonowanie → barwa prosta z alfą ---
const rt = (w, hh) => new THREE.WebGLRenderTarget(w, hh, { type: THREE.HalfFloatType, format: THREE.RGBAFormat, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, samples: 0 });
const post = new THREE.Scene(), flat = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), postU = { m: { value: null }, tone: { value: 1 } };
post.add(new THREE.Mesh(quad, new THREE.ShaderMaterial({ uniforms: postU, depthTest: false, blending: THREE.NoBlending, vertexShader: 'varying vec2 u; void main(){ u = uv; gl_Position = vec4(position.xy, 0., 1.); }',
  fragmentShader: `uniform sampler2D m; uniform float tone; varying vec2 u; void main(){ vec4 v = texture2D(m, u); vec3 c = v.rgb;
    float M = max(c.r, max(c.g, c.b)), A = clamp(max(v.a, 1. - exp(-M * 1.6)), 0., 1.); if (A < .002) { gl_FragColor = vec4(0.); return; } c /= A;
    if (tone > .5) c = clamp(c * (2.51 * c + .03) / (c * (2.43 * c + .59) + .14), 0., 1.); else c = c / (1. + max(0., max(c.r, max(c.g, c.b)) - .6) * .7);
    c = mix(c * 12.92, 1.055 * pow(max(c, 0.), vec3(1. / 2.4)) - .055, step(.0031308, c)); gl_FragColor = vec4(clamp(c, 0., 1.), A); }` })));
function save(target, tone) {
  R.setRenderTarget(null); R.setSize(target.width, target.height, false); postU.m.value = target.texture; postU.tone.value = tone; R.render(post, flat);
  return R.domElement.toDataURL('image/png');
}
