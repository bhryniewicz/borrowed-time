// DATOWNIK LOSUJĄCY: stempel urzędowy z obrotowym bębnem 10 pól (klauzula losowa druku N-1). Aparat równoległy na wprost,
// 100 px gry = 1. Dwa rodzaje klatek: `body` – korpus z pustym okienkiem, `drum` – sam bęben w okienku (jeden okres
// = 36°, wszystkie pola tej samej barwy: jasne albo bordowe). Napisy i kolejność pól składa gra (credit_gamble_dater.gd).
import * as THREE from 'three';
import { envFrom, rng, accumulate, makeRenderer } from '../transitions/common.js';
import { surfaces, boxGeo } from '../transitions/office.js';

export const BODY = { w: 540, h: 620 }, WIN = { w: 372, h: 236, y: 2.06 }, PHASES = 18, SS = 2;
const AP = 1.42, FACE = 0.90, FW = 3.44;     // promień do pola, wysokość i szerokość pola

export function make() {
  const renderer = makeRenderer(BODY.w * SS, BODY.h * SS);
  renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMappingExposure = 1.05;
  const scene = new THREE.Scene(), cam = new THREE.OrthographicCamera(-1, 1, 1, -1, 0.1, 60);
  scene.environment = envFrom(renderer, 0x0d0b10, [[0xffeee4, 6, [-7, 9, 9], 7, 5], [0xef4a3a, 2.4, [12, -3, 6], 5, 9],
    [0x8f86a8, 3, [9, 10, 5], 6, 4]]);
  scene.environmentIntensity = 0.6;
  const lamp = (c, i) => { const l = new THREE.DirectionalLight(c, i); l.castShadow = true; l.shadow.mapSize.set(2048, 2048);
    const s = l.shadow.camera; s.left = s.bottom = -6; s.right = s.top = 6; s.near = 1; s.far = 60; l.shadow.bias = -0.0006;
    l.shadow.normalBias = 0.02; l.target.position.set(0, 2.6, 0); scene.add(l, l.target); return l; };
  const key = lamp(0xfff0e6, 3.4), dome = lamp(0xb4a8c8, 1.7);
  const { std } = surfaces(), body = new THREE.Group(), drum = new THREE.Group(); scene.add(body, drum);
  const wood = std([0.3, 0.1, 0.09], [2, 0.6], { rust: 0.6, rustCol: [0.2, 0.05, 0.06], metalness: 0.05, bumpScale: 1.4 });
  wood.roughness = 0.5;
  const iron = std([0.36, 0.35, 0.44], 0.3, { rust: 0.3 }), dark = std([0.17, 0.165, 0.2], 0.3, { rust: 0.2 });
  const brass = std([0.4, 0.28, 0.23], 0.4, { rust: 0.35, rustCol: [0.16, 0.09, 0.09], bumpScale: 2 });
  const put = (g, geo, mat, x, y, z) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z);
    m.castShadow = m.receiveShadow = true; g.add(m); return m; };
  const block = (w, h, d, mat, x, y, z, bv = 0.05) => put(body, boxGeo(w - bv * 2, h - bv * 2, d, bv), mat, x, y, z);

  // --- stopa z gumą i tuszem, belki, policzki
  block(4.2, 0.3, 1.6, new THREE.MeshStandardMaterial({ color: 0xb01616, roughness: 0.3, emissive: 0x3a0404 }), 0, 0.15, 0, 0.03);
  block(4.4, 0.5, 1.9, dark, 0, 0.46, 0, 0.07);
  block(4.6, 0.16, 2.0, brass, 0, 0.75, 0, 0.04);
  for (const s of [-1, 1]) block(0.42, 2.7, 1.9, dark, s * 2.12, 2.1, 0, 0.06);
  block(4.7, 0.42, 1.9, iron, 0, 3.56, 0, 0.08);
  block(2.2, 0.26, 1.6, dark, 0, 3.88, 0, 0.06);
  // --- ramka okienka z mosiądzu
  const fr = new THREE.Shape([[-2.04, -1.36], [2.04, -1.36], [2.04, 1.36], [-2.04, 1.36]].map((p) => new THREE.Vector2(...p)));
  const ww = WIN.w / 200 - 0.03, wh = WIN.h / 200 - 0.03;
  fr.holes.push(new THREE.Path([[-ww, -wh], [-ww, wh], [ww, wh], [ww, -wh]].map((p) => new THREE.Vector2(...p))));
  const bezel = put(body, new THREE.ExtrudeGeometry(fr, { depth: 0.16, bevelThickness: 0.05, bevelSize: 0.04, bevelSegments: 4 }),
    brass, 0, WIN.y, 2.0);
  for (const x of [-1.95, 1.95]) for (const y of [-1.24, 1.24])
    put(body, new THREE.SphereGeometry(0.075, 16, 10), iron, x, WIN.y + y, 2.2);
  for (const s of [-1, 1]) {                   // wskazówki pola wyniku
    const t = new THREE.Shape([[0, 0.17], [0.27, 0], [0, -0.17]].map((p) => new THREE.Vector2(...p)));
    const m = put(body, new THREE.ExtrudeGeometry(t, { depth: 0.08, bevelThickness: 0.03, bevelSize: 0.02 }),
      new THREE.MeshStandardMaterial({ color: 0xd01a1a, roughness: 0.35, emissive: 0x500505 }), s * -1.93, WIN.y, 2.26);
    if (s < 0) m.rotation.z = Math.PI;
    // pokrętło zapadki: karbowany walec na osi bębna
    const k = put(body, new THREE.CylinderGeometry(0.62, 0.62, 0.26, 24), iron, s * 2.5, WIN.y, 0.3); k.rotation.z = Math.PI / 2;
    for (let i = 0; i < 22; i++) { const a = i / 22 * Math.PI * 2;
      put(body, new THREE.BoxGeometry(0.24, 0.09, 0.09), brass, s * 2.5, WIN.y + Math.sin(a) * 0.64, 0.3 + Math.cos(a) * 0.64)
        .rotation.x = -a; }
  }
  // --- uchwyt toczony jak w undevil_stamp_tool
  const prof = [[0.95, 4.0], [0.98, 4.1], [0.8, 4.2], [0.62, 4.32], [0.44, 4.55], [0.4, 4.8], [0.46, 5.05], [0.62, 5.35], [0.7, 5.62],
    [0.64, 5.88], [0.42, 6.05], [0.2, 6.1], [0, 6.11]];
  const pts = new THREE.CatmullRomCurve3(prof.map((p) => new THREE.Vector3(p[0], p[1], 0))).getPoints(80)
    .map((p) => new THREE.Vector2(Math.max(0, p.x), p.y));
  put(body, new THREE.LatheGeometry(pts, 64), wood, 0, 0, 0.6);

  // --- bęben: 10 emaliowanych płytek na ciemnym rdzeniu, listwy zapadki między nimi
  const enamel = [std([0.86, 0.72, 0.66], 0.7, { rust: 0.1, rustCol: [0.36, 0.24, 0.22], metalness: 0.05, bumpScale: 1.6 }),
    std([0.42, 0.05, 0.055], 0.7, { rust: 0.15, rustCol: [0.16, 0.03, 0.04], metalness: 0.05, bumpScale: 1.6 })];
  enamel.forEach((m) => { m.roughness = 0.55; });
  const core = put(drum, new THREE.CylinderGeometry(1.36, 1.36, 3.8, 40), dark, 0, 0, 0); core.rotation.z = Math.PI / 2;
  const plates = [];
  for (let i = 0; i < 10; i++) { const g = new THREE.Group(); g.rotation.x = i * Math.PI / 5; drum.add(g);
    plates.push(put(g, boxGeo(FW, FACE - 0.1, 0.05, 0.035), enamel[0], 0, 0, AP - 0.05));
    const e = new THREE.Group(); e.rotation.x = Math.PI / 10; g.add(e);
    put(e, new THREE.BoxGeometry(3.7, 0.04, 0.1), brass, 0, 0, AP + 0.02); }
  drum.position.set(0, WIN.y, 0.35);
  const ghost = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false });   // cień ramki na bębnie
  const solid = bezel.material;

  function shot(kind, phase, colour, n) {
    const isBody = kind === 'body', r = rng(7);
    const w = isBody ? BODY.w : WIN.w, h = isBody ? BODY.h : WIN.h, y0 = isBody ? 0 : WIN.y - h / 200;
    renderer.setSize(w * SS, h * SS);
    cam.left = -w / 200; cam.right = w / 200; cam.bottom = y0; cam.top = y0 + h / 100; cam.position.set(0, 0, 20);
    cam.updateProjectionMatrix();
    drum.visible = !isBody; body.children.forEach((m) => { m.visible = isBody || m === bezel; });
    bezel.material = isBody ? solid : ghost;
    drum.rotation.x = phase / PHASES * Math.PI / 5; plates.forEach((p) => { p.material = enamel[colour]; });
    const o = accumulate(renderer, n, (i) => {
      key.position.set(-5 + (r() - 0.5) * 2, 12 + (r() - 0.5) * 2, 11 + (r() - 0.5) * 2);
      const an = i * 2.39996, el = 0.35 + (i + 0.5) / n; dome.position.set(Math.cos(an) * Math.cos(el) * 20,
        2 + Math.sin(an) * Math.cos(el) * 20, Math.sin(el) * 20);
      cam.setViewOffset(w * SS, h * SS, r() - 0.5, r() - 0.5, w * SS, h * SS); renderer.render(scene, cam); });
    const c = document.createElement('canvas'); c.width = o.w; c.height = o.h;
    const x = c.getContext('2d'), im = x.createImageData(o.w, o.h);
    for (let y = 0; y < o.h; y++) for (let i = 0; i < o.w; i++) { const s = ((o.h - 1 - y) * o.w + i) * 4, d = (y * o.w + i) * 4;
      const a = o.sum[s + 3]; for (let k = 0; k < 3; k++) im.data[d + k] = a > 0 ? o.sum[s + k] / a * 255 : 0; im.data[d + 3] = a; }
    x.putImageData(im, 0, 0); return c.toDataURL('image/png');
  }
  return { shot, PHASES };
}
