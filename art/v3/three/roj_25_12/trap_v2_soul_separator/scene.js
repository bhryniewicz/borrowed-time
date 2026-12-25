// Separator Dusz v2 (pod 120 px): grube bryły, 1 jednostka = 1 komórka, płótno 120x120. Przebiegi: id, światło, żar, zieleń.
import * as THREE from 'three';

const W = 120, S = 8, TAU = Math.PI * 2;
// numery części – te same w pack.py
const ID = { stone: 1, iron: 2, gem: 3, brass: 4, ember: 5, dark: 6, cloth: 7, soul: 8, eye: 9, lamp: 10, trim: 11, back: 12, glass: 13, sign: 14 };
// --- pozy: sm = obrót mosiężnego pierścienia wokół pionu, ph = faza proporca, amp = siła wiatru, soul = klatka duszka, green = [x, y, moc]
export const POSES = {};
for (let k = 0; k < 6; k++) POSES['idle' + k] = { sm: .34 * Math.sin(k / 6 * TAU), ph: k / 6 * TAU, amp: 1.1, green: [0, 60, 0] };
// 180 st. na pętlę, pierścień jest symetryczny (obie strony takie same), więc 22,5 st. na klatkę domyka się bez cofania
const GREEN = [[0, 60, 0], [0, 56, 40], [0, 60, 80], [0, 66, 110], [0, 72, 170], [12, 78, 120], [33, 62, 90], [35, 42, 60]];
for (let k = 0; k < 8; k++) POSES['work' + k] = { sm: k / 8 * Math.PI, ph: k / 8 * TAU, amp: 2, green: GREEN[k], soul: k };

