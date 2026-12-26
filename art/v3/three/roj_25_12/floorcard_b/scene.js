// Podmalowka winiety "wejscie do lochu" (floorcard_b). Bryly + swiatlo; farbe kladzie paint.py.
import * as THREE from 'three';
const mood = new URLSearchParams(location.search).get('mood') || 'base';
const W = 1680, H = 555;
const M = {
  base: { deep: 0x6fae78, deepI: 55, fog: 0x2a2836, amb: 0x5a5470, key: 0xa9a4c4 },
  green: { deep: 0x6fe07c, deepI: 95, fog: 0x1f3029, amb: 0x47604f, key: 0x9fc4a4 },
  red: { deep: 0xef3a24, deepI: 95, fog: 0x35202a, amb: 0x6a4650, key: 0xc49aa0 },
}[mood];
let seed = 7; const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const S = new THREE.Scene(); S.background = new THREE.Color(M.fog); S.fog = new THREE.Fog(M.fog, 17, 46);
const cam = new THREE.PerspectiveCamera(20.5, W / H, .1, 100); cam.position.set(0, 4.7, 25); cam.lookAt(0, 1.6, 0);
const mat = (c, o = {}) => new THREE.MeshStandardMaterial({ color: c, roughness: .92, metalness: 0, ...o });
const add = (g, m, x, y, z, rx = 0, ry = 0, rz = 0) => {
  const o = new THREE.Mesh(g, m); o.position.set(x, y, z); o.rotation.set(rx, ry, rz);
  o.castShadow = o.receiveShadow = true; S.add(o); return o; };
const stone = () => { const v = .62 + rnd() * .5; return mat(new THREE.Color(.36 * v, .34 * v, .42 * v)); };
const box = (w, h, d, x, y, z, m = stone(), r = [0, 0, 0]) => add(new THREE.BoxGeometry(w, h, d), m, x, y, z, ...r);
const iron = mat(0x23222b, { roughness: .5, metalness: .5 });
const BOT = -2.6, HW = 1.9, SPR = 1.0; // dno schodow, polowa szer. luku, wysokosc oparcia luku
const inArch = (x, y, g = 0) => { x = Math.abs(x); const w = HW + g; if (x > w) return false;
  if (y < SPR) return true; const R = w * 1.45, c = w - R; return (x - c) ** 2 + (y - SPR) ** 2 < R * R; };
// mur z ciosow
for (let r = 0, y = BOT; y < 8; r++) { const h = .55 + rnd() * .12;
  for (let x = -19 + (r % 2) * .5; x < 19;) { const w = .8 + rnd() * .7, cx = x + w / 2, cy = y + h / 2; x += w;
    if (inArch(cx, cy, .62) || inArch(cx - w / 2, cy, .3) || inArch(cx + w / 2, cy, .3)) continue;
    if (Math.abs(cx) > 3.3 && y < -.9) continue;
    box(w - .06, h - .06, 1, cx, cy, -.5 + rnd() * .16); } y += h; }
box(40, 14, .5, 0, 4, -1.4, mat(0x101015)).visible = false;
// klince luku (dwa pierscienie)
for (const s of [-1, 1]) for (const [g, d, z] of [[.02, .62, .32], [.62, .34, .1]]) {
  const w = HW + g + d / 2, R = w * 1.45, c = w - R, end = Math.acos(-c / R), n = 7;
  for (let i = 0; i < n; i++) { const a = end * (i + .5) / n;
    box(d - .04, R * end / n - .05, .8, s * (c + R * Math.cos(a)), SPR + R * Math.sin(a), z, stone(), [0, 0, s * a]); }
  for (let y = BOT; y < SPR; y += .6) box(d - .04, .55, .8, s * w, y + .3, z); }
// zwornik: czaszka z rogami
const bone = mat(0xd8c8cc);
{ const y = 4.35, z = .9; add(new THREE.SphereGeometry(.55, 14, 10), bone, 0, y, z).scale.set(1, 1.05, .7);
  box(.5, .4, .45, 0, y - .55, z, bone);
  for (const s of [-1, 1]) { add(new THREE.SphereGeometry(.13, 8, 8), new THREE.MeshBasicMaterial({ color: 0 }), s * .27, y - .1, z + .32);
    for (let i = 0; i < 30; i++) { const t = i / 29; add(new THREE.SphereGeometry(.17 * (1 - t * .75), 8, 8), bone,
      s * (.45 + .6 * Math.sin(t * 2.0)), y + .12 + t * .75, z - .1); } } }
