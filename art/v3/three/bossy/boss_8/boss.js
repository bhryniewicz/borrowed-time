// Boss 8 – podmalówka ruchu w three.js. Relief z ilustracji autora (tekstura i wypukłość z matte.py) jako jedna siatka
// z miękkimi stawami: tułów z głową i iglicami, dwa ramiona; do tego bryły butów i pierścień aureoli.
// Układ: px ilustracji, y w górę od ziemi, postać idzie w prawo. Gra dostaje tylko PNG (paint.py).
import * as THREE from 'three';

const X0 = 300, X1 = 1560, Y0 = -70, Y1 = 960; // kadr renderu
const CELL = 6;
const DEPTH = 150;
const D = Math.PI / 180;
const FRAMES = { idle: 8, walk: 16, attack: 9, hit: 4, die: 10 };
const STANCE = 0.62, STRIDE = 78, HIP = 905; // podpora: część cyklu, połowa kroku, środek bioder
export const LOOP = (2 * STRIDE) / STANCE;

const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
const ss = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };
const mix = (a, b, t) => a + (b - a) * t;
const TAU = Math.PI * 2;

// Iglice: nasada (px ilustracji), koniec
const SPIKES = [[[700, 395], [577, 309]], [[750, 315], [641, 185]], [[838, 262], [800, 13]], [[1005, 335], [1112, 270]]];
const NECK = [955, 292], SHR = [1045, 455], ELR = [1125, 612], SHL = [655, 480], ELL = [590, 590];

const loadImg = (u) => new Promise((ok, no) => { const i = new Image(); i.onload = () => ok(i); i.onerror = no; i.src = u; });

function pose() {
  return { x: 0, bob: 0, lean: 0, hunch: 0, nod: 0, yaw: 0, breath: 0, wave: 0, wavePhase: 0, trail: 0,
    armR: [0, 0], armL: [0, 0], spikes: [0, 0, 0, 0], flare: 0, ring: [0, 0, 0, 1], fall: 0, ash: 0,
    legs: [{ x: 35, lift: 0, toe: 0 }, { x: -45, lift: 0, toe: 0 }], blood: 0 };
}

function foot(p) { // p – faza nogi, 0 = uderzenie stopy
  p = ((p % 1) + 1) % 1;
  if (p < STANCE) return { x: mix(STRIDE, -STRIDE, p / STANCE), lift: 0, toe: p > 0.5 ? -(p - 0.5) / 0.12 * 0.26 : 0 };
  const u = (p - STANCE) / (1 - STANCE);
  return { x: mix(-STRIDE, STRIDE, u * u * (3 - 2 * u)), lift: Math.sin(u * Math.PI) ** 0.9 * 30, toe: mix(-0.26, 0.2, ss(0, 0.8, u)) };
}

// osiadanie po uderzeniu stopy: szybki spadek, wolne podnoszenie
const thud = (p) => { p = ((p % 1) + 1) % 1; return p < 0.16 ? ss(0, 0.16, p) : 1 - ss(0.16, 0.62, p); };

function key(list, u) { // [czas, wartość]
  for (let i = 1; i < list.length; i++) if (u <= list[i][0]) return mix(list[i - 1][1], list[i][1], ss(list[i - 1][0], list[i][0], u));
  return list[list.length - 1][1];
}

