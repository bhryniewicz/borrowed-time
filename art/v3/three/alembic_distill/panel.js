// Skórka prawego panelu na czas destylacji (AlembicDistillPanel) – osprzęt nakładany na kamień ramy v6 (pack_panel.py):
//   panel     – 519×1080: kamienna wnęka bębna (otwór przezroczysty), dwie rury, dwa gniazda klawiszy;
//               cienie padają na ramę (ShadowMaterial). Wyryty symbol w łuku i mur cokołu dokłada pack_panel.py,
//   key_<take|go>_<idle|hover|down|off> – klawisz 160×112 px w czterech stanach.
// Rzut równoległy, 235 px na jednostkę, początek układu = punkt (259, 405) panelu; bęben ma środek w (259, 401).
import * as THREE from 'three';
import { accumulate, toPng, envFrom, makeRenderer } from '/transitions/common.js';
import { at, clamp, fbm3, metal, paint, rivet, shadows, smooth, MAT } from './kit.js';

const PX = 235, W = 519, H = 1080, CX = 259, CY = 405;
const X = (x) => (x - CX) / PX, Y = (y) => (CY - y) / PX, U = (p) => p / PX;
const WALL = 0.93;

/** Ośmiokąt (ścięte rogi) próbkowany po obwodzie: m punktów na bok; `o` – odsunięcie na zewnątrz. */
function ring(w, h, c, o, m) {
  const W2 = w + o, H2 = h + o, C = c + o * 0.586;
  const v = [[-W2 + C, H2], [W2 - C, H2], [W2, H2 - C], [W2, -H2 + C], [W2 - C, -H2], [-W2 + C, -H2], [-W2, -H2 + C], [-W2, H2 - C]];
  const p = [];
  for (let i = 0; i < 8; i++) for (let j = 0; j < m; j++) {
    const a = v[i], b = v[(i + 1) % 8], t = j / m;
    p.push([a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t]);
  }
  return p;
}

/** Kamienna oprawa wnęki: warga na licu muru i skos w głąb. `prof` – [odsunięcie px, z]. */
function niche(wpx, hpx, cpx, prof, seed = 1, rough = 0.006) {
  const m = 90, pos = [], hh = [], idx = [], fine = [];
  for (let k = 0; k + 1 < prof.length; k++) {  // zagęszczenie profilu
    const n = Math.max(1, Math.round(Math.hypot(prof[k + 1][0] - prof[k][0], (prof[k + 1][1] - prof[k][1]) * PX) / 2.5));
    for (let i = 0; i < n; i++) fine.push([0, 1].map((q) => prof[k][q] + (prof[k + 1][q] - prof[k][q]) * i / n));
  }
  fine.push(prof[prof.length - 1]);
  for (const [o, z] of fine) for (const [x, y] of ring(U(wpx / 2), U(hpx / 2), U(cpx), U(o), m)) {
    const s = seed * 7.3, f = fbm3(x * 20 + s, y * 20, z * 20 + s, 4) - 0.5, pit = smooth(0.6, 0.76, fbm3(x * 32 - s, y * 32, z * 30, 2));
    const chip = smooth(0.58, 0.78, fbm3(x * 9 + s, y * 9 + s, 3, 3)) * smooth(0.02, 0.0, Math.abs(z - prof[2][1])) * 0.02;
    const g = 1 + (f * rough * 1.5) / Math.max(0.2, Math.hypot(x, y));
    pos.push(x * g, y * g, z + f * rough * 1.6 - pit * rough - chip);
    hh.push(clamp(0.8 + f * 1.1 - pit * 0.5));
  }
  const n = m * 8;
  for (let r = 0; r + 1 < fine.length; r++) for (let i = 0; i < n; i++) {
    const a = r * n + i, b = r * n + (i + 1) % n, c = a + n, d = b + n;
    idx.push(a, c, b, b, c, d);
  }
  const g = new THREE.BufferGeometry();
  g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3));
  g.setIndex(idx);
  paint(g, 'stone', hh, 5);
  g.computeVertexNormals();
  const me = new THREE.Mesh(g, MAT.stone.clone());
  me.material.side = THREE.DoubleSide;
  return me;
}

function octoShape(w, h, c, P = THREE.Shape) {
  const s = new P(), r = ring(w, h, c, 0, 1);
  r.forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y)));
  s.closePath();
  return s;
}
const flat = (w, h, c, color, z) => at(new THREE.Mesh(new THREE.ShapeGeometry(octoShape(U(w / 2), U(h / 2), U(c))),
  new THREE.MeshStandardMaterial({ color, roughness: 1 })), 0, 0, z);