function build(P) {
  const root = new THREE.Group(); root.position.y = -4;
  const add = (g, id, p = root) => { const m = new THREE.Mesh(g); m.userData.id = id; p.add(m); return m; };
  const box = (x, y, z, w, h, d, id, p) => { const m = add(new THREE.BoxGeometry(w, h, d), id, p); m.position.set(x, y, z); return m; };
  const grp = (p, x = 0, y = 0, z = 0) => { const g = new THREE.Group(); g.position.set(x, y, z); p.add(g); return g; };
  const cyl = (x, y, z, r0, r1, h, n, id, p) => { const m = add(new THREE.CylinderGeometry(r1, r0, h, n), id, p); m.position.set(x, y, z); return m; };

  // --- podest: jeden stopień z wielkich ciosów i gruby okap (bez drobnych fug, schodów i zniczy)
  for (const [x, w] of [[-32.5, 21], [0, 40], [32.5, 21]]) box(x, 4.5, 0, w, 9, 30, ID.stone);
  box(0, 4, -1, 84, 8, 29, ID.dark);
  box(0, 11, 0, 92, 4.6, 35, ID.trim);
  cyl(0, 15, 0, 22, 20, 4, 24, ID.stone);

  // --- słupy i ramię z proporcem
  for (const s of [-1, 1]) {
    box(s * 34, 17, -3, 15, 8, 15, ID.stone);
    box(s * 34, 34, -3, 9.5, 30, 9, ID.stone);
    box(s * 34, 51, -3, 14, 6, 13, ID.trim);
  }
  box(-44.5, 57, -3, 23, 3.4, 4, ID.iron); cyl(-34, 57, -3, 3, 3, 7, 8, ID.brass);

  // --- duży pierścień: nieruchomy, gruby, pięć wielkich lamp zamiast run
  const seg = (p, a0, a1, r0, r1, d, id) => {
    const sh = new THREE.Shape(); sh.absarc(0, 0, r1, a0, a1, false); sh.absarc(0, 0, r0, a1, a0, true);
    const m = add(new THREE.ExtrudeGeometry(sh, { depth: d, bevelEnabled: true, bevelSize: 1.2, bevelThickness: 1.4, bevelSegments: 1, curveSegments: 10 }), id, p); m.position.z = -d / 2; return m;
  };
  const big = grp(root, 0, 51, -5);
  for (let i = 0; i < 8; i++) { const a = Math.PI / 8 + i * TAU / 8; seg(big, a + .035, a + TAU / 8 - .035, 26.5, 34, 7, Math.sin(a + TAU / 16) < -.3 ? ID.back : ID.iron); }
  for (let i = 0; i < 5; i++) {
    const a = Math.PI * i / 4, g = grp(big); g.rotation.z = a - Math.PI / 2;
    if (i % 4) box(0, 30.2, 0, 13, 11.5, 11, ID.trim, g);
    cyl(0, 30.2, 6, 5.4, 5.4, 3, 18, ID.brass, g).rotation.x = Math.PI / 2;
    const l = add(new THREE.SphereGeometry(4.3, 18, 12), ID.lamp, g); l.position.set(0, 30.2, 7.5); l.scale.z = .6;
  }
  cyl(0, 88.4, -5, 4, .2, 7, 4, ID.iron);

  // --- latarnia na trzonie: stoi nieruchomo, dużo szkła bez prętów, ciemne okucia (odcinają się od mosiądzu pierścienia)
  cyl(0, 22, 0, 6, 4, 12, 8, ID.dark); cyl(0, 30, 0, 9.6, 8.4, 3.4, 12, ID.dark);
  cyl(0, 41, 0, 7.6, 7.6, 19, 16, ID.ember);
  cyl(0, 51.6, 0, 9.6, 9.6, 3, 12, ID.dark); cyl(0, 55.6, 0, 8, 2.4, 5.5, 12, ID.dark);

  // --- główny ruchomy element: gruby mosiężny pierścień, obraca się wokół latarni
  const small = grp(root, 0, 42, 0); small.rotation.y = P.sm;
  for (let i = 0; i < 4; i++) seg(small, i * TAU / 4 + .02, (i + 1) * TAU / 4 - .02, 15.4, 21.6, 6, ID.brass);
  for (let i = 0; i < 4; i++) {
    const g = grp(small); g.rotation.z = i * TAU / 4 + TAU / 8;
    box(0, 18.5, 0, 7.5, 9.4, 11, ID.iron, g);
    for (const s of [-1, 1]) { const m = add(new THREE.SphereGeometry(2.7, 14, 10), ID.gem, g); m.position.set(0, 18.5, s * 5.6); m.scale.z = .5; }
  }
  cyl(0, -23, 0, 7, 5, 5, 10, ID.iron, small); cyl(0, 23, 0, 3.4, 3.4, 5, 10, ID.iron, small);

  // --- słój na oddzielone dusze (znak rodziny ecto) z grubą rurą
  cyl(35, 15.4, 12, 8.8, 8.8, 3.4, 14, ID.brass); cyl(35, 26, 12, 7.4, 7.4, 18, 16, ID.glass);
  cyl(35, 36, 12, 8.4, 8.4, 3, 14, ID.brass); cyl(35, 39.4, 12, 5, 6.6, 4, 12, ID.dark);

  // --- proporzec: poziome pasy przesuwane falą; w fazie 0 zawsze ta sama poza
  const flag = grp(root, -48.5, 55, 1), off = (i) => (i / 7) * (P.amp * (Math.sin(P.ph - i * .75) - Math.sin(-i * .75)) + 1 * Math.sin(-i * .75));
  for (let i = 0; i < 28; i++) {
    const t = i / 4, y = -i, x = off(t), w = 6;
    if (i < 22) box(x, y, 0, 2 * w, 1.15, 1, ID.cloth, flag);
    else { const c = (i - 21) * 1.08; for (const s of [-1, 1]) box(x + s * (w + c) / 2, y, 0, Math.max(.3, w - c), 1.15, 1, ID.cloth, flag); }
    if (i > 4 && i < 18) box(x, y, 1, i > 7 && i < 11 ? 8 : 2.6, 1.15, 1, ID.sign, flag);
  }

  // --- duszek: rośnie nad latarnią, pierścień go odcina (klatka 4), leci łukiem do słoja
  const g = grp(root, 0, 7, 45);
  const ball = (x, y, z, r, id = ID.soul) => { const m = add(new THREE.SphereGeometry(r, 16, 12), id, g); m.position.set(x, y, z); return m; };
  // pts = ogon -> głowa, r = promień głowy, arms = uniesienie rąk, face = wielkość twarzy, puffs = duże kłęby
  const SOUL = [null,
    { pts: [[0, 52], [0, 56], [0, 60]], r: 5 },
    { pts: [[0, 52], [2, 60], [0, 69]], r: 7.4, face: .9 },
    { pts: [[0, 53], [3, 64], [0, 77]], r: 9, face: 1.15, arms: 1 },
    { pts: [[0, 67], [-3, 74], [0, 85]], r: 9.6, face: 1.35, arms: 5, puffs: [[-8, 61, 2.2], [8, 61, 2.2], [0, 60, 1.7]] },
    { pts: [[-4, 74], [2, 85], [15, 85]], r: 8.2, face: 1.1, arms: 4, puffs: [[-9, 70, 1.8]] },
    { pts: [[18, 84], [30, 82], [36, 66]], r: 6.4, face: .8, puffs: [[11, 82, 1.7]] },
    { pts: [[37, 62], [36, 54], [35, 44]], r: 4.4, puffs: [[41, 64, 1.6], [30, 53, 1.5]] }];
  const q = SOUL[P.soul];
  if (q) {
    const [a, b, c] = q.pts, n = 60, at = (t, j) => (1 - t) ** 2 * a[j] + 2 * t * (1 - t) * b[j] + t * t * c[j];
    for (let i = 0; i <= n; i++) { const t = i / n; ball(at(t, 0), at(t, 1), 0, 1 + (q.r - 1) * Math.pow(t, 1.3)).scale.z = .7; }
    const [hx, hy] = c;
    if (q.arms !== undefined) for (const s of [-1, 1]) for (let i = 0; i < 7; i++) ball(hx + s * (q.r * .8 + i * 1.2), hy - 5 + q.arms * i / 6, 3, 3 - i * .2);
    if (q.face) {
      for (const s of [-1, 1]) ball(hx + s * q.r * .4, hy + 1.5, 9, 1.75 * q.face, ID.eye).scale.y = 1.3;
      if (q.face > 1) ball(hx, hy - q.r * .5, 9, 1.5 * q.face, ID.eye).scale.y = 1.3;
    }
    for (const [x, y, r] of q.puffs || []) ball(x, y, 0, r);
  }
  for (const o of [small, flag, g]) o.traverse((m) => { m.userData.mov = 1; });
  return root;
}

