// Wspólny warsztat pokazów z metalu (big_coin, big_scrap): światło, materiały, ruch z fizyki, iskry, łuna i zapis klatki.
// Klatka `body` = SUB podklatek z przesunięciem o ułamek piksela – razem wygładzanie krawędzi i smuga ruchu (pół czasu klatki).
import * as THREE from 'three';
import * as MAT from '/mat/mat_presets.js';
/** Preset wyglądu z ../../demon_capsule/mat_presets.json (`--mat=mat_b2` – wersja w grze); null = wersja błyszcząca. */
export const P = await MAT.loadPreset(new URLSearchParams(location.search).get('mat'));
export const PX = 210, BODY = [1000, 1000], GLOW = [1200, 960], FPS = 30, SUB = Number(new URLSearchParams(location.search).get('sub') || 9);
const SHUTTER = 0.5 / FPS, D = 12, PITCH = 0.27;
export const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), seg = (t, a, b) => clamp((t - a) / (b - a)), smooth = (u) => u * u * (3 - 2 * u);
export const col = (v, k = 1) => new THREE.Color(v).multiplyScalar(k);
const R = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: false });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap; R.shadowMap.autoUpdate = false;
export const NOISE = /* glsl */`
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*f*(f*(f*6.-15.)+10.); return mix(mix(h21(i), h21(i+vec2(1,0)), f.x), mix(h21(i+vec2(0,1)), h21(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float s = 0., a = .5; for (int i = 0; i < ${P ? P.detail.noise : 5}; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1; a *= .5; } return s${P ? ` * ${MAT.f(0.96875 / (1 - 0.5 ** P.detail.noise))}` : ''}; }`;  // mat: mniej oktaw, ta sama średnia

export const scene = new THREE.Scene();
const half = BODY[1] / PX / 2;
export const cam = new THREE.PerspectiveCamera(2 * Math.atan(half / D) * 180 / Math.PI, BODY[0] / BODY[1], 1, 40);
cam.position.set(0, D * Math.sin(PITCH), D * Math.cos(PITCH)); cam.lookAt(0, 0, 0); cam.updateMatrixWorld();
const RIGHT = new THREE.Vector3(1, 0, 0), UP = new THREE.Vector3(0, Math.cos(PITCH), -Math.sin(PITCH));
/** Punkt świata → płaszczyzna obrazu (jednostki 210 px od środka). */
export const flatOf = (x, y, z) => { const v = new THREE.Vector3(x, y, z).project(cam); return [v.x * half, v.y * half]; };

/** Ciemna piwnica: lampa z lewej-góry, chłodny pas z prawej; `low` – barwa odbicia od dołu. */
export function environment(low, fill = 1) {
  const s = new THREE.Scene(), pm = new THREE.PMREMGenerator(R);
  s.add(new THREE.Mesh(new THREE.SphereGeometry(20, 32, 16), new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: { low: { value: low }, k: { value: fill } },
    vertexShader: 'varying vec3 d; void main(){ d = normalize(position); gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
    fragmentShader: 'uniform vec3 low; uniform float k; varying vec3 d; void main(){ vec3 n = normalize(d); vec3 c = mix(vec3(.012,.010,.014), vec3(.105,.095,.110), smoothstep(-.5,.9,n.y)) * k; c += low * smoothstep(.3,-1.,n.y); gl_FragColor = vec4(c, 1.); }' })));
  const lamp = (w, hh, c, k, pos) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, hh), new THREE.MeshBasicMaterial({ color: col(c, k), side: THREE.DoubleSide })); m.position.set(...pos); m.lookAt(0, 0, 0); s.add(m); };
  lamp(5, 8, 0xffe6cf, 6, [-9, 7, 6]); lamp(2.2, 9, 0x9fb0d8, 2.2, [10, 2, 3]); lamp(9, 2.5, 0xffd9b8, 2.2, [-1, 11, 1]); lamp(6, 3.2, 0xffdcb8, 1.5, [-3.5, 3.2, 10]); lamp(2, 5, 0xa8b4d0, 0.8, [5, 1, 10]);
  scene.environment = pm.fromScene(s, 0.02).texture;
}
export const key = new THREE.DirectionalLight(0xffe4cc, 2.2), rim = new THREE.DirectionalLight(0x8ea6d8, 0.8), burst = new THREE.PointLight(0xffffff, 0, 9, 1.5);
key.position.set(-4.2, 8, 5); rim.position.set(6, 2.5, -4); key.castShadow = true; key.shadow.mapSize.set(2048, 2048); key.shadow.bias = -0.0006; key.shadow.normalBias = 0.012; key.shadow.radius = 3;
Object.assign(key.shadow.camera, { left: -3.4, right: 3.4, top: 4, bottom: -3, near: 1, far: 20 });
scene.add(key, rim, burst);
if (P) MAT.lights(P, key, rim, scene, THREE);
/** Matowy materiał presetu; barwa z mapy i z InstancedMesh (`matte` zna tylko jednolitą `color`). */
export function matte(color, map = null, gain = 1) {  // gain < 1: więcej cienia na bryle zwróconej prosto do lampy
  const m = MAT.matte(THREE, P, color), base = m.onBeforeCompile; m.map = map;
  m.onBeforeCompile = (s) => { base(s); s.fragmentShader = s.fragmentShader.replace(/dot\(diffuse, LW\)/, 'dot(diffuseColor.rgb, LW)').replace('LW) / la, q', `LW) / la * ${MAT.f(gain)}, q`).replace('mix(diffuse / la', 'mix(diffuseColor.rgb / la').replace('vec3(la * 1.6) + diffuse)', 'vec3(la * 1.6) + diffuseColor.rgb)')
    .replace('br(vBr * vec3(14., 34., 14.) + 7.) * .35', '.175'); };  // lica są płaskie: tylko duże plamy pędzla, bez drobnych łat
  m.customProgramCacheKey = () => `matte_map_${P.name}_${gain}`;
  return m;
}

