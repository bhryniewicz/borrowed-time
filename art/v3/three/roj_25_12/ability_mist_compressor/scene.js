// Zimna mgła – trzy taśmy: cast (zawory puszczają, mgła rozlewa się po posadzce; wstecz = sprężarka ją wciąga),
// fog (kałuża mgły pod jedną pułapką, pętla), wisp (kłęby do pasa stwora, pętla).
// Mgła = objętość z kłębów (elipsoid) liczona promieniem w shaderze. 1 jednostka = 1 komórka (2 px pliku),
// posadzka y = 0, +z do widza. Wyjście: R jasność (światło z lewej-góry), G krycie, B wysokość.
import * as THREE from 'three';
const SS = 3, TILT = 34 / 180 * Math.PI, SN = Math.sin(TILT), CS = Math.cos(TILT), MAX = 72;
// floor: ile komórek nad dolną krawędzią klatki leży punkt (0,0,0); top: najwyższy punkt mgły
const TAPES = [{ name: 'cast', w: 160, h: 104, n: 10, floor: 32, top: 62 }, { name: 'fog', w: 144, h: 84, n: 12, floor: 32, top: 18 },
  { name: 'wisp', w: 72, h: 52, n: 10, floor: 12, top: 40 }];
const LIST = TAPES.flatMap((t) => [...Array(t.n).keys()].map((f) => ({ t, f })));
let seed = 1;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647), rr = (a, b) => a + (b - a) * rnd();
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), sm = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };

const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const U = { puffs: { value: [] }, n: { value: 0 }, top: { value: 1 }, box: { value: new THREE.Vector4() }, thin: { value: 0 } };
const FS = `precision highp float; uniform vec4 puffs[${MAX}]; uniform int n; uniform float top, thin; uniform vec4 box; varying vec2 q;
  float h(vec3 p){ p = fract(p * .3183 + .1); p *= 17.; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
  float ns(vec3 x){ vec3 i = floor(x), f = fract(x); f = f * f * (3. - 2. * f);
    return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y),
      mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
  float body(vec3 p){ float s = 0.; for (int i = 0; i < ${MAX}; i++){ if (i >= n) break; vec4 c = puffs[i]; vec3 d = (p - c.xyz) / c.w; d *= vec3(.72, 1.55, 1.05);
      float k = 1. - dot(d, d); if (k > 0.) s += k * k; } return s; }
  float dens(vec3 p){ vec3 g = p * vec3(.075, .13, .11); float n1 = ns(g + 7.), n2 = ns(g * 1.2 + 31.);
    float b = body(p + (vec3(n1, n2 * .4, n2) - vec3(.5, .2, .5)) * vec3(26., 14., 20.)); if (b < .02) return 0.;
    float t = ns(p * vec3(.13, .24, .22) + 40.) * .6 + ns(p * vec3(.3, .5, .46) + 9.) * .4; return min(b, 1.1) * (.1 + 1.5 * t) - max(0., .52 - t) * .7 - thin * t - .05; }
  void main(){ vec2 s = mix(box.xy, box.zw, q); vec3 p0 = vec3(s.x, 0., -s.y / SNN), dir = vec3(0., SNN, CSN);
    float len = top / SNN, st = 1.5, T = 1., L = 0., H = 0.; vec3 l = normalize(vec3(-.78, .6, -.05));
    for (float u = len; u > 0.; u -= st){ vec3 p = p0 + dir * u; float d = dens(p); if (d <= 0.) continue;
      float a = 1. - exp(-min(d, .8) * st * .12);
      float g = clamp(.5 + (min(d, .7) - min(dens(p + l * 3.4), 1.1)) * .55, 0., 1.); g = mix(g, 1., .16 * clamp(p.y / top, 0., 1.));
      L += T * a * g; H += T * a * p.y; T *= 1. - a; if (T < .03) break; }
    float A = 1. - T; if (A < .02) discard; gl_FragColor = vec4(L / A, A, clamp(H / A / 62., 0., 1.), 1.); }`
  .replaceAll('SNN', SN.toFixed(5)).replaceAll('CSN', CS.toFixed(5));
