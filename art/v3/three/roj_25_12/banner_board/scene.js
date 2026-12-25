// Tablica zmian z klapkami. Jednostka = piksel sztuki (2 px ekranu), płótno 450×180, y w dół. Kamera na wprost, orto.
import * as THREE from 'three';
const CW = 450, CH = 180, S = 4;
const IRON = 1, BRASS = 2, FLAP = 3, CLOTH = 4, EMBER = 5, DARK = 6, STEEL = 7, NAME = 8;
const lerp = (a, b, t) => a + (b - a) * t;
let scene, part;
const next = () => ++part;
const LIT = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide, flatShading: true });
function add(geo, mat, p, parent = scene) {
  const m = new THREE.Mesh(geo, LIT); m.castShadow = mat !== EMBER; m.receiveShadow = true;
  m.userData = { mat, p: p || next() }; parent.add(m); return m;
}
function poly(pts, z, d, mat, o = {}) {   // płyta z fazą; pts w układzie ekranu
  const b = o.b ?? 1.2, s = new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, -y)));
  (o.holes || []).forEach(([x, y, r]) => { const h = new THREE.Path(); h.absarc(x, -y, r, 0, Math.PI * 2); s.holes.push(h); });
  const g = new THREE.ExtrudeGeometry(s, { depth: Math.max(d - b, .01), bevelEnabled: b > 0, bevelSize: b, bevelOffset: -b, bevelThickness: b, bevelSegments: 1, curveSegments: 24 });
  g.translate(0, 0, z); return add(g, mat, o.p, o.parent);
}
const rect = (x0, y0, x1, y1, z, d, mat, o = {}) => {
  const c = o.c || 0; const p = c ? [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]] : [[x0, y0], [x1, y0], [x1, y1], [x0, y1]];
  return poly(p, z, d, mat, o);
};
const rivet = (x, y, z, mat = STEEL, r = 1.6) => { const m = add(new THREE.SphereGeometry(r, 10, 8), mat); m.position.set(x, -y, z); return m; };
function gear(x, y, z, r, a) {
  const n = 10, pts = []; for (let i = 0; i < n * 4; i++) { const q = a + (i - .5) / (n * 4) * Math.PI * 2, R = i % 4 < 2 ? r : r - 3; pts.push([x + Math.cos(q) * R, y + Math.sin(q) * R]); }
  const p = next(), holes = [];
  for (let i = 0; i < 5; i++) { const q = a + (i + .5) / 5 * Math.PI * 2; holes.push([x + Math.cos(q) * (r * .52), y + Math.sin(q) * (r * .52), r * .15]); }
  poly(pts, z, 3, BRASS, { p, holes, b: .8 });
  const h = add(new THREE.TorusGeometry(r * .27, 1.2, 8, 24), BRASS); h.position.set(x, -y, z + 3.4);
  const e = add(new THREE.CircleGeometry(r * .24, 20), EMBER); e.position.set(x, -y, z + 3.6);
}
function chain(x, y1) {
  for (let y = y1 - 1, i = 0; y > -8; y -= 5, i++) {
    const m = add(new THREE.TorusGeometry(i % 2 ? 1.7 : 2.9, 1.05, 8, 16), STEEL); m.scale.set(i % 2 ? .45 : 1, 1.35, 1); m.position.set(x, -y, i % 2 ? 1 : 0);
  }
}
// klapka 44×36: górny listek obraca się wokół osi w dół; a w stopniach
function flap(x, y, a, pid) {
  const h = y + 18, leaf = (y0, y1, z, p) => rect(x, y0, x + 44, y1, z, 1.4, FLAP, { b: .9, p });
  rect(x - 1, y - 1, x + 45, y + 37, -5, 1, DARK, { b: 0 });
  leaf(y, h - .4, 0, pid); leaf(h + .6, y + 36, 0, pid + 1);
  if (a > 0 && a < 180) {
    const g = new THREE.Group(); g.position.set(0, -h, 1.6); scene.add(g);
    rect(x, -18, x + 44, -.4, 0, 1.2, FLAP, { b: .7, parent: g, p: pid + 2 }); g.rotation.x = a * Math.PI / 180;
  }
  [[x - 1.4, x + 1.6], [x + 42.4, x + 45.4]].forEach(([p, q]) => rect(p, h - 2.6, q, h + 2.8, 2, 2.4, BRASS, { b: .7 }));
}
function build(s) {
  scene = new THREE.Scene(); part = 20;
  const cx = 225, w = s.w, T = s.top, B = s.bottom, L = cx - w, R = cx + w, oL = L + 40, oR = R - 40, k = s.k;
  const railH = lerp(10, 6, k), botH = lerp(10, 4, k);
  if (T > 3) { chain(95, T); chain(355, T); }
  rect(oL - 4, T + 2, oR + 4, B - 2, -9, 1, DARK, { b: 0 });
  // szczyt: ostry łuk z rogami, chowa się za szyną
  if (s.crest > 0) {
    const d = (1 - s.crest) * 34 + T - 24, lim = T + 7;
    [-1, 1].forEach((q) => {
      const c = new THREE.CatmullRomCurve3([[36, 27], [50, 25], [60, 17], [62, 7], [57, 1]].map(([x, y]) => new THREE.Vector3(cx + q * x, -y - d, -1))), n = 24, p = next();
      for (let i = 0; i < n; i++) { if (-c.getPoint(i / n).y > lim - 5) continue; const m = add(new THREE.SphereGeometry(lerp(5.4, .9, i / n), 12, 8), STEEL, p); m.position.copy(c.getPoint(i / n)); }
    });
    poly([[183, 36 + d], [183, 22 + d], [193, 8 + d], [208, 1 + d], [242, 1 + d], [257, 8 + d], [267, 22 + d], [267, 36 + d]].map(([x, y]) => [x, Math.min(y, lim + (y > 30 + d ? 1 : 0))]), 0, 4, IRON, { b: 2 });
  }
  // szyny
  rect(oL - 3, T, oR + 3, T + railH, 2, 6, IRON, { b: 1.6 });
  rect(oL - 3, B - botH, oR + 3, B, 2, 6, IRON, { b: 1.4 });
  for (let i = 0; i < 7; i++) { const x = 75.5 + i * 50 - .5; if (x > oL + 1 && x < oR - 1) { rivet(x, T + railH / 2, 8, STEEL, lerp(2, 1.5, k)); rivet(x, B - botH / 2, 8, STEEL, lerp(2, 1.2, k)); } }
  // sześć klapek (w dużym schowane za płytą z nazwą)
  if (s.lid > 0) for (let i = 0; i < 6; i++) flap(78 + 50 * i, T + lerp(7, 6, k), s.flaps[i], 10);
  // płyta z nazwą: dolna połowa składa się na górną, potem całość wchodzi pod szynę
  if (s.lid < 88) {
    const y0 = s.nameTop, h = 54, g = new THREE.Group(); g.position.set(0, -y0, 9); g.rotation.x = -s.lid * Math.PI / 180; scene.add(g);
    rect(oL + 2, 0, oR - 2, h - .5, 0, 2, NAME, { parent: g, b: 1.4, p: 14 });
    const l = new THREE.Group(); l.position.set(0, -h, 2.2); l.rotation.x = -s.low * Math.PI / 180; g.add(l);
    rect(oL + 2, .6, oR - 2, h, -2.2, 2, NAME, { parent: l, b: 1.4, p: 15 });
    for (const x of [oL + 7, oR - 7]) { const m = rivet(x, 7, 2.4, BRASS, 1.8); g.add(m); const n = rivet(x, h - 7, 0, BRASS, 1.8); l.add(n); }
    [[oL + 1, oL + 8], [oR - 8, oR - 1]].forEach(([p, q]) => rect(p, h - 5, q, h + 5, 1.6, 4, BRASS, { b: 1, parent: g }));
  }
  // słupy ze szklaną rurą żaru wsuwają się w skrzynie przekładni
  for (const [x, sgn] of [[L, 1], [R - 40, -1]]) {
    const by = T + 46;
    if (B - by > 3) {
      rect(x + 5, by - 4, x + 35, B, 0, 6, IRON, { b: 1.6 });
      if (B - by > 34) {
        const y0 = by + 9, y1 = B - 15;
        rect(x + 11, y0 - 4, x + 29, y1 + 4, 6, 2, STEEL, { b: 1 });
        const e = add(new THREE.CylinderGeometry(5, 5, y1 - y0, 20), EMBER); e.position.set(x + 20, -(y0 + y1) / 2, 7.6);
        for (const y of [y0 - 1, y1 + 1, (y0 + y1) / 2]) rect(x + 12, y - 2, x + 28, y + 2, 10, 4, BRASS, { b: .9 });
      }
      rect(x + 1, B - 9, x + 39, B + 1, 6, 4, IRON, { b: 1.4, c: 2 });
      rivet(x + 6, B - 4, 10); rivet(x + 34, B - 4, 10);
    }
    rect(x, T, x + 40, by, 0, 10, IRON, { b: 2, c: 4 });
    const disc = add(new THREE.CircleGeometry(16.5, 40), DARK); disc.position.set(x + 20, -(T + 23), 10.3); disc.castShadow = false;
    const lip = add(new THREE.TorusGeometry(16.8, 1.3, 8, 40), IRON); lip.position.set(x + 20, -(T + 23), 10.4);
    gear(x + 20, T + 23, 10.8, 15, s.gear * sgn + .16);
    for (const [a, b] of [[5.5, 5.5], [34.5, 5.5], [5.5, 40.5], [34.5, 40.5]]) rivet(x + a, T + b, 10, STEEL, 1.7);
  }
  // okienko numeru piętra: z szczytu zjeżdża po szynie na lewą skrzynię
  const nx = lerp(225, L + 20, s.num), ny = lerp(T - 3, T + 23, s.num), nw = lerp(27, 16, s.num), nh = lerp(17, 16, s.num), nz = (s.lid > 0 || s.low > 90) && s.lid < 90 ? 118 : 16, from = scene.children.length;
  rect(nx - nw, ny - nh, nx + nw, ny + nh, nz, 3, BRASS, { b: 1.4, c: 3 });
  rect(nx - nw + 3, ny - nh + 3, nx + nw - 3, ny - .4, nz + 3, .8, NAME, { b: .6, p: 16 }); rect(nx - nw + 3, ny + .6, nx + nw - 3, ny + nh - 3, nz + 3, .8, NAME, { b: .6, p: 17 });
  if (nz > 100) scene.children.slice(from).forEach((m) => { m.castShadow = false; });
  // proporczyki pod dolną szyną zwijają się
  if (s.pen > 0) for (const x of [104, 346]) {
    const y = B + 1, l = 21 * s.pen; rect(x - 12, y - 3, x + 12, y, 6, 3, STEEL, { b: .8 });
    poly([[x - 9, y], [x + 9, y], [x + 9, y + l], [x + 4, y + l * .72], [x, y + l], [x - 4, y + l * .72], [x - 9, y + l * .92]], 4, 1, CLOTH, { b: .3 });
  }
}
const R = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
R.setSize(CW * S, CH * S, false); R.outputColorSpace = THREE.LinearSRGBColorSpace; R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap; R.setClearColor(0, 0);
const cam = new THREE.OrthographicCamera(0, CW, 0, -CH, 1, 400); cam.position.z = 200;
const wearMat = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: 'varying vec3 p;void main(){p=position;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}',
  fragmentShader: `varying vec3 p; float h(vec2 v){return fract(sin(dot(v,vec2(127.1,311.7)))*43758.5453);}
  float n(vec2 v){vec2 i=floor(v),f=fract(v);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y);}
  void main(){float v=.45*n(p.xy/9.)+.3*n(p.xy/3.+7.)+.1*h(floor(p.xy))+.15*n(p.xy*vec2(.5,.06)+3.);gl_FragColor=vec4(v,v,v,1.);}` });
