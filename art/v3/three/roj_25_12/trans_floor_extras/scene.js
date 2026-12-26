// Dodatki zjazdu windą: mgła i duchy w szybie, iskry z prowadnicy, para z hamulca, zlecenie z pieczęcią.
// 1 jednostka = 1 komórka sprite'a, rzut z przodu (ortograficzny). Przebiegi: id (materiał, bryła, głębokość), lit, ink (druk), soft (alfa).
import * as T from 'three';
T.ColorManagement.enabled = false;
const S = 4, TAU = Math.PI * 2;
const M = { ghost: 1, eye: 2, drop: 3, h0: 4, h1: 5, h2: 6, h3: 7, h4: 8, paper: 9, iron: 10, wax: 11, emboss: 12, ribbon: 13, wood: 14, dust: 15 };
let scene, meshes, part;
function add(geo, mat, x = 0, y = 0, z = 0, o = {}) {
  const m = new T.Mesh(geo);
  m.position.set(x, y, z);
  if (o.r) m.rotation.set(...o.r);
  if (o.s) m.scale.set(...o.s);
  part = o.same ? part : part + 1;
  m.userData = { mat: M[mat], part };
  m.castShadow = m.receiveShadow = !o.flat;
  (o.to || scene).add(m); meshes.push(m);
  return m;
}
let seed = 1;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const mix = (a, b, t) => a + (b - a) * t, sat = (t) => Math.min(1, Math.max(0, t));

