// Kantorek SIARKI: lakierowana boazeria, palenisko z rusztem, rury, zaluzje, biurko z teczkami. Srodek kadru spokojny (tam stoi akwizytor).
import * as THREE from 'three';
let sd = 7; const rnd = () => { sd = (sd * 16807) % 2147483647; return sd / 2147483647; };
const M = (c, o = {}) => new THREE.MeshPhysicalMaterial({ color: new THREE.Color(c), roughness: 0.55, metalness: 0, ...o });
const glow = (c, k) => new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k), toneMapped: true });
export const boothCam = () => { const c = new THREE.PerspectiveCamera(34, 1400 / 1080, 0.1, 60); c.position.set(0, 3.05, 11.2); c.lookAt(0, 2.45, 0); return c; };
function forkShape() { // godlo: widelki
  const g = new THREE.Group(), pts = []; for (let i = 0; i <= 20; i++) { const a = Math.PI + Math.PI * i / 20; pts.push(new THREE.Vector3(Math.cos(a) * 0.42, 0.4 + Math.sin(a) * 0.42, 0)); }
  return { g, pts };
}
function fork(mat, s) { const { g, pts } = forkShape(); const tube = (a, r) => { const m = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(a), 24, r, 10), mat); g.add(m); };
  tube(pts, 0.085); tube([new THREE.Vector3(0, -0.62, 0), new THREE.Vector3(0, 0, 0)], 0.085); const rg = new THREE.Mesh(new THREE.TorusGeometry(0.17, 0.065, 12, 32), mat); rg.position.y = -0.78; g.add(rg);
  for (const x of [-1, 1]) { const c = new THREE.Mesh(new THREE.ConeGeometry(0.085, 0.5, 10), mat); c.position.set(x * 0.385, 0.64, 0); c.rotation.z = x * 0.18; g.add(c); } g.scale.setScalar(s); return g; }
