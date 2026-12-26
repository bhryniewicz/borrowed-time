// Odznaka ukończenia klasy: pieczęć „wykonano". Jedna bryła, dwa wykończenia (żeliwo / emalia + lak + płomyk + wieniec).
import * as T from 'three';
import { RoomEnvironment } from '/three/examples/jsm/environments/RoomEnvironment.js';
const PPU = 640, W = 2.4 * PPU, H = 2.6 * PPU, CY = 0.04;          // kadr 2,4 × 2,6 jednostki = 48 × 52 px
const R = new T.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
R.setSize(W, H); R.shadowMap.enabled = true; R.shadowMap.type = T.PCFShadowMap;
R.toneMapping = T.NoToneMapping; R.setClearColor(0, 0);
const cam = new T.OrthographicCamera(-1.2, 1.2, 1.3, -1.3, 0.1, 20); cam.position.set(0, CY, 8); cam.lookAt(0, CY, 0);

// --- pomocnicze -------------------------------------------------------------------------------------------
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), ss = (a, b, x) => { const t = clamp((x - a) / (b - a)); return t * t * (3 - 2 * t); };
const smin = (a, b, k) => { const h = clamp(0.5 + 0.5 * (b - a) / k); return b + (a - b) * h - k * h * (1 - h); };
const ell = (x, y, cx, cy, rx, ry) => (Math.hypot((x - cx) / rx, (y - cy) / ry) - 1) * Math.min(rx, ry);
const box = (x, y, cx, cy, hx, hy, r) => { const a = Math.abs(x - cx) - hx + r, b = Math.abs(y - cy) - hy + r; return Math.hypot(Math.max(a, 0), Math.max(b, 0)) + Math.min(Math.max(a, b), 0) - r; };
const seg = (x, y, ax, ay, bx, by) => { const t = clamp(((x - ax) * (bx - ax) + (y - ay) * (by - ay)) / ((bx - ax) ** 2 + (by - ay) ** 2)); return Math.hypot(x - ax - t * (bx - ax), y - ay - t * (by - ay)); };
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const lat = Array.from({ length: 4096 }, rnd);
const vn = (x, y) => { const i = Math.floor(x), j = Math.floor(y), u = ss(0, 1, x - i), v = ss(0, 1, y - j), g = (a, b) => lat[((a & 63) * 64 + (b & 63))]; return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v; };
const fbm = (x, y) => vn(x, y) * 0.5 + vn(x * 2.1 + 9, y * 2.1) * 0.3 + vn(x * 4.3, y * 4.3 + 5) * 0.2;

// płaskorzeźba: siatka wysokości z funkcji h(x,y) -> [maska>0, z]
function relief(x0, x1, y0, y1, step, fn) {
  const nx = Math.round((x1 - x0) / step), ny = Math.round((y1 - y0) / step), pos = new Float32Array((nx + 1) * (ny + 1) * 3), uv = new Float32Array((nx + 1) * (ny + 1) * 2), ok = new Uint8Array((nx + 1) * (ny + 1)), col = new Float32Array((nx + 1) * (ny + 1) * 3), idx = [];
  for (let j = 0, k = 0; j <= ny; j++) for (let i = 0; i <= nx; i++, k++) {
    const x = x0 + i * step, y = y0 + j * step, [m, z, c = 1] = fn(x, y);
    pos[k * 3] = x; pos[k * 3 + 1] = y; pos[k * 3 + 2] = z; uv[k * 2] = x; uv[k * 2 + 1] = y; ok[k] = m > 0 ? 1 : 0; col[k * 3] = c; col[k * 3 + 1] = Math.pow(c, 1.12); col[k * 3 + 2] = Math.pow(c, 1.1);
  }
  for (let j = 0; j < ny; j++) for (let i = 0; i < nx; i++) { const a = j * (nx + 1) + i, b = a + 1, c = a + nx + 1, d = c + 1; if (ok[a] && ok[b] && ok[c]) idx.push(a, b, c); if (ok[b] && ok[d] && ok[c]) idx.push(b, d, c); }
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.BufferAttribute(pos, 3)); g.setAttribute('uv', new T.BufferAttribute(uv, 2)); g.setAttribute('color', new T.BufferAttribute(col, 3)); g.setIndex(idx); g.computeVertexNormals(); return g;
}
const dome = (d, w) => { const t = clamp(-d / w); return Math.sqrt(1 - (1 - t) ** 2); };

