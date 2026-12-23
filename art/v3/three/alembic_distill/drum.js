// Pusty bęben destylacji (8 płaskich pól, w oknie widać jedno wielkie) na jeden krok obrotu: PHASES klatek co
// 45° / PHASES. Dwa odlewy pól: `drum_win` – mosiądz i zielone szkło (alembik), `drum_lose` – osmolone, popękane
// żelazo (X). Znaki dokłada shader w grze.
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

function relief(x, s, win) {
  const n = fbm3(x * 9 + 3, s * 9 + 7, 1, 4), m = fbm3(x * 38, s * 38, 9, 3);
  const bx = HW - 0.006, by = HALF - 0.04, cut = 0.07, ax = Math.abs(x), as = Math.abs(s);
  const d = Math.min(bx - ax, by - as, (bx - ax + by - as - cut) * 0.7071), wF = 0.046;
  if (d < 0) return { h: -0.012 + (m - 0.5) * 0.01, c: mix(hex(0x1a1920), hex(0x36343f), n), me: 0.7, ro: 0.65 };
  if (d < wF) {
    const u = d / wF, h = 0.034 * smooth(0, 0.25, u) * (1 - smooth(0.72, 1, u)) + 0.006;
    const groove = smooth(0.08, 0.16, Math.abs(u - 0.5) * 2 - 0.1) * 0.004;
    if (win) return { h: h + groove, c: mix(hex(0x5b3d28), hex(0xe2bc84), clamp(0.25 + h * 20 + (n - 0.5) * 0.8)), me: 1, ro: 0.28 + 0.25 * m };
    return { h: h + (m - 0.5) * 0.005 + groove, c: mix(hex(0x2a2730), hex(0x746c74), clamp(n * 1.6 - 0.3)), me: 0.85, ro: 0.45 + 0.2 * m };
  }
  const e = smooth(0, 0.05, d - wF);
  if (win) {  // szkło nad zielonym żarem: krąg destylacji wyryty dookoła znaku
    const r = Math.hypot(x, s), ring = Math.max(1 - Math.abs(r - 0.345) * 160, 1 - Math.abs(r - 0.322) * 200, 0);
    const g = Math.exp(-r * r * 9);
    const c = mix(hex(0x10241a), hex(0x3f7d49), clamp(g * 0.95 + (n - 0.5) * 0.5));
    return { h: -0.02 - ring * 0.004 + (n - 0.5) * 0.004, c: mix(mix(hex(0x0b1512), c, e), hex(0x8fd694), ring * 0.4), me: 0.1, ro: 0.3 + 0.25 * m };
  }
  const cr = 1 - smooth(0.0, 0.055, crack(x * 5 + n * 0.9, s * 5 + m * 0.4));
  const soot = Math.exp(-(x * x + s * s) * 8), rust = smooth(0.55, 0.75, fbm3(x * 6 + 40, s * 6, 2, 4));
  const c = mix(mix(hex(0x34313b), hex(0x17161b), clamp(soot + (n - 0.5))), hex(0x5e2a22), rust * 0.55);
  return { h: -0.02 - cr * 0.012 + (m - 0.5) * 0.006 + (n - 0.5) * 0.008, c: mix(mix(hex(0x131217), c, e), hex(0x060507), cr * 0.8), me: 0.35, ro: 0.72 };
}

function facet(win) {
  const nx = 260, ny = 216, g = new THREE.PlaneGeometry(HW * 2, HALF * 2, nx, ny), p = g.attributes.position;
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
  const cx = HW - 0.075, cy = HALF - 0.108;
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) grp.add(at(rivet(win ? 0.02 : 0.024, win ? 'brass' : 'iron'), sx * cx, sy * cy, 0.0));
  return grp;
}

function rib(win) {  // wałek na złączu pól z obejmami
  const pts = [];
  for (let i = 0; i <= 100; i++) pts.push(new THREE.Vector2(0.03 + 0.003 * Math.cos(i * 1.9), -HW + 2 * HW * i / 100));
  const g = new THREE.Group();
  g.add(metal(new THREE.LatheGeometry(pts, 24).rotateZ(Math.PI / 2), 'iron', 0.002));
  for (const x of [-0.42, -0.14, 0.14, 0.42]) {
    g.add(at(metal(new THREE.CylinderGeometry(0.042, 0.042, 0.05, 24).rotateZ(Math.PI / 2), 'iron', 0), x, 0, 0));
    for (const s of [-1, 1]) g.add(at(metal(new THREE.TorusGeometry(0.038, 0.007, 10, 28).rotateY(Math.PI / 2), win ? 'brass' : 'copper', 0), x + s * 0.03, 0, 0));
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
    drum.add(at(metal(new THREE.TorusGeometry(1.084, 0.011, 10, 160).rotateY(Math.PI / 2), 'copper', 0), s * (HW + 0.022), 0, 0));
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