/** Rura po punktach (px panelu, z) z kołnierzami. */
function pipe(pts, rpx, flanges = [], kind = 'copper') {
  const g = new THREE.Group(), path = new THREE.CurvePath(), v = pts.map((p) => new THREE.Vector3(X(p[0]), Y(p[1]), p[2])), bend = U(14);
  let a = v[0];
  for (let i = 1; i < v.length; i++) {
    const last = i === v.length - 1, d = v[i].clone().sub(v[i - 1]).normalize(), e = last ? v[i] : v[i].clone().addScaledVector(d, -bend);
    path.add(new THREE.LineCurve3(a, e));
    if (!last) {
      const q = v[i].clone().addScaledVector(v[i + 1].clone().sub(v[i]).normalize(), bend);
      path.add(new THREE.QuadraticBezierCurve3(e, v[i], q));
      a = q;
    }
  }
  g.add(metal(new THREE.TubeGeometry(path, 200, U(rpx), 20), kind, 0.0015));
  for (const [x, y, dir, k] of flanges) {
    const f = metal(new THREE.CylinderGeometry(U(rpx * 1.5), U(rpx * 1.5), U(6), 26), k || 'brass', 0);
    if (dir === 'h') f.rotation.z = Math.PI / 2;
    f.position.set(X(x), Y(y), v[0].z);
    g.add(f);
  }
  return g;
}

const DEEP = [[21, 0.92], [20, 0.962], [14, 0.968], [11, 0.955], [0, 0.80]];
const SOCK = [[9, 0.92], [8.5, 0.958], [5, 0.962], [3.5, 0.95], [0, 0.86]];

const DRUM_Y = 401, KEY_Y = 771;

function panel() {
  const g = new THREE.Group();
  g.add(at(niche(262, 316, 20, DEEP, 1), 0, Y(DRUM_Y)));
  for (const x of [132, 386]) g.add(pipe([[x, 574, 0.985], [x, 725, 0.985]], 7.5, [[x, 594], [x, 654], [x, 713]]));
  for (const x of [181, 338]) g.add(at(niche(138, 92, 12, SOCK, x), X(x), Y(KEY_Y)), at(flat(140, 94, 12, 0x090d0b, 0.85), X(x), Y(KEY_Y)));
  // mur łapie cienie; dziura w miejscu okna bębna
  const s = new THREE.Shape(); s.moveTo(X(-20), Y(1100)); s.lineTo(X(540), Y(1100)); s.lineTo(X(540), Y(-20)); s.lineTo(X(-20), Y(-20)); s.closePath();
  const hole = new THREE.Path();
  ring(U(141), U(168), U(26), 0, 1).forEach(([x, y], i) => (i ? hole.lineTo(x, y + Y(DRUM_Y)) : hole.moveTo(x, y + Y(DRUM_Y))));
  hole.closePath();
  s.holes.push(hole);
  const catcher = new THREE.Mesh(new THREE.ShapeGeometry(s), new THREE.ShadowMaterial({ opacity: 0.62 }));
  catcher.position.z = WALL - 0.015;
  g.add(catcher);
  return g;
}

/** Klawisz: kamienny blok w miedzianej opasce, lico – kamień (bierz) albo zielona emalia (destyluj). */
function key(kind, st) {
  const g = new THREE.Group(), go = kind === 'go', k = new THREE.Group();
  const slab = (w, h, c, d, bev, geo = null) => new THREE.ExtrudeGeometry(octoShape(U(w / 2) - bev, U(h / 2) - bev, U(c)), { depth: d, bevelThickness: bev, bevelSize: bev, bevelSegments: 5, curveSegments: 1 });
  k.add(metal(slab(131, 84, 12, 0.10, 0.02), 'stone', 0.004));
  const bs = octoShape(U(59.5), U(36), U(9)); bs.holes.push(octoShape(U(54.5), U(31), U(7), THREE.Path));
  const band = metal(new THREE.ExtrudeGeometry(bs, { depth: 0.012, bevelThickness: 0.008, bevelSize: 0.006, bevelSegments: 4, curveSegments: 1 }), 'copper', 0.001);
  k.add(at(band, 0, 0, 0.115));
  const face = new THREE.PlaneGeometry(U(109), U(62), 150, 90), p = face.attributes.position, c = new Float32Array(p.count * 3);
  const lo = new THREE.Color(go ? 0x1a3321 : 0x2c2b36), hi = new THREE.Color(go ? 0x315c38 : 0x4b4a5a);
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), f = fbm3(x * 14, y * 14, go ? 3 : 8, 4), e = Math.max(Math.abs(x) / U(54.5), Math.abs(y) / U(31));
    lo.clone().lerp(hi, clamp(0.55 + (f - 0.5) * 1.1 - smooth(0.72, 1, e) * 0.5)).toArray(c, i * 3);
    p.setZ(i, (f - 0.5) * 0.006);
  }
  face.setAttribute('color', new THREE.BufferAttribute(c, 3)); face.computeVertexNormals();
  k.add(at(new THREE.Mesh(face, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: go ? 0.38 : 0.85,
    emissive: go ? 0x2c6a36 : 0x3a3a44, emissiveIntensity: st === 'hover' ? 0.2 : (go && st !== 'off' ? 0.10 : 0) })), 0, 0, 0.134));
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) k.add(at(rivet(U(2.6), 'brass'), sx * U(52), sy * U(29), 0.142));
  k.position.z = st === 'down' ? 0.80 : 0.87;
  g.add(shadows(k));
  if (st === 'hover') { const l = new THREE.PointLight(0x7ce88a, 0.10, 1.2, 1.5); l.position.set(0, -U(62), 1.12); g.add(l); }
  const rim = niche(138, 92, 12, SOCK, 3);  // samo gniazdo – tylko rzuca cień na klawisz
  rim.material.colorWrite = false; rim.material.depthWrite = false; rim.castShadow = true;
  g.add(rim);
  return g;
}