// --- czaszka ----------------------------------------------------------------------------------------------
const SK = 1.06, SY = 0.02;
function skullAt(px, py) {
  const X = px / SK, y = (py - SY) / SK, x = Math.abs(X);
  let d = ell(x, y, 0, 0.2, 0.55, 0.43);
  d = smin(d, ell(x, y, 0.37, -0.07, 0.18, 0.15), 0.12);
  d = smin(d, box(x, y, 0, -0.27, 0.30, 0.17, 0.06), 0.09);
  // siekacze: zaokrąglone, dwa kły dłuższe i ostre
  const fang = Math.max(Math.abs(x - 0.235) - 0.062 * clamp((y + 0.60) / 0.2), -(y + 0.60)) * 0.95;
  d = Math.min(d, Math.max(fang, y + 0.38));
  let eye = ell(x, y, 0.245, 0.055, 0.165, 0.165);
  eye = Math.max(eye, (y - 0.135 - (x - 0.1) * 0.34) * 0.94);
  const nose = Math.max(ell(x, y, 0.028, -0.175, 0.062, 0.05), y + 0.40 > 0 ? -9 : 0), nose2 = Math.max((x - 0.012) * 0.9 + (y + 0.06) * 0.42, -(y + 0.19));
  const nz = Math.min(nose, nose2);
  let gap = 9; for (const g of [0, 0.155]) gap = Math.min(gap, box(x, y, g, -0.43, 0.013, 0.075, 0.012));
  const jawLine = 1;
  const hole = Math.min(eye, nz, gap), m = -Math.max(d, -hole);
  let z = 0.30 * dome(d, 0.30);
  z += 0.06 * Math.exp(-((eye - 0.03) ** 2) / 0.0016) * ss(-0.02, 0.1, y - 0.04);           // łuk brwiowy
  z += 0.05 * Math.exp(-(((x - 0.4) / 0.13) ** 2 + ((y + 0.11) / 0.06) ** 2));               // kość policzkowa
  z -= 0.05 * Math.exp(-(((x - 0.47) / 0.07) ** 2 + ((y - 0.2) / 0.13) ** 2));               // skroń
  z -= 0.06 * Math.exp(-(((x - 0.27) / 0.07) ** 2 + ((y + 0.26) / 0.05) ** 2));              // zapadnięty policzek
  z -= 0.05 * (1 - ss(0, 0.028, Math.abs(jawLine))) * ss(0.32, 0.2, x);
  z *= 0.35 + 0.65 * Math.sqrt(ss(0, 0.05, hole));                                            // zaokrąglone krawędzie otworów
  const cr = Math.min(seg(X, y, 0.10, 0.62, 0.05, 0.49), seg(X, y, 0.05, 0.49, 0.13, 0.41), seg(X, y, 0.13, 0.41, 0.09, 0.31), seg(X, y, 0.13, 0.41, 0.21, 0.36));
  z -= 0.045 * (1 - ss(0.004, 0.018, cr));
  const cav = (0.55 + 0.45 * ss(0.0, 0.07, -d)) * (0.5 + 0.5 * ss(-0.01, 0.075, hole)) * (0.35 + 0.65 * ss(0.004, 0.02, cr)) * (0.92 + 0.08 * ss(-0.5, -0.1, y)) * (0.86 + 0.28 * fbm(px * 7 + 40, py * 7 + 40));
  return [m, z * SK + 0.12, cav];
}
// --- róg: zwężana rurka z karbami --------------------------------------------------------------------------
function horn(s) {
  const c = new T.CatmullRomCurve3([[0.36, 0.42], [0.66, 0.54], [0.87, 0.75], [0.90, 0.98], [0.76, 1.21]].map(([x, y], i) => new T.Vector3(x * s, y, [0.12, 0.24, 0.29, 0.26, 0.2][i])));
  const n = 260, m = 40, g = new T.TubeGeometry(c, n, 1, m, false), p = g.attributes.position, v = new T.Vector3(), q = new T.Vector3();
  for (let i = 0; i <= n; i++) { const t = i / n; c.getPointAt(t, q); const rad = 0.158 * Math.pow(1 - t, 0.72) + 0.006, k = (t * 9) % 1, rib = t < 0.8 && t > 0.2 ? 1 - 0.17 * Math.exp(-(((k - 0.5) / 0.13) ** 2)) : 1;
    for (let j = 0; j <= m; j++) { const id = i * (m + 1) + j; v.fromBufferAttribute(p, id).sub(q).multiplyScalar(rad * rib).add(q); p.setXYZ(id, v.x, v.y, v.z); g.attributes.uv.setXY(id, v.x, v.y); } }
  g.computeVertexNormals(); return g;
}
// --- pierścień stempla: 16 płatków, rowek, perełkowanie -----------------------------------------------------
const NL = 16;
function ringAt(x, y) {
  const r = Math.hypot(x, y), a = Math.atan2(y, x), lobe = Math.abs(Math.sin(a * NL / 2)), ro = 0.965 + 0.045 * Math.sqrt(lobe), ri = 0.775;
  const m = Math.min(ro - r, r - ri);
  let z = 0.15 * dome(-m, 0.045);
  z -= 0.05 * (1 - ss(0.012, 0.024, Math.abs(r - 0.835)));
  return [m, z];
}
function leaf(L, B) {
  return relief(0, L, -B, B, 0.0022, (x, y) => { const t = x / L, w = B * Math.pow(Math.sin(Math.PI * Math.pow(t, 0.72)), 0.85), m = w - Math.abs(y); return [m, 0.075 * dome(-m, B * 1.1) - 0.03 * (1 - ss(0.003, 0.012, Math.abs(y))) + 0.04 * Math.sin(t * 3.1)]; });
}
const tick = (x, y) => Math.min(seg(x, y, -0.16, -0.93, -0.04, -1.035), seg(x, y, -0.04, -1.035, 0.17, -0.81));
function plateAt(cut) { return (x, y) => { // tabliczka z ptaszkiem (poziom 1)
  const d = Math.max(box(x, y, 0, -0.925, 0.34, 0.205, 0.03), (Math.abs(x) + Math.abs(y + 0.925) - 0.455) * 0.7071), t = tick(x, y) - 0.05, m = cut ? Math.min(-d, t) : -d;
  let z = 0.12 * dome(d, 0.04) - 0.035 * (1 - ss(0.008, 0.018, Math.abs(d + 0.06))); z *= cut ? 0.4 + 0.6 * ss(0, 0.03, t) : 1; return [m, z + 0.24]; }; }
