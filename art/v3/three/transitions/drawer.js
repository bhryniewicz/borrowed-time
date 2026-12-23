// SZUFLADA: ekran jest drukiem stojącym w otwartej szufladzie szafy na akta. Druk wpada między teczki, szuflada się
// zatrzaskuje (HIT = pełne zakrycie: ściana szuflad), kamera zjeżdża do innej, ta wyjeżdża i podaje nowy ekran.
import * as THREE from 'three';
import { PAL, rng, envFrom, CAM_Z } from './common.js';
import { rig, img, PAPER, formTex, paperMat, canvas, ctex, surfaces, boxGeo, mixCam, span, smooth, inOut, outCubic } from './office.js';

const HIT = 15, COVER = 16, END = 36;
const CW = 29, CH = 15.5, FW = 27.4, FH = 14;     // raster szafy i front szuflady
const OUT = 15, INZ = -3.2;                        // wysunięcie szuflady; druk za frontem
const A = [0, 0], B = [1, -1];                     // szuflady (kolumna, rząd)
const UP = FH / 2 + 6.4;                           // środek wysuniętego druku nad środkiem frontu
const at = (c) => [c[0] * CW, c[1] * CH];

export async function make() {
  const { renderer, scene, setCam, page, focus, api } = rig({ exposure: 1.05, keyPos: [-9, 13, 17], keyInt: 3.4,
    domeInt: 1.7, shadow: 34, dark: 0.7 });
  scene.environment = envFrom(renderer, 0x09070c, [[0xd8ccd8, 5, [-10, 12, 9], 9, 5], [PAL.alarm, 3, [13, -9, 8], 8, 7],
    [0x8f86a8, 3, [9, 12, 6], 6, 4]]);
  scene.environmentIntensity = 0.75;
  const { std } = surfaces(), r = rng(8);
  const L = 'assets/ui/level_select/';
  const [sheet, inkImg, kraft] = await Promise.all([`${L}level_order_sheet.png`, 'assets/ui/stamp/undevil_stamp.png',
    `${L}case/case_back.png`].map(img));
  const marks = await Promise.all([...Array(9)].map((_, i) => img(`${L}case/case_mark_${i + 1}.png`)));
  const iron = std([0.215, 0.21, 0.255], 0.11, { rust: 0.28, bumpScale: 3.5 });
  const rim = std([0.29, 0.285, 0.34], 0.2, { rust: 0.25 }), dark = std([0.13, 0.125, 0.16], 0.15, { rust: 0.3 });
  const brass = std([0.36, 0.25, 0.2], 0.4, { rust: 0.5, rustCol: [0.2, 0.08, 0.07] });

  // etykiety: papier druku, bordowy nagłówek, znak Kręgu; na szufladzie A pieczęć UNDEVIL
  const label = (k) => ctex(canvas(1100, 520, (x, w, h) => {
    x.drawImage(sheet, 20, 18, 500, 236, 0, 0, w, h);
    if (k < 0) { x.translate(w / 2, h * 0.58); x.rotate(-0.05); x.drawImage(inkImg, 0, 124, 480, 236, -375, -184, 750, 369); return; }
    const m = canvas(marks[k].width, marks[k].height, (g, a, b) => { g.drawImage(marks[k], 0, 0); g.globalCompositeOperation = 'source-in';
      g.fillStyle = '#6e1719'; g.fillRect(0, 0, a, b); }), s = 330; x.drawImage(m, 60, 140, s * m.width / m.height, s);
    x.fillStyle = 'rgba(27,26,29,.8)';
    for (let i = 0; i < 4; i++) { let u = 470; while (u < 1010) { const q = 20 + r() * 90; x.fillRect(u, 190 + i * 74, Math.min(q, 1020 - u), 9); u += q + 14; } }
  }));

  const add = (g, geo, mat, x, y, z) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z);
    m.castShadow = m.receiveShadow = true; g.add(m); return m; };
  const gPlate = boxGeo(FW - 0.5, FH - 0.5, 0.8, 0.25), gBar = boxGeo(FW - 2.6, 0.45, 0.25, 0.1);
  const gSide = boxGeo(0.45, FH - 2.6, 0.25, 0.1), gHold = boxGeo(13.2, 6.7, 0.35, 0.12), gLab = new THREE.PlaneGeometry(12, 5.67);
  const gRiv = new THREE.SphereGeometry(0.3, 16, 10);
  const grip = new THREE.TubeGeometry(new THREE.CatmullRomCurve3([[-3.4, 0, 0], [-3.2, -0.1, 1.2], [-1.6, -0.25, 1.75],
    [1.6, -0.25, 1.75], [3.2, -0.1, 1.2], [3.4, 0, 0]].map((p) => new THREE.Vector3(...p))), 40, 0.38, 12);
  function front(k) {
    const g = new THREE.Group();
    add(g, gPlate, iron, 0, 0, -0.8);
    for (const s of [-1, 1]) { add(g, gBar, rim, 0, s * (FH / 2 - 1.1), 0.2); add(g, gSide, rim, s * (FW / 2 - 1.1), 0, 0.2);
      add(g, boxGeo(0.9, 1.3, 0.2, 0.08), rim, s * 3.4, -4.25, 0.2);
      for (const t of [-1, 1]) add(g, gRiv, rim, s * (FW / 2 - 1.1), t * (FH / 2 - 1.1), 0.62);
      for (const t of [-1, 1]) add(g, gRiv, brass, s * 7.0, 1.5 + t * 2.1, 0.45).scale.setScalar(0.7); }
    add(g, gHold, brass, 0, 1.5, 0.15);
    const lm = paperMat(label(k)); const l = add(g, gLab, lm, 0, 1.5, 0.66); l.castShadow = false;
    add(g, grip, brass, 0, -4.2, 0.4);
    return g;
  }
  // szafa: rama i zamknięte szuflady
  const rows = [2, 1, 0, -1, -2, -3], cols = [-2, -1, 0, 1, 2, 3];
  const same = (p, q) => p[0] === q[0] && p[1] === q[1];
  for (const c of cols) for (const w of rows) {
    if (same([c, w], A) || same([c, w], B)) continue;
    const g = front(((c * 5 + w * 2) % 9 + 9) % 9); const [x, y] = at([c, w]); g.position.set(x, y, 0); scene.add(g);
  }
  for (const w of [...rows, 3]) { const m = add(scene, boxGeo(200, CH - FH - 0.1, 1.0, 0.12), rim, 0, (w - 0.5) * CH, -0.75); m.castShadow = false; }
  for (const c of [...cols, 4]) add(scene, boxGeo(CW - FW - 0.1, 110, 1.0, 0.12), rim, (c - 0.5) * CW, 0, -0.65);
  add(scene, new THREE.PlaneGeometry(220, 130), new THREE.MeshStandardMaterial({ color: 0x050407, roughness: 1 }), 0, 0, -26);

  // ruchome szuflady: front, boki, dno, teczki z zakładkami
  const fold = (seed) => { const q = rng(seed); return paperMat(ctex(canvas(920, 1040, (x, w, h) => {
    x.drawImage(kraft, 11, 12, 342, 389, 0, 0, w, h); x.globalCompositeOperation = 'source-atop';
    x.fillStyle = `rgba(${40 + q() * 40},${20 + q() * 10},${22 + q() * 10},${0.25 + q() * 0.3})`; x.fillRect(0, 0, w, h); })),
  { alphaTest: 0.5, side: THREE.DoubleSide }); };
  const folds = [fold(1), fold(2), fold(3)];
  function drawer(c, k) {
    const g = new THREE.Group(), [x, y] = at(c); g.position.set(x, y, 0); scene.add(g); g.add(front(k));
    for (const s of [-1, 1]) add(g, new THREE.BoxGeometry(0.4, FH - 3.6, 24), dark, s * (FW / 2 - 0.9), -0.9, -12.8);
    add(g, new THREE.BoxGeometry(FW - 2, 0.4, 24), dark, 0, -FH / 2 + 1, -12.8);
    for (let i = 0; i < 13; i++) { const z = i === 0 ? -1.6 : -4.4 - i * 1.35, f = i % 3, m = add(g, new THREE.PlaneGeometry(23.6, 12.6), folds[f],
      (r() - 0.5) * 0.7, 0.1 + r() * 0.9 - (i === 0 ? 1.2 : 0), z); m.rotation.x = -0.06 - r() * 0.05; if (f === 1) m.rotation.y = Math.PI; }
    return g;
  }
  const dA = drawer(A, -1), dB = drawer(B, 1);
  // druk z ekranem
  const LOW = -7.7, ph = PAPER.y1 - PAPER.y0;       // druk ucięty tuż pod krawędzią frontu, żeby nie wystawał spod szuflady
  const dg = new THREE.PlaneGeometry(PAPER.x1 - PAPER.x0, PAPER.y1 - LOW), du0 = dg.attributes.uv;
  for (let i = 0; i < 4; i++) if (du0.getY(i) < 0.5) du0.setY(i, (LOW - PAPER.y0) / ph);
  const doc = new THREE.Mesh(dg, paperMat(formTex(sheet), { alphaTest: 0.5, side: THREE.DoubleSide }));
  doc.castShadow = doc.receiveShadow = true; scene.add(doc);
  const red = new THREE.PointLight(PAL.alarm, 620, 70, 1.8); scene.add(red);
  const dust = new THREE.InstancedMesh(new THREE.SphereGeometry(0.1, 6, 5), new THREE.MeshStandardMaterial({ color: 0xb18b8b,
    roughness: 1 }), 120); dust.frustumCulled = false; scene.add(dust);
  const du = [...Array(120)].map(() => { const e = r() * 4 | 0, u = r() - 0.5; return { p: e < 2 ? [u * FW, (e - 0.5) * FH, 0.4]
    : [(e - 2.5) * FW, u * FH, 0.4], v: [(r() - 0.5) * 14, (r() - 0.2) * 9, 6 + r() * 22], s: 0.3 + r() * 1.2 }; });

  const [ax, ay] = at(A), [bx, by] = at(B), z0 = OUT + INZ;
  const scr = (x, y) => ({ tx: x, ty: y + UP, tz: z0, dist: CAM_Z, tilt: 0, yaw: 0, roll: 0 });
  const viewA = { tx: ax + 1, ty: ay + 4.2, tz: 7, dist: 38, tilt: -0.36, yaw: 0.2, roll: 0.02 };
  const wallA = { tx: ax, ty: ay, tz: 0, dist: 33, tilt: -0.05, yaw: 0.0, roll: 0 };
  const wallB = { tx: bx, ty: by + 1, tz: 0, dist: 33, tilt: -0.08, yaw: 0, roll: 0 };
  const viewB = { tx: bx, ty: by + 5, tz: 7, dist: 37, tilt: -0.34, yaw: -0.18, roll: -0.02 };

  function pose(f) {
    const pre = f <= COVER;
    let cam;
    if (pre) cam = mixCam(mixCam(scr(ax, ay), viewA, inOut(span(f, 0, 8.5))), wallA, smooth(span(f, 8, HIT + 0.3)));
    else { const pan = inOut(span(f, COVER + 0.4, 23)), go = smooth(span(f, 20, 27)), inn = inOut(span(f, 24.5, END - 0.4));
      cam = mixCam(mixCam(mixCam(wallA, wallB, pan), viewB, go), scr(bx, by), inn); }
    setCam(cam);
    const slam = Math.pow(span(f, 8.5, HIT), 2.2), back = f > HIT ? 0.5 * Math.sin(Math.min(1, (f - HIT) / 3) * Math.PI) : 0;
    dA.position.z = pre ? OUT * (1 - slam) + back : 0;
    const open = outCubic(span(f, 19.5, 27)); dB.position.z = OUT * open;
    // druk: wpada do A, wysuwa się z B
    const drop = Math.pow(span(f, 4.5, 10.5), 1.8), rise = outCubic(span(f, 22.5, 30.5));
    const x = pre ? ax : bx, y = (pre ? ay : by) + UP - 14.2 * (pre ? drop : 1 - rise), z = (pre ? dA : dB).position.z + INZ;
    page.position.set(x, y, z); doc.position.set(x + (PAPER.x0 + PAPER.x1) / 2, y + (LOW + PAPER.y1) / 2, z - 0.03);
    page.visible = doc.visible = pre ? f < HIT : f > 21;
    focus.set(cam.tx, cam.ty, 0); red.position.set(cam.tx + 17, cam.ty - 15, 17);
    const t = Math.max(0, f - HIT) / 30;
    du.forEach((d, i) => { const s = f > HIT && f < HIT + 9 ? d.s * (1 - (f - HIT) / 9) : 0;
      dust.setMatrixAt(i, new THREE.Matrix4().makeScale(s, s, s).setPosition(d.p[0] + d.v[0] * t, d.p[1] + d.v[1] * t - 20 * t * t,
        d.p[2] + d.v[2] * t)); });
    dust.instanceMatrix.needsUpdate = true;
    return { k: pre ? smooth(span(f, 0, 6)) : 1 - smooth(span(f, END - 8, END - 1)), warp: f < 4.5 || f > 30.5 };
  }
  return api({ frames: END, stills: [COVER], pose, samples: 34 });
}
