// Duży pokaz złapanego demona: kapsuła z metalu i szkła, ciecz z załamaniem, demon (demon.js), krople, dym i łuna.
// Jednostka = 210 px gry przy z = 0. Dwa obrazy na klatkę: `body` (ostra bryła z kroplami) i `glow` (gładkie światło i dym za nią).
import * as THREE from 'three';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import * as M from '/motion.js';
import * as Demon from '/demon.js';
import * as MAT from '/mat_presets.js';
import * as FLUID from '/matte_fluid.js';

// ?mat=mat_b1|mat_b2 – wersja matowa (mat_presets.json); bez tego wersja lśniąca, bez żadnych różnic
const P = await MAT.loadPreset(new URLSearchParams(location.search).get('mat')), DT = P ? P.detail : null;

export const FRAMES = Math.round(M.T.end * M.FPS), EVENTS = Object.fromEntries(Object.entries(M.T).map(([k, v]) => [k, Math.round(v * M.FPS)]));
const PX = 210, BODY = [1000, 1000], GLOW = [1200, 960], SS = 2, GLOW_K = 1000 / 1200;  // glow: 1000×800 → pack.py 500×400
const col = (v) => new THREE.Color(v);
const R = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true, premultipliedAlpha: false });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.autoClear = true;
const NOISE = /* glsl */`
float h21(vec2 p){ p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float vn(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*f*(f*(f*6.-15.)+10.); return mix(mix(h21(i), h21(i+vec2(1,0)), f.x), mix(h21(i+vec2(0,1)), h21(i+vec2(1,1)), f.x), f.y); }
float fbm(vec2 p){ float s = 0., a = .5; for (int i = 0; i < 5; i++) { s += a * vn(p); p = mat2(1.6, 1.2, -1.2, 1.6) * p + 3.1; a *= .5; } return s; }`;

// --- światło otoczenia: ciemna piwnica, ciepła lampa z lewej-góry, zimny pas z prawej, zielona ciecz od środka ---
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
const scene = new THREE.Scene();
scene.environment = environment();
const D = 12, half = BODY[0] / PX / 2, cam = new THREE.PerspectiveCamera(2 * Math.atan(half / D) * 180 / Math.PI, BODY[0] / BODY[1], 1, 40);
cam.position.z = D;
const key = new THREE.DirectionalLight(0xffe4cc, 1.7), rimL = new THREE.DirectionalLight(0x8ea6d8, 0.9);
key.position.set(-4, 6, 6); rimL.position.set(6, 2, -3);
const inner = new THREE.PointLight(0x7fc46a, 0, 6, 1.6), burst = new THREE.PointLight(0xd8ffdc, 0, 8, 1.4);
scene.add(key, rimL, burst);
if (P) MAT.lights(P, key, rimL, scene, THREE);

// --- bryła ---
const all = new THREE.Group(), g = new THREE.Group(), lid = new THREE.Group(), HINGE = [0.66, 0.60];
g.rotation.x = 0.15; scene.add(all); all.add(g); g.add(lid); lid.position.set(...HINGE, 0); g.add(inner);
inner.position.set(0, 0, 0.9);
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
const metal = (color, rough, map, bump = 0.6) => new THREE.MeshPhysicalMaterial({ color, metalness: 1, roughness: rough, roughnessMap: map, bumpMap: map, bumpScale: bump, clearcoat: 0.15, clearcoatRoughness: 0.5, side: THREE.DoubleSide });
const STEEL = P ? MAT.matte(THREE, P, P.metal.steel, map1) : metal(0xaeadb6, 0.62, map1), STEEL2 = P ? MAT.matte(THREE, P, P.metal.steel2, map1) : metal(0x8d8c98, 0.62, map1);
const BRASS = P ? MAT.matte(THREE, P, P.metal.brass, map2) : metal(0xd2a052, 0.50, map2, 0.4), DARK = metal(0x24242c, 0.9, map2);
// przybrudzenie przy krawędziach części (ciemniej ku dołowi) i tusz: odwrócona, powiększona kopia
const INK = new THREE.ShaderMaterial({ side: THREE.BackSide, uniforms: { w: { value: P ? P.light.ink : 0.0125 }, dz: { value: P ? 0.035 : 0.01 } },
  vertexShader: 'uniform float w, dz; void main(){ vec4 p = modelViewMatrix * vec4(position, 1.); vec3 n = normalize(normalMatrix * normal); p.xy += n.xy * w; p.z -= dz; gl_Position = projectionMatrix * p; }',
  fragmentShader: 'void main(){ gl_FragColor = vec4(.0048, .0045, .0062, 1.); }' });
