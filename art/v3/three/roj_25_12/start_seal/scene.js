// Rozkaz „zacznij falę": zwój na łańcuchach, pole na pieczęć, sygnet i lak. 1 jednostka = 1 komórka (2 px).
// Dwa przebiegy: numer materiału + światło (biały Lambert z cieniami); kolory nadaje dopiero pack.py.
import * as THREE from 'three';
const W = 160, H = 80, SS = 6, CX = 46.5, CY = -14;            // środek pieczęci w komórkach od środka płótna
const M = { paper: 1, roll: 2, ink: 3, iron: 4, brass: 5, grip: 6, wax: 7, hot: 8, sign: 9, print: 10, die: 11 };
const r = new THREE.WebGLRenderer({ alpha: true, preserveDrawingBuffer: true });
r.outputColorSpace = THREE.LinearSRGBColorSpace; r.setSize(W * SS, H * SS); r.shadowMap.enabled = true;
const scene = new THREE.Scene();
const cam = new THREE.OrthographicCamera(-W / 2, W / 2, H / 2, -H / 2, 1, 600); cam.position.z = 300;
// Rzut ukośny: papier zostaje na wprost (koło jest kołem, napis równy), a wysokość z idzie w górę i w prawo.
const A = 0.24, B = 0.62;
cam.updateProjectionMatrix();
cam.projectionMatrix.multiply(new THREE.Matrix4().set(1, 0, A, A * 300, 0, 1, B, B * 300, 0, 0, 1, 0, 0, 0, 0, 1));
cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert();
scene.add(new THREE.AmbientLight(0xffffff, 1.0));
const sun = new THREE.DirectionalLight(0xffffff, 2.3); sun.position.set(-90, 95, 150); sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -0.002; sun.shadow.normalBias = 0.4;
Object.assign(sun.shadow.camera, { left: -110, right: 110, top: 80, bottom: -80, near: 1, far: 500 }); scene.add(sun);

const lit = new THREE.MeshLambertMaterial({ color: 0xffffff }), idm = {};
for (const k in M) idm[k] = new THREE.MeshBasicMaterial({ color: new THREE.Color(M[k] * 20 / 255, 0, 0) });
const add = (g, id, p, x = 0, y = 0, z = 0) => {
  const m = new THREE.Mesh(g, lit); m.position.set(x, y, z); m.userData.id = id;
  m.castShadow = m.receiveShadow = true; m.frustumCulled = false; p.add(m); return m;
};
const cyl = (a, b, h, n = 40) => new THREE.CylinderGeometry(a, b, h, n);
const ext = (s, d, bev = 0) => new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: bev > 0, bevelSize: bev, bevelThickness: bev, bevelSegments: 2, curveSegments: 24 });
const rnd = (i) => { const s = Math.sin(i * 127.1 + 3.7) * 43758.5; return s - Math.floor(s); };
const poly = (pts) => new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y)));

// ---- zwój
const base = new THREE.Group(); scene.add(base);
{
  const p = [], L = -70, R = 70, T = 14, Bt = -33;
  for (let y = T; y > Bt; y -= 4) p.push([L + (rnd(y) > .72 ? 2 : rnd(y) * .9), y]);
  for (let x = L; x < R; x += 6) p.push([x, Bt]);
  for (let y = Bt; y < T; y += 4) p.push([R - (rnd(y + 90) > .72 ? 2 : rnd(y + 50) * .9), y]);
  p.push([R, T]);
  add(ext(poly(p), .8), 'paper', base);
  const roll = (y, rad, w, id = 'roll') => { const m = add(cyl(rad, rad, w), id, base, 0, y, 1); m.rotation.z = Math.PI / 2; return m; };
  roll(-34, 2.6, 141);                                        // podwinięty dół
  roll(17, 3.4, 138);                                         // papier na drążku
  roll(17, 2, 152, 'iron');
  for (const s of [-1, 1]) {
    roll(17, 4.4, 3, 'brass').position.x = s * 70;
    add(new THREE.SphereGeometry(3.2, 20, 14), 'brass', base, s * 76, 17, 1);
    // łańcuch do sztandaru fal: na przemian ogniwo płaskie i bokiem
    for (let i = 0; i < 6; i++) {
      if (i % 2) add(new THREE.BoxGeometry(1.6, 5, 1.6), 'iron', base, s * 58, 21.5 + i * 3.8, 1);
      else { const t = add(new THREE.TorusGeometry(2.2, .8, 8, 20), 'iron', base, s * 58, 21.5 + i * 3.8, 1); t.scale.y = 1.35; }
    }
  }
  // liniatura formularza: rama pola na napis (samo pole puste)
  const bar = (x, y, w, h, id = 'ink') => add(new THREE.BoxGeometry(w, h, .3), id, base, x, y, 1);
  const x0 = -63, x1 = 19, y0 = -28, y1 = 9;
  bar((x0 + x1) / 2, y1, x1 - x0 - 6, 1); bar((x0 + x1) / 2, y0, x1 - x0 - 6, 1);
  bar(x0, (y0 + y1) / 2, 1, y1 - y0 - 6); bar(x1, (y0 + y1) / 2, 1, y1 - y0 - 6);
  for (const x of [x0, x1]) for (const y of [y0, y1]) bar(x + (x < 0 ? 2 : -2), y + (y < 0 ? 2 : -2), 2, 2);
}
// miejsce na pieczęć: dwa koła i ząbki (druk na papierze)
const slot = new THREE.Group(); slot.position.set(CX, CY + 4, .9); base.add(slot);
add(new THREE.RingGeometry(17, 18.2, 64), 'print', slot);
for (let i = 0; i < 24; i++) { const a = i / 24 * 6.2832; const m = add(new THREE.BoxGeometry(1.6, 1.2, .2), 'print', slot, Math.cos(a) * 15.2, Math.sin(a) * 15.2); m.rotation.z = a; }

