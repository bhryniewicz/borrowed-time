// Piętno (mark) – zaklęcie automatu bitewnego. 1 jednostka = 1 komórka (2 px w grze), render K px na komórkę.
// Wynik to dane: R = światło albo żar, G = część (id/16), B = rozgrzanie. Barwy nadaje pack.py.
// Dwie warstwy klatki: 's' bryły, 'h' poświata (R = siła, ditherowana w pack.py).
import * as THREE from 'three';

const K = 8, TAU = Math.PI * 2;
const SIZE = { cast: [64, 80], fly: [56, 56], hit: [96, 96], over: [48, 56] };
const UP = { cast: 8, over: 4 }; // kadr przesunięty w górę (miejsce na poświatę)
export const KINDS = { cast: 12, fly: 8, hit: 12, over: 14 };
const RED = 1, PLATE = 2, MARK = 3, IRON = 4, HOT = 5, ASH = 6;
const rnd = (i, k = 0) => { const v = Math.sin(i * 12.9898 + k * 78.233) * 43758.5453; return v - Math.floor(v); };
const at = (a, f) => a[Math.min(f, a.length - 1)];

const vert = `varying vec3 vN, vW; varying vec2 vUv; void main(){ vUv=uv; vN=mat3(modelMatrix)*normal; vec4 w=modelMatrix*vec4(position,1.); vW=w.xyz; gl_Position=projectionMatrix*viewMatrix*w; }`;
const frag = `uniform float id, val, heat, clipY; varying vec3 vN, vW;
void main(){ if(vW.y<clipY) discard; vec3 n=normalize(vN); if(!gl_FrontFacing) n=-n;
 float l=clamp(.2+.85*dot(n,normalize(vec3(-.55,.65,.52))),0.,1.); gl_FragColor=vec4(val<0.?l:val, id/16., (heat+2.)/3., 1.); }`; // heat -2..1
const mat = (id, val = -1, heat = 0, clipY = -1e3) => new THREE.ShaderMaterial({ vertexShader: vert, fragmentShader: frag, side: THREE.DoubleSide,
  uniforms: { id: { value: id }, val: { value: val }, heat: { value: heat }, clipY: { value: clipY } } });
const M = (g, id, v = -1, h = 0, c = -1e3) => new THREE.Mesh(g, mat(id, v, h, c));
const ringG = (a, b) => new THREE.RingGeometry(a, b, 72);
const ext = (s, d, b) => new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: b, bevelThickness: b, bevelSegments: 2, curveSegments: 20 });

// znak Piętna: czerwona obręcz, cztery zęby do środka, kościany krzyż X i nacięcie na obwodzie (widać obrót)
function sign(R, heat = 0) {
  const g = new THREE.Group(), add = (geo, id, v = -1) => { const m = M(geo, id, v, heat); g.add(m); return m; };
  const hot = Math.max(heat, 0);
  add(new THREE.TorusGeometry(R * .8, R * .2, 10, 56), RED);
  add(new THREE.CylinderGeometry(R * .74, R * .74, R * .12, 40).rotateX(Math.PI / 2).translate(0, 0, -R * .08), PLATE, hot * .9);
  for (let i = 0; i < 4; i++) add(new THREE.BoxGeometry(R * .3, R * .26, R * .22).translate(0, R * .56, R * .06).rotateZ(i * TAU / 4), RED);
  for (const a of [TAU / 8, -TAU / 8]) add(new THREE.BoxGeometry(R * .17, R * 1.08, R * .16).rotateZ(a).translate(0, 0, R * .2), MARK, heat < -1 ? .1 : heat < 0 ? .3 : .5 + hot * .5);
  add(new THREE.BoxGeometry(R * .26, R * .3, R * .5).translate(0, R * .98, 0), RED); // nadlew laku
  return g;
}
const halo = (r, s, x = 0, y = 0, sy = 1) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(r * 2, r * 2 * sy), new THREE.ShaderMaterial({ vertexShader: vert,
  fragmentShader: `uniform float s; varying vec2 vUv; void main(){ float d=length(vUv-.5)*2.; if(d>1.) discard; gl_FragColor=vec4(s*(1.-d*d), 0., 0., 1.); }`, uniforms: { s: { value: s } } })); m.position.set(x, y, 0); return m; };
