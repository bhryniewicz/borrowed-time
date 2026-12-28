// Zegar Pana Nadgodziny (boss losowy 3): tarcza, wskazówka i wahadło jako osobne bryły, kształty z ilustracji autora.
// api.shot(część) → PNG 1024×1024 bez tła; maluje fx.py. Osie: środek tarczy = środek kadru, wahadło wisi od góry.
import * as THREE from 'three';

const N = 1024, TAU = Math.PI * 2;
const ren = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
ren.setSize(N, N);
ren.setClearColor(0, 0);
document.body.appendChild(ren.domElement);
const cam = new THREE.OrthographicCamera(-5.12, 5.12, 5.12, -5.12, 0.1, 50);
cam.position.z = 20;
const iron = new THREE.MeshStandardMaterial({ color: 0x6a70b4, roughness: 0.7, metalness: 0.05 });
const deep = new THREE.MeshStandardMaterial({ color: 0x3c3d72, roughness: 0.9 });
const lit = new THREE.MeshStandardMaterial({ color: 0x8fb4ff, emissive: 0x6f9cff, emissiveIntensity: 0.5, roughness: 0.4 });
const glass = new THREE.MeshStandardMaterial({ color: 0x232650, emissive: 0x2a3a90, emissiveIntensity: 0.55, roughness: 0.3,
  transparent: true, opacity: 0.72 });

let seed = 5;
const rnd = () => { seed = (seed * 16807) % 2147483647; return seed / 2147483647; };
const ext = (shape, d, bevel = 0.06) => new THREE.ExtrudeGeometry(shape, { depth: d, bevelEnabled: true, bevelSize: bevel,
  bevelThickness: bevel, bevelSegments: 3, curveSegments: 48 });
const put = (g, geo, mat, x = 0, y = 0, z = 0, r = 0) => {
  const m = new THREE.Mesh(geo, mat);
  m.position.set(x, y, z);
  m.rotation.z = r;
  g.add(m);
  return m;
};
const poly = (pts) => new THREE.Shape(pts.map((p) => new THREE.Vector2(...p)));

// Obręcz o nierównym brzegu, jak zjedzona rdzą.
function hoop(r0, r1, rough) {
  const s = new THREE.Shape(), h = new THREE.Path(), n = 150;
  for (let i = 0; i <= n; i++) {
    const a = (i / n) * TAU, k = i === n ? 0 : (rnd() - 0.5) * rough;
    s[i ? 'lineTo' : 'moveTo'](Math.cos(a) * (r1 + k), Math.sin(a) * (r1 + k));
    h[i ? 'lineTo' : 'moveTo'](Math.cos(a) * (r0 - k), Math.sin(a) * (r0 - k));
  }
  s.holes.push(h);
  return s;
}
function gear(r, teeth, hole) {
  const s = new THREE.Shape(), n = teeth * 4;
  for (let i = 0; i <= n; i++) {
    const a = (i / n) * TAU, q = i % 4 < 2 ? r : r * 0.83;
    s[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q);
  }
  for (let i = 0; i < 4; i++) {
    const h = new THREE.Path(), a = (i / 4) * TAU + 0.3;
    h.absarc(Math.cos(a) * r * 0.46, Math.sin(a) * r * 0.46, r * hole, 0, TAU, true);
    s.holes.push(h);
  }
  return s;
}
const PARTS = {
  dial(g) {
    put(g, new THREE.CircleGeometry(4.3, 96), glass, 0, 0, -0.6);
    put(g, ext(hoop(4.05, 4.75, 0.13), 0.35, 0.12), iron);
    put(g, ext(hoop(3.0, 3.16, 0.05), 0.12, 0.04), iron, 0, 0, -0.1);
    put(g, ext(gear(1.75, 14, 0.24), 0.16), deep, 0, 0, -0.45);
    put(g, ext(gear(0.95, 10, 0.2), 0.16), deep, -1.75, -1.2, -0.4, 0.2);
    put(g, ext(gear(0.8, 9, 0.2), 0.16), deep, 1.75, 1.25, -0.4, 0.4);
    for (let i = 0; i < 12; i++) {
      const a = (i / 12) * TAU, big = i % 3 === 0, w = big ? 0.17 : 0.1, h = big ? 0.42 : 0.28;
      if (i === 0) continue;
      put(g, ext(poly([[-w, -h], [w, -h], [w * 0.6, h], [-w * 0.6, h]]), 0.1, 0.03), big ? lit : iron,
        Math.sin(a) * 3.58, Math.cos(a) * 3.58, 0.1, -a);
    }
    // dwunasta: grot, w który uderza wskazówka
    put(g, ext(poly([[0, -0.72], [0.52, 0.45], [0.2, 0.3], [0, 0.95], [-0.2, 0.3], [-0.52, 0.45]]), 0.16, 0.05), lit, 0, 3.75, 0.3);
    for (let i = 0; i < 24; i++) {
      const a = (i / 24) * TAU + 0.13;
      put(g, new THREE.SphereGeometry(0.1, 12, 8), iron, Math.sin(a) * 4.4, Math.cos(a) * 4.4, 0.5);
    }
  },
  hand(g) {
    put(g, ext(poly([[-0.1, -0.9], [0.1, -0.9], [0.13, 1.9], [0.07, 2.3], [-0.07, 2.3], [-0.13, 1.9]]), 0.16, 0.05), lit);
    put(g, ext(poly([[0, 3.55], [0.44, 2.5], [0.12, 2.62], [0, 2.2], [-0.12, 2.62], [-0.44, 2.5]]), 0.16, 0.05), lit);
    put(g, ext(poly([[0, 1.5], [0.3, 1.15], [0, 0.8], [-0.3, 1.15]]), 0.16, 0.05), lit);
    put(g, ext(poly([[0, -1.45], [0.27, -0.95], [0, -0.7], [-0.27, -0.95]]), 0.16, 0.05), lit);
    put(g, new THREE.TorusGeometry(0.3, 0.1, 16, 40), lit, 0, 0, 0.2);
  },
  pend(g) {
    put(g, ext(poly([[-0.14, 0], [0.14, 0], [0.14, -5.6], [-0.14, -5.6]]), 0.15, 0.04), iron, 0, 4.9);
    put(g, ext(poly([[-0.34, 0.5], [0.34, 0.5], [0.46, -0.6], [-0.46, -0.6]]), 0.3, 0.05), iron, 0, -0.9);
    put(g, new THREE.SphereGeometry(1.5, 64, 40), deep, 0, -3, -0.4);
    put(g, new THREE.TorusGeometry(1.55, 0.19, 24, 96), lit, 0, -3, 0.2);
    put(g, new THREE.TorusGeometry(1.86, 0.1, 16, 96), iron, 0, -3, 0);
  },
};
window.api = {
  parts: Object.keys(PARTS),
  shot(id) {
    const scene = new THREE.Scene(), g = new THREE.Group();
    scene.add(g, new THREE.AmbientLight(0x6a72c0, 0.35));
    for (const [c, p, x, y, z] of [[0xb9c8ff, 2.6, -6, 9, 4], [0x5a78ff, 1.3, 8, -5, 2], [0x8a5fb0, 1.4, -6, -6, 3]]) {
      const l = new THREE.DirectionalLight(c, p);
      l.position.set(x, y, z);
      scene.add(l);
    }
    PARTS[id](g);
    ren.render(scene, cam);
    return ren.domElement.toDataURL('image/png');
  },
};