export function buildBooth(r) {
  const S = new THREE.Scene(); S.background = new THREE.Color('#120709'); S.fog = new THREE.FogExp2('#2a0b0a', 0.028);
  const G = new THREE.Group();
  const add = (geo, m, x, y, z, o = {}) => { const k = new THREE.Mesh(geo, m); k.position.set(x, y, z); if (o.r) k.rotation.set(...o.r); k.castShadow = o.cs !== false; k.receiveShadow = true; (o.p || G).add(k); return k; };
  const B = (w, h, d) => new THREE.BoxGeometry(w, h, d), C = (a, b, h, n = 28) => new THREE.CylinderGeometry(a, b, h, n);
  const wood = M('#4a1214', { roughness: 0.42, clearcoat: 0.6, clearcoatRoughness: 0.35 }), woodD = M('#260a0d', { roughness: 0.6 }), woodL = M('#6e1a1b', { roughness: 0.4, clearcoat: 0.7 });
  const iron = M('#2a2630', { metalness: 0.6, roughness: 0.5 }), steel = M('#74778a', { metalness: 0.75, roughness: 0.38 }), copper = M('#5d2c26', { metalness: 0.6, roughness: 0.42 });
  const bone = M('#d8b5b5', { roughness: 0.9 }), scab = M('#6e1719', { roughness: 0.7 }), blood = M('#ac1717', { roughness: 0.5 });
  // sciana: boazeria
  add(B(16, 9, 0.3), woodD, 0, 4, -2.3);
  for (let i = -5; i <= 5; i++) { const x = i * 1.32; add(B(0.16, 9, 0.22), wood, x, 4, -2.08);
    for (const [y, h] of [[0.9, 1.5], [3.2, 2.5], [6.0, 2.6]]) { add(B(0.98, h, 0.1), wood, x + 0.66, y, -2.12); add(B(0.72, h - 0.28, 0.07), woodD, x + 0.66, y, -2.06); } }
  for (const y of [1.78, 4.58]) { add(B(16, 0.16, 0.34), woodL, 0, y, -2.02); add(B(16, 0.05, 0.4), iron, 0, y + 0.1, -2.02); }
  // palenisko z lewej
  const f = new THREE.Group(); f.position.set(-3.75, 2.95, -1.85); G.add(f);
  add(new THREE.CircleGeometry(1.12, 48), glow('#ff5a1c', 1.6), 0, 0, 0.12, { p: f, cs: false }); add(new THREE.CircleGeometry(0.72, 48), glow('#ffb060', 1.5), 0, -0.28, 0.13, { p: f, cs: false });
  add(new THREE.TorusGeometry(1.22, 0.2, 18, 60), iron, 0, 0, 0.18, { p: f }); add(new THREE.TorusGeometry(1.45, 0.08, 14, 60), copper, 0, 0, 0.14, { p: f });
  for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; add(new THREE.SphereGeometry(0.065, 12, 10), steel, Math.cos(a) * 1.22, Math.sin(a) * 1.22, 0.37, { p: f }); }
  for (let i = -3; i <= 3; i++) add(C(0.05, 0.05, 2 * Math.sqrt(1.25 - i * i * 0.11)), iron, i * 0.33, 0, 0.34, { p: f });
  add(C(0.05, 0.05, 2.3), iron, 0, 0.35, 0.38, { p: f, r: [0, 0, Math.PI / 2] });
  // zaluzja z zarem z prawej
  const z = new THREE.Group(); z.position.set(3.75, 3.35, -1.85); G.add(z); add(B(2.3, 2.5, 0.05), glow('#e8431a', 1.05), 0, 0, 0.08, { p: z, cs: false });
  for (let i = 0; i < 11; i++) add(B(2.3, 0.18, 0.05), woodD, 0, -1.13 + i * 0.226, 0.22, { p: z, r: [0.62, 0, 0] });
  for (const x of [-1.22, 1.22]) add(B(0.18, 2.8, 0.3), woodL, x, 0, 0.2, { p: z }); for (const y of [-1.34, 1.34]) add(B(2.62, 0.18, 0.3), woodL, 0, y, 0.2, { p: z });
  // rury, manometry
  const pipe = (pts, rad, m) => { const k = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(...p)), false, 'catmullrom', 0.12), 90, rad, 16), m); k.castShadow = k.receiveShadow = true; G.add(k); };
  pipe([[-7, 5.5, -1.6], [-1.9, 5.5, -1.6], [-1.75, 5.65, -1.6], [-1.75, 8, -1.6]], 0.15, copper); pipe([[-3.75, 4.4, -1.6], [-3.75, 5.5, -1.6]], 0.2, iron); pipe([[7, 5.25, -1.6], [2.0, 5.25, -1.6], [1.85, 5.4, -1.6], [1.85, 8, -1.6]], 0.13, iron); pipe([[7, 5.62, -1.55], [2.45, 5.62, -1.55], [2.3, 5.77, -1.55], [2.3, 8, -1.55]], 0.09, copper);
  for (const [x, y] of [[-5, 5.5], [-2.6, 5.5], [3.2, 5.25], [5, 5.25]]) { add(C(0.21, 0.21, 0.12), steel, x, y, -1.6, { r: [0, 0, Math.PI / 2] }); }
  for (const [x, y] of [[2.6, 4.92], [-2.35, 5.05]]) { add(C(0.27, 0.27, 0.12, 36), iron, x, y, -1.4, { r: [Math.PI / 2, 0, 0] }); add(C(0.22, 0.22, 0.02, 36), bone, x, y, -1.33, { r: [Math.PI / 2, 0, 0] }); add(B(0.03, 0.18, 0.02), blood, x + 0.05, y + 0.05, -1.3, { r: [0, 0, -0.7] }); }
  // proporzec z godlem posrodku, przygaszony
  const bs = new THREE.Shape(); bs.moveTo(-0.95, 1.55); bs.lineTo(0.95, 1.55); bs.lineTo(0.95, -1.75); bs.lineTo(0, -1.2); bs.lineTo(-0.95, -1.75); bs.closePath();
  add(new THREE.ExtrudeGeometry(bs, { depth: 0.04, bevelEnabled: false }), M('#5a1417', { roughness: 0.95 }), 0, 4.95, -1.9);
  add(C(0.05, 0.05, 2.2), iron, 0, 6.5, -1.8, { r: [0, 0, Math.PI / 2] }); const em = fork(M('#8a6a6c', { metalness: 0.2, roughness: 0.7 }), 0.62); em.position.set(0, 4.95, -1.8); G.add(em);
  // regaly teczek po bokach
  const folder = (x, y, z0, w, h, d, m, ry) => { const g = new THREE.Group(); g.position.set(x, y, z0); g.rotation.y = ry; G.add(g); add(B(w, h, d), m, 0, 0, 0, { p: g }); add(B(w * 0.95, h * 0.62, d * 0.97), bone, 0.05 * w, 0, 0.03, { p: g }); add(B(0.18, h * 0.7, 0.03), M('#b18b8b'), -w * 0.22, 0, d / 2 + 0.03, { p: g }); return g; };
  const fm = [scab, M('#3a1416'), M('#8a2a22'), M('#353441'), M('#5a2a22')];
  for (const s of [-1, 1]) { add(B(1.7, 0.1, 0.9), woodL, s * 5.4, 1.95, -1.4); for (let i = 0; i < 8; i++) add(B(0.17, 0.75 + rnd() * 0.2, 0.55), fm[Math.floor(rnd() * 5)], s * 5.4 - 0.68 + i * 0.2, 2.42, -1.4, { r: [0, 0, (rnd() - 0.5) * 0.08] }); }
  // przedmioty na biurku (osobna grupa: odbicie w lakierze)
  const T = 0.42, wall = G.children.slice(); const before = G.children.length; let y = T;
  for (let i = 0; i < 9; i++) { const h = 0.13 + rnd() * 0.09; folder(-4.05 + (rnd() - 0.5) * 0.18, y + h / 2, 2.0, 1.75 + rnd() * 0.2, h, 1.25, fm[i % 5], (rnd() - 0.5) * 0.3); y += h; }
  y = T; for (let i = 0; i < 5; i++) { const h = 0.14 + rnd() * 0.08; folder(4.3 + (rnd() - 0.5) * 0.2, y + h / 2, 1.5, 1.7, h, 1.2, fm[(i + 2) % 5], -0.2 + (rnd() - 0.5) * 0.3); y += h; }
  add(C(0.34, 0.4, 0.16, 36), iron, 4.35, y + 0.08, 1.5); add(C(0.2, 0.3, 0.12), steel, 4.35, y + 0.2, 1.5); // stempel
  add(new THREE.LatheGeometry([[0, 0], [0.2, 0], [0.12, 0.18], [0.1, 0.34], [0.2, 0.52], [0.18, 0.66], [0, 0.74]].map((p) => new THREE.Vector2(...p)), 32), M('#6e1719', { clearcoat: 1, roughness: 0.25 }), 4.35, y + 0.24, 1.5);
  // lampa biurowa z lewej
  add(C(0.36, 0.42, 0.1, 36), iron, -2.55, T + 0.05, 1.2); pipe([[-2.55, T, 1.2], [-2.6, 1.3, 1.1], [-2.9, 1.95, 1.2], [-2.75, 2.2, 1.35]], 0.04, steel);
  add(new THREE.ConeGeometry(0.42, 0.42, 36, 1, true), M('#6e1719', { side: 2, clearcoat: 1, roughness: 0.3 }), -2.6, 2.1, 1.4, { r: [0, 0, 0.28], cs: false }); add(new THREE.SphereGeometry(0.13, 20, 16), glow('#ffd6a0', 2.4), -2.56, 1.92, 1.42, { cs: false });
  // kalamarz z piorem-widelkami, dzwonek
  add(C(0.2, 0.26, 0.3, 28), M('#1b1a1d', { roughness: 0.15, clearcoat: 1 }), 2.75, T + 0.15, 2.3); const pn = fork(steel, 0.42); pn.position.set(2.86, T + 0.72, 2.3); pn.rotation.z = -0.25; G.add(pn);
  const items = G.children.slice(before);
  // blat: odbicie = lustrzana kopia pod polprzezroczystym lakierem
  const mir = new THREE.Group(); for (const o of G.children) mir.add(o.clone(true)); mir.scale.y = -1; mir.position.y = 2 * T; mir.traverse((o) => { o.castShadow = false; }); S.add(mir);
  S.add(G); S.fog.color.set('#2a0b0a');
  const top = new THREE.Mesh(B(11.6, 0.14, 4.4), M('#4a0f12', { roughness: 0.18, clearcoat: 1, clearcoatRoughness: 0.08, transparent: true, opacity: 0.86 })); top.position.set(0, T - 0.07, 1.9); top.receiveShadow = true; S.add(top);
  const fr = new THREE.Mesh(B(11.8, 0.2, 0.12), M('#8a2220', { roughness: 0.2, clearcoat: 1 })); fr.position.set(0, T - 0.1, 4.12); S.add(fr);
  const ed = new THREE.Mesh(B(11.8, 0.03, 0.14), steel); ed.position.set(0, T - 0.215, 4.13); S.add(ed);
  const bd = new THREE.Mesh(B(11.6, 3, 0.1), woodD); bd.position.set(0, -1.3, 4.0); S.add(bd);
  for (let i = -3; i <= 3; i++) { const p = new THREE.Mesh(B(1.3, 0.62, 0.08), wood); p.position.set(i * 1.55, -0.28, 4.08); S.add(p); }
  // swiatla
  S.add(new THREE.HemisphereLight('#6a4048', '#3a1210', 1.1));
  const L = new THREE.SpotLight('#ffd2a0', 260, 30, 0.62, 0.8, 2); L.position.set(-4.5, 9.5, 8); L.target.position.set(0.5, 1.2, 0); L.castShadow = true; L.shadow.mapSize.set(2048, 2048); L.shadow.bias = -0.0006; L.shadow.radius = 6; S.add(L, L.target);
  const pt = (c, i, x, yy, zz, d = 12) => { const l = new THREE.PointLight(c, i, d, 2); l.position.set(x, yy, zz); S.add(l); };
  pt('#ff5420', 42, -3.75, 2.9, -0.4); pt('#ff4418', 26, 3.75, 3.4, -0.5); pt('#ffc48a', 14, -2.56, 1.75, 1.5, 7); pt('#ff6a40', 9, 0, 6.2, 1.0, 9);
  return S;
}
