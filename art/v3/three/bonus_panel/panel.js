// Dół prawego panelu na czas bonusu (ReelBonusLower) – maszyneria pod wielkim bębnem, z tego samego żelaza co jego rama:
//   lower – 519×520 (panel od y = 560): dwa wały od ramy bębna obok zegara, okienko tabliczki, okno przekładni, mur;
//           otwory okien przezroczyste; `lower_m` – maska kamienia (kamień barwiony w pack.py na czerwień ramy),
//   gears – 282×166, 24 klatki na 3 zęby: wszystkie koła wracają wtedy do tego samego obrazu,
//   plate – 282×84: żelazna tabliczka (nazwa bonusu ↔ licznik nagrody), hatch – 112×112: klapa pod ikonę zakładki.
// Rzut równoległy, 235 px na jednostkę, środek układu = środek bębna (259, 405) panelu.
import * as THREE from 'three';
import { accumulate, toPng, envFrom, makeRenderer } from '/transitions/common.js';
import { at, metal, rivet, shadows, stone, MAT } from '/bonus_drum/kit.js';

const PX = 235, CX = 259, CY = 405;
const X = (x) => (x - CX) / PX, Y = (y) => (CY - y) / PX, U = (p) => p / PX;
const PLATE = [259, 749, 282, 84], GEARS = [259, 912, 282, 166];  // okna: środek, rozmiar (px panelu)
const FRAMES = 24, TEETH = 3;

function octo(w, h, c, P = THREE.Shape) {  // pół szerokości, pół wysokości, ścięcie
  const s = new P();
  [[-w + c, -h], [w - c, -h], [w, -h + c], [w, h - c], [w - c, h], [-w + c, h], [-w, h - c], [-w, -h + c]]
    .forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y)));
  s.closePath();
  return s;
}
const extr = (s, depth, bevel, off = 0) => new THREE.ExtrudeGeometry(s, { depth, bevelThickness: bevel, bevelSize: bevel, bevelOffset: off, bevelSegments: 4, curveSegments: 1 });
function band(w, h, c, t, depth, bevel, kind) {
  const s = octo(w + t, h + t, c + t * 0.6);
  s.holes.push(octo(w, h, c, THREE.Path));
  return metal(extr(s, depth, bevel, -bevel), kind, 0);
}

/** Żelazna rama okna jak rama bębna (housing.js rim): żelazo, mosiężny wałek, nity, okucia rogów. */
function frame([x, y, w, h], t = 15, cut = 13) {
  const g = new THREE.Group(), ow = U(w / 2), oh = U(h / 2), c = U(cut), T = U(t);
  g.add(at(band(ow, oh, c, T, 0.12, 0.016, 'iron'), 0, 0, 0.93));
  g.add(at(band(ow - 0.002, oh - 0.002, c, U(4.4), 0.035, 0.006, 'brass'), 0, 0, 1.055));
  g.add(at(band(ow + T - U(4), oh + T - U(4), c + 0.03, U(3.4), 0.02, 0.004, 'iron'), 0, 0, 1.055));
  const rw = ow + T * 0.56, rh = oh + T * 0.56, z = 1.062, nx = Math.round(w / 34), ny = Math.round(h / 34);
  for (let i = 1; i < nx; i++) for (const s of [-1, 1]) g.add(at(rivet(U(2.2), 'brass'), -rw + 2 * rw * i / nx, s * rh, z));
  for (let i = 1; i < ny; i++) for (const s of [-1, 1]) g.add(at(rivet(U(2.2), 'brass'), s * rw, -rh + 2 * rh * i / ny, z));
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) {
    const p = metal(new THREE.CylinderGeometry(U(10), U(12), 0.04, 6).rotateX(Math.PI / 2), 'iron', 0);
    g.add(at(p, sx * (rw - U(4)), sy * (rh - U(4)), 1.06), at(rivet(U(4.4), 'brass'), sx * (rw - U(4)), sy * (rh - U(4)), 1.08));
  }
  g.position.set(X(x), Y(y), 0);
  return g;
}

/** Wał napędowy między y0 i y1 (px) z mosiężnymi sprzęgłami. */
function shaft(x, y0, y1, rings) {
  const g = new THREE.Group(), z = 0.99;
  g.add(at(metal(new THREE.CylinderGeometry(U(7), U(7), U(y1 - y0), 28), 'iron', 0.0012), X(x), Y((y0 + y1) / 2), z));
  for (const [y, r, h, k] of rings) g.add(at(metal(new THREE.CylinderGeometry(U(r), U(r), U(h), 28), k, 0), X(x), Y(y), z));
  return g;
}

