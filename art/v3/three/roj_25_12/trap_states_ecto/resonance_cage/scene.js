// Klatka Rezonansu. 1 jednostka = 1 komórka sprite'a (2 px gry), y w górę, ziemia y = 0, rzut równoległy z lekkim pochyleniem.
// Przebiegi: id (R = część, G = głębokość do kamery), nrm (normalna w układzie kamery), pos (położenie w świecie).
import * as THREE from 'three';
import { marker, turn, hide, jag, lump } from '/dmg.js';

const W = 120, H = 120, S = 6, PITCH = 0.2;
// zakresy numerów części = materiał (pack.py: MATS)
let next = {};
const id = (m) => { const b = { iron: 10, stone: 80, brass: 120, glass: 150, flame: 155, cloth: 160, chain: 170, ghost: 200, eye: 205, hole: 208, ember: 212, wire: 220 }[m]; next[m] = (next[m] ?? -1) + 1; return b + (b === 10 ? next[m] % 70 : b === 80 ? next[m] % 40 : next[m]); };
let mats = [];
function mat(i) {
  const m = new THREE.ShaderMaterial({
    side: THREE.DoubleSide, uniforms: { id: { value: i / 255 }, mode: { value: 0 }, rest: { value: null } },
    vertexShader: 'uniform mat4 rest; varying vec3 n, w; varying float z; void main(){ n = normalMatrix * normal; w = (rest * vec4(position, 1.)).xyz; vec4 p = modelViewMatrix * vec4(position, 1.); z = p.z + 200.; gl_Position = projectionMatrix * p; }',
    fragmentShader: `uniform float id; uniform int mode; varying vec3 n, w; varying float z;
      void main(){ vec3 k = normalize(n); if (!gl_FrontFacing) k = -k;
      gl_FragColor = mode == 0 ? vec4(id, z / 160. + .5, 0., 1.) : mode == 1 ? vec4(k * .5 + .5, 1.) : vec4(w.x / 160. + .5, w.y / 160., w.z / 160. + .5, 1.); }`,
  });
  mats.push(m);
  return m;
}
const mesh = (g, i) => new THREE.Mesh(g, mat(i));
const at = (m, x, y, z = 0) => { m.position.set(x, y, z); return m; };
const box = (x, y, z, w, h, d, i) => at(mesh(new THREE.BoxGeometry(w, h, d), i), x, y, z);
const lathe = (x, z, prof, i, seg = 40) => at(mesh(new THREE.LatheGeometry(prof.map(([y, r]) => new THREE.Vector2(r, y)), seg), i), x, 0, z);
const tube = (pts, r, i, bend = 'centripetal') => mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), false, bend), 60, r, 14), i);
/** Płaska obręcz o przekroju prostokątnym ze ściętymi krawędziami; oś = z. */
function hoop(R, r, d, i, from = 0, seg = 96) {   // from, seg: łuk w 1/96 obwodu (0 = dół, przeciwnie do zegara)
  const c = Math.min(1.2, (R - r) / 4);
  const p = [[r, -d / 2 + c], [r + c, -d / 2], [R - c, -d / 2], [R, -d / 2 + c], [R, d / 2 - c], [R - c, d / 2], [r + c, d / 2], [r, d / 2 - c], [r, -d / 2 + c]];
  const pts = []; for (const [a, b] of p) pts.push(new THREE.Vector2(a, b));
  const g = new THREE.LatheGeometry(pts, seg, from * Math.PI / 48, seg * Math.PI / 48).toNonIndexed(); g.computeVertexNormals();
  g.rotateX(Math.PI / 2);
  return mesh(g, i);
}
function plate(shape, d, i) { const g = new THREE.ExtrudeGeometry(shape, { depth: d, bevelEnabled: false, curveSegments: 10 }); return mesh(g, i); }
function chain(a, b, n, sag, g) {
  const A = new THREE.Vector3(...a), B = new THREE.Vector3(...b);
  for (let k = 0; k < n; k++) {
    const t = (k + .5) / n, p = A.clone().lerp(B, t); p.y -= sag * 4 * t * (1 - t);
    const m = mesh(new THREE.TorusGeometry(1.35, .5, 8, 16), 170 + (k % 2));
    const d = B.clone().sub(A); m.rotation.z = Math.atan2(d.y + sag * 4 * (2 * t - 1), d.x); m.scale.x = 1.35; m.rotation.order = 'ZXY';
    if (k % 2) m.rotation.x = 1.15;
    m.position.copy(p); g.add(m);
  }
}

