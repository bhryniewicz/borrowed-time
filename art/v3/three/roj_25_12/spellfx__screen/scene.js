// Ekran bębnów przy zaklęciu: cell (ładunek pola), cast (przebieg po szczelinach i błysk ramy), travel_<id> (symbol
// z wokseli skręca się i leci do komory), impact (komora go połyka). Jednostka = 1 logiczny piksel (w grze 2 px).
// Dwie warstwy: 'e' – jasność energii (addytywnie, dowolna barwa w pack.py), 's' – bryły (R światło, G rodzaj * 32).
import * as THREE from 'three';
const SS = 4, STEEL = 0, D = Math.PI / 180;
const TILT = { bolt: 21, mark: 13, frenzy: 4, rain: -4, overtime: -13, repair: -21, blast: 0 };  // skąd wisi ogon
const L = ['e', 's'];
export const TAPES = {
  cell: { w: 64, h: 72, frames: 12, layers: L }, cast: { w: 176, h: 196, frames: 12, layers: L },
  impact: { w: 88, h: 96, frames: 12, layers: L } };
for (const k in TILT) TAPES['travel_' + k] = { w: 72, h: 88, frames: 8, layers: ['e'] };
const hash = (i, k = 0) => { const x = Math.sin(i * 127.1 + k * 311.7 + 7.3) * 43758.5453; return x - Math.floor(x); };
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), lerp = (a, b, t) => a + (b - a) * t;
const smooth = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);

const R = new THREE.WebGLRenderer({ alpha: false, antialias: true, preserveDrawingBuffer: true });
R.outputColorSpace = THREE.LinearSRGBColorSpace; R.setClearColor(0, 1);
const VSH = `varying vec3 n, e; varying vec3 p; void main(){ vec4 w = modelMatrix*vec4(position,1.); p = w.xyz;
  n = normalize(normalMatrix*normal); vec4 v = viewMatrix*w; e = v.xyz; gl_Position = projectionMatrix*v; }`;
// energia: rdzeń pełny, otoczka gaśnie ku brzegowi bryły
const glow = (i, pow) => new THREE.ShaderMaterial({ transparent: true, depthTest: false, depthWrite: false, blending: THREE.CustomBlending,
  blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, side: THREE.FrontSide, vertexShader: VSH,
  fragmentShader: `varying vec3 n; void main(){ float f = pow(abs(normalize(n).z), ${pow.toFixed(2)}); gl_FragColor = vec4(vec3(f*${i.toFixed(4)}),1.); }` });
const solid = (kind) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: VSH,
  fragmentShader: `varying vec3 p; void main(){ vec3 f = normalize(cross(dFdx(p), dFdy(p)));
    float l = clamp(dot(f, normalize(vec3(-.55,.62,.5)))*.6+.4, 0., 1.); gl_FragColor = vec4(l, ${kind}.0*32./255., 1., 1.); }` });

let E, S;                                              // sceny bieżącej klatki
const add = (g, i, pow = 0) => { const m = new THREE.Mesh(g, glow(i, pow)); E.add(m); return m; };
function tube(pts, r, i, closed = false, halo = 4.2) {  // świecący kanał: rdzeń + otoczka 3D
  if (pts.length < 2 || i <= 0) return;
  const c = new THREE.CurvePath();
  for (let k = 1; k < pts.length; k++) c.add(new THREE.LineCurve3(pts[k - 1], pts[k]));
  if (closed) c.add(new THREE.LineCurve3(pts[pts.length - 1], pts[0]));
  const n = pts.length * 3;
  add(new THREE.TubeGeometry(c, n, r, 8, closed), i);
  if (halo) add(new THREE.TubeGeometry(c, n, r * halo, 10, closed), i * .3, 1.6);
}
const orb = (p, r, i, halo = 3) => { add(new THREE.SphereGeometry(r, 12, 8), i).position.copy(p);
  if (halo) add(new THREE.SphereGeometry(r * halo, 16, 12), i * .4, 2).position.copy(p); };
const bit = (p, r, i, a = 0) => { const m = add(new THREE.OctahedronGeometry(r, 0), i); m.position.copy(p); m.rotation.set(a, a * 1.7, a); };
const jag = (pts, amp, f, step = 5) => {                // poszarpanie prądu, inne w każdej klatce
  const o = [pts[0]];
  for (let k = 1; k < pts.length; k++) { const a = pts[k - 1], b = pts[k], d = b.clone().sub(a), n = Math.max(1, Math.round(d.length() / step));
    const q = V(-d.y, d.x).normalize();
    for (let j = 1; j <= n; j++) o.push(a.clone().addScaledVector(d, j / n).addScaledVector(q, j === n ? 0 : (hash(k * 31 + j, f) - .5) * 2 * amp)); }
  return o; };
