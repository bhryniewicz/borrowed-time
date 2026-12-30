// Pokaz Czasu: zegarek kieszonkowy na łańcuszku – mosiądz, emalia, szkiełko (jedna bryła), wskazówki liczone w shaderze tarczy (rozmycie ruchu).
import { THREE, STEEL, BRASS, DARK, metal, paint, map1, map2, add, lathe, hoop, stage, NOISE, vecs, col, P, DT, GL, flat3, even } from '/kit_ecto_czas/kit.js';
import * as MT from '/kit_ecto_czas/matte.js';
import * as M from '/big_sand/motion.js';

export const FRAMES = Math.round(M.T.end * M.FPS), EVENTS = Object.fromEntries(Object.entries(M.T).map(([k, v]) => [k, Math.round(v * M.FPS)]));
const st = stage([1000, 880]), { scene, at } = st, K = 0.85;
const GOLD = P ? BRASS : metal(0xd6a24e, 0.50, map2, 0.35), GOLD2 = P ? flat3('#84693f') : metal(0xa97a38, 0.62, map1, 0.5), ENAMEL = P ? even('#7a2a2c') : paint(0x5e1216, 0.38, map2);
const swing = new THREE.Group(), hang = new THREE.Group(), w = new THREE.Group(), cover = new THREE.Group(), chain = new THREE.Group();
scene.add(swing); swing.position.set(0.36, M.PIVOT, 0); swing.add(hang); hang.add(w, chain); w.scale.setScalar(K);

// --- koperta: oś lokalna Y profilu = do widza ---
const shell = new THREE.Group(); shell.rotation.x = Math.PI / 2; w.add(shell);
lathe(shell, [[0.0, -0.20], [0.55, -0.19], [0.80, -0.13], [0.915, -0.02], [0.925, 0.06], [0.90, 0.10]], GOLD2);
hoop(shell, 0.10, 0.875, 0.068, GOLD); hoop(shell, 0.155, 0.80, 0.022, GOLD2); hoop(shell, -0.03, 0.918, 0.020, GOLD);
// szyjka, koronka, kabłąk
add(w, new THREE.CylinderGeometry(0.085, 0.11, 0.16, 32), GOLD, 0, 0.985, 0);
{ const g = new THREE.CylinderGeometry(0.135, 0.125, 0.15, 96, 1), A = g.attributes.position; for (let i = 0; i < A.count; i++) { const q = Math.atan2(A.getZ(i), A.getX(i)), r = Math.hypot(A.getX(i), A.getZ(i)); if (r > 0.05) { const k = 1 + 0.06 * Math.cos(q * (P ? 12 : 20)); A.setX(i, A.getX(i) * k); A.setZ(i, A.getZ(i) * k); } } g.computeVertexNormals(); add(w, g, GOLD, 0, 1.12, 0); }
add(w, new THREE.SphereGeometry(0.10, 32, 16), GOLD2, 0, 1.19, 0).scale.y = 0.6;
const bow = add(w, new THREE.TorusGeometry(0.185, 0.036, 20, 80), GOLD, 0, 1.30, 0); bow.scale.set(1.0, 0.95, 1);
// łańcuszek: ogniwa na przemian, do zaczepu nad polem
{ const c = new THREE.CurvePath(); void c; class Link extends THREE.Curve { getPoint(u) { const q = u * 6.2832, x = Math.cos(q), y = Math.sin(q); return new THREE.Vector3(0.052 * x, 0.052 * y + 0.060 * Math.tanh(y * 4), 0); } }
  const g = new THREE.TubeGeometry(new Link(), 64, 0.021, 12, true); for (let i = 0; i < 34; i++) { const m = add(chain, g, i % 2 ? GOLD : GOLD2, 0, 1.46 * K + 0.05 + i * 0.165, 0); m.rotation.y = i % 2 ? 0.35 : 1.30; m.rotation.z = 0.05 * Math.sin(i * 2.3); } }

