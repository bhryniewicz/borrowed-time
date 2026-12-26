// Gabinet Kadr za postacią: sklepienie, regał segregatorów, rury głosowe, zielone okno, lampa.
import * as THREE from 'three';

let seed = 7;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const mat = (c, rough = 0.85, metal = 0) => new THREE.MeshStandardMaterial({ color: c, roughness: rough, metalness: metal });

export function buildOffice() {
  const s = new THREE.Scene();
  s.background = new THREE.Color('#0d0c0f');
  s.fog = new THREE.Fog('#17151d', 7, 15);
  const add = (geo, m, x, y, z, rx = 0, ry = 0, rz = 0) => {
    const o = new THREE.Mesh(geo, m); o.position.set(x, y, z); o.rotation.set(rx, ry, rz); s.add(o); return o;
  };
  const box = (w, h, d, m, x, y, z, rz = 0) => add(new THREE.BoxGeometry(w, h, d), m, x, y, z, 0, 0, rz);
  const stones = ['#3b3947', '#34323f', '#413f4c', '#2f2d39'].map((c) => mat(c));
  // ściana z ciosów
  for (let r = 0; r < 14; r++) for (let c = -1; c < 12; c++) {
    const x = -6.6 + c * 1.15 + (r % 2) * 0.57;
    const y = -3.4 + r * 0.55;
    if (((x - 2.35) / 0.95) ** 2 + (Math.max(0, y - 0.9) / 1.1) ** 2 < 1 && y > -1.3) continue;
    box(1.1, 0.5, 0.3, stones[Math.floor(rnd() * 4)], x, y, -4 + rnd() * 0.07);
  }
  // zielone okno (duch za szybą)
  const pane = new THREE.MeshBasicMaterial({ color: '#3f6145' });
  box(1.9, 2.4, 0.05, pane, 2.35, -0.1, -4.25);
  add(new THREE.CircleGeometry(0.95, 40), pane, 2.35, 1.1, -4.22);
  const lead = mat('#141317');
  for (const x of [-0.45, 0, 0.45]) box(0.06, 3.4, 0.08, lead, 2.35 + x, 0.35, -4.1);
  for (const y of [-0.8, -0.1, 0.6, 1.2]) box(1.9, 0.05, 0.08, lead, 2.35, y, -4.1);
  add(new THREE.TorusGeometry(1.02, 0.13, 10, 40, Math.PI), stones[2], 2.35, 1.1, -3.85);
  for (const x of [-1.02, 1.02]) box(0.26, 2.5, 0.3, stones[2], 2.35 + x, -0.1, -3.85);
  // żebra sklepienia
  for (const [x, z] of [[-3.1, -2.6], [0.4, -2.8], [3.9, -2.6]]) {
    add(new THREE.TorusGeometry(1.78, 0.13, 10, 40, Math.PI), stones[0], x, 1.35, z);
    add(new THREE.CylinderGeometry(0.17, 0.2, 5, 12), stones[1], x - 1.75, -1.15, z);
    add(new THREE.CylinderGeometry(0.3, 0.17, 0.3, 12), stones[2], x - 1.75, 1.3, z);
  }
  // regał z segregatorami
  const wood = mat('#33262a');
  const covers = ['#6e1719', '#3a1416', '#4b4a5a', '#353441', '#8a6a6c', '#4a3a2c', '#2b3a30'].map((c) => mat(c, 0.7));
  const paper = mat('#c7a9a4');
  for (let r = 0; r < 5; r++) {
    const y = -2.2 + r * 0.95;
    box(3.3, 0.1, 0.7, wood, -2.75, y, -3.2);
    let x = -4.25;
    while (x < -1.3) {
      const w = 0.13 + rnd() * 0.13; const h = 0.58 + rnd() * 0.2;
      if (rnd() < 0.1) { x += 0.22; continue; }
      const t = rnd() < 0.12 ? 0.14 : 0;
      box(w, h, 0.5, covers[Math.floor(rnd() * covers.length)], x + w / 2, y + h / 2 + 0.05, -3.15, t);
      box(w * 0.62, 0.17, 0.02, paper, x + w / 2, y + h * 0.66, -2.88, t);
      x += w + 0.02;
    }
  }
  for (const x of [-4.4, -1.12]) box(0.13, 5.4, 0.75, wood, x, 0.2, -3.2);
  // rury głosowe
  const brass = mat('#75604a', 0.42, 0.55);
  const steel = mat('#74778a', 0.45, 0.6);
  const pipe = (pts, r, m) => add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), false, 'catmullrom', 0.15), 80, r, 12), m, 0, 0, 0);
  pipe([[-6, 1.95, -2.5], [0.2, 1.95, -2.5], [0.75, 1.9, -2.5], [0.8, 1.2, -2.5], [0.8, -3, -2.5]], 0.1, brass);
  pipe([[-6, 2.25, -2.6], [0.7, 2.25, -2.6], [1.1, 2.2, -2.6], [1.12, 1.6, -2.6], [1.12, -3, -2.6]], 0.075, steel);
  pipe([[6, 1.8, -2.4], [3.9, 1.8, -2.4], [3.6, 1.7, -2.4], [3.58, 1.2, -2.4], [3.58, -3, -2.4]], 0.12, brass);
  for (const [x, y, z] of [[0.8, 0.7, -2.5], [0.8, -0.6, -2.5], [3.58, 0.4, -2.4], [3.58, -0.9, -2.4]]) add(new THREE.CylinderGeometry(0.17, 0.17, 0.12, 14), steel, x, y, z);
  // proporzec
  const cloth = new THREE.Shape([[-0.42, 0], [0.42, 0], [0.42, -1.5], [0, -1.95], [-0.42, -1.5]].map((p) => new THREE.Vector2(...p)));
  add(new THREE.ShapeGeometry(cloth), new THREE.MeshStandardMaterial({ color: '#8a1c1e', side: 2, emissive: '#2a0a0b' }), -0.15, 2.2, -2.95);
  // lampa biurowa (z lewej, przy postaci)
  const glow = new THREE.MeshBasicMaterial({ color: '#ffc27a' });
  add(new THREE.CylinderGeometry(0.035, 0.045, 1.6, 10), brass, -2.15, -1.15, -0.9);
  add(new THREE.CylinderGeometry(0.16, 0.42, 0.36, 24, 1, true), new THREE.MeshStandardMaterial({ color: '#6b4a34', side: 2, emissive: '#7a3f1c', emissiveIntensity: 0.8 }), -2.15, -0.22, -0.9);
  add(new THREE.SphereGeometry(0.15, 16, 12), glow, -2.15, -0.42, -0.85);
  // światła
  s.add(new THREE.HemisphereLight('#4a4560', '#15131a', 1.5));
  const L = (c, i, x, y, z, d) => { const l = new THREE.PointLight(c, i, d, 1.7); l.position.set(x, y, z); s.add(l); };
  L('#ff9b52', 13, -2.1, -0.4, -1.4, 9);
  L('#71b071', 16, 2.3, 0.6, -2.7, 7);
  L('#ef4a2a', 2.2, 0.2, 1.4, -2.0, 4);
  return s;
}