const quad = new THREE.Mesh(new THREE.PlaneGeometry(2, 2), new THREE.ShaderMaterial({ uniforms: U, fragmentShader: FS,
  vertexShader: 'varying vec2 q; void main(){ q = uv; gl_Position = vec4(position.xy, 0., 1.); }' }));
const SC = new THREE.Scene(); SC.add(quad); quad.frustumCulled = false;
const CAM = new THREE.Camera();

// --- cast: skąd mgła wychodzi (względem stóp pułapki): zawory przy płycie z lewej i prawej, kratka z przodu, lej u góry
const SRC = [{ p: [-24, 3, 6], a: [1.5, 5.0] }, { p: [24, 3, 6], a: [-1.85, 1.6] }, { p: [0, 3, 12], a: [.3, 2.84] }, { p: [-20, 44, 8], a: [2.7, 3.6], horn: true }];
function cast(f) {
  const out = [], T = f + 1.2; seed = 4711;
  for (let i = 0; i < MAX; i++) {
    const s = SRC[i % 9 >= 7 ? 2 : i % 9 === 6 ? 3 : i % 2], a = rr(...s.a), born = rr(0, s.horn ? 3.4 : 2.8), reach = rr(.35, 1), big = rr(10, 17), sp = rr(0, 1);
    const u = T - born; if (u <= 0) continue;
    const e = 1 - Math.exp(-u * .42), life = sm(5.5, 11, u + sp * 2);
    let x = s.p[0] + Math.cos(a) * reach * 45 * e, z = s.p[2] + Math.sin(a) * reach * 40 * e, y = s.p[1];
    if (s.horn) { x = s.p[0] - reach * 30 * e; z = s.p[2] + (sp - .4) * 22 * e; y = Math.max(5, s.p[1] + 3 * u - 2.1 * u * u); }   // zimna = cięższa od powietrza: spływa
    else y = 3 + sp * 7 * e;
    const r = (2.6 + big * e) * (1 - .45 * life);
    out.push([x, y, z, r]);
  }
  U.thin.value = .9 * sm(4.5, 10, f);
  return out;
}
// --- fog: kłęby rodzą się bliżej środka, pełzną na zewnątrz i giną na brzegu; okres = cała taśma
function fog(f) {
  const out = []; seed = 2512; U.thin.value = 0;
  for (let i = 0; i < 66; i++) {
    const a = (i * 2.39996) % 6.2832 + rr(-.3, .3), k = Math.sqrt((i + .5) / 66), ph = (f / 12 + rnd()) % 1, big = rr(11, 17), y = rr(1, 4);
    const g = Math.sin(Math.PI * ph) ** .7, d = k * .86 + .16 * (ph - .5), w = a + (ph - .5) * .22;
    out.push([Math.cos(w) * d * 58, y + 2.5 * g, Math.sin(w) * d * 40, Math.max(.5, big * (1 - .3 * k) * g)]);
  }
  return out;
}
// --- wisp: kłęby obiegają nogi, co trzeci pnie się do pasa
function wisp(f) {
  const out = []; seed = 99; U.thin.value = 0;
  for (let i = 0; i < 48; i++) {
    const a = (i * 2.39996) % 6.2832, ph = (f / 10 + rnd()) % 1, d = rr(.35, 1), big = rr(8, 11.5), up = i % 3 === 0;
    const g = Math.sin(Math.PI * ph) ** .75, w = a + (ph - .5) * .9;
    out.push([Math.cos(w) * d * 18.5, up ? 7 + 21 * ph : 3 + 2 * g, Math.sin(w) * d * 9, Math.max(.4, big * (up ? .85 : 1) * g)]);
  }
  return out;
}
const BUILD = { cast, fog, wisp };
window.api = { frames: LIST.length, tapes: TAPES, render(i) {
  const { t, f } = LIST[i]; R.setSize(t.w * SS, t.h * SS, false);
  const l = BUILD[t.name](f); U.n.value = l.length; U.top.value = t.top; U.box.value.set(-t.w / 2, -t.floor, t.w / 2, t.h - t.floor);
  while (l.length < MAX) l.push([0, -99, 0, 1]);
  U.puffs.value = l.map((v) => new THREE.Vector4(...v)); R.render(SC, CAM);
  return R.domElement.toDataURL('image/png');
} };
window.ready = true;
