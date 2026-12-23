// Rekwizyty alarmu: sign – trójkąt ostrzegawczy (1 klatka), siren – kogut (24 klatki, pełny obrót), tape – pas taśmy (1).
import * as THREE from 'three';
import { fbm, rng, mapTex } from '../transitions/common.js';
import { canvas, ctex, fibre, surfaces, lerp } from '../transitions/office.js';
import { studio } from './shot.js';

const TAPE = { w: 2000, h: 150 };
const stripes = (w, h, s) => canvas(w, h, (x) => { x.fillStyle = '#e0a21c'; x.fillRect(0, 0, w, h); x.fillStyle = '#1d1a1c';
  for (let i = -2; i < w / s + 2; i += 2) { x.beginPath(); x.moveTo(i * s, h); x.lineTo((i + 1) * s, h); x.lineTo((i + 1) * s + h, 0); x.lineTo(i * s + h, 0); x.fill(); }
  fibre(x, w, h, 0.45, 13, 5); });

const KINDS = {
  sign() {
    const S = studio({ w: 520, h: 480, ortho: 2.4, shadow: 0, key: 3.8 }), { scene } = S, { std } = surfaces();
    const tri = (r, q) => { const s = new THREE.Shape(), p = [90, 210, 330].map((a) => [Math.cos(a * Math.PI / 180) * r, Math.sin(a * Math.PI / 180) * r]);
      p.forEach(([a, b], i) => { const st = (150 - i * 0 + i * 120 - 120) * Math.PI / 180; s.absarc(a, b, q, st - Math.PI / 6 - 0.0, st + Math.PI / 2, false); }); return s; };
    const ex = (s, d, bv) => new THREE.ExtrudeGeometry(s, { depth: d, bevelThickness: bv, bevelSize: bv, bevelSegments: 4, curveSegments: 14 });
    const n = fbm(512, 5, 6, 6), dirty = mapTex(512, (i) => { const c = Math.max(0, Math.min(1, (n[i] - 0.56) * 9)), m = 0.75 + n[i] * 0.45;
      return [lerp(0.86, 0.3, c) * m, lerp(0.56, 0.13, c) * m, lerp(0.08, 0.1, c) * m]; }, true); dirty.repeat.set(0.24, 0.24);
    const yel = new THREE.MeshStandardMaterial({ map: dirty, roughness: 0.42, metalness: 0.25 }), blk = std([0.09, 0.085, 0.1], 0.3, { rust: 0.3, metalness: 0.4 });
    const g = new THREE.Group(); scene.add(g); const add = (geo, m, z) => { const o = new THREE.Mesh(geo, m); o.position.z = z; o.castShadow = o.receiveShadow = true; g.add(o); return o; };
    add(ex(tri(1.95, 0.32), 0.16, 0.06), blk, 0); add(ex(tri(1.45, 0.24), 0.08, 0.05), yel, 0.24);
    const bang = new THREE.Shape([[-0.27, 0.98], [0.27, 0.98], [0.13, -0.28], [-0.13, -0.28]].map((p) => new THREE.Vector2(...p)));
    add(ex(bang, 0.1, 0.05), blk, 0.36); add(new THREE.SphereGeometry(0.22, 24, 16), blk, 0.38).position.y = -0.66; g.children[3].scale.z = 0.6;
    for (const a of [90, 210, 330]) { const b = add(new THREE.SphereGeometry(0.1, 16, 10), std([0.5, 0.45, 0.45], 1), 0.24); b.position.x = Math.cos(a * Math.PI / 180) * 1.92; b.position.y = Math.sin(a * Math.PI / 180) * 1.92; }
    g.position.y = -0.42; g.rotation.set(-0.12, 0.2, 0.02);
    return [1, () => {}, S, 40];
  },
  siren() {
    const S = studio({ w: 300, h: 300, ortho: 2.3, shadow: 0, key: 2.6 }), { scene } = S, { std } = surfaces();
    const iron = std([0.3, 0.29, 0.36], 0.4, { rust: 0.6 }), g = new THREE.Group(); scene.add(g);
    const cyl = (a, b, h, y, m) => { const o = new THREE.Mesh(new THREE.CylinderGeometry(a, b, h, 40), m); o.position.y = y; o.rotation.y = 2.4; o.castShadow = o.receiveShadow = true; g.add(o); return o; };
    cyl(1.35, 1.5, 0.5, -1.55, iron); cyl(1.12, 1.2, 0.25, -1.2, iron);
    for (let i = 0; i < 8; i++) { const b = new THREE.Mesh(new THREE.SphereGeometry(0.1, 12, 8), iron), a = i * 0.785 + 0.3; b.position.set(Math.cos(a) * 1.42, -1.5, Math.sin(a) * 1.42); g.add(b); }
    const glass = new THREE.LatheGeometry([[1.05, -1.1], [1.05, 0.5], ...Array.from({ length: 16 }, (_, i) => [1.05 * Math.cos((i + 1) * 0.098175), 0.5 + Math.sin((i + 1) * 0.098175)])]
      .map((p) => new THREE.Vector2(...p)), 48);
    const dome = new THREE.Mesh(glass, new THREE.MeshStandardMaterial({ color: 0xd01212, transparent: true, opacity: 0.5, roughness: 0.12, metalness: 0,
      emissive: 0xa00808, emissiveIntensity: 0.9, side: THREE.DoubleSide, depthWrite: false, envMapIntensity: 2.4 })); g.add(dome);
    const rot = new THREE.Group(); g.add(rot);
    const mir = new THREE.Mesh(new THREE.SphereGeometry(0.66, 32, 20, 0, Math.PI), new THREE.MeshStandardMaterial({ color: 0xcfc3c3, metalness: 0.9, roughness: 0.25, side: THREE.DoubleSide }));
    mir.scale.set(1, 1.25, 0.8); mir.position.y = -0.1; rot.add(mir);
    const bulb = new THREE.Mesh(new THREE.SphereGeometry(0.34, 24, 16), new THREE.MeshBasicMaterial({ color: 0xffe4d8 })); bulb.position.set(0, -0.1, -0.1); rot.add(bulb);
    const l = new THREE.PointLight(0xff3020, 30, 8, 1.6); l.position.set(0, -0.1, -0.5); rot.add(l);
    g.rotation.x = 0.28; g.position.y = 0.1;
    return [24, (f) => { rot.rotation.y = f / 24 * Math.PI * 2; }, S, 16];
  },
  tape() {
    const S = studio({ w: TAPE.w, h: TAPE.h, ortho: 0.75, shadow: 0, key: 3.6 }), n = fbm(256, 4, 5, 5);
    const g = new THREE.PlaneGeometry(20.4, 0.98, 600, 24), p = g.attributes.position, r = rng(3), creases = [...Array(26)].map(() => [r() * 20 - 10, (r() - 0.5) * 1.2, r() * 0.10 - 0.05]);
    for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i);
      let z = (n[(Math.floor((y + 0.6) * 60) % 256) * 256 + Math.floor((x + 10.3) * 24) % 256] - 0.5) * 0.35;
      for (const [cx, sl, d] of creases) z += d * Math.max(0, 1 - Math.abs(x - cx - y * sl) * 3.4);
      p.setXYZ(i, x, y + Math.sin(x * 1.1) * 0.035, z); }
    g.computeVertexNormals();
    S.scene.add(new THREE.Mesh(g, new THREE.MeshStandardMaterial({ map: ctex(stripes(2720, 130, 74)), roughness: 0.38, metalness: 0.05 })));
    return [1, () => {}, S, 24];
  },
};

export async function make(kind) {
  const [frames, pose, S, samples] = KINDS[kind]();
  return { frames, render: (i, n) => S.render(pose, i, n || samples, { still: frames === 1 }) };
}
