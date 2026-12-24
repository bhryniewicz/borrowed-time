// Pusty bęben destylacji (8 płaskich pól, w oknie widać jedno wielkie) na jeden krok obrotu: PHASES klatek co
// 45° / PHASES. Pola to kamienne tabliczki jak kafle magazynu (autor 24.12.2026): `drum_win` – pusta tabliczka, kryształ
// dokłada shader w grze; `drum_lose` – tabliczka pęknięta, z wykutym krwawym krzyżem.
import * as THREE from 'three';
import { accumulate, toPng } from '/transitions/common.js';
import { FIELDS, STEP, HALF, at, clamp, fbm3, noise3, metal, rivet, shadows, smooth, studio } from './kit.js';

export const PHASES = 16, PX = 294;           // na ekranie 235 px na jednostkę
const W = 338, H = 374, HW = 0.50, SUB = 26;  // kadr: ±0,574 × ±0,636 jednostki
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const hex = (h) => new THREE.Color(h).toArray();

/** Odległość (0…) od najbliższej rysy – granice komórek Voronoi. */
function crack(x, y) {
  let a = 9, b = 9;
  const ix = Math.floor(x), iy = Math.floor(y);
  for (let j = -1; j <= 1; j++) for (let i = -1; i <= 1; i++) {
    const cx = ix + i + noise3(ix + i + 0.5, iy + j + 0.5, 3), cy = iy + j + noise3(ix + i + 0.5, iy + j + 0.5, 8);
    const d = Math.hypot(cx - x, cy - y);
    if (d < a) { b = a; a = d; } else if (d < b) b = d;
  }
  return b - a;
}

const TW = 86 / 235, TH = 93 / 235, CUT = 21 / 235;  // połowy tabliczki i ścięty róg (proporcje kafla magazynu)

/** Krzyż wykuty w tabliczce: odległość do osi ramion (ujemna = w bruździe). */
function cross(x, s) {
  const u = (x + s) * 0.7071, v = (x - s) * 0.7071, L = 0.245, w = 0.043;
  const arm = (a, b) => Math.max(Math.abs(b) - w * (1.05 - 0.45 * Math.abs(a) / L), Math.abs(a) - L);
  return Math.min(arm(u, v), arm(v, u));
}

function relief(x, s, win) {
  const n = fbm3(x * 9 + 3, s * 9 + 7, 1, 4), m = fbm3(x * 38, s * 38, 9, 3), ax = Math.abs(x), as = Math.abs(s);
  const chip = smooth(0.56, 0.78, fbm3(x * 11 + 9, s * 11, 6, 3)) * 0.018;
  const d = Math.min(TW - ax, TH - as, (TW - ax + TH - as - CUT) * 0.7071) - chip;
  if (d < 0) {  // podkład bębna: ciemne żelazo z dwiema szynami
    const rail = smooth(0.016, 0.008, Math.abs(ax - 0.435));
    return { h: -0.055 + rail * 0.03 + (m - 0.5) * 0.008, c: mix(mix(hex(0x121116), hex(0x2a2832), n), hex(0x5d5a68), rail * 0.8), me: 0.6 + 0.4 * rail, ro: 0.6 - 0.2 * rail };
  }
  const lip = smooth(0, 0.022, d), rim = lip * (1 - smooth(0.026, 0.036, d)), pit = smooth(0.70, 0.80, fbm3(x * 26, s * 26, 4, 2));
  let h = -0.045 + 0.055 * lip + rim * 0.004 + (n - 0.5) * 0.004 + (m - 0.5) * 0.0025 - pit * 0.003;
  let c = mix(hex(0x3a3a48), hex(0x545468), clamp((n - 0.3) * 1.5));
  c = mix(c, hex(0x7f7f92), rim * 0.6);
  c = mix(c, hex(0x1a191f), pit * 0.3);
  if (win) return { h, c, me: 0, ro: 0.92 };
  // tabliczka porażki: pęknięta, z krwawym krzyżem wykutym w kamieniu
  const cr = 1 - smooth(0.0, 0.05, crack(x * 3.4 + n * 0.8 + 2, s * 3.4 + m * 0.3));
  h -= cr * 0.014;
  c = mix(mix(c, hex(0x26252e), 0.35), hex(0x08070a), cr * 0.85);
  const q = cross(x, s) + (m - 0.5) * 0.012, cut = smooth(0.006, -0.022, q), stain = smooth(0.05, 0.0, q) * (0.25 + 0.5 * n);
  h -= cut * 0.03;
  c = mix(mix(c, hex(0x4a1012), stain), mix(hex(0x8a1212), hex(0xd01c1c), clamp(n * 1.5 - 0.2)), cut);
  return { h, c, me: 0, ro: 0.92 - 0.25 * cut };
}