// --- tarcza ---
const CAP = 1024, dc = document.createElement('canvas'); dc.width = dc.height = CAP;
{ const x = dc.getContext('2d'), k = CAP / 2; let s = 5; const r = () => { s = (s * 16807) % 2147483647; return s / 2147483647; };
  let g = x.createRadialGradient(k * 0.8, k * 0.75, 40, k, k, k); g.addColorStop(0, '#efe3c6'); g.addColorStop(0.6, '#dccba6'); g.addColorStop(1, '#a88d62'); x.fillStyle = P ? '#d9c9a4' : g; x.fillRect(0, 0, CAP, CAP);
  if (!P) for (let i = 0; i < 260; i++) { x.fillStyle = `rgba(110,74,34,${0.012 + 0.035 * r()})`; x.beginPath(); x.ellipse(r() * CAP, r() * CAP, 8 + 70 * r(), 6 + 40 * r(), r() * 3, 0, 7); x.fill(); }  // patyna
  x.strokeStyle = 'rgba(70,42,20,.35)'; x.lineWidth = 1.4; if (!P) for (let i = 0; i < 9; i++) { let a = r() * 6.28, b = 470; x.beginPath(); x.moveTo(k + Math.cos(a) * b, k + Math.sin(a) * b); for (let j = 0; j < 9; j++) { a += (r() - 0.5) * 0.12; b -= 10 + 22 * r(); x.lineTo(k + Math.cos(a) * b, k + Math.sin(a) * b); } x.stroke(); }  // pęknięcia emalii
  x.translate(k, k); x.strokeStyle = '#1c1413'; x.lineWidth = 5; for (const q of P ? [446] : [478, 446]) { x.beginPath(); x.arc(0, 0, q, 0, 7); x.stroke(); }
  for (let i = 0; i < 60; i += P ? 5 : 1) { x.save(); x.rotate(i * Math.PI / 30); x.lineWidth = i % 5 ? 4 : 13; x.beginPath(); x.moveTo(0, -478); x.lineTo(0, -446); x.stroke(); x.restore(); }
  x.fillStyle = '#1c1413'; x.font = P ? 'bold 122px "DejaVu Serif", serif' : 'bold 104px "DejaVu Serif", serif'; x.textAlign = 'center'; x.textBaseline = 'middle';
  ['XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'].forEach((n, i) => { x.save(); x.rotate(i * Math.PI / 6); x.translate(0, -375); x.scale(n.length > 3 ? 0.62 : 0.78, 1); if (i > 3 && i < 9) x.rotate(Math.PI); if (i === 0) x.fillStyle = '#8c1216'; x.fillText(n, 0, 0); x.restore(); });
  x.font = 'bold 34px "DejaVu Serif", serif'; x.fillStyle = '#4a2c1c'; if (!P) x.fillText('UNDEVIL INC.', 0, 170); x.lineWidth = P ? 5 : 2.5; x.strokeStyle = 'rgba(74,44,28,.8)'; x.beginPath(); x.arc(0, 0, 268, 0, 7); x.stroke(); }
const dialT = new THREE.CanvasTexture(dc); dialT.colorSpace = THREE.SRGBColorSpace; dialT.anisotropy = 8;
const DU = { m: { value: dialT }, h: { value: Array.from({ length: 12 }, () => new THREE.Vector2()) }, lit: { value: -1 }, litK: { value: 0 }, flash: { value: 0 }, glow: { value: 0 }, speed: { value: 0 }, sweep: { value: -2 }, tilt: { value: new THREE.Vector2() }, shade: { value: 0 } };
const GV = 'varying vec2 p; void main(){ p = position.xy; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }';
const HANDS = `
  float sdSeg(vec2 q, float a, float b, float w0, float w1){ float u = clamp((q.y - a) / (b - a), 0., 1.); return length(q - vec2(0., mix(a, b, u))) - mix(w0, w1, u); }
  vec2 rot(vec2 q, float t){ float a = t * 6.28318, c = cos(a), s = sin(a); return vec2(c * q.x - s * q.y, s * q.x + c * q.y); }                       // kąt zgodny z zegarem
  float hourH(vec2 q){ float d = sdSeg(q, -.13, .30, .024, .019); d = min(d, max(length(q - vec2(0., .335)) - .058, -(length(q - vec2(0., .335)) - .026))); return min(d, sdSeg(q, -.0 + .385, .49, .038, .003)); }
  float minH(vec2 q){ float d = sdSeg(q, -.17, .46, .020, .015); d = min(d, max(length(q - vec2(0., .49)) - .042, -(length(q - vec2(0., .49)) - .018))); return min(d, sdSeg(q, .525, .70, .027, .003)); }`;
