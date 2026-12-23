// PIECZĄTKA: ekran okazuje się zdjęciem na druku UNDEVIL leżącym w teczce; stempel uderza (HIT), odcisk i krople tuszu,
// okładka teczki przewija się nad drukiem (COVER = pełne zakrycie), po podmianie odwija się i odsłania nowy ekran.
import * as THREE from 'three';
import { PAL, rng, fbm, envFrom } from './common.js';
import { rig, img, canvas, ctex, fibre, surfaces, boxGeo, SCREEN, mixCam, span, smooth, inOut, outCubic, lerp }
  from './office.js';

const HIT = 10, COVER = 23, END = 36;
const PAPER = { x0: -10.7, x1: 10.7, y0: -13.4, y1: 7.5 };   // druk wokół ekranu 19,2 × 10,8
const AT = { x: 4.3, y: -8.6, rot: 0.13, w: 9.6 };              // odcisk
const FOLD = { x0: -11.9, x1: 12.0, y0: -14.6, y1: 8.7 };
const VIEW = { tx: 1.6, ty: -4.3, tz: 0, dist: 31, tilt: 0.56, yaw: 0, roll: -0.035 };
const CLOSEUP = { tx: 0.05, ty: -3.0, tz: 0.4, dist: 15.2, tilt: 0, yaw: 0, roll: 0 };

