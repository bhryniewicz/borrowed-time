// Wybuch: ładunek z ikony zaklęcia – trzy laski w obejmie z manometrem (rzucenie, lot), dym za nią i eksplozja na linii stworów.
// Jednostka = 1 logiczny piksel (w pliku 2×2). Wyjście: R = światło, G = żar, B = rodzaj/8
// (1 dym i ogień, 2 stal, 3 czyste światło, 4 sadza na posadzce, 5 mosiądz). Kolory nadaje pack.py.
import * as THREE from 'three';
const SS = 5, PITCH = Math.asin(0.3); // posadzka widziana pod kątem: koło = elipsa 1 : 0,3
const SIZE = { cast: [96, 96, 70, 12], fly: [64, 64, 32, 8], trail: [48, 48, 26, 8], hit: [480, 180, 108, 14] }; // w, h, y punktu (0,0) od góry, klatki
const T = [0.008, 0.045, 0.095, 0.15, 0.21, 0.275, 0.345, 0.42, 0.50, 0.58, 0.66, 0.74, 0.82, 0.90];
let s = 1;
const seed = (v) => { s = v; };
const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v)), ss = (a, b, v) => { const k = clamp((v - a) / (b - a)); return k * k * (3 - 2 * k); };

const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const NOISE = `float h3(vec3 p){ p = fract(p*.3183099+vec3(.71,.113,.419)); p *= 17.; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
 float vn(vec3 x){ vec3 i=floor(x), f=fract(x); f=f*f*(3.-2.*f);
  return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
   mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z); }
 float fbm(vec3 p){ return vn(p)*.6+vn(p*2.1+3.7)*.28+vn(p*4.3+9.1)*.12; }`;
const glow = { value: new THREE.Vector4(0, 8, 0, 0) }; // xyz + zasięg światła żaru (0 = brak)
function mat(kind, heat = 0) {
  const metal = kind === 2 || kind === 5;
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide,
    uniforms: { uHeat: { value: heat }, uErode: { value: 0 }, uSeed: { value: rnd() * 40 }, uGlow: glow },
    vertexShader: `varying vec3 n, p, o; uniform float uSeed; ${NOISE}
      void main(){ vec3 q = position; o = position;
      ${kind === 1 ? 'q *= .72 + .62*fbm(position*1.7+uSeed);' : ''}
      vec4 w = modelMatrix*vec4(q,1.); p = w.xyz; n = mat3(modelMatrix)*normal; gl_Position = projectionMatrix*viewMatrix*w; }`,
    fragmentShader: `varying vec3 n, p, o; uniform float uHeat, uErode, uSeed; uniform vec4 uGlow; ${NOISE}
      void main(){ vec3 g = normalize(cross(dFdx(p), dFdy(p)));
      vec3 f = ${kind === 1 ? 'normalize(normalize(n)*.55 + g*.75)' : metal ? 'normalize(normalize(n)*.7+g*.3)' : 'g'};
      if (!gl_FrontFacing && ${metal ? 'true' : 'false'}) f = -f;
      float l = clamp(dot(f, normalize(vec3(-.55,.72,.42)))*.55+.45, 0., 1.), h = uHeat;
      ${kind === 1 ? `float a = fbm(p*.16+uSeed), b = fbm(o*2.6+uSeed*2.);
        if (b < uErode) discard;
        h = uHeat + (a-.5)*.75*step(.02,uHeat) - .12*(1.-abs(f.z));
        l = (l*1.05 - .1 + (b-.5)*.34) * mix(.62, 1.06, smoothstep(0., 74., p.y + uGlow.y*step(uGlow.w,0.)*4.));
        if (uGlow.w > 0.) { vec3 d = uGlow.xyz-p; float k = 1.-clamp(length(d)/uGlow.w,0.,1.);
          h = max(h, k*(.35+.45*max(dot(f,normalize(d)),0.))); }` : ''}
      ${metal ? 'h = uHeat*(.6+.55*fbm(o*.35+uSeed)) + uHeat*.35*(l-.5);' : ''}
      ${kind === 3 ? 'if (uErode > 0. && fbm(p*vec3(.09,.09,.3)+uSeed) < uErode) discard;' : ''}
      ${kind === 4 ? `float r = length(o.xy), e = fbm(vec3(o.xy*5.,uSeed)); float ang = atan(o.y,o.x);
        float ray = fbm(vec3(cos(ang)*4.,sin(ang)*4.,uSeed+7.));
        if (r > .42+.75*(ray-.2)*.9+.2*(e-.5) || fbm(vec3(o.xy*9.,2.)) < uErode) discard;
        l = r; h = uHeat*smoothstep(.62,.05,r)*(.35+1.3*step(.53,fbm(vec3(o.xy*14.,uSeed)))); ` : ''}
      gl_FragColor = vec4(clamp(l,0.,1.), clamp(h,0.,1.), ${kind}./8., 1.); }` });
}
const PUFF = new THREE.IcosahedronGeometry(1, 5);
const mesh = (geo, kind, heat = 0) => new THREE.Mesh(geo, mat(kind, heat));
const puffAt = (m, x, y, z, r, heat, erode) => { m.visible = r > 0.3 && erode < .8; m.position.set(x, y, z); m.scale.setScalar(Math.max(r, .01)); m.material.uniforms.uHeat.value = heat; m.material.uniforms.uErode.value = erode; };