/** Plamy, rysy i wżery: mapa chropowatości i wypukłości. */
export function grime(seed, scratch, w = 1024, hh = 512) {
  const c = document.createElement('canvas'); c.width = w; c.height = hh; const x = c.getContext('2d');
  let s = seed; const r = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
  x.fillStyle = '#808080'; x.fillRect(0, 0, w, hh);
  for (let i = 0; i < 900; i++) { const v = r() > 0.5 ? 255 : 0; x.fillStyle = `rgba(${v},${v},${v},${0.015 + 0.05 * r()})`; x.beginPath(); x.ellipse(r() * w, r() * hh, 6 + 50 * r(), 3 + 22 * r(), r() * 3, 0, 7); x.fill(); }
  for (let i = 0; i < scratch; i++) { const v = r() > 0.4 ? 230 : 20; x.strokeStyle = `rgba(${v},${v},${v},${0.10 + 0.25 * r()})`; x.lineWidth = 0.6 + 1.2 * r(); const a = r() * w, b = r() * hh, l = 15 + 90 * r(), q = (r() - 0.5) * 1.6; x.beginPath(); x.moveTo(a, b); x.quadraticCurveTo(a + l * 0.5, b + l * q * 0.5 + 5 * r(), a + l, b + l * q); x.stroke(); }
  for (let i = 0; i < 160; i++) { x.fillStyle = `rgba(0,0,0,${0.2 + 0.4 * r()})`; x.beginPath(); x.arc(r() * w, r() * hh, 0.8 + 2.2 * r(), 0, 7); x.fill(); }
  return c;
}
export const tex = (c, srgb = false) => { const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; t.anisotropy = 8; if (srgb) t.colorSpace = THREE.SRGBColorSpace; return t; };
/** Tusz: odwrócona, powiększona kopia bryły (działa też dla InstancedMesh). */
export const INK = (w = 0.0125) => new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: { w: { value: P ? w * P.light.ink / 0.0125 : w }, dz: { value: P ? 0.035 : 0.012 } },
  vertexShader: `uniform float w, dz; void main(){ vec4 q = vec4(position, 1.); vec3 n = normal;
    #ifdef USE_INSTANCING
      q = instanceMatrix * q; n = mat3(instanceMatrix) * n;
    #endif
    vec4 p = modelViewMatrix * q; n = normalize(normalMatrix * n); p.xy += n.xy * w; p.z -= dz; gl_Position = projectionMatrix * p; }`,
  fragmentShader: 'void main(){ gl_FragColor = vec4(.0048, .0042, .0058, 1.); }' });