export async function make() {
  const { renderer, scene, setCam, page, api } = rig({ exposure: 0.92, keyInt: 3.6, domeInt: 1.9 });
  scene.environment = envFrom(renderer, 0x0a080c, [[0xe8d8d0, 5, [-9, 11, 10], 8, 5], [PAL.alarm, 2.6, [14, -8, 7], 7, 7],
    [0x8f86a8, 3, [10, 12, 4], 6, 4]]);
  scene.environmentIntensity = 0.4;
  const { std } = surfaces(), r = rng(4);
  const [sheet, inkImg, kraft, deskImg, seal, doc] = await Promise.all(['assets/ui/level_select/level_order_sheet.png',
    'assets/ui/stamp/undevil_stamp.png', 'assets/ui/level_select/case/case_back.png',
    'assets/sprites/v3/scar_tree/desk-bg.png', 'assets/ui/level_select/case/case_seal_1.png',
    'assets/ui/level_select/case/case_doc.png'].map(img));
  const plane = (w, h, mat, x, y, z, rot = 0) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), mat);
    m.position.set(x, y, z); m.rotation.z = rot; m.receiveShadow = true; scene.add(m); return m; };
  const paperMat = (map, o = {}) => new THREE.MeshStandardMaterial({ map, color: 0xf0e2d2, roughness: 0.92, metalness: 0,
    envMapIntensity: 0.5, ...o });

  // --- biurko: deski z gry + słoje
  const dt = ctex(canvas(2048, 1152, (x, w, h) => { x.filter = 'brightness(1.5)'; x.drawImage(deskImg, 0, 0, w, h);
    x.filter = 'none'; fibre(x, w, h, 0.9, 41, 9); }));
  const desk = plane(96, 54, new THREE.MeshStandardMaterial({ map: dt, roughness: 0.8, metalness: 0,
    envMapIntensity: 0.25 }), 0, -4, -0.7);
  desk.castShadow = false;

  // --- druk: papier z gry (nagłówek, włókna, poszarpany brzeg), ramka zdjęcia, pole pieczęci
  const pw = PAPER.x1 - PAPER.x0, ph = PAPER.y1 - PAPER.y0, K = 96;
  const px = (v) => (v - PAPER.x0) * K, py = (v) => (PAPER.y1 - v) * K;
  const form = ctex(canvas(pw * K, ph * K, (x, w, h) => {
    x.drawImage(sheet, 2, 1, 536, 802, 0, 0, w, h); 
    x.strokeStyle = '#6e1719'; x.fillStyle = '#6e1719'; x.lineWidth = 5;
    x.strokeRect(px(-9.6) - 10, py(5.4) - 10, 19.2 * K + 20, 10.8 * K + 20);
    x.fillRect(px(-9.7), py(-6.15), 19.4 * K, 5);
    x.globalAlpha = 0.55;
    for (const y of [-7.6, -8.7, -9.8, -10.9]) { x.beginPath(); x.setLineDash([4, 9]); x.lineWidth = 4;
      x.moveTo(px(-9.5), py(y)); x.lineTo(px(-1.2), py(y)); x.stroke(); }
    x.globalAlpha = 0.9; x.setLineDash([34, 16]); x.lineWidth = 5;
    x.strokeRect(px(-0.3), py(-6.75), 9.6 * K, 5.0 * K);
  }));
  const formMat = paperMat(form, { alphaTest: 0.5, side: THREE.DoubleSide });
  const paper = plane(pw, ph, formMat, (PAPER.x0 + PAPER.x1) / 2, (PAPER.y0 + PAPER.y1) / 2, -0.03);
  paper.castShadow = true;
  for (const [x, y, a] of [[1.0, -0.6, 0.035], [-0.6, -1.0, -0.028]]) {  // druki pod spodem
    const p = plane(pw, ph, formMat, x * 0.6 + 0.1, (PAPER.y0 + PAPER.y1) / 2 + y * 0.4, -0.12 - Math.abs(a), a); p.castShadow = true; }

  // --- teczka: tył (nieruchomy) i okładka zawijana na walec
  const fw = FOLD.x1 - FOLD.x0, fh = FOLD.y1 - FOLD.y0;
  const kraftCanvas = (extra) => canvas(1840, 1794, (x, w, h) => { x.drawImage(kraft, 14, 52, 334, 340, 0, 0, w, h);
    x.globalCompositeOperation = 'multiply'; x.fillStyle = '#a08c84'; x.fillRect(0, 0, w, h);
    x.globalCompositeOperation = 'source-over'; fibre(x, w, h, 0.28, 23, 3);
    if (extra) extra(x, w, h); });
  const back = new THREE.Mesh(boxGeo(fw, fh, 0.12, 0.04), paperMat(ctex(kraftCanvas()), {}));
  back.material.map.repeat.set(1 / fw, 1 / fh); back.material.map.offset.set(0.5, 0.5);
  back.position.set((FOLD.x0 + FOLD.x1) / 2, (FOLD.y0 + FOLD.y1) / 2, -0.55); back.receiveShadow = back.castShadow = true;
  scene.add(back);
  const U = 1840 / fw, cx = (v) => (v - FOLD.x0) * U, cy = (v) => (FOLD.y1 - v) * U;
  const cover = ctex(kraftCanvas((x) => {
    // naklejka z papieru druku, odcisk UNDEVIL i lak
    x.save(); x.translate(cx(0.05), cy(-3.0)); x.rotate(-0.012);
    x.shadowColor = 'rgba(27,20,20,.75)'; x.shadowBlur = 16; x.shadowOffsetY = 7;
    x.drawImage(sheet, 30, 60, 480, 235, -7.4 * U, -3.9 * U, 14.8 * U, 7.8 * U); x.shadowColor = 'transparent';
    x.strokeStyle = '#6e1719'; x.lineWidth = 4; x.strokeRect(-7.0 * U, -3.5 * U, 14 * U, 7 * U);
    x.lineWidth = 2; x.strokeRect(-6.85 * U, -3.35 * U, 13.7 * U, 6.7 * U);
    x.rotate(-0.07); x.drawImage(inkImg, 0, 124, 480, 236, -5.9 * U, -2.9 * U, 11.8 * U, 5.8 * U); x.rotate(0.07);
    x.shadowColor = 'rgba(27,20,20,.8)'; x.shadowBlur = 14; x.shadowOffsetY = 8;
    x.drawImage(seal, 12, 14, 102, 98, 5.3 * U, 1.7 * U, 3.4 * U, 3.3 * U); x.restore();
  }));
  const inside = ctex(kraftCanvas((x, w) => { x.save(); x.translate(w, 0); x.scale(-1, 1);
    x.shadowColor = 'rgba(27,20,20,.7)'; x.shadowBlur = 14; x.shadowOffsetY = 6;
    x.translate(cx(-1), cy(-2.4)); x.rotate(0.03); x.drawImage(doc, 12, 12, 160, 330, -5 * U, -8.6 * U, 9 * U, 17.2 * U);
    x.restore(); }));
  const NX = 150, NY = 24, cg = new THREE.PlaneGeometry(fw, fh, NX, NY);
  const flat = cg.attributes.position.array.slice();
  const mOut = paperMat(cover, { side: THREE.FrontSide }), mIn = paperMat(inside, { side: THREE.BackSide });
  for (const m of [mOut, mIn]) { m.shadowSide = THREE.DoubleSide; const me = new THREE.Mesh(cg, m); me.castShadow = me.receiveShadow = true;
    me.position.z = 0.3; me.frustumCulled = false; scene.add(me); }
  function curl(c, R, phi) {                // c – linia zagięcia; na prawo od niej okładka jest przewinięta w lewo
    const p = cg.attributes.position, n = cg.attributes.normal, cs = Math.cos(phi), sn = Math.sin(phi);
    const mx = (FOLD.x0 + FOLD.x1) / 2, my = (FOLD.y0 + FOLD.y1) / 2;
    for (let i = 0; i < p.count; i++) {
      const x = flat[i * 3] + mx, y = flat[i * 3 + 1] + my, d = x * cs + (y - my) * sn, e = d - c;
      let nd = d, z = 0, nx = 0, nz = 1;
      if (e > 0) { const th = Math.min(Math.PI, e / R); nd = c + R * Math.sin(th) - Math.max(0, e - Math.PI * R);
        z = R * (1 - Math.cos(th)); nx = -Math.sin(th); nz = Math.cos(th); }
      p.setXYZ(i, x + (nd - d) * cs, y + (nd - d) * sn, z);
      n.setXYZ(i, nx * cs, nx * sn, nz);
    }
    p.needsUpdate = n.needsUpdate = true;
  }

  // --- odcisk i rozbryzg na druku
  const inkMat = (map, o = {}) => new THREE.MeshStandardMaterial({ map, transparent: true, depthWrite: false, roughness: 0.35,
    metalness: 0, envMapIntensity: 0.8, emissive: 0x5a0808, emissiveIntensity: 0.5, ...o });
  const imprint = plane(AT.w, AT.w * 236 / 480, inkMat(ctex(canvas(1440, 708, (x, w, h) => {
    x.imageSmoothingQuality = 'high'; x.drawImage(inkImg, 0, 124, 480, 236, 0, 0, w, h); }))), AT.x, AT.y, 0.03, AT.rot);
  const splat = plane(22, 16, inkMat(ctex(canvas(1408, 1024, (x, w, h) => {
    const q = rng(19); x.fillStyle = '#ac1717'; x.translate(w / 2, h / 2);
    for (let i = 0; i < 150; i++) {
      const a = q() * Math.PI * 2, e = 1 + Math.pow(q(), 2.2) * 1.25, l = Math.pow(q(), 3) * 9 + 1.5;
      const bx = Math.cos(a) * 330 * e, by = Math.sin(a) * 175 * e;
      x.save(); x.translate(bx, by); x.rotate(a); x.beginPath(); x.ellipse(0, 0, l * (1 + q() * 2.4), l, 0, 0, 7); x.fill();
      if (q() < 0.2) { x.beginPath(); x.ellipse(l * 4 + 6, 0, l * 0.5, l * 0.4, 0, 0, 7); x.fill(); }
      x.restore(); } }))), AT.x, AT.y, 0.035, AT.rot);

  // --- stempel: trzonek toczony (drewno bordo), żelazny kołnierz, podstawa, guma z tuszem
  const tool = new THREE.Group(); scene.add(tool);
  const wood = std([0.3, 0.1, 0.09], [2, 0.6], { rust: 0.6, rustCol: [0.2, 0.05, 0.06], metalness: 0.05, bumpScale: 1.4 });
  wood.roughness = 0.55;
  const iron = std([0.34, 0.33, 0.42], 0.25, { rust: 0.35 }), dark = std([0.16, 0.155, 0.19], 0.25, { rust: 0.25 });
  const part = (geo, mat, z) => { const m = new THREE.Mesh(geo, mat); m.position.z = z; m.castShadow = m.receiveShadow = true;
    tool.add(m); return m; };
  const rbox = (w, h, d, rad, bv) => { const s = new THREE.Shape(), a = w / 2 - rad, b = h / 2 - rad;
    s.absarc(a, b, rad, 0, Math.PI / 2); s.absarc(-a, b, rad, Math.PI / 2, Math.PI);
    s.absarc(-a, -b, rad, Math.PI, Math.PI * 1.5); s.absarc(a, -b, rad, Math.PI * 1.5, Math.PI * 2);
    return new THREE.ExtrudeGeometry(s, { depth: d, bevelThickness: bv, bevelSize: bv, bevelSegments: 4, curveSegments: 10 }); };
  part(rbox(10.0, 5.0, 0.3, 0.5, 0.05), new THREE.MeshStandardMaterial({ color: 0xac1717, roughness: 0.25,
    emissive: 0x4a0505 }), 0.05);
  part(rbox(10.3, 5.3, 1.15, 0.7, 0.12), dark, 0.5);
  part(rbox(9.0, 4.3, 0.5, 0.7, 0.2), iron, 1.85);
  const prof = [[0, 2.4], [1.9, 2.4], [1.95, 2.7], [1.75, 2.95], [1.55, 3.0], [1.62, 3.3], [1.35, 3.7], [1.0, 4.6], [0.86, 5.6],
    [0.95, 6.7], [1.35, 7.8], [1.72, 8.8], [1.8, 9.6], [1.62, 10.4], [1.1, 11.0], [0.5, 11.25], [0, 11.3]];
  const curve = new THREE.CatmullRomCurve3(prof.slice(5).map((p) => new THREE.Vector3(p[0], p[1], 0)));
  const hp = curve.getPoints(60).map((p) => new THREE.Vector2(Math.max(0, p.x), p.y));
  const h1 = part(new THREE.LatheGeometry(hp, 48), wood, 0); h1.rotation.x = Math.PI / 2;
  const h2 = part(new THREE.LatheGeometry(prof.slice(0, 6).map((p) => new THREE.Vector2(...p)), 48), iron, 0);
  h2.rotation.x = Math.PI / 2;
  for (const [x, y] of [[-3.9, -1.5], [3.9, -1.5], [-3.9, 1.5], [3.9, 1.5]]) {
    const v = part(new THREE.SphereGeometry(0.24, 16, 10), iron, 2.55); v.position.x = x; v.position.y = y; }

  // --- krople tuszu
  const N = 90, drops = new THREE.InstancedMesh(new THREE.SphereGeometry(0.17, 10, 8), new THREE.MeshStandardMaterial({
    color: 0xb01414, roughness: 0.2, emissive: 0x500606 }), N);
  drops.castShadow = true; drops.frustumCulled = false; scene.add(drops);
  const dd = [...Array(N)].map(() => { const a = r() * Math.PI * 2, s = 10 + r() * 26;
    return { p: new THREE.Vector3(AT.x + Math.cos(a) * 4.8, AT.y + Math.sin(a) * 2.5, 0.2),
      v: new THREE.Vector3(Math.cos(a) * s, Math.sin(a) * s, 6 + r() * 24), s: 0.35 + Math.pow(r(), 2) * 1.5 }; });

  const red = new THREE.PointLight(PAL.alarm, 240, 40, 1.8); red.position.set(17, -14, 7); scene.add(red);

  function pose(f) {
    const pull = inOut(span(f, 0, HIT - 1)), zoom = smooth(span(f, 15, COVER)), out = inOut(span(f, COVER + 1.5, END));
    setCam(f <= COVER ? mixCam(mixCam(SCREEN, VIEW, pull), CLOSEUP, zoom) : mixCam(CLOSEUP, SCREEN, out));
    // stempel: spada z góry kadru, uderza w HIT, odskakuje i odjeżdża
    const fall = Math.pow(span(f, 3.5, HIT), 2.3), up = span(f, HIT + 2.2, HIT + 8);
    const hi = f < HIT ? 1 - fall : Math.pow(up, 1.7);
    tool.visible = f > 3 && f < HIT + 8;
    tool.position.set(AT.x + hi * (f < HIT ? 5 : 16), AT.y + hi * (f < HIT ? -3 : 3), hi * 27);
    tool.rotation.set(hi * -0.35, hi * (f < HIT ? 0.5 : 0.8), AT.rot + hi * 0.5);
    const inked = f >= HIT;
    imprint.visible = inked && f < COVER; splat.visible = inked && f < COVER;
    const s = span(f, HIT, HIT + 2); splat.scale.setScalar(lerp(0.72, 1, outCubic(s)));
    const t = Math.max(0, f - HIT) / 30;
    dd.forEach((d, i) => { const z = d.p.z + d.v.z * t - 95 * t * t, on = inked && t > 0.001 && z > 0 && f < COVER ? d.s : 0;
      drops.setMatrixAt(i, new THREE.Matrix4().makeScale(on, on, on).setPosition(d.p.x + d.v.x * t, d.p.y + d.v.y * t, z)); });
    drops.instanceMatrix.needsUpdate = true;
    // okładka: zamyka się z lewej na prawo, otwiera z powrotem
    const shut = f <= COVER ? smooth(span(f, 12.5, COVER - 0.6)) : 1 - smooth(span(f, COVER + 0.6, COVER + 10));
    const c = lerp(FOLD.x0 - 2.2, FOLD.x1 + 4.0, shut);
    curl(c, lerp(0.5, 3.1, Math.min(1, shut * 4)), 0.16);
    page.position.z = 0;
    return { k: f <= COVER ? smooth(span(f, 0, 6)) : 1 - smooth(span(f, END - 8, END - 1)),
      warp: f <= COVER ? pull < 1 || zoom > 0 : true };
  }
  return api({ frames: END, stills: [HIT, COVER], pose, samples: 28 });
}
