// Klocki Wielkiego Bębna: szum 3D, kamień z ubytkami, żelazo, mosiądz, łańcuch, światło z akumulacją próbek.
// Jednostka = apotema bębna (odległość osi od środka płaskiego pola); 320 px obrazu na jednostkę w płaszczyźnie z = 1.
import * as THREE from 'three';
import { mergeVertices } from 'three/addons/utils/BufferGeometryUtils.js';
import { rng, envFrom, makeRenderer } from '/transitions/common.js';

export const PX = 320, CAM_D = 5;           // te same liczby w pack.py i shaders/bonus_drum.gdshader
export const FIELDS = 8, STEP = Math.PI * 2 / FIELDS, HALF = Math.tan(STEP / 2);

const PERM = (() => { const r = rng(77); return Float32Array.from({ length: 4096 }, r); })();
const hash = (x, y, z) => PERM[((x * 73 + y * 179 + z * 283) % 4096 + 4096) % 4096];
export function noise3(x, y, z) {
  const ix = Math.floor(x), iy = Math.floor(y), iz = Math.floor(z);
  const s = (t) => t * t * (3 - 2 * t), u = s(x - ix), v = s(y - iy), w = s(z - iz);
  const l = (a, b, t) => a + (b - a) * t;
  const p = (k) => l(l(hash(ix, iy, iz + k), hash(ix + 1, iy, iz + k), u),
    l(hash(ix, iy + 1, iz + k), hash(ix + 1, iy + 1, iz + k), u), v);
  return l(p(0), p(1), w);
}
export function fbm3(x, y, z, oct = 4) {
  let a = 0.5, s = 0, n = 0;
  for (let o = 0; o < oct; o++) { s += a * noise3(x, y, z); n += a; a *= 0.5; x *= 2.03; y *= 2.03; z *= 2.03; }
  return s / n;
}
export const clamp = (v, a = 0, b = 1) => Math.min(b, Math.max(a, v));
export const smooth = (a, b, v) => { const t = clamp((v - a) / (b - a)); return t * t * (3 - 2 * t); };

const std = (o) => new THREE.MeshStandardMaterial({ vertexColors: true, ...o });
export const MAT = {
  stone: std({ roughness: 0.92, metalness: 0 }),
  iron: std({ roughness: 0.5, metalness: 0.82, envMapIntensity: 1.0 }),
  brass: std({ roughness: 0.33, metalness: 1, envMapIntensity: 1.25 }),
  wax: std({ roughness: 0.55, metalness: 0, emissive: 0x3a1a12, emissiveIntensity: 0.6 }),
  cloth: std({ roughness: 0.95, metalness: 0, side: THREE.DoubleSide }),
};
const COL = {
  stone: [new THREE.Color(0x2f2f3d), new THREE.Color(0x5b5b70)],
  iron: [new THREE.Color(0x34323c), new THREE.Color(0x77727c)],
  brass: [new THREE.Color(0x71503a), new THREE.Color(0xe0b983)],
  wax: [new THREE.Color(0xb18b8b), new THREE.Color(0xf3d8d8)],
  cloth: [new THREE.Color(0x3a1416), new THREE.Color(0x8c1a1c)],
};

/** Kolor wierzchołków: plamy z szumu, w zagłębieniach ciemniej (`h` – wypukłość 0..1 na wierzchołek). */
export function paint(geo, kind, h = null, freq = 9) {
  const p = geo.attributes.position, c = new Float32Array(p.count * 3), [a, b] = COL[kind], t = new THREE.Color();
  for (let i = 0; i < p.count; i++) {
    const n = fbm3(p.getX(i) * freq + 31, p.getY(i) * freq + 17, p.getZ(i) * freq + 5);
    t.lerpColors(a, b, clamp((n - 0.28) * 1.9) * (h ? h[i] : 1));
    t.toArray(c, i * 3);
  }
  geo.setAttribute('color', new THREE.BufferAttribute(c, 3));
  return geo;
}

/** Ciosany kamień: prostopadłościan z zaokrąglonymi, wyszczerbionymi krawędziami i porowatą powierzchnią. */
export function stone(w, h, d, seed = 0, { r = 0.022, chip = 0.03, res = 0.012, kind = 'stone', rough = 0.009 } = {}) {
  let g = new THREE.BoxGeometry(w, h, d, Math.ceil(w / res), Math.ceil(h / res), Math.max(2, Math.ceil(d / res / 1.5)));
  g.deleteAttribute('normal'); g.deleteAttribute('uv');
  g = mergeVertices(g, 1e-5);
  const p = g.attributes.position, hh = new Float32Array(p.count), v = new THREE.Vector3(), q = new THREE.Vector3();
  const H = [w / 2, h / 2, d / 2];
  for (let i = 0; i < p.count; i++) {
    v.fromBufferAttribute(p, i);
    const s = seed * 7.31;
    const ch = r + chip * smooth(0.52, 0.8, fbm3(v.x * 6 + s, v.y * 6, v.z * 6 + s, 3));
    q.set(...['x', 'y', 'z'].map((k, j) => clamp(v[k], -(H[j] - ch), H[j] - ch)));
    const n = v.clone().sub(q);
    const len = n.length();
    if (len > 1e-6) { n.multiplyScalar(1 / len); if (len > ch) v.copy(q).addScaledVector(n, ch); }
    const f = fbm3(v.x * 22 + s, v.y * 22 + s, v.z * 22, 4) - 0.5;
    const pit = smooth(0.62, 0.75, fbm3(v.x * 34 - s, v.y * 34, v.z * 34 + s, 2));
    v.addScaledVector(n, f * rough * 2 - pit * rough * 1.1);
    hh[i] = clamp(0.75 + f * 1.2 - pit * 0.6);
    p.setXYZ(i, v.x, v.y, v.z);
  }
  paint(g, kind, hh, 5);
  g.computeVertexNormals();
  return new THREE.Mesh(g, MAT[kind]);
}

