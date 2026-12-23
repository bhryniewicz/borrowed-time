// Obudowy i zapadka Wielkiego Bębna (nieruchome obrazy z przezroczystością):
//   housing_a – żelazna rama do okna 3×3 prawego panelu (render ×1, w grze pomniejszona do 0,52);
//   housing_b – wolno stojąca kapliczka z bębnem, wyjeżdża z automatu na szynach;
//   pawl      – mosiężny pazur, który przeskakuje po kołkach (w grze obracany wokół sworznia).
import * as THREE from 'three';
import { accumulate, toPng } from '/transitions/common.js';
import { MAT, at, chain, clamp, fbm3, metal, paint, rivet, shadows, stone, studio } from './kit.js';

/** Prostokąt ze ściętymi rogami (kształt otworu i ramek). */
function octo(w, h, c, P = THREE.Shape) {
  const s = new P();
  s.moveTo(-w + c, -h); s.lineTo(w - c, -h); s.lineTo(w, -h + c); s.lineTo(w, h - c);
  s.lineTo(w - c, h); s.lineTo(-w + c, h); s.lineTo(-w, h - c); s.lineTo(-w, -h + c); s.closePath();
  return s;
}
function band(w, h, c, t, depth, bevel, kind) {
  const s = octo(w + t, h + t, c + t * 0.6);
  s.holes.push(octo(w, h, c, THREE.Path));
  const g = new THREE.ExtrudeGeometry(s, { depth, bevelThickness: bevel, bevelSize: bevel, bevelOffset: -bevel, bevelSegments: 5, curveSegments: 1 });
  return metal(g, kind, 0);
}

function rim(ow, oh, big) {  // rama okna: żelazo, mosiężny wałek, nity, okucia rogów
  const g = new THREE.Group(), c = 0.1, t = big ? 0.11 : 0.115;
  g.add(at(band(ow, oh, c, t, 0.16, 0.022, 'iron'), 0, 0, 1.0));
  g.add(at(band(ow - 0.004, oh - 0.004, c, 0.03, 0.05, 0.014, 'brass'), 0, 0, 1.165));
  g.add(at(band(ow + t - 0.03, oh + t - 0.03, c + 0.05, 0.026, 0.03, 0.012, 'iron'), 0, 0, 1.165));
  const w = ow + t * 0.56, h = oh + t * 0.56, z = 1.182;
  for (let i = -5; i <= 5; i++) if (i % 5 !== 0) for (const s of [-1, 1]) g.add(at(rivet(0.014, 'brass'), i * (w - 0.14) / 5, s * h, z));
  for (let i = -6; i <= 6; i++) if (Math.abs(i) !== 6 && i !== 0) for (const s of [-1, 1]) g.add(at(rivet(0.014, 'brass'), s * w, i * (h - 0.12) / 6, z));
  for (const sx of [-1, 1]) for (const sy of [-1, 1]) {
    const p = metal(new THREE.CylinderGeometry(0.07, 0.085, 0.05, 6).rotateX(Math.PI / 2), 'iron', 0);
    g.add(at(p, sx * (w - 0.035), sy * (h - 0.035), 1.18), at(rivet(0.03, 'brass'), sx * (w - 0.035), sy * (h - 0.035), 1.205));
  }
  for (const s of [-1, 1]) {  // wskaźniki linii wygranej: groty po bokach, na wysokości środkowego pola
    const tip = new THREE.Shape();
    tip.moveTo(-0.075, 0); tip.lineTo(0.055, 0.052); tip.lineTo(0.03, 0); tip.lineTo(0.055, -0.052); tip.closePath();
    const a = metal(new THREE.ExtrudeGeometry(tip, { depth: 0.03, bevelThickness: 0.014, bevelSize: 0.012, bevelSegments: 3 }), 'brass', 0);
    if (s < 0) a.rotation.y = Math.PI;
    if (s < 0) g.add(at(a, s * (ow + 0.035), 0, 1.245)); // prawy grot = zapadka (osobny obraz)
  }
  return g;
}