function waxAt(k) { return (x, y) => { // kleks laku z odciśniętym polem
  const cx = x, cy = y + 0.92, a = Math.atan2(cy, cx), r = Math.hypot(cx, cy);
  let d = r - k * (0.315 + 0.022 * Math.sin(a * 5 + 0.6) + 0.018 * Math.sin(a * 3 + 2.1) + 0.012 * Math.sin(a * 8));
  d = smin(d, ell(x, y, -0.27 * k, -1.03, 0.085 * k + 0.001, 0.075 * k + 0.001), 0.05); d = smin(d, ell(x, y, 0.285 * k, -0.99, 0.07 * k + 0.001, 0.075 * k + 0.001), 0.05);
  let z = 0.15 * dome(d, 0.075); z -= 0.055 * ss(0.245, 0.225, r); return [-d, z + 0.26]; }; }
const tickBar = () => relief(-0.24, 0.26, -1.12, -0.7, 0.002, (x, y) => { const d = tick(x, y) - 0.048; return [-d, 0.07 * dome(d, 0.045) + 0.35]; });

// --- materiały --------------------------------------------------------------------------------------------
function noiseTex(f, contrast, base = 128) { const n = 512, c = document.createElement('canvas'); c.width = c.height = n; const g = c.getContext('2d'), im = g.createImageData(n, n); for (let j = 0; j < n; j++) for (let i = 0; i < n; i++) { const v = clamp(base + (fbm(i / n * 64 * f, j / n * 64 * f) - 0.5) * contrast, 0, 255), k = (j * n + i) * 4; im.data[k] = im.data[k + 1] = im.data[k + 2] = v; im.data[k + 3] = 255; } g.putImageData(im, 0, 0); const t = new T.CanvasTexture(c); t.wrapS = t.wrapT = T.RepeatWrapping; return t; }
const bump = noiseTex(0.5, 260), rough = noiseTex(0.25, 200, 190);
const M = (o) => new T.MeshPhysicalMaterial({ bumpMap: bump, roughnessMap: rough, metalness: 1, side: T.DoubleSide, ...o });
const mats1 = { ring: M({ color: 0x34333c, roughness: .62, bumpScale: 1.6 }), skull: M({ color: 0x4a4955, roughness: .6, bumpScale: 1.6, vertexColors: true }), horn: M({ color: 0x34333c, roughness: .55, bumpScale: .9 }), plate: M({ color: 0x34333c, roughness: .6, bumpScale: 1.4 }), rivet: M({ color: 0x4b4a5a, roughness: .5, bumpScale: .5 }) };
const mats2 = { ring: M({ color: 0x5d6272, roughness: .42, bumpScale: 1.1 }), skull: M({ color: 0xc0aba9, roughness: .6, metalness: .3, bumpScale: 1.6, vertexColors: true }), horn: M({ color: 0x8b93a6, roughness: .4, bumpScale: .8 }), rivet: M({ color: 0xb9c3d3, roughness: .3, bumpScale: .2 }), leaf: M({ color: 0xaab4c6, roughness: .36, bumpScale: .5 }),
  wax: M({ color: 0xa3141b, roughness: .42, metalness: 0, clearcoat: .7, clearcoatRoughness: .3, bumpScale: .8 }), tick: M({ color: 0xf3d8d8, roughness: .45, metalness: .2, bumpScale: .3 }) };

