// BRAMA LOCHU: cofamy się przez łukowy kamienny portal, brona spada i wbija kolce w próg (HIT); stary ekran gaśnie za
// prętami (COVER). Krata szarpie w górę na łańcuchach, za nią łuk za łukiem schody w dół w zgniłozielonej mgle (jak okno
// w menu_office), czerwone zostają tylko znicze; wchodzimy pod kolcami, a na dole schodów jaśnieje nowy ekran.
// Korytarz to płaskie dekoracje jedna za drugą (im dalej, tym jaśniejsza mgła) – jak plany na ilustracjach gry.
import * as THREE from 'three';
import { rng, CAM_Z } from './common.js';
import { rig, canvas, ctex, strokes, surfaces, matte, blot, boxGeo, span, smooth, inOut, lerp } from './office.js';

const HIT = 7, COVER = 12, LIFTED = 23, LAST = 36;       // chwile ruchu (przed zwolnieniem)
const END = 44, SLOW = [13, END];                        // klatki taśmy; między SLOW czas zwalnia (krata, schody)
/** Klatka taśmy → chwila ruchu: po COVER łagodne zwolnienie, żeby schody było widać dłużej. */
const ease = (n) => { const [a, b] = SLOW, q = span(n, a, b); return n - (END - LAST) * (q - Math.sin(2 * Math.PI * q) / (2 * Math.PI)); };
const PZ = 16, FLOOR = -4.2, R = 3.5, SPRING = 1.1;      // portal: głębokość, próg, półszerokość, początek łuku
const DROP = 5.4, FAR = -5, ENDZ = -7;                   // korytarz: o ile schodzi, ostatni łuk, koniec drogi kamery
const LIFT_H = 6.5;

/** Zarys przejścia: prosto w górę i półkolem. */
function door(r, y0, ys, path = new THREE.Path()) {
  path.moveTo(-r, y0); path.lineTo(-r, ys); path.absarc(0, ys, r, Math.PI, 0, true); path.lineTo(r, y0); path.closePath(); return path;
}