const CY = 62;
function build(st) {
  const work = false;
  next = {}; mats = [];
  const g = new THREE.Group(), [T, mark] = marker(g);
  const stone = (...a) => g.add(box(...a, id('stone')));
  // schodkowy postument
  stone(0, 3.5, 0, 88, 7, 40); stone(0, 10, -1, 74, 6, 32); stone(0, 16.5, -2, 58, 7, 24);
  stone(0, 21.5, -2, 40, 4, 19);
  // schody od frontu z żelaznymi policzkami
  for (let k = 0; k < 5; k++) stone(0, 2 + k * 3.4, 29 - k * 4, 17, 4 + k * .1, 5);
  for (const s of [-1, 1]) {
    const sh = new THREE.Shape([[31, 0], [32, 5], [12, 21], [8, 21], [8, 0]].map(([a, b]) => new THREE.Vector2(a, b)));
    const m = plate(sh, 3, id('iron')); m.rotation.y = -Math.PI / 2; m.position.x = s * 10.5 + 1.5; g.add(m);
  }
  // małe palenisko w postumencie
  g.add(box(24, 11.5, 15.4, 8, 8, 1.6, id('iron'))); g.add(box(24, 11.3, 16.3, 4.4, 4.8, .6, id('ember')));
  g.add(box(-24, 11.5, 15.4, 9, 6, 1.6, id('iron')));
  mark('base');
  // siodło obręczy
  for (const s of [-1, 1]) {
    g.add(box(s * 22, 26.5, 0, 9, 12, 14, id('iron'))); g.add(box(s * 22, 33.4, 0, 11, 2.6, 16, id('iron')));
    g.add(tube([[s * 28, 16, 5], [s * 38, 16, 5], [s * 41, 19, 5], [s * 41, 26, 4], [s * 41, 38, 2], [s * 39, 41.5, 1], [s * 30, 42, 0]], 2.2, id('iron')));
    g.add(at(mesh(new THREE.CylinderGeometry(3.3, 3.3, 2.6, 20), id('brass')), s * 41, 28, 3.5));
  }
  mark('saddle');
  // duża obręcz: korpus, wewnętrzne żebro, obejmy, sworznie, kolce
  const big = new THREE.Group(); big.position.y = CY;
  big.add(hoop(37, 30.2, 8, id('iron'))); big.add(hoop(35.2, 32.4, 10, id('iron')));
  const N = 10;
  for (let k = 0; k < N; k++) {
    const a = Math.PI / 2 + (k * 2 * Math.PI) / N, p = new THREE.Group(); p.rotation.z = a;
    p.add(box(33.6, 0, 0, 9.6, 4.4, 12, id('iron')));
    p.add(at(mesh(new THREE.SphereGeometry(1.25, 12, 8), id(k ? 'iron' : 'brass')), 33.6, 0, 6.2));
    if (k && k !== 5 && k !== 9 && k !== 4 && k !== 6) p.add(at(mesh(new THREE.ConeGeometry(1.5, 5, 10).rotateZ(-Math.PI / 2), id('iron')), 40.6, 0, 0));
    big.add(p);
  }
  g.add(big);
  mark('big');
  // iglica na szczycie
  g.add(lathe(0, 0, [[96, 0], [96, 5.5], [99, 5.5], [99, 3], [102, 2.6], [102.4, 5], [104, 5], [104.4, 2.4], [106, 3], [107.5, 1.7], [109, 1.7], [117, 0]], id('iron')));
  mark('spire');
  // dwa pierścienie wirujące
  const q = work ? [[.2, -.86, .75], [.8, .3, .5]] : [[.12, .42, .1], [.2, -.76, -.2]];
  const spin = (R, r, d, [rx, ry, rz], m) => {
    const o = new THREE.Group(); o.position.y = CY; o.rotation.set(rx, ry, rz);
    o.add(hoop(R, r, d, id(m)));
    for (let k = 0; k < 4; k++) {
      const p = new THREE.Group(); p.rotation.z = k * Math.PI / 2 + .78;
      p.add(box((R + r) / 2, 0, 0, R - r + 2.4, 4, d + 2, id(m === 'iron' ? 'brass' : 'iron'))); o.add(p);
    }
    g.add(o);
  };
  spin(28.6, 25.6, 4, q[0], 'iron'); spin(23, 20.4, 3.4, q[1], 'brass');
  mark('rings');
  // klatka-latarnia: zawieszenie, daszek, dno, pręty, szkło
  g.add(tube([[0, 92, 0], [0, 80, 0]], 1.3, id('iron')));
  g.add(lathe(0, 0, [[82, 0], [82, 2.6], [80, 2.6], [79, 4.5], [75, 11], [74.6, 13], [72, 13], [72, 0]], id('iron'), 12));
  g.add(lathe(0, 0, [[50, 0], [50, 13], [47.4, 13], [47, 11], [43, 5], [41, 5], [40, 3], [36, 3], [35, 7], [22, 8]], id('iron'), 12));
  g.add(at(mesh(new THREE.TorusGeometry(12.4, .9, 8, 40).rotateX(Math.PI / 2), id('brass')), 0, 73.3, 0));
  g.add(at(mesh(new THREE.TorusGeometry(12.4, .9, 8, 40).rotateX(Math.PI / 2), id('brass')), 0, 48.7, 0));
  for (let k = 0; k < 6; k++) { const a = (k + .5) * Math.PI / 3; g.add(at(mesh(new THREE.CylinderGeometry(.85, .85, 23, 10), id('wire')), 11.6 * Math.sin(a), 61, 11.6 * Math.cos(a))); }
  g.add(lathe(0, 0, [[50, 10.4], [72, 10.4]], id('glass')));
  mark('lamp');
  if (work) {
    const s = new THREE.Shape(); s.moveTo(-6, -8); s.bezierCurveTo(-7, 0, -7, 9, 0, 9); s.bezierCurveTo(7, 9, 7, 0, 6, -7);
    s.lineTo(4, -5); s.lineTo(2.4, -9); s.lineTo(0, -6); s.lineTo(-3, -10); s.lineTo(-4, -6); s.lineTo(-6, -8);
    g.add(at(plate(s, .5, id('ghost')), 0, 61.5, 10.6));
    for (const [x, y, w, h] of [[-2.5, 64.5, 2, 3], [2.5, 64.5, 2, 3], [0, 60.2, 2, 3]]) g.add(box(x, y, 11.6, w, h, .6, 205));
  }
  // łańcuchy między obręczami
  chain([-23, 82, 3], [-10, 74, 4], 5, 2, g); chain([23, 82, 3], [10, 74, 4], 5, 2, g);
  mark('chains');
  // ramię z proporcem i wiszącym łańcuchem
  g.add(tube([[27, 86, -2], [58, 86, -2]], 1.3, id('iron'))); g.add(box(57, 86, -2, 2, 5, 4, id('iron'))); g.add(box(45.6, 86, -2, 2, 4.4, 4, id('iron')));
  const f = new THREE.Shape([[47, 85], [56, 85], [56, 62], [53.6, 65], [51.6, 59], [49.6, 64], [47, 60]].map(([a, b]) => new THREE.Vector2(a, b)));
  g.add(at(plate(f, .6, id('cloth')), 0, 0, -1));
  chain([42.4, 85, -1], [42.4, 68, -1], 6, 0, g);
  mark('arm');
  // znicze po bokach
  for (const s of [-1, 1]) {
    const x = s * 51;
    stone(x, 2.5, 6, 14.6, 5, 15); stone(x, 14, 6, 10.5, 19, 10.5); stone(x, 25, 6, 14.5, 4, 14);
    g.add(lathe(x, 6, [[27, 0], [27, 3], [29, 3], [31, 5.4], [33, 5.4], [33, 0]], id('iron')));
    const h = work ? 1.08 : 1, k = s * (work ? -1 : 1);
    const m = new THREE.Shape(); m.moveTo(-4, 0); m.bezierCurveTo(-5.4, 5, -1.6 + k, 6, -1.5 * k, 14 * h); m.bezierCurveTo(1.6 + k, 9, 5.4, 6, 4, 0);
    g.add(at(plate(m, .6, id('flame')), x, 32.4, 7));
  }
  mark('torches');
  g.updateMatrixWorld(true); g.traverse((m) => { if (m.isMesh) m.material.uniforms.rest.value = m.matrixWorld.clone(); });
  if (st) harm(g, T, st, big);
  g.updateMatrixWorld(true); g.traverse((m) => { if (m.isMesh) m.material.uniforms.rest.value ??= m.matrixWorld.clone(); });
  return g;
}

