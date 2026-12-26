// Zaklęcie „Naprawa”: klucz z zapadką, iskry spawania, zielona mgła. Jednostka = 1 piksel logiczny (w pliku x2).
// Warstwa solid: R = jasność, G = rodzaj/8 (1 stal, 2 czerwień śruby, 3 żelazo, 4 iskra). Warstwa mist: gęstość (addytywnie).
import * as THREE from 'three';
const SS = 8, FPS = 18, D = Math.PI / 180;
// w, h klatki logicznej; ax, ay = kotwica od lewej / od dołu
const TAPES = { cast: { n: 12, w: 88, h: 88, ax: 44, ay: 44 }, fly: { n: 8, w: 64, h: 48, ax: 20, ay: 24 },
  shard: { n: 6, w: 32, h: 32, ax: 12, ay: 16 }, hit: { n: 14, w: 80, h: 96, ax: 40, ay: 8 } };
let s = 1;
const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true, premultipliedAlpha: false });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const VS = `varying vec3 n; varying vec3 q; void main(){ q = position; n = mat3(modelMatrix)*normal;
  gl_Position = projectionMatrix*viewMatrix*modelMatrix*vec4(position,1.); }`;
const mat = (kind, bias = 0) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { heat: { value: 0 } }, vertexShader: VS,
  fragmentShader: `varying vec3 n; varying vec3 q; uniform float heat; void main(){
    float l = clamp(dot(normalize(n), normalize(vec3(-.5,.62,.6)))*.62+.33+${bias.toFixed(2)}, 0., 1.);
    ${kind === 1 ? 'l += (n.z > .9 ? -.16 : .0) + q.x*(-.016) + smoothstep(-8.,8.,q.y)*.06;' : ''}
    gl_FragColor = vec4(clamp(l+heat,0.,1.), ${(kind / 8).toFixed(3)}, 0., 1.); }` });
const spark = () => new THREE.ShaderMaterial({ uniforms: { l: { value: 1 } }, vertexShader: VS,
  fragmentShader: 'uniform float l; void main(){ gl_FragColor = vec4(l, .5, 0., 1.); }' });