function candle(h, r, seed) {
  const g = new THREE.Group(), pts = [];
  for (let i = 0; i <= 24; i++) pts.push(new THREE.Vector2(r * (1 + 0.12 * Math.sin(i * 1.7 + seed) * (i / 24)) + (i > 22 ? -0.008 * (i - 22) : 0), h * i / 24));
  pts.push(new THREE.Vector2(0.001, h - 0.012));
  const m = new THREE.Mesh(paint(new THREE.LatheGeometry(pts, 26), 'wax'), MAT.wax);
  g.add(m);
  for (let k = 0; k < 5; k++) {  // zacieki
    const a = seed + k * 1.31, l = h * (0.25 + 0.4 * ((k * 0.37 + seed) % 1));
    const d = new THREE.Mesh(paint(new THREE.CapsuleGeometry(r * 0.2, l, 5, 10), 'wax'), MAT.wax);
    g.add(at(d, Math.sin(a) * r, h - l * 0.55, Math.cos(a) * r));
  }
  g.add(at(metal(new THREE.CylinderGeometry(0.004, 0.005, 0.03, 6), 'iron', 0), 0, h + 0.005, 0));
  return g;
}

function banner(w, h, seed) {  // czerwona chorągiew z krzyżem, jak na panelu
  const nx = 60, ny = 160, g = new THREE.PlaneGeometry(w, h, nx, ny), p = g.attributes.position, keep = [];
  const c = new Float32Array(p.count * 3), t = new THREE.Color();
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), v = (h / 2 - y) / h;
    const fold = Math.sin(x / w * 11 + seed + v * 1.3) * 0.014 * (0.3 + v);
    p.setZ(i, fold);
    const cr = (Math.abs(x) < w * 0.055 && v > 0.22 && v < 0.43) || (Math.abs(x) < w * 0.2 && v > 0.285 && v < 0.325);
    const n = fbm3(x * 20 + seed, y * 20, 3, 3);
    if (cr) t.set(0xd8b5b5).multiplyScalar(0.55 + 0.4 * n); else t.set(0x8c181b).lerp(new THREE.Color(0x2a1012), clamp(0.15 + v * 0.35 + (n - 0.4) * 0.9));
    if (Math.abs(x) > w * 0.44) t.multiplyScalar(0.55);
    t.toArray(c, i * 3);
    const torn = 0.86 - Math.abs(x) / w * 0.5 + 0.16 * (fbm3(x * 38 + seed, 1, 1, 2) - 0.5) * 2;
    keep.push(v < torn + 0.1);
  }
  g.setAttribute('color', new THREE.BufferAttribute(c, 3));
  g.setIndex([...g.index.array].filter((_, i, a) => { const k = i - i % 3; return keep[a[k]] && keep[a[k + 1]] && keep[a[k + 2]]; }));
  g.computeVertexNormals();
  return new THREE.Mesh(g, MAT.cloth);
}