function add(to, geo, mat, x = 0, y = 0, z = 0, ink = true) {
  const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z); to.add(m);
  if (ink) { const o = new THREE.Mesh(geo, INK); m.add(o); }
  return m;
}
const lathe = (to, prof, mat, x = 0, y = 0, ink = true) => {  // gładki profil przez punkty
  const c = new THREE.CatmullRomCurve3(prof.map((p) => new THREE.Vector3(p[0], p[1], 0)), false, 'catmullrom', 0.35).getPoints(90);
  return add(to, new THREE.LatheGeometry(c.map((p) => new THREE.Vector2(Math.max(p.x, 0.0001), p.y)), 128), mat, x, y, 0, ink);
};
const hoop = (to, x, y, r = 0.648, w = 0.080, mat = BRASS) => { if (P && !DT.thin && w < 0.03) return null; const m = add(to, new THREE.TorusGeometry(r, w, 28, 160), mat, x, y); m.rotation.x = Math.PI / 2; m.scale.z = 1.05; return m; };
const rivets = (to, n, r, y, s, mat, ox = 0) => { if (P && !DT.rivets) return; for (let i = 0; i < n; i++) { const a = (i + 0.5) / n * Math.PI * 2; add(to, new THREE.SphereGeometry(s, 16, 12), mat, ox + Math.sin(a) * r, y, Math.cos(a) * r); } };
lathe(g, [[0.655, -0.66], [0.655, -0.74], [0.635, -0.85], [0.555, -0.955], [0.40, -1.015], [0.27, -1.03]], STEEL2);
lathe(g, [[0.0, -1.165], [0.24, -1.165], [0.285, -1.145], [0.29, -1.08], [0.27, -1.01]], BRASS);
hoop(g, 0, -0.66); hoop(g, 0, -0.875, 0.615, 0.020);
rivets(g, 14, 0.725, -0.66, 0.021, BRASS);
hoop(g, 0, 0.555, 0.617, 0.036);  // kołnierz walca pod pokrywą
const LX = -HINGE[0], LY = -HINGE[1];
lathe(lid, [[0.655, 0.60], [0.655, 0.68], [0.632, 0.80], [0.555, 0.925], [0.42, 1.02], [0.24, 1.075], [0.0, 1.09]], STEEL, LX, LY);
hoop(lid, LX, 0.035); hoop(lid, LX, 0.80 + LY, 0.640, 0.018);
rivets(lid, 14, 0.725, 0.035, 0.021, BRASS, LX);
lathe(lid, [[0.0, 1.20], [0.05, 1.195], [0.085, 1.165], [0.07, 1.12], [0.10, 1.085], [0.12, 1.06]], BRASS, LX, LY);
const under = add(lid, new THREE.CircleGeometry(0.64, 96), DARK, LX, -0.02, 0, false); under.rotation.x = Math.PI / 2;
// zawias z prawej, zatrzask z lewej, cztery pręty osłony
add(g, new RoundedBoxGeometry(0.10, 0.20, 0.17, 4, 0.03), STEEL2, 0.735, 0.54, 0);
const pin = add(g, new THREE.CylinderGeometry(0.046, 0.046, 0.25, 32), BRASS, 0.735, 0.635, 0); pin.rotation.x = Math.PI / 2;
add(lid, new RoundedBoxGeometry(0.095, 0.17, 0.15, 4, 0.03), STEEL2, 2 * LX - 0.075, 0.02, 0.10);
for (const [a, k] of [[1.40, 1], [-1.40, 1], [Math.PI - 0.7, 0.8], [0.7 - Math.PI, 0.8]]) {
  const m = add(g, new THREE.CylinderGeometry(0.038 * k, 0.038 * k, 1.16, 24), STEEL, Math.sin(a) * 0.652, -0.06, Math.cos(a) * 0.652);
  m.userData.rod = true;
}

// --- ciecz ---
const LOW = -0.66, TOP = 0.60, RL = 0.585;
const demonTex = new THREE.CanvasTexture(Demon.canvas); demonTex.colorSpace = THREE.SRGBColorSpace; demonTex.anisotropy = 8;
const U = { t: { value: 0 }, level: { value: 0 }, slosh: { value: 0 }, wave: { value: new THREE.Vector2() }, dip: { value: 0 }, foam: { value: 0 }, churn: { value: 0 }, glow: { value: 0 }, flash: { value: 0 },
  demon: { value: demonTex }, hasDemon: { value: 0 }, dpos: { value: new THREE.Vector4() }, dscale: { value: new THREE.Vector2(1, 1) }, bub: { value: Array.from({ length: 44 }, () => new THREE.Vector4()) } };
const SURF = `uniform float t, level, slosh, dip; uniform vec2 wave;
float surf(vec2 q){ float r = length(q), k = 15.; float front = smoothstep(wave.y * 3.4 + .06, wave.y * 3.4 - .10, r);
  return level + slosh * q.x + wave.x * front * cos(r * k - wave.y * 34.) * (1. - .45 * r / .585) - dip * exp(-r * r * 26.) + .004 * sin(q.x * 17. + t * 6.) * cos(q.y * 13. - t * 5.); }`;
