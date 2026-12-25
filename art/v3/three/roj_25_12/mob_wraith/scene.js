// mob_wraith – zjawa z ektoplazmy (three.js jako aparat). 1 jednostka = 1 komórka kratki 80×80, y = 0 to dół klatki.
import * as T from 'three';
const S = 8, N = 80, TAU = Math.PI * 2;
const R = new T.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true }); R.setSize(N * S, N * S); R.setClearColor(0, 1);
const cam = new T.OrthographicCamera(-40, 40, 40, -40, 1, 400); cam.position.set(0, 40 + 26, 150); cam.lookAt(0, 40, 0);
const scene = new T.Scene(), mode = { value: 0 };
const PART = { shroud: 1, face: 2, horn: 3, pit: 4, eye: 5, iron: 6, arm: 7, hood: 8 };
const mat = (part) => new T.ShaderMaterial({ side: T.DoubleSide, uniforms: { mode, part: { value: part } },
  vertexShader: 'attribute float along; varying float u; varying vec3 n; void main(){ u=along; n=normalize(normalMatrix*normal); gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: `uniform float mode, part; varying float u; varying vec3 n;
  void main(){ vec3 m = normalize(n); bool back = m.z < 0.; if (back) m = -m;
    if (mode < .5) { gl_FragColor = vec4((part == 8. && back ? 9. : part) / 255., clamp(u, 0., 1.), 0., 1.); return; }
    float key = max(dot(m, normalize(vec3(-.62, .70, .55))), 0.), fill = max(dot(m, normalize(vec3(.7, -.2, .5))), 0.);
    gl_FragColor = vec4(clamp(.10 + .82 * key + .16 * fill, 0., 1.), pow(1. - m.z, 2.), 0., 1.); }` });
const M = Object.fromEntries(Object.entries(PART).map(([k, v]) => [k, mat(v)]));
const add = (g, m, p, s = [1, 1, 1], r = [0, 0, 0], u = 0) => {
  if (!g.attributes.along) g.setAttribute('along', new T.BufferAttribute(new Float32Array(g.attributes.position.count).fill(u), 1));
  const o = new T.Mesh(g, M[m]); o.position.set(...p.at); o.scale.set(...s); o.rotation.set(...r); p.to.add(o); return o; };
const at = (to, ...v) => ({ to, at: v });
/** Rura po krzywej: rad(u, kąt) – promień, u zapisane w atrybucie `along`. */
function tube(pts, rad, m, to, u0 = 0, u1 = 1, seg = 60, rs = 40) {
  const c = new T.CatmullRomCurve3(pts.map((p) => new T.Vector3(...p))), P = [], U = [], I = [];
  for (let i = 0; i <= seg; i++) { const u = i / seg, p = c.getPoint(u), t = c.getTangent(u), a = new T.Vector3(-t.y, t.x, 0).normalize(), b = new T.Vector3().crossVectors(t, a);
    for (let j = 0; j < rs; j++) { const q = j / rs * TAU, r = rad(u, q); P.push(p.x + r * (a.x * Math.cos(q) + b.x * Math.sin(q)), p.y + r * (a.y * Math.cos(q) + b.y * Math.sin(q)), p.z + r * (a.z * Math.cos(q) + b.z * Math.sin(q))); U.push(u0 + (u1 - u0) * u);
      if (i < seg) { const k = i * rs + j, l = i * rs + (j + 1) % rs; I.push(k, l, k + rs, l, l + rs, k + rs); } } }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(P, 3)); g.setAttribute('along', new T.Float32BufferAttribute(U, 1)); g.setIndex(I); g.computeVertexNormals();
  return add(g, m, at(to, 0, 0, 0)); }
const lerp = (a, b, t) => a + (b - a) * t, V = (a, b, t) => a.map((x, i) => lerp(x, b[i], t));

function pose(anim, f, n) {
  const w = f / n * TAU, s = Math.sin(w), c = Math.cos(w);
  const p = { x: 0, y: 0, lean: 0, trail: 0, amp: 2.2, ph: w, turns: 1, jaw: .75, headR: 0, headY: 0, near: [15, -10], far: [17, -5], fall: 0, stretch: 1, chain: s * 1.2 };
  if (anim === 'idle') Object.assign(p, { y: 1.3 * s, headR: .04 * c, jaw: .7 + .15 * s, near: [15 + c * .8, -11 + s * 1.2], far: [18 - c * .8, -5 - s * 1.2] });
  if (anim === 'walk') Object.assign(p, { x: -2.5, y: 1.5 * Math.sin(2 * w), lean: 4.5, trail: 6, amp: 3.4, headR: -.12 + .05 * Math.sin(2 * w), jaw: .95 + .2 * s,
    near: [17 + 5 * c, -3 + 5 * s], far: [18 - 5 * c, -2 - 5 * s], chain: -2.5 + 2 * s });
  if (anim === 'hit') { const k = [1, .85, .45, .12][f]; Object.assign(p, { x: -6 * k, y: 1.5 * k, lean: -7 * k, trail: -5 * k, headR: .5 * k, jaw: .7 + .8 * k, amp: 2.2 + 2 * k, ph: f * .5,
    near: V([15, -10], [16, 11], k), far: V([18, -5], [15, 15], k), chain: 5 * k }); }
  if (anim === 'die') { const k = f / 7, e = Math.min(1, f / 3); Object.assign(p, { x: -4 * e, y: 1 + 1.5 * k, lean: -5 * e, headR: .35 + .3 * e, jaw: 1.5, amp: 2.5 + 4 * k, ph: f * .8, stretch: 1 + .04 * k,
    near: V([15, 6], [13, 17], e), far: V([15, 12], [9, 21], e), fall: f, chain: 4 * (1 - e) }); }
  return p; }

function build(anim, f, n) {
  scene.clear(); const p = pose(anim, f, n), G = new T.Group(); G.position.set(p.x, 0, 0); scene.add(G);
  const Y = (y) => 8 + (y - 8) * p.stretch + p.y, wave = (t, o = 0) => p.amp * t * t * Math.sin(p.ph * p.turns - t * 5.2 + o);
  const L = (y) => p.lean * (y - 25) / 25;                                   // pochylenie rośnie ku głowie
  // całun: szyja -> barki -> talia -> ogon zwinięty za plecami
  const sp = [[3, 49], [1.5, 43], [-1, 34], [-4, 25], [-9 - p.trail * .6, 17], [-18 - p.trail, 12], [-27 - p.trail * .8, 14.5]];
  tube(sp.map(([x, y], i) => { const t = i / 6; return [x + L(y) + wave(t, 1.4) * .4, Y(y) + wave(t), 0]; }),
    (u, q) => { const r = u < .16 ? lerp(4.5, 10.5, Math.sin(u / .16 * Math.PI / 2)) : u < .5 ? lerp(10.5, 8.2, (u - .16) / .34) : 8.2 * Math.pow(1 - (u - .5) / .5, .85) + .15;
      return r * (1 + (.05 + .13 * u) * Math.cos(5 * q + u * 5 + Math.sin(p.ph) * .35) + .04 * Math.cos(11 * q + 2)); }, 'shroud', G);
  // strzępy całunu odchodzące od bioder
  for (const [x, y, dx, dy, z, r, o] of [[-1, 27, -3, -17, 5, 3.4, .4], [-7, 28, -13, -9, -3, 3.2, 2.2], [3, 30, 2, -13, 3, 2.6, 3.6]]) {
    const q = (t) => [x + L(y) + dx * t - p.trail * .8 * t * t + Math.sin(p.ph - t * 4 + o) * p.amp * .7 * t, Y(y) + dy * t + Math.cos(p.ph - t * 3 + o) * .8 * t, z];
    tube([0, .33, .66, 1].map(q), (u) => r * Math.pow(1 - u, .8) + .1, 'shroud', G, .42, .98, 24, 14); }
  // głowa: twarz w kapturze, rogi, ślepia
  const hx = 5 + L(53), hy = Y(55), H = new T.Group(); H.position.set(hx, hy, 2); H.rotation.set(.06, .5, p.headR, 'ZYX'); G.add(H);
  add(new T.SphereGeometry(7.4, 32, 24), 'face', at(H, 0, .6, .6), [.92, 1.05, 1]);
  add(new T.SphereGeometry(5, 24, 18), 'face', at(H, 0, -5 - p.jaw * 1.6, 2.4), [.86, 1, .95]);
  const hood = new T.SphereGeometry(10.2, 40, 30, 0, TAU, .98, Math.PI - .98); hood.rotateX(Math.PI / 2);
  const hp = hood.attributes.position; for (let i = 0; i < hp.count; i++) { let x = hp.getX(i), y = hp.getY(i), z = hp.getZ(i); const b = Math.max(0, -z / 10.2), t = Math.max(0, y / 10.2);
    hp.setXYZ(i, x * (1 - .1 * t), y * 1.12 + 2.5 * b * t, z * (1 + .35 * b * t)); }
  hood.computeVertexNormals(); add(hood, 'hood', at(H, 0, -.4, 0));
  for (const sx of [-1, 1]) {
    add(new T.SphereGeometry(2.5, 16, 12), 'pit', at(H, sx * 3.1, .9, 6.1), [1, 1.15, .9], [0, 0, sx * .35]);
    add(new T.SphereGeometry(1.15, 12, 10), 'eye', at(H, sx * 3.0, .7, 8.0));
    tube([[sx * 5, 6.5, 1.5], [sx * 8, 10, 1], [sx * 8.6, 14, .5], [sx * 6.4, 17.5, 1.5]], (u) => 2.0 * (1 - u) + .25, 'horn', H, 0, 0, 20, 12); }
  add(new T.SphereGeometry(2.7, 16, 14), 'pit', at(H, 0, -5.2 - p.jaw, 5.6), [.74, .42 + p.jaw * .85, .8]);
  // ręce: z tyłu i z przodu, z wystrzępionym rękawem, trzy szpony, przednia w pękniętej obręczy
  for (const [far, d] of [[1, p.far], [0, p.near]]) {
    const z = far ? -9 : 9, sh = [2 + L(43) + (far ? 5 : -3), Y(43), z * .8], e = [sh[0] + d[0], sh[1] + d[1], z + 3], el = [sh[0] + d[0] * .42, sh[1] + d[1] * .5 - 4.5, z + 1];
    tube([sh, el, e], (u) => lerp(4.2, 1.5, Math.min(1, u * 1.5)), 'arm', G, 0, 0, 30, 16);
    tube([sh, V(sh, el, .6), el, V(el, e, .22), [el[0] - 1.5 - p.trail * .3, el[1] - 7 + Math.sin(p.ph + far * 2), z]], (u) => lerp(5, .2, Math.pow(u, 2.2)), 'shroud', G, .1, .7, 34, 18);
    const a = Math.atan2(e[1] - el[1], e[0] - el[0]);
    for (const k of [-1, 0, 1]) { const b = a + k * .52, r = k ? 5 : 6; tube([e, [e[0] + Math.cos(b) * r * .55, e[1] + Math.sin(b) * r * .55, e[2]], [e[0] + Math.cos(b - .3) * r, e[1] + Math.sin(b - .3) * r, e[2]]], (u) => 1.15 * (1 - u) + .3, 'arm', G, 0, 0, 12, 10); }
    if (!far && !p.fall) { const w0 = V(el, e, .66); add(new T.TorusGeometry(2.1, .95, 10, 20), 'iron', at(G, ...w0), [1, 1, 1.6], [0, Math.PI / 2 - .5, a, 'ZYX']); chain(G, w0[0], w0[1] - 2.6, w0[2] + 1, 3, p.chain); } }
  // żelazna obroża z zerwanym łańcuchem; po rozpadzie spada na posadzkę
  const g = p.fall ? Math.min(1, Math.pow(p.fall / 4, 2)) : 0, cx = lerp(3.4 + L(47), 0, g), cy = lerp(Y(46.2), 4.5, g);
  add(new T.TorusGeometry(8.6 - 1.6 * g, 1.7, 12, 36), 'iron', at(G, cx, cy - 1.8 * (1 - g), 2), [1, 1, 1.25], [Math.PI / 2 + .28 * (1 - g), .16 * (1 - g), 0]);
  if (g < 1) chain(G, cx + 2, cy - 7, 12.5, 4, p.chain);
}
function chain(to, x, y, z, k, sway) { for (let i = 0; i < k; i++) add(new T.TorusGeometry(1.25, .55, 8, 14), 'iron', at(to, x + sway * (i / k) ** 1.4, y - i * 2.5, z), [i % 2 ? .55 : 1, 1.3, 1], [0, i % 2 ? .9 : 0, 0]); }

window.api = { render(anim, f, n) { build(anim, f, n); const o = {}; for (const [k, m] of [['id', 0], ['key', 1]]) { mode.value = m; R.render(scene, cam); o[k] = R.domElement.toDataURL('image/png'); }
  scene.traverse((m) => m.geometry && m.geometry.dispose()); return o; } };
R.outputColorSpace = T.LinearSRGBColorSpace; window.ready = true;