// odprysk żaru: podłużna drzazga wzdłuż lotu
function shard(root, x, y, z, vx, vy, len, w, id, v) {
  const m = M(new THREE.OctahedronGeometry(1).scale(len, w, w), id, v); m.position.set(x, y, z); m.rotation.z = Math.atan2(vy, vx); root.add(m); }

const build = {
  // wnęka: pieczęć żarzy się, od dołu wjeżdża stalowy stempel, dźwiga ją i wybija; klatka 6 = odlot
  cast(root, glow, f) {
    const heat = [-1.9, -1.1, -.2, .5, .8, 1, 1][f], y = [0, 0, 0, 0, 4, 10, 15][f];
    const top = at([-17, -14, -11, -9.5, -5.5, .5, 5.5, 6.5, 2, -5, -13, -19], f), C = -24;
    const st = new THREE.Group(), add = (g, v = -1) => st.add(M(g, IRON, v, 0, C));
    add(new THREE.CylinderGeometry(8, 8.6, 3, 8).rotateY(.39).translate(0, -1.5, 0)); add(new THREE.CylinderGeometry(6, 4, 2.6, 8).rotateY(.39).translate(0, -4.2, 0));
    add(new THREE.CylinderGeometry(2.7, 2.7, 40, 12).translate(0, -25, 0));
    for (let i = 0; i < 4; i++) add(new THREE.CylinderGeometry(3.8, 3.8, 1.3, 12).translate(0, -11 - i * 5, 0));
    st.position.y = top; root.add(st);
    if (f < 7) { const s = sign(at([9, 9, 9, 9, 9, 9.5, 11], f), heat); s.position.set(0, y, 6); root.add(s); if (f) glow.add(halo(12 + f * 3, .15 + f * .17, 0, y)); }
    if (f >= 2 && f <= 5) for (let i = 0; i < 6; i++) { const a = Math.PI * (.05 + .9 * (i + .5) / 6), d = 9 + 4 * rnd(i, f), h = top + 1; // iskry spod styku
      const s = i % 2 ? 1 : -1; shard(root, s * (6 + 5 * rnd(i, f)), h + 3 * rnd(i, f + 9), 9, s, rnd(i, f + 9) - .3, 1.8, .7, HOT, .95 - .3 * rnd(i, f + 3)); }
    if (f === 6 || f === 7) { // wybicie: promienie i krótka smuga w stronę planszy (w lewo-górę)
      const n = 9; for (let i = 0; i < n; i++) { const a = i / n * TAU + .3, L = f === 6 ? 6 + 5 * rnd(i, 2) : 4, r = f === 6 ? 14 : 19; shard(root, Math.cos(a) * r, 15 + Math.sin(a) * r * .75, 2, Math.cos(a), Math.sin(a) * .75, L * .55, f === 6 ? 1.1 : .8, HOT, f === 6 ? .95 : .6); }
      if (f === 7) { for (let i = 0; i < 6; i++) shard(root, -7 - i * 3.6, 17 + i * 2 + (i % 3 - 1) * 2.6, 4, -.88, .47, 5 - i * .4, 1.3 - i * .12, HOT, .95 - i * .12); }
      glow.add(halo(f === 6 ? 32 : 24, f === 6 ? 1 : .7, 0, 13)); }
    if (f >= 7) { const t = (f - 6) / 5; for (let i = 0; i < 9; i++) { const x = (rnd(i, 1) - .5) * 26 * (.5 + t * .6), yy = 14 + 9 * rnd(i, 2) - t * t * (26 + 14 * rnd(i, 3)); shard(root, x, yy, 8, .2, -1, 1.3 * (1.1 - t * .6), .75 * (1.1 - t * .5), t > .75 ? ASH : HOT, .85 - t * .7); }
      if (f > 7) glow.add(halo(20 - f, .75 - t * .6, 0, 6 - t * 14)); }
  },
  // lot: znak kręci się skokami po 45°, smuga żaru ciągnie się w prawo-dół (skąd przyleciał)
  fly(root, glow, f) {
    const cx = -9, cy = 5, dx = .88, dy = -.47, s = sign(11, .55); s.position.set(cx, cy, 8); s.rotation.set(-.12, .18, 0); s.rotation.order = 'YXZ'; s.rotation.z = -f * TAU / 8; root.add(s);
    glow.add(halo(18, .8, cx, cy)); glow.add(halo(13, .6, cx + dx * 14, cy + dy * 14));
    for (const [o, L, w, v] of [[0, 13, 2.1, .55], [3.4, 10.5, 2.1, .6], [-3.4, 9.5, 2.1, .6], [7, 7.5, 1.6, .35], [-7, 8.5, 1.6, .35]]) { const l = L * (1 + .22 * Math.sin(f * TAU / 4 + o * 1.9)); shard(root, cx + dx * (6 + l) - dy * o, cy + dy * (6 + l) + dx * o, 0, dx, dy, l, w, HOT, v); if (!o) shard(root, cx + dx * (6 + l * .7), cy + dy * (6 + l * .7), 4, dx, dy, l * .8, 1.15, HOT, .85); }
    for (let i = 0; i < 9; i++) { const p = (rnd(i, 1) + f / 8) % 1, o = (rnd(i, 2) - .5) * (14 + 8 * p), d = 10 + p * 28; shard(root, cx + dx * d - dy * o, cy + dy * d + dx * o, 3, dx, dy, 1.9 * (1 - p * .6), .95 * (1 - p * .4), HOT, .95 - p * .7); }
  },
  // plansza: klatka 0 dolot, 1 = uderzenie w pierś, dalej pierścień, odpryski, stygnięcie
  hit(root, glow, f) {
    const s = sign(at([21, 15, 14, 13, 13, 13, 13, 13, 13, 13, 12.5, 12], f), at([.5, 1, 1, .8, .6, .45, .3, .2, .1, 0, 0, 0], f));
    s.position.set(f ? 0 : 7, f ? 0 : -4, 10); s.rotation.set(f ? 0 : -.35, f ? 0 : .45, f ? 0 : -TAU / 8); if (f === 1) s.scale.set(1.18, 1.18, .4); root.add(s);
    if (!f) { for (let i = 0; i < 5; i++) { const o = (i - 2) * 7; shard(root, 7 + .88 * 24 + .47 * o, -4 - .47 * 24 + .88 * o, 0, .88, -.47, 9 + 4 * rnd(i), 1.2, HOT, .6); } glow.add(halo(28, .6, 7, -4)); return; }
    const r = [0, 21, 31, 38, 43, 46, 47][f], w = [0, 5, 4.2, 3, 2, 1.2, .8][f];
    if (f <= 6) { const g = ringG(r - w, r).scale(1, .94, 1); if (f < 4) root.add(M(g, HOT, [0, 1, .85, .68][f]));
      else for (let i = 0; i < 16; i++) { const L = TAU / 16 * [0, 0, 0, 0, .86, .6, .32][f]; root.add(M(new THREE.RingGeometry(r - w * 1.5, r, 10, 1, i * TAU / 16 + rnd(i, 11) * .16, L * (.7 + .5 * rnd(i, 12))).scale(1, .94, 1), HOT, [.55, .4, .3][f - 4])); } }
    if (f >= 2 && f <= 4) root.add(M(ringG([0, 0, 21, 28, 34][f], [0, 0, 23, 29.4, 35][f]).scale(1, .94, 1), HOT, [0, 0, .6, .45, .3][f]));
    if (f <= 3) for (let i = 0; i < 12; i++) { const q = rnd(i, 21), a = i / 12 * TAU + .13 + (rnd(i, 20) - .5) * .5, L = [0, 6 + 15 * q * q, 5 + 11 * q * q, 3 + 5 * q][f], d = [0, 17, 23, 31][f] + L + 3 * rnd(i, 22); shard(root, Math.cos(a) * d, Math.sin(a) * d, -2, Math.cos(a), Math.sin(a), L, [0, 1.2 + 1.5 * rnd(i, 23), 1.3, .8][f], HOT, [0, q > .6 ? .88 : .66, .62, .4][f]); }
    if (f >= 2 && f <= 8) for (let i = 0; i < 8; i++) { const a = i / 8 * TAU + .39 + (rnd(i, 7) - .5) * .4, L = 4 + 4 * rnd(i, 8); shard(root, Math.cos(a) * (13 + L * .7), Math.sin(a) * (13 + L * .7), 4, Math.cos(a), Math.sin(a), L * (1 - (f - 2) * .07), 1.25 - f * .08, HOT, .85 - (f - 2) * .1); } // wypalone rysy
    const t = f / 11; // odpryski żaru (4 stalowe): łuk i stygnięcie do popiołu
    for (let i = 0; i < 20; i++) { const a = rnd(i, 5) * TAU, v = 34 + 30 * rnd(i, 6), e = 1 - Math.pow(1 - t, 2.2), x = Math.cos(a) * (13 + v * e * .75), y = Math.sin(a) * (13 + v * e * .62) + 10 * t - 46 * t * t;
      const vx = Math.cos(a) * v * (1 - t), vy = Math.sin(a) * v * (1 - t) - 80 * t, k = 1.25 * (1 - t * .55); if (t > .5 + .5 * rnd(i, 9)) continue;
      const steel = i % 5 === 0; shard(root, x, y, 12, vx, vy, (steel ? 2.4 : 3.2) * k, (steel ? 1.7 : 1.35) * k, steel ? IRON : t > .72 ? ASH : HOT, steel ? -1 : 1 - t * 1.05); }
    glow.add(halo([0, 46, 40, 34, 29, 26, 24, 22, 20, 18, 16, 14][f], [0, 1, .85, .7, .6, .5, .42, .35, .28, .2, .13, .07][f]));
  },
  // znak nad głową: wskakuje obrotem, dwa razy tętni, gaśnie w iskry (ok. 1 s); stalowy grot wskazuje cel
  over(root, glow, f) {
    const n = 14, R = at([5, 11.5, 10, 10, 10.6, 10, 10, 10, 10.6, 10, 10, 9.8, 9.4, 8.6], f), y = at([-2, 6, 5, 4, 4, 4, 4, 4, 4, 4, 4, 5, 6, 7], f), heat = at([1, .9, .5, .2, .6, .25, .1, .1, .6, .2, .1, 0, 0, 0], f);
    const s = sign(R, heat); s.position.set(0, y, 6); s.rotation.z = [-TAU / 4, -TAU / 8][f] || 0; root.add(s);
    const p = new THREE.Group(); p.add(M(new THREE.CylinderGeometry(2.6, 2.6, 3, 8).translate(0, -R - 1, 0), IRON), M(new THREE.ConeGeometry(4, 8, 4).rotateX(Math.PI).translate(0, -R - 6, 0), IRON)); p.position.set(0, y, 2); if (f) root.add(p);
    const pu = { 1: [15, 1.8, .8], 2: [19, 1.1, .45], 4: [14.5, 1.5, .7], 5: [18, 1, .4], 8: [14.5, 1.4, .65], 9: [18, .9, .35] }[f];
    if (pu) root.add(M(ringG(pu[0] - pu[1], pu[0]).translate(0, y, 0), HOT, pu[2]));
    glow.add(halo(R + 9, .25 + heat * .55 - (f > 10 ? (f - 10) * .08 : 0), 0, y));
    if (f >= 9) { const t = (f - 8) / 5; for (let i = 0; i < 9; i++) { const a = i / 9 * TAU, r = 8 + 9 * t * (.6 + rnd(i, 2)); shard(root, Math.cos(a) * r, y + Math.sin(a) * r + t * 5, 12, .3, 1, 1.5 * (1.1 - t * .6), .8 * (1.1 - t * .5), t > .7 ? ASH : HOT, .9 - t * .7); } }
  },
};

export async function make() {
  const cv = document.createElement('canvas'), r = new THREE.WebGLRenderer({ canvas: cv, alpha: true, antialias: false, preserveDrawingBuffer: true });
  r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace;
  return { kinds: KINDS, render(kind, f, layer) {
    const [w, h] = SIZE[kind], scene = new THREE.Scene(), glow = new THREE.Scene(); r.setSize(w * K, h * K, false);
    const cam = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2 + (UP[kind] || 0), -h / 2 + (UP[kind] || 0), 1, 600), p = kind === 'cast' ? .22 : 0;
    cam.position.set(0, 300 * Math.sin(p), 300 * Math.cos(p)); cam.lookAt(0, 0, 0);
    build[kind](scene, glow, f); r.render(layer === 'h' ? glow : scene, cam); const u = cv.toDataURL('image/png');
    for (const s of [scene, glow]) s.traverse((m) => { m.geometry?.dispose(); m.material?.dispose?.(); }); return u;
  } };
}
