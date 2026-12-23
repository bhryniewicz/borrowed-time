// Pusty bęben (8 płaskich pól) na jeden krok obrotu: PHASES klatek co 45° / PHASES. Symbole i napisy dokłada shader
// w grze, więc nagrody można zmieniać bez renderowania. Dwa odlewy: `drum_iron` (zwykłe pola), `drum_gold` (rzadkie).
import * as THREE from 'three';
import { accumulate, toPng } from '/transitions/common.js';
import { FIELDS, STEP, HALF, MAT, at, clamp, fbm3, metal, paint, rivet, shadows, smooth, studio } from './kit.js';

export const PHASES = 16;
const W = 520, H = 576, HW = 0.70, SUB = 48;
const mix = (a, b, t) => a.map((v, i) => v + (b[i] - v) * t);
const hex = (h) => new THREE.Color(h).toArray();

/** Relief pola: wysokość, kolor, metaliczność, szorstkość w punkcie (x wzdłuż osi, s w poprzek). */
function relief(x, s, gold) {
  const n = fbm3(x * 9 + 3, s * 9 + 7, 1, 4), m = fbm3(x * 34, s * 34, 9, 3);
  const bx = HW - 0.012, by = HALF - 0.052, cut = 0.075;
  const ax = Math.abs(x), as = Math.abs(s);
  // odległość do krawędzi ramki ze ściętymi rogami (dodatnia w środku)
  const d = Math.min(bx - ax, by - as, (bx - ax + by - as - cut) * 0.7071);
  const wF = gold ? 0.062 : 0.05;
  if (d < 0) return { h: -0.012 + (m - 0.5) * 0.01, c: mix(hex(0x1d1b21), hex(0x3a3843), n), me: 0.7, ro: 0.65 };
  if (d < wF) {
    const u = d / wF;
    let h = 0.03 * smooth(0, 0.22, u) * (1 - smooth(0.8, 1, u)) + 0.006;
    if (gold) {  // sznur: skręcony wałek między dwiema listwami
      const along = (by - as < bx - ax ? x : s) * 95, rope = Math.sqrt(Math.max(0, 1 - ((u - 0.5) / 0.3) ** 2));
      h = 0.024 * smooth(0, 0.12, u) * (1 - smooth(0.9, 1, u)) - 0.01 * smooth(0.12, 0.2, u) * (1 - smooth(0.8, 0.88, u))
        + rope * (0.022 + 0.007 * Math.sin(along + u * 5));
      const w = clamp(0.25 + h * 26 + (n - 0.5) * 0.7);
      return { h: h + (m - 0.5) * 0.002, c: mix(hex(0x5f4029), hex(0xe8c48c), w), me: 1, ro: 0.27 + 0.25 * m };
    }
    return { h: h + (m - 0.5) * 0.004, c: mix(hex(0x2c2a33), hex(0x7d7780), clamp(n * 1.5 - 0.25)), me: 0.85, ro: 0.42 + 0.2 * m };
  }
  const e = smooth(0, 0.035, d - wF);
  if (gold) {  // płyta z czerwonej emalii z rytą kratą
    const g = Math.min(Math.abs(((x + s) * 9 % 1 + 1) % 1 - 0.5), Math.abs(((x - s) * 9 % 1 + 1) % 1 - 0.5));
    const line = 1 - smooth(0.02, 0.06, g);
    return { h: -0.016 - line * 0.003 + (m - 0.5) * 0.002, c: mix(mix(hex(0x220a0d), hex(0x4a1216), e * (0.55 + n * 0.5)), hex(0x1a0709), line * 0.55),
      me: 0.15, ro: 0.42 + 0.2 * m };
  }
  const scratch = smooth(0.66, 0.72, fbm3(x * 4 + s * 30, s * 5, 4, 2));
  return { h: -0.016 + (m - 0.5) * 0.007 + (n - 0.5) * 0.006, c: mix(hex(0x1c1b22), hex(0x3a3947), clamp(e * 0.75 * (0.35 + n * 0.9) + scratch * 0.12)),
    me: 0.05, ro: 0.88 };
}

