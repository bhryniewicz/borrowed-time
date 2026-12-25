// Destylator Ektoplazmy: bryła 3D, 1 jednostka = 1 px kratki 120×120. Przebiegi: id, normalna, światło główne, czerwień, zieleń.
import * as THREE from 'three';
import { marker, turn, hide, jag, lump } from '/dmg.js';
const G = 120, S = 8;
const M = { stone: 1, stone2: 2, iron: 3, iron2: 4, pot: 5, brass: 6, liquid: 7, glass: 8, bubble: 9, dial: 10, needle: 11,
  cloth: 12, ecto: 13, ember: 14, chain: 15, cross: 16, pipe: 17, pot2: 18 };
const HOT = new Set([7, 8, 9, 13, 14]);            // nie rzucają cienia, świecą same
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z);

function build(st) {
  const work = false, g = new THREE.Group(), [T, mark] = marker(g); let nr = 0;
  const add = (geo, id, x = 0, y = 0, z = 0) => {
    const m = new THREE.Mesh(geo); m.position.set(x, y, z); m.userData.id = id; m.userData.nr = ++nr;
    m.castShadow = !HOT.has(id); m.receiveShadow = !HOT.has(id); g.add(m); return m;
  };
  const box = (x0, y0, x1, y1, z0, z1, id) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), id, (x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2);
  const cyl = (x, z, y0, y1, r, id, r2 = r, n = 40) => add(new THREE.CylinderGeometry(r2, r, y1 - y0, n), id, x, (y0 + y1) / 2, z);
  const lathe = (x, z, prof, id) => add(new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r, y)), 56), id, x, 0, z);
  const ball = (x, y, z, r, id) => add(new THREE.SphereGeometry(r, 20, 14), id, x, y, z);
  const tube = (p, r, id) => { const c = new THREE.CurvePath(); for (let i = 1; i < p.length; i++) c.add(new THREE.LineCurve3(p[i - 1], p[i])); return add(new THREE.TubeGeometry(c, p.length * 10, r, 18), id); };
  const collar = (x, y, z, r, h, axis, id) => { const m = add(new THREE.CylinderGeometry(r, r, h, 8), id, x, y, z); if (axis === 'x') m.rotation.z = Math.PI / 2; m.rotation.y += Math.PI / 8 * (axis === 'y'); return m; };
  const bend = (cx, cy, z, R, a0, a1, r, id) => tube([...Array(13)].map((_, i) => { const a = a0 + (a1 - a0) * i / 12; return V(cx + Math.cos(a) * R, cy + Math.sin(a) * R, z); }), r, id);

  // cokół: bloki w dwóch warstwach
  let k = 0;
  for (const [x0, x1] of [[-58, -39], [-39, -17], [-17, 6], [6, 28], [28, 45], [45, 58]]) { box(x0 + .3, -1, x1 - .3, 6 - (k % 3 === 1 ? .6 : 0), -14, 18 - (k % 2) * .9, k++ % 2 ? M.stone : M.stone2); }
  box(-55, 6, 54, 9.5, -14, 15.5, M.iron);
  for (const x of [-52, -39, -26, -13, 0, 13, 26, 39, 51]) ball(x, 7.8, 15.6, 1.1, M.iron2);

  mark('base');
  // kocioł
  const C = -12, cz = 2;
  lathe(C, cz, [[0, 14], [8, 14.4], [14, 17], [19, 22], [21.5, 29], [21.5, 34], [19.5, 40], [16.5, 44]], M.pot);
  lathe(C, cz, [[21.6, 34], [22.9, 34.4], [22.9, 37], [20.6, 38.6]], M.iron2);
  lathe(C, cz, [[16.2, 43], [16, 47], [19, 48], [19, 51.5], [16.4, 51.5], [15, 48.5]], M.pot2);
  cyl(C, cz, 48, 49, 15.6, M.ecto);
  for (let i = 0; i < 14; i++) { const a = i / 14 * Math.PI * 2 + .2; ball(C + Math.cos(a) * 22.6, 35.6, cz + Math.sin(a) * 22.6, 1.1, M.iron2); }
  for (const a of [.55, 1.57 + 1.02]) { const x = C + Math.cos(a) * 15, z = cz + Math.sin(a) * 13; tube([V(x, 22, z), V(x + Math.cos(a) * 4, 15, z + 2), V(x + Math.cos(a) * 5, 9.5, z + 3)], 2.3, M.iron2); ball(x + Math.cos(a) * 5, 10.5, z + 3, 2.8, M.iron2); }
  for (const s of [-1, 1]) { const m = add(new THREE.TorusGeometry(4, 1.2, 10, 24), M.iron2, C + s * 17, 28, cz + 15); m.rotation.y = s * .8; ball(C + s * 17, 32, cz + 15.4, 1.8, M.iron2); }
  mark('pot');
  // żar pod kotłem
  for (let i = 0; i < 9; i++) ball(C - 10 + i * 2.5, 10.4 + (i % 3) * .7, cz + 9 + (i % 2) * 3, 2.1, M.ember);

  mark('embers');
  // kolba: podstawa, szkło, płyn, pręty, głowica
  const flask = (x, z, r, y0, y1, lvl) => {
    cyl(x, z, 9.5, y0 - 3, r + 4, M.iron, r + 3.4); cyl(x, z, y0 - 3, y0, r + 2.4, M.brass);
    cyl(x, z, y0, lvl, r, M.liquid); cyl(x, z, lvl, y1, r, M.glass);
    for (const a of [.28, .72, 1.28, 1.72]) { const px = x + Math.cos(a * Math.PI) * (r + 2), pz = z + Math.sin(a * Math.PI) * (r + 2); cyl(px, pz, y0 - 3, y1 + 1, 1.15, M.iron2, 1.15, 12); }
    cyl(x, z, y1, y1 + 2, r + 2.4, M.brass); cyl(x, z, y1 + 2, y1 + 6, r + 4.2, M.iron, r + 4.2, 12);
    lathe(x, z, [[r + 2.6, y1 + 6], [r + 1.6, y1 + 9], [r - 2, y1 + 11.5], [3, y1 + 13], [0, y1 + 13]], M.pot2);
    for (let i = 0; i < 12; i++) { const a = (i + .5) / 12 * Math.PI * 2; ball(x + Math.cos(a) * (r + 4.2), y1 + 4, z + Math.sin(a) * (r + 4.2), .95, M.iron2); }
  };
  flask(-45, 2, 6.2, 17, 51, work ? 40 : [37, 26, 18][st]);
  mark('flaskS');
  tube([V(-45, 62, 2), V(-45, 80, 2)], 1.7, M.pipe); collar(-45, 66, 2, 3.2, 2.4, 'y', M.brass); collar(-45, 80, 2, 3.8, 4, 'y', M.iron2); lathe(-45, 2, [[3, 82], [2, 85], [.4, 90]], M.iron);
  mark('spire');
  flask(33, 0, 9.4, 18, 64, work ? 51 : [46, 33, 20][st]);
  mark('flaskB');

  // rura: z głowicy w górę, łukiem w lewo, wylot nad kotłem
  const P = M.pipe, r = 3.7;
  tube([V(33, 76, 0), V(33, 93, 0)], r, P); bend(26, 93, 0, 7, 0, Math.PI / 2, r, P);
  tube([V(26, 100, 0), V(14, 100, 0)], r, P); bend(14, 93, 0, 7, Math.PI / 2, Math.PI, r, P); tube([V(7, 93, 0), V(7, 85, 0)], r, P);
  collar(33, 80, 0, 6, 3.4, 'y', M.iron2); collar(33, 90.5, 0, 5.2, 2.4, 'y', M.brass); collar(20, 100, 0, 5.8, 3.6, 'x', M.iron2); collar(7, 92, 0, 5, 2, 'y', M.brass);
  cyl(7, 0, 84.5, 87.5, 6.4, M.iron2, 6.4, 12); cyl(7, 0, 80.5, 84.5, 4.4, M.pipe); cyl(7, 0, 78.4, 80.5, 5.6, M.brass);
  for (let i = 0; i < 8; i++) { const a = (i + .5) / 8 * Math.PI * 2; ball(7 + Math.cos(a) * 6.2, 86, Math.sin(a) * 6.2, .9, M.iron2); }
  // koło zaworu na łuku
  const w = add(new THREE.TorusGeometry(4, .9, 8, 24), M.brass, 20, 100, 8); collar(20, 100, 6, 1.3, 1.3, 'x', M.brass);
  tube([V(16, 100, 8), V(24, 100, 8)], .7, M.brass); tube([V(20, 96, 8), V(20, 104, 8)], .7, M.brass);

  mark('arc');
  // drąg z proporcem
  tube([V(34, 88, -2), V(56, 90.8, -2)], 1.6, M.iron2); ball(56, 90.8, -2, 2.4, M.iron2); collar(47, 89.6, -2, 2.5, 1.6, 'x', M.brass);
  const sh = new THREE.Shape([[48, 89], [57, 90], [57, 62], [55.4, 58], [54.4, 61], [52.6, 50], [50.8, 60], [49.6, 56], [48, 62]].map(([x, y]) => new THREE.Vector2(x, y)));
  const cg = new THREE.ExtrudeGeometry(sh, { depth: .6, bevelEnabled: false, steps: 1 }); add(cg, M.cloth, 0, 0, 0);
  box(52, 68, 53.2, 83, .7, 1.2, M.cross); box(50, 77, 55.2, 78.2, .7, 1.2, M.cross);

  mark('flag');
  // zegar na słupku
  const gx = 14.5, gy = 31, gz = 16;
  box(gx - 3.6, 9.5, gx + 3.6, 20, gz - 6, gz + 0, M.iron); cyl(gx, gz - 3, 20, 26, 1.8, M.brass);
  const rim = add(new THREE.CylinderGeometry(7.4, 7.4, 4, 40), M.iron2, gx, gy, gz - 2); rim.rotation.x = Math.PI / 2;
  const br = add(new THREE.TorusGeometry(6.2, .9, 10, 40), M.brass, gx, gy, gz + .3);
  const dl = add(new THREE.CylinderGeometry(5.6, 5.6, .6, 40), M.dial, gx, gy, gz); dl.rotation.x = Math.PI / 2;
  for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; const t = add(new THREE.BoxGeometry(1, 1, .4), M.needle, gx + Math.cos(a) * 4.5, gy + Math.sin(a) * 4.5, gz + .6); }
  const na = work ? .7 : 2.2, nd = add(new THREE.BoxGeometry(4.6, 1.25, .5), M.needle, gx + Math.cos(na) * 1.6, gy + Math.sin(na) * 1.6, gz + 1); nd.rotation.z = na;
  mark('dial');
  // cienka rura za zegarem i kolanka po bokach
  tube([V(14, 9, 0), V(14, 58, 0)], 1.8, P); bend(11.5, 58, 0, 2.5, 0, Math.PI, 1.8, P); collar(14, 48, 0, 3, 2, 'y', M.brass);
  tube([V(46, 26, 4), V(51, 26, 4)], 2, P); bend(51, 23, 4, 3, Math.PI / 2, 0, 2, P); tube([V(54, 23, 4), V(54, 9, 4)], 2, P); collar(54, 12, 4, 3.4, 3, 'y', M.iron2);
  tube([V(-54, 24, 4), V(-54, 9, 4)], 1.8, P); tube([V(-54, 24, 4), V(-49, 24, 4)], 1.8, P); ball(-54, 24, 4, 2.4, M.iron2); collar(-54, 12, 4, 3, 2.4, 'y', M.iron2);

  mark('thin');
  // bąble
  const bub = work ? [[32, 42, 3.4], [36.5, 33, 2.2], [29.5, 27, 1.7], [36, 51.5, 2.6], [30.5, 52.5, 1.7], [-45.5, 31, 2.2], [-43.5, 40.5, 1.5]] : [[35, 35, 1.7], [30.5, 27, 1.2], [-44.5, 27, 1.2]];
  for (const [x, y, q] of bub) ball(x, y, x > 0 ? 9 : 8, q, M.bubble);
  const eb = work ? [[-18, 3.4, 9], [-8, 4.2, 6], [-13, 2.6, 13], [-3, 2.4, 9]] : [[-15, 2.6, 9], [-6, 2, 8]];
  for (const [x, q, z] of eb) ball(x, 49.5, z, q, M.ecto);
  mark('bubbles');
  if (st) harm();
  return g;

  /** st 1: rura opadła, kolby przeciekają, kocioł pękł. st 2: rura i głowice na ziemi, szkło stłuczone, kocioł przechylony i pusty. */
  function harm() {
    const [cloth, x1, x2] = T.flag.slice(3), rock = (r, x, y, z, k, id = M.stone) => add(lump(r, k), id, x, y, z);
    // kolba: [podstawa, mosiądz, płyn, szkło, 4 pręty, mosiądz, talerz, hełm, 12 nitów]
    const top = (f) => f.slice(8), bubL = T.bubbles;
    const rag = (pts) => { const s = new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y))); return add(new THREE.ExtrudeGeometry(s, { depth: .6, bevelEnabled: false }), M.cloth); };
    if (st === 1) {
      hide(bubL.slice(0, 2)); hide(cloth, x1, x2);
      const c = rag([[48, 89], [57, 90], [57, 76], [55, 73], [54, 77], [52.4, 66], [51, 74], [49.6, 70], [48, 75]]);
      turn([...T.arc, ...T.flag, c], [33, 78, 0], [0, 0, .11]);
      turn(top(T.flaskB), [33, 64, 0], [0, 0, .05], [0, 0, 0]);
      turn([...T.spire, ...top(T.flaskS)], [-45, 51, 2], [0, 0, .13]);
      turn([T.flaskB[7]], [T.flaskB[7].position.x, 15, T.flaskB[7].position.z], [0, 0, -.06]);
      turn(T.dial.slice(2), [14.5, 24, 14], [0, 0, -.3]);
      turn(T.thin.slice(0, 3), [14, 9, 0], [0, 0, -.07]);
      rock(1.6, -30, 10.6, 14, 1); rock(1.2, 24, 10.4, 14, 2, M.pot);
      return;
    }
    hide(bubL, T.flaskB[2], T.flaskB[3], T.flaskS[2], T.flaskS[3], cloth, x1, x2);
    // kocioł przechylony, bez piany
    const pot = T.pot.slice(); hide(T.pot[3]); turn(pot, [-12, 12, 2], [.1, 0, .3], [-1, -1, 0]);
    // kikuty szkła
    add(jag(9.4, [20, 10, 27, 14, 34, 13, 18, 8, 28, 11, 15, 7, 22, 12]), M.glass, 33, 18, 0); add(jag(6.2, [13, 6, 18, 8, 22, 9, 14, 6]), M.glass, -45, 17, 2);
    const bars = (f, k) => k.forEach((i) => { const m = f[i], p = m.position; turn([m], [p.x, 15, p.z], [0, 0, p.x > 0 ? (i % 2 ? -.12 : .1) : (i % 2 ? .1 : -.14)]); });
    hide(T.flaskB[7], T.flaskS[4]); bars(T.flaskB, [4, 5, 6]); bars(T.flaskS, [5, 6, 7]);
    // głowica dużej kolby leży przed cokołem, małej – z lewej
    turn(top(T.flaskB), [33, 70, 0], [.35, 0, -1.2], [11, -57, 25]);
    turn([...T.spire, ...top(T.flaskS)], [-45, 58, 2], [.3, 0, 1.35], [21, -48, 23]);
    // rura-łuk: spadła i oparła się o kocioł
    turn(T.arc, [20, 100, 0], [.15, -.2, 1.25], [-14, -66, 22]);
    hide(T.flag); const c = rag([[48, 89], [57, 90], [57, 78], [55, 75], [54, 79], [52.4, 70], [51, 77], [49.6, 73], [48, 77]]); turn([c], [52, 90, 0], [0, 0, -.1], [-47, -76, 17]);
    turn(T.dial.slice(2), [14.5, 31, 14], [-.3, 0, -.9], [15, -20, 14]);
    hide(T.thin[0], T.thin[1], T.thin[2]); tube([V(14, 9, 0), V(14.6, 30, 0)], 1.8, P);
    for (const [r, x, y, z, k, id] of [[2, -22, .5, 25, 1], [1.4, -17, 0, 27, 2], [2.3, 53, 1, 22, 3], [1.6, 9, .5, 26, 4], [1.8, -2, 11, 12, 5, M.pot], [1.3, 45, 10.6, 12, 6, M.pot]]) rock(r, x, y, z, k, id);
  }
}