const dial = new THREE.Mesh(new THREE.CircleGeometry(0.80, 128), new THREE.ShaderMaterial({ uniforms: DU, vertexShader: GV, fragmentShader: P ? MT.dial(HANDS) : `uniform sampler2D m; uniform vec2 h[12], tilt; uniform float lit, litK, flash, glow, speed, shade; varying vec2 p;
${HANDS}
  void main(){ float R = length(p) / .80; vec3 c = texture2D(m, p / 1.60 + .5).rgb; float a = 0., b = 0., sh = 0., hi = 0.;
    for (int i = 0; i < 12; i++) { vec2 qm = rot(p, h[i].x), qh = rot(p, h[i].y), o = vec2(.022, .030) - tilt * .05; float dm = minH(qm), dh = hourH(qh);
      a += smoothstep(.003, -.003, dm); b += smoothstep(.003, -.003, dh); hi += smoothstep(-.001, -.004, dm) * smoothstep(-.012, -.005, dm) * step(qm.x, 0.);
      sh += max(smoothstep(.022, -.012, minH(rot(p - vec2(o.x, -o.y), h[i].x))), smoothstep(.022, -.012, hourH(rot(p - vec2(o.x, -o.y) * .8, h[i].y)))); }
    a /= 12.; b /= 12.; sh /= 12.; hi /= 12.;
    c *= mix(.60, .20, smoothstep(.40, 1.02, R)) * (.78 + .22 * dot(p, vec2(-.6, .8)));                                                              // cień bezela, światło z lewej-góry
    c *= mix(1., .20, shade); c *= 1. - .62 * sh;
    float th = fract(atan(p.x, p.y) / 6.28318 + 1.), on = lit < 0. ? 0. : smoothstep(lit + .004, lit - .05, th), ink = smoothstep(.35, .08, dot(texture2D(m, p / 1.60 + .5).rgb, vec3(.33))) * smoothstep(.52, .60, R);
    c = mix(c, vec3(.95, .13, .006), ink * on * litK); c += vec3(.95, .55, .16) * exp(-pow((th - lit) * 16., 2.)) * smoothstep(.5, .95, R) * step(0., lit) * step(lit, .995) * .8;   // czoło biegnie po cyferblacie
    c += vec3(1., .70, .30) * (flash * (.16 + .7 * exp(-R * R * 5.)) + glow * .10);
    c += vec3(.55, .30, .08) * min(speed * .05, .35) * smoothstep(.1, .8, R) * smoothstep(1., .8, R);
    c = mix(c, vec3(.020, .018, .026), b); c = mix(c, vec3(.028, .024, .034) + vec3(.5, .5, .6) * hi * .7, a);
    float d = length(p) - .040; c = mix(c, vec3(.30, .022, .025) * (1.1 + 9. * dot(p, vec2(-.6, .8))), smoothstep(.003, -.003, d)); c = mix(c, vec3(.9, .6, .5), smoothstep(.012, .004, length(p - vec2(-.012, .014))));
    gl_FragColor = vec4(c, 1.); }` })); dial.position.z = 0.105; w.add(dial);
const glass = new THREE.Mesh(new THREE.CircleGeometry(0.805, 128), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor, uniforms: DU, vertexShader: GV,
  fragmentShader: P ? MT.lens(P) : `${NOISE} uniform float sweep, flash; uniform vec2 tilt; varying vec2 p; void main(){ float R = length(p) / .805, sm = .75 + .45 * fbm(p * 4.); vec2 q = p + tilt * vec2(.55, .4);
    float u = dot(q, normalize(vec2(.75, .66))), v = dot(q, normalize(vec2(-.66, .75))) + .35 * u * u, dome = smoothstep(.98, .90, R);
    float band = (smoothstep(-.47, -.45, u) * smoothstep(-.22, -.24, u) + .6 * smoothstep(-.19, -.18, u) * smoothstep(-.135, -.145, u)) * dome * smoothstep(-.9, .8, v + .3);      // stałe okno piwnicy, sunie z obrotem
    float s = dot(p, normalize(vec2(.75, .66))) + .10 * dot(p, p) - sweep, sw = exp(-s * s * 90.) * .75 + exp(-pow(s + .19, 2.) * 700.) * .45;
    vec3 c = vec3(1., .94, .86) * band * .085 * sm + vec3(1., .95, .82) * sw * dome * (.24 + .4 * flash);
    float e = smoothstep(.88, .99, R); c += vec3(.55, .62, .80) * pow(e, 2.) * .30 * smoothstep(-.3, .9, dot(p, vec2(.7, -.6))) + vec3(1., .85, .65) * pow(e, 2.) * .45 * smoothstep(.1, .8, dot(p, vec2(-.66, .75)));
    gl_FragColor = vec4(c, e * .25); }` })); glass.position.z = 0.17; glass.renderOrder = 5; w.add(glass);