// emalia: czerwone pole z promienistym giloszem
function enamel(fill) { return relief(-0.8, 0.8, -0.8, 0.8, 0.004, (x, y) => { const r = Math.hypot(x, y), a = Math.atan2(y - 0.05, x), ray = Math.abs(Math.sin(a * 14)); return [Math.min(0.8 - r, -0.8 + 1.6 * fill + 0.03 * Math.sin(x * 11) * (fill < 1 ? 1 : 0) + (fill >= 1 ? 1 : 0) - y), 0.03 + 0.012 * ray, 0.34 + 0.66 * ss(0.42, 0.8, r)]; }); }
const enamelMat = new T.MeshPhysicalMaterial({ vertexColors: true, color: 0x9a0d15, roughness: .55, metalness: .1, clearcoat: .45, clearcoatRoughness: .3, envMapIntensity: .35, side: T.DoubleSide });

// płomyk ektoplazmy: SDF w shaderze, faza = animacja
const flameMat = new T.ShaderMaterial({ transparent: true, depthWrite: false, uniforms: { ph: { value: 0 }, k: { value: 1 }, hot: { value: 0 } },
  vertexShader: 'varying vec2 p; void main(){ p=position.xy; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.); }',
  fragmentShader: `varying vec2 p; uniform float ph,k,hot;
  float sm(float a,float b,float q){float h=clamp(.5+.5*(b-a)/q,0.,1.);return mix(b,a,h)-q*h*(1.-h);}
  float drop(vec2 q,float r,float h){ float t=clamp(q.y/h,0.,1.); float w=r*pow(1.-t,.8)*(1.+.9*t*(1.-t)); return q.y<0.? length(q)-r : (q.y>h? length(q-vec2(0.,h))+.002 : (abs(q.x)-w)*mix(1.,.8,smoothstep(0.,.1,q.y))); }
  void main(){ vec2 q=(p-vec2(0.,.66))/k; float sw=.075*sin(q.y*7.-ph)*smoothstep(.0,.5,q.y); q.x+=sw;
   float d=drop(q,.165,.60);
   vec2 a=q-vec2(-.17,.0); a.x+=.10*sin(a.y*5.-1.)*a.y*2.; d=sm(d,drop(a,.10,.36+.05*sin(ph)),.035);
   vec2 b=q-vec2(.175,-.01); b.x-=.20*a.y*a.y*2.; d=sm(d,drop(b,.095,.29+.05*cos(ph)),.035);
   float i=-d; float c=drop(q-vec2(.0,-.02),.085,.30);
   vec3 dk=vec3(.115,.28,.17), md=vec3(.29,.62,.33), lt=vec3(.56,.92,.52), wh=vec3(.92,1.,.86);
   vec3 col=mix(dk,md,smoothstep(.022,.030,i)); col=mix(col,mix(md,lt,.55),smoothstep(.050,.062,i)); col=mix(col,lt,smoothstep(.03,.015,c)); col=mix(col,wh,smoothstep(-.012,-.03,c)); col*=mix(1.06,.86,smoothstep(-.1,.16,q.x)); col=mix(col,wh,hot);
   float al=smoothstep(-.004,.002,i); if(al<.01) discard; gl_FragColor=vec4(pow(col,vec3(1.)),al); }` });