const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
r.setSize(G * S, G * S); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
const cam = new THREE.OrthographicCamera(-60, 60, 60, -60, 1, 600);
const T = .24, ty = 50.5; cam.position.set(0, ty + Math.sin(T) * 250, Math.cos(T) * 250); cam.lookAt(0, ty, 0);

function render(st) {
  const dim = [1, .5, 0][st], g = build(st), out = {};
  const scene = new THREE.Scene(); scene.add(g);
  const shot = (n) => { r.render(scene, cam); out[n] = r.domElement.toDataURL('image/png'); };
  g.traverse((m) => { if (m.isMesh) m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(m.userData.id / 255, (m.userData.nr % 250 + 1) / 255, Math.floor(m.userData.nr / 250) / 255, THREE.LinearSRGBColorSpace), side: THREE.DoubleSide }); }); shot('id');
  const nm = new THREE.MeshNormalMaterial({ side: THREE.DoubleSide }); g.traverse((m) => { if (m.isMesh) m.material = nm; }); shot('nrm');
  const zm = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: 'varying float d; void main(){ vec4 p = modelViewMatrix*vec4(position,1.); d = p.z; gl_Position = projectionMatrix*p; }', fragmentShader: 'varying float d; void main(){ gl_FragColor = vec4(clamp((d+300.)/100.,0.,1.),0.,0.,1.); }' });
  g.traverse((m) => { if (m.isMesh) m.material = zm; }); shot('z');
  const lm = new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: .55, metalness: .1, side: THREE.DoubleSide }); g.traverse((m) => { if (m.isMesh) m.material = lm; });
  const key = new THREE.DirectionalLight(0xffffff, 2.3); key.position.set(-90, 150, 110); key.target.position.set(0, 45, 0);
  key.castShadow = true; key.shadow.mapSize.set(2048, 2048); Object.assign(key.shadow.camera, { left: -95, right: 95, top: 95, bottom: -95, near: 1, far: 420 }); key.shadow.normalBias = .6;
  const amb = new THREE.HemisphereLight(0xffffff, 0x444444, .75), key2 = [key, key.target, amb];
  scene.add(...key2); shot('key'); scene.remove(...key2);
  const P = (x, y, z, i, d) => { const l = new THREE.PointLight(0xffffff, i, d, 1.4); l.position.set(x, y, z); return l; };
  const red = [P(-12, 12, 21, 42, 36), P(-25, 14, 17, 18, 26), P(1, 14, 17, 18, 26), P(33, 34, 17, 60, 32), P(-45, 27, 14, 40, 24), P(22, 30, 9, 40, 24)];
  red.forEach((l) => { l.intensity *= dim; });
  scene.add(...red); shot('red'); scene.remove(...red);
  const grn = [P(-12, 60, 6, 130, 46), P(-10, 78, 8, 60, 40)]; grn.forEach((l) => { l.intensity *= dim; }); scene.add(...grn); shot('grn');
  return out;
}
window.shoot = render; window.ready = true;