// ---- znak firmy: rogata klepsydra
const signShapes = () => [
  poly([[0, 2.2], [-7, 2.4], [-10.6, 4.6], [-12, 8], [-11, 11], [-8.6, 14.2], [-9, 10], [-8, 7.4], [-5, 5.6], [0, 5],
    [5, 5.6], [8, 7.4], [9, 10], [8.6, 14.2], [11, 11], [12, 8], [10.6, 4.6], [7, 2.4]]),
  poly([[-6, .6], [6, .6], [6, -1.4], [1, -5.6], [6, -9.8], [6, -11.8], [-6, -11.8], [-6, -9.8], [-1, -5.6], [-6, -1.4]])];
const mkSign = (id, h) => { const g = new THREE.Group(); for (const s of signShapes()) add(ext(s, h, .35), id, g); return g; };

// ---- lak
const blob = (rad, amp, seed, h, bev) => {
  const p = [], n = 72;
  for (let i = 0; i < n; i++) { const a = i / n * 6.2832; const k = rad + amp * (Math.sin(a * 5 + seed) * .55 + Math.sin(a * 3 + seed * 2.1) * .6 + Math.sin(a * 8 + seed) * .25); p.push([Math.cos(a) * k, Math.sin(a) * k]); }
  return ext(poly(p), h, bev);
};
const mkWax = (hot) => {
  const g = new THREE.Group(), id = hot ? 'hot' : 'wax';
  add(blob(18.6, 1.7, 1.3, 1, .9), id, g);
  add(new THREE.TorusGeometry(15.4, 1.5, 12, 60), id, g, 0, 0, 1.8);
  const s = mkSign('sign', .9); s.position.set(-.5, -1.2, 1.6); g.add(s); g.position.set(0, 0, 0); slot.add(g); return g;
};
const wax = mkWax(false), waxHot = mkWax(true);
const puddle = new THREE.Group(); slot.add(puddle);
add(blob(12.5, 1.6, 4, .8, .8), 'hot', puddle);
const ooze = new THREE.Group(); slot.add(ooze);
add(blob(20, 2.2, 1.3, 1, .9), 'hot', ooze);
const drops = new THREE.Group(); slot.add(drops);
for (const [a, d, q] of [[2.7, 25, 1.5], [3.4, 28, 1], [4.1, 24, 1.7], [5.2, 23.5, 1.2], [1.95, 25, 1], [.1, 23, 1.2]]) add(new THREE.SphereGeometry(q, 10, 8), 'hot', drops, Math.cos(a) * d, Math.sin(a) * d * .8, 1);

// ---- sygnet (oś z): tarcza, szyjka, trzonek, rogata gałka
const sig = new THREE.Group(); slot.add(sig);
{
  const g = new THREE.Group(); g.rotation.x = Math.PI / 2; sig.add(g);   // oś y grupy = z
  const lathe = (pts, id) => add(new THREE.LatheGeometry(pts.map(([a, b]) => new THREE.Vector2(a, b)), 40), id, g);
  lathe([[0, 0], [13, 0], [13, 2.5]], 'die');
  lathe([[13, 2.5], [14, 2.5], [14, 6], [12, 6]], 'brass');
  lathe([[12, 6], [10, 8.5], [6.5, 11], [4.6, 14], [4.2, 18]], 'iron');
  lathe([[4.2, 18], [7, 18.4], [7, 21.5], [4, 22]], 'brass');
  lathe([[4, 22], [6, 27], [7, 34], [6, 42], [4, 45]], 'grip');
  lathe([[4, 45], [7, 45.5], [7, 48], [5, 50.5], [0, 51.5]], 'brass');
  for (const s of [-1, 1]) {                                  // różki gałki
    const c = new THREE.QuadraticBezierCurve3(new THREE.Vector3(s * 5, 48, 0), new THREE.Vector3(s * 13, 47, 0), new THREE.Vector3(s * 11.5, 59, 0));
    for (let i = 0; i < 14; i++) { const t = i / 13, p = c.getPoint(t); add(new THREE.SphereGeometry(2.4 - 1.5 * t, 12, 10), 'brass', g, p.x, p.y, p.z); }
  }
}
// klatki: z = wysokość sygnetu nad papierem (null = brak)
const S = { idle: [{ z: null }], hover: [{ z: 9 }],
  press: [{ z: 20, w: 'p' }, { z: 7, w: 'p' }, { z: 1.2, w: 'o', d: 1 }, { z: 1.2, w: 'o' }, { z: 10, w: 'h' }, { z: 34, w: 'h' }, { z: null, w: 'h' }, { z: null, w: 'w' }],
  locked: [{ z: null, w: 'w' }] };
function render(k, i, pass) {
  const f = S[k][i];
  sig.visible = f.z !== null; sig.position.z = f.z || 0;
  puddle.visible = f.w === 'p'; ooze.visible = f.w === 'o'; waxHot.visible = f.w === 'h'; wax.visible = f.w === 'w'; drops.visible = !!f.d;
  scene.traverse((o) => { if (o.isMesh) { o.material = pass === 'id' ? idm[o.userData.id] : lit; } });
  r.render(scene, cam); return r.domElement.toDataURL('image/png');
}
window.api = { render, tapes: Object.fromEntries(Object.entries(S).map(([k, v]) => [k, v.length])) };
window.ready = true;
