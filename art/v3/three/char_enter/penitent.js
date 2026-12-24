// POKUTNIK: ciemny witraż składa się z ołowianych pól lecących od kamery i zasłania starą ilustrację; krucyfiks z różańcem
// uderza w szkło (HIT), witraż rozsypuje się, paciorki pryskają, a za nim jest nowa ilustracja.
import * as THREE from 'three';
import { PAL, rng, fbm, mapTex, envFrom } from '../transitions/common.js';
import { surfaces, smooth } from '../transitions/office.js';
import { rig, V, CAM_Z, voronoi, fly, axis, swarm, glow, span, lerp } from './aparat.js';

const HIT = 22, C = V(1.9, 0.5, 0);

export async function make() {
  const R = rig({ exposure: 1.05, keyInt: 3.2, domeInt: 1.5 }), { scene, state } = R, r = rng(17), { std } = surfaces();
  scene.environment = envFrom(R.renderer, 0x080609, [[0xc9bccb, 5, [-9, 11, 9], 9, 5], [PAL.alarm, 3.4, [13, -3, 7], 6, 9],
    [0x6b5a8c, 2, [2, 12, 5], 8, 4]]);
  scene.environmentIntensity = 0.8;
  const lead = std([0.2, 0.195, 0.215], 0.6, { rust: 0.15, bumpScale: 5, metalness: 0.6 });
  const iron = std([0.24, 0.23, 0.25], 0.5, { rust: 0.45, rustCol: [0.24, 0.11, 0.1], bumpScale: 6 });
  const S = 512, a = fbm(S, 5, 4, 6), b = fbm(S, 11, 20, 4);
  const paint = mapTex(S, (i) => { const v = Math.max(0.05, 0.15 + a[i] * 1.25 - Math.max(0, b[i] - 0.5) * 1.1); return [v, v, v]; }, true);
  const bump = mapTex(S, (i) => { const v = a[i] * 0.4 + b[i] * 0.6; return [v, v, v]; });
  paint.repeat.set(0.22, 0.22); bump.repeat.set(0.4, 0.4);
  const glass = [[0x7c0f13, 0.8], [0x5e0f13, 0.9], [0x3a0c12, 0.8], [0x3f3350, 0.7], [0x26222f, 0.6], [0x8a7168, 0.34]].map(([c, e]) => {
    const m = new THREE.MeshPhysicalMaterial({ color: new THREE.Color(c).multiplyScalar(0.5), map: paint, emissive: c, emissiveMap: paint,
      roughness: 0.32, bumpMap: bump, bumpScale: 1.5, clearcoat: 0.25, clearcoatRoughness: 0.45, envMapIntensity: 0.55 }); m.e = e; return m; });

  // --- pola witrażu: rozeta wokół krucyfiksu, dalej coraz większe szyby
  const seeds = [[C.x, C.y]], ring = [0];
  [[8, 1.75], [12, 3.6], [15, 5.8], [16, 8.4], [14, 11.5]].forEach(([n, q], k) => { for (let i = 0; i < n; i++) { const jit = k > 1 ? 0.35 : 0.06;
    const t = (i + (k % 2) * 0.5 + (r() - 0.5) * jit) / n * 6.283, d = q * (1 + (r() - 0.5) * jit * 0.5);
    const p = [C.x + Math.cos(t) * d, C.y + Math.sin(t) * d];
    if (Math.abs(p[0]) < 11 && Math.abs(p[1]) < 6.7) { seeds.push(p); ring.push(k + 1); } } });
  const panes = voronoi(seeds, 11, 6.7).map((poly, i) => { const g = new THREE.Group();
    const c = poly.reduce((s, p) => s.add(V(...p)), V(0, 0)).divideScalar(poly.length);
    const s = new THREE.Shape(poly.map((p) => new THREE.Vector2(p[0] - c.x, p[1] - c.y)));
    const k = ring[i], mi = k === 0 ? 5 : k === 1 ? 0 : k === 2 ? (i % 2 ? 5 : 1) : [1, 2, 3, 4, 2, 0, 3][Math.floor(r() * 7)];
    const geo = new THREE.ExtrudeGeometry(s, { depth: 0.1, bevelEnabled: false }), uv = geo.attributes.uv, ou = r() * 9, ov = r() * 9;
    for (let q = 0; q < uv.count; q++) uv.setXY(q, uv.getX(q) + ou, uv.getY(q) + ov);
    const m = new THREE.Mesh(geo, glass[mi]); m.castShadow = m.receiveShadow = true; g.add(m);
    // ołowiana oprawa: pręt wzdłuż każdego boku + guzek lutu w rogu
    poly.forEach((p, q) => { const e = poly[(q + 1) % poly.length], A = V(p[0] - c.x, p[1] - c.y, 0.08), B = V(e[0] - c.x, e[1] - c.y, 0.08);
      const bar = new THREE.Mesh(new THREE.CapsuleGeometry(0.105, A.distanceTo(B), 4, 10), lead); bar.position.copy(A).add(B).multiplyScalar(0.5);
      bar.quaternion.setFromUnitVectors(V(0, 1, 0), B.clone().sub(A).normalize()); bar.castShadow = bar.receiveShadow = true; g.add(bar);
      const n = new THREE.Mesh(new THREE.SphereGeometry(0.17, 12, 8), lead); n.position.copy(A); n.scale.z = 0.8; n.castShadow = true; g.add(n); });
    scene.add(g); const d = c.clone().sub(C), L = d.length(); d.normalize();
    return { g, c, L, q: axis(r), w: (r() < 0.5 ? -1 : 1) * (1.2 + r() * 2.2), t0: Math.max(0, 9.5 - L * 0.78) + r() * 1.6,
      from: c.clone().multiplyScalar(0.55).add(V(d.x * 5, d.y * 5 + 2, 11.5 + r() * 3)),
      fly: { p: c.clone(), v: d.clone().multiplyScalar(7 + r() * 9 + 11 / (1 + L * 0.4)).add(V(0, 3 - r() * 6, k < 3 ? 24 + r() * 26 : 20 + r() * 26)),
        axis: axis(r), w: 2 + r() * 6, g: 62 } }; });
  panes[0].fly.v.set(0, -3, -22);                          // środkowa szyba wpada w głąb, nie przed krucyfiks

  // --- krucyfiks: kute żelazo, trójlistne końce, rozeta na skrzyżowaniu, listwa z kości
  const cr = new THREE.Group(); scene.add(cr);
  const put = (g, m, x = 0, y = 0, z = 0) => { const q = new THREE.Mesh(g, m); q.position.set(x, y, z); q.castShadow = q.receiveShadow = true; cr.add(q); return q; };
  const ext = (s, d, bv) => { const g = new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: bv, bevelThickness: bv, bevelSegments: 2,
    curveSegments: 18 }); g.translate(0, 0, -d / 2); return g; };
  const box = (w, h) => new THREE.Shape([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]].map((p) => new THREE.Vector2(...p)));
  put(ext(box(0.62, 7.0), 0.4, 0.07), iron, 0, -0.75); put(ext(box(4.3, 0.62), 0.4, 0.07), iron, 0, 0.75);
  const bone = std([0.4, 0.33, 0.29], 0.5, { rust: 0.5, rustCol: [0.2, 0.12, 0.1], metalness: 0, bumpScale: 5 });
  put(ext(box(0.2, 6.3), 0.1, 0.03), bone, 0, -0.75, 0.3); put(ext(box(3.7, 0.2), 0.1, 0.03), bone, 0, 0.75, 0.3);
  for (const [x, y] of [[0, 2.95], [2.35, 0.75], [-2.35, 0.75], [0, -4.4]]) { const o = x ? V(Math.sign(x), 0) : V(0, Math.sign(y));
    for (const t of [-1, 0, 1]) { const d = o.clone().applyAxisAngle(V(0, 0, 1), t * 1.45), s = new THREE.Shape(); s.absarc(0, 0, 0.33, 0, 7);
      put(ext(s, 0.34, 0.06), iron, x + d.x * 0.33, y + d.y * 0.33);
      put(new THREE.SphereGeometry(0.11, 12, 8), bone, x + d.x * 0.36, y + d.y * 0.36, 0.24); } }
  put(new THREE.TorusGeometry(0.98, 0.13, 12, 40), iron, 0, 0.75); put(new THREE.TorusGeometry(0.42, 0.11, 10, 28), bone, 0, 0.75, 0.3);
  put(new THREE.OctahedronGeometry(0.3, 1), new THREE.MeshPhysicalMaterial({ color: 0x5a0a0c, emissive: 0x8c1216, emissiveIntensity: 0.7,
    roughness: 0.15, clearcoat: 1 }), 0, 0.75, 0.36).scale.z = 0.6;
  for (let i = 0; i < 8; i++) { const t = (i + 0.5) / 8 * 6.283;
    put(new THREE.ConeGeometry(0.09, 0.85, 4), iron, Math.cos(t) * 1.45, 0.75 + Math.sin(t) * 1.45).rotation.z = t - Math.PI / 2; }
  // różaniec owinięty wokół ramion; po uderzeniu paciorki pryskają
  const beadM = new THREE.MeshPhysicalMaterial({ color: 0x3a1214, roughness: 0.35, clearcoat: 0.5 }), beads = [], bg = new THREE.SphereGeometry(0.17, 16, 12);
  for (let i = 0; i < 40; i++) { const t = i / 40 * 6.283, big = i % 10 === 0;
    const p = V(Math.sin(t) * 1.75 + Math.sin(t * 2) * 0.12, 1.25 - 1.9 * (1 - Math.cos(t)) * 0.95 + 0.35 * Math.cos(t * 2), 0.42 + 0.15 * Math.sin(t * 3));
    const m = put(bg, big ? bone : beadM, p.x, p.y, p.z); m.scale.setScalar(big ? 1.45 : 1);
    m.userData.f = { p, v: V(p.x * 7 + (r() - 0.5) * 10, (r() - 0.2) * 16, 10 + r() * 30), axis: axis(r), w: 9, g: 34 }; beads.push(m); }

  const rand = (x, y) => lerp(x, y, r());
  const slivers = [0, 1, 2, 5].map((m) => swarm(scene, new THREE.TetrahedronGeometry(0.15), glass[m], [...Array(55)].map(() => {
    const t = r() * 6.283, L = r() ** 0.7 * 6;
    return { born: HIT + L * 0.35, p: V(C.x + Math.cos(t) * L, C.y + Math.sin(t) * L * 0.7, 0.2),
      v: V(Math.cos(t) * rand(2, 13), Math.sin(t) * rand(2, 12) + 3, rand(4, 32)), axis: axis(r), w: rand(6, 24), g: 34, s: rand(0.3, 1.5),
      k: V(rand(0.4, 1.3), rand(0.5, 1.6), 0.3) }; })));
  const light = R.point(0xffb8a0, 0, 16, [C.x, C.y, 3.2]), flash = glow(scene, 0xc23a34, 8);

  return R.api((f) => {
    state.whole = f < HIT; state.oldLit = smooth(span(f, 0, 6)); state.newLit = 0.9 * (1 - smooth(span(f, 36, 47)));
    const lit = 0.18 + 0.5 * smooth(span(f, 8, HIT)) + (f >= HIT ? 0.75 * Math.exp(-(f - HIT) * 0.22) : 0);
    glass.forEach((m) => { m.emissiveIntensity = m.e * lit; });
    for (const o of panes) { const { g } = o, u = span(f, o.t0, o.t0 + 9), e = 1 - (1 - u) ** 3, lag = o.L * 0.26; g.visible = f > o.t0;
      if (f < HIT + lag) { g.position.copy(o.from).lerp(o.c, e); g.quaternion.setFromAxisAngle(o.q, (1 - e) * o.w);
        if (f > HIT) g.position.z -= (f - HIT) / Math.max(1, lag) * 0.25; }
      else fly(g, o.fly, (f - HIT - lag) / 60);
      if (g.position.z > CAM_Z - 1.5) g.visible = false; }
    // krucyfiks: z bliska kamery w szkło, potem spada w dół i ku widzowi
    const u = span(f, 11, HIT), e = u * u * (2.2 - 1.2 * u), t = Math.max(0, (f - HIT - 1.5) / 60); cr.visible = f > 11;
    cr.position.copy(C).add(V(lerp(2.4, 0, e), lerp(3.6, 0, e), lerp(12.6, 0.55, e)));
    cr.position.add(V(-7 * t, 5 * t - 62 * t * t, 18 * t + 40 * t * t));
    cr.rotation.set(lerp(-0.9, 0, e) + t * 4.4, lerp(0.7, 0, e) - t * 1.6, lerp(0.75, 0.07, e) + t * 1.1);
    if (cr.position.z > CAM_Z - 2) cr.visible = false;
    beads.forEach((m) => { const q = m.userData.f; if (f < HIT) m.position.copy(q.p); else fly(m, q, (f - HIT) / 60); });
    slivers.forEach((s) => s(f));
    const burst = f >= HIT ? Math.exp(-(f - HIT) * 0.3) : 0; light.intensity = 10 * smooth(span(f, 12, HIT)) + burst * 110;
    flash.position.set(C.x, C.y, 0.9); flash.scale.setScalar(6 + 9 * burst); flash.material.opacity = burst * 0.5;
  });
}
