// KONCEPCJE ZJAZDÓW (24.12.2026, po jednej klatce – jeszcze nie przejścia): dokąd schodzimy, taki zjazd.
//   klatka 0 – piekło: kamienne schody w dół między ogniami; na dole brama, a w niej następny ekran gry;
//   klatka 1 – czyściec: tarasy góry w zielonej mgle, sznur pokutników idzie w dół, brama we mgle.
// node render.mjs descents --frames=1,2 --samples=16 && python3 paint.py descents out/descents out/descents_malowane
import * as THREE from 'three';
import { rng, envFrom } from './common.js';
import { rig, canvas, ctex, surfaces, boxGeo } from './office.js';

export async function make() {
  const { renderer, scene, setCam, page, key, dome, api } = rig({ exposure: 1.1, keyInt: 0.5, domeInt: 1.1, dark: 0.3 });
  scene.environment = envFrom(renderer, 0x0a080c, [[0x8f86a8, 1.5, [0, 12, 9], 12, 5]]);
  scene.environmentIntensity = 0.25;
  const { paint } = surfaces(), r = rng(8);
  const stone = paint(0x4a4452, 0.12, { stain: '#2a1a22' }), dark = paint(0x2b2833, 0.1, { stains: 4 });
  const pale = paint(0x5a6460, 0.06, { stain: '#26302c' }), robe = new THREE.MeshStandardMaterial({ color: 0x15141a, roughness: 1 });
  const sets = [new THREE.Group(), new THREE.Group()];
  const add = (g, geo, mat, x, y, z) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z);
    m.castShadow = m.receiveShadow = true; g.add(m); return m; };
  const lamp = (g, c, i, d, x, y, z) => { const l = new THREE.PointLight(c, i, d, 1.6); l.position.set(x, y, z); g.add(l); };
  const arch = (g, mat, w, h, t, x, y, z, d = 1.6) => {      // portal: dwa filary i łuk
    for (const s of [-1, 1]) add(g, boxGeo(t, h, d, 0.12), mat, x + s * (w + t) / 2, y + h / 2, z);
    const sh = new THREE.Shape(); sh.absarc(0, 0, w / 2 + t, 0, Math.PI); sh.absarc(0, 0, w / 2, Math.PI, 0, true);
    add(g, new THREE.ExtrudeGeometry(sh, { depth: d, bevelSize: 0.1, bevelThickness: 0.1, curveSegments: 24 }), mat, x, y + h, z); };

  // --- piekło: schody
  const [hell, purg] = sets, N = 26, SZ = 2.5, SY = 1.25;
  for (let i = 0; i < N; i++) add(hell, boxGeo(17, SY * 1.6, SZ * 1.05, 0.09), stone, (r() - 0.5) * 0.3, -4 - SY * i, 13 - SZ * i);
  const flame = ctex(canvas(256, 512, (x, w, h) => { for (let i = 0; i < 90; i++) { const k = i / 90, a = r() - 0.5;
    const g = x.createLinearGradient(0, h, 0, h * (0.15 + k * 0.5)); g.addColorStop(0, 'rgba(240,130,70,.2)');
    g.addColorStop(0.35, 'rgba(190,40,34,.22)'); g.addColorStop(1, 'rgba(110,20,30,0)'); x.fillStyle = g;
    const bx = w / 2 + a * w * 0.6, bw = 16 + r() * 34, top = h * (0.05 + Math.abs(a) * 1.1 + r() * 0.2);
    x.beginPath(); x.moveTo(bx - bw, h); x.quadraticCurveTo(bx - bw, h * 0.6, bx + (r() - 0.5) * 60, top);
    x.quadraticCurveTo(bx + bw, h * 0.6, bx + bw, h); x.fill(); } }));
  const fire = new THREE.MeshBasicMaterial({ map: flame, transparent: true, depthWrite: false, blending: THREE.AdditiveBlending });
  for (let i = 0; i < 9; i++) for (const s of [-1, 1]) {
    const k = i * 2.9 + (s > 0 ? 1.2 : 0), y = -4 - SY * k, z = 13 - SZ * k, h = 7 + r() * 5;
    add(hell, boxGeo(3.2, 3.4, 5.6, 0.2), dark, s * 11.2, y - 0.6, z);
    if (i % 2) add(hell, boxGeo(2, 34, 2, 0.15), stone, s * 13.4, y + 10, z - 2);
    const f = add(hell, new THREE.PlaneGeometry(6, h), fire, s * 11.4, y + 1 + h / 2, z); f.castShadow = f.receiveShadow = false;
    lamp(hell, i % 2 ? 0xff3a24 : 0xff6a34, 95, 24, s * 9.6, y + 4, z + 1);
  }
  arch(hell, dark, 20, 9, 5, 0, -4 - SY * (N + 1.5), 13 - SZ * (N + 1.2), 3);
  add(hell, new THREE.PlaneGeometry(140, 90), new THREE.MeshStandardMaterial({ color: 0x1c0f16, roughness: 1 }), 0, -10, -70);

  // --- czyściec: tarasy (coraz niższe pierścienie), pokutnicy, brama
  for (let i = 0; i < 9; i++) { const R = 86 - i * 8.2;
    add(purg, new THREE.CylinderGeometry(R, R + 0.9, 3.1, 96, 1, false), pale, -10, -40 + i * 2.5, -62 - i * 1.4); }
  const path = [...Array(17)].map((_, i) => [-17 + i * 1.75 + Math.sin(i * 0.8) * 1.6, i]);
  const cloak = new THREE.LatheGeometry([[0, 4.3], [0.42, 4.2], [0.62, 3.8], [0.5, 3.3], [0.95, 2.8], [1.15, 1.4], [1.45, 0], [0, 0]]
    .map((p) => new THREE.Vector2(...p)), 14);
  for (const [x, i] of path) { const f = add(purg, cloak, robe, x, -6.4 - i * 0.62, 9 - i * 3.1); f.scale.setScalar(0.95 + r() * 0.15); f.rotation.x = 0.1; }
  for (let i = 0; i < 24; i++) add(purg, boxGeo(9, 0.9, 3.3, 0.12), pale, -17 + i * 1.72 + Math.sin(i * 0.8) * 1.6, -7 - i * 0.62, 9 - i * 3.1);
  arch(purg, dark, 20, 10, 4, 24, -26, -68, 3);
  lamp(purg, 0x71b071, 2600, 70, 24, -12, -62); lamp(purg, 0x9ac09a, 420, 60, -22, 6, -30); lamp(purg, 0xef1a1a, 60, 14, -10, -3, 4);
  const sky = ctex(canvas(1024, 576, (x, w, h) => { const g = x.createLinearGradient(0, 0, 0, h);
    g.addColorStop(0, '#1c2025'); g.addColorStop(0.45, '#2c3a36'); g.addColorStop(0.62, '#4a6153'); g.addColorStop(1, '#26302d');
    x.fillStyle = g; x.fillRect(0, 0, w, h); const q = x.createRadialGradient(w * 0.66, h * 0.5, 0, w * 0.66, h * 0.5, 330);
    q.addColorStop(0, 'rgba(133,180,130,.55)'); q.addColorStop(1, 'rgba(60,90,70,0)'); x.fillStyle = q; x.fillRect(0, 0, w, h); }));
  add(purg, new THREE.PlaneGeometry(190, 107), new THREE.MeshBasicMaterial({ map: sky, fog: false }), 6, -24, -104);
  const puff = ctex(canvas(512, 256, (x, w, h) => { for (let i = 0; i < 26; i++) { const px = w * (0.2 + r() * 0.6), py = h * (0.4 + r() * 0.2), R = 40 + r() * 80;
    const g = x.createRadialGradient(px, py, 0, px, py, R); g.addColorStop(0, 'rgba(84,108,94,.09)'); g.addColorStop(1, 'rgba(120,148,130,0)');
    x.fillStyle = g; x.fillRect(0, 0, w, h); } }));
  const mist = new THREE.MeshBasicMaterial({ map: puff, transparent: true, depthWrite: false, fog: false });
  for (let i = 0; i < 16; i++) { const m = add(purg, new THREE.PlaneGeometry(70, 17), mist, -34 + r() * 74, -28 + r() * 12, -6 - i * 5.4);
    m.castShadow = m.receiveShadow = false; }
  for (const [x, y, z] of [[-13, 0, -3], [6, -9, -20], [16, -15, -48]]) {   // świece na drodze
    add(purg, new THREE.SphereGeometry(0.34, 10, 8), new THREE.MeshBasicMaterial({ color: 0xff4a34 }), x + 5, y - 9.2, z);
    lamp(purg, 0xef3a2a, 42, 11, x + 5, y - 8.6, z + 0.6); }
  scene.add(...sets);

  function pose(q) {
    const f = Math.min(1, Math.round(q));
    sets.forEach((s, i) => { s.visible = i === f; });
    if (f === 0) { scene.fog = new THREE.FogExp2(0x2a1019, 0.0135); key.color.set(0xff8a60); dome.color.set(0x6a4a5c);
      page.position.set(0, -4 - SY * (N + 1.5) + 7.0, 13 - SZ * (N + 1.2) + 1.2); setCam({ tx: 0, ty: -17, tz: -24, dist: 47, tilt: -0.42 });
    } else { scene.fog = new THREE.FogExp2(0x3a4a43, 0.0115); key.color.set(0xb8d0c0); dome.color.set(0x7f9088);
      page.position.set(24, -26 + 7.6, -66.6); setCam({ tx: 3, ty: -10, tz: -26, dist: 52, tilt: -0.3 }); }
    return { k: 1, warp: 0 };
  }
  return api({ frames: 1, stills: [0, 1], pose, samples: 16 });
}
