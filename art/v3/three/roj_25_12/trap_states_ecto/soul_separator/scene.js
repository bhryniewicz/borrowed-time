// Separator Dusz: bryły (1 jednostka = 1 komórka sprite'a, płótno 120x120), trzy przebiegi: id, światło, żar.
import * as THREE from 'three';
import { marker, turn, hide, jag, lump } from '/dmg.js';

const W = 120, S = 8;
// numery części – te same w pack.py
const ID = { stone: 1, iron: 2, rune: 3, brass: 4, ember: 5, dark: 6, flame: 7, soul: 8, eye: 9, runeBig: 10, trim: 11, back: 12 };
let seed = 7;
const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;

function build(st) {
  const work = false;
  const root = new THREE.Group(), [T, mark] = marker(root);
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

  mark('base');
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

  mark('posts');
  // --- pierścień: segmenty, spinki, runy, gwiaździste kolce
  const ring = (p, r0, r1, d, nSeg, nSpike, runeId, sp, turn = 0) => {
    const low = (a) => runeId === ID.runeBig && Math.sin(a + turn) < -.2;   // dół dużego pierścienia: tylne, ciemniejsze tło małego
    const da = Math.PI * 2 / nSeg;
    for (let i = 0; i < nSeg; i++) {
      const a = da * i, sh = new THREE.Shape(), g = .035;
      sh.absarc(0, 0, r1 - (i % 2) * .9, a + g, a + da - g, false); sh.absarc(0, 0, r0, a + da - g, a + g, true);
      add(new THREE.ExtrudeGeometry(sh, { depth: d, bevelEnabled: true, bevelSize: .9, bevelThickness: .9, bevelSegments: 1, curveSegments: 6 }), low(a + da / 2) ? ID.back : ID.iron, p).position.z = -d / 2; p.children.at(-1).userData.seg = i;
      if (runeId === ID.runeBig && Math.sin(a + da / 2 + turn) < .25) continue;   // przy klamrach i z tyłu bez run
      const ru = grp(p, Math.cos(a + da / 2) * (r0 + r1) / 2, Math.sin(a + da / 2) * (r0 + r1) / 2, d / 2 + 1.1);
      ru.userData.seg = i; ru.rotation.z = a + da / 2 - Math.PI / 2;
      const st = [[[-.6, 0, 1.1, 5], [1, 1.4, 2.2, 1.1]], [[-1.4, 0, 1, 5], [1.4, 0, 1, 5], [0, 0, 1.8, 1]], [[0, 0, 1.1, 5], [0, .9, 4, 1.1]], [[-.6, 0, 1.1, 5], [1, -1.4, 2.2, 1.1]]][i % 4];
      for (const [x, y, w, h] of st) box(x, y, 0, w, h, .6, runeId, ru);
    }
    for (let i = 0; i < nSpike; i++) {
      if (low(Math.PI * 2 / nSpike * i + Math.PI / 2)) continue;
      const g = grp(p); g.userData.spike = i; g.rotation.z = Math.PI * 2 / nSpike * i;
      box(0, (r0 + r1) / 2, 0, 5.4 * sp, r1 - r0 + 3, d + 3.4, ID.trim, g);
      cyl(0, (r0 + r1) / 2, d / 2 + 2, 1.5 * sp, 1.5 * sp, 1.4, 8, ID.brass, g).rotation.x = Math.PI / 2;
      box(0, r1 + 2, 0, 6.4 * sp, 2, 5, ID.iron, g);
      cyl(0, r1 + 5, 0, 2.3 * sp, .2, 6 * sp, 4, ID.iron, g);
      for (const s of [-1, 1]) { const c = cyl(s * 3.6 * sp, r1 + 3, 0, 1.6 * sp, .2, 4.4 * sp, 4, ID.iron, g); c.rotation.z = -s * 1.1; }
    }
  };
  const big = grp(root, 0, 57, -3);
  ring(big, 31.5, 39, 7, 16, 8, ID.runeBig, 1, work ? Math.PI / 8 : 0);
  const table = grp(root, 0, 0, 0);
  const small = grp(table, 0, 46, 0);
  ring(small, 18.5, 24, 6, 12, 4, ID.rune, .8);
  for (const s of [-1, 1]) box(s * 13, 24, 0, 8, 8, 11, ID.stone, table);
  if (work) { big.rotation.z = Math.PI / 8; big.rotation.y = -.16; table.rotation.y = -.8; }

  mark('rings');
  // --- latarnia na łańcuchu
  const L = grp(root, 0, 0, 1);
  if (work) L.rotation.z = -.02;
  const link = (p, x, y, z, odd, id = ID.iron) => { const m = add(new THREE.TorusGeometry(1.25, .55, 6, 10), id, p); m.position.set(x, y, z); m.scale.y = 1.35; if (odd) m.rotation.y = Math.PI / 2.4; };
  for (let i = 0; i < 4; i++) link(L, 0, 64.5 - i * 2.5, 0, i % 2);
  cyl(0, 54.5, 0, 6.6, 1.4, 5, 6, ID.dark, L); cyl(0, 51.6, 0, 7.4, 7.4, 1.6, 6, ID.brass, L);
  cyl(0, 42, 0, 5.2, 5.2, 18, 6, ID.ember, L);
  for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3 + Math.PI / 6; cyl(Math.sin(a) * 6, 42, Math.cos(a) * 6, .75, .75, 18, 5, ID.dark, L); }
  cyl(0, 32.6, 0, 7.6, 7, 2.4, 6, ID.brass, L); cyl(0, 30, 0, 3, 6, 3, 6, ID.dark, L);
  mark('lamp');
  // łańcuchy zwisające z dużego pierścienia
  for (const [x, n, y] of [[-15, 5, 83], [16, 4, 82]]) for (let i = 0; i < n; i++) link(root, x, y - i * 2.6, -3, i % 2);

  mark('chains');
  // --- znicze
  for (const s of [-1, 1]) {
    const c = grp(root, s * 53, 0, 14);
    box(0, 2, 0, 10.5, 5, 10, ID.stone, c); box(0, 11, 0, 7, 14, 7, ID.stone, c); box(0, 19, 0, 10, 3.4, 10, ID.trim, c);
    cyl(0, 22, 0, 2.6, 3.8, 3, 8, ID.brass, c);
    cyl(0, 25.5, 0, 3.2, 2.7, 4, 8, ID.flame, c); cyl(0, 30, 0, 2.7, .2, 6, 8, ID.flame, c);
  }

  mark('torches');
  // --- duszek
  if (work) {
    const g = grp(root, 0, 0, 20);
    const pts = [[1, 57], [4.5, 60], [4, 64.5], [-1.5, 68], [-2, 73], [0, 79], [1, 86]].map(([x, y]) => new THREE.Vector3(x, y, 0));
    const c = new THREE.CatmullRomCurve3(pts), R = (t) => t < .82 ? .7 + 7 * Math.pow(t / .82, 1.35) : 7.7 * Math.sqrt(Math.max(0, 1 - Math.pow((t - .82) / .2, 2)));
    for (let i = 0; i <= 60; i++) { const t = i / 60, q = c.getPoint(t), m = add(new THREE.SphereGeometry(Math.max(R(t), .4), 16, 12), ID.soul, g); m.position.copy(q); m.scale.z = .7; }
    for (const s of [-1, 1]) {
      for (let i = 0; i < 7; i++) { const m = add(new THREE.SphereGeometry(2.3 - i * .2, 10, 8), ID.soul, g); m.position.set(s * (6 + i * 1.1), 76 - i * .2 + Math.sin(i / 2) * 2, 3); }
      const e = add(new THREE.SphereGeometry(1.5, 10, 8), ID.eye, g); e.position.set(s * 2.8 + .4, 82, 7); e.scale.y = 1.35;
    }
    const mo = add(new THREE.SphereGeometry(1.3, 10, 8), ID.eye, g); mo.position.set(.4, 77, 7); mo.scale.y = 1.4;
  }
  let nr = 0; root.traverse((m) => { if (m.isMesh) m.userData.nr = ++nr; });
  if (st) harm();
  root.traverse((m) => { if (m.isMesh) m.userData.nr ??= ++nr; });
  return root;

  /** st 1: przesunięty segment, kolec na ziemi, część run zgasła. st 2: wyrwana prawa góra pierścienia, złamany słup, latarnia leży. */
  function harm() {
    const seg = (r, ...n) => r.children.filter((o) => n.includes(o.userData.seg)), spike = (r, ...n) => r.children.filter((o) => n.includes(o.userData.spike));
    const off = (o) => o.forEach((q) => q.traverse((m) => { if (m.isMesh) m.userData.id = ID.dark; }));
    const runes = (r) => r.children.filter((o) => o.isGroup && o.userData.seg !== undefined);
    const mid = (n, k, R) => { const a = Math.PI * 2 / k * (n + .5); return [Math.cos(a) * R, Math.sin(a) * R, 0]; };
    const rock = (r, x, y, z, k, id = ID.stone) => { const m = add(lump(r, k), id); m.position.set(x, y, z); };
    const [tl, tr] = T.torches, right = T.posts.slice(7), flame = (c) => c.children.filter((m) => m.userData.id === ID.flame);
    if (st === 1) {
      off(runes(big).filter((o) => o.userData.seg % 2 === 0)); off(runes(small).filter((o) => o.userData.seg % 3 !== 1));
      turn(seg(big, 2), mid(2, 16, 35), [0, 0, -.2], [2, 2.4, 3]);
      const sp = spike(big, 7); turn(sp, [Math.cos(.785) * 42, Math.sin(.785) * 42, 0], [1.1, 0, 1.9], [-1, -83, 41]);
      hide(seg(small, 1)); table.rotation.y = .34; small.rotation.z = -.1; small.position.set(-1, 45, 0);
      turn([L], [0, 66, 0], [0, 0, .2]);
      hide(flame(tr)); turn([right[3]], [39, 26, 0], [0, 0, -.035]); turn([right[4], right[5], right[6]], [39, 55, 0], [0, 0, -.09], [1, -.4, 0]); turn([right[1]], [38, 24, 0], [0, 0, 0]);
      rock(2, 31, 1.6, 24, 1); rock(1.3, 27, 1, 27, 2); rock(1.6, 24, 23, 12, 3);
      return;
    }
    off(runes(big)); off(runes(small)); [tl, tr].forEach((t) => hide(flame(t)));
    hide(spike(big, 0, 7, 6)); hide(seg(big, 0, 1, 2, 3, 4)); hide(T.chains.slice(5));
    turn(seg(big, 5), mid(5, 16, 35), [0, 0, .1], [-.5, -1, 1]);
    // prawy słup złamany w połowie; górna część leży na podeście i przed nim
    const [pb, pt, shaft, cap, brk, con, bolt] = right;
    hide(shaft, cap, brk, con, bolt); box(39, 32, -1, 8, 13, 9, ID.stone);
    for (const [x, h, k] of [[36.6, 5, .2], [40, 8, -.15], [42, 3.4, .3]]) { const m = add(new THREE.ConeGeometry(2.6, h, 4), ID.stone); m.position.set(x, 38 + h / 2, 0); m.rotation.set(0, k * 3, k); }
    const f = grp(root, 40, 5, 34); f.rotation.set(.2, .35, 1.25); box(0, 0, 0, 8, 17, 9, ID.stone, f); box(0, 11, 0, 13, 6, 14, ID.trim, f); box(0, 15, 0, 5, 4, 6, ID.iron, f);
    // wyrwane segmenty dużego pierścienia
    const chunk = (list, k, pos, rot) => { const c = grp(root, ...pos), n = grp(c); c.rotation.set(...rot); const m = mid(k, 16, 35); n.position.set(-m[0], -m[1], 0); list.forEach((o) => { o.visible = true; n.add(o); }); };
    chunk([...seg(big, 1, 2), ...spike(big, 7)], 1.5, [-27, 6, 30], [-.45, .15, .95]);
    chunk(seg(big, 3), 3, [17, 23, 15], [-1.0, .3, -.5]);
    chunk(seg(big, 0), 0, [8, 2.5, 47], [-1.2, 0, 1.1]);
    // mały pierścień rozerwany, przechylony
    hide(seg(small, 0, 1, 2), spike(small, 0, 3)); table.rotation.y = .5; small.rotation.set(-.12, 0, .22); small.position.set(-3, 44.5, -1);
    // latarnia na stopniach
    turn([L], [0, 42, 0], [.3, .2, -1.2], [5, -11, 22]); hide(L.children.slice(0, 3));
    for (const [r, x, y, z, k] of [[2.6, 24, 2, 34, 1], [1.8, -10, 1.6, 45, 2], [2.2, -47, 1.8, 32, 3], [1.5, -41, 1.2, 36, 4], [2.1, 29, 18, 13, 5], [1.5, -21, 17.4, 16, 6], [1.6, 53, 1.2, 34, 7]]) rock(r, x, y, z, k);
  }
}