const octa = (hw, hh, c) => [V(0, -hh), V(hw - c, -hh), V(hw, -hh + c), V(hw, hh - c), V(hw - c, hh), V(0, hh)];  // prawa połowa od dołu
const mirror = (p) => p.map((v) => V(-v.x, v.y, v.z));
function part(pts, a, b) {                             // kawałek łamanej od a do b (0…1 długości)
  const len = pts.slice(1).map((p, k) => p.distanceTo(pts[k])), T = len.reduce((x, y) => x + y, 0), o = [];
  a *= T; b *= T; let s = 0;
  for (let k = 0; k < len.length; k++) { const s1 = s + len[k];
    if (s1 > a && s < b) { if (!o.length) o.push(pts[k].clone().lerp(pts[k + 1], clamp((a - s) / len[k])));
      o.push(pts[k].clone().lerp(pts[k + 1], clamp((b - s) / len[k]))); }
    s = s1; }
  return o; }
const at = (pts, t) => { const q = part(pts, 0, Math.max(.0005, t)); return q[q.length - 1]; };

// --- cell: 0–3 dwie iskry obiegają pole, 4 błysk, 5–9 obwód zapada się wirem w symbol, 10–11 dogasa
function cell(f) {
  const HW = 22, HH = 26, half = octa(HW, HH, 4), sides = [half, mirror(half)];
  if (f < 4) for (const p of sides) { const h = [.3, .6, .86, 1][f], t = Math.max(0, h - .62);
    tube(jag(part(p, t, h), .9, f), .85, .75); tube(part(p, Math.max(0, h - .22), h), 1.25, .9); orb(at(p, h), 2, 1, 3.2); }
  if (f === 4 || f === 5) { for (const p of sides) tube(jag(p, f === 4 ? 0 : 1.4, f), f === 4 ? 1.7 : 1, f === 4 ? 1 : .75, false, 5);
    const pl = add(new THREE.PlaneGeometry(HW * 2, HH * 2), f === 4 ? .16 : .05); pl.position.z = -5; }
  if (f >= 5 && f <= 9) { const u = (f - 5) / 4, r = lerp(1, .12, smooth(-.1, 1, u));
    for (let k = 0; k < 4; k++) { const arm = [];         // cztery ramiona wiru w głąb (z)
      for (let j = 0; j <= 14; j++) { const v = j / 14, a = k * 90 * D + 45 * D + u * 2.6 + v * 2.1, q = (1 - v * .85) * r;
        arm.push(V(Math.cos(a) * HW * 1.05 * q, Math.sin(a) * HH * 1.05 * q, 10 - v * 26)); }
      tube(arm, lerp(1.1, .8, u), lerp(.8, .95, u), false, 3.4); }
    orb(V(0, 0), lerp(2, 4.6, u), lerp(.4, 1, u), 2.6); }
  if (f >= 10) orb(V(0, 0), f === 10 ? 3 : 1.2, f === 10 ? 1 : .6, f === 10 ? 3 : 2);
  if (f >= 9) for (let k = 0; k < 8; k++) { const a = k * 45 * D, d = [4, 9, 13][f - 9]; if (f < 11 || k % 2) tube([V(Math.cos(a) * d, Math.sin(a) * d), V(Math.cos(a) * (d + [6, 5, 2][f - 9]), Math.sin(a) * (d + [6, 5, 2][f - 9]))], .7, .75, false, 0); }
  if (f >= 4 && f < 10) for (let k = 0; k < 22; k++) { const u = clamp((f - 4 + hash(k, 3)) / 6), a = hash(k) * 6.28 + u * 3, r = (1 - u) ** .8;
    bit(V(Math.cos(a) * 28 * r, Math.sin(a) * 32 * r), .6 + hash(k, 5) * .8, .6 + .4 * u, k + f); }
}
// --- cast: 0–2 szczeliny między polami od środka, 3–4 obieg ramy, 5 błysk całości, 6–9 spływa w dół, 10–11 iskry
const GX = 25, GY = 27, FW = 78, FH = 87;
function cast(f) {
  const rim = octa(FW, FH, 9), rims = [rim, mirror(rim)], gut = [], u = [.34, .7, 1][Math.min(f, 2)];
  for (const s of [-1, 1]) { for (const e of [-1, 1]) { gut.push([V(s * GX, 0), V(s * GX, e * FH)], [V(0, s * GY), V(e * FW, s * GY)]); } }
  if (f < 6) gut.forEach((p, k) => { const a = f < 3 ? Math.max(0, u - .7) : [.3, .62, 0][f - 3], b = f < 3 ? u : 1, i = [.8, .9, .9, .6, .4, .85][f];
    tube(jag(part(p, a, b), f === 5 ? .5 : 1.1, f * 9 + k), f === 5 ? 1 : .8, i, false, f === 5 ? 5 : 3.6);
    if (f < 3) orb(at(p, b), 1.5, 1, 3); });
  if (f < 5) for (const x of [-GX, GX]) for (const y of [-GY, GY]) orb(V(x, y), [2.6, 2, 1.5, 1.2, 1][f], [1, .9, .8, .6, .5][f], 3);
  if (f >= 2 && f < 5) for (const p of rims) {          // obieg ramy: z dołu i z góry naraz, spotkanie w połowie boku
    const h = [.16, .36, .5][f - 2], b = p.slice().reverse();
    for (const q of [p, b]) { tube(jag(part(q, Math.max(0, h - .36), h), 1, f), 1.1, .85); tube(part(q, Math.max(0, h - .12), h), 1.7, 1); orb(at(q, h), 2.2, 1, 3.4); } }
  if (f === 5 || f === 6) { for (const p of rims) { tube(jag(p, f === 5 ? 1.1 : 1.6, f), f === 5 ? 1.5 : 1, f === 5 ? 1 : .8, false, f === 5 ? 5.5 : 3.6);
      if (f === 5) tube(jag(p, 3.2, 77, 9), .7, .6, false, 0);
      for (let k = 0; k < 9; k++) { const a = at(p, (k + .5 + hash(k, f) * .6) / 9.6), o = V(a.x, a.y * .9).normalize().multiplyScalar((hash(k, 8) < .3 ? -1 : 1) * (5 + hash(k, 9) * 7));
        tube(jag([a, a.clone().add(o).add(V((hash(k, 1) - .5) * 8, (hash(k, 2) - .5) * 8))], 2, f + k, 3), .65, f === 5 ? .7 : .45, false, 2.6); } }
    for (const x of [-1, 1]) for (const y of [-1, 1]) for (let k = 0; k < 5; k++) { const a = (45 + (k - 2) * 26) * D, r0 = f === 5 ? 2 : 6, r1 = f === 5 ? 11 - Math.abs(k - 2) * 2 : 9;
      tube([V(x * (FW - 5 + Math.cos(a) * r0), y * (FH - 5 + Math.sin(a) * r0)), V(x * (FW - 5 + Math.cos(a) * r1), y * (FH - 5 + Math.sin(a) * r1))], .8, .85, false, 0); } }
  if (f >= 6 && f < 10) { const top = [1, .74, .46, .2][f - 6];   // spływ: światło ramy opada do środka dołu (tam wylot do komory)
    if (f > 6) for (const p of rims) { tube(jag(part(p, 0, top), .8, f), [0, 1.2, 1.1, 1][f - 6], .85); orb(at(p, top), 1.7, .95, 3); }
    for (const x of [-GX, GX]) { const y0 = lerp(FH, -FH, [.2, .45, .72, .9][f - 6]); tube(jag([V(x, y0), V(x, -FH)], 1, f), .9, .7); }
    orb(V(0, -FH), [2, 3, 4, 4.4][f - 6], 1, 2.8); }
  if (f >= 10) { orb(V(0, -FH), f === 10 ? 2.4 : 1, f === 10 ? 1 : .6, 3); }
  if (f >= 5) for (let k = 0; k < 46; k++) { const a = k / 46 * 4, t = (f - 5 + hash(k)) , side = Math.floor(a), v = a - side;
    const p = side % 2 ? V((side === 1 ? 1 : -1) * FW, lerp(-FH, FH, v)) : V(lerp(-FW, FW, v), side ? FH : -FH), n = side % 2 ? V(side === 1 ? 1 : -1, 0) : V(0, side ? 1 : -1);
    const sp = .8 + hash(k, 2) * 1.2; if (t > 3 + hash(k, 4) * 4) continue;
    bit(p.addScaledVector(n, clamp(t * sp, 0, 8)).add(V(0, -t * t * .28)), .55 + hash(k, 6) * .7, .9 - t * .08, k); }
  // cztery stalowe nity w narożach: podskok przy błysku
  if (f >= 4 && f < 9) for (const x of [-1, 1]) for (const y of [-1, 1]) { const g = new THREE.CylinderGeometry(3.4, 4.2, 4, 8), m = new THREE.Mesh(g, solid(STEEL));
    m.rotation.set(75 * D, 0, 0); m.scale.setScalar([1, 1.25, 1.2, 1, .7][f - 4]); m.rotation.y = f * .5; m.position.set(x * (FW - 5), y * (FH - 5), 0); S.add(m); }
}
// --- travel: symbol z wokseli (punkty z gry) skręca się wokół osi, zwęża i wydłuża w warkocz; głowa w (0,-20)
const vox = {};
function travel(id, f) {
  const u = f / 7, tw = smooth(.2, 1, u), an = TILT[id] * D, ax = V(Math.sin(an), Math.cos(an)), sd = V(Math.cos(an), -Math.sin(an));
  const W = lerp(1, .13, smooth(.25, .95, u)), Hh = lerp(1, .62, smooth(.3, 1, u)), geo = new THREE.BoxGeometry(1, 1, 1);
  const inst = new THREE.InstancedMesh(geo, glowInst, vox[id].length), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), col = new THREE.Color();
  vox[id].forEach((v, k) => { const h = (v.y + 21) / 42, turn = tw * (2.2 + h * 3.4), stretch = h ** 1.7 * smooth(.25, .9, u) * 22;
    const wid = W * lerp(1, 1.4 - h, tw), x = (v.x * Math.cos(turn)) * wid + (hash(k) - .5) * tw * 5 * h, z = v.x * Math.sin(turn) * wid;
    const y = v.y * Hh + stretch + (hash(k, 2) - .5) * tw * 6 * h - 4, s = 1.06 * (hash(k, 7) < tw * h * .8 ? lerp(1, .0, tw) : 1);
    Q.setFromAxisAngle(ax, turn); M.compose(ax.clone().multiplyScalar(y).addScaledVector(sd, x).setZ(z), Q, V(s, s, s)); inst.setMatrixAt(k, M);
    inst.setColorAt(k, col.setScalar(clamp((.42 + .58 * v.l) * lerp(1, 1.1 - .62 * h, tw) * (1 + .35 * (z > 0) * tw)))); });
  E.add(inst);
  const head = ax.clone().multiplyScalar(-21 * Hh - 2);
  if (f > 1) orb(head, lerp(1.2, 4.6, tw), lerp(.5, 1, tw), 3.2);
  if (f > 2) for (const s of [-1, 1]) { const p = []; for (let j = 0; j <= 18; j++) { const v = j / 18, a = v * 7 - f * 1.6 + s * 1.57, r = (1.5 + 6 * v) * (1 - v * .3) * lerp(1.5, .85, u);
      p.push(head.clone().addScaledVector(ax, v * lerp(34, 50, u)).addScaledVector(sd, Math.cos(a) * r).setZ(Math.sin(a) * r)); }
    tube(p.slice(0, 11), 1, .8, false, 3); tube(p.slice(10), .7, .45, false, 0); }
  for (let k = 0; k < 14; k++) { const v = (hash(k) + f * .21) % 1; if (f > 1) bit(head.clone().addScaledVector(ax, 8 + v * 46).addScaledVector(sd, (hash(k, 3) - .5) * 16 * (1 - v * .4)), .5 + hash(k, 5) * .6, .8 - v * .4, k + f); }
}
const glowInst = new THREE.ShaderMaterial({ depthTest: true, vertexShader: `varying vec3 c; varying float l; void main(){ c = instanceColor;
    vec3 n = normalize(mat3(instanceMatrix)*normal); l = .72 + .28*clamp(dot(n, normalize(vec3(-.5,.6,.6))),0.,1.); gl_Position = projectionMatrix*viewMatrix*instanceMatrix*vec4(position,1.); }`,
  fragmentShader: 'varying vec3 c; varying float l; void main(){ gl_FragColor = vec4(c*l, 1.); }' });