export async function make(kind) {
  const m = kind.match(/^key_(take|go)_(\w+)$/);
  const w = m ? 160 : W, h = m ? 112 : H, cx = m ? 80 : CX, cy = m ? 56 : CY;
  const r = makeRenderer(w, h);
  r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap;
  const scene = new THREE.Scene();
  scene.environment = envFrom(r, 0x08070b, [[0xffe9e2, 5.0, [-3, 7, 5], 7, 2.2], [0xffb27a, 3.0, [-8, -1, 5], 1.6, 6],
    [0x8d86b8, 2.4, [8, 3, 4], 2, 7], [0x5fd66a, 2.6, [0, -8, 4], 8, 2], [0xffe0d0, 1.6, [2, 2, 12], 1.0, 5]]);
  scene.environmentIntensity = 0.7;
  const obj = m ? key(m[1], m[2]) : panel();
  if (!m) obj.traverse((o) => { if (o.isMesh) { o.castShadow = !o.material.transparent; o.receiveShadow = true; } });
  scene.add(obj);
  const cam = new THREE.OrthographicCamera(0, 1, 1, 0, 0.1, 20);
  cam.position.z = 6;
  const span = m ? 0.45 : 2.6, mid = m ? 0 : Y(540);
  const mk = (map) => {
    const l = new THREE.DirectionalLight(0xffffff, 1);
    l.castShadow = true; l.shadow.mapSize.set(map, map);
    Object.assign(l.shadow.camera, { left: -span, right: span, top: span, bottom: -span, near: 0.5, far: 16 });
    l.shadow.bias = -0.001; l.shadow.normalBias = m ? 0.004 : 0.006;
    l.target.position.set(0, mid, 0);
    scene.add(l, l.target);
    return l;
  };
  const keyL = mk(m ? 512 : 3072), dome = mk(m ? 512 : 3072);
  const ham = (i, b) => { let f = 1, o = 0; while (i > 0) { f /= b; o += f * (i % b); i = Math.floor(i / b); } return o; };
  const shot = (i) => {
    const jx = ham(i + 1, 2) - 0.5, jy = ham(i + 1, 3) - 0.5, a = ham(i + 1, 5), b = ham(i + 1, 7);
    cam.left = (-cx + jx) / PX; cam.right = (w - cx + jx) / PX; cam.top = (cy + jy) / PX; cam.bottom = (cy - h + jy) / PX;
    cam.updateProjectionMatrix();
    keyL.position.set(-2.2 + a, mid + 4.6 + b * 0.9, 4.0); keyL.color.set(0xffeae2); keyL.intensity = 2.5;
    const ph = a * Math.PI * 2, ct = Math.sqrt(1 - b * 0.96), st = Math.sqrt(1 - ct * ct);
    dome.position.set(Math.cos(ph) * st * 5, mid + Math.sin(ph) * st * 5 + 0.6, ct * 5 + 0.3);
    dome.color.set(Math.sin(ph) > 0 ? 0xb9b2dc : 0x5a8a60); dome.intensity = 1.4;
    r.render(scene, cam);
  };
  return {
    frames: 1,
    render(i, n) {
      const acc = accumulate(r, n || 64, shot);
      return { [kind]: toPng(acc, (R, G, B) => [R, G, B]), [`${kind}_a`]: toPng(acc, (R, G, B, A) => [A, A, A]) };
    },
  };
}