export function render(s) {
  build(s);
  const sun = new THREE.DirectionalLight(0xffffff, 2.5); sun.position.set(225 - 85, -90 + 130, 190); sun.target.position.set(225, -90, 0);
  Object.assign(sun.shadow.camera, { left: -260, right: 260, top: 160, bottom: -160, near: 1, far: 500 }); sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.0015; sun.shadow.normalBias = .3;
  scene.add(sun, sun.target, new THREE.AmbientLight(0xffffff, .75));
  const out = {}, shot = (n) => { R.render(scene, cam); out[n] = R.domElement.toDataURL('image/png'); };
  shot('lit');
  scene.traverse((m) => { if (m.isMesh) m.material = wearMat; }); shot('wear');
  scene.traverse((m) => { if (m.isMesh) { const u = m.userData; m.material = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: 'varying float z;void main(){vec4 w=modelMatrix*vec4(position,1.);z=w.z;gl_Position=projectionMatrix*viewMatrix*w;}',
    fragmentShader: `varying float z;void main(){gl_FragColor=vec4(${(u.p / 255).toFixed(6)},${(u.mat / 255).toFixed(6)},clamp((z+20.)/200.,0.,1.),1.);}` }); } }); shot('id');
  return out;
}
const Z = [0, 0, 0, 0, 0, 0], big = { w: 211, top: 24, bottom: 156, k: 0, crest: 1, lid: 0, low: 0, nameTop: 37, num: 0, pen: 1, gear: 0, flaps: Z };
const small = { w: 189, top: 1, bottom: 47, k: 1, crest: 0, lid: 90, low: 180, nameTop: 8, num: 1, pen: 0, gear: 0, flaps: Z };
const G = Math.PI / 5;
export const states = {
  m0: big,
  m1: { ...big, low: 38, top: 25, nameTop: 38, bottom: 157, gear: G * .4, pen: .9 },
  m2: { ...big, low: 108, top: 24, bottom: 146, gear: G * .9, pen: .6, crest: .85, num: .04 },
  m3: { ...big, w: 208, low: 166, top: 21, nameTop: 33, bottom: 117, k: .25, gear: G * 1.5, pen: .3, crest: .1, num: .2 },
  m4: { ...big, w: 202, low: 180, lid: 48, top: 15, nameTop: 25, bottom: 88, k: .55, gear: G * 2.1, pen: 0, crest: 0, num: .52, flaps: [70, 40, 0, 0, 0, 0] },
  m5: { ...big, w: 194, low: 180, lid: 78, top: 6, nameTop: 14, bottom: 60, k: .8, gear: G * 2.6, pen: 0, crest: 0, num: .84, flaps: [150, 115, 75, 40, 15, 0] },
  m6: { ...small, w: 189, top: 3, bottom: 49, gear: G * 2.9, flaps: [0, 0, 160, 125, 80, 45] },
  m7: small,
};
[28, 62, 104, 146].forEach((a, i) => { states['f' + (i + 1)] = { ...small, flaps: [0, 0, a, 0, 0, 0] }; });
