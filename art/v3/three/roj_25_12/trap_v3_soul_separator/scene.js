// v3 kolorów: bryły i pozy 1:1 z ../anim_trap_soul_separator/scene.js (kolory wyłącznie w pack.py). Separator Dusz: bryły (1 jednostka = 1 komórka sprite'a, płótno 120x120), trzy przebiegi: id, światło, żar.
import * as THREE from 'three';

const W = 120, S = 8;
// numery części – te same w pack.py
const ID = { stone: 1, iron: 2, rune: 3, brass: 4, ember: 5, dark: 6, flame: 7, soul: 8, eye: 9, runeBig: 10, trim: 11, back: 12 };
const TAU = Math.PI * 2;
// --- pozy klatek. th = obrót dużego pierścienia, sm = obrót małego wokół pionu, sway = wychylenie latarni, shift = zestaw run
const FL = [1, 1.14, .98, .86, .94, 1.1, 1.18, .92];                    // wysokość płomyków
export const POSES = {};
for (let k = 0; k < 6; k++) POSES['idle' + k] = { th: k / 6 * TAU / 8, sm: 0, sway: .075 * Math.sin(k / 6 * TAU), shift: k > 3 ? 2 : 0, fl: FL[k], lean: .16 * Math.sin(k / 6 * TAU), green: 0 };
// praca: duży 90 st. na pętlę (układ kolców i run ma taki okres), mały 180 st. (przeskok -90 -> dalej wypada, gdy stoi bokiem)
for (let k = 0; k < 8; k++) POSES['work' + k] = { th: k / 8 * TAU / 4, sm: ((k / 8 + .5) % 1 - .5) * Math.PI, sway: [0, .02, -.03, .03, -.09, .07, -.04, .015][k], shift: 0, fl: FL[(k * 3) % 8], lean: .2 * Math.sin(k / 8 * TAU), green: [0, 25, 50, 80, 130, 80, 35, 0][k], soul: k };
let seed = 7;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;

