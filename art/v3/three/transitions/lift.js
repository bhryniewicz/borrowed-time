// WINDA: ekran jest tym, co widać przez drzwi starej kabiny. Harmonijkowa krata zasuwa się (HIT), kabina zjeżdża –
// piętro odjeżdża w górę, mija mur szybu (COVER = pełne zakrycie), z dołu przyjeżdża nowy ekran i krata go odsłania.
import * as THREE from 'three';
import { PAL, rng, envFrom, CAM_Z } from './common.js';
import { rig, img, canvas, ctex, strokes, surfaces, boxGeo, SCREEN, mixCam, span, smooth, inOut, lerp } from './office.js';

const HIT = 8, COVER = 16, STOP = 25, END = 36;
const GAP = 19, TRAVEL = 10.8 + GAP;
const VIEW = { tx: 0, ty: 1.35, tz: 0, dist: 20.6, tilt: 0, yaw: 0, roll: 0 };

export async function make() {
  const { renderer, scene, setCam, page, api } = rig({ exposure: 1.15, keyPos: [-7, 9, 16], keyInt: 2.6, domeInt: 2.6,
    shadow: 17, dark: 0.55 });
  scene.environment = envFrom(renderer, 0x09070c, [[0xd8ccd8, 5, [-10, 12, 9], 9, 5], [PAL.alarm, 3, [13, -9, 8], 8, 7],
    [0xb08a70, 3, [2, 12, 8], 7, 3]]);
  scene.environmentIntensity = 0.8;
  const { paint } = surfaces(), r = rng(21);
  const inkImg = await img('assets/ui/stamp/undevil_stamp.png');
  const font = new FontFace('Grenze', 'url(/game/assets/fonts/GrenzeGotisch-Variable.ttf)', { weight: '100 900' });
  document.fonts.add(await font.load());
  const iron = paint(0x514e60, 0.14, { stains: 5 }), dark = paint(0x2f2d3a, 0.08, { stains: 9 });
  const gateM = paint(0x5d596b, 0.3, { stains: 5, metalness: 0.25 }), brass = paint(0x5e3f3a, 0.3);
  const SOFT = new Map([[gateM, 0.3], [iron, 0.75], [brass, 0.55]]); // krata to temat, kabina, wskaźnik i szyb – tło
  const add = (g, geo, mat, x, y, z) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z);
    m.castShadow = m.receiveShadow = true; m.userData.soft = SOFT.get(mat) ?? 0.9; g.add(m); return m; };
  const riv = new THREE.SphereGeometry(0.14, 14, 9);

  // --- kabina: słupy, nadproże, próg (wszystko poza kadrem 1:1)
  for (const s of [-1, 1]) {
    add(scene, boxGeo(5, 30, 1.2, 0.08), dark, s * 12.35, 0, 0.35);
    add(scene, boxGeo(0.7, 30, 0.5, 0.12), iron, s * 10.15, 0, 1.6);
    add(scene, boxGeo(0.5, 30, 0.3, 0.08), iron, s * 12.6, 0, 1.6);
    for (let y = -7; y < 9; y += 0.9) add(scene, riv, iron, s * 10.15, y, 2.2);
  }
  add(scene, boxGeo(30, 6, 1.2, 0.08), dark, 0, 8.65, 0.4);
  add(scene, boxGeo(20.6, 0.6, 0.5, 0.12), iron, 0, 5.95, 1.65);
  add(scene, boxGeo(30, 6, 1.6, 0.08), dark, 0, -8.7, 0.3);
  for (let x = -9.4; x < 9.6; x += 0.94) if (Math.abs(x) > 3.4) add(scene, riv, iron, x, 5.95, 2.25);

  // --- wskaźnik pięter: półtarcza z numerami Kręgów i wskazówką
  const dial = new THREE.Group(); dial.position.set(0, 5.8, 2.3); dial.scale.setScalar(0.86); scene.add(dial);
  const NUM = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX'];
  const half = (R, d, mat, z) => { const s = new THREE.Shape(); s.absarc(0, 0, R, 0, Math.PI); s.closePath();
    return add(dial, new THREE.ExtrudeGeometry(s, { depth: d, bevelThickness: 0.06, bevelSize: 0.06, curveSegments: 48 }), mat, 0, 0, z); };
  half(3.25, 0.25, brass, -0.2); half(2.95, 0.05, dark, 0.12);
  const face = new THREE.Mesh(new THREE.PlaneGeometry(5.8, 2.9), new THREE.MeshStandardMaterial({ roughness: 0.9, alphaTest: 0.5,
    emissive: 0xffffff, emissiveIntensity: 0.1, map: ctex(canvas(1160, 580, (x, w, h) => {
      x.beginPath(); x.arc(w / 2, h, 575, Math.PI, 0); x.closePath(); x.fillStyle = '#8d7276'; x.fill(); x.clip();
      strokes(x, w, h, { n: 700, seed: 5, len: [80, 260], wid: [30, 80], turn: 1.6, vary: 0.2 });
      x.fillStyle = '#1b1a1d'; x.strokeStyle = '#6e1719'; x.lineWidth = 10;
      x.beginPath(); x.arc(w / 2, h, 340, Math.PI, 0); x.stroke();
      x.font = '700 84px Grenze'; x.textAlign = 'center'; x.textBaseline = 'middle';
      NUM.forEach((n, i) => { const a = Math.PI * (1 - (i + 0.5) / 9); x.save(); x.translate(w / 2 + Math.cos(a) * 465, h - Math.sin(a) * 465);
        x.rotate(Math.PI / 2 - a); x.fillText(n, 0, 0); x.restore(); }); })) }));
  face.material.emissiveMap = face.material.map; face.position.set(0, 1.45, 0.27); dial.add(face);
  face.userData.soft = 0.5;                 // wskaźnik rozmyty jak reszta tła, ale numery Kręgów jeszcze się czyta
  const needle = new THREE.Group(); needle.position.z = 0.42; dial.add(needle);
  const ns = new THREE.Shape([[-0.13, -0.2], [0.13, -0.2], [0.05, 2.1], [0, 2.5], [-0.05, 2.1]].map((p) => new THREE.Vector2(...p)));
  add(needle, new THREE.ExtrudeGeometry(ns, { depth: 0.06, bevelSize: 0.02, bevelThickness: 0.02 }),
    new THREE.MeshStandardMaterial({ color: 0xac1717, roughness: 0.4, emissive: 0x500606 }), 0, 0, 0);
  add(needle, new THREE.SphereGeometry(0.34, 20, 12), brass, 0, 0, 0.05).scale.z = 0.6;

  // --- szyb: próg starego piętra, mur z odciskiem UNDEVIL, nadproże następnego
  const shaft = new THREE.Group(); scene.add(shaft);
  const brick = ctex(canvas(2048, 1536, (x, w, h) => { x.fillStyle = '#1b1a1d'; x.fillRect(0, 0, w, h); const bw = 256, bh = 96;
    for (let j = 0; j < 16; j++) for (let i = -1; i < 9; i++) { const q = r(), c = [104 + q * 34, 90 + q * 22, 104 + q * 26];
      if (r() < 0.16) { c[0] += 30; c[1] -= 30; c[2] -= 34; }
      x.fillStyle = `rgb(${c})`; x.fillRect(i * bw + (j % 2) * bw / 2 + 5, j * bh + 5, bw - 10 - r() * 5, bh - 10 - r() * 4); }
    strokes(x, w, h, { n: 3600, seed: 61, len: [50, 170], wid: [14, 40], turn: 0.25, vary: 0.3 }); }));
  const brickM = new THREE.MeshStandardMaterial({ map: brick, color: 0x8c8290, bumpMap: brick, bumpScale: 3, roughness: 0.95 });
  brick.repeat.set(1, 1);
  const wy = -5.4 - GAP / 2;
  const wall = add(shaft, new THREE.PlaneGeometry(24, 18), brickM, 0, wy, -0.35); wall.castShadow = false;
  for (const [y, h, m] of [[-5.4 - 0.55, 1.1, iron], [-5.4 - GAP + 0.55, 1.1, iron]]) { add(shaft, boxGeo(24, h - 0.16, 0.25, 0.08), m, 0, y, -0.3);
    for (let x = -11.5; x < 12; x += 1.15) add(shaft, riv, m, x, y, 0.06); }
  for (const x of [-8.2, 8.2]) { add(shaft, new THREE.CylinderGeometry(0.28, 0.28, GAP - 2, 16), iron, x, wy, -0.2);
    for (const y of [-6, 0, 6]) add(shaft, new THREE.CylinderGeometry(0.42, 0.42, 0.5, 16), brass, x, wy + y, -0.2); }
  const ink = add(shaft, new THREE.PlaneGeometry(12.6, 6.2), new THREE.MeshStandardMaterial({ transparent: true, depthWrite: false,
    roughness: 0.6, emissive: 0x4a0808, map: ctex(canvas(1440, 708, (x, w, h) => { x.drawImage(inkImg, 0, 124, 480, 236, 0, 0, w, h); })) }),
  0, wy, -0.3); ink.castShadow = false; ink.rotation.z = 0.06;
  for (const [x, y] of [[-6.6, 6.4], [6.6, -6.4]]) {   // lampy szybu
    add(shaft, new THREE.SphereGeometry(0.45, 20, 14), new THREE.MeshStandardMaterial({ color: 0x300505, emissive: PAL.alarm, emissiveIntensity: 3 }), x, wy + y, 0);
    const l = new THREE.PointLight(PAL.alarm, 46, 12, 1.8); l.position.set(x, wy + y, 1.2); shaft.add(l); }

  // --- krata harmonijkowa: słupki + nożyce, dwa skrzydła
  const NB = 6, LINK = 4.1, LV = [-4.3, -1.05, 2.2, 5.45];
  const post = boxGeo(0.14, 11.6, 0.2, 0.03), lead = boxGeo(0.42, 11.6, 0.34, 0.06), link = boxGeo(LINK, 0.13, 0.05, 0.015);
  const wings = [-1, 1].map((s) => { const posts = [...Array(NB)].map((_, i) => add(scene, i === NB - 1 ? lead : post, gateM, 0, 0, 0.75));
    const links = []; for (let i = 0; i < NB - 1; i++) for (const y of LV) for (const d of [-1, 1]) links.push({ i, y, d,
      m: add(scene, link, gateM, 0, y, d > 0 ? 0.66 : 1.02) });
    const pins = links.filter((l) => l.d > 0).map((l) => add(scene, riv, brass, 0, l.y, 1.12)); pins.forEach((p) => p.scale.setScalar(0.7));
    const knob = s < 0 ? add(scene, new THREE.SphereGeometry(0.34, 20, 14), brass, 0, -0.4, 1.4) : null;
    return { s, posts, links, pins, knob }; });
  function gate(shut) {                       // 0 – złożona za słupem, 1 – zwarta na środku
    for (const w of wings) { const w0 = lerp(0.14, 9.72 / (NB - 1), shut), base = lerp(11.5, 9.95, shut);
      const X = (i) => w.s * (base - i * w0);
      w.posts.forEach((p, i) => { p.position.x = X(i) + (i === NB - 1 ? w.s * 0.21 : 0); });
      const span2 = w0 * 1.0, an = Math.acos(Math.min(1, span2 / LINK * 1.02));
      w.links.forEach((l) => { l.m.position.x = (X(l.i) + X(l.i + 1)) / 2; l.m.rotation.z = l.d * an; });
      w.links.filter((l) => l.d > 0).forEach((l, i) => { w.pins[i].position.x = l.m.position.x; });
      if (w.knob) w.knob.position.x = X(NB - 1) + 0.0; }
  }

  function pose(f) {
    const pull = inOut(span(f, 0, HIT)), inn = inOut(span(f, STOP + 1, END - 0.4));
    const go = span(f, HIT + 1, STOP), q = go * go * go * (go * (go * 6 - 15) + 10);
    const bump = f > STOP ? 0.22 * Math.sin((f - STOP) * 1.5) * Math.exp(-(f - STOP) * 0.7) : 0;
    const start = f > HIT && f < HIT + 3 ? 0.12 * Math.sin((f - HIT) / 3 * Math.PI) : 0;
    const y = TRAVEL * q + bump - start;
    const jolt = q > 0 && q < 1 ? Math.sin(f * 2.1) * 0.05 : 0;
    const c = f <= COVER ? mixCam(SCREEN, VIEW, pull) : mixCam(VIEW, SCREEN, inn); c.tx += jolt; setCam(c);
    shaft.position.y = y; page.position.set(0, f <= COVER ? y : y - TRAVEL, 0);
    gate(f <= HIT ? Math.pow(span(f, 1, HIT), 1.7) : 1 - inOut(span(f, STOP - 0.5, STOP + 7)));
    needle.rotation.z = Math.PI / 2 - Math.PI * (0.5 + smooth(span(f, HIT + 1, STOP)) + (f > STOP ? 0.12 * Math.sin((f - STOP) * 2) * Math.exp(-(f - STOP) * 0.6) : 0)) / 9;
    return { k: f <= COVER ? smooth(span(f, 0, 6)) : 1 - smooth(span(f, END - 8, END - 1)), warp: f > STOP + 7.2 };
  }
  return api({ frames: END, stills: [HIT], pose, samples: 26 });
}