function lower() {
  const g = new THREE.Group();
  for (const x of [131, 387]) {
    g.add(shaft(x, 572, 702, [[588, 11, 9, 'iron'], [596, 9.5, 4, 'brass'], [636, 12, 7, 'brass'], [643, 12.5, 6, 'iron'], [650, 12, 7, 'brass'], [682, 9.5, 4, 'brass'], [690, 11, 9, 'iron']]));
    g.add(shaft(x, 796, 836, [[812, 11, 10, 'brass']]));
  }
  g.add(frame(PLATE), frame(GEARS));
  // mur za ramami (zasłania kieszeń liczników i łuki zakładek)
  const rows = [[690, 40, [100, 178, 262, 340, 419]], [730, 40, [100, 150, 368, 419]], [770, 44, [100, 170, 256, 350, 419]], [814, 48, [100, 150, 368, 419]],
    [862, 50, [100, 132, 386, 419]], [912, 48, [100, 150, 368, 419]], [960, 48, [100, 172, 262, 346, 419]]];
  let i = 0;
  for (const [y, h, xs] of rows) for (let k = 0; k + 1 < xs.length; k++) {
    const w = xs[k + 1] - xs[k], x = (xs[k] + xs[k + 1]) / 2;
    if (y > 700 && y < 960 && w > 100) continue;
    g.add(at(stone(U(w - 2.5), U(h - 2.5), 0.14, ++i, { r: 0.014, chip: 0.018, rough: 0.006 }), X(x), Y(y + h / 2), 0.84 + 0.008 * ((i * 5) % 3)));
  }
  return g;
}

/** Koło zębate: T zębów o module 6 px; `phase` – obrót w zębach; `n` otworów w tarczy. */
function gear(T, holes, phase, dir, kind = 'iron') {
  const g = new THREE.Group(), m = U(6), r = T * m / 2, a = Math.PI * 2 / T, s = new THREE.Shape();
  for (let i = 0; i < T; i++) [[-0.27, -1.15], [-0.15, 0.95], [0.15, 0.95], [0.27, -1.15]].forEach(([t, k], j) => {
    const q = (i + t) * a, R = r + k * m;
    if (i + j) s.lineTo(R * Math.cos(q), R * Math.sin(q)); else s.moveTo(R * Math.cos(q), R * Math.sin(q));
  });
  s.closePath();
  const rr = r - 1.15 * m;
  for (let i = 0; i < holes; i++) {  // okna między ramionami
    const b = Math.PI * 2 / holes, h = new THREE.Path(), a0 = b * (i + 0.2), a1 = b * (i + 0.8), i0 = rr * 0.42, i1 = rr * 0.80;
    for (let k = 0; k <= 8; k++) { const q = a0 + (a1 - a0) * k / 8, f = k ? 'lineTo' : 'moveTo'; h[f](i1 * Math.cos(q), i1 * Math.sin(q)); }
    for (let k = 8; k >= 0; k--) { const q = a0 + (a1 - a0) * k / 8 + (k > 4 ? -1 : 1) * b * 0.06; h.lineTo(i0 * Math.cos(q), i0 * Math.sin(q)); }
    h.closePath(); s.holes.push(h);
  }
  g.add(metal(extr(s, U(10), U(1.6), -U(1.6)), kind, 0));
  const z = U(12);
  g.add(at(metal(new THREE.TorusGeometry(rr * 0.9, U(1.6), 10, 90), kind, 0), 0, 0, z));
  g.add(at(metal(new THREE.CylinderGeometry(rr * 0.30, rr * 0.34, U(8), 36).rotateX(Math.PI / 2), 'brass', 0), 0, 0, z + U(3)));
  g.add(at(metal(new THREE.CylinderGeometry(rr * 0.15, rr * 0.15, U(9), 6).rotateX(Math.PI / 2), 'iron', 0), 0, 0, z + U(8)));
  for (let i = 0; i < holes; i++) { const q = Math.PI * 2 * i / holes + 0; g.add(at(rivet(U(2.4), 'brass'), rr * 0.62 * Math.cos(q), rr * 0.62 * Math.sin(q), z)); }
  g.rotation.z = dir * phase * a;
  return g;
}