/** Ruch z fizyki: at(t, i, matrix) – false, gdy bryły jeszcze nie ma. */
export async function moves(url) {
  const m = await (await fetch(url)).json(), raw = Uint8Array.from(atob(m.data), (c) => c.charCodeAt(0)), a = new Int16Array(raw.buffer);
  const pa = new THREE.Vector3(), pb = new THREE.Vector3(), qa = new THREE.Quaternion(), qb = new THREE.Quaternion();
  const read = (k, i, p, q) => { const o = (k * m.count + i) * 7; if (!a[o + 6] && a[o + 1] === 32767) return false; p.set(a[o], a[o + 1], a[o + 2]).divideScalar(4000); q.set(a[o + 3], a[o + 4], a[o + 5], a[o + 6]).normalize(); return true; };
  return { ...m, at(t, i, p, q) {
    const f = clamp(t * m.rate, 0, m.frames - 1.001), k = Math.floor(f);
    if (t < m.born[i] || !read(k + 1, i, pb, qb)) return false;
    if (!read(k, i, pa, qa)) { pa.copy(pb); qa.copy(qb); }
    p.lerpVectors(pa, pb, f - k); q.slerpQuaternions(qa, qb, f - k); return true;
  } };
}

// --- iskry: smugi w płaszczyźnie obrazu, zasłaniane przez bryły ---
const MAXS = 260, sg = new THREE.BufferGeometry(), sp = new Float32Array(MAXS * 12), sc = new Float32Array(MAXS * 12), su = new Float32Array(MAXS * 8), si = [];
for (let i = 0; i < MAXS; i++) { su.set([0, -1, 0, 1, 1, -1, 1, 1], i * 8); si.push(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 1, i * 4 + 3, i * 4 + 2); }
sg.setAttribute('position', new THREE.BufferAttribute(sp, 3)); sg.setAttribute('c', new THREE.BufferAttribute(sc, 3)); sg.setAttribute('u', new THREE.BufferAttribute(su, 2)); sg.setIndex(si);
const sparkMesh = new THREE.Mesh(sg, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor,
  vertexShader: 'attribute vec3 c; attribute vec2 u; varying vec3 k; varying vec2 w; void main(){ k = c; w = u; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: 'varying vec3 k; varying vec2 w; void main(){ float e = 1. - w.y * w.y; gl_FragColor = vec4(k * e * e * smoothstep(0., .25, w.x) * (.25 + .75 * w.x), 0.); }' }));
if (P) {
  sparkMesh.material.blendDst = THREE.OneMinusSrcAlphaFactor;
  sparkMesh.material.fragmentShader = 'varying vec3 k; varying vec2 w; void main(){ float m = step(.01, k.r) * smoothstep(1., .7, abs(w.y) + .8 * (1. - w.x)); gl_FragColor = vec4(k * m, m); }';
}
sparkMesh.frustumCulled = false; sparkMesh.renderOrder = 9; scene.add(sparkMesh);
/** events: [{ t, p:[x,y,z], n, v, up, hot, seed, dir, far }]; far – dalej w bok iskry gasną (węższe klatki);; iskra leci parabolą i odbija się od posadzki. */
export function sparks(t, events, floor, tint) {
  if (P) events = events.map((e) => ({ ...e, n: Math.ceil(e.n * P.detail.bubbles) }));
  let n = 0; const A = new THREE.Vector3(), B = new THREE.Vector3(), side = new THREE.Vector3(), fwd = new THREE.Vector3().crossVectors(RIGHT, UP), cc = new THREE.Color();
  for (const e of events) for (let i = 0; i < e.n && n < MAXS; i++) {
    const q = e.seed + i, age = t - e.t - (e.over || 0) * h(q, 9), life = (0.28 + 0.5 * h(q, 1)) * (e.life || 1);
    if (age <= 0 || age > life) continue;
    const an = e.dir !== undefined ? e.dir + (h(q, 2) - 0.5) * e.fan : h(q, 2) * 6.2832, v = e.v * (0.35 + 0.65 * h(q, 3)), vx = Math.cos(an) * v, vz = Math.sin(an) * v * 0.6 + 0.4, vy = e.up * (0.25 + 0.75 * h(q, 4));
    const at = (a, o) => { a = Math.max(a, 0); const k = (1 - Math.exp(-a * 1.6)) / 1.6; let y = e.p[1] + vy * k - 6.5 * a * a; if (y < floor) y = floor + (floor - y) * 0.35; return o.set(e.p[0] + vx * k + (h(q, 6) - 0.5) * (e.wide || 0.34), y, e.p[2] + vz * k); };
    at(age, A); at(age - 0.030, B); side.subVectors(A, B); const len = side.length(); side.cross(fwd).normalize().multiplyScalar((0.0085 + 0.007 * h(q, 5)) * (P ? 1.5 * Math.sqrt(1 - age / life) : 1));
    if (len < 0.02) A.addScaledVector(UP, 0.02);
    sp.set([B.x - side.x, B.y - side.y, B.z - side.z, B.x + side.x, B.y + side.y, B.z + side.z, A.x - side.x, A.y - side.y, A.z - side.z, A.x + side.x, A.y + side.y, A.z + side.z], n * 12);
    const f = 1 - age / life; cc.setRGB(1, 0.62 * f + 0.22, 0.42 * f * f + 0.04).lerp(tint, 0.25).multiplyScalar(3.6 * f * Math.min(1, age * 18) * (e.far ? 1 - smooth(seg(Math.abs(A.x), e.far - 0.22, e.far)) : 1) * (e.hot || 1));
    if (P) cc.setRGB(0.80, 0.42 + 0.14 * f, 0.13).lerp(tint, 0.2).multiplyScalar(e.far && Math.abs(A.x) > e.far - 0.08 ? 0 : 1);  // mat: płaska kreska, cieńsza zamiast gasnącej
    for (let j = 0; j < 4; j++) sc.set([cc.r, cc.g, cc.b], n * 12 + j * 3);
    n++;
  }
  sg.setDrawRange(0, n * 6); sg.attributes.position.needsUpdate = sg.attributes.c.needsUpdate = true; sparkMesh.visible = n > 0;
}

// --- łuna pod bryłą: cień na posadzce, światło, snopy, pierścień uderzenia, kurz i drobiny ---
const quad = new THREE.PlaneGeometry(2, 2), flat = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), gx = GLOW[0] / PX / 2, gy = GLOW[1] / PX / 2, NP = 40, NM = 64;
const V4 = (n) => Array.from({ length: n }, () => new THREE.Vector4());
export const glowU = { t: { value: 0 }, c0: { value: new THREE.Color() }, c1: { value: new THREE.Color() }, dust: { value: new THREE.Color() }, light: { value: new THREE.Vector4() }, shadow: { value: new THREE.Vector4() },
  ringA: { value: new THREE.Vector4(0, 0, 0, 0) }, rays: { value: 0 }, flash: { value: 0 }, np: { value: 0 }, pf: { value: V4(NP) }, nm: { value: 0 }, mo: { value: V4(NM) } };