// --- impact: 0–3 lej ściąga smugi do środka komory, 4 błysk, 5–8 pierścień uderza o ścianki, 9–11 dym w górę
function impact(f) {
  const ring = (r, y, t, i, tilt = 68) => { if (i <= 0) return; for (const [w, k, p] of [[t, i, 0], [t * 3.4, i * .3, 1.6]]) { const m = add(new THREE.TorusGeometry(r, w, 8, 48), k, p); m.rotation.x = tilt * D; m.position.y = y; } };
  if (f < 5) { const u = f / 4;
    for (let k = 0; k < 7; k++) { const p = [], a0 = k / 7 * 6.28 + f * .75, len = [.45, .8, 1, .8, .4][f], s = [.0, .1, .3, .55, .75][f];
      for (let j = 0; j <= 12; j++) { const v = 1 - clamp(s + (j / 12) * len * (1 - s)), r = 20 * v ** 1.4 + 1, a = a0 - v * 2.2; p.push(V(Math.cos(a) * r, 34 * v ** 1.1 + Math.sin(a) * r * .38, Math.sin(a) * r)); }
      if (f < 4) { tube(p.slice(0, 7), .7, .5 + .2 * u, false, 2.6); tube(p.slice(6), 1.3, .75 + .2 * u, false, 3); } }
    if (f < 4) ring(lerp(21, 6, u), lerp(24, 2, u), 1.1, .8);
    orb(V(0, 0), [1, 1.8, 3, 4.6, 8][f], 1, [2, 2.6, 3, 3, 3.2][f]); }
  if (f >= 4 && f < 9) { const u = (f - 4) / 4, r = lerp(9, 23, 1 - (1 - u) ** 2); if (f > 4) ring(r, -15, lerp(1.7, .6, u), [0, .95, .8, .6, .4][f - 4], 78);
    if (f === 5) orb(V(0, -2), 4.5, .8, 3.4);
    for (let k = 0; k < 12; k++) { const a = k * 30 * D + .2, d0 = lerp(8, 40, u), l = [13, 6, 0, 0, 0][f - 4] * (k % 2 ? .6 : 1); if (l) tube([V(Math.cos(a) * d0, Math.sin(a) * d0 * .8), V(Math.cos(a) * (d0 + l), Math.sin(a) * (d0 + l) * .8)], .8, .9, false, 0); } }
  if (f >= 6) for (let k = 0; k < 9; k++) { const t = f - 6 + hash(k) * 2, x = (hash(k, 2) - .5) * 26, r = (2.2 + hash(k, 3) * 3) * clamp(1.15 - t * .16); if (r > .3) add(new THREE.SphereGeometry(r * 1.5, 14, 10), .15 - t * .011, 1.2).position.set(x + Math.sin(t + k) * 3, -4 + t * 4.6, 0); }
  if (f >= 4) for (let k = 0; k < 20; k++) { const t = f - 4 + .3, a = hash(k) * 6.28, v = 3 + hash(k, 2) * 4.5; if (t > 4 + hash(k, 3) * 4) continue;
    bit(V(Math.cos(a) * v * t * .85, Math.sin(a) * v * t * .6 + t * 2 - t * t * .42), .6 + hash(k, 4) * .7, 1 - t * .08, k + f); }
}
const cam = new THREE.OrthographicCamera(-1, 1, 1, -1, -200, 200); cam.position.z = 0;
const free = (s) => s.traverse((m) => { if (m.isMesh) { m.geometry.dispose(); if (m.material !== glowInst) m.material.dispose(); } });
window.api = { tapes: TAPES,
  async load(map) { for (const [k, src] of Object.entries(map)) { const im = new Image(); im.src = src; await im.decode();
    const c = document.createElement('canvas'); c.width = c.height = 84; const x = c.getContext('2d'); x.drawImage(im, 0, 0); const d = x.getImageData(0, 0, 84, 84).data;
    vox[k] = []; for (let j = 0; j < 42; j++) for (let i = 0; i < 42; i++) { const o = (j * 2 * 84 + i * 2) * 4; if (d[o + 3] < 128) continue;
      const l = Math.max(d[o], d[o + 1], d[o + 2]) / 255; if (l > .28) vox[k].push({ x: i - 20.5, y: 20.5 - j, l: clamp((l * .55 + d[o + 1] / 255 * .55)) }); } } },
  render(k, f, l) { const t = TAPES[k]; E = new THREE.Scene(); S = new THREE.Scene();
    if (k.startsWith('travel_')) travel(k.slice(7), f); else ({ cell, cast, impact })[k](f);
    R.setSize(t.w * SS, t.h * SS); Object.assign(cam, { left: -t.w / 2, right: t.w / 2, top: t.h / 2, bottom: -t.h / 2 }); cam.updateProjectionMatrix();
    R.render(l === 'e' ? E : S, cam); const u = R.domElement.toDataURL(); free(E); free(S); return u; } };
window.ready = true;