// --- pokrywka na zawiasie z lewej ---
w.add(cover); cover.position.set(-0.93, 0, 0.15);
const cg = new THREE.Group(); cg.rotation.x = Math.PI / 2; cg.position.x = 0.93; cover.add(cg);
lathe(cg, [[0.0, 0.135], [0.30, 0.13], [0.60, 0.10], [0.82, 0.045], [0.895, 0.0]], P ? even(P.metal.brass) : GOLD); hoop(cg, 0.0, 0.885, 0.042, GOLD); hoop(cg, 0.105, 0.60, 0.018, GOLD2); hoop(cg, 0.14, 0.27, 0.020, GOLD2);
lathe(cg, [[0.0, 0.20], [0.09, 0.19], [0.15, 0.14], [0.17, 0.11]], ENAMEL);
lathe(cg, [[0.0, 0.085], [0.30, 0.08], [0.62, 0.045], [0.86, -0.01]], ENAMEL, 0, 0, false); hoop(cg, 0.055, 0.50, P ? 0.034 : 0.024, GOLD); hoop(cg, 0.075, 0.22, 0.018, GOLD);
add(w, new THREE.CylinderGeometry(0.040, 0.040, 0.34, 20), GOLD2, -0.945, 0, 0.12);
const warm = new THREE.PointLight(0xffc070, 0, 6, 1.4); w.add(warm); warm.position.set(0, 0, 1.4);

// --- piasek i błysk (ostra warstwa) ---
const NG = 150, gu = { g: { value: vecs(NG) }, s: { value: vecs(NG) }, n: { value: 0 }, C: { value: new THREE.Vector4() }, star: { value: new THREE.Vector4() } };
const sand = st.layer(gu, P ? MT.sand(NG) : `uniform vec4 g[${NG}], s[${NG}], C, star; uniform int n; varying vec2 p; void main(){ vec2 q = (p - C.xy) / C.z; vec3 c = vec3(0.); float A = 0.;
  for (int i = 0; i < ${NG}; i++) { if (i >= n) break; vec2 d = q - g[i].xy, B = s[i].xy; float h = clamp(-dot(d, B) / (dot(B, B) + 1e-7), 0., 1.), e = length(d + B * h), r = g[i].z * (1. - .7 * h); if (e > r * 5.) continue;
    float m = smoothstep(r, r * .55, e) * (1. - .75 * h); vec3 k = mix(vec3(.42, .20, .05), vec3(1.5, .95, .35), g[i].w); c = c * (1. - m) + k * m; A = max(A, m); c += vec3(.9, .45, .10) * exp(-e * e / (r * r) * .45) * .10; }
  if (star.z > .001) { vec2 v = q - star.xy; float l = star.z, f = exp(-pow(abs(v.x) * 46., 1.1) - abs(v.y) * 3.4 / l) + exp(-pow(abs(v.y) * 46., 1.1) - abs(v.x) * 3.4 / l) + .5 * exp(-dot(v, v) * 60. / l); vec2 r2 = vec2(v.x + v.y, v.x - v.y) * .7071; f += .45 * (exp(-pow(abs(r2.x) * 60., 1.1) - abs(r2.y) * 8. / l) + exp(-pow(abs(r2.y) * 60., 1.1) - abs(r2.x) * 8. / l)); c += vec3(1.5, 1.2, .75) * f * star.w; c *= step(.004, max(c.r, A)); }
  gl_FragColor = vec4(c, A); }`, 12);

