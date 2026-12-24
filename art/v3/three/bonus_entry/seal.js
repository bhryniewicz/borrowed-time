// PIECZĘĆ LAKOWA (wariant C): zastygły placek laku z odciśniętą czaszką w koronie. Jedna klatka 1200×1200 z góry;
// na kawałki dzieli ją pack.py (Woronoj), pękanie i rozrzut robi kod gry – bez taśmy.
import * as THREE from 'three';
import { fbm, rng } from '../transitions/common.js';
import { studio } from '../controller/shot.js';

const PX = 1200, SIZE = 6.4, N = 700;
export async function make() {
  const S = studio({ w: PX, h: PX, ortho: SIZE / 2, shadow: 0, key: 4.2, dome: 1.0, exposure: 0.9 }), { scene } = S;
  const im = new Image(); im.src = './seal_mask.png'; await im.decode();
  const c = document.createElement('canvas'); c.width = c.height = 1024; const x = c.getContext('2d'); x.filter = 'blur(3px)'; x.drawImage(im, 0, 0);
  const sign = x.getImageData(0, 0, 1024, 1024).data, a = fbm(512, 9, 4, 5), b = fbm(512, 31, 16, 4), r = rng(5);
  const lobes = [...Array(7)].map(() => [r() * 6.283, 0.10 + r() * 0.2, 5 + r() * 9]);        // zacieki laku na brzegu
  const g = new THREE.PlaneGeometry(SIZE, SIZE, N, N), p = g.attributes.position;
  const sm = (e0, e1, v) => { const t = Math.max(0, Math.min(1, (v - e0) / (e1 - e0))); return t * t * (3 - 2 * t); };
  for (let i = 0; i < p.count; i++) {
    const X = p.getX(i), Y = p.getY(i), R = Math.hypot(X, Y), th = Math.atan2(Y, X);
    const u = Math.min(511, (X / SIZE + 0.5) * 511 | 0), v = Math.min(511, (0.5 - Y / SIZE) * 511 | 0), na = a[v * 512 + u], nb = b[v * 512 + u];
    let edge = 2.62 + 0.07 * Math.sin(th * 5 + 1) + 0.05 * Math.sin(th * 11);
    for (const [q, w, k] of lobes) { let d = Math.abs(th - q); d = Math.min(d, 6.283 - d); edge += w * Math.exp(-d * d * k); }
    let h = 0.62 * Math.sqrt(Math.max(0, 1 - (R / edge) ** 6)) - 0.02;                          // gruby, zaokrąglony brzeg
    h -= 0.26 * (1 - sm(1.98, 2.10, R)) ;                                                      // wgłębienie po tłoku
    h += 0.07 * (sm(1.76, 1.80, R) - sm(1.86, 1.90, R));                                       // cienki pierścień
    const sx = (X / 4.35 + 0.5) * 1023 | 0, sy = (0.5 - Y / 4.35) * 1023 | 0;
    if (sx >= 0 && sy >= 0 && sx < 1024 && sy < 1024) h += 0.24 * sign[(sy * 1024 + sx) * 4 + 3] / 255 * sign[(sy * 1024 + sx) * 4] / 255;
    h += (na - 0.5) * 0.12 + (nb - 0.5) * 0.035;
    p.setZ(i, R < edge ? Math.max(0, h) : -9);
  }
  g.computeVertexNormals();
  const keep = [], ix = g.index; for (let i = 0; i < ix.count; i += 3) if ([0, 1, 2].every((k) => p.getZ(ix.getX(i + k)) > -1)) keep.push(ix.getX(i), ix.getX(i + 1), ix.getX(i + 2));
  g.setIndex(keep); g.computeVertexNormals();
  const m = new THREE.Mesh(g, new THREE.MeshPhysicalMaterial({ color: 0x9a1414, roughness: 0.42, clearcoat: 0.5, clearcoatRoughness: 0.35, emissive: 0x240305 }));
  m.castShadow = m.receiveShadow = true; scene.add(m);
  return { frames: 1, render() { return S.render(() => {}, 0, 48, { still: true }); } };
}
