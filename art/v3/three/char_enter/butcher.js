// RZEŹNIK: tasak wpada z prawej góry i jednym ruchem tnie starą ilustrację po skosie (HIT = koniec cięcia). Płat rozchyla
// się jak mięso – grube, mokre brzegi, ścięgna, krew – i odsłania nową. Krew to krople i strugi, bez kresek prędkości.
import * as THREE from 'three';
import { PAL, rng, fbm, mapTex, envFrom } from '../transitions/common.js';
import { surfaces, smooth, outCubic, inOut } from '../transitions/office.js';
import { rig, V, CAM_Z, fly, axis, swarm, span, lerp } from './aparat.js';

const CUT0 = 7, HIT = 16;                                  // ostrze wchodzi w kadr, wychodzi z niego
const C = V(1.2, 0.3, 0), D = V(-0.86, -0.51, 0).normalize(), N = V(-D.y, D.x, 0);   // kierunek cięcia i jego prawa strona
const LEN = 12.5;

export async function make() {
  const R = rig({ exposure: 1.05, keyInt: 3.4, domeInt: 1.6, keyPos: [-6, 10, 14], behind: -5, shine: 0 }), { scene, state } = R, r = rng(6);
  const { std } = surfaces();
  scene.environment = envFrom(R.renderer, 0x070609, [[0xd6c8d2, 6, [-9, 11, 9], 9, 4], [0x6b5a8c, 3, [13, 4, 7], 5, 9],
    [PAL.blood, 3, [4, -12, 7], 12, 5]]);
  scene.environmentIntensity = 0.85;
  const S = 512, a = fbm(S, 5, 5, 6), b = fbm(S, 15, 14, 5);
  const fat = mapTex(S, (i) => { const v = Math.max(0, Math.min(1, (Math.abs(b[i] - 0.5) * -9 + 0.55))) * 0.5, m = 0.5 + a[i] * 0.9;
    return [lerp(0.3, 0.46, v) * m, lerp(0.03, 0.25, v) * m, lerp(0.036, 0.22, v) * m]; }, true);
  const bump = mapTex(S, (i) => { const v = a[i] * 0.5 + b[i] * 0.5; return [v, v, v]; });
  for (const t of [fat, bump]) t.repeat.set(0.34, 0.34);
  const meat = new THREE.MeshPhysicalMaterial({ map: fat, bumpMap: bump, bumpScale: 9, roughness: 0.34, metalness: 0,
    clearcoat: 0.5, clearcoatRoughness: 0.25, side: THREE.DoubleSide });
  const blood = new THREE.MeshPhysicalMaterial({ color: 0x4a0507, roughness: 0.3, metalness: 0, clearcoat: 0.45,
    clearcoatRoughness: 0.12, side: THREE.DoubleSide });

  // --- dwa płaty wzdłuż cięcia (lekko nierówna, wspólna linia)
  const line = [...Array(41)].map((_, i) => { const s = lerp(-LEN, LEN, i / 40), o = (r() - 0.5) * 0.11 + Math.sin(s * 0.7) * 0.05;
    return C.clone().addScaledVector(D, s).addScaledVector(N, o); });
  const far = (sg) => [line[40].clone().addScaledVector(N, sg * 14), line[0].clone().addScaledVector(N, sg * 14)];
  const TH = 0.95;
  const flap = [1, -1].map((sg) => { const o = R.piece([...line, ...far(sg)].map((p) => [p.x, p.y]), TH, meat); o.sg = sg; return o; });
  // mięsisty, wywinięty brzeg płata (idzie z płatem)
  const lip = flap.map((o) => { const cv = new THREE.CatmullRomCurve3(line.map((p, i) => p.clone().sub(o.c)
    .addScaledVector(N, o.sg * 0.02).setZ(-0.16 + (i % 2) * 0.03))), g = new THREE.TubeGeometry(cv, 260, 0.17, 10, false);
    const q = g.attributes.position, nn = fbm(256, 40 + o.id, 40, 3); for (let i = 0; i < q.count; i++) { const k = (nn[(i * 37) % 65536] - 0.5) * 0.12;
      q.setZ(i, q.getZ(i) + k - 0.03); }
    g.computeVertexNormals(); const m = new THREE.Mesh(g, meat); m.castShadow = m.receiveShadow = true; o.node.add(m); return m; });

  // --- tasak: szeroka klinga ze szlifem i otworem, trzonek z nitami; ostrze = oś x (z tyłu na przód ruchu)
  const cl = new THREE.Group(); scene.add(cl);
  const steel = std([0.4, 0.385, 0.42], 0.22, { rust: 0.3, rustCol: [0.26, 0.1, 0.09], bumpScale: 3.5, metalness: 0.55 });
  const edge = std([0.62, 0.6, 0.63], 0.5, { rust: 0.05, bumpScale: 1.5, metalness: 0.6 });
  const wood = std([0.17, 0.1, 0.085], [0.6, 0.15], { rust: 0, metalness: 0.05, bumpScale: 7 });
  const sh = new THREE.Shape(); sh.moveTo(-3.1, 0.42); sh.quadraticCurveTo(0, 0.24, 3.0, 0.42); sh.lineTo(3.25, 3.35);
  sh.quadraticCurveTo(0, 3.75, -3.1, 3.3); sh.closePath();
  const hole = new THREE.Path(); hole.absellipse(2.3, 2.72, 0.3, 0.3, 0, 7); sh.holes.push(hole);
  const put = (g, m, x = 0, y = 0, z = 0) => { const q = new THREE.Mesh(g, m); q.position.set(x, y, z); q.castShadow = q.receiveShadow = true; cl.add(q); return q; };
  const blade = new THREE.ExtrudeGeometry(sh, { depth: 0.2, bevelEnabled: true, bevelSize: 0.05, bevelThickness: 0.05, bevelSegments: 2, curveSegments: 20 });
  blade.translate(0, 0, -0.1); put(blade, steel);
  const ev = [], q0 = 24; for (let i = 0; i < q0; i++) { const f = (k) => { const x = lerp(-3.13, 3.03, k / q0); return [x, 0.44 - 0.18 * (1 - (x / 3.1) ** 2)]; };
    const [x0, y0] = f(i), [x1, y1] = f(i + 1);
    for (const z of [0.15, -0.15]) { const A = [x0, y0 + 0.3, z], B = [x1, y1 + 0.3, z], E0 = [x0, y0 - 0.42, 0], E1 = [x1, y1 - 0.42, 0];
      ev.push(...(z > 0 ? [...A, ...E0, ...E1, ...A, ...E1, ...B] : [...A, ...E1, ...E0, ...A, ...B, ...E1])); } }
  const eg = new THREE.BufferGeometry(); eg.setAttribute('position', new THREE.Float32BufferAttribute(ev, 3));
  eg.setAttribute('uv', new THREE.Float32BufferAttribute(ev.filter((_, i) => i % 3 !== 2), 2)); eg.computeVertexNormals(); put(eg, edge);
  const tang = put(new THREE.CylinderGeometry(0.3, 0.36, 3.6, 16), wood, -4.9, 2.9); tang.rotation.z = Math.PI / 2 + 0.05; tang.scale.z = 0.7;
  put(new THREE.CylinderGeometry(0.36, 0.36, 0.4, 16), steel, -3.2, 2.86).rotation.z = Math.PI / 2;
  for (const x of [-4, -4.9, -5.8]) put(new THREE.CylinderGeometry(0.11, 0.11, 0.6, 12), edge, x, 2.88).rotation.x = Math.PI / 2;
  // krew na klindze
  const sm = new THREE.Shape(); sm.moveTo(-3, 0.25); const rs = rng(77);
  for (let i = 0; i <= 26; i++) sm.lineTo(lerp(-3, 2.95, i / 26), 0.85 + rs() * 0.5 + (rs() < 0.25 ? rs() * 1.1 : 0)); sm.lineTo(2.95, 0.25);
  const smear = put(new THREE.ShapeGeometry(sm), blood, 0, 0, -0.165);
  const shine = R.point(0xdcd2dc, 0, 16, [0, 0, 5]);

  // --- krew: krople z miejsca, przez które właśnie przeszło ostrze; długie krople wzdłuż lotu
  const rand = (x, y) => lerp(x, y, r()), front = (f) => lerp(-LEN + 1, LEN, span(f, CUT0, HIT));
  const born = (s) => CUT0 + (s + LEN - 1) / (LEN * 2 - 1) * (HIT - CUT0);
  const drops = (n, v0, v1, s0, s1) => [...Array(n)].map(() => { const s = rand(-10, 9), sg = r() < 0.5 ? 1 : -1, sp = rand(v0, v1);
    return { born: born(s) + rand(0, 5), p: C.clone().addScaledVector(D, s).addScaledVector(N, sg * 0.1).setZ(0.05),
      v: D.clone().multiplyScalar(rand(-2, 12)).addScaledVector(N, sg * sp).add(V(0, 3, rand(3, 26))), axis: V(0, 1, 0), w: 0, g: 32,
      drag: 1.4, life: rand(0.2, 0.46), s: lerp(s0, s1, r() ** 3), along: rand(0.02, 0.07) }; });
  const geo = new THREE.SphereGeometry(0.1, 16, 12);          // kropla: szerszy przód, cienki ogon, nierówna
  { const q = geo.attributes.position; for (let i = 0; i < q.count; i++) { const y = q.getY(i) / 0.1, k = (0.62 + 0.38 * y) * (1 + Math.sin(q.getX(i) * 60 + y * 5) * 0.14);
    q.setXYZ(i, q.getX(i) * k, q.getY(i), q.getZ(i) * k); } geo.computeVertexNormals(); }
  const wet = [swarm(scene, geo, blood, drops(230, 1, 14, 0.25, 1.5)), swarm(scene, geo, blood, drops(26, 1, 6, 1.4, 2.8))];
  // ścięgna i strugi między płatami
  const cords = [...Array(17)].map((_, i) => { const m = new THREE.Mesh(new THREE.CylinderGeometry(1, 1, 1, 10, 14, true), i % 3 ? blood : meat);
    m.castShadow = true; m.frustumCulled = false; scene.add(m);
    return { m, s: lerp(-9, 8, (i + r() * 0.8) / 17), dz: rand(-0.75, -0.15), off: rand(-0.7, 0.7), w: rand(0.05, 0.15), max: rand(1.6, 5.2), sag: rand(0.2, 0.7),
      base: m.geometry.attributes.position.array.slice() }; });
  const under = R.point(0xffc9ba, 0, 26, [C.x, C.y, 5]);

  return R.api((f) => {
    const s = front(f), k = span(f, CUT0 - 6, HIT + 7), adv = lerp(-LEN * 1.75, LEN * 1.95, k);
    // tasak: przechylony tak, by było widać klingę; w cięciu wbity w płaszczyznę
    cl.position.copy(C).addScaledVector(D, adv).addScaledVector(N, 0.94).setZ(-0.75 + Math.abs(adv / LEN) ** 2.4 * 1.2);
    shine.position.copy(cl.position).add(V(3.5, -3.5, 5)); shine.intensity = f < HIT + 8 ? 95 : 0;
    const x = D.clone(), y = V(0, 0, 1).multiplyScalar(0.62).addScaledVector(N, -0.78).normalize(), z = x.clone().cross(y);
    cl.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, y, z)); cl.rotateZ(0.16 - 0.1 * k);
    cl.visible = f < HIT + 8; cl.scale.setScalar(1.12); smear.visible = s > -6;
    state.whole = f < CUT0; state.oldLit = smooth(span(f, 3, 12)); state.newLit = 0.72 * (1 - smooth(span(f, 34, 47)));
    // otwieranie: najpierw szpara, potem płaty odjeżdżają na boki i ku kamerze
    const piv = C.clone().addScaledVector(D, Math.min(s, LEN)), g0 = smooth(span(f, HIT - 2, HIT + 8)) * 0.34, g1 = Math.pow(span(f, HIT - 2, 45), 2.0);
    for (const o of flap) { const roll = -o.sg * (g0 * 1.0 + g1 * 0.3), yaw = o.sg * (-0.012 * span(f, CUT0, CUT0 + 3) + g1 * 0.1);
      const q = new THREE.Quaternion().setFromAxisAngle(D, roll).multiply(new THREE.Quaternion().setFromAxisAngle(V(0, 0, 1), yaw));
      const rel = o.c.clone().sub(piv).applyQuaternion(q);
      o.node.quaternion.copy(q); o.node.position.copy(piv).add(rel).addScaledVector(N, o.sg * (g0 * 0.5 + g1 * 11.5)); o.node.position.z += g1 * 2.4; }
    lip.forEach((m) => { m.visible = f >= CUT0; m.geometry.setDrawRange(0, Math.floor(260 * span(s, -LEN, LEN)) * 60); });
    wet.forEach((w) => w(f));
    for (const c of cords) { const P = (o) => { const p = C.clone().addScaledVector(D, c.s + o.sg * c.off * 0.5).setZ(c.dz).sub(o.c); return o.node.localToWorld(p); };
      flap.forEach((o) => o.node.updateMatrixWorld()); const A = P(flap[0]), B = P(flap[1]), L = A.distanceTo(B), t = L / c.max;
      c.m.visible = f > born(c.s) + 1 && t < 1.5 && !state.whole; if (!c.m.visible) continue;
      const q = c.m.geometry.attributes.position, dir = B.clone().sub(A).normalize(), u = dir.clone().cross(V(0, 0, 1)).normalize(), w = u.clone().cross(dir);
      for (let i = 0; i < q.count; i++) { const h = c.base[i * 3 + 1] + 0.5, e = Math.abs(h - 0.5) * 2;
        const thin = c.w * (1 + 2.2 * e ** 5) * Math.max(0, t < 1 ? lerp(1.3, 0.45, t) * (0.55 + 0.45 * e * e) : (e - (t - 1) * 2) > 0 ? 0.45 * (e - (t - 1) * 2) : 0);
        const p = A.clone().lerp(B, h).addScaledVector(u, c.base[i * 3] * thin).addScaledVector(w, c.base[i * 3 + 2] * thin); p.y -= c.sag * (1 - e * e) * Math.min(1, t * 1.2);
        q.setXYZ(i, p.x, p.y, p.z); }
      q.needsUpdate = true; c.m.geometry.computeVertexNormals(); }
    under.intensity = 130 * span(f, CUT0, HIT) * (1 - span(f, 22, 36));
  });
}