function poseOf(state, i) {
  const q = pose(), n = FRAMES[state], p = i / n, s = (k, o = 0) => Math.sin((p * k + o) * TAU);
  if (state === 'idle') {
    q.breath = s(1); q.bob = 3 * s(1); q.hunch = -1.2 * s(1, -0.08); q.nod = -1.6 * s(1, -0.16);
    q.armR = [1.5 * s(1, -0.1), 3 * s(1, -0.2)]; q.armL = [-1.5 * s(1, -0.1), -3 * s(1, -0.2)];
    q.wave = 5; q.wavePhase = p; q.ring = [0, 4 * s(1, -0.2), 2.5 * s(1), 1];
    q.spikes = [0.8, 0.9, 0.6, -0.8].map((a, k) => a * s(1, -0.1 * k));
  } else if (state === 'walk') {
    q.legs = [foot(p), foot(p + 0.5)];
    // ciężar iglic: na jedną nogę wali się mocniej (utykanie)
    const a = thud(p), b = thud(p + 0.5);
    q.bob = -15 * a - 9 * b + 7;
    q.lean = -2.2 - 2.4 * a - 0.8 * b + 1.2;
    q.hunch = -3.5 * thud(p - 0.05) - 1.5 * thud(p + 0.45) + 1;
    q.nod = -5 * thud(p - 0.1) - 3 * thud(p + 0.4) + 3;
    q.yaw = 7 * s(1, 0.2);
    q.armR = [9 * s(1, 0.52), 10 * s(1, 0.42) + 2]; q.armL = [8 * s(1, 0.0), 9 * s(1, -0.1)];
    q.wave = 13; q.wavePhase = p; q.trail = 16;
    q.spikes = [4, 3.2, 2.6, -3.4].map((m, k) => m * (thud(p - 0.07 - 0.02 * k) - 0.4 + 0.7 * thud(p + 0.43 - 0.02 * k)));
    q.ring = [5 * s(1, 0.1), -9 * thud(p - 0.14) - 6 * thud(p + 0.36) + 6, 5 * s(1, 0.05), 1];
  } else if (state === 'attack') {
    const K = (l) => key(l, i); // klatki: 0 stan, 1–3 zamach, 4 cios, 5 trafienie, 6 trzyma, 7–8 powrót
    q.x = K([[0, 0], [3, -26], [4, 22], [5, 48], [6, 46], [9, 0]]);
    q.bob = K([[0, 0], [3, 8], [5, -24], [6, -22], [9, 0]]);
    q.lean = K([[0, 0], [3, 7], [4, -4], [5, -10], [6, -10], [9, 0]]);
    q.hunch = K([[0, 0], [3, 7], [4, -6], [5, -13], [6, -12], [9, 0]]);
    q.nod = K([[0, 0], [3, 7], [5, -8], [9, 0]]);
    q.yaw = K([[0, 0], [3, -13], [5, 12], [6, 11], [9, 0]]);
    q.armR = [K([[0, 0], [3, -34], [4, 34], [5, 76], [6, 70], [9, 0]]), K([[0, 0], [3, -38], [4, 6], [5, 26], [6, 14], [9, 0]])];
    q.armL = [K([[0, 0], [3, 12], [5, -26], [9, 0]]), K([[0, 0], [3, 14], [5, -20], [9, 0]])];
    q.flare = K([[0, 0], [3, 0.6], [4, 1], [5, 0.8], [9, 0]]);
    q.spikes = [K([[0, 0], [3, 8], [5, -11], [6, -7], [9, 0]]), K([[0, 0], [3, 6], [5, -9], [6, -6], [9, 0]]),
      K([[0, 0], [3, 5], [5, -8], [6, -5], [9, 0]]), K([[0, 0], [3, 8], [5, 10], [9, 0]])];
    q.wave = 9; q.wavePhase = i / 9; q.trail = K([[0, 0], [5, 34], [9, 0]]);
    q.legs = [{ x: K([[0, 35], [3, 28], [4, 85], [5, 118], [6, 118], [9, 35]]), lift: K([[0, 0], [3, 14], [4, 22], [5, 0], [7, 0], [8, 8], [9, 0]]), toe: 0 }, { x: -45, lift: 0, toe: K([[0, 0], [4, 0], [5, -0.4], [9, 0]]) }];
    q.ring = [K([[0, 0], [3, 10], [5, -34], [9, 0]]), K([[0, 0], [5, 12], [9, 0]]), K([[0, 0], [5, 8], [9, 0]]), 1 + 0.06 * q.flare];
  } else if (state === 'hit') {
    const a = [1, 0.75, 0.35, 0.1][i];
    q.x = -34 * a; q.lean = 8 * a; q.hunch = 7 * a; q.nod = 12 * a; q.yaw = -10 * a; q.bob = -8 * a;
    q.armR = [22 * a, 24 * a]; q.armL = [-18 * a, -20 * a]; q.trail = -14 * a; q.wave = 6; q.wavePhase = i / 6;
    q.spikes = [[9, 7, 5, -8], [-6, -5, -4, 6], [3, 2, 2, -3], [0, 0, 0, 0]][i];
    q.ring = [18 * a, 8 * a, -6 * a, 1]; q.blood = i + 1;
  } else { // die: cofnięcie, kolana, runięcie w prawo, popiół
    const K = (l) => key(l, i);
    q.x = K([[0, -22], [2, -6], [4, 26], [9, 30]]);
    q.lean = K([[0, 8], [1, 5], [3, -7], [4, -11], [9, -12]]);
    q.hunch = K([[0, 8], [1, 3], [4, -15], [9, -18]]);
    q.nod = K([[0, 14], [2, -6], [4, -30], [9, -34]]);
    q.fall = K([[0, 0], [1, 0.12], [3, 0.62], [4, 1], [5, 0.95], [9, 1.06]]);
    q.armR = [K([[0, 26], [2, 14], [4, 34], [9, 44]]), K([[0, 26], [4, 26], [9, 20]])];
    q.armL = [K([[0, -22], [2, -14], [4, -46], [9, -56]]), K([[0, -20], [4, -24], [9, -14]])];
    q.spikes = [K([[0, 10], [2, 4], [4, 20], [5, 14], [9, 26]]), K([[0, 8], [4, 24], [5, 18], [9, 36]]), K([[0, 6], [4, 14], [5, 9], [9, 20]]), K([[0, -8], [4, -14], [9, -30]])];
    q.legs = [{ x: 45, lift: 0, toe: 0, sink: q.fall }, { x: -45, lift: 0, toe: 0, sink: q.fall }];
    q.ring = [K([[0, 16], [4, -10], [9, -20]]), K([[0, 10], [2, 20], [4, -40], [9, -120]]), K([[0, -6], [4, 14], [9, 30]]), 1];
    q.ash = K([[4, 0], [6, 0.3], [8, 0.72], [9, 0.9]]); q.wave = 5; q.wavePhase = i / 10; q.blood = i < 5 ? i + 1 : 0;
  }
  return q;
}

