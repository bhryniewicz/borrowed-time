// Pokaz Ektoplazmy: ssawka Undevil Inc. (własny projekt: ciemny lejek, turbina, szklany zbiornik, manometr, pistoletowy uchwyt) wciąga duszka.
import * as KIT from '/kit_ecto_czas/kit.js';
import { vec } from '/mat_presets.js';
import { THREE, INK, metal, paint, map1, map2, add, lathe, rivets, stage, quad, PRE, NOISE, SMOKE, pfU, vecs, col, P, DT, GL, flat3 } from '/kit_ecto_czas/kit.js';
import * as MT from '/kit_ecto_czas/matte.js';
import { smoke as matSmoke } from '/matte_fluid.js';
import { RoundedBoxGeometry } from 'three/addons/geometries/RoundedBoxGeometry.js';
import * as TANK from '/kit_ecto_czas/tank.js';
import * as M from '/big_souls/motion.js';
import * as Ghost from '/big_souls/ghost.js';

export const FRAMES = Math.round(M.T.end * M.FPS), EVENTS = Object.fromEntries(Object.entries(M.T).map(([k, v]) => [k, Math.round(v * M.FPS)]));
const st = stage([1400, 880]), { scene, at } = st, U = TANK.U, K = 0.82, TK = 0.80;
const all = new THREE.Group(), g = new THREE.Group(), horn = new THREE.Group(), tank = new THREE.Group(), lid = new THREE.Group();
scene.add(all); all.add(g); g.add(horn, tank); horn.rotation.z = Math.PI / 2; g.rotation.x = 0.10;
tank.position.set(0.30, 1.16, 0); tank.scale.setScalar(TK); tank.add(lid);
// Ssawka cała w ciemnym metalu, bez mosiądzu (decyzja autora 30.12.2026). `edged` = flat3 + płaska jasna krawędź od lewej-góry, żeby bryła odcinała się od sali.
const edged = (color, edge) => { const m = flat3(color), base = m.onBeforeCompile; m.onBeforeCompile = (h) => { base(h); h.fragmentShader = h.fragmentShader.replace('#include <opaque_fragment>',
  `{ vec3 en = normalize(normal); float nv = abs(dot(en, normalize(vViewPosition))); outgoingLight = mix(outgoingLight, ${vec(edge)}, smoothstep(.50, .42, nv) * smoothstep(-.05, .12, dot(en.xy, vec2(-.5, .86)))); }
#include <opaque_fragment>`); }; m.customProgramCacheKey = () => `edged_${color}_${edge}`; return m; };
const STEEL = P ? edged('#474957', '#8a8da0') : KIT.STEEL, STEEL2 = P ? edged('#393a46', '#74778a') : KIT.STEEL2, DARK = P ? flat3('#1f1f26') : KIT.DARK;
const BRASS = P ? edged('#5a5c6c', '#9a9db0') : KIT.BRASS;   // obręcze i okucia: najjaśniejszy z ciemnych tonów
const hoop = (to, y, r, w, mat = BRASS) => KIT.hoop(to, y, r, w, mat);
const RUBBER = P ? flat3('#34333c') : paint(0x17161b, 0.65), GRIP = P ? edged('#2f2e38', '#5f6172') : paint(0x4a1719, 0.62, map1);