const glowScene = new THREE.Scene();
glowScene.add(new THREE.Mesh(quad, new THREE.ShaderMaterial({ depthTest: false, blending: THREE.NoBlending, uniforms: glowU, vertexShader: `varying vec2 p; void main(){ p = position.xy * vec2(${gx.toFixed(5)}, ${gy.toFixed(5)}); gl_Position = vec4(position.xy, 0., 1.); }`,
  fragmentShader: `${NOISE} varying vec2 p; uniform float t, rays, flash; uniform vec3 c0, c1, dust; uniform vec4 light, shadow, ringA, pf[${NP}], mo[${NM}]; uniform int np, nm;
  float dens(vec2 q){ vec2 w = vec2(fbm(q * 2.3 + vec2(0., -t * .7)), fbm(q * 2.3 + vec2(9., t * .6))) - .5; float s = 0.; q += w * .34;
    for (int i = 0; i < ${NP}; i++) { if (i >= np) break; vec2 v = (q - pf[i].xy) / pf[i].z; float d = dot(v, v); if (d < 5.) s += pf[i].w * exp(-d * 1.9); }
    if (s < .01) return 0.; float f = fbm(q * 4.2 + w * 2.4 + vec2(0., -t * .9)); return smoothstep(.12, 1.75, s * (.40 + 1.45 * f) - (1. - f) * .38); }
  void main(){
    float fade = smoothstep(1., .55, length(p / vec2(${gx.toFixed(3)}, ${gy.toFixed(3)})));                       // nic nie dochodzi do brzegu płótna
    vec2 q = p - light.xy; float r = length(q * vec2(1., 1.12)) / light.w, th = atan(q.y, q.x);
    vec3 L = c0 * exp(-r * 1.7) * light.z * 1.2 + c1 * exp(-r * r * 3.6) * light.z * .55 + mix(c1, vec3(1.), .35) * exp(-r * r * 2.2) * flash * .8;
    float ry = 0.; for (int i = 0; i < 3; i++) { float f = float(i); vec2 u = vec2(cos(th + f), sin(th + f)) * (1.7 + 1.5 * f); ry += pow(.5 * vn(u * 2. + vec2(f * 9., t * .8)) + .5 * vn(u * 3.3 - vec2(t * .7, f * 5.)), 3.2) * 1.6 * (1. - .22 * f); }
    L += mix(c0, c1, .55) * ry * exp(-r * 1.25) * smoothstep(.1, .6, r) * (rays + flash * 1.6);
    vec2 v = (p - ringA.xy) * vec2(1., 2.7); float e = length(v);                                                    // fala po posadzce (spłaszczona)
    L += mix(c1, vec3(1.), .3) * exp(-pow((e - ringA.z) / (.06 + .10 * ringA.z), 2.)) * ringA.w;
    vec2 sv = (p - shadow.xy) * vec2(1., 3.) / shadow.w; float A = shadow.z * exp(-dot(sv, sv) * 1.5); vec3 C = vec3(.0020, .0016, .0026) * A;
    float d = dens(p); if (d > 0.) { float l = d - dens(p + vec2(-.075, .085)); vec3 k = dust * (.18 + .55 * d + 2.6 * clamp(l, 0., 1.)) + c1 * d * (light.z * .10 + flash * .35); float a = clamp(d * 1.05, 0., .80); ${P ? `k = dust * (.30 + .45 * smoothstep(.06, .12, l) + .35 * smoothstep(.45, .55, d)) + c1 * d * light.z * .08; a = smoothstep(.05, .16, d) * .40 + smoothstep(.34, .46, d) * .32;` : ''} C = C * (1. - a) + k * a; A = A + a - A * a; }
    C += L * (1. - A * .5) * fade;
    for (int i = 0; i < ${NM}; i++) { if (i >= nm) break; vec2 m = p - mo[i].xy; float g = dot(m, m) / (mo[i].z * mo[i].z); if (g < 60.) C += (mix(c1, vec3(1.), .6) * exp(-g * 1.6) + c1 * exp(-g * .16) * .38) * mo[i].w * fade; }
    C += (h21(gl_FragCoord.xy + t) - .5) * .0016 * step(.0005, max(C.r, max(C.g, C.b)));
    gl_FragColor = vec4(max(C, 0.), A); }` })));