function wrench() {
  const g = new THREE.Group(), sh = new THREE.Shape(), r = 7.4, hw = 1.9, sw = 4.3, pts = [];
  const a0 = -Math.acos(hw / r), a1 = Math.acos(sw / r);
  for (let i = 0; i <= 14; i++) { const a = a0 + (a1 - a0) * i / 14; pts.push([Math.cos(a) * r, Math.sin(a) * r]); }
  const right = [[hw, -19], ...pts, [sw, -1.2], [2, -3.6]];
  right.forEach((p, i) => (i ? sh.lineTo(...p) : sh.moveTo(...p)));
  [...right].reverse().forEach((p) => sh.lineTo(-p[0], p[1]));
  const ex = { depth: 2.4, bevelEnabled: true, bevelThickness: 1.1, bevelSize: 1.05, bevelSegments: 1, curveSegments: 10 };
  const head = new THREE.Mesh(new THREE.ExtrudeGeometry(sh, ex), mat(1));
  const ring = new THREE.Shape().absarc(0, -21.5, 4.3, 0, Math.PI * 2), hole = new THREE.Path().absarc(0, -21.5, 1.7, 0, Math.PI * 2);
  ring.holes.push(hole);
  const end = new THREE.Mesh(new THREE.ExtrudeGeometry(ring, ex), mat(1));
  const groove = new THREE.Mesh(new THREE.BoxGeometry(1.3, 8, 1), mat(3, .1)); groove.position.set(.4, -12.5, 3.4);
  g.add(head, end, groove); return g;
}
const nut = () => {
  const g = new THREE.Group(), m = new THREE.Mesh(new THREE.CylinderGeometry(4, 4.3, 5, 6), mat(2)); m.rotation.x = Math.PI / 2;
  const c = new THREE.Mesh(new THREE.CylinderGeometry(1.5, 1.5, 1, 10), mat(2, .5)); c.rotation.x = Math.PI / 2; c.position.z = 2.8;
  g.add(m, c); return g;
};
function ratchet(rad = 17) { // koło zapadkowe z zębami skośnymi: zasłania ikonę we wnęce
  const g = new THREE.Group(), sh = new THREE.Shape(), N = 10;
  for (let i = 0; i < N; i++) for (const [da, r] of [[0, rad - 3.6], [.18, rad], [.52, rad], [.70, rad - 3.6]]) {
    const a = -(i + da) / N * Math.PI * 2, p = [Math.cos(a) * r, Math.sin(a) * r]; (i || da) ? sh.lineTo(...p) : sh.moveTo(...p); }
  g.add(new THREE.Mesh(new THREE.ExtrudeGeometry(sh, { depth: 2, bevelEnabled: true, bevelThickness: 1, bevelSize: .6, bevelSegments: 1 }), mat(3, -.18)));
  const t = new THREE.Mesh(new THREE.TorusGeometry(rad - 6, .9, 6, 40), mat(3, .1)); t.position.z = 3; g.add(t);
  for (let i = 0; i < 6; i++) { const b = new THREE.Mesh(new THREE.SphereGeometry(1.2, 8, 6), mat(3, .35)), a = i * 60 * D + .5;
    b.position.set(Math.cos(a) * (rad - 3.7), Math.sin(a) * (rad - 3.7), 3); g.add(b); }
  return g;
}
const boxG = new THREE.BoxGeometry(1, 1, 1), octG = new THREE.OctahedronGeometry(1, 0), planeG = new THREE.PlaneGeometry(2, 2);
const heat = (o, h) => o.traverse((m) => { if (m.material?.uniforms.heat) m.material.uniforms.heat.value = h; });

// snop iskier: chwila, środek, zakres kątów (stopnie), prędkości; opór K i ciążenie
function sheaf(sc, list, o) {
  for (let i = 0; i < o.n; i++) {
    const a = rr(o.a0, o.a1) * D, v = rr(o.v0, o.v1), m = new THREE.Mesh(boxG, spark()); sc.add(m);
    list.push({ m, t0: o.t + rr(0, o.spread || .02), x: o.x, y: o.y, vx: Math.cos(a) * v, vy: Math.sin(a) * v, life: rr(o.l0, o.l1), z: rnd() < .72 ? -2 : 20, g: o.g ?? 190, w: rnd() < .35 ? 1.7 : 1.05 });
  }
}
function poseSparks(list, t) {
  const K = 5;
  for (const p of list) {
    const u = t - p.t0, k = u / p.life; p.m.visible = u >= 0 && k < 1; if (!p.m.visible) continue;
    const e = (1 - Math.exp(-K * u)) / K, q = Math.exp(-K * u), vx = p.vx * q, vy = p.vy * q - p.g * u, sp = Math.hypot(vx, vy);
    const len = Math.max(1.1, Math.min(9, sp * .045)) * (k > .7 ? .5 : 1);
    p.m.position.set(p.x + p.vx * e, p.y + p.vy * e - p.g * u * u / 2, p.z); p.m.rotation.z = Math.atan2(vy, vx);
    p.m.scale.set(len, k > .6 ? 1 : p.w, 1); p.m.material.uniforms.l.value = 1 - k;
  }
}
function star(sc) { // jądro spawu: czteroramienna gwiazda
  const g = new THREE.Group();
  for (const [a, l, w] of [[0, 1, .085], [90, 1, .085], [45, .62, .08], [135, .62, .08], [20, .5, .06], [110, .5, .06]]) {
    const m = new THREE.Mesh(octG, spark()); m.scale.set(l, w, .1); m.rotation.z = a * D; g.add(m); }
  g.position.z = -3;
  const c = new THREE.Mesh(octG, spark()); c.scale.set(.1, .1, .1); c.position.z = 30; g.add(c); sc.add(g); return g;
}
const puffMat = () => new THREE.ShaderMaterial({ transparent: true, depthTest: false, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor,
  uniforms: { d: { value: 1 } }, vertexShader: VS,
  fragmentShader: 'varying vec3 q; uniform float d; void main(){ float f = max(0., 1.-dot(q.xy,q.xy)); f = d*f*f; gl_FragColor = vec4(f,f,f,f); }' });