const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, W * S); r.setClearColor(0, 0);
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
r.shadowMap.enabled = true;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, W / 2, -W / 2, 1, 600);
const PITCH = .22, C = new THREE.Vector3(0, 46, 0);
cam.position.set(0, C.y + Math.sin(PITCH) * 300, Math.cos(PITCH) * 300); cam.lookAt(C);

// plate = same części nieruchome (ruchome niewidoczne, ale rzucają cień w pozie spoczynku)
window.names = [...Object.keys(POSES), 'plate'];
window.render = (name) => {
  const plate = name === 'plate', P = POSES[plate ? 'idle0' : name];
  const scene = new THREE.Scene(), root = build(P), out = {};
  scene.add(root);
  const each = (f) => root.traverse((m) => m.isMesh && f(m));
  const go = (n) => { r.render(scene, cam); out[n] = r.domElement.toDataURL('image/png'); };
  const hide = (m) => { if (plate && m.userData.mov) { m.material.colorWrite = false; m.material.depthWrite = false; } };
  each((m) => { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(m.userData.id * 16 / 255, m.userData.mov ? 1 : 0, 0), side: THREE.DoubleSide }); hide(m); });
  go('id');
  const smooth = new Set([ID.soul, ID.eye, ID.lamp, ID.gem, ID.glass, ID.ember]);
  each((m) => { m.material = new THREE.MeshLambertMaterial({ color: 0xffffff, flatShading: !smooth.has(m.userData.id), side: THREE.DoubleSide }); m.castShadow = ![ID.soul, ID.eye].includes(m.userData.id); m.receiveShadow = m.castShadow; hide(m); });
  const sun = new THREE.DirectionalLight(0xffffff, 2.3); sun.position.set(-90, 150, 120); sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -100, right: 100, top: 120, bottom: -100, near: 1, far: 500 }); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  const hemi = new THREE.HemisphereLight(0xffffff, 0x222222, .9);
  scene.add(sun, hemi); go('lit'); scene.remove(sun, hemi);
  const pl = (x, y, z, i, d) => { const l = new THREE.PointLight(0xffffff, i, d, 1.4); l.position.set(x, y, z); return l; };
  const red = [pl(0, 40, 14, 45, 40)];
  scene.add(...red); go('red'); scene.remove(...red);
  const gr = [pl(P.green[0], P.green[1], 16, P.green[2], 60)];
  scene.add(...gr); go('green');
  return out;
};
window.ready = true;