/** Kute żelazo / mosiądz z dowolnej geometrii: lekkie młotkowanie i kolor. */
export function metal(geo, kind = 'iron', hammer = 0.0025) {
  const p = geo.attributes.position, n = geo.attributes.normal;
  if (hammer > 0) for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), z = p.getZ(i), f = (fbm3(x * 26, y * 26, z * 26, 2) - 0.5) * hammer * 2;
    p.setXYZ(i, x + n.getX(i) * f, y + n.getY(i) * f, z + n.getZ(i) * f);
  }
  paint(geo, kind, null, 14);
  if (hammer > 0) geo.computeVertexNormals();
  return new THREE.Mesh(geo, MAT[kind]);
}

export const rivet = (r = 0.016, kind = 'iron') => {
  const g = new THREE.SphereGeometry(r, 14, 8, 0, Math.PI * 2, 0, Math.PI / 2);
  g.rotateX(Math.PI / 2); g.scale(1, 1, 0.75);
  return metal(g, kind, 0);
};

export const at = (m, x, y, z = 0) => { m.position.set(x, y, z); return m; };

/** Łańcuch wzdłuż punktów (Vector3): ogniwa na przemian płasko i na sztorc. */
export function chain(pts, link = 0.034, kind = 'iron') {
  const g = new THREE.Group(), curve = new THREE.CatmullRomCurve3(pts), n = Math.round(curve.getLength() / (link * 1.35));
  for (let i = 0; i <= n; i++) {
    const t = i / n, o = new THREE.TorusGeometry(link * 0.62, link * 0.2, 7, 14);
    o.scale(1.35, 0.85, 1);
    const m = metal(o, kind, 0), d = curve.getTangentAt(t);
    m.position.copy(curve.getPointAt(t));
    m.quaternion.setFromUnitVectors(new THREE.Vector3(1, 0, 0), d);
    m.rotateX(i % 2 ? 1.25 : 0.25);
    g.add(m);
  }
  return g;
}

export function shadows(root) { root.traverse((o) => { if (o.isMesh) { o.castShadow = o.receiveShadow = true; } }); return root; }

/** Aparat: kamera z przesuniętą osią (środek perspektywy = środek bębna), światło z wielu próbek. */
export function studio(w, h, { cx = w / 2, cy = h / 2, warm = 1, span = 1.4, map = 1024 } = {}) {
  const r = makeRenderer(w, h);
  r.shadowMap.enabled = true;
  r.shadowMap.type = THREE.PCFShadowMap;
  r.toneMappingExposure = 1.0;
  const scene = new THREE.Scene();
  scene.environment = envFrom(r, 0x08070b, [
    [0xffe9e2, 5.5, [-3, 7, 5], 7, 2.2], [0xffb27a, 5.5, [-8, -1, 5], 1.6, 6], [0x8d86b8, 2.4, [8, 3, 4], 2, 7],
    [0xff3a2a, 1.7, [0, -8, 4], 8, 2], [0xffe0d0, 1.6, [2, 2, 12], 1.0, 5]]);
  scene.environmentIntensity = 0.75;
  const cam = new THREE.PerspectiveCamera(10, 1, 1, 20);
  cam.position.z = 1 + CAM_D;
  const near = 1, k = near / CAM_D / PX;
  const mk = () => {
    const l = new THREE.DirectionalLight(0xffffff, 1);
    l.castShadow = true;
    l.shadow.mapSize.set(map, map);
    Object.assign(l.shadow.camera, { left: -span, right: span, top: span, bottom: -span, near: 0.5, far: 12 });
    l.shadow.bias = -0.0012; l.shadow.normalBias = 0.008;
    scene.add(l, l.target);
    return l;
  };
  const key = mk(), dome = mk(), side = mk();
  const ham = (i, b) => { let f = 1, o = 0; while (i > 0) { f /= b; o += f * (i % b); i = Math.floor(i / b); } return o; };
  const shot = (i, n) => {
    const jx = ham(i + 1, 2) - 0.5, jy = ham(i + 1, 3) - 0.5, a = ham(i + 1, 5), b = ham(i + 1, 7);
    cam.projectionMatrix.makePerspective((-cx + jx) * k, (w - cx + jx) * k, (cy + jy) * k, (cy - h + jy) * k, near, 20);
    cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert();
    key.position.set(-2.4 + a * 1.1, 4.4 + b * 0.9, 4.2);
    key.color.set(0xffeae2); key.intensity = 2.5;
    const ph = a * Math.PI * 2, ct = Math.sqrt(1 - b * 0.96), st = Math.sqrt(1 - ct * ct);
    dome.position.set(Math.cos(ph) * st * 5, Math.sin(ph) * st * 5 + 0.6, ct * 5 + 0.3);
    dome.color.set(dome.position.y > 0 ? 0xb9b2dc : 0x9a5358); dome.intensity = 1.5;
    const s = i % 2 ? 1 : -1;
    side.position.set(s * (3.6 + a * 0.5), -1.9 + b * 0.8, 2.6);
    side.color.set(0xff9a5c); side.intensity = 1.5 * warm;
    r.render(scene, cam);
  };
  return { r, scene, cam, shot };
}