const wallMat = new THREE.ShaderMaterial({ uniforms: U, transparent: true, vertexShader: 'varying vec3 p; void main(){ p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: P ? FLUID.wall(P, NOISE, SURF) : `${NOISE}${SURF}
  uniform float foam, churn, glow, flash, hasDemon; uniform sampler2D demon; uniform vec4 dpos; uniform vec2 dscale; uniform vec4 bub[44]; varying vec3 p;
  vec4 dem(vec2 q){ vec2 v = q - dpos.xy; float c = cos(-dpos.z), s = sin(-dpos.z); v = mat2(c, s, -s, c) * v / dscale; vec2 uv = vec2(v.x / 1.6 + .5, (v.y + 1.05) / 2.); if (uv.x < 0. || uv.x > 1. || uv.y < 0. || uv.y > 1.) return vec4(0.); return texture2D(demon, uv); }
  void main(){
    float L = surf(p.xz); if (p.y > L || p.z < 0.) discard;
    float nx = p.x / .585, depth = sqrt(max(0., 1. - nx * nx)), up = clamp((p.y + .66) / 1.26, 0., 1.);
    vec2 q = vec2(p.x * (.80 + .30 * nx * nx), p.y);                                   // soczewka walca
    vec2 w = vec2(fbm(q * 3. + vec2(0., -t * .55)), fbm(q * 3. + vec2(7., t * .45))) - .5;
    float near = exp(-max(0., L - p.y) * 5.);
    q += w * (.018 + .085 * churn) + vec2(.012 * near * sin(p.y * 42. - t * 11.), 0.) * (churn + .15);
    float sw = fbm(q * vec2(2.6, 3.8) + w * (1.6 + 2.2 * churn) + vec2(t * .13, -t * .22));
    vec3 deep = vec3(.005, .017, .008), mid = vec3(.019, .066, .024), lite = vec3(.100, .255, .088);
    float body = depth * (.36 + .52 * up) + (sw - .5) * (.75 + .5 * churn);
    vec3 c = mix(deep, mid, smoothstep(.05, .62, body)); c = mix(c, lite, smoothstep(.52, 1.12, body) * .85);
    float ca = 1. - abs(2. * fbm(q * vec2(5., 3.2) + w * 3. + vec2(-t * .3, t * .35)) - 1.); // siatka światła pod taflą
    c += lite * pow(ca, 9.) * (.55 * smoothstep(.15, 1., up) + 1.1 * glow) * depth;
    vec2 ctr = p.xy - vec2(0., -.05);
    float core = exp(-dot(ctr * vec2(1.5, 1.05), ctr * vec2(1.5, 1.05)) * 3.2);
    c += vec3(.150, .520, .150) * glow * (.24 + 1.15 * core) * (.55 + .9 * sw) * (.35 + .65 * depth) + vec3(.52, .90, .46) * flash * (.20 + .95 * core);
    float back = 0.;
    for (int i = 0; i < 44; i++) if (bub[i].z > .001 && bub[i].w < .5) { float r = bub[i].z * 1.15, d = length(q - bub[i].xy) / r; if (d < 1.2) { back += (smoothstep(.55, .95, d) * smoothstep(1.12, .97, d) * .6 + smoothstep(.45, 0., length((q - bub[i].xy) / r - vec2(-.35, .38)))); } }
    c += vec3(.24, .46, .22) * back * .6;
    if (hasDemon > .5) {
      vec4 d = dem(q); vec3 dc = d.rgb;
      float ed = dem(q + vec2(.02, .0)).a + dem(q - vec2(.02, .0)).a + dem(q + vec2(0., .025)).a + dem(q - vec2(0., .025)).a;
      c *= 1. - .35 * smoothstep(0., 3., ed) * (1. - d.a);                                 // cień wokół sylwetki
      dc += vec3(.04, .15, .04) * glow * (1. - smoothstep(2.2, 4., ed)) * 2.;               // zielona krawędź pod światło
      float haze = .035 + .10 * smoothstep(.45, .85, sw) + .16 * foam;
      c = mix(c, mix(dc, c + mid * .4, haze), d.a);
      for (int s = -1; s <= 1; s += 2) { vec2 e = q - dpos.xy - vec2(float(s) * .077, -.012) * dscale; c += vec3(.95, .42, .10) * .16 * exp(-dot(e, e) * 260.); }
    }
    float fm = fbm(q * vec2(11., 8.) + vec2(0., -t * 2.) + w * 3.), plume = exp(-pow(abs(q.x - dpos.x) * 2.3, 2.)) * smoothstep(-.75, .35, p.y + .45 * foam);
    c = mix(c, vec3(.30, .55, .27), smoothstep(.62 - .42 * foam * plume, .95 - .3 * foam * plume, fm) * foam * .85);
    for (int i = 0; i < 44; i++) if (bub[i].z > .001 && bub[i].w > .5) {
      vec2 v = (q - bub[i].xy) / bub[i].z; float d = length(v); if (d > 1.25) continue;
      float in1 = smoothstep(1.05, .95, d);
      c = mix(c, c * .62 + vec3(.03, .10, .05), in1 * smoothstep(.2, .9, d) * .8);
      c += vec3(.55, .85, .48) * (smoothstep(.68, .92, d) * smoothstep(1.06, .95, d)) * (.45 + .55 * clamp(v.y * .5 - v.x * .5 + .4, 0., 1.)) * .55;
      c += vec3(.95, 1., .95) * smoothstep(.34, .10, length(v - vec2(-.36, .40)));
    }
    float men = smoothstep(.030, .0, L - p.y); c += vec3(.28, .50, .24) * men * .75; c *= 1. - .45 * smoothstep(.02, .05, L - p.y) * smoothstep(.13, .05, L - p.y);
    c *= mix(.16, 1., smoothstep(.0, .55, depth));                                         // ciemne boki walca
    c += vec3(.11, .29, .11) * smoothstep(.86, .93, abs(nx)) * smoothstep(.985, .94, abs(nx)) * (.55 + 1.2 * glow);  // załamany skraj
    c *= mix(.42, 1., smoothstep(-.66, -.46, p.y)) * mix(1., .55, smoothstep(.44, .58, p.y));
    gl_FragColor = vec4(c, 1.);
  }` });
const wall = new THREE.Mesh(new THREE.CylinderGeometry(RL, RL, TOP - LOW, 160, 1, true), wallMat); wall.geometry.translate(0, (TOP + LOW) / 2, 0); wall.renderOrder = 5;
const discGeo = new THREE.CircleGeometry(RL, 128, 0, Math.PI * 2); discGeo.rotateX(-Math.PI / 2);
const dense = (() => { const n = 90, m = 160, pos = [], idx = []; for (let i = 0; i <= n; i++) for (let j = 0; j <= m; j++) { const r = RL * i / n, a = j / m * Math.PI * 2; pos.push(Math.cos(a) * r, 0, Math.sin(a) * r); } for (let i = 0; i < n; i++) for (let j = 0; j < m; j++) { const a = i * (m + 1) + j; idx.push(a, a + 1, a + m + 1, a + 1, a + m + 2, a + m + 1); } const b = new THREE.BufferGeometry(); b.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); b.setIndex(idx); return b; })();
const discs = [-1, 1].map((side) => { const m = new THREE.Mesh(dense, new THREE.ShaderMaterial({ side: THREE.DoubleSide, transparent: true, uniforms: { ...U, side: { value: side } },
  vertexShader: `${SURF} varying vec3 p, n; void main(){ vec2 q = position.xz; float e = .004, L = surf(q); p = vec3(q.x, L, q.y); n = normalize(vec3(surf(q - vec2(e, 0.)) - surf(q + vec2(e, 0.)), 2. * e, surf(q - vec2(0., e)) - surf(q + vec2(0., e)))); gl_Position = projectionMatrix * modelViewMatrix * vec4(p, 1.); }`,
  fragmentShader: P ? FLUID.disc(P, NOISE) : `${NOISE} uniform float side, glow, flash, foam, t; varying vec3 p, n; void main(){ if (p.z * side < 0.) discard; vec3 N = normalize(n), V = normalize(vec3(0., .16, 1.));
    float f = pow(1. - clamp(abs(dot(N, V)), 0., 1.), 2.); vec3 H = normalize(V + normalize(vec3(-.5, .9, .25))); float sp = pow(clamp(dot(N, H), 0., 1.), 40.);
    vec3 c = mix(vec3(.035, .13, .045), vec3(.21, .42, .19), clamp(.5 + 1.6 * dot(N, vec3(-.6, .1, .5)), 0., 1.)) * (.55 + .5 * f) + vec3(.8, 1., .85) * sp * .8 + vec3(.24, .7, .24) * (glow * .6 + flash);
    c = mix(c, vec3(.42, .64, .36), foam * smoothstep(.45, .75, fbm(p.xz * 14. + t))); c *= mix(1., .35, smoothstep(.50, .585, length(p.xz))); gl_FragColor = vec4(c, .96); }` })); m.renderOrder = side < 0 ? 2 : 4; return m; });
// szkło: tył (ciemne wnętrze) i przód (odbicia lampy, połysk skraju, przebieg błysku)
const glassGeo = new THREE.CylinderGeometry(0.61, 0.61, 1.24, 160, 1, true); glassGeo.translate(0, -0.03, 0);
const GV = 'varying vec3 p; void main(){ p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }';
const back = new THREE.Mesh(glassGeo, new THREE.ShaderMaterial({ uniforms: U, side: THREE.BackSide, transparent: true, depthWrite: false, vertexShader: GV,
  fragmentShader: P ? FLUID.back(P) : `${NOISE} uniform float glow, flash, t; varying vec3 p; void main(){ float nx = p.x / .61; vec3 c = mix(vec3(.006, .011, .010), vec3(.022, .048, .034), 1. - abs(nx)) + vec3(.04, .16, .04) * (glow + flash); gl_FragColor = vec4(c, .80); }` })); back.renderOrder = 1;
const front = new THREE.Mesh(glassGeo, new THREE.ShaderMaterial({ uniforms: { ...U, sweep: { value: -2 } }, transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, vertexShader: GV,
  fragmentShader: P ? FLUID.front(P) : `${NOISE} uniform float glow, flash, sweep, t; varying vec3 p; void main(){ float nx = p.x / .61, y = p.y; float a = asin(clamp(nx, -1., 1.));
    float sm = .72 + .5 * fbm(vec2(a * 5., y * 2.2) + 4.);                                       // smugi na szkle
    float win = smoothstep(-.98, -.90, a) * smoothstep(-.60, -.70, a) * smoothstep(-.50, -.38, y) * smoothstep(.50, .40, y); win *= .62 + .38 * smoothstep(-.4, .45, y);
    win *= 1. - .85 * smoothstep(.012, .004, abs(y - .19));                                       // szczeblina okna
    float thin = smoothstep(-.53, -.51, a) * smoothstep(-.455, -.475, a) * smoothstep(-.42, -.30, y) * smoothstep(.46, .36, y);
    float cool = smoothstep(.93, 1.02, a) * smoothstep(1.18, 1.08, a) * smoothstep(-.55, -.2, y) * smoothstep(.5, .2, y);
    vec3 c = vec3(1., .93, .84) * (win * .40 + thin * .20) * sm + vec3(.55, .66, .92) * cool * .20 * sm;
    float edge = smoothstep(.90, 1., abs(nx)); c += vec3(.16, .25, .20) * edge * .5 + vec3(.18, .5, .18) * edge * (glow * .5 + flash);
    float sw = y + a * .55 - sweep; c += vec3(.9, 1., .92) * (exp(-sw * sw * 130.) * .55 + exp(-pow(sw + .20, 2.) * 900.) * .35);
    gl_FragColor = vec4(c, clamp(edge * .55, 0., 1.)); }` })); front.renderOrder = 6;
// demon nad taflą
const airMat = new THREE.MeshBasicMaterial({ map: demonTex, transparent: true, depthWrite: false, toneMapped: false });
const air = new THREE.Mesh(new THREE.PlaneGeometry(2 * Demon.BOX.x, Demon.BOX.y1 - Demon.BOX.y0), airMat); air.renderOrder = 3; air.geometry.translate(0, (Demon.BOX.y1 + Demon.BOX.y0) / 2, 0);
g.add(back, ...discs, wall, front, air);

// --- płaszczyzny 2D: krople, dym i łuna ---
const PLANE = (hx, hy) => `varying vec2 p; void main(){ p = position.xy * vec2(${hx.toFixed(5)}, ${hy.toFixed(5)}); gl_Position = vec4(position.xy, 0., 1.); }`;
const quad = new THREE.PlaneGeometry(2, 2), SEG = 64;
const PRE = { transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor };
const dropU = { n: { value: 0 }, a: { value: Array.from({ length: SEG }, () => new THREE.Vector4()) }, r: { value: Array.from({ length: SEG }, () => new THREE.Vector2()) }, glow: U.glow, cr: { value: new THREE.Vector4() } };  // cr: wysokość, postęp, podstawa, czas korony
const dropMat = new THREE.ShaderMaterial({ ...PRE, uniforms: dropU, vertexShader: PLANE(half, half), fragmentShader: P ? FLUID.drop(P, NOISE, SEG) : `${NOISE} uniform vec4 cr; uniform int n; uniform vec4 a[${SEG}]; uniform vec2 r[${SEG}]; uniform float glow; varying vec2 p;
  float rad;                                                                          // promień kropli w tym miejscu (średnia ważona)
  float field(vec2 q){ float d = 0., w = 0.; for (int i = 0; i < ${SEG}; i++) { if (i >= n) break; vec2 A = a[i].xy, B = a[i].zw - A, v = q - A; float h = clamp(dot(v, B) / (dot(B, B) + 1e-6), 0., 1.), R = mix(r[i].x, r[i].y, h), e = length(v - B * h) - R, k = exp(-e * 90.); d += k; w += k * R; } rad = w / (d + 1e-9); return -log(d + 1e-9) / 90.; }
  vec4 sheet(float s){                                                               // błona korony: s = 1 przód, -1 tył walca
    float y = p.y - cr.z, k = 1. + 1.7 * cr.y * clamp(y, 0., 1.), x = p.x / k / .555; if (abs(x) > .999 || cr.x <= 0.) return vec4(0.);
    float an = asin(x) * s + s * 1.7, yb = y + s * .092 * sqrt(1. - x * x); if (yb < 0.) return vec4(0.);
    float sp = pow(vn(vec2(an * 3.4 + 9., 1.)), 1.4) * .75 + pow(vn(vec2(an * 5.2 + 3., 4.)), 3.) * .75, H = cr.x * (.34 + .95 * sp) * (1. - .55 * cr.y * vn(vec2(an * 4., 7.)));
    float u = yb / H, w = fwidth(yb) * 1.2; if (u > 1.05) return vec4(0.);
    float st = fbm(vec2(an * 6.5 + yb * 1.5, yb * 3.2 - cr.w * 5.)), hole = smoothstep(.30, .55, st + (1. - u) * .9 - cr.y * .55), e = smoothstep(1., .80, u);
    float side = .5 + .5 * x * -s, m = smoothstep(H + w, H - w, yb) * hole * smoothstep(1., .72, cr.y);
    vec3 c = mix(vec3(.012, .045, .016), vec3(.085, .235, .075), st * 1.1 * side + .18 * u) + vec3(.40, .62, .32) * pow(1. - e, 1.5) * (.35 + side) + vec3(.7, .95, .6) * pow(smoothstep(.52, .78, st), 2.) * .40 * side;
    return vec4(c * m, m * (s > 0. ? .90 : .97)); }
  void main(){ vec4 k0 = sheet(-1.), k1 = sheet(1.), cw = vec4(k0.rgb * (1. - k1.a) + k1.rgb, k0.a + k1.a - k0.a * k1.a);
    float d = n > 0 ? field(p) : 1., rr = rad; if (d > .02) { gl_FragColor = cw; return; } float e = .004; vec2 gr = vec2(field(p + vec2(e, 0.)) - d, field(p + vec2(0., e)) - d) / e;
    float in1 = clamp(-d / max(rr, .006), 0., 1.), z = sqrt(1. - (1. - in1) * (1. - in1)); vec3 N = normalize(vec3(gr * (1. - in1), z + .02));
    float li = clamp(dot(N, normalize(vec3(-.55, .65, .5))), 0., 1.), ex = pow(clamp(dot(N, normalize(vec3(.4, -.6, .6))), 0., 1.), 2.);
    vec3 c = mix(vec3(.008, .034, .012), vec3(.095, .240, .080), li * li) + vec3(.17, .40, .14) * ex * (.7 + glow) + vec3(.92, 1., .86) * pow(clamp(dot(N, normalize(vec3(-.42, .55, .72))), 0., 1.), 26.) * 1.3;
    float m = smoothstep(.003, -.003, d) * mix(1., .80, in1); c *= smoothstep(-.001, -.012, d) * .88 + .12; gl_FragColor = vec4(c * m + cw.rgb * (1. - m), m + cw.a * (1. - m)); }` });
const SMOKE = /* glsl */`uniform int np; uniform vec4 pf[40]; uniform float seed[40]; uniform float t;
  float dens(vec2 p){ vec2 w = vec2(fbm(p * 2.3 + vec2(0., -t * 1.3)), fbm(p * 2.3 + vec2(9., t * 1.1))) - .5; float s = 0.; p += w * .34;
    for (int i = 0; i < 40; i++) { if (i >= np) break; vec2 v = (p - pf[i].xy) / pf[i].z; float d = dot(v, v); if (d < 5.) s += pf[i].w * exp(-d * 1.9); }
    if (s < .01) return 0.;
    float f = fbm(p * 4.6 + w * 2.4 + vec2(0., -t * 1.9)); return smoothstep(.12, 1.75, s * (.40 + 1.45 * f) - (1. - f) * .38); }
  vec4 smoke(vec2 p, float glow){ float d = dens(p); if (d <= 0.) return vec4(0.); float l = d - dens(p + vec2(-.075, .085)), b = d - dens(p + vec2(.05, -.11));
    vec3 c = vec3(.007, .015, .009) + vec3(.040, .105, .044) * d + vec3(.17, .32, .15) * clamp(l * 1.7, 0., 1.) + vec3(.05, .20, .06) * clamp(b * 1.3, 0., 1.) * (.6 + glow);
    float A = clamp(d * 1.25, 0., .93); return vec4(c * A, A); }`;
const pfU = () => ({ np: { value: 0 }, pf: { value: Array.from({ length: 40 }, () => new THREE.Vector4()) }, seed: { value: new Array(40).fill(0) }, t: U.t });
const wispU = pfU(), wispMat = new THREE.ShaderMaterial({ ...PRE, uniforms: wispU, vertexShader: PLANE(half, half), fragmentShader: `${P ? FLUID.smoke(P, NOISE, SMOKE) : NOISE + SMOKE} varying vec2 p; void main(){ if (np == 0) discard; gl_FragColor = smoke(p + vec2(.31, .1), 0.) * .8; }` });
const wisps = new THREE.Mesh(quad, wispMat), splash = new THREE.Mesh(quad, dropMat);
for (const [m, o] of [[wisps, 7], [splash, 8]]) { m.frustumCulled = false; m.renderOrder = o; scene.add(m); }

const gx = GLOW[0] / PX / 2, gy = GLOW[1] / PX / 2, glowScene = new THREE.Scene();
const glowU = { ...pfU(), glow: U.glow, flash: U.flash, c: { value: 0 }, a: { value: 0 }, ctr: { value: new THREE.Vector3() }, mo: { value: Array.from({ length: 64 }, () => new THREE.Vector4()) }, nm: { value: 0 }, splashL: { value: 0 } };
glowScene.add(new THREE.Mesh(quad, new THREE.ShaderMaterial({ ...PRE, uniforms: glowU, vertexShader: PLANE(gx, gy), fragmentShader: P ? FLUID.glow(P, NOISE, SMOKE, gx, gy) : `${NOISE}${SMOKE}
  uniform float glow, flash, c, a, splashL; uniform vec3 ctr; uniform vec4 mo[64]; uniform int nm; varying vec2 p;
  void main(){ vec2 q = p - ctr.xy; float s = sin(-ctr.z), k = cos(ctr.z); q = mat2(k, s, -s, k) * q;
    vec2 b = abs(q + vec2(0., .12)) - vec2(.40, .62); float d = length(max(b, 0.)) + min(max(b.x, b.y), 0.) - .2, dd = max(d, 0.);
    vec3 G0 = vec3(.026, .078, .030), G1 = vec3(.150, .370, .130), W = vec3(.90, 1., .80);
    float r = length(q * vec2(1., .82)), th = atan(q.y, q.x), fade = smoothstep(2.25, 1.1, length(p / vec2(${gx.toFixed(3)}, ${gy.toFixed(3)})) * 2.25);
    vec3 L = G0 * exp(-dd * 1.35) * glow * 1.25 + G1 * exp(-dd * 4.2) * glow * .70 + mix(G1, W, .35) * exp(-dd * 13.) * glow * .55;
    float ry = 0.; for (int i = 0; i < 3; i++) { float f = float(i); vec2 u2 = vec2(cos(th + f), sin(th + f)) * (1.7 + 1.5 * f); ry += pow(.5 * vn(u2 * 2. + vec2(f * 9., t * .8)) + .5 * vn(u2 * 3.3 - vec2(t * .7, f * 5.)), 3.2) * 1.6 * (1. - .22 * f); }   // snopy
    L += mix(G0, G1, .55) * ry * exp(-dd * 1.15) * smoothstep(0., .5, d + .3) * (glow * 1.15 + flash * 2.);
    if (c > 0.) { vec2 v = q - vec2(0., .60); float e = length(v * vec2(1., 1.7)), rr = .62 + 2.6 * (1. - exp(-c * 3.4)), w = .05 + .32 * c; float sh = exp(-pow((e - rr) / w, 2.)) * exp(-c * 6.5);
      L += mix(G1, W, .45) * sh * .95 + W * exp(-pow(abs(v.y) * 7., 1.2) - abs(v.x) * 1.15) * flash * .9 + mix(G1, W, .4) * exp(-r * r * 1.5) * flash * .55; }
    if (a > 0.) { vec2 v = q - vec2(0., .55); float e = length(v), rr = .55 + 2.4 * a; L += G1 * exp(-pow((e - rr) / (.06 + .5 * a), 2.)) * exp(-a * 9.) * .8 + mix(G1, W, .25) * exp(-dot(v, v) * 2.4) * splashL * .75; }
    vec4 S = smoke(p, glow + splashL); vec3 C = S.rgb; float A = S.a;
    C += L * (1. - A * .55) * fade;
    for (int i = 0; i < 64; i++) { if (i >= nm) break; vec2 v = p - mo[i].xy; float e = dot(v, v) / (mo[i].z * mo[i].z); if (e < 60.) C += (W * exp(-e * 1.6) + G1 * exp(-e * .16) * .38) * mo[i].w; }
    C += (h21(gl_FragCoord.xy + t) - .5) * .0016 * step(.0005, max(C.r, max(C.g, C.b)));
    gl_FragColor = vec4(max(C, 0.), A); }` })));

// --- zapis: premultiplikowany HDR → tonowanie → barwa prosta z alfą ---
const rt = (w, hh) => new THREE.WebGLRenderTarget(w, hh, { type: THREE.HalfFloatType, format: THREE.RGBAFormat, minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter, samples: 0 });
const bodyRT = rt(BODY[0] * SS, BODY[1] * SS), glowRT = rt(GLOW[0] * GLOW_K, GLOW[1] * GLOW_K);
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

export function frame(i) {
  const t = i / M.FPS, p = M.pose(t), sc = p.scale;
  if (P) {  // rzadsze bąble, krople i drobiny – stały wybór, więc nic nie miga
    p.bubbles = p.bubbles.map((b, k) => (M.h(k, 71) < DT.bubbles ? b : [0, 0, 0, 0]));
    p.motes = p.motes.map((q) => [q[0], q[1], q[2], q[3] * DT.motes]);
  }
  all.position.set(0, M.REST_Y + p.lift + p.sink - 1.1 * p.sq * 0.9 + (1 - sc) * -M.REST_Y, 0);
  all.scale.set(sc * (1 + p.sq * 0.75), sc * (1 - p.sq * 0.9), sc); all.rotation.z = p.rot;
  lid.rotation.z = -p.lid;
  Object.assign(U.t, { value: t }); U.level.value = p.level; U.slosh.value = p.slosh; U.wave.value.set(...p.wave); U.dip.value = p.dip; U.foam.value = p.foam; U.churn.value = p.churn; U.glow.value = Math.max(0, p.glow); U.flash.value = p.flash;
  const closed = p.lid < 0.03;
  discs.forEach((m) => { m.visible = !closed; });
  p.bubbles.forEach((b, k) => U.bub.value[k].set(b[0], b[1], b[2], b[3]));
  front.material.uniforms.sweep.value = p.c > 0 ? -1.5 + p.c * 5.2 : -1.6 + t * 9;
  U.hasDemon.value = p.demon ? 1 : 0; air.visible = !!p.demon && p.a < 0.6 && !closed;
  if (p.demon) {
    const d = p.demon; Demon.draw(d, t, P ? DT.demon_rim : 1); demonTex.needsUpdate = true;
    U.dpos.value.set(d.x, d.y, d.rot, 0); U.dscale.value.set(d.sx, d.sy);
    air.position.set(d.x, d.y, 0); air.rotation.z = d.rot; air.scale.set(d.sx, d.sy, 1);
  }
  inner.intensity = 0.5 + 9 * p.glow + 14 * p.flash; burst.intensity = 30 * p.flash + 8 * p.splashLight; if (P) { inner.intensity *= 0.25; burst.intensity *= 0.2; } burst.position.set(0, all.position.y + 0.55, 1.6);
  // krople i korona plusku
  let n = 0; const seg = (ax, ay, bx, by, r0, r1) => { if (n < SEG && Math.max(r0, r1) > 0.001) { dropU.a.value[n].set(ax, ay, bx, by); dropU.r.value[n].set(r0, r1); n++; } };
  const by = M.REST_Y + 0.57;
  for (const [x, y, r, vx, vy, id] of p.drops) { if (P && M.h(id, 72) > DT.drops) continue; const k = Math.min(0.030, r * 3.2 / Math.hypot(vx, vy)); seg(x, by + y, x - vx * k, by + y - vy * k, r, r * 0.35); }
  const cu = p.a / 0.34;
  dropU.cr.value.set(cu > 0 && cu < 1 ? 0.50 * Math.max(0, Math.sin(Math.min(1, cu * 1.12 + 0.06) * 3.1416)) ** 0.8 : 0, cu, all.position.y + all.scale.y * 0.555 + 0.035, p.a);
  dropU.n.value = n; splash.visible = n > 0;
  for (const [u, list, k] of [[wispU, p.puffs.filter((q) => q[4] >= 30 && q[4] < 40), 0.55], [glowU, p.puffs, 1]]) {
    u.np.value = Math.min(40, list.length); list.slice(0, 40).forEach((q, j) => u.pf.value[j].set(q[0], q[1], q[2], q[3] * k));
  }
  wisps.visible = wispU.np.value > 0;
  glowU.c.value = Math.max(0, p.c); glowU.a.value = Math.max(0, p.a); glowU.splashL.value = p.splashLight; glowU.ctr.value.set(all.position.x, all.position.y, p.rot);
  const keep = 1 - p.exit; glowU.nm.value = Math.min(64, p.motes.length); p.motes.slice(0, 64).forEach((q, j) => glowU.mo.value[j].set(q[0], q[1], q[2], q[3] * keep));
  if (p.exit > 0) U.glow.value *= keep;
  R.setRenderTarget(bodyRT); R.clear(); R.render(scene, cam);
  const body = save(bodyRT, 1);
  R.setRenderTarget(glowRT); R.clear(); R.render(glowScene, flat);
  return { body, glow: save(glowRT, 0) };
}