export async function make() {
  const { scene, setCam, page, key, dome, focus, api } = rig({ exposure: 1.1, keyPos: [-7, 10, 15], keyInt: 1.5, domeInt: 1.5,
    shadow: 14, dark: 0.45 });
  key.color.set(0xcfc4e4); focus.set(0, 0, PZ); key.castShadow = dome.castShadow = false;
  const r = rng(33), { paint } = surfaces();
  const add = (g, geo, mat, x, y, z, soft = 0.95, tool = 0) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, y, z);
    m.receiveShadow = true; m.userData = { soft, tool }; g.add(m); return m; };

  // --- portal: mur z wielkich bloków, klińce łuku, posadzka
  const front = new THREE.Group(); scene.add(front);
  const U = 40, wallT = ctex(canvas(2048, 2048, (x, w, h) => { const k = w / U; x.fillStyle = '#17141c'; x.fillRect(0, 0, w, h);
    const rows = [1.5, 1.15, 1.75, 1.3, 1.6, 1.05], blocks = [];                      // bloki malowane, potem fugi i światło na górnej krawędzi
    for (let j = 0, y = 0; y < h; j++) { const bh = rows[j % 6] * k; for (let px = -r() * 3 * k; px < w;) { const bw = (1.5 + r() * 2.3) * k; blocks.push([px, y, bw, bh, r()]); px += bw; } y += bh; }
    for (const [bx, by, bw, bh, q] of blocks) { x.fillStyle = `rgb(${54 + q * 34},${47 + q * 30},${64 + q * 36})`; x.fillRect(bx, by, bw, bh); }
    strokes(x, w, h, { n: 2600, seed: 9, len: [30, 90], wid: [14, 34], turn: 0.7, vary: 0.22 });
    for (const [bx, by, bw, bh] of blocks) { const j = () => (r() - 0.5) * 10; x.strokeStyle = 'rgba(16,13,21,.85)'; x.lineWidth = 5 + r() * 4; x.lineJoin = 'round';
      x.beginPath(); x.moveTo(bx + j(), by + j()); x.lineTo(bx + bw + j(), by + j()); x.lineTo(bx + bw + j(), by + bh + j()); x.lineTo(bx + j(), by + bh + j()); x.closePath(); x.stroke();
      x.strokeStyle = 'rgba(140,124,154,.28)'; x.lineWidth = 7; x.beginPath(); x.moveTo(bx + 12, by + 11 + j() / 2); x.lineTo(bx + bw - 14, by + 11 + j() / 2); x.stroke(); } }));
  wallT.repeat.set(1 / U, 1 / U); wallT.offset.set(0.5, 0.31);
  const wallM = new THREE.MeshStandardMaterial({ map: wallT, roughness: 1 });
  const ws = new THREE.Shape([[-30, FLOOR], [30, FLOOR], [30, 18], [-30, 18]].map((p) => new THREE.Vector2(...p)));
  ws.holes.push(door(R, FLOOR, SPRING)); ws.holes[0].autoClose = true;
  add(front, new THREE.ExtrudeGeometry(ws, { depth: 2.2, bevelEnabled: false, curveSegments: 32 }), wallM, 0, 0, PZ - 1.2, 0.4, 0.4);
  const ringM = [0x776c89, 0x675d76, 0x82768f, 0x5c536b].map((c) => paint(c, 0.3, { stains: 2, metalness: 0, roughness: 1 }));
  const T = 1.25, NV = 11;
  for (let i = 0; i < NV; i++) {                          // klińce, zwornik wystaje
    const a = Math.PI * i / NV + 0.026, b = Math.PI * (i + 1) / NV - 0.026, top = i === (NV - 1) / 2, t = T + (top ? 0.55 : (r() - 0.5) * 0.24);
    const s = new THREE.Shape(); s.absarc(0, 0, R - 0.06, a, b); s.absarc(0, 0, R + t, b, a, true); s.closePath();
    add(front, new THREE.ExtrudeGeometry(s, { depth: top ? 0.75 : 0.45, bevelSize: 0.05, bevelThickness: 0.08, curveSegments: 6 }),
      ringM[(i * 3) % 4], 0, SPRING, PZ + 0.9, 0.3, 0.6);  }
  for (const s of [-1, 1]) for (let i = 0, y = FLOOR; i < 4; i++) { const h = (SPRING - FLOOR) / 4, w = T + (i % 2 ? 0.45 : 0);
    const m = add(front, boxGeo(w - 0.12, h - 0.18, 0.45, 0.06), ringM[(i + (s > 0 ? 2 : 0)) % 4], s * (R + w / 2 - 0.03), y + h / 2, PZ + 0.9, 0.3, 0.6);
     y += h; }
  const slab = ctex(canvas(1024, 1024, (x, w, h) => { x.fillStyle = '#1a1620'; x.fillRect(0, 0, w, h);
    for (let j = 0; j < 8; j++) for (let i = -1; i < 6; i++) { const q = r(); x.fillStyle = `rgb(${38 + q * 20},${32 + q * 16},${44 + q * 20})`;
      x.fillRect(i * 200 + (j % 2) * 90 + 4, j * 128 + 4, 190, 119); }
    strokes(x, w, h, { n: 1200, seed: 12, len: [60, 200], wid: [18, 44], turn: 0.3, vary: 0.3 }); }));
  slab.repeat.set(2.2, 1.1);
  const floor = add(front, new THREE.PlaneGeometry(60, 26), new THREE.MeshStandardMaterial({ map: slab, roughness: 1 }), 0, FLOOR, PZ + 11.8);
  floor.rotation.x = -Math.PI / 2;
  // znicze po bokach: plamka ognia i czerwone światło na murze
  const fire = matte(0xff5a3c), wax = matte(0x2a1218);
  for (const [x, y] of [[-7.6, -1.2], [7.6, -1.2]]) {
    add(front, boxGeo(0.9, 0.22, 0.5, 0.05), wax, x, y - 0.5, PZ + 1.2, 0.5);
    add(front, new THREE.SphereGeometry(0.17, 12, 10), fire, x, y + 0.02, PZ + 1.5, 0.45).scale.y = 2.3;
    const l = new THREE.PointLight(0xef2a20, 26, 9, 1.7); l.position.set(x, y + 0.5, PZ + 2.4); front.add(l); }

  // --- brona: pręty z grotami i łańcuchy
  const iron = matte(0x0d0b12), edge = matte(0x3a3246), grate = new THREE.Group(); scene.add(grate);
  const bar = (w, h, x, y, z, d = 0.3) => { const m = add(grate, boxGeo(w, h, d, 0.03), iron, x, y, z, 0.28, 1); 
    add(grate, boxGeo(w > h ? w : 0.07, w > h ? 0.07 : h, 0.02, 0), edge, w > h ? x : x - w * 0.32, w > h ? y + h * 0.32 : y, z + d + 0.05, 0.28, 1); };
  const XS = [-2.85, -1.71, -0.57, 0.57, 1.71, 2.85];
  for (const x of XS) {
    bar(0.4, 9.6, x, 6.6, 0);
    const s = new THREE.Shape([[-0.2, 0.1], [-0.5, -0.12], [-0.27, -0.5], [0, -2.25], [0.27, -0.5], [0.5, -0.12], [0.2, 0.1]].map((p) => new THREE.Vector2(...p)));
    add(grate, new THREE.ExtrudeGeometry(s, { depth: 0.3, bevelSize: 0.02, bevelThickness: 0.04 }), iron, x, 2.15, 0, 0.2, 1);
    add(grate, new THREE.ShapeGeometry(new THREE.Shape([[-0.3, -0.18], [-0.2, -0.55], [-0.02, -1.9], [-0.05, -0.5]].map((p) => new THREE.Vector2(...p)))),
      edge, x, 2.15, 0.36, 0.2, 1); }
  for (const y of [2.45, 4.05, 5.65, 7.25, 8.85]) bar(7.1, 0.34, 0, y, 0.12);
  const chains = [-1, 1].map((s) => { const c = new THREE.Group(); front.add(c);
    for (let i = 0; i < 26; i++) { const m = add(c, new THREE.TorusGeometry(0.27, 0.095, 6, 14), iron, 0, i * 0.62 - 6, 0, 0.3, 1);
      m.scale.set(i % 2 ? 0.35 : 0.85, 1.25, 1); }
    c.position.set(s * 6.05, 0, PZ + 1.5); return c; });

  // --- korytarz: plany z łukiem, każdy niżej i dalej w zielonej mgle, i schody między nimi
  const hall = new THREE.Group(); scene.add(hall);
  const dim = [];                                         // [materiał, kolor pełny] – rozjaśniane po COVER
  const mist = (t, k = 1) => new THREE.Color(0x15121b).lerp(new THREE.Color(0x3a3144), Math.min(1, t * 1.5)).lerp(new THREE.Color(0x456f4e), smooth(span(t, 0.3, 0.95))).multiplyScalar(k);
  const murT = [0, 1, 2, 3].map((n) => { const t = ctex(canvas(1024, 582, (x, w, h) => { const q = rng(60 + n), u = w / 44; x.fillStyle = '#c4c4c4'; x.fillRect(0, 0, w, h);
    for (let j = 0; j * 1.3 * u < h; j++) for (let px = -q() * 2 * u; px < w;) { const bw = (1.7 + q() * 1.5) * u, v = 150 + q() * 90;
      x.fillStyle = `rgb(${v},${v},${v})`; x.fillRect(px + 1.5, j * 1.3 * u + 1.5, bw - 3, 1.3 * u - 3); px += bw; }
    })); t.repeat.set(1 / 44, 1 / 25); t.offset.set(0.5, 9 / 25); return t; });
  const stoneT = blot(512, 512, '#d4d4d4', [[0.3, 0.3, 0.3, 0.2, '#b4b4b4'], [0.7, 0.65, 0.35, 0.2, '#ececec']], 4);
  const lit = (t, k, map = null) => { const m = new THREE.MeshBasicMaterial({ map, toneMapped: false }); dim.push([m, mist(t, k)]); return m; };
  const ZS = [11, 6, 1, FAR], yAt = (z) => -DROP * Math.max(0, Math.min(1, (PZ - 2 - z) / (PZ - 2 - FAR)));
  ZS.forEach((z, i) => { const t = (i + 1) / ZS.length, y = yAt(z), s = new THREE.Shape([[-22, -9], [22, -9], [22, 16], [-22, 16]].map((p) => new THREE.Vector2(...p)));
    const w = R - 0.15 * i; s.holes.push(door(w, FLOOR - 0.6, SPRING - 0.1 * i));
    add(hall, new THREE.ShapeGeometry(s, 32), lit(t * 0.62, 0.8, murT[i]), 0, y, z, 0.3, 0.8);
    const rim = new THREE.Shape(); rim.absarc(0, 0, w + 0.55, 0, Math.PI); rim.absarc(0, 0, w, Math.PI, 0, true); rim.closePath();
    add(hall, new THREE.ShapeGeometry(rim, 32), lit(t * 0.8, 1.12), 0, y + SPRING - 0.1 * i, z + 0.05, 0.28, 0.8);
    for (const q of [-1, 1]) add(hall, new THREE.PlaneGeometry(0.55, SPRING - FLOOR), lit(t * 0.8, 1.0), q * (w + 0.27), y + (SPRING + FLOOR) / 2 - 0.1 * i, z + 0.05, 0.28, 0.8); });
  // stopnie: ciemny stopień, jasny nosek przy krawędzi; po bokach murki schodzące schodkami – zygzak czytelny z daleka
  const NS = 9, z0 = PZ - 1.2, dz = (z0 - FAR + 1) / NS, SW = 2.75;
  for (let i = 0; i < NS; i++) {
    const z = z0 - i * dz, y = FLOOR + yAt(z - dz), t = (i + 1) / NS, lip = 0.5;
    for (const [d, at, k] of [[dz - lip, (dz - lip) / 2, 0.42], [lip, dz - lip / 2, 1.75]]) { const m = add(hall, new THREE.PlaneGeometry(SW * 2, d),
      lit(0.24 + t * 0.62, k * (0.8 + 0.3 * t), stoneT), 0, y, z - at, 0.24, 0.8); m.rotation.x = -Math.PI / 2; }
    for (const q of [-1, 1]) {
      add(hall, new THREE.BoxGeometry(1.5, 5, dz), lit(0.16 + t * 0.5, 0.5), q * (SW + 0.75), y + 0.75 - 2.5, z - dz / 2, 0.24, 0.8);
      const top = add(hall, new THREE.PlaneGeometry(1.5, dz), lit(0.24 + t * 0.6, 0.95, stoneT), q * (SW + 0.75), y + 0.76, z - dz / 2, 0.24, 0.8); top.rotation.x = -Math.PI / 2; } }
  const last = add(hall, new THREE.PlaneGeometry(12, 24), lit(0.7, 0.8, stoneT), 0, 0, FAR - 12.8, 0.4, 0.8); last.rotation.x = -Math.PI / 2;
  // znicze na murkach: czerwona plamka i jej poświata w zielonej mgle
  const haloT = ctex(canvas(256, 256, (x, w) => { const g = x.createRadialGradient(128, 128, 0, 128, 128, 126); g.addColorStop(0, 'rgba(196,36,36,.7)');
    g.addColorStop(0.3, 'rgba(140,24,32,.36)'); g.addColorStop(1, 'rgba(90,16,26,0)'); x.fillStyle = g; x.fillRect(0, 0, w, w); }));
  const halos = [];
  for (const [q, i] of [[-1, 2], [1, 2], [-1, 5], [1, 5]]) { const z = z0 - (i + 0.5) * dz, y = FLOOR + yAt(z0 - (i + 1) * dz) + 0.76, x = q * (SW + 0.55);
    const m = new THREE.MeshBasicMaterial({ color: 0, toneMapped: false }); dim.push([m, new THREE.Color(0xff5a3c)]);
    add(hall, new THREE.SphereGeometry(0.12, 12, 10), m, x, y + 0.3, z, 0.3).scale.y = 2.3;
    const h = new THREE.Mesh(new THREE.PlaneGeometry(4, 4), new THREE.MeshBasicMaterial({ map: haloT, transparent: true, depthWrite: false, toneMapped: false }));
    h.position.set(x, y + 0.55, z + 1.1); hall.add(h); halos.push(h); }
  // zasłona przed ekranem: najpierw sama ciemność, na dole schodów – żar we mgle
  const veilA = new THREE.Mesh(new THREE.PlaneGeometry(24, 18), new THREE.MeshBasicMaterial({ color: 0x000000, transparent: true }));
  const glowT = ctex(canvas(1024, 768, (x, w, h) => { x.fillStyle = '#1c2c26'; x.fillRect(0, 0, w, h);
    const g = x.createRadialGradient(w / 2, h * 0.64, 20, w / 2, h * 0.64, w * 0.42); g.addColorStop(0, '#5f9163'); g.addColorStop(0.28, '#416e4a');
    g.addColorStop(0.65, '#2f5440'); g.addColorStop(1, '#18231f'); x.fillStyle = g; x.fillRect(0, 0, w, h);
    strokes(x, w, h, { n: 700, seed: 4, len: [60, 220], wid: [16, 50], turn: 1.5, vary: 0.08 }); }));
  const veilB = new THREE.Mesh(new THREE.PlaneGeometry(22, 16.5), new THREE.MeshBasicMaterial({ map: glowT, transparent: true, toneMapped: false }));
  const back = add(scene, new THREE.PlaneGeometry(120, 80), matte(0x000000), 0, 0, -30, 1);
  scene.add(veilA, veilB);
  const spill = new THREE.PointLight(0x5fc07a, 0, 22, 1.4); spill.position.set(0, -1.5, PZ - 2.5); scene.add(spill);
  // kurz spod kolców
  const puffT = ctex(canvas(256, 256, (x, w) => { const g = x.createRadialGradient(128, 128, 0, 128, 128, 126); g.addColorStop(0, 'rgba(150,132,160,.75)');
    g.addColorStop(1, 'rgba(90,76,104,0)'); x.fillStyle = g; x.fillRect(0, 0, w, w); }));
  const dust = [...Array(14)].map((_, i) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(2, 2),
    new THREE.MeshBasicMaterial({ map: puffT, transparent: true, depthWrite: false })); m.userData.q = [(i - 6.5) / 6.5 * 3.2, r(), r()]; scene.add(m); return m; });

  // zielona mgła przy progu: wypełza spod podnoszonej kraty
  const fogT = ctex(canvas(256, 256, (x, w) => { const g = x.createRadialGradient(128, 128, 0, 128, 128, 126); g.addColorStop(0, 'rgba(70,122,82,.55)');
    g.addColorStop(1, 'rgba(40,80,56,0)'); x.fillStyle = g; x.fillRect(0, 0, w, w); }));
  const fog = [...Array(9)].map((_, i) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(4.4, 2),
    new THREE.MeshBasicMaterial({ map: fogT, transparent: true, depthWrite: false, toneMapped: false })); m.userData.q = [(i - 4) / 4 * 3.4, r(), r()]; scene.add(m); return m; });

  dome.color.set(0x9a8cb4);
  function pose(n) {
    const f = ease(n);
    const pull = 1 - Math.pow(1 - span(f, 0, HIT), 2.2), go = span(f, 15.5, LAST - 0.6), w = go * go * (3 - 2 * go);
    const old = f <= COVER;
    // kamera: w tył przez portal, krok do kraty, w dół schodami
    const z = f <= 15.5 ? lerp(CAM_Z, 30, pull) - 1.6 * smooth(span(f, HIT, 15.5)) : lerp(28.4, ENDZ, w);
    const y = lerp(0, -DROP, smooth(span(z, PZ - 1, ENDZ) || (z < PZ - 1 ? (PZ - 1 - z) / (PZ - 1 - ENDZ) : 0)))
      + 0.16 * Math.sin(f * 0.95) * smooth(span(f, 14, 18)) * (1 - smooth(span(f, 27, 33)));
    const lift0 = old ? 0.35 * smooth(span(f, 1, HIT)) : 0.35 * (1 - smooth(span(f, 16, 25)));   // oko trochę wyżej przed bramą
    const tl = -0.27 * smooth(span(f, 16, 22)) * (1 - smooth(span(f, 26, 34)));   // wzrok w dół schodów
    setCam({ tx: 0, ty: y + lift0 + CAM_Z * Math.sin(tl), tz: z - CAM_Z * Math.cos(tl), dist: CAM_Z, tilt: tl });
    // krata: spada, wbija się, szarpie zębatką w górę
    const fall = span(f, 1, HIT), up = span(f, COVER - 1, LIFTED), N = 5, st = up * N, notch = (Math.floor(st) + smooth(Math.min(1, (st % 1) * 1.5))) / N;
    const h = f <= HIT ? 10.5 * (1 - fall * fall) : LIFT_H * (0.35 * inOut(up) + 0.65 * notch);
    const buzz = up > 0 && up < 1 ? Math.sin(f * 9) * 0.035 : 0;
    grate.position.set(buzz, FLOOR - 0.22 + h, PZ - 0.35); grate.rotation.z = buzz * 0.12;
    chains.forEach((c, i) => { c.position.y = -h * 0.62 * 1.0 + (i ? 0.2 : 0); });
    // ekran: stary cofa się za kratę i gaśnie, nowy jaśnieje na dole schodów
    hall.visible = veilB.visible = !old; veilA.visible = old;
    const deep = smooth(span(f, 24, LAST - 1.5));
    if (old) page.position.set(0, -0.7 * pull, 10.5 * pull);
    else page.position.set(0, -DROP, lerp(FAR - 5, ENDZ - CAM_Z, deep));
    page.updateMatrixWorld(); last.position.y = FLOOR - DROP - 0.03 - 2 * smooth(span(f, 25, 33));   // próg usuwa się spod nowego ekranu
    veilA.position.copy(page.position).setZ(page.position.z + 0.15); veilA.material.opacity = smooth(span(f, HIT - 1, COVER - 0.7));
    veilB.position.copy(page.position).setZ(page.position.z + 0.15);
    const g = smooth(span(f, COVER, COVER + 5)); veilB.material.color.setScalar(g); veilB.material.opacity = 1 - smooth(span(f, 26, 31.5));
    dim.forEach(([m, c]) => { m.color.copy(c).multiplyScalar(g); });
    halos.forEach((m) => { m.material.opacity = g; });
    fog.forEach((m) => { const [x, a, b] = m.userData.q, s = smooth(span(f, COVER + 1, 24));
      m.position.set(x * (1 + 0.5 * s), FLOOR + 0.35 + 0.35 * a + 0.3 * s, PZ - 0.9 + (1.6 + 2.2 * b) * s); m.material.opacity = g * 0.8 * smooth(span(f, COVER, 17)); m.visible = !old; });
    spill.intensity = 30 * g; back.position.z = old ? page.position.z - 0.5 : -40;
    dust.forEach((m) => { const [x, a, b] = m.userData.q; let o = 0, s = 0;
      for (const t0 of [HIT, COVER + 0.5]) if (f >= t0) { const t = (f - t0) / 9; if (t < 1) { o = 0.5 * (1 - t) * (1 - t); s = t; } }
      m.position.set(x * (1 + s * 0.7), FLOOR + 0.35 + s * (0.8 + a), PZ + 0.5 + b * 1.2 + s); m.scale.setScalar(0.6 + s * 1.6 + b * 0.5);
      m.material.opacity = o; m.visible = o > 0.01; });
    return { k: old ? smooth(span(f, 0, 5)) : 1 - smooth(span(f, LAST - 7, LAST - 1)), warp: f > 33, fog: -z / 7 };
  }
  return api({ frames: END, stills: [HIT], pose, samples: 24 });
}