export const setPuffs = (l) => { glowU.np.value = Math.min(NP, l.length); l.slice(0, NP).forEach((q, i) => glowU.pf.value[i].set(...q)); };
export const setMotes = (l) => { if (P) l = l.filter((q, i) => h(i, 71) < P.detail.motes); glowU.nm.value = Math.min(NM, l.length); l.slice(0, NM).forEach((q, i) => glowU.mo.value[i].set(...q)); };
/** Kurz wybity z posadzki: [x, y, r, gęstość] w płaszczyźnie obrazu. */
export function dustAt(t, e, floor) {
  const out = [], a = t - e.t; if (a < 0 || a > 1.3) return out;
  for (let i = 0; i < e.n; i++) {
    const life = 0.6 + 0.7 * h(e.seed + i, 1); if (a > life) continue;
    const s = (i + 0.5) / e.n * 2 - 1, k = 1 - Math.exp(-a * 4.5), [x, y] = flatOf(e.p[0] + s * (0.25 + e.w * k), floor, e.p[2] + 0.3);
    out.push([x, y + 0.04 + (0.22 + 0.3 * h(e.seed + i, 2)) * a * (1.3 - Math.abs(s)), 0.17 + 0.32 * k * (0.7 + 0.5 * h(e.seed + i, 3)), e.k * Math.min(1, a * 16) * (1 - a / life) ** 1.4]);
  }
  return out;
}
export function motes(t, from, n, tint) {
  const out = [];
  for (let i = 0; i < n; i++) {
    const age = t - from - 0.9 * h(i, 61), life = 0.9 + 0.9 * h(i, 62); if (age < 0 || age > life) continue;
    const q = h(i, 63) * 6.2832, d = 0.7 + 1.0 * h(i, 64);
    out.push([Math.cos(q) * d * (1 + 0.1 * age) + 0.05 * Math.sin(age * 3 + i), -0.4 + Math.sin(q) * d * 0.9 + 0.26 * age, 0.007 + 0.011 * h(i, 65), tint * Math.sin(age / life * 3.1416) * (0.7 + 0.3 * Math.sin(t * 9 + i * 3))]);
  }
  return out;
}