function facet(gold) {
  const nx = 520, ny = 300, g = new THREE.PlaneGeometry(HW * 2, HALF * 2, nx, ny), p = g.attributes.position;
  const col = new Float32Array(p.count * 3), mr = new Uint8Array(p.count * 4);
  for (let i = 0; i < p.count; i++) {
    const f = relief(p.getX(i), p.getY(i), gold);
    p.setZ(i, f.h);
    col.set(f.c, i * 3);
    mr.set([0, f.ro * 255, f.me * 255, 255], (ny - Math.floor(i / (nx + 1))) * (nx + 1) * 4 + (i % (nx + 1)) * 4);
  }
  g.setAttribute('color', new THREE.BufferAttribute(col, 3));
  g.computeVertexNormals();
  const t = new THREE.DataTexture(mr, nx + 1, ny + 1);
  t.magFilter = t.minFilter = THREE.LinearFilter; t.needsUpdate = true;
  const grp = new THREE.Group();
  grp.add(new THREE.Mesh(g, new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 1, metalness: 1,
    roughnessMap: t, metalnessMap: t, envMapIntensity: gold ? 1.2 : 0.9 })));
  const cx = HW - 0.012 - 0.052, cy = HALF - 0.052 - 0.052;
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) {
    if (gold) {
      const b = metal(new THREE.CylinderGeometry(0.036, 0.042, 0.03, 20).rotateX(Math.PI / 2), 'brass', 0);
      grp.add(at(b, sx * cx, sy * cy, 0.02));
      const gem = new THREE.Mesh(paint(new THREE.OctahedronGeometry(0.026, 1), 'cloth'),
        new THREE.MeshStandardMaterial({ color: 0xff2a22, roughness: 0.12, metalness: 0.1, emissive: 0x7a0806, flatShading: true }));
      grp.add(at(gem, sx * cx, sy * cy, 0.04));
    } else grp.add(at(rivet(0.02), sx * cx, sy * cy, 0.02));
  }
  if (!gold) for (let k = -2; k <= 2; k++) for (const sy of [-1, 1]) grp.add(at(rivet(0.0115), k * 0.2, sy * (HALF - 0.052 - 0.025), 0.032));
  return grp;
}

function rib() {  // okuty wałek na złączu pól: żelazo, mosiężne obejmy
  const pts = [];
  for (let i = 0; i <= 120; i++) {
    const x = -HW + 2 * HW * i / 120, c = Math.min(...[0, 0.34, 0.64].map((k) => Math.abs(Math.abs(x) - k)));
    pts.push(new THREE.Vector2(0.036 + 0.004 * Math.cos(x * 40) + (c < 0.045 ? 0.012 : 0), x));
  }
  const g = new THREE.Group(), rod = metal(new THREE.LatheGeometry(pts, 24).rotateZ(Math.PI / 2), 'iron', 0.002);
  g.add(rod);
  for (const x of [-0.64, -0.34, 0, 0.34, 0.64]) {
    const c = metal(new THREE.TorusGeometry(0.044, 0.0085, 10, 28).rotateY(Math.PI / 2), 'brass', 0);
    g.add(at(c.clone(), x - 0.032, 0, 0), at(c, x + 0.032, 0, 0));
    g.add(at(metal(new THREE.CylinderGeometry(0.05, 0.05, 0.05, 24).rotateZ(Math.PI / 2), 'iron', 0), x, 0, 0));
  }
  return g;
}

export async function make(kind) {
  const gold = kind === 'drum_gold';
  const { r, scene, shot } = studio(W, H, { span: 1.3, map: 1024, warm: 1.7 });
  const drum = new THREE.Group(), f = facet(gold), b = rib();
  for (let i = 0; i < FIELDS; i++) {
    const a = new THREE.Group();
    const ff = f.clone(); ff.position.z = 1; a.add(ff);
    const rr = b.clone(); rr.position.set(0, HALF - 0.012, 0.992); a.add(rr);
    a.rotation.x = -i * STEP;
    drum.add(a);
  }
  for (const s of [-1, 1]) {  // tarcze boczne i kołki zapadki (3 na pole)
    const disc = metal(new THREE.CylinderGeometry(1.092, 1.092, 0.05, 160, 3).rotateZ(Math.PI / 2), 'iron', 0.003);
    drum.add(at(disc, s * (HW + 0.03), 0, 0));
    drum.add(at(metal(new THREE.TorusGeometry(1.09, 0.012, 10, 160).rotateY(Math.PI / 2), 'brass', 0), s * (HW + 0.03), 0, 0));
    for (let i = 0; i < FIELDS * 3; i++) {
      const pg = new THREE.Group(), peg = metal(new THREE.CylinderGeometry(0.015, 0.02, 0.1, 14), 'brass', 0);
      pg.add(at(peg, 0, 1.075, 0));
      pg.add(at(metal(new THREE.SphereGeometry(0.02, 14, 10), 'brass', 0), 0, 1.125, 0));
      pg.position.x = s * (HW + 0.078);
      pg.rotation.x = (i + 0.5) * STEP / 3;
      drum.add(pg);
    }
  }
  shadows(drum);
  scene.add(drum);
  scene.background = new THREE.Color(0x060508);
  return {
    frames: PHASES,
    render(i, n) {
      drum.rotation.x = i / PHASES * STEP;  // + = górne pola schodzą w dół
      return { [kind]: toPng(accumulate(r, n || SUB, shot), (R, G, B) => [R, G, B]) };
    },
  };
}
