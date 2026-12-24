// STEMPEL I ODŁAMKI wejścia w bonus: to samo narzędzie co w wizycie kontrolera (../controller/stamp.js), ale pod
// spodem jest wybuch (blast.js) – światło bije od dołu, a zamiast samego tuszu lecą też odłamki posadzki i skrawki druków.
// Narzędzie z rodziny stempla wejścia do gry (../transitions/stamp.js): ciemne żelazo, matowy trzonek z ciemnego drewna.
// HIT = uderzenie, oś 60/s. UP – środek odcisku leży tyle px nad środkiem ekranu (= BonusStampEntry.CENTER.y).
import * as THREE from 'three';
import { rng, fbm } from '../transitions/common.js';
import { canvas, ctex, surfaces, span, outCubic } from '../transitions/office.js';
import { studio } from '../controller/shot.js';

const HIT = 14, AFTER = 34, UP = 540 - 392;
const TIMES = [...Array(HIT).keys(), ...Array.from({ length: AFTER }, (_, i) => HIT + 1 + i)];
const MARK = { w: 8.6, h: 4.25, rot: 0.105 };                                    // = BonusStampEntry.STAMP_PX, STAMP_DEG

export async function make() {
  const S = studio({ shadowZ: -0.05, shadow: 0.35 }), { scene } = S, { paint } = surfaces(), r = rng(41);
  const view = S.cam.setViewOffset.bind(S.cam);                                  // cały kadr wyżej, bez zmiany perspektywy
  S.cam.setViewOffset = (w, h, x, y, a, b) => view(w, h, x, y + UP / 1080 * h, a, b);
  S.red.intensity = 70;
  // --- narzędzie jak w `burst` i przejściu `stamp`: guma z tuszem, żelazna podstawa, drewniany trzonek
  const tool = new THREE.Group(); scene.add(tool);
  const wood = paint(0x4c222b, [2, 0.6], { stain: '#1d0f14', roughness: 0.96, envMapIntensity: 0.25 });
  const iron = paint(0x3f3a49, 0.09, { metalness: 0.2, roughness: 0.8 }), dark = paint(0x262430, 0.09, { stains: 3 });
  const rbox = (w, h, d, q, bv) => { const s = new THREE.Shape(), a = w / 2 - q, b = h / 2 - q; s.absarc(a, b, q, 0, 1.5708); s.absarc(-a, b, q, 1.5708, 3.1416);
    s.absarc(-a, -b, q, 3.1416, 4.7124); s.absarc(a, -b, q, 4.7124, 6.2832);
    return new THREE.ExtrudeGeometry(s, { depth: d, bevelThickness: bv, bevelSize: bv, bevelSegments: 4, curveSegments: 10 }); };
  const grip = new THREE.Group(); grip.position.z = 1.7; grip.rotation.set(-0.66, 0.36, 0); tool.add(grip);  // trzonek pochylony: z góry czyta się jako stempel, nie czerwony guzik
  const part = (geo, mat, z, turn) => { const m = new THREE.Mesh(geo, mat); m.position.z = z; if (turn) m.rotation.x = Math.PI / 2;
    m.castShadow = m.receiveShadow = true; if (turn) { m.position.z = -1.7; grip.add(m); } else tool.add(m); };
  part(rbox(MARK.w, MARK.h, 0.25, 0.12, 0.03), new THREE.MeshStandardMaterial({ color: 0xac1717, roughness: 0.25, emissive: 0x4a0505 }), 0.05);
  part(rbox(MARK.w + 0.3, MARK.h + 0.3, 0.8, 0.35, 0.1), dark, 0.4); part(rbox(MARK.w - 0.9, MARK.h - 0.9, 0.4, 0.4, 0.15), iron, 1.35);
  const prof = [[0, 1.8], [1.3, 1.8], [1.35, 2.05], [0.95, 2.3], [0.66, 2.7], [0.52, 3.3], [0.56, 3.9], [0.76, 4.5], [0.88, 5.0], [0.8, 5.4], [0.5, 5.7], [0, 5.8]]
    .map((p) => new THREE.Vector2(...p));
  part(new THREE.LatheGeometry(prof.slice(0, 4), 40), iron, 0, true);
  part(new THREE.LatheGeometry(new THREE.CatmullRomCurve3(prof.slice(3).map((p) => new THREE.Vector3(p.x, p.y, 0))).getPoints(48)
    .map((p) => new THREE.Vector2(Math.max(0, p.x), p.y)), 40), wood, 0, true);

  // --- tusz: gęste krople spod brzegów gumy, z grawitacją; bez papieru, wosku i kamieni
  const ink = new THREE.MeshStandardMaterial({ color: 0xb01414, roughness: 0.22, emissive: 0x4a0606 });
  const N = 230, drops = new THREE.InstancedMesh(new THREE.SphereGeometry(0.09, 12, 8), ink, N); drops.castShadow = true; drops.frustumCulled = false; scene.add(drops);
  const c0 = Math.cos(MARK.rot), s0 = Math.sin(MARK.rot);
  const D = [...Array(N)].map(() => { const side = r() * (MARK.w + MARK.h) * 2; let x, y, nx = 0, ny = 0;                 // start na obwodzie gumy
    if (side < MARK.w * 2) { x = side % MARK.w - MARK.w / 2; ny = side < MARK.w ? 1 : -1; y = ny * MARK.h / 2; }
    else { const q = side - MARK.w * 2; y = q % MARK.h - MARK.h / 2; nx = q < MARK.h ? 1 : -1; x = nx * MARK.w / 2; }
    const v = 5 + r() ** 1.6 * 24, sp = (r() - 0.5) * 1.3, vx = nx - ny * sp, vy = ny + nx * sp;
    return { p: [x * c0 - y * s0, x * s0 + y * c0], v: [(vx * c0 - vy * s0) * v, (vx * s0 + vy * c0) * v + 2], z: 2 + r() * 9, s: 0.16 + r() ** 3 * 1.2, life: 0.22 + r() * 0.24 }; });
  const puffTex = [1, 2, 3].map((k) => ctex(canvas(256, 256, (x) => { const a = fbm(256, 70 + k, 4, 5), im = x.createImageData(256, 256);
    for (let j = 0; j < 256; j++) for (let i = 0; i < 256; i++) { const d = Math.hypot(i - 128, j - 128) / 128, q = (j * 256 + i) * 4;
      im.data[q] = im.data[q + 1] = im.data[q + 2] = 255; im.data[q + 3] = 255 * Math.max(0, Math.min(1, (1 - d) * 1.7 * (a[j * 256 + i] * 2.2 - 0.55))); }
    x.putImageData(im, 0, 0); })));
  const puffs = [...Array(34)].map((_, i) => { const a = i / 34 * 6.283 + r() * 0.2, s = 3 + r() * 5;
    const m = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.MeshBasicMaterial({ map: puffTex[i % 3], transparent: true, depthWrite: false, color: i % 3 ? 0x6a5b60 : 0x7a3a3a }));
    scene.add(m); return { m, p: [Math.cos(a) * 4.9, Math.sin(a) * 2.6], v: [Math.cos(a) * s, Math.sin(a) * s + 0.6], s: 1.2 + r() * 1.7, rot: r() * 6, life: 0.24 + r() * 0.18 }; });

  // --- odłamki: kamień posadzki, żużel, skrawki druków; świeci je od spodu gasnący wybuch
  const fire = new THREE.PointLight(0xff3018, 0, 60, 1.4); fire.position.set(0, 0, 1.2); scene.add(fire);
  const stone = new THREE.MeshStandardMaterial({ color: 0x3e3c47, roughness: 0.9, flatShading: true });
  const wax = new THREE.MeshStandardMaterial({ color: 0x9a1414, roughness: 0.32, emissive: 0x2a0406, flatShading: true });
  const paper = new THREE.MeshStandardMaterial({ color: 0xd8b5b5, roughness: 0.95, side: THREE.DoubleSide, flatShading: true });
  const chip = new THREE.IcosahedronGeometry(0.2, 0), scrap = new THREE.PlaneGeometry(0.62, 0.44, 2, 2);
  { const p = scrap.attributes.position; p.setXYZ(0, -0.16, 0.25, 0.14); p.setXYZ(4, 0.04, 0.02, 0.1); p.setX(3, -0.37); p.setZ(8, 0.13); p.setX(5, 0.2); scrap.computeVertexNormals(); }
  const swarm = (n, geo, mat, mk) => { const m = new THREE.InstancedMesh(geo, mat, n); m.castShadow = true; m.frustumCulled = false; scene.add(m);
    return { m, p: [...Array(n)].map(() => { const a = r() * 6.283, o = mk();
      return { ...o, p: [Math.cos(a) * 4.4 * (0.8 + r() * 0.3), Math.sin(a) * 2.2 * (0.8 + r() * 0.3)], a: a + (r() - 0.5) * 0.5,
        w: [r() - 0.5, r() - 0.5, r() - 0.5].map((q) => q * 22), k: [0.5 + r(), 0.5 + r(), geo === scrap ? 1 : 0.35 + r() * 0.6] }; }) }; };
  const sets = [swarm(70, chip, stone, () => ({ v: 7 + r() ** 1.5 * 24, z: 3 + r() * 16, s: 0.35 + r() ** 3 * 2.3, g: 17, d: 1.3, life: 0.3 + r() * 0.28 })),
    swarm(34, chip, wax, () => ({ v: 7 + r() ** 1.4 * 24, z: 3 + r() * 17, s: 0.3 + r() ** 2.4 * 1.3, g: 18, d: 1.3, life: 0.3 + r() * 0.28 })),
    swarm(48, scrap, paper, () => ({ v: 8 + r() * 16, z: 3 + r() * 12, s: 0.45 + r() * 1.0, g: 7, d: 2.6, life: 0.36 + r() * 0.22 }))];

  const M = new THREE.Matrix4(), Q = new THREE.Quaternion(), X = new THREE.Vector3(1, 0, 0);
  function pose(f) {
    const fall = Math.pow(span(f, 0, HIT), 2.4), lift = Math.pow(span(f, HIT + 1, HIT + 9), 1.5), before = f < HIT, hi = before ? 1 - fall : lift;
    tool.visible = f < HIT + 9;
    tool.position.set(hi * (before ? 2.6 : 1.4), -hi * (before ? 9 : 14), 0.1 + hi * (before ? 9 : 5));
    tool.rotation.set(hi * -0.4, hi * 0.6, MARK.rot + hi * 0.5);
    const t = (f - HIT) / 60;
    D.forEach((o, i) => { const on = t > 0 && t < o.life ? o.s * Math.min(1, (o.life - t) * 9) : 0, k = (1 - Math.exp(-2.4 * t)) / 2.4;
      const vx = o.v[0] * Math.exp(-2.4 * t), vy = o.v[1] * Math.exp(-2.4 * t) - 34 * t, sp = Math.hypot(vx, vy) || 1;   // kropla wydłuża się w locie
      Q.setFromUnitVectors(X, new THREE.Vector3(vx / sp, vy / sp, 0));
      drops.setMatrixAt(i, M.compose(new THREE.Vector3(o.p[0] + o.v[0] * k, o.p[1] + o.v[1] * k - 17 * t * t, Math.max(0.05, 0.2 + o.z * k - 12 * t * t)), Q,
        new THREE.Vector3(on * (1 + sp * 0.12), on * 0.85, on))); });
    drops.instanceMatrix.needsUpdate = true;
    fire.intensity = t > 0 ? 900 * Math.exp(-5 * t) : 0;
    const E = new THREE.Euler();
    for (const { m, p } of sets) { p.forEach((o, i) => { const on = t > 0 && t < o.life ? o.s * Math.min(1, (o.life - t) * 7) : 0, k = (1 - Math.exp(-o.d * t)) / o.d;
      E.set(o.w[0] * t, o.w[1] * t, o.w[2] * t);
      m.setMatrixAt(i, M.compose(new THREE.Vector3(o.p[0] + Math.cos(o.a) * o.v * k, o.p[1] + Math.sin(o.a) * o.v * k - o.g * t * t / 2, 0.2 + o.z * k), Q.setFromEuler(E),
        new THREE.Vector3(on * o.k[0], on * o.k[1], on * o.k[2]))); }); m.instanceMatrix.needsUpdate = true; }
    for (const q of puffs) { const a = t / q.life, k = (1 - Math.exp(-4 * t)) / 4; q.m.visible = t > 0 && a < 1; if (!q.m.visible) continue;
      q.m.position.set(q.p[0] + q.v[0] * k, q.p[1] + q.v[1] * k, 0.02); q.m.scale.setScalar(q.s * (0.5 + outCubic(a) * 1.5)); q.m.rotation.z = q.rot + t;
      q.m.material.opacity = 0.34 * (1 - a) ** 1.4; }
  }
  return { frames: TIMES.length + 1, hit: HIT, render(i, n) { const still = i >= TIMES.length;
    return S.render(pose, still ? HIT : TIMES[i], n || 14, { still, scale: 1.25 }); } };
}
