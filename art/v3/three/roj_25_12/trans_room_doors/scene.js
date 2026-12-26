// Przejście między salami: brama boczna, górna, właz, pas muru z portalem, kurz. 1 jednostka = 1 komórka = 3 px ekranu.
import * as THREE from 'three';
const S = 6;                                              // nadpróbkowanie na komórkę
const MATS = ['', 'stone', 'arch', 'mortar', 'iron', 'steel', 'dark', 'slab', 'lamp', 'cloth', 'dust', 'chain', 'cap'];
let seed = 1;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const white = () => new THREE.MeshLambertMaterial({ color: 0xffffff });
let gid = 1;
function add(p, geo, mat, x = 0, y = 0, z = 0, o = {}) {
  const m = new THREE.Mesh(geo, white());
  m.position.set(x, y, z); if (o.r) m.rotation.set(...o.r);
  const g = o.g ?? (gid = gid % 250 + 1);
  m.userData = { mat: MATS.indexOf(mat), g, tone: o.tone ?? .82 + rnd() * .36 };
  m.castShadow = !o.move; m.receiveShadow = true; p.add(m); return m;
}
const box = (w, h, d) => new THREE.BoxGeometry(w, h, d);
const cyl = (r, h, n = 10) => new THREE.CylinderGeometry(r, r, h, n);
// ciosany kamień: pudełko ze ściętym przodem i lekko przesuniętymi narożnikami
function rock(w, h, d, b = 1.1) {
  const g = new THREE.BoxGeometry(w, h, d, 1, 1, 1).toNonIndexed(), a = g.attributes.position;
  const j = {};
  for (let i = 0; i < a.count; i++) {
    const v = [a.getX(i), a.getY(i), a.getZ(i)], k = v.map((n) => Math.sign(n)).join();
    j[k] ??= [rnd() * b * .8, rnd() * b * .8, rnd() * b];
    a.setXYZ(i, ...v.map((n, q) => n - Math.sign(n) * j[k][q]));
  }
  g.computeVertexNormals(); return g;
}
function gear(r, n, d) {
  const s = new THREE.Shape();
  for (let i = 0; i < n * 4; i++) { const q = i % 4 < 2 ? r : r * .8, t = (i + .5) / (n * 4) * Math.PI * 2; s[i ? 'lineTo' : 'moveTo'](q * Math.cos(t), q * Math.sin(t)); }
  for (let i = 0; i < 4; i++) { const h = new THREE.Path(), t = i * Math.PI / 2 + .785; h.absarc(r * .45 * Math.cos(t), r * .45 * Math.sin(t), r * .17, 0, 7); s.holes.push(h); }
  return new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: false });
}
const OPEN = [0, .1, .34, .64, .9, 1], CLOSE = [1, .55, 0, .09, 0, 0];   // wysokość kraty w klatkach otwierania i opadania