function gears(i) {
  const p = i / FRAMES * TEETH, g = new THREE.Group(), z = 0.80;
  const wall = metal(new THREE.PlaneGeometry(U(330), U(210), 80, 60), 'iron', 0.004);
  wall.material = new THREE.MeshStandardMaterial({ color: 0x2a1a1e, roughness: 0.95 });
  g.add(at(wall, X(259), Y(912), 0.62));
  // zazębienie: ząb koła napędzanego trafia we wrąb – faza startu z kąta linii środków
  const put = (T, holes, x, y, dir, k, dz = 0, ph0 = 0) => g.add(at(gear(T, holes, ph0 + p, dir, k), X(x), Y(y), z + dz));
  const mesh = (T1, T2, ang) => { const a = ang / (2 * Math.PI); return -((T1 * a) % 1) - (T2 * (a + 0.5)) % 1 + 0.5; };
  put(24, 8, 256, 914, -1, 'iron');
  const link = (T, holes, deg, k) => {
    const q = deg * Math.PI / 180, d = (24 + T) * 3;
    // obrót w kierunku +1: faza = (liczba zębów na kącie styku) – patrz mesh()
    put(T, holes, 256 + d * Math.cos(q), 914 - d * Math.sin(q), 1, k, 0, mesh(24, T, q));
  };
  link(18, 6, 29, 'iron');
  link(12, 4, 211, 'brass');
  link(12, 4, 148, 'iron');
  shadows(g);
  const l = new THREE.PointLight(0xff3018, 0.9, 2.2, 1.4); l.position.set(X(300), Y(985), 0.78);
  const l2 = new THREE.PointLight(0xff5a28, 0.35, 1.6, 1.4); l2.position.set(X(196), Y(860), 0.70);
  g.add(l, l2);
  const rim = frame(GEARS);  // rama tylko rzuca cień
  rim.traverse((o) => { if (o.isMesh) { o.material = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false }); o.castShadow = true; } });
  g.add(rim);
  return g;
}

function plate() {
  const g = new THREE.Group(), w = 274, h = 76;
  g.add(at(metal(extr(octo(U(w / 2), U(h / 2), U(11)), 0.05, 0.012, -0.012), 'iron', 0.002), 0, 0, 0.90));
  g.add(at(band(U(w / 2 - 9), U(h / 2 - 9), U(8), U(3), 0.012, 0.004, 'brass'), 0, 0, 0.962));
  const f = new THREE.Mesh(new THREE.ShapeGeometry(octo(U(w / 2 - 9), U(h / 2 - 9), U(8))), new THREE.MeshStandardMaterial({ color: 0x1b1518, roughness: 0.9 }));
  g.add(at(f, 0, 0, 0.966));
  g.position.set(X(PLATE[0]), Y(PLATE[1]), 0);
  return g;
}

function hatch() {
  const g = new THREE.Group();
  g.add(at(metal(new THREE.CylinderGeometry(U(50), U(51), 0.05, 80).rotateX(Math.PI / 2), 'iron', 0.002), 0, 0, 1.0));
  g.add(at(metal(new THREE.TorusGeometry(U(47), U(4), 14, 90), 'iron', 0.001), 0, 0, 1.03));
  g.add(at(metal(new THREE.TorusGeometry(U(41), U(1.8), 12, 90), 'brass', 0), 0, 0, 1.035));
  g.add(at(new THREE.Mesh(new THREE.CircleGeometry(U(40), 80), new THREE.MeshStandardMaterial({ color: 0x1b1518, roughness: 0.9 })), 0, 0, 1.034));
  for (let i = 0; i < 8; i++) { const a = (i + 0.5) * Math.PI / 4; g.add(at(rivet(U(2.6), 'brass'), U(47) * Math.cos(a), U(47) * Math.sin(a), 1.05)); }
  return g;
}