// ---- ładunek (jak assets/ui/reels/sym_blast.png): trzy żeliwne laski w mosiężnych okuciach, obejma, manometr z przodu i z tyłu, lont z iskrą
function bomb() {
  const g = new THREE.Group(), steel = [], hot = [];
  const add = (geo, kind, set) => { const m = mesh(geo, kind); g.add(m); (kind === 3 ? hot : steel).push(m); if (set) set(m); return m; };
  for (const [x, top] of [[-10.5, 13], [0, 17], [10.5, 13]]) {
    add(new THREE.CylinderGeometry(4.9, 4.9, top + 15, 20), 2, (m) => { m.position.set(x, (top - 15) / 2, 0); });
    for (const y of [top, -15]) add(new THREE.CylinderGeometry(5.6, 5.6, 4.6, 20), 5, (m) => { m.position.set(x, y, 0); });
  }
  add(new THREE.BoxGeometry(33, 6, 11.6), 5);
  for (const a of [0, Math.PI]) {
    const at = (m, r, x = 0, y = 0) => { m.position.set(Math.cos(a) * x, y, Math.cos(a) * r); };
    add(new THREE.CylinderGeometry(8.6, 8.6, 4, 28), 5, (m) => { at(m, 6.5); m.rotation.x = Math.PI / 2; });
    add(new THREE.CylinderGeometry(6, 6, 4.6, 28), 3, (m) => { at(m, 6.8); m.rotation.x = Math.PI / 2; m.userData.heat = .97; });
    add(new THREE.BoxGeometry(2, 8, .8), 3, (m) => { at(m, 9.6, .8, .8); m.rotation.z = -Math.cos(a) * .8; m.userData.heat = .5; });
  }
  add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([[0, 18, 0], [.5, 23, 0], [5, 24.5, 0], [10, 22.5, 0]].map((p) => new THREE.Vector3(...p))), 20, 1.3, 8), 2);
  add(new THREE.OctahedronGeometry(3.4), 3, (m) => { m.position.set(11, 22.5, 0); });
  g.heat = (v) => { steel.forEach((m) => { m.material.uniforms.uHeat.value = v; }); hot.forEach((m) => { m.material.uniforms.uHeat.value = m.userData.heat ?? clamp(.8 + v * .3); }); };
  return g;
}

const tapes = {};
function stage(name) { const sc = new THREE.Scene(); tapes[name] = { sc }; return sc; }