// --- DUCH: rura o zmiennym promieniu, głowa w górze (winda jedzie w dół, duch mija ją w górę), fala biegnie ku ogonowi ----
function worm(path, rad, mat, o = {}) {
  const N = 72, K = 28, p = [], ix = [];
  for (let i = 0; i <= N; i++) for (let k = 0; k <= K; k++) {
    const v = i / N, a = k / K * TAU, [x, y, z] = path(v), r = rad(v, a);
    p.push(x + Math.cos(a) * r, y, z + Math.sin(a) * r);
  }
  for (let i = 0; i < N; i++) for (let k = 0; k < K; k++) {
    const a = i * (K + 1) + k, b = a + K + 1;
    ix.push(a, a + 1, b, b, a + 1, b + 1);
  }
  const g = new T.BufferGeometry();
  g.setAttribute('position', new T.Float32BufferAttribute(p, 3)); g.setIndex(ix); g.computeVertexNormals();
  return add(g, mat, 0, 0, 0, { flat: true, ...o });
}
function ghost(i, k) {                                    // k = parametry odmiany
  const t = i / 8, { top, len, R, A, horn } = k;
  const sway = (v) => A * Math.sin(TAU * (t - v * 1.15) + k.ph) * v ** 1.2;
  const body = (v) => [sway(v), top - v * len, 0];
  const prof = (v) => R * (v < .16 ? Math.sqrt(Math.max(0, 1 - ((.16 - v) / .16) ** 2)) : v < .3 ? mix(1, 1.1, (v - .16) / .14) : 1.1 * (1 - (v - .3) / .7) ** 1.15);
  worm(body, (v, a) => prof(v) * (1 + .16 * sat((v - .3) * 2) * Math.sin(3 * a + TAU * (t - v * 2))), 'ghost');
  // strzępy ogona
  for (const [s, v0, l, ph] of [[-1, .36, .46, .15], [1, .32, .5, .6], [-1, .55, .4, .4], [1, .62, .36, .85]]) worm((u) => {
    const v = v0 + u * l;
    return [sway(v) + s * (prof(v0) * .55 + 7 * R / 13 * u + 2.4 * Math.sin(TAU * (t + ph - u)) * u), top - v * len, 1];
  }, (u) => R * .36 * (1 - u) ** .8 * Math.min(1, u * 6 + .3), 'ghost', { same: true });
  // ręce odrzucone pędem w dół
  for (const s of [-1, 1]) worm((u) => {
    const w = Math.sin(TAU * (t + (s > 0 ? .3 : 0) - u * .5));
    return [sway(.26 + u * .3) + s * (R * .8 + R * .75 * Math.sin(u * 1.5) + w * 1.8 * u), top - len * .24 - u * len * .4, 4 - u * 2];
  }, (u) => R * .3 * (1 - u * .72) * Math.min(1, u * 8 + .4) * (u > .97 ? .5 : 1), 'ghost');
  const hy = top - len * .17, hx = sway(.17), z = R * 1.4;
  for (const s of [-1, 1]) {
    add(new T.SphereGeometry(1, 20, 14), 'eye', hx + s * R * .4, hy + 1, z, { s: [R * .2, R * .38, 1], r: [0, 0, s * .62], flat: true });
    if (horn) add(new T.ConeGeometry(R * .22, R * .75, 14), 'ghost', sway(.02) + s * R * .72, top - R * .12, 0, { r: [0, 0, -s * .5], same: s > 0, flat: true });
  }
  add(new T.SphereGeometry(1, 20, 14), 'eye', hx, hy - R * .68, z, { s: [R * .24, R * (.36 + .1 * Math.sin(TAU * t)), 1], flat: true });
  seed = 31 + k.R;
  for (let j = 0; j < k.drops; j++) {                     // krople ektoplazmy zostają w tyle
    const o = j / k.drops, s = rnd() * 2 - 1, q = (t + o) % 1, v = mix(.45, 1, q);
    add(new T.SphereGeometry(mix(R * .2, R * .05, q), 14, 10), 'drop', sway(Math.min(1, v)) + s * R * (.75 + q * .5), top - v * len, 0, { flat: true, s: [1, 1.8, 1] });
  }
}
// --- ISKRY: kontakt klocka z prowadnicą w (EX, EY); winda jedzie w dół, więc snop bije w górę i na zewnątrz ---------------
const EX = -18, EY = -44, FLICK = [1, .7, 1.15, .8, 1.05, .65, 1.2, .85];
function sparks(i) {
  seed = 4242;
  const t = i / 8;
  for (let j = 0; j < 74; j++) {
    const o = rnd(), ang = mix(.95, 1.72, rnd() ** .8), v = mix(38, 112, rnd() ** 1.3), life = mix(.45, 1, rnd()), q = (t + o) % 1;
    if (q > life) continue;
    const u = q / life, pos = (w) => [EX + Math.cos(ang) * v * w * 1.05 + 6 * w * w, EY + Math.sin(ang) * v * (w * 1.15 - .32 * w * w)];
    const [x, y] = pos(u), [x0, y0] = pos(Math.max(0, u - mix(.12, .05, u))), L = Math.max(1.2, Math.hypot(x - x0, y - y0));
    const h = u < .16 ? 'h0' : u < .36 ? 'h1' : u < .62 ? 'h2' : u < .84 ? 'h3' : 'h4';
    add(new T.BoxGeometry(u < .45 ? 1.6 : 1.1, L, .5), h, (x + x0) / 2, (y + y0) / 2, 10 - u * 8, { r: [0, 0, Math.atan2(y - y0, x - x0) - Math.PI / 2], flat: true });
  }
  const f = FLICK[i];
  const star = (r, w, h, z, a) => add(new T.OctahedronGeometry(1), h, EX, EY, z, { s: [w * f, r * f, 1], r: [0, 0, a], flat: true });
  star(11, 2.2, 'h2', 11, -.12); star(7, 1.8, 'h2', 11, Math.PI / 2 - .2 * (i % 2)); star(7, 1.6, 'h1', 12, -.12); star(4.5, 1.4, 'h1', 12, Math.PI / 2);
  add(new T.SphereGeometry(2.3 * f, 16, 12), 'h0', EX, EY, 14, { flat: true });
}
// --- ZLECENIE 160x210: kartka zgina się wzdłuż dołu, druk jest teksturą na siatce -----------------------------------------
const PW = 132, PH = 178, PY = 92;                        // górna krawędź kartki
const SEAL = [36, -58], SWAY = [11, 8, 3, -4, -2, 1, 0, 0, 0, 0], CURL = [.95, .6, .2, .5, .3, .12, .05, .1, .1, .1], WAVE = [.0, .5, 1, 1.5, 0, 0, 0, 0, 0, 0];
let print;
function printed() {
  const c = document.createElement('canvas'), q = 8; c.width = PW * q; c.height = PH * q;
  const g = c.getContext('2d'); g.scale(q, q); g.fillStyle = '#000'; g.fillRect(0, 0, PW, PH);
  const K = (n) => `rgb(${n * 40},0,0)`, R = (x, y, w, h, n) => { g.fillStyle = K(n); g.fillRect(x, y, w, h); };
  R(5, 5, PW - 10, 1, 2); R(5, PH - 6, PW - 10, 1, 2); R(5, 5, 1.4, PH - 10, 2); R(PW - 6.4, 5, 1.4, PH - 10, 2);
  R(9, 14, PW - 18, 17, 1);                               // pas nagłówka z rogatą maską
  g.fillStyle = K(1); g.beginPath(); g.arc(PW / 2, 24, 15, 0, TAU); g.fill();
  g.strokeStyle = K(2); g.lineWidth = 1; g.beginPath(); g.arc(PW / 2, 24, 13, 0, TAU); g.stroke();
  mask(g, PW / 2, 24.5, 1, K(5));
  R(9, 86, PW - 18, 1, 2); R(9, 88, PW - 18, 1, 3);       // miejsce na numer i nazwę: 44..84
  for (let i = 0; i < 4; i++) {                           // rubryki: kratka i kreski pisma (bez liter)
    const y = 96 + i * 13;
    R(12, y, 7, 7, 4); R(13, y + 1, 5, 5, 0);
    if (i < 2) { g.fillStyle = K(1); for (const [a, b] of [[14, 3], [15, 4], [16, 3], [17, 2], [18, 1], [19, 0]]) g.fillRect(a, y + b, 1, 2); }
    seed = 90 + i * 7; let x = 24; const e = [106, 92, 66, 60][i];
    while (x < e) { const w = 4 + Math.floor(rnd() * 11); R(x, y + 3, Math.min(w, e - x), 2, 3); x += w + 3; }
  }
  R(12, 160, 42, 1, 4); g.strokeStyle = K(4); g.lineWidth = 1; g.beginPath(); g.moveTo(15, 157);
  for (let x = 0; x < 34; x++) g.lineTo(15 + x, 155 + Math.sin(x * .9) * (4 - x * .09)); g.stroke();
  g.setLineDash([4, 3]); g.strokeStyle = K(3); g.beginPath(); g.arc(PW / 2 + SEAL[0], PY - SEAL[1], 17, 0, TAU); g.stroke();
  const tx = new T.CanvasTexture(c); tx.minFilter = tx.magFilter = T.NearestFilter; tx.generateMipmaps = false; return tx;
}
function mask(g, x, y, k, col) {                          // rogata maska – znak z monety
  g.fillStyle = col;
  const P = (l) => { g.beginPath(); l.forEach(([a, b], i) => (i ? g.lineTo(x + a * k, y + b * k) : g.moveTo(x + a * k, y + b * k))); g.fill(); };
  P([[-5, -3], [5, -3], [5, 3], [3, 5], [3, 8], [-3, 8], [-3, 5], [-5, 3]]);
  for (const s of [-1, 1]) P([[4 * s, -2], [8 * s, -4], [8 * s, -10], [5 * s, -6], [2 * s, -4]]);
  g.fillStyle = 'rgb(40,0,0)';
  for (const s of [-1, 1]) g.fillRect(x + (s > 0 ? 1 : -4) * k, y, 3 * k, 2 * k);
  g.fillRect(x - .5 * k, y + 5 * k, 1 * k, 3 * k);
}
function paper(i) {
  const NX = 66, NY = 89, geo = new T.PlaneGeometry(PW, PH, NX, NY), p = geo.attributes.position;
  let y = 0, z = 0; const row = [[0, 0]];
  for (let r = 1; r <= NY; r++) {
    const v = r / NY, a = CURL[i] * 1.5 * (v ** 2.2 + .55 * v * Math.sin(v * 5 + WAVE[i] * Math.PI));
    y -= Math.cos(a) * PH / NY; z += Math.sin(a) * PH / NY; row.push([y, z]);
  }
  seed = 5; const rag = Array.from({ length: 400 }, () => rnd() * 1.6);
  for (let r = 0; r <= NY; r++) for (let c = 0; c <= NX; c++) {
    const n = r * (NX + 1) + c; let x = p.getX(n);
    if (c === 0) x += rag[r]; if (c === NX) x -= rag[r + 100];
    let yy = row[r][0]; if (r === NY) yy += rag[c + 200] * 1.4; if (r === 0) yy -= rag[c + 300];
    p.setXYZ(n, x + SWAY[i] * (r / NY) ** 1.6, PY + yy, row[r][1] + 1.2 * Math.sin(c / NX * 5 + 1) * (r / NY));
  }
  geo.computeVertexNormals(); return geo;
}
const STAMP = [null, null, null, null, [7, 46], [3, 20], [0, 0], [0, 2], [6, 36], null];
function order(i) {
  add(paper(i), 'paper').userData.ink = true;
  // żelazny zacisk
  add(new T.BoxGeometry(56, 9, 6), 'iron', 0, 90, 8); add(new T.CylinderGeometry(5.5, 5.5, 34, 28), 'iron', 0, 96, 9, { r: [0, 0, Math.PI / 2] });
  for (const s of [-1, 1]) add(new T.SphereGeometry(2, 16, 12), 'iron', s * 22, 90, 12);
  const [sx, sy] = SEAL;
  if (i >= 7) {
    for (const s of [-1, 1]) {
      const h = new T.Shape(); [[-5, 0], [5, 0], [5, -27], [0, -22], [-5, -27]].forEach((q, j) => (j ? h.lineTo(...q) : h.moveTo(...q)));
      add(new T.ShapeGeometry(h), 'ribbon', sx + s * 5, sy - 8, 10 + s, { r: [0, 0, s * .22] });
    }
    const sh = new T.Shape();
    for (let a = 0; a <= 80; a++) { const q = a / 80 * TAU, r = 16.5 + 1.3 * Math.sin(q * 3 + 1) + .9 * Math.sin(q * 7) + .5 * Math.sin(q * 11 + 2); (a ? sh.lineTo : sh.moveTo).call(sh, Math.cos(q) * r, Math.sin(q) * r); }
    add(new T.ExtrudeGeometry(sh, { depth: 2, bevelEnabled: true, bevelSize: 1.6, bevelThickness: 2, bevelSegments: 4 }), 'wax', sx, sy, 13);
    add(new T.TorusGeometry(12.2, 1, 10, 48), 'emboss', sx, sy, 17, { flat: true });
    const tri = (l, x) => { const q = new T.Shape(); l.forEach((a, j) => (j ? q.lineTo(...a) : q.moveTo(...a))); add(new T.ShapeGeometry(q), 'emboss', x, sy - .5, 18.5, { flat: true, same: true }); };
    tri([[-5, 3], [5, 3], [5, -3], [3, -5], [3, -8], [-3, -8], [-3, -5], [-5, -3]], sx);
    for (const s of [-1, 1]) {
      tri([[4 * s, 2], [8 * s, 4], [8 * s, 10], [5 * s, 6], [2 * s, 4]], sx);
      add(new T.PlaneGeometry(3, 2.2), 'wax', sx + s * 2.6, sy - 1.6, 19.5, { flat: true });
    }
  }
  if (i === 6 || i === 7) {                               // rozprysk laku i pył
    seed = 11; const n = 13, d = i === 6 ? 21 : 27;
    for (let j = 0; j < n; j++) {
      const a = j / n * TAU + rnd() * .3, r = d + rnd() * 5;
      add(new T.BoxGeometry(i === 6 ? 2.2 : 1.3, (i === 6 ? 7 : 4) * (.6 + rnd()), 1), j % 3 ? 'dust' : 'wax', sx + Math.cos(a) * r, sy + Math.sin(a) * r, 24, { r: [0, 0, a - Math.PI / 2], flat: true });
    }
  }
  if (STAMP[i]) {
    const g = new T.Group(), [dx, dy] = STAMP[i]; g.position.set(sx + dx, sy + dy, 34); g.rotation.set(.62, 0, -.2); scene.add(g);
    const lat = (l, m) => add(new T.LatheGeometry(l.map((q) => new T.Vector2(...q)), 40), m, 0, 0, 0, { to: g });
    lat([[0, 0], [15, 0], [16, 1], [16, 6], [14, 8], [8, 10], [6, 13]], 'iron');
    lat([[6, 13], [5, 16], [6.4, 27], [8, 34]], 'wood'); lat([[8.4, 33], [9, 35], [8.4, 37]], 'iron');
    lat([[8, 37], [10, 42], [9.4, 49], [5.5, 53], [0, 54]], 'wood');
  }
}