const r = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, alpha: true });
r.setPixelRatio(1); r.setSize(W * S, W * S); r.setClearColor(0, 0);
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
r.shadowMap.enabled = true;
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, W / 2, -W / 2, 1, 600);
const PITCH = .22, C = new THREE.Vector3(0, 46, 0);
cam.position.set(0, C.y + Math.sin(PITCH) * 300, Math.cos(PITCH) * 300); cam.lookAt(C);

window.shoot = (st) => {
  const work = false, dim = [1, .5, 0][st];
  seed = 7;
  const scene = new THREE.Scene(), root = build(st), out = {};
  scene.add(root);
  const each = (f) => root.traverse((m) => m.isMesh && f(m));
  const go = (n) => { r.render(scene, cam); out[n] = r.domElement.toDataURL('image/png'); };
  each((m) => { m.material = new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(m.userData.id * 16 / 255, m.userData.nr % 250 / 255, Math.floor(m.userData.nr / 250) / 255), side: THREE.DoubleSide }); });
  go('id');
  // światło główne z lewej-góry + słabe otoczenie
  const smooth = new Set([ID.soul, ID.eye, ID.flame]);
  each((m) => { m.material = new THREE.MeshLambertMaterial({ color: 0xffffff, flatShading: !smooth.has(m.userData.id), side: THREE.DoubleSide }); m.castShadow = ![ID.soul, ID.eye].includes(m.userData.id); m.receiveShadow = m.castShadow; });
  const sun = new THREE.DirectionalLight(0xffffff, 2.3); sun.position.set(-90, 150, 120); sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048); Object.assign(sun.shadow.camera, { left: -100, right: 100, top: 120, bottom: -100, near: 1, far: 500 }); sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
  const hemi = new THREE.HemisphereLight(0xffffff, 0x222222, .75);
  scene.add(sun, hemi); go('lit'); scene.remove(sun, hemi);
  // żar latarni i zniczy; w pracy także zielona poświata duszka
  const pl = (x, y, z, i, d) => { const l = new THREE.PointLight(0xffffff, i, d, 1.4); l.position.set(x, y, z); return l; };
  const red = [pl(0, 42, 12, 55 * dim, 46), pl(-53, 28, 20, st < 2 ? 14 : 0, 20), pl(53, 28, 20, st ? 0 : 14, 20)];
  scene.add(...red); go('red'); scene.remove(...red);
  const gr = [pl(0, 78, 14, work ? 90 : 0, 60)];
  scene.add(...gr); go('green');
  return out;
};
window.ready = true;
