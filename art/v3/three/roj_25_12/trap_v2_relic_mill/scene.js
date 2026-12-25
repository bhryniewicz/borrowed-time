// Młyn Relikwii v2 (pod 120 px): mało dużych brył. 1 komórka = 1 px na ekranie w grze. y w górę, +z do widza.
import * as THREE from 'three';
const N = 120, S = 6, TAU = Math.PI * 2;
let parts = {}, next = 1, pairs = [];
const lit = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
const idMat = (id) => new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { id: { value: id / 255 } },
  vertexShader: 'void main(){ gl_Position = projectionMatrix * modelViewMatrix * vec4(position,1.); }',
  fragmentShader: 'uniform float id; void main(){ float d = gl_FragCoord.z * 255.; gl_FragColor = vec4(id, floor(d)/255., fract(d), 1.); }' });
function add(to, geo, mat, x = 0, y = 0, z = 0, id = 0) {
  if (!id) { id = next++; parts[id] = mat; }
  const m = new THREE.Mesh(geo, lit); m.castShadow = m.receiveShadow = true; m.position.set(x, y, z);
  pairs.push([m, idMat(id)]); to.add(m); m.pid = id; return m;
}
const box = (w, h, d) => new THREE.BoxGeometry(w, h, d);
const cyl = (r, h, n = 24, r2 = r) => new THREE.CylinderGeometry(r2, r, h, n);
const disc = (r, h, n = 24) => cyl(r, h, n).rotateX(Math.PI / 2);
function gear(r, teeth, d, hole, spokes, h) {
  const s = new THREE.Shape();
  for (let i = 0; i < teeth; i++) for (const [t, q] of [[-.3, r - h], [-.2, r], [.2, r], [.3, r - h]]) {
    const a = (i + t) / teeth * TAU; s[i || t > -.3 ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q);
  }
  for (let i = 0; i < spokes; i++) {
    const a0 = (i + .2) / spokes * TAU, a1 = (i + .8) / spokes * TAU, p = new THREE.Path();
    p.absarc(0, 0, r - h - 3, a0, a1, false); p.absarc(0, 0, hole + 1, a1, a0, true); p.closePath(); s.holes.push(p);
  }
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 6 }).translate(0, 0, -d / 2);
}
// Praca: żarno 6 klamer, 15° na klatkę (1/4 podziałki, 120° na pętlę); koło 10 zębów / 5 szprych, 9° na klatkę (1/4 zęba, 72° na pętlę).
// Klatka 0 pracy = klatka 0 spoczynku; kamień się unosi i siada w klatce 5.
const DEG = Math.PI / 180;
export function pose(tape, k) {
  if (tape === 'idle') {
    const a = k / 6 * TAU, s = (1 - Math.cos(a)) / 2;
    return { run: 0, lift: 0, big: s * 5 * DEG, needle: .75 - s * .45, drop: 0, sway: Math.sin(a), flow: 0 };
  }
  return { run: k * 15 * DEG, lift: [0, 1, 2.6, 4.4, 5.6, 0, 1, 0][k], big: -k * 9 * DEG, needle: [.75, .3, -.2, -.7, -1.1, -1.5, -.6, .2][k],
    drop: [0, 0, 0, 0, -.6, 2.4, 1, 0][k], sway: 1.4 * Math.sin(k / 8 * TAU), flow: [0, 0, 0, 0, 0, 1.5, 2.5, 1.2][k] };
}
const MOVE = { idle: ['big', 'cloth', 'needle'], work: ['run', 'big', 'cloth', 'needle', 'load', 'flow'] };
function build(P) {
  const g = new THREE.Group(), mv = (n, ...ms) => ms.forEach((m) => m.traverse((q) => { q.mv = n; }));
  const TOP = 78, bend = (m) => {
    const p = m.geometry.attributes.position;
    for (let i = 0; i < p.count; i++) { const h = Math.max(0, (TOP - 1 - (p.getY(i) + m.position.y)) / 38); p.setX(i, p.getX(i) + P.sway * 3.2 * h * Math.sqrt(h)); p.setY(i, p.getY(i) + Math.abs(P.sway) * .8 * h); }
    mv('cloth', m);
  };
  // cokół z czterech dużych ciosów, dwie grube nogi, blat
  for (let i = 0; i < 4; i++) add(g, box(23.4, 8, 46), 'stone_d', -35.4 + i * 23.6, 4, 0);
  for (const x of [-23, 24]) add(g, box(10, 24, 26), 'iron', x, 20, -2);
  add(g, box(60, 5.5, 40), 'iron_l', 0, 33, 0);
  // palenisko: duże okno z żarem i jeden słupek kraty
  add(g, box(20, 21, 12), 'iron', -32, 18.5, 16); add(g, box(23, 3.4, 14), 'iron_l', -32, 30, 16);
  add(g, box(13, 13, .8), 'ember', -32, 18, 22.2); add(g, box(2.2, 13, 1), 'groove', -32, 18, 23);
  // żarna: gruba szczelina żaru, sześć mosiężnych klamer niesie obrót
  add(g, cyl(30, 8.5, 40), 'stone', 0, 40, 0);
  add(g, cyl(27.6, 13, 40), 'glow', 0, 49, 0);
  const run = new THREE.Group(); run.position.y = 48.2 + P.lift; run.rotation.y = P.run; g.add(run);
  add(run, cyl(30, 12, 40), 'stone_l', 0, 6, 0);
  add(run, new THREE.CylinderGeometry(30.5, 30.5, 2.6, 40, 1, true), 'iron_l', 0, 1.3, 0);   // żelazna obręcz nad żarem
  for (let i = 0; i < 6; i++) {
    const a = (i + .32) / 6 * TAU, id = next++; parts[id] = 'brass';
    add(run, box(3, 11.8, 4.6), '', Math.cos(a) * 29.6, 6.6, Math.sin(a) * 29.6, id).rotation.y = -a;
    add(run, box(9, 1.4, 4.6), '', Math.cos(a) * 26.4, 12.2, Math.sin(a) * 26.4, id).rotation.y = -a;
    const b = a + TAU / 12, gv = next++; parts[gv] = 'groove';                   // gruba bruzda między klamrami: wierzch i bok
    add(run, box(17, .8, 3), '', Math.cos(b) * 21.8, 12.1, Math.sin(b) * 21.8, gv).rotation.y = -b;
    add(run, box(1, 5, 3), '', Math.cos(b) * 29.9, 9.6, Math.sin(b) * 29.9, gv).rotation.y = -b;
  }
  add(run, cyl(10, 4, 20, 8.5), 'iron_l', 0, 14, 0); add(run, cyl(5.4, 16, 14), 'brass', 0, 22, 0); mv('run', run);
  // struga proszku i skrzynia ze znakiem
  add(g, box(12, 4, 8), 'iron_l', 5, 32.6, 23);
  add(g, box(4.6 + P.flow, 16, 2), 'stream', 5, 24, 27).mv = 'flow';
  const cr = new THREE.Group(); cr.position.set(5, 6, 28); g.add(cr);
  add(cr, box(33, 12, 18), 'wood', 0, 6, 0); add(cr, box(35, 2.6, 20), 'iron_l', 0, 11.6, 0);
  add(cr, box(7.4, 2.4, 1.6), 'mark', 0, 7.2, 9.2); add(cr, box(2.4, 10, 1.6), 'mark', 0, 5, 9.2);
  add(cr, new THREE.SphereGeometry(1, 20, 10, 0, TAU, 0, Math.PI / 2).scale(14, 6.5, 8), 'powder', 0, 12.6, 0);
  // rama
  for (const x of [-36, 36]) {
    add(g, box(8, 74, 9), 'iron', x, 45, -4); add(g, box(12, 5, 13), 'iron_l', x, 84, -4); add(g, cyl(5.4, 8, 4, .4), 'iron_l', x, 90, -4);
  }
  add(g, box(84, 7.5, 7), 'iron_l', 0, 76, 4);
  // emaliowany lej: firmowa czerwień
  const hop = new THREE.Group(); hop.position.set(0, 0, 0); g.add(hop);
  add(hop, new THREE.CylinderGeometry(25, 13, 17, 4, 1, true).rotateY(Math.PI / 4).scale(1.08, 1, .84), 'enamel', 0, 88, 0);
  for (const [w, d, x, z] of [[42, 3, 0, 15], [42, 3, 0, -15], [3, 31, 19.5, 0], [3, 31, -19.5, 0]]) add(hop, box(w, 4, d), 'iron_l', x, 97, z);
  { const q = add(hop, box(6.6, 6.6, 1.4), 'brass', 0, 88.6, 14.4); q.rotation.set(.38, 0, Math.PI / 4); }   // mosiężny romb; krzyż na czerwieni czytał się jak apteczka
  // wsad: jedna gruba kość, sól, kępa ziół
  const y0 = 96.5 + P.drop, n0 = hop.children.length;
  const dome = (r, h) => new THREE.SphereGeometry(1, 14, 8, 0, TAU, 0, Math.PI / 2).scale(r, h, r);
  add(hop, dome(11, 6), 'salt', -5, y0, 2); 
  const herb = next++; parts[herb] = 'herb';
  for (let i = 0; i < 5; i++) add(hop, new THREE.ConeGeometry(3, 12 + (i % 2) * 4, 5), '', 6 + i * 2.6, y0 + 6, -2 + (i % 2) * 5, herb).rotation.z = .45 - i * .3;
  const bone = add(hop, cyl(2, 15, 10), 'bone', -8, y0 + 8, 2); bone.rotation.z = .5;
  for (const [x, y] of [[-14.2, 14.2], [-9.8, 16.6]]) add(hop, new THREE.SphereGeometry(3, 12, 8), 'bone', x, y0 + y, 2, bone.pid);
  mv('load', ...hop.children.slice(n0));
  // koło napędowe z czerwoną piastą
  add(g, disc(3, 22, 10), 'iron_l', 41, 50, 4);
  const big = new THREE.Group(); big.position.set(41, 50, 15); big.rotation.z = P.big + .3; g.add(big);
  add(big, gear(18, 10, 4.4, 5, 5, 4), 'brass'); mv('big', big);
  add(g, disc(5.4, 4, 16), 'enamel', 41, 50, 18.5);
  // manometr: duża tarcza, czerwone pole, gruba wskazówka
  const dl = new THREE.Group(); dl.position.set(-35, 61, 13); dl.rotation.y = .1; g.add(dl);
  add(dl, disc(10.6, 4, 28), 'brass'); add(dl, disc(7.8, 1, 28), 'dial', 0, 0, 2.2);
  add(dl, new THREE.RingGeometry(3.6, 7.8, 14, 1, -.15, 1.35), 'zone', 0, 0, 3);
  const nd = new THREE.Group(); nd.position.z = 3.8; nd.rotation.z = P.needle; dl.add(nd);
  add(nd, box(2.6, 8, .6), 'groove', 0, 2.6, 0); mv('needle', nd);
  // proporzec
  add(g, box(28, 4, 4), 'iron_l', -47, TOP + 1, 0);
  const sh = new THREE.Shape(); [[-7.5, 0], [7.5, 0], [7.5, -37], [3.8, -31], [0, -39], [-3.8, -31], [-7.5, -37]].forEach(([x, y], i) => sh[i ? 'lineTo' : 'moveTo'](x, y));
  bend(add(g, new THREE.ExtrudeGeometry(sh, { depth: .8, bevelEnabled: false }), 'cloth', -53, TOP - 1, 2));
  bend(add(g, box(2.4, 15, .6), 'cross', -53, 60, 4)); bend(add(g, box(9, 2.4, .6), 'cross', -53, 63, 4));
  return g;
}
const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(N * S, N * S); r.setClearColor(0, 0); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap; r.outputColorSpace = THREE.LinearSRGBColorSpace;
const H = 68.6, cam = new THREE.OrthographicCamera(-H, H, H, -H, 1, 500);
const el = .34, yaw = .14, c = new THREE.Vector3(-1.5, 55.7, 0);
cam.position.set(c.x + Math.sin(yaw) * Math.cos(el) * 250, c.y + Math.sin(el) * 250, c.z + Math.cos(yaw) * Math.cos(el) * 250); cam.lookAt(c);
const ghost = new THREE.MeshLambertMaterial({ colorWrite: false, depthWrite: false, side: THREE.DoubleSide });
// bare = poza bazowa bez części ruchomych (ale z ich cieniem): źródło komórek nieruchomych odsłanianych w ruchu
window.api = { render(tape, k, bare) {
  parts = {}; next = 1; pairs = []; const g = build(pose(tape, bare ? 0 : k)), cur = pairs, sc = new THREE.Scene(), o = {}; sc.add(g);
  const moving = cur.filter(([m]) => MOVE[tape].includes(m.mv));
  const snap = (n) => { r.render(sc, cam); o[n] = r.domElement.toDataURL('image/png'); };
  if (bare) moving.forEach(([m]) => { m.material = ghost; });
  const key = new THREE.DirectionalLight(0xffffff, 2.4); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0); key.castShadow = true;
  Object.assign(key.shadow.camera, { left: -90, right: 90, top: 90, bottom: -90, near: 1, far: 400 }); key.shadow.mapSize.set(2048, 2048); key.shadow.normalBias = .6;
  const hemi = new THREE.HemisphereLight(0xffffff, 0x303030, .85); sc.add(key, key.target, hemi); snap('lit');
  sc.remove(key, hemi); if (bare) moving.forEach(([m]) => { m.visible = false; });
  sc.add(...[[0, 45.8, 35, 150], [-17, 45.8, 31, 120], [17, 45.8, 31, 120], [-32, 16, 30, 220]].map(([x, y, z, q]) => { const p = new THREE.PointLight(0xffffff, q, 0, 2); p.position.set(x, y, z); return p; }));
  snap('red'); for (const [m, q] of cur) m.material = q; snap('id');
  cur.forEach(([m]) => m.geometry.dispose());
  return [o, { parts, moving: [...new Set(moving.map(([m]) => m.pid))] }];
} };
window.ready = true;