export async function make(kind) {
  const D = {  // rozmiar obrazu, px obrazu w środku układu
    lower: [519, 520, CX, CY - 560, lower, 3072, 1.7, Y(810)],
    gears: [GEARS[2], GEARS[3], CX - GEARS[0] + GEARS[2] / 2, CY - GEARS[1] + GEARS[3] / 2, null, 1536, 0.85, Y(912)],
    plate: [PLATE[2], PLATE[3], CX - PLATE[0] + PLATE[2] / 2, CY - PLATE[1] + PLATE[3] / 2, plate, 1024, 0.8, Y(749)],
    hatch: [112, 112, 56, 56, hatch, 512, 0.4, 0],
  }[kind];
  const [w, h, cx, cy, mk, map, span, mid] = D;
  const r = makeRenderer(w, h);
  r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  const scene = new THREE.Scene();
  scene.environment = envFrom(r, 0x08070b, [[0xffe9e2, 5.0, [-3, 7, 5], 7, 2.2], [0xffb27a, 3.0, [-8, -1, 5], 1.6, 6],
    [0x8d86b8, 2.4, [8, 3, 4], 2, 7], [0xff3a2a, 2.2, [0, -8, 4], 8, 2], [0xffe0d0, 1.6, [2, 2, 12], 1.0, 5]]);
  scene.environmentIntensity = 0.7;
  let obj = null;
  const set = (o) => { if (obj) scene.remove(obj); obj = o; scene.add(o); };
  if (mk) set(shadows(mk()));
  if (kind === 'lower') {  // cień ram na kamieniu panelu poza murem
    const s = new THREE.Mesh(new THREE.PlaneGeometry(3, 3), new THREE.ShadowMaterial({ opacity: 0.55 }));
    s.receiveShadow = true; s.position.set(0, mid, 0.90); obj.add(s);
  }
  const cam = new THREE.OrthographicCamera(0, 1, 1, 0, 0.1, 20);
  cam.position.z = 6;
  const light = () => {
    const l = new THREE.DirectionalLight(0xffffff, 1);
    l.castShadow = true; l.shadow.mapSize.set(map, map);
    Object.assign(l.shadow.camera, { left: -span, right: span, top: span, bottom: -span, near: 0.5, far: 16 });
    l.shadow.bias = -0.001; l.shadow.normalBias = 0.005;
    l.target.position.set(0, mid, 0);
    scene.add(l, l.target);
    return l;
  };
  const key = light(), dome = light();
  const ham = (i, b) => { let f = 1, o = 0; while (i > 0) { f /= b; o += f * (i % b); i = Math.floor(i / b); } return o; };
  const shot = (i) => {
    const jx = ham(i + 1, 2) - 0.5, jy = ham(i + 1, 3) - 0.5, a = ham(i + 1, 5), b = ham(i + 1, 7);
    cam.left = (-cx + jx) / PX; cam.right = (w - cx + jx) / PX; cam.top = (cy + jy) / PX; cam.bottom = (cy - h + jy) / PX;
    cam.updateProjectionMatrix();
    key.position.set(-2.2 + a, mid + 4.6 + b * 0.9, 4.0); key.color.set(0xffeae2); key.intensity = 2.5;
    const ph = a * Math.PI * 2, ct = Math.sqrt(1 - b * 0.96), st = Math.sqrt(1 - ct * ct);
    dome.position.set(Math.cos(ph) * st * 5, mid + Math.sin(ph) * st * 5 + 0.6, ct * 5 + 0.3);
    dome.color.set(Math.sin(ph) > 0 ? 0xb9b2dc : 0x9a5358); dome.intensity = 1.4;
    r.render(scene, cam);
  };
  const both = (n, name) => {
    const acc = accumulate(r, n, shot);
    return { [name]: toPng(acc, (R, G, B) => [R, G, B]), [`${name}_a`]: toPng(acc, (R, G, B, A) => [A, A, A]) };
  };
  return {
    frames: kind === 'gears' ? FRAMES : 1,
    render(i, n) {
      if (kind === 'gears') set(gears(i));
      const out = both(n || 48, kind);
      if (kind === 'lower') {  // maska kamienia
        const old = [];
        obj.traverse((o) => { if (o.isMesh) { old.push([o, o.material]); o.material = new THREE.MeshBasicMaterial({ color: o.material === MAT.stone ? 0xffffff : 0, toneMapped: false, transparent: !!o.material.isShadowMaterial, opacity: o.material.isShadowMaterial ? 0 : 1 }); } });
        const m = accumulate(r, 24, shot);
        out.lower_m = toPng(m, (R) => [R, R, R]);
        old.forEach(([o, k]) => { o.material = k; });
      }
      return out;
    },
  };
}