// --- miękkie: mgła (kafelek w pionie i poziomie) i para (jednorazowa) -----------------------------------------------------
const FS_MIST = `varying vec2 q;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float n(vec2 p,vec2 P){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
 #define H(a,b) h(mod(i+vec2(a,b),P))
 return mix(mix(H(0,0),H(1,0),f.x),mix(H(0,1),H(1,1),f.x),f.y);}
float fb(vec2 u,vec2 P){float s=0.,a=.5;for(int i=0;i<5;i++){s+=a*n(u*P,P);P*=2.;a*=.5;u+=.37;}return s;}
void main(){vec2 u=q;u.x+=.05*sin(6.2831*(u.y+.2))+.02*sin(6.2831*3.*u.y+2.);
 float w=fb(u+.13,vec2(4.,2.));vec2 v=u+vec2((w-.5)*.22,0.);
 float a=fb(v,vec2(7.,2.)),b=fb(v+.31,vec2(16.,3.)),c=fb(u+.71,vec2(3.,2.));
 float d=a*.62+b*.38;float k=smoothstep(.36,.68,d)*smoothstep(.22,.56,c);
 float l=smoothstep(.36,.66,b*.6+a*.4);gl_FragColor=vec4(vec3(l),k);}`;
function steam(i) {
  seed = 919; const T0 = i / 9, l = [];
  const jet = (n, ang, spread, reach, b1) => {
    for (let j = 0; j < n; j++) {
      const birth = b1 * j / n, a = ang + (rnd() - .5) * spread, v = reach * mix(.35, 1, rnd() ** .7), w = rnd(), life = mix(.5, .72, rnd()), u = (T0 + .06 - birth) / life;
      if (u <= 0 || u >= 1) continue;
      const e = 1 - (1 - u) ** 2.4;
      l.push({ x: -49 + Math.cos(a) * v * e, y: -23 + Math.sin(a) * v * e + 16 * u * u * w, r: mix(2.6, 14, e) * mix(.7, 1.15, w), a: Math.min(1, 1.5 * (1 - u) ** 1.25), s: w * 60 });
    }
  };
  jet(44, .1, .24, 86, .36); jet(24, .5, .55, 68, .3); jet(12, 1.15, .6, 40, .26);
  return l;
}
const plane = (w, h, fs, u = {}) => new T.Mesh(new T.PlaneGeometry(w, h), new T.ShaderMaterial({ transparent: true, depthTest: false, uniforms: u,
  vertexShader: 'varying vec2 q;void main(){q=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: fs,
  blending: T.CustomBlending, blendSrc: T.SrcAlphaFactor, blendDst: T.OneMinusSrcAlphaFactor, blendSrcAlpha: T.OneFactor, blendDstAlpha: T.OneMinusSrcAlphaFactor }));