// ---- cast: ładunek wyjeżdża znad ołtarza, rozgrzewa się, para bije spod okuć, start na klatce 5
{
  seed(11); const sc = stage('cast'), b = bomb(); sc.add(b);
  const jets = [], kick = [], sparks = [];
  for (let i = 0; i < 16; i++) { const m = mesh(PUFF, 1); sc.add(m); jets.push({ m, side: i % 2 ? 1 : -1, born: rr(0, 4.2), v: rr(.7, 1.2), up: rr(-.2, .5), r: rr(2.6, 4.6) }); }
  for (let i = 0; i < 26; i++) { const m = mesh(PUFF, 1), a = rr(0, 6.283); sc.add(m); kick.push({ m, x: Math.cos(a), z: Math.sin(a), v: rr(10, 30), r: rr(4, 8), up: rr(0, 12) }); }
  for (let i = 0; i < 16; i++) { const m = mesh(new THREE.BoxGeometry(1.2, 1.2, 1.2), 3, .9), a = rr(-1.2, 1.2); sc.add(m); sparks.push({ m, vx: Math.sin(a) * rr(20, 46), vy: rr(8, 34), life: rr(2.5, 4.6) }); }
  const ring = mesh(new THREE.RingGeometry(.86, 1, 64), 3, 1); ring.rotation.x = -Math.PI / 2; sc.add(ring);
  tapes.cast.pose = (i) => {
    const y = [2, 12, 19, 22, 23][Math.min(i, 4)], heat = [0, .06, .3, .56, .86][Math.min(i, 4)];
    b.visible = i < 5; b.position.set([0, 0, 1, -1, 1][Math.min(i, 4)], y, 0); b.rotation.set(0, -.25, [.0, .04, -.05, .06, -.06][Math.min(i, 4)]);
    b.scale.setScalar([.62, .92, 1, 1.02, 1.08][Math.min(i, 4)]); b.heat(heat);
    glow.value.set(0, i < 5 ? y : 14, 0, i < 5 ? heat * 26 : Math.max(0, 40 - (i - 5) * 9));
    for (const p of jets) { const u = i - p.born, k = u / 3.6; puffAt(p.m, p.side * (7 + u * 8.5 * p.v), y + 17 + u * 3 * p.up, 4, u < 0 || k > 1 ? 0 : p.r * (.6 + k), 0, k * .62); }
    const u = i - 5; // odrzut startu
    for (const p of kick) { const e = 1 - Math.exp(-.75 * (u + .7)); puffAt(p.m, p.x * p.v * e, 6 + p.up * e + u * 1.6, p.z * p.v * e, u < 0 ? 0 : p.r * (.65 + .5 * e), clamp(1.02 - (u + .15) * .42), clamp((u - .6) * .135, 0, .79)); }
    for (const p of sparks) { p.m.visible = u >= 0 && u < p.life; const e = u + .5; p.m.position.set(p.vx * e * .3, 20 + p.vy * e * .3 - e * e * 1.6, 12); p.m.material.uniforms.uHeat.value = clamp(1 - u * .15); }
    ring.visible = u >= 0 && u < 3; ring.scale.setScalar(16 + 11 * (u + .4)); ring.position.y = 6; ring.material.uniforms.uHeat.value = 1 - u * .22; ring.material.uniforms.uErode.value = u > 1 ? .45 : 0;
  };
}
// ---- fly: pełny obrót ładunku w pętli + płomień i dym zostające z prawej (leci w lewo)
{
  seed(23); const sc = stage('fly'), b = bomb(); sc.add(b); b.heat(0); b.scale.setScalar(.92);
  const puffs = [];
  for (let i = 0; i < 16; i++) { const m = mesh(PUFF, 1); sc.add(m); puffs.push({ m, ph: i / 16, y: rr(-6, 6), r: rr(5, 8) }); }
  tapes.fly.pose = (i) => {
    b.rotation.set(.35, .3, i / 8 * Math.PI * 2 + .3); b.position.set(-5, 0, 6); glow.value.set(-5, 0, 0, 24);
    for (const p of puffs) { const k = (p.ph + i / 8) % 1; puffAt(p.m, -2 + k * 29, p.y * (1 - k * .5) + k * 3, -9, p.r * (1.15 - .75 * k), 1.02 - k * 1.05, k * .55); }
  };
}
// ---- trail: kłąb dymu zostawiany na łuku lotu
{
  seed(37); const sc = stage('trail'), puffs = [];
  for (let i = 0; i < 9; i++) { const m = mesh(PUFF, 1); sc.add(m); puffs.push({ m, x: rr(-6, 6), y: rr(-5, 5), z: rr(-6, 6), r: rr(4.5, 7.5), d: rr(0, .12) }); }
  tapes.trail.pose = (i) => { const k = i / 7; glow.value.w = 0; for (const p of puffs) puffAt(p.m, p.x * (1 + k), p.y * (1 + k * .8) + k * 7, p.z, p.r * (.75 + .55 * k), clamp(.72 - k * 2.6), clamp((k + p.d) * .68, 0, .79)); };
}
// ---- hit: błysk → kula ognia → pierścień ciśnienia i wał pyłu → grzyb dymu, odłamki → sadza
{
  seed(20251225); const sc = stage('hit');
  const flash = mesh(new THREE.SphereGeometry(1, 24, 16), 3, 1); sc.add(flash);
  const rays = [];
  for (let i = 0; i < 18; i++) {
    const a = i / 18 * Math.PI * 2 + rr(-.1, .1), flat = Math.abs(Math.cos(a)), geo = new THREE.ConeGeometry(1, 1, 5); geo.translate(0, .5, 0);
    const m = mesh(geo, 3, 1); m.rotation.z = a - Math.PI / 2; m.position.set(0, 14, 30); sc.add(m); rays.push({ m, len: (46 + 74 * flat ** 2) * rr(.65, 1.15), w: rr(3, 5.5), down: Math.sin(a) < 0 });
  }
  const mk = (n, f) => Array.from({ length: n }, (_, i) => { const m = mesh(PUFF, 1); sc.add(m); return { m, ...f(i) }; });
  const fire = mk(44, () => { const a = rr(0, 6.283), e = rr(.05, 1.45), v = rr(24, 62); return { x: Math.cos(a) * Math.cos(e) * v * 1.25, y: Math.sin(e) * v * .85, z: Math.sin(a) * Math.cos(e) * v, r: rr(10, 19), c: rr(2.6, 4.2) }; });
  const smoke = mk(46, (i) => { const a = rr(0, 6.283), top = i % 3 !== 0, v = top ? rr(4, 40) : rr(18, 58); return { x: Math.cos(a) * v * 1.25, z: Math.sin(a) * v * .8, y: top ? rr(34, 66) : rr(8, 26), r: top ? rr(12, 21) : rr(9, 15), d: rr(0, .05), life: rr(.62, .95) }; });
  const wall = mk(150, (i) => { const a = i / 150 * 6.283 + rr(-.05, .05); return { cx: Math.cos(a), cz: Math.sin(a), k: rr(.76, 1.04), r: rr(4, 10.5), y: rr(1, 5), life: rr(.42, .72) }; });
  const mkRing = (w) => { const m = mesh(new THREE.RingGeometry(1 - w, 1, 128), 3, 1); m.rotation.x = -Math.PI / 2; m.position.y = 1; sc.add(m); return m; };
  const ringA = mkRing(.05), ringB = mkRing(.045);
  const scorch = mesh(new THREE.PlaneGeometry(2.4, 2.4), 4); scorch.rotation.x = -Math.PI / 2; scorch.scale.setScalar(98); sc.add(scorch);
  // odłamki: gięte blachy lasek, nity, trzy duże kawałki (okucie laski, obejma, manometr)
  const plate = (w, h, bend) => new THREE.CylinderGeometry(w / bend, w / bend, h, 6, 1, false, 0, bend);
  const shards = [];
  for (let i = 0; i < 60; i++) {
    let o, big = 0;
    if (i === 0) { o = mesh(new THREE.CylinderGeometry(6.4, 6.4, 7, 18), 5); big = 1; }
    else if (i === 1) { o = mesh(new THREE.TorusGeometry(10, 2, 8, 20, 4.4), 5); big = 1; }
    else if (i === 2) {
      o = new THREE.Group(); o.add(mesh(new THREE.TorusGeometry(7, 1.8, 8, 20), 5)); big = 1;
      o.add(mesh(new THREE.CylinderGeometry(6.4, 6.4, 1.6, 20).rotateX(Math.PI / 2), 2), mesh(new THREE.BoxGeometry(1.7, 8, 2.4), 5));
    } else if (i < 30) { const g = plate(rr(5, 10), rr(5, 12), rr(.8, 1.5)); g.center(); o = mesh(g, 2); }
    else o = mesh(new THREE.BoxGeometry(rr(1.6, 3), rr(1.6, 4), rr(1.4, 2.4)), 2);
    sc.add(o);
    const a = big ? [2.55, .5, 1.15][i] : rr(0, 6.283), v = big ? [170, 215, 95][i] : rr(110, 430);
    shards.push({ o, vx: Math.cos(a) * v, vz: Math.sin(a) * v * .5 + (big ? 30 : 0), vy: big ? [205, 170, 235][i] : rr(70, 250), spin: [rr(-11, 11), rr(-11, 11), rr(-11, 11)], ph: rr(0, 6), hot: rr(.7, 1.1), end: big ? .88 : rr(.5, .84), big });
  }
  const sparks = Array.from({ length: 70 }, () => { const m = mesh(new THREE.BoxGeometry(1, 1, 1), 3); sc.add(m); const a = rr(0, 6.283); return { m, vx: Math.cos(a) * rr(160, 620), vy: rr(20, 300), z: rr(-20, 60), life: rr(.16, .5) }; });
  const G = 620, K = 1.6, X = new THREE.Vector3(1, 0, 0), dir = new THREE.Vector3();
  const heatAll = (o, h) => o.traverse((m) => { if (m.material) m.material.uniforms.uHeat.value = h; });
  tapes.hit.pose = (i) => {
    const t = T[i];
    glow.value.set(0, 14, 0, i < 1 ? 60 : 92 * clamp(1.05 - t / .52));
    flash.visible = i < 3; flash.position.set(0, 14, 24); const fr = [13, 34, 17][i] || 1; flash.scale.set(fr * 1.35, fr, 4);
    for (const r of rays) { const k = [.55, 1, .0][i] || 0; r.m.visible = k > 0 && !(r.down && i > 0 && r.len > 80); r.m.scale.set(r.w * (.5 + k * .8), r.len * k * (r.down ? .5 : 1), 1); r.m.material.uniforms.uHeat.value = 1; }
    for (const p of fire) { const e = 1 - Math.exp(-13 * t), u = t * p.c; puffAt(p.m, p.x * e, 6 + p.y * e + 46 * t, p.z * e, i < 1 ? 5 : p.r * (.45 + .75 * e) * (1 - ss(.32, .6, t) * .8), clamp(1.18 - u * .92), ss(.24, .6, t) * .8); }
    for (const p of smoke) { const u = t - .06 - p.d, e = u > 0 ? 1 - Math.exp(-6 * u) : 0, w = 1 + t * .35; puffAt(p.m, p.x * e * w, 6 + p.y * e + 20 * t, p.z * e, u <= 0 ? 0 : p.r * (.4 + .85 * e), clamp(.8 - u * 3.4), ss(p.life * .32, p.life, t) * .8); }
    const Rw = 212 * (1 - Math.exp(-6.2 * t));
    for (const p of wall) puffAt(p.m, p.cx * Rw * p.k, p.y + 5 * t, p.cz * Rw * p.k * .92, i < 1 ? 0 : p.r * (.5 + 1.5 * t) * (.85 + .35 * Math.abs(p.cx)), clamp(.7 - t * 4.2), ss(p.life * .25, p.life, t) * .8);
    const ring = (m, r, h, er, on) => { m.visible = on; m.scale.setScalar(Math.max(r, 1)); m.material.uniforms.uHeat.value = h; m.material.uniforms.uErode.value = er; };
    ring(ringA, 236 * (1 - Math.exp(-10 * t)), clamp(1.06 - t * 1.9), i < 2 ? 0 : .34 + ss(.1, .36, t) * .3, i > 0 && t < .36);
    ring(ringB, 196 * (1 - Math.exp(-7 * t)), clamp(.8 - t * 1.1), .3 + ss(.1, .4, t) * .35, i > 1 && t < .4);
    scorch.visible = i > 1; scorch.position.y = .2; scorch.material.uniforms.uHeat.value = clamp(1.1 - t * 1.05); scorch.material.uniforms.uErode.value = ss(.55, .97, t) * .62;
    for (const p of shards) {
      const e = (1 - Math.exp(-K * t)) / K; let y = 12 + p.vy * t - G * t * t / 2, spin = t;
      const land = (p.vy + Math.sqrt(p.vy * p.vy + 24 * G)) / G; // odbicie: raz, niżej
      if (y < 2) { const u = t - land; y = Math.max(2, 2 + p.vy * .32 * u - G * u * u / 2); if (y <= 2) spin = land * 1.1; }
      const el = y <= 2 ? (1 - Math.exp(-K * Math.min(t, land * 1.5))) / K : e;
      p.o.visible = i > 0 && t < p.end; p.o.position.set(p.vx * el, y, p.vz * el * .8 + 8);
      p.o.rotation.set(p.ph + p.spin[0] * spin, p.ph * 2 + p.spin[1] * spin, p.ph * 3 + p.spin[2] * spin); heatAll(p.o, clamp(p.hot - t * 3.2));
    }
    for (const p of sparks) { const e = (1 - Math.exp(-3 * t)) / 3, vy = p.vy - G * .6 * t; p.m.visible = i > 0 && t < p.life; p.m.position.set(p.vx * e, 14 + p.vy * t - G * .3 * t * t, p.z); if (p.m.position.y < 1) p.m.visible = false; dir.set(p.vx * Math.exp(-3 * t), vy, 0); const sp = dir.length(); p.m.quaternion.setFromUnitVectors(X, dir.normalize()); p.m.scale.set(1.5 + sp / 55, 1.35, 1.35); p.m.material.uniforms.uHeat.value = clamp(1 - t / p.life * .55); }
  };
}

window.api = { tapes: Object.fromEntries(Object.entries(SIZE).map(([k, v]) => [k, v[3]])), render(name, i) {
  const [w, h, oy] = SIZE[name], cam = new THREE.OrthographicCamera(-w / 2, w / 2, oy, oy - h, -900, 900);
  cam.position.set(0, 0, 0); cam.rotation.x = -PITCH; cam.updateMatrixWorld();
  R.setSize(w * SS, h * SS, false); tapes[name].pose(i); R.render(tapes[name].sc, cam); return R.domElement.toDataURL('image/png');
} };
window.ready = true;