// tunel w glab: kolejne zebra i schody w dol
for (let i = 0; i < 6; i++) { const z = -1.2 - i * 1.9, dy = -i * .55;
  for (const s of [-1, 1]) { box(.5, 6, 1.7, s * (HW + .25), .4 + dy, z);
    const w = HW, R = w * 1.45, c = w - R, end = Math.acos(-c / R);
    for (let k = 0; k < 5; k++) { const a = end * (k + .5) / 5;
      box(.4, R * end / 5, i % 2 ? .5 : 1.8, s * (c + (R + (i % 2 ? 0 : .2)) * Math.cos(a)), SPR + dy + R * Math.sin(a), z, stone(), [0, 0, s * a]); } }
  for (let k = 0; k < 4; k++) box(HW * 2, .3, .5, 0, BOT - .15 - (i * 4 + k) * .14, z + .7 - k * .48); }
const cv = document.createElement('canvas'); cv.width = cv.height = 256; const cx = cv.getContext('2d');
const gr = cx.createRadialGradient(128, 150, 4, 128, 150, 120); const hex = '#' + M.deep.toString(16);
gr.addColorStop(0, hex); gr.addColorStop(.3, hex); gr.addColorStop(1, '#0d1012'); cx.fillStyle = gr; cx.fillRect(0, 0, 256, 256);
const tx = new THREE.CanvasTexture(cv); tx.colorSpace = THREE.SRGBColorSpace;
add(new THREE.PlaneGeometry(9, 11), new THREE.MeshBasicMaterial({ map: tx, fog: false }), 0, -1.6, -13).castShadow = false;
// postac/krzywa brama w glebi: cien schodow
for (let i = 0; i < 5; i++) box(HW * 2 - .1, .16, .3, 0, -5.4 + i * .5, -12.4 + i * .1, mat(0x16181a));
// schody w dol ku bramie
const N = 9; for (let i = 0; i < N; i++) { const y = -.0 + (BOT) * (i + 1) / N, z = 8 - i * .85;
  for (let k = 0, x = -2.7; k < 4; k++) { const w = 1.35; box(w - .05, .34, .95, x + w / 2, y - .17 + rnd() * .04, z); x += w; } }
for (let z = 9; z < 15; z += 1.2) for (let x = -2.7; x < 2.6; x += 1.35) box(1.3, .4, 1.14, x + .67, -.2 + rnd() * .07, z + .3);
// murki boczne + poziom gruntu
for (const s of [-1, 1]) { for (let z = 8; z > 0; z -= 1.1) { for (let k = 0; k < 5; k++) box(.7, .62, 1.04, s * 3.1, -2.3 + k * .64, z - .4);
    box(.95, .2, 1.08, s * 3.1, .98, z - .4); }
  box(1.1, 2, 1.1, s * 3.1, .8, 8.6); box(1.3, .25, 1.3, s * 3.1, 1.9, 8.6);
  for (let z = 0; z < 11; z += 1.25) for (let x = 3.5; x < 18; x += 1.5) { const j = rnd() * .3;
    box(1.4, .4, 1.15, s * (x + .7 + j), -.2 + rnd() * .07, z + .6); } }
// przypory, okna, proporce
const cloth = mat(0x8c1a24, { side: 2 }), glow = new THREE.MeshBasicMaterial({ color: 0xff3a1e });
for (const s of [-1, 1]) for (const x of [4.7, 8.9, 13.1]) { for (let k = 0; k < 11; k++)
    box(1.05 - k * .02, .72, 1.5 - k * .05, s * x, .3 + k * .74, .5);
  const bx = s * (x + 2.1); const g = new THREE.Shape();
  if (x === 8.9) { // zakratowane okienko z zarem
    box(1.3, 2, .3, bx, 3, .1, mat(0x0a0a0e)); add(new THREE.PlaneGeometry(1.0, 1.7), glow, bx, 3, .27).castShadow = false;
    for (const d of [-.3, 0, .3]) box(.09, 2, .1, bx + d, 3, .36, iron); box(1.3, .09, .1, bx, 3.2, .36, iron);
    const l = new THREE.PointLight(0xff3a20, 6, 6); l.position.set(bx, 2.8, 1.4); S.add(l);
  } else { g.moveTo(-.62, 0); g.lineTo(.62, 0); g.lineTo(.62, -3.3); g.lineTo(.32, -2.9); g.lineTo(0, -3.8); g.lineTo(-.32, -2.9); g.lineTo(-.62, -3.3);
    add(new THREE.ShapeGeometry(g), cloth, bx, 5.1, .5, 0, 0, 0); box(1.7, .12, .12, bx, 5.12, .5, iron); } }
// krata podniesiona, lancuchy
for (let x = -1.6; x <= 1.61; x += .4) { box(.13, 3, .13, x, 4.2 - Math.abs(x) * .15, -.35, iron); add(new THREE.ConeGeometry(.12, .4, 4), iron, x, 2.5 - Math.abs(x) * .15, -.35, Math.PI); }
for (const y of [3, 3.8]) box(3.6, .13, .13, 0, y, -.35, iron);
const chain = (x0, y0, x1, y1, z, sag) => { const n = 26; for (let i = 0; i <= n; i++) { const t = i / n;
  add(new THREE.TorusGeometry(.13, .042, 6, 10), iron, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t - sag * 4 * t * (1 - t), z, 0, i % 2 ? 1.3 : 0, .7); } };