function build(P) {
  const root = new THREE.Group();
  const add = (g, id, p = root) => { const m = new THREE.Mesh(g); m.userData.id = id; p.add(m); return m; };
  const box = (x, y, z, w, h, d, id, p) => { const m = add(new THREE.BoxGeometry(w, h, d), id, p); m.position.set(x, y, z); return m; };
  const grp = (p, x = 0, y = 0, z = 0) => { const g = new THREE.Group(); g.position.set(x, y, z); p.add(g); return g; };
  const cyl = (x, y, z, r0, r1, h, n, id, p) => { const m = add(new THREE.CylinderGeometry(r1, r0, h, n), id, p); m.position.set(x, y, z); return m; };

  // --- podest: dwa stopnie z ciosów, okap, schody od frontu
  const wall = (x0, x1, y0, y1, z, d) => {
    const rows = Math.round((y1 - y0) / 6);
    for (let r = 0; r < rows; r++) {
      let x = x0;
      while (x < x1 - .1) {
        let w = Math.min(9 + rnd() * 7, x1 - x); if (x1 - x - w < 4) w = x1 - x;
        const h = (y1 - y0) / rows;
        box(x + w / 2, y0 + h * (r + .5), z + rnd() * 1.6, w - 1.5, h - 1.4, d, ID.stone);
        x += w;
      }
    }
    box((x0 + x1) / 2, (y0 + y1) / 2, z - 1, x1 - x0 - 1, y1 - y0, d, ID.dark);
  };
  wall(-46, 46, 0, 13, 0, 30);
  box(0, 14.5, 0, 96, 3, 34, ID.trim);
  for (let i = 0; i < 4; i++) {            // stopień = jasny nosek + ciemna podstopnica
    const y = 13 - 3.6 * i, z = 19 + 3.6 * i;
    box(0, y, z + .5, 24, 1.5, 4.4, ID.trim); box(0, y / 2 - 1, z, 23, y + .5, 3.4, ID.dark);
  }
  for (const s of [-1, 1]) {               // policzki schodów
    const sh = new THREE.Shape([[14, 17], [19, 17], [34, 3], [34, -1], [14, -1]].map(([z, y]) => new THREE.Vector2(z, y)));
    const m = add(new THREE.ExtrudeGeometry(sh, { depth: 4, bevelEnabled: false }), ID.stone);
    m.rotation.y = -Math.PI / 2; m.position.x = s * 13.5 + 2;
  }
  cyl(0, 17.5, 0, 25, 25, 3, 20, ID.stone); cyl(0, 19.6, 0, 21.5, 21.5, 1.3, 24, ID.brass); cyl(0, 20.4, 0, 20, 20, 1.6, 24, ID.iron);  // obrotnica

  // --- słupy trzymające duży pierścień
  for (const s of [-1, 1]) {
    box(s * 38, 20, 0, 15, 8, 16, ID.stone);
    box(s * 38, 25, 0, 12, 3, 13, ID.trim);
    box(s * 39, 40, -1, 8, 28, 9, ID.stone);
    box(s * 39, 55, 0, 13, 6, 14, ID.trim);
    box(s * 45, 56, 0, 5, 4, 6, ID.iron);
    const k = add(new THREE.ConeGeometry(2.4, 5, 4), ID.iron); k.position.set(s * 48, 56, 0); k.rotation.z = -s * Math.PI / 2;
    cyl(s * 39, 55, 8, 2, 2, 2, 10, ID.brass).rotation.x = Math.PI / 2;
  }

  // --- pierścień: segmenty, spinki, runy, gwiaździste kolce
  const ring = (p, r0, r1, d, nSeg, nSpike, runeId, sp, turn = 0, shift = 0) => {
    const low = (a) => runeId === ID.runeBig && Math.sin(a + turn) < -.2;   // dół dużego pierścienia: tylne, ciemniejsze tło małego
    const da = Math.PI * 2 / nSeg;
    for (let i = 0; i < nSeg; i++) {
      const a = da * i, sh = new THREE.Shape(), g = .035;
      sh.absarc(0, 0, r1 - (i % 2) * .9, a + g, a + da - g, false); sh.absarc(0, 0, r0, a + da - g, a + g, true);
      add(new THREE.ExtrudeGeometry(sh, { depth: d, bevelEnabled: true, bevelSize: .9, bevelThickness: .9, bevelSegments: 1, curveSegments: 6 }), low(a + da / 2) ? ID.back : ID.iron, p).position.z = -d / 2;
      if (runeId === ID.runeBig && Math.sin(a + da / 2 + turn) < .25) continue;   // przy klamrach i z tyłu bez run
      const ru = grp(p, Math.cos(a + da / 2) * (r0 + r1) / 2, Math.sin(a + da / 2) * (r0 + r1) / 2, d / 2 + 1.1);
      ru.rotation.z = a + da / 2 - Math.PI / 2;
      const st = [[[-.6, 0, 1.1, 5], [1, 1.4, 2.2, 1.1]], [[-1.4, 0, 1, 5], [1.4, 0, 1, 5], [0, 0, 1.8, 1]], [[0, 0, 1.1, 5], [0, .9, 4, 1.1]], [[-.6, 0, 1.1, 5], [1, -1.4, 2.2, 1.1]]][(i + shift) % 4];
      for (const [x, y, w, h] of st) box(x, y, 0, w, h, .6, runeId, ru);
    }
    for (let i = 0; i < nSpike; i++) {
      if (low(Math.PI * 2 / nSpike * i + Math.PI / 2)) continue;
      const g = grp(p); g.rotation.z = Math.PI * 2 / nSpike * i;
      box(0, (r0 + r1) / 2, 0, 5.4 * sp, r1 - r0 + 3, d + 3.4, ID.trim, g);
      cyl(0, (r0 + r1) / 2, d / 2 + 2, 1.5 * sp, 1.5 * sp, 1.4, 8, ID.brass, g).rotation.x = Math.PI / 2;
      box(0, r1 + 2, 0, 6.4 * sp, 2, 5, ID.iron, g);
      cyl(0, r1 + 5, 0, 2.3 * sp, .2, 6 * sp, 4, ID.iron, g);
      for (const s of [-1, 1]) { const c = cyl(s * 3.6 * sp, r1 + 3, 0, 1.6 * sp, .2, 4.4 * sp, 4, ID.iron, g); c.rotation.z = -s * 1.1; }
    }
  };
  const big = grp(root, 0, 57, -3);
  ring(big, 31.5, 39, 7, 16, 8, ID.runeBig, 1, P.th, P.shift);
  const table = grp(root, 0, 0, 0);
  const small = grp(table, 0, 46, 0);
  ring(small, 18.5, 24, 6, 12, 4, ID.rune, .8);
  for (const s of [-1, 1]) box(s * 13, 24, 0, 8, 8, 11, ID.stone, table);
  big.rotation.z = P.th; table.rotation.y = P.sm;

  // --- latarnia na łańcuchu
  const LP = grp(root, 0, 65, 1); LP.rotation.z = P.sway;
  const L = grp(LP, 0, -65, 0);
  const link = (p, x, y, z, odd, id = ID.iron) => { const m = add(new THREE.TorusGeometry(1.25, .55, 6, 10), id, p); m.position.set(x, y, z); m.scale.y = 1.35; if (odd) m.rotation.y = Math.PI / 2.4; };
  for (let i = 0; i < 4; i++) link(L, 0, 64.5 - i * 2.5, 0, i % 2);
  cyl(0, 54.5, 0, 6.6, 1.4, 5, 6, ID.dark, L); cyl(0, 51.6, 0, 7.4, 7.4, 1.6, 6, ID.brass, L);
  cyl(0, 42, 0, 5.2, 5.2, 18, 6, ID.ember, L);
  for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; cyl(Math.sin(a) * 6, 42, Math.cos(a) * 6, .75, .75, 18, 5, ID.dark, L); }
  cyl(0, 32.6, 0, 7.6, 7, 2.4, 6, ID.brass, L); cyl(0, 30, 0, 3, 6, 3, 6, ID.dark, L);
  // łańcuchy zwisające z dużego pierścienia
  for (const [x, n, y] of [[-15, 5, 83], [16, 4, 82]]) for (let i = 0; i < n; i++) link(root, x, y - i * 2.6, -3, i % 2);

  // --- znicze
  const flames = [];
  for (const s of [-1, 1]) {
    const c = grp(root, s * 53, 0, 14);
    box(0, 2, 0, 10.5, 5, 10, ID.stone, c); box(0, 11, 0, 7, 14, 7, ID.stone, c); box(0, 19, 0, 10, 3.4, 10, ID.trim, c);
    cyl(0, 22, 0, 2.6, 3.8, 3, 8, ID.brass, c);
    const f = grp(c, 0, 23.5, 0); f.scale.y = P.fl; f.rotation.z = P.lean; flames.push(f);
    cyl(0, 2, 0, 3.2, 2.7, 4, 8, ID.flame, f); cyl(0, 6.5, 0, 2.7, .2, 6, 8, ID.flame, f);
  }

  // --- duszek: wychodzi z latarni, odrywa się (klatka 4), ulatuje i rozpada się na kłęby
  const g = grp(root, 0, 5.6, 45);            // przed pierścieniami; +5.6 wyrównuje pochylenie kamery
  const ball = (x, y, z, r, id = ID.soul) => { const m = add(new THREE.SphereGeometry(r, 16, 12), id, g); m.position.set(x, y, z); return m; };
  // y0 = koniec ogona, y1 = głowa, r = promień głowy, bend = wygięcie, arms = uniesienie rąk (null = brak), face, puffs = luźne kłęby
  const SOUL = [
    { puffs: [[-3, 60, 1.1], [3, 62, .8]] },
    { y0: 56, y1: 61, r: 3.8, bend: .5, puffs: [[6, 65, 1]] },
    { y0: 56, y1: 72, r: 6, bend: 1.4, face: .8, puffs: [[-8, 66, 1.1]] },
    { y0: 56, y1: 81, r: 7.6, bend: 2.6, arms: 0, face: 1, puffs: [[9, 66, 1], [-8, 70, 1.2]] },
    { y0: 67, y1: 87, r: 8, bend: -2.6, arms: 4, face: 1.25, puffs: [[-5, 60, 1.6], [5, 61, 1.6], [0, 63, 1.2], [-10, 64, 1], [10, 65, 1]] },
    { y0: 79, y1: 94, r: 6.6, bend: 2.4, arms: 5, face: 1, puffs: [[-6, 74, 1.4], [5, 71, 1.1], [1, 66, 1]] },
    { y0: 91, y1: 98.5, r: 4.2, bend: -1.4, face: .55, puffs: [[-6, 88, 1.6], [5, 85, 1.3], [-1, 80, 1.1], [8, 94, 1.1]] },
    { puffs: [[-3, 99, 1.9], [3, 96, 1.4], [0, 91, 1.1], [7, 100, 1]] }];
  const q = SOUL[P.soul];
  if (q) {
    if (q.y1) {
      const n = 60, R = (t) => (t < .8 ? .7 + (q.r - .7) * Math.pow(t / .8, 1.35) : q.r * Math.sqrt(Math.max(0, 1 - Math.pow((t - .8) / .21, 2))));
      const top = q.y1 + q.r * .7, X = (t) => q.bend * Math.sin(t * TAU) * (1 - t * .5);
      for (let i = 0; i <= n; i++) { const t = i / n; ball(X(t), q.y0 + (top - q.y0) * t, 0, Math.max(R(t), .4)).scale.z = .7; }
      if (q.arms !== undefined) for (const s of [-1, 1]) for (let i = 0; i < 7; i++) ball(s * (q.r * .8 + i * 1.1), q.y1 - 5 + q.arms * i / 6 + Math.sin(i / 2) * 1.5, 3, 2.3 - i * .2);
      if (q.face) {
        for (const s of [-1, 1]) ball(s * q.r * .37, q.y1 + 1, 9, 1.5 * Math.min(1, q.face), ID.eye).scale.y = 1.35;
        if (q.face > .7) ball(0, q.y1 - q.r * .55, 9, 1.25 * q.face, ID.eye).scale.y = 1.4;
      }
    }
    for (const [x, y, r] of q.puffs) ball(x, y, 0, r);
  }
  for (const o of [big, table, LP, g, ...flames]) o.traverse((m) => { m.userData.mov = 1; });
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
  seed = 7;
  const plate = name === 'plate', P = POSES[plate ? 'idle0' : name];
  const scene = new THREE.Scene(), root = build(P), out = {};
  scene.add(root);
  const each = (f) => root.traverse((m) => m.isMesh && f(m));
  const go = (n) => { r.render(scene, cam); out[n] = r.domElement.toDataURL('image/png'); };
  const hide = (m) => { if (plate && m.userData.mov) { m.material.colorWrite = false; m.material.depthWrite = false; } };
  each((m) => { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(m.userData.id * 16 / 255, m.userData.mov ? 1 : 0, 0), side: THREE.DoubleSide }); hide(m); });
  go('id');
  // światło główne z lewej-góry + słabe otoczenie
  const smooth = new Set([ID.soul, ID.eye, ID.flame]);
  each((m) => { m.material = new THREE.MeshLambertMaterial({ color: 0xffffff, flatShading: !smooth.has(m.userData.id), side: THREE.DoubleSide }); m.castShadow = ![ID.soul, ID.eye].includes(m.userData.id); m.receiveShadow = m.castShadow; hide(m); });
  const sun = new THREE.DirectionalLight(0xffffff, 2.3); sun.position.set(-90, 150, 120); sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -100, right: 100, top: 120, bottom: -100, near: 1, far: 500 }); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  const hemi = new THREE.HemisphereLight(0xffffff, 0x222222, .75);
  scene.add(sun, hemi); go('lit'); scene.remove(sun, hemi);
  // żar latarni i zniczy; w pracy także zielona poświata duszka
  const pl = (x, y, z, i, d) => { const l = new THREE.PointLight(0xffffff, i, d, 1.4); l.position.set(x, y, z); return l; };
  const red = [pl(0, 42, 12, 55, 46), pl(-53, 28, 20, 14, 20), pl(53, 28, 20, 14, 20)];
  scene.add(...red); go('red'); scene.remove(...red);
  const gr = [pl(0, 78, 14, P.green, 60)];
  scene.add(...gr); go('green');
  return out;
};
window.ready = true;