function facet(win) {
  const nx = 300, ny = 248, g = new THREE.PlaneGeometry(HW * 2, HALF * 2, nx, ny), p = g.attributes.position;
  const col = new Float32Array(p.count * 3), mr = new Uint8Array(p.count * 4);
  for (let i = 0; i < p.count; i++) {
    const f = relief(p.getX(i), p.getY(i), win);
    p.setZ(i, f.h);
    col.set(f.c, i * 3);
    mr.set([0, clamp(f.ro) * 255, f.me * 255, 255], (ny - Math.floor(i / (nx + 1))) * (nx + 1) * 4 + (i % (nx + 1)) * 4);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.computeVertexNormals();
  const t = new THREE.DataTexture(mr, nx + 1, ny + 1);
  t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true;
  const grp = new THREE.Group();
  grp.add(new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1, metalness: 1,
    roughnessMap: t, metalnessMap: t, envMapIntensity: win ? 1.15 : 0.9 })));
  return grp;
}

function rib(win) {  // wałek na złączu pól z obejmami
  const pts = [];
  for (let i = 0; i <= 100; i++) pts.push(new THREE.Vector2(0.03 + 0.003 * Math.cos(i * 1.9), -HW + 2 * HW * i / 100));
  const g = new THREE.Group();
  g.add(metal(new THREE.LatheGeometry(pts, 24).rotateZ(Math.PI / 2), 'iron', 0.002));
  for (const x of [-0.42, -0.14, 0.14, 0.42]) {
    g.add(at(metal(new THREE.CylinderGeometry(0.042, 0.042, 0.05, 24).rotateZ(Math.PI / 2), 'iron', 0), x, 0, 0));
    for (const s of [-1, 1]) g.add(at(metal(new THREE.TorusGeometry(0.038, 0.007, 10, 28).rotateY(Math.PI / 2), 'iron', 0), x + s * 0.03, 0, 0));
  }
  return g;
}

/** Cały bęben; `kinds[i]` – true = pole wygranej. */
export function build(kinds) {
  const drum = new THREE.Group(), f = {}, b = rib(true);
  for (let i = 0; i < FIELDS; i++) {
    const k = kinds[i], a = new THREE.Group();
    f[k] ||= facet(k);
    const ff = f[k].clone(); ff.position.z = 1; a.add(ff);
    const rr = b.clone(); rr.position.set(0, HALF - 0.008, 0.994); a.add(rr);
    a.rotation.x = -i * STEP;
    a.name = `field${i}`;
    drum.add(a);
  }
  for (const s of [-1, 1]) {  // tarcze boczne i kołki zapadki (3 na pole)
    drum.add(at(metal(new THREE.CylinderGeometry(1.085, 1.085, 0.04, 160, 3).rotateZ(Math.PI / 2), 'iron', 0.003), s * (HW + 0.022), 0, 0));
    drum.add(at(metal(new THREE.TorusGeometry(1.084, 0.011, 10, 160).rotateY(Math.PI / 2), 'iron', 0), s * (HW + 0.022), 0, 0));
    for (let i = 0; i < FIELDS * 3; i++) {
      const pg = new THREE.Group();
      pg.add(at(metal(new THREE.CylinderGeometry(0.014, 0.019, 0.1, 14), 'brass', 0), 0, 1.06, 0));
      pg.add(at(metal(new THREE.SphereGeometry(0.019, 14, 10), 'brass', 0), 0, 1.108, 0));
      pg.position.x = s * (HW + 0.058);
      pg.rotation.x = (i + 0.5) * STEP / 3;
      drum.add(pg);
    }
  }
  return shadows(drum);
}

export async function make(kind) {
  const { r, scene, shot } = studio(W, H, PX, { span: 1.3, map: 1024, warm: 1.3 });
  const drum = build(Array(FIELDS).fill(kind === 'drum_win'));
  scene.add(drum);
  scene.background = new THREE.Color(0x050608);
  return {
    frames: PHASES,
    render(i, n) {
      drum.rotation.x = i / PHASES * STEP;  // + = górne pola schodzą w dół
      for (let f = 0; f < FIELDS; f++) {  // pola z tyłu niewidoczne – szybszy render
        const k = (f + 4) % FIELDS - 4;
        drum.getObjectByName(`field${f}`).visible = k >= -2 && k <= 3;
      }
      return { [kind]: toPng(accumulate(r, n || SUB, shot), (R, G, B) => [R, G, B]) };
    },
  };
}