// Mur z łukową bramą; a = pół szerokości światła, sp = początek łuku, top = wysokość muru
function gate(o, up) {
  const { a, sp, top, x0, x1, th = 20, ring = 7, ch = 10 } = o, g = new THREE.Group(), R = a + ring;
  const sh = new THREE.Shape([[x0, 0], [x1, 0], [x1, top], [x0, top]].map((p) => new THREE.Vector2(...p)));
  const h = new THREE.Path(); h.moveTo(a, 0); h.lineTo(a, sp); h.absarc(0, sp, a, 0, Math.PI); h.lineTo(-a, 0); h.lineTo(a, 0); sh.holes.push(h);
  add(g, new THREE.ExtrudeGeometry(sh, { depth: 5, bevelEnabled: false, curveSegments: 20 }), 'mortar', 0, 0, -5.6, { tone: 1 });
  for (let r = 0, y = 0; y < top - 1; r++, y += ch) {
    const hh = Math.min(ch, top - y), yt = y + hh - sp, half = yt <= 0 ? R : yt < R ? Math.sqrt(R * R - yt * yt) : 0;
    const run = (s, e) => { let x = s; while (x < e - .5) { let w = 13 + rnd() * 9; if (e - x - w < 7) w = e - x; add(g, rock(w - 1, hh - 1, 5), 'stone', x + w / 2, y + hh / 2, -2 + rnd() * .8); x += w; } };
    if (half) { run(x0, -half); run(half, x1); } else run(x0 - (r % 2) * 5, x1);
  }
  const n = o.vn ?? 9;                                    // klińce łuku i węgary
  for (let i = 0; i < n; i++) { const t = (i + .5) / n * Math.PI, k = i === (n - 1) / 2 ? 2 : 0; add(g, rock(ring + k * 1.5, Math.PI * (a + ring / 2) / n - .8, 9 + k), 'arch', (a + ring / 2 + k / 2) * Math.cos(t), sp + (a + ring / 2 + k / 2) * Math.sin(t), 2.4, { r: [0, 0, t], tone: 1.2 + (i % 2) * .16 }); }
  for (const s of [-1, 1]) for (let y = 0, r = 0; y < sp - 1; r++) { const hh = Math.min(sp / Math.round(sp / 11), sp - y); add(g, rock(ring + (r % 2) * 2.5, hh - .8, 9), 'arch', s * (a + ring / 2 + (r % 2) * 1.2), y + hh / 2, 2, { tone: 1.12 + (r % 2) * .14 }); y += hh; }
  // korytarz za bramą: posadzka, ściany i ciemność
  add(g, box(2 * a + 8, 1, 70), 'slab', 0, -.4, -35, { tone: .8 });
  for (let i = 0; i < 5; i++) add(g, box(2 * a - 2, .8, 9), 'slab', 0, .3, -9 - i * 11, { tone: .7 + (i % 2) * .2 });
  for (const s of [-1, 1]) for (let i = 0; i < 4; i++) for (let j = 0; j < 7; j++) add(g, box(2, 10, 14), 'stone', s * (a + 1), 5 + j * 11, -13 - i * 15 - (j % 2) * 6, { tone: .7 });
  add(g, box(2 * a + 8, sp + a + 6, 1), 'dark', 0, (sp + a) / 2, o.deep ?? -72, { tone: 1 });
  // próg
  add(g, rock(2 * R + 6, 3.4, 9, .6), 'cap', 0, 1.4, 6, { tone: 1.05 });
  add(g, rock(2 * R + 16, 2, 10, .6), 'cap', 0, .3, 13, { tone: .9 });
  // gzyms
  for (let x = x0 - 2; x < x1; x += 17) add(g, rock(16.2, 5, 12), 'cap', x + 8.5, top + 2, 0);
  // krata
  const H = sp + a + 4, lift = (H - (o.left ?? 9)) * up, P = new THREE.Group(); P.position.set(0, lift, -8); g.add(P);
  const nb = o.bars ?? 7, id = 251, clip = [new THREE.Plane(new THREE.Vector3(0, -1, 0), top)];
  for (let i = 0; i < nb; i++) { const x = -a + 2 * a * (i + .5) / nb; add(P, box(2.1, H - 3, 2), 'steel', x, H / 2 + 2, 0, { move: 1, g: id, tone: 1.05 }); add(P, new THREE.ConeGeometry(1.7, 5, 4), 'steel', x, 2, 0, { move: 1, g: id, r: [Math.PI, .78, 0], tone: 1.2 }); }
  for (let y = 9; y < H - 2; y += o.step ?? 13) { add(P, box(2 * a + 2, 2.4, 2.6), 'steel', 0, y, .9, { move: 1, g: 252, tone: .92 }); for (let i = 0; i < nb; i++) add(P, box(1.4, 1.4, 1), 'steel', -a + 2 * a * (i + .5) / nb, y, 2.6, { move: 1, g: 252, tone: 1.6 }); }
  P.traverse((m) => { if (m.isMesh) m.userData.clip = clip; });
  // napęd: belka, koła zębate, łańcuch
  for (const [gx, gy, gr, dir] of o.gears) {
    add(g, cyl(gr * .9, 2, 16), 'iron', gx, gy, 3.4, { r: [Math.PI / 2, 0, 0], tone: .75, g: 240 });
    const w = add(g, gear(gr, 10, 2), 'steel', gx, gy, 4.8, { move: 1, tone: .9, g: 241 }); w.rotation.z = dir * up * Math.PI * 2 * 2 / 10 * 2.25;
    add(g, cyl(gr * .22, 3, 8), 'iron', gx, gy, 6.5, { r: [Math.PI / 2, 0, 0], tone: 1.4, g: 242 });
    const ce = gy - gr * .2, cx = gx + dir * gr * .95, off = up * 8 % 4;
    for (let y = ce; y > ce - o.chain; y -= 4) add(g, box(((y / 4 | 0) % 2) ? 1.2 : 2.6, 3.4, 1.4), 'chain', cx, y - off * .9, 5.4, { move: 1, tone: 1.1, g: 243 });
    add(g, box(5, 8, 4), 'iron', cx, ce - o.chain - 2 + (1 - up) * 5, 5.4, { move: 1, tone: .95, g: 244 });   // ciężarek
  }
  const [lx, ly] = o.lamp;                                // lampa sygnałowa
  add(g, box(8, 2, 6), 'iron', lx, ly + 6, 5, { tone: 1.2, g: 245 }); add(g, box(7, 1.6, 6), 'iron', lx, ly - 5, 5, { tone: 1, g: 245 }); add(g, new THREE.ConeGeometry(4.4, 4, 4), 'iron', lx, ly + 8.6, 5, { r: [0, .78, 0], tone: 1.2, g: 245 });
  add(g, cyl(2.9, 9, 8), 'lamp', lx, ly + .5, 5, { g: 246, tone: 1 });
  for (const s of [-1, 1]) add(g, box(.9, 10, .9), 'iron', lx + s * 3.4, ly, 7.4, { tone: 1, g: 245 });
  const L = new THREE.PointLight(0xffffff, 6, 50, .7); L.position.set(lx, ly, 13); L.userData.pass = 'red'; g.add(L);
  for (const [px, py, ph] of o.flags ?? []) { const f = new THREE.Shape([[-5, 0], [5, 0], [5, -ph], [0, -ph - 5], [-5, -ph]].map((p) => new THREE.Vector2(...p))); add(g, new THREE.ExtrudeGeometry(f, { depth: .8, bevelEnabled: false }), 'cloth', px, py, 2.2, { tone: 1, g: 247 }); add(g, box(13, 1.6, 1.8), 'iron', px, py + .6, 3, { tone: 1.2, g: 248 }); }
  const G = new THREE.PointLight(0xffffff, 12, 110, .8); G.position.set(0, sp * .8, -34); G.userData.pass = 'green'; g.add(G);
  const G2 = new THREE.SpotLight(0xffffff, 14, 90, .9, 1, .6); G2.position.set(0, sp, -10); G2.target.position.set(0, 0, 20); G2.userData.pass = 'green'; g.add(G2, G2.target);
  return g;
}
function hatch(up) {
  const g = new THREE.Group(), a = 34, d = 23;
  for (let i = 0; i < 5; i++) add(g, box(2 * a, 2, 5.6), 'slab', 0, -5 - i * 5, -d + 3 + i * 9.4, { tone: 1.25 - i * .17 });
  for (let i = 0; i < 7; i++) add(g, rock(10, 9, 4), 'stone', -a + 5 + i * 10, -5, -d - 1);
  add(g, box(2 * a, 40, 1), 'dark', 0, -20, -d - 3, { tone: 1 }); add(g, box(2 * a, 1, 60), 'dark', 0, -40, 0, { tone: 1 });
  add(g, box(138, 14, 2), 'mortar', 0, -8, d + 8, { tone: 1 });
  const slab = (x, z, w, l, y = 0) => add(g, rock(w - .8, 5, l - .8, .8), 'cap', x, y, z);
  for (const s of [-1, 1]) for (let i = 0; i < 3; i++) for (let j = 0; j < 2; j++) slab(s * (a + 8 + j * 17), -d + 7.8 + i * 15.4, 17, 15.4, j ? -.6 : .8);
  for (let i = 0; i < 9; i++) { slab(-68 + i * 17, -d - 5, 17, 9, 1.6); slab(-68 + i * 17, d + 5, 17, 9, 1); }
  for (const s of [-1, 1]) {
    const P = new THREE.Group(); P.position.set(s * up * (a - 3), 0, 0); g.add(P);
    const m = { move: 1, tone: .8 }, k = [new THREE.Plane(new THREE.Vector3(-s, 0, 0), a + .5)];
    for (let i = 0; i < 5; i++) add(P, box(2.1, 2, 2 * d), 'steel', s * (3.4 + i * 7), 0, 0, { ...m, g: 251 });
    for (const z of [-d + 3, -7, 7, d - 3]) add(P, box(a, 2.4, 2.4), 'steel', s * a / 2, .8, z, { ...m, tone: .68, g: 252 });
    add(P, box(2.6, 3.4, 2 * d), 'steel', s * 1.4, .4, 0, { ...m, g: 253, tone: .95 });
    P.traverse((q) => { if (q.isMesh) q.userData.clip = k; });
    const w = add(g, gear(8, 10, 2.4), 'steel', s * (a + 17), 5, 4, { move: 1, r: [-Math.PI / 2, 0, 0], tone: .95, g: 241 }); w.rotation.z = s * up * Math.PI * .9;
    add(g, cyl(7, 2, 16), 'iron', s * (a + 17), 3.6, 4, { tone: .7, g: 240 }); add(g, cyl(1.9, 4, 8), 'iron', s * (a + 17), 8, 4, { tone: 1.4, g: 242 });
    add(g, box(17, 2, 2.6), 'iron', s * (a + 6), 3.8, 12, { tone: 1, g: 244 });
    add(g, cyl(3, 6, 8), 'lamp', s * (a + 28), 6, -15, { tone: 1, g: 246 }); add(g, cyl(4, 1.6, 8), 'iron', s * (a + 28), 9.6, -15, { tone: 1.2, g: 245 }); add(g, cyl(4.2, 2, 8), 'iron', s * (a + 28), 3, -15, { tone: 1.1, g: 245 });
    const L = new THREE.PointLight(0xffffff, 4, 30, .7); L.position.set(s * (a + 26), 13, -9); L.userData.pass = 'red'; g.add(L);
  }
  const G = new THREE.PointLight(0xffffff, 60, 95, .7); G.position.set(0, 6, 26); G.userData.pass = 'green'; g.add(G);
  return g;
}
// Pas muru między salami, kamera pod kątem 45°; vert = mur biegnie w głąb (ruch poziomy)
function strip(vert) {
  const g = new THREE.Group(), k = Math.SQRT2;
  if (vert) {                                             // szer. 48, dług. 360 komórek; portal: podłoga y ekranu 206..266
    const H = 40, sc = (y) => (180 - y) * -k;            // y komórki ekranu (podłoga) -> z
    const zf = sc(206), zn = sc(266);
    const wall = (z0, z1) => { const n = Math.round((z1 - z0) / (15 * k)), l = (z1 - z0) / n; for (let i = 0; i < n; i++) { const c = [[10, 19, 19], [19, 19, 10]][((i % 2) + 2) % 2]; let x = -24; for (const w of c) { seed = 1000 + (i % 4) * 97 + (x + 24); rnd(); rnd(); add(g, rock(w - 1, 6, l - 1.2, 1), 'cap', x + w / 2, H - 2 + rnd(), z0 + (i + .5) * l, { tone: .5 + rnd() * .22 }); x += w; } } add(g, box(48, H - 4, z1 - z0), 'mortar', 0, (H - 4) / 2, (z0 + z1) / 2, { tone: .6 }); };
    wall(zf - 15 * k * 24, zf); wall(zn, zn + 15 * k * 24);
    for (let y = 0; y < H - 4; y += 9) for (let i = 0, x = -24 - (y / 9 % 2) * 8; x < 24; i++, x += 16) add(g, rock(15, 8, 3), 'arch', x + 8, y + 4.5, zf + 1.4);
    for (let i = 0; i < 4; i++) for (let j = 0; j < 3; j++) add(g, rock(15.4, 2, (zn - zf) / 4 - 1, .5), 'slab', -16 + j * 16, .4, zf + (i + .5) * (zn - zf) / 4);
    for (const s of [-1, 1]) add(g, box(3, 1.4, zn - zf), 'iron', s * 21, 1.8, (zf + zn) / 2, { tone: 1 });
    add(g, box(48, 5, 5), 'iron', 0, H - 6, zf + 4, { tone: 1.1 }); add(g, box(48, 6, 5), 'iron', 0, H + 1, zn + 2, { tone: 1.1 });
    for (let x = -20; x <= 20; x += 8) for (const z of [zf + 7, zn + 5]) add(g, box(1.6, 1.6, 1.6), 'steel', x, z < zn ? H - 5 : H + 2, z, { tone: 1.3 });
    add(g, cyl(3.2, 9, 8), 'lamp', 0, H - 24, zf + 6, { tone: 1, g: 246 }); add(g, cyl(4.6, 2, 8), 'iron', 0, H - 18.6, zf + 6, { tone: 1.2, g: 245 }); add(g, cyl(4.6, 2, 8), 'iron', 0, H - 29, zf + 6, { tone: 1.1, g: 245 });
    const G = new THREE.PointLight(0xffffff, 26, 85, .7); G.position.set(0, 26, zf + 22); G.userData.pass = 'green'; g.add(G);
  } else {                                                // szer. 467, wys. 48 komórek; portal na środku, 100 komórek
    const H = 26, w = 34, zb = -7;                       // lico muru na dole pasa
    const cap = (x0, x1) => { for (let r = 0; r < 3; r++) for (let x = x0 - r % 2 * 10, i = 0; x < x1; i++, x += 23) { const a = Math.max(x, x0), b = Math.min(x + 23, x1); if (b - a > 2) add(g, rock(b - a - 1, 6, 12, 1), 'cap', (a + b) / 2, H - 2 + rnd(), zb + 6 + r * 13, { tone: .5 + rnd() * .22 }); }
      for (let r = 0; r < 3; r++) for (let x = x0 - r % 2 * 11; x < x1; x += 21) { const a = Math.max(x, x0), b = Math.min(x + 21, x1); if (b - a > 2) add(g, rock(b - a - 1, 7.6, 3), 'stone', (a + b) / 2, 3 + r * 8.4, zb + 40, { tone: .7 + rnd() * .25 }); }
      add(g, box(x1 - x0, H - 4, 40), 'mortar', (x0 + x1) / 2, H / 2 - 2, zb + 19, { tone: .6 }); };
    cap(-236, -w); cap(w, 236);
    for (let i = 0; i < 6; i++) for (let j = 0; j < 5; j++) add(g, rock(2 * w / 6 - 1, 2, 17, .5), 'slab', -w + (i + .5) * w / 3, .4, zb - 26 + j * 18);
    for (const s of [-1, 1]) { for (let r = 0; r < 3; r++) add(g, rock(9, 7, 13), 'arch', s * (w + 3), H + 1, zb + 6 + r * 13); for (let r = 0; r < 3; r++) add(g, rock(9, 8, 4), 'arch', s * (w + 3), 3.6 + r * 8.6, zb + 41); add(g, cyl(3, 8, 8), 'lamp', s * (w + 13), 16, zb + 45, { tone: 1, g: 246 }); add(g, cyl(4.4, 2, 8), 'iron', s * (w + 13), 21, zb + 45, { tone: 1.2, g: 245 }); add(g, cyl(4.4, 2, 8), 'iron', s * (w + 13), 11, zb + 45, { tone: 1.2, g: 245 });
      const L = new THREE.PointLight(0xffffff, 5, 34, .7); L.position.set(s * (w + 13), 18, zb + 56); L.userData.pass = 'red'; g.add(L); }
    for (const s of [-1, 1]) add(g, box(3, 1.4, 120), 'iron', s * (w - 6), 1.6, 0, { tone: 1 });
    const G = new THREE.PointLight(0xffffff, 26, 95, .7); G.position.set(0, 30, 6); G.userData.pass = 'green'; g.add(G);
  }
  return g;
}
// Kłęby kurzu toczące się od krawędzi w głąb sali (oś +x), kula = kłąb
function dust(t, len, wide) {
  const g = new THREE.Group(), n = Math.round(len / 5);
  for (let i = 0; i < n * 3; i++) {
    const sp = .35 + rnd() * .65, b = rnd(), at = (i % n + rnd()) / n * len - len / 2, late = rnd() * .15, q = Math.max(0, t - late);
    const e = 1 - (1 - Math.min(1, q)) ** 2.2, r = (2.5 + b * b * 9) * (.45 + Math.min(1, q * 3) * .75) * Math.max(0, 1 - Math.max(0, q - .35) * (.9 + b * .7));
    if (r < .8) continue;
    const far = -4 + e * sp * wide * .8, lift = e * (2 + b * 9);
    add(g, new THREE.IcosahedronGeometry(r, 2), 'dust', far, at + lift, b * 10 - 5, { g: 1 + i % 240, tone: .85 + rnd() * .3 });
  }
  return g;
}
const SIDE = { a: 26, sp: 48, top: 112, x0: -42, x1: 66, vn: 9, bars: 7, gears: [[-29, 95, 7, -1], [38, 94, 10, 1]], deep: -30, chain: 34, lamp: [40, 44], flags: [], left: 10 };
const TOP = { a: 24, sp: 26, top: 68, x0: -67, x1: 67, vn: 9, bars: 7, ch: 9, step: 11, gears: [[-41, 52, 8, -1], [41, 52, 8, 1]], chain: 20, lamp: [-55, 33], flags: [[56, 44, 20]], left: 8 };
const D = 520;
const persp = (w, h, x, y, el) => { const c = new THREE.PerspectiveCamera(2 * Math.atan(h / 2 / D) * 180 / Math.PI, w / h, 50, 1600); c.position.set(x, y + D * Math.sin(el), D * Math.cos(el)); c.lookAt(x, y, 0); return c; };
const ortho = (w, h, el) => { const c = new THREE.OrthographicCamera(-w / 2, w / 2, h / 2, -h / 2, 1, 2400); c.position.set(0, 1000 * Math.sin(el), 1000 * Math.cos(el)); c.lookAt(0, 0, 0); return c; };
const door = (o, seq, w, h, rot, cam) => ({ w, h, n: 6, make: (i) => { const g = gate(o, seq[i]); g.rotation.y = rot; return g; }, cam });
const sideCam = persp(80, 140, 5, 60, .2), topCam = persp(140, 80, 0, 36, .12), hatchCam = ortho(140, 54, .86);
const DU = [.05, .16, .3, .46, .64, .82, .97];
const LIST = {
  side_open: door(SIDE, OPEN, 80, 140, -.74, sideCam), side_close: door(SIDE, CLOSE, 80, 140, -.74, sideCam),
  top_open: door(TOP, OPEN, 140, 80, 0, topCam), top_close: door(TOP, CLOSE, 140, 80, 0, topCam),
  bottom_open: { w: 140, h: 54, n: 6, make: (i) => hatch(OPEN[i]), cam: hatchCam }, bottom_close: { w: 140, h: 54, n: 6, make: (i) => hatch(CLOSE[i]), cam: hatchCam },
  wall_v: { w: 48, h: 360, n: 1, make: () => strip(true), cam: ortho(48, 360, Math.PI / 4) },
  wall_h: { w: 467, h: 48, n: 1, make: () => strip(false), cam: ortho(467, 48, Math.PI / 4) },
  dust_v: { w: 80, h: 250, n: 7, make: (i) => { const g = dust(DU[i], 262, 80); g.position.x = -40; return g; }, cam: ortho(80, 250, 0) },
  dust_h: { w: 467, h: 80, n: 7, make: (i) => { const g = dust(DU[i], 480, 80), p = new THREE.Group(); g.rotation.z = Math.PI / 2; p.add(g); p.position.y = -40; return p; }, cam: ortho(467, 80, 0) },
};
const cv = document.createElement('canvas'), R = new THREE.WebGLRenderer({ canvas: cv, preserveDrawingBuffer: true, alpha: true });
R.outputColorSpace = THREE.LinearSRGBColorSpace; R.shadowMap.enabled = true; R.localClippingEnabled = true; R.setClearColor(0, 0);
function render(name, i) {
  const L = LIST[name]; seed = 77; gid = 1; for (let k = 0; k < 9; k++) rnd();
  const sc = new THREE.Scene(), g = L.make(i); sc.add(g);
  const key = new THREE.DirectionalLight(0xffffff, 2.5), q = Math.max(L.w, L.h) * .8;
  key.position.set(-160, 260, 230); key.castShadow = true; key.shadow.mapSize.set(2048, 2048);
  Object.assign(key.shadow.camera, { left: -q, right: q, top: q, bottom: -q, near: 1, far: 1200 }); key.shadow.bias = -.002; key.shadow.normalBias = .6;
  const amb = new THREE.HemisphereLight(0xffffff, 0x444444, .75);
  sc.add(key, amb); key.userData.pass = amb.userData.pass = 'lit';
  const lights = [], ms = []; sc.traverse((o) => { if (o.isLight) lights.push(o); if (o.isMesh) ms.push(o); });
  for (const m of ms) { m.material.clippingPlanes = m.userData.clip ?? null; m.material.color.setScalar(m.userData.tone * .72); }
  R.setSize(L.w * S, L.h * S, false);
  const out = {}, shot = (k) => { R.render(sc, L.cam); out[k] = cv.toDataURL('image/png'); };
  for (const p of ['lit', 'green', 'red']) { for (const l of lights) l.visible = l.userData.pass === p; shot(p); }
  for (const m of ms) { const u = m.userData; m.material.dispose(); m.material = new THREE.MeshBasicMaterial({ clippingPlanes: u.clip ?? null }); m.material.color.setRGB(u.mat / 255, u.g / 255, 0, THREE.LinearSRGBColorSpace); }
  shot('id');
  for (const m of ms) { m.geometry.dispose(); m.material.dispose(); }
  return out;
}
window.api = { list: Object.fromEntries(Object.entries(LIST).map(([k, v]) => [k, v.n])), mats: MATS, render };
