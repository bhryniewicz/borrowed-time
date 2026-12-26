// Wypalony krąg – cztery taśmy: cast (ogień obiega okrąg, znak wypala się do środka, wybuch płomieni),
// ring (pętla), end (krąg stygnie od środka, płomienie gasną, dym), burn (resztki ognia u stóp stwora, pętla).
// 1 jednostka = 1 px świata; posadzka y = 0, +z do widza; rzut równoległy. Wyjście: R jasność, G klasa / 5 (pack.py).
import * as THREE from 'three';
const SS = 2, SN = .38, TILT = Math.asin(SN), CS = Math.cos(TILT), RO = 104, LOOP = 12;
const CLS = { char: 1, line: 2, flame: 3, smoke: 4, spark: 5 };
const TAPES = [{ name: 'cast', w: 264, h: 176, n: 10, ax: 132, ay: 124 }, { name: 'ring', w: 264, h: 176, n: LOOP, ax: 132, ay: 124 },
  { name: 'end', w: 264, h: 176, n: 10, ax: 132, ay: 124 }, { name: 'burn', w: 96, h: 96, n: 8, ax: 48, ay: 80 }];
const LIST = TAPES.flatMap((t) => [...Array(t.n).keys()].map((f) => ({ t, f })));
const TAU = Math.PI * 2, clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
const sm = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); }, fr = (x) => x - Math.floor(x);
const hs = (i, k) => fr(Math.sin(i * 127.1 + k * 311.7) * 43758.5453);          // stałe ziarno

const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const SC = new THREE.Scene(), CAM = new THREE.OrthographicCamera(-1, 1, 1, -1, 1, 2000);
CAM.position.set(0, SN * 800, CS * 800); CAM.lookAt(0, 0, 0);