const FS_PUFF = `varying vec2 q;uniform float a,s;void main(){vec2 p=(q-.5)*2.6;float g=atan(p.y,p.x);float r=length(p)*(1.+.13*sin(g*3.+s)+.08*sin(g*5.-s*2.));
 float k=smoothstep(1.,.4,r);float l=clamp(.55+(-p.x+p.y)*.5,0.,1.);gl_FragColor=vec4(vec3(l),k*a);}`;

const BIG = { top: 48, len: 100, R: 11.5, A: 9, ph: 0, horn: true, drops: 6 }, SML = { top: 34, len: 70, R: 7, A: 6, ph: 2, horn: false, drops: 4 };
const SETS = { mist: [468, 360, 1, null], ghost_a: [64, 120, 8, (i) => ghost(i, BIG)], ghost_b: [40, 80, 8, (i) => ghost(i, SML)],
  sparks: [60, 120, 8, sparks], steam: [160, 108, 10, null, .75], order: [160, 210, 10, order] };
const SOFT = ['mist', 'steam'];

const rd = new T.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
rd.outputColorSpace = T.LinearSRGBColorSpace; rd.setClearColor(0, 0); rd.shadowMap.enabled = true; rd.shadowMap.type = T.PCFShadowMap;
const white = new T.MeshLambertMaterial({ color: 0xffffff, side: T.DoubleSide });
window.api = {
  tapes: Object.fromEntries(Object.entries(SETS).map(([k, v]) => [k, v[2]])),
  passes: (k) => (SOFT.includes(k) ? ['soft'] : k === 'sparks' ? ['id'] : k === 'order' ? ['id', 'lit', 'ink'] : ['id', 'lit']),
  render(kind, i, pass) {
    const [w, h, , f, q = 1] = SETS[kind], s = pass === 'soft' ? 2 : S;
    rd.setSize(w * s, h * s, false); scene = new T.Scene(); meshes = []; part = 0;
    const cam = new T.OrthographicCamera(-w / 2 * q, w / 2 * q, h / 2 * q, -h / 2 * q, 1, 600); cam.position.set(0, 0, 300);
    if (pass === 'soft') {
      if (kind === 'mist') scene.add(plane(w, h, FS_MIST));
      else steam(i).sort((a, b) => a.r - b.r).forEach((p, j) => { const m = plane(p.r * 2.6, p.r * 2.6, FS_PUFF, { a: { value: p.a }, s: { value: p.s } }); m.position.set(p.x, p.y, 0); m.renderOrder = j; scene.add(m); });
      const W = w * s, H = h * s, rt = new T.WebGLRenderTarget(W, H); rd.setRenderTarget(rt); rd.clear(); rd.render(scene, cam);
      const px = new Uint8Array(W * H * 4); rd.readRenderTargetPixels(rt, 0, 0, W, H, px); rd.setRenderTarget(null); rt.dispose();
      const c = document.createElement('canvas'); c.width = W; c.height = H;                       // R = jasność*alfa, G = alfa
      const g = c.getContext('2d'), im = g.createImageData(W, H);
      for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) { const a = (y * W + x) * 4, b = ((H - 1 - y) * W + x) * 4; im.data[a] = px[b]; im.data[a + 1] = px[b + 3]; im.data[a + 3] = 255; }
      g.putImageData(im, 0, 0); return c.toDataURL('image/png');
    }
    f(i);
    if (pass === 'lit') {
      for (const m of meshes) m.material = white;
      const key = new T.DirectionalLight(0xffffff, 2.5); key.position.set(-130, 170, 170); key.castShadow = true;
      key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .4;
      Object.assign(key.shadow.camera, { left: -130, right: 130, top: 130, bottom: -130, near: 10, far: 600 });
      scene.add(new T.HemisphereLight(0xffffff, 0x222222, .7), key);
    } else for (const m of meshes) m.material = pass === 'ink' && m.userData.ink ? new T.MeshBasicMaterial({ map: (print ||= printed()), side: T.DoubleSide })
      : new T.ShaderMaterial({ side: T.DoubleSide, uniforms: { a: { value: pass === 'ink' ? new T.Vector2() : new T.Vector2(m.userData.mat / 255, m.userData.part / 255) } },
        vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(-p.z-200.)/200.;gl_Position=projectionMatrix*p;}',
        fragmentShader: 'uniform vec2 a;varying float d;void main(){gl_FragColor=vec4(a,1.-clamp(d,0.,1.),1.);}' });
    rd.render(scene, cam); return rd.domElement.toDataURL('image/png');
  },
};
window.ready = true;