/** st 1: pęknięty pierścień, przechylona latarnia, zerwany łańcuch. st 2: wyrwany łuk obręczy, latarnia na ziemi, bez ognia. */
function harm(g, T, st, big) {
  const iron = (geo, x, y, z, rx = 0, ry = 0, rz = 0, m = 'iron') => { const o = at(mesh(geo, id(m)), x, y, z); o.rotation.set(rx, ry, rz); g.add(o); return o; };
  const rock = (r, x, y, z, k) => iron(lump(r, k), x, y, z, 0, 0, 0, 'stone');
  const [hang, roof, bowl, t1, t2, ...rest] = T.lamp, [r1, r2] = T.rings;
  const flames = T.torches.filter((m) => m.material.uniforms.id.value * 255 >= 154.5 && m.material.uniforms.id.value * 255 < 159);
  const [armTube, armTip, armRoot, cloth, ...links] = T.arm;
  const arc = (o, R, r, d, m, from, seg) => { o.children[0].visible = false; o.add(hoop(R, r, d, id(m), from, seg)); };
  if (st === 1) {
    turn(T.spire, [0, 96, 0], [0, 0, -.2]);
    arc(r1, 28.6, 25.6, 4, 'iron', 60, 78); hide(r1.children[2]); r1.rotation.set(.2, .5, -.12); r1.position.y -= 1.5;
    arc(r2, 23, 20.4, 3.4, 'brass', 52, 80); r2.rotation.set(.5, -.45, .35); r2.position.set(1, CY - 4, 3);
    turn([roof, t1, t2, ...rest], [0, 48, 0], [0, 0, .17], [1, 0, 0]); hide(hang);
    hide(T.chains.slice(5, 7)); turn(T.chains.slice(7), [23, 82, 3], [0, 0, 1.0]);
    turn([armTube, armTip, cloth], [28, 86, -2], [0, 0, -.13]);
    hide(cloth); const f = new THREE.Shape([[47, 85], [56, 85], [56, 77], [54, 74], [54.6, 70], [52, 72], [51, 66], [49, 71], [47, 63]].map(([a, b]) => new THREE.Vector2(a, b)));
    const c2 = plate(f, .6, id('cloth')); c2.position.z = -1; cloth.parent.add(c2);
    hide(flames[1]);
    rock(1.9, 33, 1.5, 22, 1); rock(1.3, 37, 1, 23, 2); rock(1.6, -21, 8, 18, 3);
  } else {
    hide(big.children[0], big.children[1]);
    // zostaje łuk bez wycinka od 24° do 84° (kąt od osi x), wycinek leży przed postumentem
    big.add(hoop(37, 30.2, 8, id('iron'), 46, 80)); big.add(hoop(35.2, 32.4, 10, id('iron'), 46, 80));
    const pc = big.children.filter((o) => Math.abs(o.rotation.z - (Math.PI / 2 + 9 * Math.PI / 5)) < .01);
    const fall = new THREE.Group(); fall.add(hoop(37, 30.2, 8, id('iron'), 31, 13), hoop(35.2, 32.4, 10, id('iron'), 31, 13), ...pc);
    const w = new THREE.Group(); w.position.set(31, 6, 21); w.rotation.set(-.35, .1, .62); fall.position.set(-20, -27, 0); w.add(fall); g.add(w);
    turn(T.spire, [0, 96, 0], [1.2, 0, 1.75], [-31, -92.5, 27]);
    arc(r1, 28.6, 25.6, 4, 'iron', 66, 50); hide(r1.children[1], r1.children[2]); r1.rotation.set(.3, .3, .35); r1.position.set(-1, CY - 6, 4);
    arc(r2, 23, 20.4, 3.4, 'brass', 10, 44); hide(r2.children.slice(1, 3)); r2.rotation.set(-1.15, .2, .5); r2.position.set(13, 31, 14);
    turn([bowl], [0, 22, 0], [0, 0, -.13]); hide(hang);
    turn([roof, t1, t2, ...rest], [0, 60, 0], [.25, 0, 1.18], [-13, -25, 17]);
    hide(T.chains.slice(5)); turn(T.chains.slice(0, 5), [-23, 82, 3], [0, 0, -1.15]);
    hide(armTube, armTip, armRoot, cloth, links); hide(flames);
    // proporzec zwisa z postumentu, drąg leży
    const f = new THREE.Shape([[47, 85], [56, 85], [56, 70], [53.6, 73], [51.6, 66], [49.6, 71], [47, 68]].map(([a, b]) => new THREE.Vector2(a, b)));
    const cl = plate(f, .6, id('cloth')); cl.updateMatrixWorld(); cl.material.uniforms.rest.value = new THREE.Matrix4(); g.add(cl); turn([cl], [51, 85, 0], [0, 0, .12], [-11, -65, 17]);
    iron(new THREE.CylinderGeometry(1.3, 1.3, 26, 12), 39, 21, 17, 0, 0, 1.42);
    // przewrócony znicz z prawej strony: czasza obok
    for (const [r, x, y, z, k] of [[2.6, -14, 2, 27, 1], [1.8, 15, 1.6, 27, 2], [2.4, 38, 2, 24, 4], [1.5, 43, 1.2, 24, 5], [2, -36, 2, 23, 3], [1.4, -40, 1.2, 24, 6], [1.7, 2, 24.6, 9, 7]]) rock(r, x, y, z, k);
  }
}

const r = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
r.setSize(W * S, H * S); r.setClearColor(0, 0); r.outputColorSpace = THREE.LinearSRGBColorSpace; document.body.append(r.domElement);
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 400);
const c = new THREE.Vector3(0, 55, 0);
cam.position.set(0, c.y + 200 * Math.sin(PITCH), 200 * Math.cos(PITCH)); cam.lookAt(c);
window.shoot = (st) => {
  const sc = new THREE.Scene(), out = {}; sc.add(build(st));
  ['id', 'nrm', 'pos'].forEach((p, m) => { for (const q of mats) q.uniforms.mode.value = m; r.render(sc, cam); out[p] = r.domElement.toDataURL('image/png'); });
  return out;
};
window.ready = true;