// --- łuna ---
const gl = { C: gu.C, t: { value: 0 }, glow: DU.glow, flash: DU.flash, a: { value: 0 }, spd: DU.speed, mo: { value: vecs(70) }, nm: { value: 0 }, keep: { value: 1 } };
const G = (v) => v.toFixed(4);
st.back(gl, `${NOISE} uniform vec4 C, mo[70]; uniform float t, glow, flash, a, spd, keep; uniform int nm; varying vec2 p; void main(){ vec2 q = (p - C.xy) / C.z; float r = length(q), d = max(0., r - .93), th = atan(q.y, q.x), fade = smoothstep(1., .45, length(p / vec2(2.857, 2.286)));
  vec3 G0 = vec3(.085, .046, .014), G1 = vec3(.42, .22, .058), W = vec3(1., .86, .62); vec3 L = (G0 * exp(-d * 1.2) * glow * 1.5 + G1 * exp(-d * 4.) * glow * .8) * ${G(GL.light)}; float ry = 0.;
  for (int i = 0; i < 3; i++) { float f = float(i); vec2 u = vec2(cos(th + f), sin(th + f)) * (1.8 + 1.5 * f); ry += pow(.5 * vn(u * 2. + vec2(f * 9., t * .8)) + .5 * vn(u * 3.3 - vec2(t * .7, f * 5.)), 3.2) * 1.6; }
  L += mix(G0, G1, .55) * ry * exp(-d * .9) * smoothstep(0., .3, d) * (max(0., glow - .30) * 1.3 + flash * 2.4) * ${G(GL.rays)};
  if (a > 0.) { float rr = .92 + 1.9 * (1. - exp(-a * 3.4)), w = .035 + .22 * a, dust = .35 + 1.1 * fbm(vec2(cos(th), sin(th)) * 4. + vec2(r * 2.5 - a * 6., t)); L += mix(G1, W, .5) * exp(-pow((r - rr) / w, 2.)) * exp(-a * 4.) * 1.3 * (.6 + .5 * dust) * ${G(GL.ring)};              // fala
    float r2 = .92 + 1.35 * (1. - exp(-a * 2.4)), pq = exp(-pow((r - r2) / (.16 + .30 * a), 2.)); L += G1 * pq * dust * dust * exp(-a * 1.7) * 1.1 * ${G(GL.ring)}; }                                                      // pierścień pyłu
  L += ${G(GL.ring)} * G1 * .35 * min(spd * .06, 1.) * smoothstep(1.7, .95, r) * smoothstep(.5, .85, vn(vec2(cos(th + t * 9. + r * 1.5), sin(th + t * 9. + r * 1.5)) * 3.));                                               // wir przed uderzeniem
  vec3 c = L * fade; for (int i = 0; i < 70; i++) { if (i >= nm) break; vec2 u = q - mo[i].xy; float e = dot(u, u) / (mo[i].z * mo[i].z); if (e < 60.) c += (W * exp(-e * 1.6) + G1 * exp(-e * .16) * .5) * mo[i].w; }
  c *= keep; if (max(c.r, max(c.g, c.b)) < .0009) c = vec3(0.); gl_FragColor = vec4(max(c, 0.), 0.); }`);

export function frame(i) {
  const t = i / M.FPS, p = M.pose(t);
  if (P) { p.grains = p.grains.filter((v) => M.h(v[6], 72) < DT.drops); p.motes = p.motes.map((q) => [q[0], q[1], q[2], q[3] * DT.motes]); }  // stały wybór – nic nie miga
  swing.rotation.z = p.swing; hang.position.y = p.y - M.PIVOT; w.rotation.set(p.tilt, p.twist, 0); w.scale.set(K * (1 - p.sq * 0.6), K * (1 + p.sq), K); chain.rotation.y = p.twist * 0.6; chain.position.y = p.sq * 1.1;
  cover.rotation.y = -p.cover;
  p.hands.forEach((v, k) => DU.h.value[k].set(v[0], v[1])); DU.lit.value = p.lit; DU.litK.value = p.litK; DU.flash.value = p.flash; DU.glow.value = p.glow; DU.speed.value = p.speed; DU.sweep.value = p.sweep; DU.tilt.value.set(p.twist, -p.tilt); DU.shade.value = Math.exp(-p.cover * 2.2) * 0.9;
  warm.intensity = (1.2 * p.glow + 4.5 * p.flash) * (P ? 0.2 : 1);
  scene.updateMatrixWorld(true); st.cam.updateMatrixWorld();
  const c = at(dial); gu.C.value.set(c[0], c[1], K, 0);
  p.grains.slice(0, NG).forEach((v, j) => { gu.g.value[j].set(v[0], v[1], v[2], v[5]); gu.s.value[j].set(v[3] * 0.030, v[4] * 0.030, 0, 0); }); gu.n.value = Math.min(NG, p.grains.length);
  const s = at(dial, [0, 0.61, 0.08]), k = p.a > 0 ? Math.exp(-p.a * 5) : 0; gu.star.value.set((s[0] - c[0]) / K, (s[1] - c[1]) / K, 0.35 + 1.0 * k, !P && p.a > 0 && p.a < 0.75 ? 1.6 * k : 0); if (gu.star.value.w === 0) gu.star.value.z = 0;
  sand.visible = gu.n.value > 0 || gu.star.value.z > 0;
  gl.t.value = t; gl.a.value = Math.max(0, p.a); gl.keep.value = (1 - p.exit) ** 1.4; gl.nm.value = Math.min(70, p.motes.length); p.motes.slice(0, 70).forEach((v, j) => gl.mo.value[j].set(...v));
  return st.shot();
}