// --- lejek i korpus: oś lokalna Y = do przodu dyszy ---
lathe(horn, [[0.17, 0.30], [0.19, 0.46], [0.235, 0.66], [0.32, 0.86], [0.455, 1.04], [0.60, 1.15]], BRASS);
hoop(horn, 1.15, 0.60, 0.050); hoop(horn, 0.66, 0.245, 0.030, STEEL); hoop(horn, 0.90, 0.350, 0.022, STEEL);
for (let i = 0; i < 6; i++) {  // stalowe żebra lejka
  const q = i / 6 * Math.PI * 2 + 0.3, pts = [[0.21, 0.45], [0.265, 0.68], [0.36, 0.88], [0.50, 1.045], [0.615, 1.13]].map(([r, y]) => new THREE.Vector3(Math.cos(q) * r, y, Math.sin(q) * r));
  add(horn, new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts), 40, 0.024, 10), STEEL);
}
const mouthU = { t: U.t, run: { value: 0 }, flash: U.flash };
const inside = new THREE.Mesh(new THREE.LatheGeometry([[0.0, 0.42], [0.15, 0.44], [0.20, 0.66], [0.29, 0.86], [0.43, 1.05], [0.57, 1.15]].map((p) => new THREE.Vector2(...p)), 96), new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: mouthU,
  vertexShader: 'varying vec3 p; void main(){ p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: P ? MT.mouth(P, NOISE).replace('vec3(.030, .024, .020)', 'vec3(.018, .018, .026)') : `${NOISE} uniform float t, run, flash; varying vec3 p; void main(){ float r = length(p.xz) / .57, th = atan(p.z, p.x), s = vn(vec2(cos(th + r * 5. + t * 26.), sin(th + r * 5. + t * 26.)) * 3.5 + r);
    vec3 c = mix(vec3(.004, .006, .005), vec3(.055, .040, .024), smoothstep(.45, 1., r)) + vec3(.10, .42, .13) * run * (pow(s, 2.) * 1.6 * smoothstep(1.05, .3, r) + .9 * exp(-r * r * 9.)) + vec3(.4, .9, .4) * flash * exp(-r * r * 4.); gl_FragColor = vec4(c, 1.); }` }));
horn.add(inside);
const bodyL = (prof, mat) => lathe(horn, prof, mat);
bodyL([[0.24, 0.34], [0.265, 0.30], [0.265, -0.12], [0.25, -0.16]], STEEL);
hoop(horn, 0.32, 0.235, 0.040); hoop(horn, 0.06, 0.268, 0.024);
bodyL([[0.26, -0.12], [0.36, -0.17], [0.385, -0.26], [0.385, -0.60], [0.36, -0.69], [0.26, -0.74]], STEEL2);      // turbina
hoop(horn, -0.22, 0.385, 0.036); hoop(horn, -0.64, 0.380, 0.036); rivets(horn, 14, 0.418, -0.22, 0.016, BRASS); rivets(horn, 14, 0.414, -0.64, 0.016, BRASS);
bodyL([[0.27, -0.72], [0.25, -0.86], [0.17, -0.95], [0.0, -0.98]], BRASS);
for (let i = 0; i < 9; i++) { const q = i / 9 * Math.PI * 2, m = add(horn, new RoundedBoxGeometry(0.045, 0.24, 0.03, 3, 0.012), DARK, Math.cos(q) * 0.385, -0.43, Math.sin(q) * 0.385); m.rotation.y = -q + Math.PI / 2; }  // szczeliny
// naklejka egzemplarza testowego na turbinie (zamiast mosiężnej tabliczki), wygięta po walcu i lekko krzywo przyklejona
const tag = document.createElement('canvas'); tag.width = 512; tag.height = 576; { const x = tag.getContext('2d'); x.fillStyle = '#d8b5b5'; x.fillRect(0, 0, 512, 576); x.fillStyle = '#1b1a1d'; x.textAlign = 'center';
  x.strokeStyle = '#1b1a1d'; x.lineJoin = 'round'; const big = (txt, h, y, sy, w) => { x.save(); x.translate(256, y); x.scale(1, sy); x.font = `bold ${h}px sans-serif`; x.lineWidth = w; x.strokeText(txt, 0, 0, 440); x.fillText(txt, 0, 0, 440); x.restore(); };
  big('TEST', 178, 236, 1.40, 10); big('03', 300, 524, 1.05, 8); }  // grube litery: wygładzenie malarskie zjada cienkie kreski
const tagT = new THREE.CanvasTexture(tag); tagT.colorSpace = THREE.SRGBColorSpace; tagT.anisotropy = 8;
{ const geo = new THREE.PlaneGeometry(0.37, 0.42, 1, 24), q = geo.attributes.position, R0 = 0.425; for (let i = 0; i < q.count; i++) { const a = q.getY(i) / R0; q.setXYZ(i, q.getX(i), Math.sin(a) * R0, Math.cos(a) * R0); } geo.computeVertexNormals();
  const m = add(g, geo, MT.flatTex(THREE, tagT), 0.43, 0, 0, false); m.rotation.z = 0.06; m.rotation.x = -0.08; }
// uchwyt ze spustem
const grip = add(g, new RoundedBoxGeometry(0.21, 0.62, 0.20, 5, 0.07), GRIP, 0.36, -0.62, 0); grip.rotation.z = 0.26;
const butt = add(g, new RoundedBoxGeometry(0.27, 0.085, 0.25, 4, 0.03), BRASS, 0.445, -0.93, 0); butt.rotation.z = 0.26;
const guard = add(g, new THREE.TorusGeometry(0.15, 0.022, 12, 48, Math.PI * 1.1), BRASS, 0.13, -0.42, 0); guard.rotation.z = Math.PI * 0.98;
const trig = add(g, new RoundedBoxGeometry(0.045, 0.17, 0.05, 3, 0.02), STEEL, 0.14, -0.44, 0); trig.rotation.z = -0.25;
// wąż od turbiny do zbiornika: karbowana guma
{ const c = new THREE.CatmullRomCurve3([[0.98, 0.02, 0], [1.20, 0.10, 0.06], [1.28, 0.42, 0.10], [1.12, 0.62, 0.08], [0.86, 0.60, 0.04], [0.70, 0.62, 0]].map((v) => new THREE.Vector3(...v)));
  const geo = new THREE.TubeGeometry(c, 260, 0.078, 20), P = geo.attributes.position, N = geo.attributes.normal; for (let i = 0; i < P.count; i++) { const k = 0.016 * Math.sin(Math.floor(i / 21) / 260 * 6.2832 * 24); P.setXYZ(i, P.getX(i) + N.getX(i) * k, P.getY(i) + N.getY(i) * k, P.getZ(i) + N.getZ(i) * k); } geo.computeVertexNormals(); add(g, geo, RUBBER);
  for (const u of [0.0, 0.985]) { const p = c.getPointAt(u), d = c.getTangentAt(u), m = add(g, new THREE.TorusGeometry(0.085, 0.035, 14, 40), BRASS, p.x, p.y, p.z); m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), d); } }
// manometr na trzonku przed zbiornikiem
const dial = new THREE.Group(); g.add(dial); dial.position.set(-0.42, 0.56, 0.10);
add(g, new THREE.CylinderGeometry(0.04, 0.055, 0.34, 20), BRASS, -0.40, 0.34, 0.04);
{ const b = lathe(dial, [[0.0, -0.05], [0.20, -0.05], [0.235, -0.02], [0.235, 0.05], [0.205, 0.075], [0.185, 0.06]], BRASS); b.rotation.x = Math.PI / 2; }
const face = document.createElement('canvas'); face.width = face.height = 256; { const x = face.getContext('2d'); const gr = x.createRadialGradient(110, 100, 10, 128, 128, 130); gr.addColorStop(0, '#e8dcc0'); gr.addColorStop(1, '#9c8766'); x.fillStyle = P ? '#24232a' : gr; x.fillRect(0, 0, 256, 256); x.translate(128, 128); x.strokeStyle = P ? '#7a2a2c' : '#a01818'; x.lineWidth = 16; x.beginPath(); x.arc(0, 0, 92, -0.55, 0.65); x.stroke(); x.strokeStyle = P ? '#d8b5b5' : '#1d1512'; for (let i = 0; i <= 10; i++) { x.save(); x.rotate(-2.3 + i * 0.46); x.lineWidth = i % 5 ? 5 : 10; x.beginPath(); x.moveTo(0, -108); x.lineTo(0, i % 5 ? -88 : -78); x.stroke(); x.restore(); } }
const faceT = new THREE.CanvasTexture(face); faceT.colorSpace = THREE.SRGBColorSpace;
add(dial, new THREE.CircleGeometry(0.195, 48), P ? MT.flatTex(THREE, faceT) : new THREE.MeshStandardMaterial({ map: faceT, roughness: 0.6 }), 0, 0, 0.052, false);
const needle = new THREE.Group(); dial.add(needle); needle.position.z = 0.066; add(needle, new THREE.PlaneGeometry(P ? 0.034 : 0.022, 0.17), new THREE.MeshBasicMaterial({ color: P ? col(0xd8b5b5) : col(0x7a0d0d) }), 0, 0.055, 0, false); add(needle, new THREE.SphereGeometry(0.022, 16, 12), BRASS, 0, 0, 0, false);

// --- zbiornik ---
lathe(tank, [[0.655, -0.66], [0.655, -0.74], [0.60, -0.86], [0.45, -0.95], [0.34, -1.02], [0.33, -1.16]], STEEL2);
hoop(tank, -0.66, 0.648, 0.075); hoop(tank, -1.04, 0.335, 0.05); hoop(tank, 0.575, 0.617, 0.036); rivets(tank, 14, 0.722, -0.66, 0.020, BRASS);
for (const [a, k] of [[1.40, 1], [-1.40, 1], [Math.PI - 0.7, 0.8], [0.7 - Math.PI, 0.8]]) add(tank, new THREE.CylinderGeometry(0.036 * k, 0.036 * k, 1.16, 24), STEEL, Math.sin(a) * 0.652, -0.06, Math.cos(a) * 0.652);
lathe(lid, [[0.655, 0.0], [0.655, 0.08], [0.62, 0.19], [0.50, 0.30], [0.32, 0.36], [0.16, 0.375], [0.0, 0.38]], STEEL); hoop(lid, 0.035, 0.648, 0.070); rivets(lid, 14, 0.718, 0.035, 0.020, BRASS);
lathe(lid, [[0.13, 0.36], [0.12, 0.44], [0.075, 0.47], [0.075, 0.54], [0.13, 0.57], [0.13, 0.62], [0.05, 0.655], [0.0, 0.66]], BRASS);  // zawór bezpieczeństwa
const under = add(lid, new THREE.CircleGeometry(0.64, 96), DARK, 0, -0.02, 0, false); under.rotation.x = Math.PI / 2;
TANK.mount(tank);
// Ektoplazma w szczelinie pod pokrywą i ściekająca po szkle
const OOZE = `if (b <= 0. || p.z < 0. || p.y > top) discard; float a = asin(clamp(p.x / .672, -1., 1.)), g0 = smoothstep(0., .10, b);
    float e = p.y - (.60 - g0 * (.10 + .07 * vn(vec2(a * 5., 2.)))), hi = 0.;                                       // brzeg i krople ściekające (e > 0 = ciecz)
    for (int k = 0; k < 2; k++) { float f = float(k), q = a * (2.7 + f * 1.3) + f * 1.7, id = floor(q), c = fract(q) - .5 - .30 * (h21(vec2(id, f)) - .5), w = .15 + .20 * h21(vec2(id, f + 3.));
      float v = b - .06 - .30 * h21(vec2(id, f + 7.)), len = max(0., v) * (.45 + .95 * h21(vec2(id, f + 5.))) * (1. - .12 * v); float end = .56 - len, y = p.y - end;
      float ww = w * (.62 + .38 * exp(-max(0., y - .08) * 7.)), cap = y > .07 ? ww - abs(c) : ww - length(vec2(c, (y - .07) * (2.7 + f * 1.3) * .60)); e = max(e, cap * .30 * step(.001, len)); }`;
const ooze = new THREE.Mesh(new THREE.CylinderGeometry(0.672, 0.672, 1.9, 160, 1, true), new THREE.ShaderMaterial({ transparent: true, uniforms: { ...U, b: { value: 0 }, top: { value: 0 } },
  vertexShader: 'varying vec3 p; void main(){ p = position; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: P ? MT.ooze(P, NOISE, OOZE.replace('(.45 + .95 *', '(.22 + .50 *')) : `${NOISE} uniform float t, b, top, glow, flash; varying vec3 p; void main(){ ${OOZE}
    if (e < 0.) discard; float in1 = smoothstep(0., .045, e), n = fbm(vec2(a * 6., p.y * 4. + t * 1.4));
    vec3 c = mix(vec3(.020, .075, .026), vec3(.150, .400, .125), in1 * (.35 + .8 * n)) + vec3(.55, .85, .45) * smoothstep(.012, .022, e) * smoothstep(.040, .024, e) * (.35 + .4 * smoothstep(.2, -.6, a)) + vec3(.10, .40, .10) * (glow * .5 + flash);
    c *= mix(.35, 1., sqrt(max(0., 1. - p.x * p.x / .452))); gl_FragColor = vec4(c, smoothstep(0., .006, e) * .96); }` })); ooze.renderOrder = 7; tank.add(ooze);
const lightIn = new THREE.PointLight(0x7fc46a, 0, 5, 1.6), lightM = new THREE.PointLight(0x9fe08a, 0, 5, 1.5); tank.add(lightIn); lightIn.position.set(0, 0, 1.3); horn.add(lightM); lightM.position.set(0, 1.5, 0);

// --- warstwy obrazu: wir, duszek, iskry, krople ---
const cone = { N: { value: new THREE.Vector2() }, ax: { value: new THREE.Vector2(-1, 0) }, t: U.t, run: { value: 0 }, pull: { value: 0 } };
st.layer(cone, P ? MT.cone(P, NOISE) : `${NOISE} uniform vec2 N, ax; uniform float t, run, pull; varying vec2 p; void main(){ if (run <= 0.) discard; vec2 d = p - N; float a = dot(d, ax), b = dot(d, vec2(-ax.y, ax.x)), L = 1.52; if (a < -.05 || a > L) discard;
  float rad = .36 + .27 * a, r = b / rad; if (abs(r) > 1.12) discard; vec3 c = vec3(0.); float A = 0., fade = smoothstep(L, L * .35, a) * smoothstep(-.05, .10, a);
  float th = asin(clamp(r, -1., 1.));
  for (int k = 0; k < 2; k++) { float s = k == 0 ? 1. : -1., q = th * s + (k == 0 ? 0. : 3.1416) + a * 1.9 + t * 15.; vec2 cq = vec2(cos(q), sin(q)); float w = vn(cq * 2.4 + vec2(a * .7, t * .6)) * .6 + .4 * vn(cq * 5.5 + vec2(a * 1.6 + t * 3., 4.));
    float st = smoothstep(.56, .86, w) * smoothstep(1.02, .75, abs(r)); c += mix(vec3(.04, .26, .06), vec3(.24, .92, .27), smoothstep(.72, .92, w)) * st * (k == 0 ? .75 : .30); }
  float lane = floor(r * 9.), h1 = h21(vec2(lane, 3.)), u = fract(a / 1.7 + t * (1.5 + h1) + h1 * 7.), dash = smoothstep(.20, .0, u) * smoothstep(0., .02, u) * smoothstep(.13, .02, abs(fract(r * 9.) - .5)) * step(.35, h1);  // drobiny pędzące do dyszy
  c += vec3(.45, 1., .42) * dash * 1.1; c += vec3(.05, .20, .06) * (1. - r * r) * .30;
  gl_FragColor = vec4(c * fade * run * (1.0 + .7 * pull), 0.); }`, 9);
const ghostT = new THREE.CanvasTexture(Ghost.canvas); ghostT.colorSpace = THREE.SRGBColorSpace; ghostT.anisotropy = 8;
const gu = { ...cone, m: { value: ghostT }, g: { value: new THREE.Vector4() }, k: { value: 1 }, al: { value: 1 }, S: { value: 0 }, half2: { value: new THREE.Vector2(st.hx, st.hy) } };
const spirit = new THREE.Mesh(new THREE.PlaneGeometry(1.6, 2, 60, 80), new THREE.ShaderMaterial({ ...PRE, side: THREE.DoubleSide, uniforms: gu,
  vertexShader: `uniform vec2 N, ax, half2; uniform vec4 g; uniform float k, S, t; varying vec2 u; varying float d; void main(){ u = uv; vec2 v = (position.xy + vec2(0., -.05)) * k; float c = cos(g.z), s = sin(g.z); vec2 w = g.xy + mat2(c, s, -s, c) * v, r = w - N, px = vec2(-ax.y, ax.x);
    float a = dot(r, ax), b = dot(r, px), sh = pow(S, 2.3), near = exp(-max(0., a - .7) * 1.5), a1 = a - sh * 3.1 * (.62 + .75 * near) - .16 * S * near * sin(t * 30.);
    float f = mix(1., clamp(.05 + max(a1, 0.) / 1.45, .05, 1.), smoothstep(0., .40, S)); b = b * f * mix(1., .72 + .28 * cos(a1 * 4. + t * 16.), S) + .13 * S * min(max(a1, 0.), .6) * sin(a1 * 6. + t * 21.);
    d = a1; vec2 q = N + ax * a1 + px * b; gl_Position = vec4(q / half2, 0., 1.); }`,
  fragmentShader: P ? `${MT.IA} uniform sampler2D m; uniform float al; varying vec2 u; varying float d; void main(){ if (d < -.03) discard; vec4 c = texture2D(m, u); c.a *= al; gl_FragColor = vec4(ia(c.rgb) * c.a, c.a); }` : 'uniform sampler2D m; uniform float al, S; varying vec2 u; varying float d; void main(){ if (d < -.03) discard; vec4 c = texture2D(m, u); c.rgb *= 1.15 + .5 * S; c.a *= al * .97; gl_FragColor = vec4(c.rgb * c.a, c.a); }' }));
spirit.frustumCulled = false; spirit.renderOrder = 10; scene.add(spirit);
const NS = 40, arcU = { a: { value: vecs(NS) }, w: { value: new Array(NS).fill(0) }, n: { value: 0 } };
const arcs = st.layer(arcU, P ? MT.arc(P, NS) : `uniform vec4 a[${NS}]; uniform float w[${NS}]; uniform int n; varying vec2 p; void main(){ if (n == 0) discard; vec3 c = vec3(0.); for (int i = 0; i < ${NS}; i++) { if (i >= n) break; vec2 B = a[i].zw - a[i].xy, v = p - a[i].xy; float h = clamp(dot(v, B) / (dot(B, B) + 1e-6), 0., 1.), e = length(v - B * h); if (e < .13) c = max(c, (vec3(.95, 1., .92) * smoothstep(.0085, .003, e) * 1.6 + vec3(.30, .85, .42) * (exp(-e * 60.) * .55 - .001)) * w[i]); } gl_FragColor = vec4(max(c, 0.), 0.); }`, 11);
const drops = st.layer(TANK.dropU, TANK.DROPS, 12);

// --- łuna ---
const G = (v) => v.toFixed(4);
const gl = { ...pfU(U.t), glow: U.glow, flash: U.flash, run: cone.run, N: cone.N, ax: cone.ax, b: { value: 0 }, ha: { value: 0 }, C: { value: new THREE.Vector4() }, mo: { value: vecs(60) }, nm: { value: 0 }, keep: { value: 1 } };
st.back(gl, `${P ? matSmoke(P, NOISE, SMOKE) : NOISE + SMOKE} uniform float glow, flash, run, b, ha, keep; uniform vec2 N, ax; uniform vec4 C, mo[60]; uniform int nm; varying vec2 p; void main(){
  vec2 q = (p - C.xy) / C.z, z = abs(q) - vec2(.40, .52); float d = max(0., length(max(z, 0.)) + min(max(z.x, z.y), 0.) - .2), fade = smoothstep(1., .45, length(p / vec2(2.857, 2.286)));
  vec3 G0 = vec3(.026, .078, .030), G1 = vec3(.150, .370, .130), W = vec3(.90, 1., .80);
  vec3 L = (G0 * exp(-d * 1.15) * glow * 1.6 + G1 * exp(-d * 3.6) * glow * .85) * ${G(GL.light)}; float th = atan(q.y, q.x), ry = 0.;
  for (int i = 0; i < 3; i++) { float f = float(i); vec2 u2 = vec2(cos(th + f), sin(th + f)) * (1.7 + 1.5 * f); ry += pow(.5 * vn(u2 * 2. + vec2(f * 9., t * .8)) + .5 * vn(u2 * 3.3 - vec2(t * .7, f * 5.)), 3.2) * 1.6; }
  L += mix(G0, G1, .55) * ry * exp(-d * .95) * smoothstep(0., .4, d) * (max(0., glow - .3) * 1.5 + flash * 2.) * ${G(GL.rays)};
  if (b > 0.) { float e = length((q - vec2(0., .6)) * vec2(1., 1.5)), rr = .6 + 2.9 * (1. - exp(-b * 3.2)), w = .05 + .32 * b; L += mix(G1, W, .45) * exp(-pow((e - rr) / w, 2.)) * exp(-b * 5.5) * 1.1 * ${G(GL.ring)}; }
  vec2 v = p - N; if (ha > 0.) { float e = length(v), rr = .3 + 2.6 * ha; L += (mix(G1, W, .3) * exp(-pow((e - rr) / (.06 + .5 * ha), 2.)) * exp(-ha * 9.) + mix(G1, W, .3) * exp(-dot(v, v) * 2.2) * exp(-ha * 9.) * .9) * ${G(GL.ring)}; }
  float a = dot(v, ax), bb = dot(v, vec2(-ax.y, ax.x)) / (.5 + .45 * max(a, 0.)); L += ${G(P ? 0.5 : 1)} * G1 * run * .50 * exp(-bb * bb * 2.2) * smoothstep(-.4, .1, a) * smoothstep(2.6, .2, a) * (.6 + .8 * vn(vec2(bb * 3. + a * 4. + t * 14., a * 2. + t * 5.))) + G1 * run * .5 * exp(-dot(v, v) * 3.);
  vec4 S = smoke(q, glow); vec3 c = S.rgb + L * (1. - S.a * .5) * fade;
  for (int i = 0; i < 60; i++) { if (i >= nm) break; vec2 u = q - mo[i].xy; float e = dot(u, u) / (mo[i].z * mo[i].z); if (e < 60.) c += (W * exp(-e * 1.6) + G1 * exp(-e * .16) * .4) * mo[i].w; }
  c *= keep; if (max(c.r, max(c.g, c.b)) < .0009) c = vec3(0.); gl_FragColor = vec4(max(c, 0.), S.a * keep); }`);

export function frame(i) {
  const t = i / M.FPS, p = M.pose(t), sc = p.scale * K;
  if (P) {  // rzadsze bąble, krople i drobiny – stały wybór, więc nic nie miga
    p.bubbles = p.bubbles.map((b, k) => (M.h(k, 71) < DT.bubbles ? b : [0, 0, 0, 0]));
    p.drops = p.drops.filter((d) => M.h(d[5], 72) < DT.drops);
    p.motes = p.motes.map((q) => [q[0], q[1], q[2], q[3] * DT.motes]);
  }
  all.position.set(p.x, p.y + 0.10 * (1 - p.scale), 0); all.rotation.z = -p.rot * 1; all.scale.set(sc * (1 + p.sq * 0.6), sc * (1 - p.sq * 0.7), sc);
  g.rotation.y = p.yaw; tank.rotation.y = -p.yaw; dial.rotation.y = -p.yaw * 0.7; needle.rotation.z = -p.needle;
  lid.position.y = 0.60 + p.lid; lid.rotation.z = p.lidRot;
  Object.assign(U.t, { value: t }); for (const k of ['level', 'slosh', 'foam', 'churn', 'glow', 'flash']) U[k].value = p[k]; U.wave.value.set(...p.wave); U.dip.value = 0;
  if (p.exit) U.glow.value *= 1 - p.exit;
  p.bubbles.forEach((b, k) => U.bub.value[k].set(b[0], b[1], b[2], b[3]));
  TANK.front.material.uniforms.sweep.value = p.b > 0 ? -1.4 + p.b * 4.2 : -1.6 + t * 5;
  TANK.discs.forEach((m) => { m.visible = p.level < 0.58; });
  U.hasDemon.value = p.inside ? 1 : 0;
  const who = p.ghost || p.inside; if (who) { Ghost.draw(who, !!P); ghostT.needsUpdate = true; TANK.redraw(); }
  if (p.inside) { U.dpos.value.set(p.inside.x, p.inside.y, p.inside.rot, 0); U.dscale.value.setScalar(p.inside.k); }
  ooze.material.uniforms.b.value = p.drip; ooze.material.uniforms.top.value = 0.60 + p.lid; ooze.visible = p.drip > 0;
  mouthU.run.value = p.run; lightIn.intensity = 0.3 + 5 * U.glow.value + 9 * p.flash; lightM.intensity = 5 * p.run + 8 * p.flash; if (P) { lightIn.intensity *= 0.25; lightM.intensity *= 0.2; }
  scene.updateMatrixWorld(true); st.cam.updateMatrixWorld();
  const N = at(horn, [0, 1.12, 0]), F = [M.GX, M.GY], q = Math.hypot(F[0] - N[0], F[1] - N[1]) || 1, ax = p.a < 0.02 && p.run > 0 ? [(F[0] - N[0]) / q, (F[1] - N[1]) / q] : [-0.97, 0.24];
  cone.N.value.set(...N); cone.ax.value.set(...ax); cone.run.value = p.run; cone.pull.value = p.suck;
  spirit.visible = !!p.ghost && p.suck < 1; if (p.ghost) { gu.g.value.set(p.ghost.x, p.ghost.y, p.ghost.rot, 0); gu.k.value = p.ghost.k; gu.al.value = p.ghost.a; gu.S.value = p.suck; }
  // iskry statyczne na obręczy dyszy (nowy kształt co 2 klatki) i na pokrywie przy kipieniu
  let n = 0; const step = Math.floor(i / 2), bolt = (A, B, j, k, bright) => { let prev = A; for (let s = 1; s <= k && n < NS; s++) { const u = s / k, off = s === k ? 0 : (M.h(j * 9 + s, step) - 0.5) * 0.24, o2 = s === k ? 0 : (M.h(j * 9 + s, step + 50) - 0.5) * 0.16, P = [A[0] + (B[0] - A[0]) * u + off, A[1] + (B[1] - A[1]) * u + o2]; arcU.a.value[n].set(...prev, ...P); arcU.w.value[n++] = bright * (i % 2 ? 0.55 : 1); prev = P; } };
  const zap = p.run > 0.1 ? (P ? 1 : 3) : p.a > 0 && p.a < 0.3 ? (P ? 2 : 4) : 0;
  for (let j = 0; j < zap; j++) { const a0 = M.h(j, step + 9) * 6.28, a1 = a0 + 0.9 + 1.4 * M.h(j, step + 19), r = 0.62; bolt(at(horn, [Math.cos(a0) * r, 1.16, Math.sin(a0) * r]), j ? at(horn, [Math.cos(a1) * r, 1.30, Math.sin(a1) * r]) : [N[0] + ax[0] * 0.75, N[1] + ax[1] * 0.75 + 0.4 * (M.h(j, step) - 0.5)], j, 6, 0.9); }
  if (!P && p.b > 0 && p.b < 0.5) for (let j = 0; j < 2; j++) { const s = j ? 1 : -1; bolt(at(tank, [s * 0.66, 0.62 + p.lid, 0.2]), at(tank, [s * (0.72 + 0.2 * M.h(j, step)), -0.1 - 0.5 * M.h(j, step + 4), 0.2]), 5 + j, 6, 0.8 * (1 - p.b * 1.6)); }
  arcU.n.value = p.exit ? 0 : n; arcs.visible = arcU.n.value > 0;
  const c = at(tank), zk = sc * TK * 1.02; TANK.dropU.org.value.set(c[0], c[1], zk, all.rotation.z);
  p.drops.slice(0, TANK.SEG).forEach(([x, y, r, vx, vy], j) => { const v = Math.hypot(vx, vy), k = v < 0.01 ? 0 : Math.min(0.04, r * 3 / v); TANK.dropU.a.value[j].set(x, y, x - vx * k, y - vy * k); TANK.dropU.r.value[j].set(r, k ? r * 0.35 : r); });
  TANK.dropU.n.value = p.exit > 0.5 ? 0 : Math.min(TANK.SEG, p.drops.length); const cu = p.b / 0.36; TANK.dropU.cr.value.set(cu > 0 && cu < 1 ? 0 * cu : 0, cu, 0.60, Math.max(0, p.b)); drops.visible = p.b > 0;
  gl.C.value.set(c[0], c[1], zk, 0); gl.b.value = Math.max(0, p.b); gl.ha.value = Math.max(0, p.a); gl.keep.value = (1 - p.exit) ** 1.5;
  gl.np.value = Math.min(40, p.puffs.length); p.puffs.slice(0, 40).forEach((v, j) => gl.pf.value[j].set(v[0], v[1], v[2], v[3]));
  gl.nm.value = Math.min(60, p.motes.length); p.motes.slice(0, 60).forEach((v, j) => gl.mo.value[j].set(...v));
  return st.shot();
}