// --- znak na posadzce
const FU = { arc: { value: 9 }, inn: { value: 9 }, cool: { value: -9 }, hot: { value: 0 }, ph: { value: 0 } };
const floor = new THREE.Mesh(new THREE.PlaneGeometry(260, 260).rotateX(-Math.PI / 2), new THREE.ShaderMaterial({ uniforms: FU,
  vertexShader: 'varying vec2 p; void main(){ p = position.xz; gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: `precision highp float; varying vec2 p; uniform float arc, inn, cool, hot, ph;
  float hh(vec2 i){ return fract(sin(dot(i, vec2(127.1, 311.7))) * 43758.5453); }
  float ns(vec2 x){ vec2 i = floor(x), f = fract(x); f = f * f * (3. - 2. * f);
    return mix(mix(hh(i), hh(i + vec2(1,0)), f.x), mix(hh(i + vec2(0,1)), hh(i + vec2(1,1)), f.x), f.y); }
  // odległość w px renderu: kreska ma tę samą grubość z przodu, z boku i na skos
  float ln(float d, vec2 g){ return abs(d) / length(vec2(g.x, g.y * ${SN})) * ${SS}.; }
  float sq(vec2 q){ vec2 a = abs(q); vec2 g = a.x > a.y ? vec2(sign(q.x), 0.) : vec2(0., sign(q.y)); return ln(max(a.x, a.y) - 58., g); }
  float sd(vec2 q){ const float c = .70710678; vec2 r = vec2(q.x + q.y, q.y - q.x) * c, a = abs(r);
    vec2 g = a.x > a.y ? vec2(c, c) : vec2(-c, c); return ln(max(a.x, a.y) - 58., g); }
  void main(){ float r = length(p), an = atan(p.x, p.y); vec2 n = p / max(r, .01);          // an = 0 z przodu, ±pi z tyłu
    float V = -1., wv = 0.;
    float prog = arc * 3.3 - abs(an);                                                    // czoło ognia biegnie w obie strony
    float o = ln(r - ${RO}., n), o2 = ln(r - 82., n);
    if (prog > 0.) { if (o < 4.6) V = .74; if (o < 2.2) V = .9; if (o2 < 2.6) V = max(V, .62);
      float k = an / 6.2831853 * 20. + .5, f = abs(fract(k) - .5) / 20. * 6.2831853 * r;   // runy między pierścieniami
      float id = mod(floor(k), 20.); bool tall = mod(id, 2.) < .5;
      if (r > (tall ? 85. : 89.) && r < (tall ? 100. : 97.) && f < (tall ? 2.2 : 4.2)) V = max(V, .55);
      if (prog < .5 && V > 0.) V = 1.; }
    float nr = 84. - r;                                                                 // wnętrze: od pierścienia do środka
    if (nr < inn * 84. && r < 84.) { float s = min(sq(p), sd(p)); if (s < 2.6) V = max(V, .56);
      vec2 a = abs(p); float cr = max(a.x, a.y) < 27. && min(a.x, a.y) < 4.5 + 5.5 * smoothstep(12., 27., max(a.x, a.y)) ? 1. : 0.;
      if (cr > .5) V = max(V, .78);
      if (inn < 1.2 && V > 0. && nr > inn * 84. - 22.) V = 1.; }
    if (V > 0.) { wv = exp(-pow((r - fract(ph) * 150. + 20.) / 13., 2.)); V += .16 * wv * step(r, 84.) + hot;
      float c = cool + (ns(p * .09) - .5) * 26. - r; if (c > 0.) V = .05 + .62 * exp(-c / 24.);
      gl_FragColor = vec4(clamp(V, 0., 1.), ${CLS.line}. / 5., 0., 1.); return; }
    float edge = 111. + 9. * (ns(p * .11 + 7.) - .5) + 5. * (ns(p * .3) - .5);
    if (prog < 0. || r > edge || (r < 82. && nr > inn * 84.)) discard;
    float near = min(min(o, o2), r < 82. && nr < inn * 84. ? min(sq(p), sd(p)) : 99.);
    float c = step(0., cool - r); gl_FragColor = vec4(near < 5.2 && c < .5 ? .8 : .2, ${CLS.char}. / 5., 0., 1.); }` }));
SC.add(floor);

// --- płomienie: obrotowe języki wyginane w wierzchołkach; R = żar (gorący dół i środek, ciemny czub)
const FN = 58, prof = [[0, 0], [.95, .01], [1, .14], [.84, .32], [.58, .52], [.33, .72], [.13, .9], [0, 1]];
const fg = new THREE.LatheGeometry(prof.map(([x, y]) => new THREE.Vector2(x, y)), 12);
const fmat = () => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { ph: { value: 0 }, ht: { value: 1 }, rad: { value: 6 }, sd: { value: 0 }, wild: { value: 1 } },
  vertexShader: `uniform float ph, ht, rad, sd, wild; varying float y; varying vec3 nn; void main(){ vec3 q = position; y = q.y; const float T = 6.2831853;
    float bx = (sin(T * (ph - y * .75) + sd) * .62 + sin(T * (2. * ph - y * 1.3) + sd * 2.7) * .3) * rad * wild * y;
    float w = 1. + .22 * sin(T * (2. * ph - y * 1.1) + sd * 1.7) * y;
    vec3 v = vec3(q.x * rad * w + bx, q.y * ht, q.z * rad * w); nn = normalize(normalMatrix * vec3(normal.x, normal.y * .3, normal.z));
    gl_Position = projectionMatrix * modelViewMatrix * vec4(v, 1.); }`,
  fragmentShader: `precision highp float; varying float y; varying vec3 nn; void main(){ float f = abs(nn.z);
    float h = .2 + .62 * f - .62 * y + .34 * (1. - smoothstep(.05, .5, y)) * f * f; gl_FragColor = vec4(clamp(h, .02, 1.), ${CLS.flame}. / 5., 0., 1.); }` });
const FL = [...Array(FN)].map(() => { const m = new THREE.Mesh(fg, fmat()); m.frustumCulled = false; SC.add(m); return m; });
// --- dym: kule z poszarpaną skorupą, światło z lewej-góry; iskry
const PN = 96, sg = new THREE.IcosahedronGeometry(1, 3);
const smat = new THREE.ShaderMaterial({ vertexShader: `varying vec3 n; void main(){ vec3 c = modelMatrix[3].xyz; float j = sin(position.x * 5. + c.x * .7) * sin(position.y * 6. + c.x) * sin(position.z * 5. + 1.) ;
    n = normalize(normalMatrix * normal) + .5 * j; gl_Position = projectionMatrix * modelViewMatrix * vec4(position * (1. + .5 * j), 1.); }`,
  fragmentShader: `precision highp float; varying vec3 n; void main(){ gl_FragColor = vec4(clamp(.45 + .5 * dot(normalize(n), normalize(vec3(-.6, .75, .35))), 0., 1.), ${CLS.smoke}. / 5., 0., 1.); }` });
const PU = [...Array(PN)].map(() => { const m = new THREE.Mesh(sg, smat); SC.add(m); return m; });
const ig = new THREE.BoxGeometry(2.6, 2.6, 2.6), imat = new THREE.ShaderMaterial({ vertexShader: 'void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.); }',
  fragmentShader: `void main(){ gl_FragColor = vec4(1., ${CLS.spark}. / 5., 0., 1.); }` });
const SP = [...Array(26)].map(() => { const m = new THREE.Mesh(ig, imat); SC.add(m); return m; });

function flame(m, x, z, ht, rad, ph, sd, wild = 1) {
  m.visible = ht > 2.5; m.position.set(x, 0, z); const u = m.material.uniforms;
  u.ph.value = ph; u.ht.value = ht; u.rad.value = rad; u.sd.value = sd; u.wild.value = wild;
}
const puff = (m, x, y, z, r) => { m.visible = r > .8; m.position.set(x, y, z); m.scale.setScalar(Math.max(.01, r)); };

// krąg: ph faza pętli 0…1, amp(kąt 0…1 od przodu) wysokość płomieni, smoke ilość dymu, lift wzlot
function circle(ph, amp, smoke, lift, sparks) {
  FU.ph.value = ph;
  FL.forEach((m, i) => { const a = (i + .35 * hs(i, 1)) / FN * TAU, s = hs(i, 2) * TAU, k = 1 + (i % 2);
    const back = .5 - .5 * Math.cos(a), pul = .74 + .26 * Math.sin(TAU * k * ph + s);
    const A = amp(Math.abs(a > Math.PI ? a - TAU : a) / Math.PI);
    flame(m, Math.sin(a) * RO, Math.cos(a) * RO, (15 + 17 * hs(i, 3) ** 1.6 + 6 * back) * pul * A, (5.2 + 2.6 * hs(i, 4)) * Math.min(1, .45 + .55 * A), ph, s); });
  PU.forEach((m, i) => { const w = i % 16, k = (i - w) / 16, a = Math.PI + ((w + hs(w, 5)) / 16 - .5) * TAU * .8;   // 16 smug po 6 kłębów
    const u = fr(ph + hs(w, 6) + k * .085), g = Math.sin(Math.PI * u) ** .7, front = Math.cos(a) > 0 ? .62 : 1;
    puff(m, Math.sin(a) * (RO - 2) + 12 * u + 5 * Math.sin(TAU * (u * 1.2 + hs(w, 7))) * u, 14 + (34 + 14 * hs(w, 8)) * u * lift * front, Math.cos(a) * RO - 5,
      (2.6 + 4.4 * hs(w, 9) + 2.2 * u) * (.8 + .4 * hs(i, 8)) * g * smoke * front); });
  SP.forEach((m, i) => { const a = hs(i, 9) * TAU, u = fr(ph + hs(i, 10)); m.visible = i < sparks && u < .82;
    m.position.set(Math.sin(a) * RO + 7 * Math.sin(TAU * u + i * 2), 14 + 44 * u * lift, Math.cos(a) * RO); });
}
const BUILD = {
  ring(f) { FU.arc.value = 9; FU.inn.value = 9; FU.cool.value = -99; FU.hot.value = 0; circle(f / LOOP, () => 1, 1, 1, 12); },
  cast(f) { const arc = [.22, .5, .8, 1.06, 1.3, 9, 9, 9, 9, 9][f], boom = [0, 0, 0, .5, 1.95, 1.75, 1.45, 1.22, 1.08, 1][f];
    FU.arc.value = arc; FU.inn.value = [0, 0, .3, .72, 1.15, 9, 9, 9, 9, 9][f]; FU.cool.value = -99; FU.hot.value = [0, 0, 0, 0, .3, .2, .1, 0, 0, 0][f];
    // przed wybuchem niski ogień tylko tuż za czołem
    circle(fr((f - 10) / LOOP), (d) => f < 4 ? (d < arc * 1.05 ? .42 + .5 * Math.exp(-(((arc - d) / .16) ** 2)) : 0) : boom, sm(3, 7, f) * (f < 7 ? 1.25 : 1), 1, f < 4 ? 0 : f < 8 ? 26 : 12); },
  end(f) { const c = [18, 40, 62, 82, 100, 122, 160, 200, 200, 200][f]; FU.arc.value = 9; FU.inn.value = 9; FU.cool.value = c; FU.hot.value = 0;
    circle(f / LOOP, (d) => [1.05, 1.1, 1, .92, .8, .55, .3, .12, 0, 0][f] * (1 - .25 * d), [1, 1.05, 1.15, 1.3, 1.45, 1.5, 1.35, 1.05, .7, .35][f], 1 + f * .06, [12, 12, 14, 18, 20, 16, 10, 6, 3, 0][f]); },
  burn(f) { const ph = f / 8;
    FL.forEach((m, i) => { const a = (i + .4 * hs(i, 1)) / 13 * TAU, s = hs(i, 2) * TAU; if (i >= 13) { m.visible = false; return; }
      flame(m, Math.sin(a) * 27, Math.cos(a) * 9, (10 + 24 * hs(i, 3)) * (.72 + .28 * Math.sin(TAU * (1 + i % 2) * ph + s)), 4.4 + 2 * hs(i, 4), ph, s); });
    PU.forEach((m, i) => { const w = i % 3, k = (i - w) / 3, u = fr(ph + w / 3 + k * .08);
      puff(m, (w - 1) * 17 + 5 * Math.sin(TAU * u + w * 2) * u + 4 * u, 14 + 40 * u, -8, i < 18 ? (2 + 2.4 * hs(i, 8) + 1.2 * u) * Math.sin(Math.PI * u) ** .8 : 0); });
    SP.forEach((m, i) => { const u = fr(ph + hs(i, 10)); m.visible = i < 5 && u < .8; m.position.set((hs(i, 9) - .5) * 54, 14 + 42 * u, 4); }); },
};
window.api = { frames: LIST.length, tapes: TAPES, render(i) {
  const { t, f } = LIST[i]; R.setSize(t.w * SS, t.h * SS, false);
  Object.assign(CAM, { left: -t.ax, right: t.w - t.ax, top: t.ay, bottom: t.ay - t.h }); CAM.updateProjectionMatrix();
  floor.visible = t.name !== 'burn'; BUILD[t.name](f); R.render(SC, CAM);
  return R.domElement.toDataURL('image/png');
} };
window.ready = true;