const G = { skull: relief(-0.76, 0.76, -0.62, 0.8, 0.0018, skullAt), hl: horn(-1), hr: horn(1), ring: relief(-1.02, 1.02, -1.02, 1.02, 0.0022, ringAt), ringCut: relief(-1.02, 1.02, -1.02, 1.02, 0.0022, (x, y) => { const [m, z] = ringAt(x, y); return [Math.min(m, tick(x, y) - 0.05), z]; }), plate: relief(-0.38, 0.38, -1.16, -0.7, 0.0018, plateAt(true)), leaf: leaf(0.33, 0.082), en: enamel(1), wax: relief(-0.42, 0.42, -1.29, -0.55, 0.0022, waxAt(1)), tick: tickBar(), rivet: new T.SphereGeometry(0.038, 24, 12) };
const pm = new T.PMREMGenerator(R), envRT = pm.fromScene(new RoomEnvironment(), 0.03).texture;

function build(o) {
  const S = new T.Scene(), g = new T.Group(); S.add(g); S.environment = envRT; S.environmentIntensity = o.lvl2 ? 0.62 : 0.5; S.environmentRotation.set(0.5, 2.4, 0);
  const m = o.lvl2 ? mats2 : mats1, add = (ge, ma, f) => { const x = new T.Mesh(ge, ma); x.castShadow = x.receiveShadow = true; if (f) f(x); g.add(x); return x; };
  add(o.wax > 0 ? G.ring : G.ringCut, m.ring); add(G.skull, m.skull); add(G.hl, m.horn); add(G.hr, m.horn);
  for (let i = 0; i < NL; i++) { const a = (i + .5) / NL * Math.PI * 2; if (Math.sin(a) < -0.95) continue; add(G.rivet, m.rivet, (x) => { x.position.set(Math.cos(a) * .905, Math.sin(a) * .905, .145); x.scale.z = .7; }); }
  if (!(o.wax > 0)) add(G.plate, o.lvl2 ? mats1.plate : m.plate);
  if (o.enamel > 0) add(o.enamel >= 1 ? G.en : enamel(o.enamel), enamelMat);
  if (o.wax > 0) { add(o.wax === 1 ? G.wax : relief(-0.5, 0.5, -1.29, -0.5, 0.0025, waxAt(o.wax)), mats2.wax); add(G.tick, mats2.tick); }
  const nLeaf = 9; if (o.wreath > 0) for (const s of [-1, 1]) {
    const A = (u) => -Math.PI / 2 + s * (0.36 + u * 2.02), P = (u) => new T.Vector3(Math.cos(A(u)) * 1.0, Math.sin(A(u)) * 1.0, 0.17);
    add(new T.TubeGeometry(new T.CatmullRomCurve3(Array.from({ length: 12 }, (_, i) => P(i / 11 * o.wreath))), 80, 0.02, 10), mats2.leaf);
    for (let i = 0; i < Math.round(nLeaf * o.wreath); i++) for (const side of [0, 1]) {
      const u = (i + (side ? 0.35 : 0)) / nLeaf, a = A(u), k = (side ? 0.86 : 0.74) * (1 - 0.18 * i / nLeaf);
      add(G.leaf, mats2.leaf, (x) => { x.position.copy(P(u)); x.position.z += 0.02 + 0.004 * i + side * 0.02; x.rotation.z = a + s * (Math.PI / 2 + (side ? -0.60 : 0.42)); x.scale.setScalar(k); });
    } }
  if (o.eyes > 0) { const e = new T.Mesh(new T.PlaneGeometry(0.92, 0.42), new T.ShaderMaterial({ uniforms: { k: { value: o.eyes } }, vertexShader: 'varying vec2 p; void main(){p=position.xy; gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec2 p; uniform float k; void main(){ if(abs(p.x)<.075) discard; vec2 q=vec2(abs(p.x)-.26,p.y); float r=length(q*vec2(1.,1.15)); vec3 c=mix(vec3(.05,.13,.08),vec3(.29,.66,.34),smoothstep(.19,.10,r)); c=mix(c,vec3(.80,1.,.72),smoothstep(.10,.03,r)); gl_FragColor=vec4(c*k,1.);}' })); e.position.set(0, 0.078, 0.09); g.add(e); }
  if (o.flame > 0) { flameMat.uniforms.ph.value = o.ph || 0; flameMat.uniforms.k.value = o.flame; flameMat.uniforms.hot.value = o.hot || 0; const f = new T.Mesh(new T.PlaneGeometry(2.4, 2.6), flameMat); f.position.z = 0; f.position.y = 0; const h = new T.Group(); h.add(f); h.position.z = 0.7; g.add(h); }
  // światło: klucz z lewej-góry, chłodne wypełnienie z prawej, kontra od dołu-prawej
  const L = (c, i, x, y, z) => { const l = new T.DirectionalLight(c, i); l.position.set(x, y, z); S.add(l); return l; };
  const key = L(0xfff0ea, o.lvl2 ? 3.1 : 3.4, -3, 4, 4.2); key.castShadow = true; key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -1.6, right: 1.6, top: 1.6, bottom: -1.6, near: 1, far: 12 }); key.shadow.bias = -0.002; key.shadow.normalBias = 0.01; key.shadow.radius = 5;
  L(0x9fb4dd, 0.8, 4, 1, 3); L(o.lvl2 ? 0xffc0c0 : 0xc6cbe8, 1.1, 3.5, -4, 1.2);
  if (o.flame > 0) { const p = new T.PointLight(0x6fe07a, 1.6 * o.flame * (1 + (o.hot || 0)), 2.2, 1.6); p.position.set(0, 0.95, 0.75); S.add(p); }
  return S;
}
const pose = {
  '1': {}, '2': { lvl2: 1, enamel: 1, wax: 1, wreath: 1, eyes: 1, flame: 1, ph: 0.6 },
  g0: { eyes: .55, flame: .28, ph: 3 }, g1: { lvl2: 1, enamel: .38, wreath: .3, eyes: .8, flame: .55, ph: 4.4, hot: .5 },
  g2: { lvl2: 1, enamel: .75, wax: .7, wreath: .6, eyes: 1.2, flame: 1.09, ph: 5.6, hot: .75 }, g3: { lvl2: 1, enamel: 1, wax: 1.12, wreath: 1, eyes: 1.2, flame: 1.08, ph: 1.8, hot: .3 }, g4: { lvl2: 1, enamel: 1, wax: 1, wreath: 1, eyes: 1.1, flame: 1.04, ph: 3.4 },
};
export const names = Object.keys(pose);
export function render(n) { R.outputColorSpace = T.SRGBColorSpace; R.render(build(pose[n]), cam); return { r: R.domElement.toDataURL('image/png') }; }