chain(-4.7, 5.6, -.7, 6.6, 1.5, 1.2); chain(4.7, 5.6, .7, 6.6, 1.5, 1.2);
// latarnie na slupkach murku
for (const s of [-1, 1]) { const x = s * 3.1, y = 2.45, z = 8.6; add(new THREE.CylinderGeometry(.22, .22, .5, 6), new THREE.MeshBasicMaterial({ color: 0xff5a30 }), x, y, z);
  add(new THREE.ConeGeometry(.4, .35, 6), iron, x, y + .45, z); add(new THREE.CylinderGeometry(.36, .36, .12, 6), iron, x, y - .32, z);
  for (let a = 0; a < 6; a++) box(.05, .55, .05, x + .3 * Math.cos(a * 1.047), y, z + .3 * Math.sin(a * 1.047), iron);
  const l = new THREE.PointLight(0xff4a28, 5, 6); l.position.set(x, y + .2, z + .8); S.add(l); }
// odczyniacz w kapturze u szczytu schodow (tylem)
{ const c = mat(0x2b2934, { side: 2 }); const p = [[0, 2.9], [.2, 2.78], [.34, 2.5], [.36, 2.25], [.3, 2.08], [.62, 1.8], [.74, 1.2], [.86, .4], [.98, 0]].map((v) => new THREE.Vector2(...v));
  const o = add(new THREE.LatheGeometry(p, 20), c, -.95, -.3, 8.1); o.scale.set(.92, 1.0, .75);
  box(.3, 1.1, .34, -.3, 1.0, 8.15, c, [0, 0, .5]); add(new THREE.CylinderGeometry(.13, .13, .32, 6), new THREE.MeshBasicMaterial({ color: 0x9dffa0 }), .02, .55, 8.4);
  add(new THREE.ConeGeometry(.2, .2, 6), iron, .02, .8, 8.4);
  const l = new THREE.PointLight(0x7fe08a, 9, 6); l.position.set(.35, .6, 8.8); S.add(l); }
{ const r = new THREE.SpotLight(0xb9d0c4, 60, 9, .5, .6); r.position.set(-2.9, 4.6, 4.8); r.target.position.set(-.9, 1.4, 8.2); S.add(r, r.target); }
// skrzynie, beczki, nagrobki po bokach
for (const [x, z, k] of [[-6.4, 6, 0], [-7.5, 5.4, 1], [-6.9, 4, 0], [6.6, 5.2, 1], [7.7, 5.9, 1], [8.8, 4.6, 0], [-11.5, 5, 2], [-13.2, 6, 2], [11.8, 6, 2], [13.6, 4.7, 2], [-9.7, 3.6, 2], [10.6, 3.2, 2]]) {
  const wood = mat(0x3b2f33); if (k === 0) { box(1.2, 1, 1, x, .5, z, wood, [0, rnd() - .5, 0]); box(1.26, .1, 1.06, x, .78, z, iron, [0, 0, 0]); }
  if (k === 1) { add(new THREE.CylinderGeometry(.48, .48, 1.3, 14), wood, x, .65, z); for (const h of [.25, 1.05]) add(new THREE.CylinderGeometry(.52, .52, .1, 14), iron, x, h, z); }
  if (k === 2) { const r = rnd() * .3 - .15; box(1, 1.5, .3, x, .7, z, stone(), [0, r, r]); add(new THREE.CylinderGeometry(.5, .5, .3, 16), stone(), x - r * 1.4, 1.42, z, Math.PI / 2, 0, 0); } }
// swiatla
S.add(new THREE.HemisphereLight(M.key, 0x15131a, .55)); S.add(new THREE.AmbientLight(M.amb, .55));
const k = new THREE.DirectionalLight(M.key, 1.15); k.position.set(-13, 15, 15); k.castShadow = true;
k.shadow.mapSize.set(4096, 4096); Object.assign(k.shadow.camera, { left: -20, right: 20, top: 14, bottom: -12, far: 60 }); k.shadow.bias = -.0006; S.add(k);
for (const [z, y, i] of [[-1.2, -.6, .5], [-6, -1.5, 1], [1.8, -1.6, .3]]) { const l = new THREE.PointLight(M.deep, M.deepI * i, 16); l.position.set(0, y, z); S.add(l); }
const R = new THREE.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); R.setSize(W, H);
R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFSoftShadowMap; R.toneMapping = THREE.ACESFilmicToneMapping; R.toneMappingExposure = 1.25;
document.body.append(R.domElement); R.render(S, cam);
const lit = R.domElement.toDataURL();
S.fog = null; S.background = new THREE.Color(0); S.overrideMaterial = new THREE.MeshNormalMaterial({ side: 2 }); R.toneMapping = THREE.NoToneMapping; R.render(S, cam);
window.out = { lit, norm: R.domElement.toDataURL() }; window.ready = true;