function shrine() {
  const g = new THREE.Group(), ow = 0.79, oh = 0.885, px = 1.03, pw = 0.2;
  g.add(rim(ow, oh, true));
  for (const s of [-1, 1]) {
    for (let i = 0; i < 6; i++) g.add(at(stone(pw - (i % 2) * 0.012, 0.332, 0.32, 3 + i + s * 9), s * px, -0.84 + i * 0.336, 1.0));
    g.add(at(stone(pw + 0.09, 0.09, 0.42, 21 + s), s * px, 1.06, 1.02), at(stone(pw + 0.03, 0.05, 0.36, 24 + s), s * px, 1.13, 1.01));
    const sp = metal(new THREE.ConeGeometry(0.075, 0.36, 8, 24), 'iron', 0.004);
    paint(sp.geometry, 'wax', null, 8);
    sp.material = MAT.stone;
    g.add(at(sp, s * px, 1.33, 1.02));
    const b = banner(0.165, 0.74, s * 2 + 3);
    g.add(at(b, s * px, 0.6, 1.2));
    g.add(at(metal(new THREE.CylinderGeometry(0.013, 0.013, 0.23, 12).rotateZ(Math.PI / 2), 'brass', 0), s * px, 0.97, 1.21));
    g.add(at(candle(0.2, 0.038, 1 + s), s * (px - 0.04), -0.995, 1.24), at(candle(0.12, 0.032, 2.6 + s), s * (px + 0.05), -0.995, 1.25));
  }
  g.add(at(stone(1.86, 0.11, 0.34, 41), 0, 1.06, 0.98));
  g.add(at(stone(2.36, 0.17, 0.54, 43), 0, -1.085, 1.05));
  // wimperga: dwa skośne pasy klińców, płyta z żelazną rozetą (czaszka – istniejąca ikona, kładziona w grze)
  const y0 = 1.115, hw = 0.88, hh = 0.44, len = Math.hypot(hw, hh), n = 6, ang = Math.atan2(hh, hw);
  for (const s of [-1, 1]) for (let i = 0; i < n; i++) {
    const v = stone(len / n - 0.008, 0.12, 0.3, 50 + i + s * 13), t = (i + 0.5) / n;
    v.position.set(s * hw * (1 - t), y0 + hh * t, 1.02);
    v.rotation.z = -s * ang;
    g.add(v);
  }
  const top = y0 + hh, kn = stone(0.15, 0.15, 0.38, 71); kn.rotation.z = Math.PI / 4; g.add(at(kn, 0, top + 0.02, 1.04));
  const tri = new THREE.Shape(); tri.moveTo(-hw, 0); tri.lineTo(0, hh); tri.lineTo(hw, 0); tri.closePath();
  const tg = new THREE.ExtrudeGeometry(tri, { depth: 0.1, bevelEnabled: false });
  g.add(at(new THREE.Mesh(paint(tg, 'stone', new Float32Array(tg.attributes.position.count).fill(0.3)), MAT.stone), 0, y0, 0.85));
  const ry = y0 + 0.165;
  g.add(at(metal(new THREE.CylinderGeometry(0.16, 0.16, 0.08, 60).rotateX(Math.PI / 2), 'iron', 0), 0, ry, 0.96));
  g.add(at(metal(new THREE.TorusGeometry(0.165, 0.02, 16, 60), 'iron', 0.002), 0, ry, 1.02));
  g.add(at(metal(new THREE.TorusGeometry(0.145, 0.009, 12, 60), 'brass', 0), 0, ry, 1.035));
  for (let i = 0; i < 8; i++) g.add(at(rivet(0.013, 'brass'), Math.sin((i + 0.5) * Math.PI / 4) * 0.167, ry + Math.cos((i + 0.5) * Math.PI / 4) * 0.167, 1.04));
  for (const s of [-1, 1]) {  // łańcuchy od zwornika do pinakli
    const pts = [];
    for (let i = 0; i <= 8; i++) { const t = i / 8; pts.push(new THREE.Vector3(s * (0.05 + t * (px - 0.09)), top - 0.01 + (1.24 - top) * t - Math.sin(t * Math.PI) * 0.07, 1.24)); }
    g.add(chain(pts, 0.026));
  }
  for (const y of [0.86, -0.86]) {  // szyny do automatu (prawy koniec chowa się pod panelem)
    g.add(at(metal(new THREE.BoxGeometry(0.9, 0.1, 0.09, 60, 4, 4), 'iron', 0.003), 1.5, y, 0.95));
    g.add(at(metal(new THREE.BoxGeometry(0.9, 0.022, 0.03), 'brass', 0), 1.5, y, 1.005));
    for (let i = 0; i < 6; i++) for (const k of [-1, 1]) g.add(at(rivet(0.012, 'iron'), 1.18 + i * 0.12, y + k * 0.032, 0.995));
  }
  return g;
}

function pawl() {  // grot w lewo, sworzeń w (0, 0)
  const s = new THREE.Shape(), g = new THREE.Group();
  s.moveTo(-0.3, 0.0); s.quadraticCurveTo(-0.17, 0.05, -0.05, 0.062); s.absarc(0, 0, 0.07, Math.PI * 0.6, -Math.PI * 0.6, true);
  s.quadraticCurveTo(-0.17, -0.05, -0.3, 0.0);
  const m = metal(new THREE.ExtrudeGeometry(s, { depth: 0.05, bevelThickness: 0.02, bevelSize: 0.016, bevelSegments: 5, curveSegments: 20 }), 'brass', 0.001);
  g.add(m, at(metal(new THREE.TorusGeometry(0.045, 0.012, 12, 30), 'iron', 0), 0, 0, 0.075), at(rivet(0.034, 'iron'), 0, 0, 0.07));
  g.position.z = 1.2;
  return g;
}

export async function make(kind) {
  const D = {
    housing_a: { w: 616, h: 680, span: 1.4, map: 2048, mk: () => rim(0.80, 0.90, false) },
    housing_b: { w: 960, h: 944, cx: 408, cy: 542, span: 2.3, map: 2048, mk: shrine },
    pawl: { w: 200, h: 88, cx: 146, cy: 44, span: 0.6, map: 1024, mk: pawl },
  }[kind];
  const { r, scene, shot } = studio(D.w, D.h, D);
  scene.add(shadows(D.mk()));
  return {
    frames: 1,
    render(i, n) {
      const acc = accumulate(r, n || 96, shot);  // kolor premultiplied + osobna maska krycia
      return { [kind]: toPng(acc, (R, G, B) => [R, G, B]), [`${kind}_a`]: toPng(acc, (R, G, B, A) => [A, A, A]) };
    },
  };
}