function build(name) {
  const solid = new THREE.Scene(), mist = new THREE.Scene(), sp = [], T = TAPES[name]; let pose;
  if (name === 'cast') {
    s = 11;
    const wh = ratchet(), w = wrench(), n = nut(), st = star(solid); w.position.z = 6; n.position.z = 7; solid.add(wh, w, n);
    sheaf(solid, sp, { t: 2 / FPS, x: 0, y: 0, n: 16, a0: 20, a1: 160, v0: 70, v1: 170, l0: .12, l1: .24 });
    sheaf(solid, sp, { t: 5 / FPS, x: 0, y: 0, n: 44, a0: -10, a1: 190, v0: 90, v1: 240, l0: .16, l1: .36 });
    //          0    1    2    3    4    5    6    7    8    9    10   11
    const PH = [225, 236, 165, 168, 180, 105, 108, 112, 118, 118, 118, 118];
    const LIFT = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], WS = [1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0], DS = [.72, 1, 1, 1, 1, 1, 1, 1, 1, .84, .5, 0];
    const TURN = [0, 0, -60, -60, -60, -120, -120, -120, -120, -120, -120, -120];
    pose = (i) => {
      w.visible = WS[i] > 0; w.rotation.z = (PH[i] + 90) * D; w.position.x = -LIFT[i] * .8; w.position.y = LIFT[i]; w.scale.setScalar(WS[i] || 1);
      wh.visible = n.visible = DS[i] > 0; wh.scale.setScalar(DS[i] || 1); n.scale.setScalar(DS[i] || 1);
      wh.rotation.z = n.rotation.z = (TURN[i] + 15) * D; heat(n, i === 2 || i === 5 || i === 6 ? 1 : 0);
      st.visible = i === 2 || i === 5 || i === 6; st.scale.setScalar(i === 2 ? 19 : i === 5 ? 27 : 15);
      poseSparks(sp, (i + .45) / FPS);
    };
  } else if (name === 'fly') {
    s = 5;
    const w = wrench(), p = new THREE.Group(); w.position.y = 8.5; p.add(w); p.scale.setScalar(.92); solid.add(p);
    const tr = Array.from({ length: 34 }, () => { const m = new THREE.Mesh(boxG, spark()); solid.add(m); return { m, ph: rnd(), y: rr(-9, 9), x: rr(0, 8), dy: rr(-7, 3), sp: rnd() < .4 ? 2 : 1 }; });
    pose = (i) => {
      p.rotation.z = (45 + i * 45) * D;
      for (const o of tr) { const k = (o.ph + i / 8 * o.sp) % 1; o.m.position.set(o.x + k * 36, o.y * (1 - k * .35) + o.dy * k, -10);
        o.m.scale.set(5.5 - 4 * k, k < .4 ? 1.6 : 1.05, 1); o.m.rotation.z = -.1; o.m.material.uniforms.l.value = 1 - k; }
    };
  } else if (name === 'shard') {
    s = 9;
    const st = star(solid), n = nut(); n.scale.setScalar(.85); solid.add(n); st.position.z = -8; st.children.at(-1).visible = false;
    const tr = Array.from({ length: 12 }, () => { const m = new THREE.Mesh(boxG, spark()); solid.add(m); return { m, ph: rnd(), y: rr(-4, 4) }; });
    pose = (i) => { n.rotation.z = i * 20 * D; st.rotation.z = i * 15 * D; st.scale.setScalar(i % 2 ? 10 : 13);
      for (const o of tr) { const k = (o.ph + i / 6) % 1; o.m.position.set(3 + k * 15, o.y * (1 - k * .5), -12); o.m.scale.set(4 - 2 * k, 1.1, 1); o.m.material.uniforms.l.value = 1 - k; } };
  } else {
    s = 21;
    const w = wrench(), n = nut(), st = star(solid), g = new THREE.Group(), X = 2, Y = 34; g.position.set(X, Y, 0); w.position.z = 2; n.position.z = 3; g.add(w, n); solid.add(g);
    w.scale.setScalar(1.05); st.position.set(X, Y, -3);
    sheaf(solid, sp, { t: 2 / FPS, x: X, y: Y, n: 40, a0: 15, a1: 185, v0: 90, v1: 270, l0: .16, l1: .36 });
    sheaf(solid, sp, { t: 5 / FPS, x: X, y: Y, n: 60, a0: -20, a1: 200, v0: 100, v1: 300, l0: .18, l1: .42 });
    //          0   1   2   3   4   5    6    7    8    9
    const PH = [70, 98, 38, 42, 58, -20, -16, -14, -10, 0], DY = [15, 0, 0, 0, 0, 0, 0, 5, 14, 0], S = [.9, 1, 1, 1, 1, 1, 1, 1, .62, 0];
    const NT = [0, 0, -60, -60, -60, -120, -120, -120, -120, -120], ST = [0, 0, 25, 14, 0, 32, 20, 10, 0, 0];
    const pf = [];
    for (let k = 0; k < 90; k++) { const m = new THREE.Mesh(planeG, puffMat()); mist.add(m);
      pf.push({ m, t0: 2 / FPS + rr(0, .24), x: rr(-29, 29), vy: rr(70, 170), r: rr(2.6, 5.6), life: rr(.28, .5), sw: rr(-1, 1), low: k < 26 }); }
    pose = (i) => {
      const j = Math.min(i, 9); g.visible = S[j] > 0; w.scale.setScalar(1.05 * (S[j] || 1)); w.rotation.z = (PH[j] + 90) * D; w.position.y = DY[j]; w.position.x = DY[j] * .4;
      n.visible = j > 0 && j < 9; n.rotation.z = NT[j] * D; heat(n, ST[j] > 12 ? 1 : 0);
      st.visible = ST[j] > 0; st.scale.setScalar(ST[j] || 1); poseSparks(sp, (i + .45) / FPS);
      const t = (i + .5) / FPS;
      for (const p of pf) { const u = t - p.t0, k = u / p.life; p.m.visible = u > 0 && k < 1; if (!p.m.visible) continue;
        const r = p.r * (.55 + .75 * k), y = p.low ? 1 + 12 * k : 2 + p.vy * u;
        p.m.position.set(p.x * (p.low ? 1 + .25 * k : 1 - .18 * k) + p.sw * 4 * Math.sin(k * 5), y, 0); p.m.scale.set(p.low ? r * 1.5 : r, p.low ? r * .8 : r * 2.3, 1);
        p.m.material.uniforms.d.value = (p.low ? .42 : .5) * Math.min(1, k * 5) * (1 - k) ** .8; }
    };
  }
  // lekki przechył: widać fazę (grubość) metalu
  const cam = new THREE.OrthographicCamera(-T.ax, T.w - T.ax, T.h - T.ay, -T.ay, -200, 200); cam.position.set(0, 0, 0);
  return { solid, mist, pose, cam, T };
}
const B = {}; for (const n in TAPES) B[n] = build(n);
window.api = { tapes: Object.fromEntries(Object.entries(TAPES).map(([k, v]) => [k, v.n])), render(n, i, layer) {
  const b = B[n]; R.setSize(b.T.w * SS, b.T.h * SS, false); b.pose(i); R.render(b[layer], b.cam); return R.domElement.toDataURL('image/png'); } };
window.ready = true;