// --- zapis ---
const rt = (w, hh, depth) => new THREE.WebGLRenderTarget(w, hh, { type: THREE.HalfFloatType, format: THREE.RGBAFormat, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, depthBuffer: depth });
const bodyRT = rt(...BODY, true), accRT = rt(...BODY, false), glowRT = rt(1000, 800, false), post = new THREE.Scene();
const VS = 'varying vec2 u; void main(){ u = uv; gl_Position = vec4(position.xy, 0., 1.); }';
const TONE = `vec4 tone(vec4 v, float filmic){ vec3 c = v.rgb; float M = max(c.r, max(c.g, c.b)), A = clamp(max(v.a, 1. - exp(-M * 1.6)), 0., 1.); if (A < .0015) return vec4(0.); c /= A;
  if (filmic > .5) c = clamp(c * (2.51 * c + .03) / (c * (2.43 * c + .59) + .14), 0., 1.); else c = c / (1. + max(0., max(c.r, max(c.g, c.b)) - .6) * .7); return vec4(c, A); }`;
const mkPost = (fs, blending, extra = {}) => new THREE.Mesh(quad, new THREE.ShaderMaterial({ depthTest: false, depthWrite: false, transparent: true, blending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, uniforms: { m: { value: null }, k: { value: 1 }, ...extra }, vertexShader: VS, fragmentShader: fs }));
const add = mkPost(`uniform sampler2D m; uniform float k; varying vec2 u; ${TONE} void main(){ vec4 v = tone(texture2D(m, u), 1.); gl_FragColor = vec4(v.rgb * v.a, v.a) * k; }`, THREE.CustomBlending);
const fin = mkPost(`uniform sampler2D m; uniform float k; varying vec2 u; ${TONE} void main(){ vec4 v = texture2D(m, u); vec3 c; if (k > .5) c = v.rgb / max(v.a, 1e-4); else { v = tone(v, 0.); c = v.rgb; }
  c = mix(c * 12.92, 1.055 * pow(max(c, 0.), vec3(1. / 2.4)) - .055, step(.0031308, c)); gl_FragColor = vec4(clamp(c, 0., 1.), clamp(v.a, 0., 1.)); }`, THREE.NoBlending);
post.add(add, fin);
function draw(mesh, src, k, dst) { add.visible = mesh === add; fin.visible = mesh === fin; mesh.material.uniforms.m.value = src.texture; mesh.material.uniforms.k.value = k; R.setRenderTarget(dst); R.render(post, flat); }
const shot = (src, k) => { R.setSize(src.width, src.height, false); R.autoClear = true; draw(fin, src, k, null); return R.domElement.toDataURL('image/png'); };

/** pose(t) ustawia bryły, światła i iskry; glow(t) – łunę. */
export function frame(i, pose, glow) {
  R.setRenderTarget(accRT); R.clear();
  for (let s = 0; s < SUB; s++) {
    pose(Math.max(0, i / FPS + ((s + 0.5) / SUB - 0.5) * SHUTTER));
    cam.setViewOffset(...BODY, h(s, 5) - 0.5, (s + 0.5) / SUB - 0.5, ...BODY);
    if (s % 3 === 0) R.shadowMap.needsUpdate = true;
    R.autoClear = true; R.setRenderTarget(bodyRT); R.clear(); R.render(scene, cam);
    R.autoClear = false; draw(add, bodyRT, 1 / SUB, accRT);
  }
  cam.clearViewOffset(); glowU.t.value = i / FPS; glow(i / FPS);
  if (P) { glowU.light.value.z *= P.glow.light; glowU.rays.value *= P.glow.rays; glowU.flash.value *= P.glow.ring; glowU.ringA.value.w *= P.glow.ring; }
  R.autoClear = true; R.setRenderTarget(glowRT); R.clear(); R.render(glowScene, flat);
  return { body: shot(accRT, 1), glow: shot(glowRT, 0) };
}