export async function start() {
  const [color, underI, maskI, reliefI, meta] = await Promise.all([loadImg('/tex/color.png'), loadImg('/tex/under.png'), loadImg('/tex/mask.png'), loadImg('/tex/relief.png'), fetch('/tex/meta.json').then((r) => r.json())]);
  const { w: W, h: H, ground: G } = meta;
  const px = (img) => { const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d', { willReadFrequently: true }); x.drawImage(img, 0, 0); return x.getImageData(0, 0, W, H).data; };
  const mask = px(maskI), rel = px(reliefI);
  const tex = (img) => { const t = new THREE.Texture(img); t.needsUpdate = true; t.colorSpace = THREE.NoColorSpace; t.minFilter = t.magFilter = THREE.LinearFilter; t.generateMipmaps = false; return t; };
  const tc = tex(color), tu = tex(underI), tm = tex(maskI);
  const R = new THREE.WebGLRenderer({ alpha: true, antialias: true, preserveDrawingBuffer: true, premultipliedAlpha: true });
  R.outputColorSpace = THREE.LinearSRGBColorSpace;
  R.setSize(X1 - X0, Y1 - Y0); R.setClearColor(0, 0); R.sortObjects = true;
  const scene = new THREE.Scene();
  const cam = new THREE.OrthographicCamera(X0, X1, Y1, Y0, -2000, 2000);

  const NOISE = `float h(vec2 p){return fract(sin(dot(floor(p),vec2(127.1,311.7)))*43758.5453);}
    float n(vec2 p){vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(p),h(p+vec2(1,0)),f.x),mix(h(p+vec2(0,1)),h(p+vec2(1,1)),f.x),f.y);}
    float fbm(vec2 p){return n(p)*.55+n(p*2.3)*.3+n(p*5.1)*.15;}`;
  const LIGHT = 'normalize(vec3(-0.35,0.72,0.6))';
  const uni = { ash: { value: 0 } };
  const cloth = (chan, map) => new THREE.ShaderMaterial({ transparent: true, depthTest: false, depthWrite: false, side: THREE.DoubleSide,
    uniforms: { tc: { value: map }, tm: { value: tm }, chan: { value: chan }, ash: uni.ash },
    vertexShader: 'attribute vec3 n0; varying vec2 u; varying vec3 a; varying vec3 b; void main(){u=uv;a=normal;b=n0;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `uniform sampler2D tc,tm; uniform vec3 chan; uniform float ash; varying vec2 u; varying vec3 a,b; ${NOISE}
      void main(){ float al=dot(texture2D(tm,u).rgb,chan); vec3 c=texture2D(tc,u).rgb; vec2 q=u*vec2(${W}.,${H}.);
        float d=dot(normalize(a),${LIGHT})-dot(normalize(b),${LIGHT});
        d+= (fbm(q/17.)-.5)*.35*smoothstep(0.,.25,abs(d)); d=clamp(d,-.6,.32);
        c*=1.+d*1.0; c+=max(d,0.)*vec3(.16,.10,.15);
        float k=fbm(q/26.)*.75+(1.-u.y)*.0+u.y*.25; float t=mix(.2,.82,ash); float e=smoothstep(t-.02,t+.03,k);
        c=mix(vec3(.75,.16,.13),c,smoothstep(t+.02,t+.12,k)*step(.001,ash)+step(ash,.001)); al*=ash>0.?e:1.;
        gl_FragColor=vec4(c*al,al);} `, blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor });

  // Jedna warstwa = siatka tylko tam, gdzie jest farba
  function layer(chan, k, order, map = tc) {
    const cols = Math.floor(W / CELL), rows = Math.floor(H / CELL), id = new Int32Array((cols + 1) * (rows + 1)).fill(-1);
    const rest = [], uv = [], idx = [];
    const has = (cx, cy) => { for (let y = cy * CELL; y <= Math.min(H - 1, (cy + 1) * CELL); y += 2) for (let x = cx * CELL; x <= Math.min(W - 1, (cx + 1) * CELL); x += 2) if (mask[(y * W + x) * 4 + k] > 3) return true; return false; };
    const vert = (cx, cy) => { const j = cy * (cols + 1) + cx; if (id[j] < 0) { id[j] = rest.length / 3; const x = cx * CELL, y = cy * CELL; const p = (Math.min(H - 1, y) * W + Math.min(W - 1, x)) * 4; rest.push(x, y, rel[p] / 255 * DEPTH); uv.push(x / W, 1 - y / H); } return id[j]; };
    for (let cy = 0; cy < rows; cy++) for (let cx = 0; cx < cols; cx++) if (has(cx, cy)) { const a = vert(cx, cy), b = vert(cx + 1, cy), c = vert(cx, cy + 1), d = vert(cx + 1, cy + 1); idx.push(a, c, b, b, c, d); }
    const g = new THREE.BufferGeometry();
    g.setAttribute('position', new THREE.BufferAttribute(new Float32Array(rest.length), 3));
    g.setAttribute('uv', new THREE.BufferAttribute(new Float32Array(uv), 2)); g.setIndex(idx);
    const m = new THREE.Mesh(g, cloth(chan, map)); m.renderOrder = order; m.frustumCulled = false; scene.add(m);
    return { g, rest, k };
  }
  const layers = [layer(new THREE.Vector3(1, 0, 0), 0, 3), layer(new THREE.Vector3(0, 0, 1), 2, 4, tu), layer(new THREE.Vector3(0, 1, 0), 1, 5)];

  const rot = (v, c, deg, w) => { const a = deg * D * w, s = Math.sin(a), k = Math.cos(a), x = v[0] - c[0], y = v[1] - c[1]; v[0] = c[0] + x * k + y * s; v[1] = c[1] - x * s + y * k; };
  // Odkształcenie punktu (y w dół jak na ilustracji); dodatni kąt = przeciwnie do zegara na ekranie.
  function bend(x, y, z, q, k) {
    const v = [x, y, z];
    if (k === 1) { const w = mix(ss(-10, 62, y - 432 + (x - 1045) * 0.45), 1, ss(15, 50, Math.abs(q.armR[0]))); rot(v, ELR, q.armR[1], ss(560, 650, y)); rot(v, SHR, q.armR[0], w); v[2] += 40 * w; }
    if (k === 2) { const w = ss(470, 600, y) * ss(690, 610, x); rot(v, ELL, q.armL[1], ss(570, 640, y)); rot(v, SHL, q.armL[0], w); }
    if (k === 0) {
      SPIKES.forEach(([b, t], i) => {
        const dx = t[0] - b[0], dy = t[1] - b[1], L = Math.hypot(dx, dy), al = ((x - b[0]) * dx + (y - b[1]) * dy) / L, off = Math.abs((x - b[0]) * dy - (y - b[1]) * dx) / L;
        if (off < 46 && al > -30) { const w = ss(-10, 55, al) * ss(46, 34, off); rot(v, b, q.spikes[i], w); v[0] += dx / L * q.flare * 16 * w; v[1] += dy / L * q.flare * 16 * w; }
      });
      const hw = ss(300, 235, y - (x - 955) * 0.25) * ss(862, 900, x) * (y < 312 ? 1 : 0); rot(v, NECK, q.nod, hw);
      // rąbek i fałdy: fala biegnie w dół, kolana wypychają płótno
      const c = ss(470, 850, y); const ph = q.wavePhase * TAU;
      v[0] += c * (q.wave * Math.sin(ph - y / 95 + x / 120) - q.trail * ss(1000, 540, x) * 0.6);
      v[1] += c * q.wave * 0.35 * Math.sin(ph * 1 + x / 70 + 1.3);
      v[2] += c * q.wave * 1.5 * Math.sin(ph - x / 46 - y / 130);
      for (const l of q.legs) { const lx = HIP + l.x, b2 = Math.exp(-(((x - lx) / 62) ** 2)) * ss(560, 830, y); v[2] += 46 * b2 * (0.5 + l.lift / 30); v[0] += b2 * l.x * 0.16; v[1] -= b2 * l.lift * 0.55; }
    }
    // tułów: oddech, garb, przechył od ziemi, obrót wokół pionu
    const up = ss(690, 330, y);
    v[1] -= q.breath * 3 * up; v[2] += q.breath * 5 * up;
    rot(v, [885, 560], q.hunch, ss(640, 380, y));
    const low = ss(G, 760, y);
    rot(v, [890, 800], q.lean, low);
    v[1] -= q.bob * low;
    const cy = Math.cos(q.yaw * D), sy = Math.sin(q.yaw * D) * low, X = v[0] - 885;
    v[0] = 885 + X * mix(1, cy, low) + v[2] * sy; v[2] = v[2] * cy - X * sy;
    if (q.fall) { // osunięcie: płótno składa się przy ziemi i rozlewa na boki
      const f = q.fall, h0 = G - v[1], hs = 1 - 0.62 * f; const t = clamp(h0 / 640);
      v[1] = G - h0 * mix(1 - 0.62 * f, hs + 0.06 * f, t);
      v[0] = 885 + (v[0] - 885) * (1 + 0.26 * f * (1 - t)) + 95 * f * t * t;
      v[2] += 30 * f * Math.sin(x / 32 + y / 60);
    }
    v[0] += q.x * mix(0.25, 1, low);
    return v;
  }
  function apply(q) {
    for (const L of layers) {
      const p = L.g.attributes.position.array;
      for (let i = 0; i < p.length; i += 3) { const v = bend(L.rest[i], L.rest[i + 1], L.rest[i + 2], q, L.k); p[i] = v[0]; p[i + 1] = G - v[1]; p[i + 2] = v[2]; }
      L.g.attributes.position.needsUpdate = true; L.g.computeVertexNormals();
    }
  }
  apply(pose());
  for (const L of layers) L.g.setAttribute('n0', new THREE.BufferAttribute(L.g.attributes.normal.array.slice(), 3));

  // Buty: bryły z tą samą farbą (łata płaszcza rzutowana po położeniu)
  const bootMat = new THREE.ShaderMaterial({ transparent: true, uniforms: { tc: { value: tc }, ash: uni.ash, dim: { value: 1 } },
    vertexShader: 'varying vec3 p; varying vec3 m; void main(){p=position;m=normalize(mat3(modelMatrix)*normal);gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `uniform sampler2D tc; uniform float ash,dim; varying vec3 p,m; ${NOISE}
      void main(){ vec3 c=texture2D(tc,vec2((760.+p.x*1.2)/${W}.,1.-(520.-p.y*1.4)/${H}.)).rgb; float d=dot(normalize(m),${LIGHT}); d+=(fbm(p.xy/14.)-.5)*.5;
        c=c*(.8+.6*max(d,0.))+vec3(.13,.07,.11)*smoothstep(.45,1.1,d)*fbm(p.xy/8.+4.)*1.4; float al=1.-smoothstep(0.,.35,ash); gl_FragColor=vec4(c*al,al);} `,
    blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor });
  function boot() {
    const g = new THREE.Group();
    const prof = [[-46, 0, 20, 20], [-40, 0, 40, 27], [-16, 0, 52, 30], [10, 0, 42, 31], [34, 0, 29, 29], [54, 0, 17, 20], [68, 1, 7, 9]];
    const v = [], idx = [], N = 14;
    prof.forEach(([x, y0, hh, w], i) => { for (let j = 0; j < N; j++) { const a = j / N * TAU, r = 1 + 0.12 * Math.sin(j * 2.3 + i * 1.7); v.push(x, y0 + hh * 0.5 + Math.sin(a) * hh * 0.5 * (Math.sin(a) > 0 ? r : 1), Math.cos(a) * w * r); } });
    for (let i = 0; i < prof.length - 1; i++) for (let j = 0; j < N; j++) { const a = i * N + j, b = i * N + (j + 1) % N; idx.push(a, a + N, b, b, a + N, b + N); }
    const s = new THREE.BufferGeometry(); s.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); s.setIndex(idx); s.computeVertexNormals();
    const shoe = new THREE.Mesh(s, bootMat); shoe.material.side = THREE.DoubleSide;
    const shin = new THREE.Mesh(new THREE.CylinderGeometry(34, 26, 150, 14, 6), bootMat); shin.position.set(-18, 92, 0);
    g.add(shoe, shin); shoe.renderOrder = shin.renderOrder = 2; scene.add(g); return g;
  }
  const boots = [boot(), boot()];

  // Aureola: obręcz z żarem, nierówna jak pociągnięcie pędzla
  const ringMat = new THREE.ShaderMaterial({ transparent: true, depthTest: false, uniforms: { ash: uni.ash, glow: { value: 0 } },
    vertexShader: 'varying vec3 p; void main(){p=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
    fragmentShader: `uniform float ash,glow; varying vec3 p; ${NOISE}
      void main(){ float r=length(p.xy); float a=atan(p.y,p.x); vec2 q=vec2(cos(a),sin(a)); float w=5.5+5.*fbm(q*5.+3.); float e=abs(r-183.)+ (fbm(p.xy/7.)-.5)*7.;
        float al=1.-smoothstep(w-2.5,w,e); float b=fbm(q*4.+9.)*.8+fbm(p.xy/11.)*.45;
        vec3 c=mix(vec3(.26,.07,.12),vec3(.66,.17,.21),smoothstep(.35,.85,b+glow*.4)); c=mix(c,vec3(.86,.34,.32),smoothstep(.8,1.05,b+glow*.4)*(1.-smoothstep(0.,6.,e)));
        al*=1.-step(.001,ash)*(1.-smoothstep(ash*1.1-.04,ash*1.1+.04,fbm(p.xy/22.))); al=clamp(al,0.,1.); gl_FragColor=vec4(c*al,al);} `,
    blending: THREE.CustomBlending, blendSrc: THREE.OneFactor, blendDst: THREE.OneMinusSrcAlphaFactor });
  const ring = new THREE.Mesh(new THREE.RingGeometry(160, 206, 128, 1), ringMat); ring.renderOrder = 1; scene.add(ring);

  // Krew: ciężkie krople i strzępy
  const bloodMat = new THREE.MeshBasicMaterial({ color: new THREE.Color(0.47, 0.07, 0.09), depthTest: false, transparent: true });
  const drops = [];
  for (let i = 0; i < 26; i++) { const f = (k) => { const t = Math.sin(i * 12.9898 + k * 78.233) * 43758.5453; return t - Math.floor(t); }; const m = new THREE.Mesh(new THREE.CircleGeometry(1, 9), bloodMat); m.renderOrder = 6; scene.add(m); drops.push({ m, a: mix(-0.4, 2.2, f(1)), v: mix(40, 150, f(2)), r: mix(3, 11, f(3) ** 2), s: mix(1.2, 2.6, f(4)) }); }

  function render(state, i) {
    const q = poseOf(state, i);
    uni.ash.value = q.ash; ringMat.uniforms.glow.value = q.flare;
    apply(q);
    q.legs.forEach((l, k) => { const b = boots[k]; b.position.set(HIP + l.x + (k ? -10 : 10) + q.x * 0.25, l.lift + (k ? 7 : 0) + Math.max(0, Math.sin(-l.toe)) * 48, k ? -40 : 30); b.rotation.z = l.toe; b.visible = !(l.sink > 0.5); });
    // pierścień wisi za karkiem i dogania tułów
    const c = bend(865, 330, 0, { ...q, fall: q.fall }, -1);
    ring.position.set(c[0] + q.ring[0] - (q.fall ? 95 * q.fall * 0.4 : 0), G - c[1] + 75 * (1 - 0.7 * q.fall) + q.ring[1], -200);
    ring.rotation.set(0.0, q.yaw * D * 2.2, q.ring[2] * D); ring.scale.setScalar(q.ring[3]);
    const src = bend(960, 430, 0, q, -1);
    drops.forEach((o) => { const t = q.blood * 0.62; o.m.visible = q.blood > 0; const x = src[0] + Math.cos(o.a) * o.v * t, y = G - src[1] + Math.sin(o.a) * o.v * t - 26 * t * t; const s = o.r * (1 - 0.13 * q.blood); o.m.position.set(x, Math.max(2, y), 300); o.m.scale.set(s * o.s, s, 1); o.m.rotation.z = Math.atan2(Math.sin(o.a) * o.v - 52 * t, Math.cos(o.a) * o.v); });
    R.render(scene, cam);
    return R.domElement.toDataURL('image/png');
  }
  return { render, meta: { frames: FRAMES, x0: X0, y1: Y1, ground: Y1, anchor_x: 885 - X0, loop: LOOP } };
}
