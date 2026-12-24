// SKAZANIEC: gruby łańcuch wpada w kadr, napina się w poprzek starej ilustracji (wgniata ją i kruszy), środkowe ogniwo
// pęka (HIT), końce łańcucha odskakują, a ilustracja rozpada się na odłamki lecące w kamerę.
import * as THREE from 'three';
import { PAL, rng, envFrom } from '../transitions/common.js';
import { surfaces, smooth, outCubic } from '../transitions/office.js';
import { rig, V, CAM_Z, voronoi, jag, fly, axis, swarm, glow, span, lerp } from './aparat.js';

const TAUT = 9, HIT = 18, C = V(1.5, 0.35, 0);             // punkt pęknięcia (przy postaci)
const PITCH = 2.05, WIRE = 0.4;

export async function make() {
  const R = rig({ exposure: 1.05, keyInt: 3.4, domeInt: 1.5 }), { scene, state } = R, r = rng(4), { std } = surfaces();
  scene.environment = envFrom(R.renderer, 0x08070a, [[0xc9bccb, 5, [-9, 11, 9], 9, 5], [0x6b5a8c, 3, [13, 3, 7], 5, 9],
    [PAL.scab, 3, [3, -12, 7], 12, 5]]);
  scene.environmentIntensity = 0.75;
  const iron = std([0.27, 0.255, 0.27], 0.9, { rust: 0.6, rustCol: [0.22, 0.12, 0.1], bumpScale: 7 });
  const rough = std([0.2, 0.19, 0.22], 0.5, { rust: 0.2, bumpScale: 7, metalness: 0.25 });
  const hotCore = new THREE.MeshStandardMaterial({ color: 0x2c2628, emissive: 0xe0522a, emissiveIntensity: 1, roughness: 0.75, metalness: 0.4,
    flatShading: true });

  // --- ogniwo: stadion z grubego drutu, spawane w połowie boku
  const half = (a0, a1, n) => { const L = 0.66, w = 0.78, p = [];
    for (let i = 0; i <= n; i++) { const t = lerp(a0, a1, i / n) * 4;   // 0..1: prawy łuk, dół/góra, lewy łuk
      const seg = ((t % 4) + 4) % 4;
      if (seg < 1) { const a = -Math.PI / 2 + seg * Math.PI; p.push(V(L + Math.cos(a) * w, Math.sin(a) * w)); }
      else if (seg < 2) p.push(V(L - (seg - 1) * 2 * L, w));
      else if (seg < 3) { const a = Math.PI / 2 + (seg - 2) * Math.PI; p.push(V(-L + Math.cos(a) * w, Math.sin(a) * w)); }
      else p.push(V(-L + (seg - 3) * 2 * L, -w)); }
    return p; };
  const linkGeo = new THREE.TubeGeometry(new THREE.CatmullRomCurve3(half(0, 1, 28).slice(0, -1), true), 72, WIRE, 14, true);
  const weld = new THREE.TorusGeometry(WIRE * 0.98, 0.09, 8, 18); weld.rotateY(Math.PI / 2); weld.translate(0.1, 0.78, 0);
  const mkLink = () => { const g = new THREE.Group();
    for (const q of [linkGeo, weld]) { const m = new THREE.Mesh(q, iron); m.castShadow = m.receiveShadow = true; g.add(m); }
    scene.add(g); return g; };
  // pęknięte ogniwo: dwie połówki z rozżarzonym przełomem
  const mkHalf = (a0, a1) => { const pts = half(a0, a1, 16), cv = new THREE.CatmullRomCurve3(pts), g = new THREE.Group();
    const m = new THREE.Mesh(new THREE.TubeGeometry(cv, 40, WIRE, 14, false), iron); m.castShadow = true; g.add(m);
    for (const e of [0, 1]) { const p = cv.getPoint(e), t = cv.getTangent(e).multiplyScalar(e ? 1 : -1);
      const geo = new THREE.IcosahedronGeometry(WIRE * 0.97, 1), q = geo.attributes.position, rr = rng(9 + e);
      for (let i = 0; i < q.count; i++) q.setY(i, q.getY(i) * (0.2 + rr() * 0.5));
      geo.computeVertexNormals();
      const c = new THREE.Mesh(geo, hotCore); c.position.copy(p); c.quaternion.setFromUnitVectors(V(0, 1, 0), t); g.add(c); }
    g.visible = false; scene.add(g); return g; };

  // --- dwa łańcuchy: gruby po skosie i cieńszy, krzyżujący się za nim
  const chain = (dir, n0, n1, scale, z) => { const d = V(...dir).normalize(), nodes = [];
    for (let i = n0; i <= n1; i++) nodes.push({ i, g: mkLink() });
    nodes.forEach((o) => o.g.scale.setScalar(scale)); return { d, nodes, scale, z, up: V(-d.y, d.x, 0) }; };
  const A = chain([1, 0.2, 0], -7, 6, 1.12, 0.62), B = chain([0.62, -1, 0], -6, 6, 0.72, 0.3);
  const halves = [mkHalf(0.375, 0.875), mkHalf(-0.125, 0.375)];

  // odskok po zerwaniu: punkty z więzami (Verlet), pół klatki na krok
  const SUB = 4;
  function whip(ch, sign, seed) { const q = rng(seed), P = PITCH * ch.scale, list = ch.nodes.filter((o) => o.i * sign > 0)
    .sort((a, b) => Math.abs(a.i) - Math.abs(b.i)), n = list.length + 1;
    const p = [], o = []; const side = q() < 0.5 ? 1 : -1;
    for (let k = 0; k < n; k++) { const x = C.clone().addScaledVector(ch.d, sign * P * (k + 0.5)); x.z = ch.z; p.push(x);
      const free = 1 - k / (n - 1), v = ch.d.clone().multiplyScalar(sign * (6 + 20 * free))
        .addScaledVector(ch.up, side * (5 + 26 * free * free)).add(V(0, 0, 9 + 24 * free));
      o.push(x.clone().addScaledVector(v, -1 / 60 / SUB)); }
    const rec = [p.map((x) => x.clone())], h = 1 / 60 / SUB;
    for (let s = 0; s < 34 * SUB; s++) { for (let k = 0; k < n; k++) { const x = p[k], nx = x.clone().multiplyScalar(2).sub(o[k]);
      nx.y -= 34 * h * h; if (k === n - 1) nx.addScaledVector(ch.d, sign * 30 * h * h * 4); o[k].copy(x); x.copy(nx); }
      for (let it = 0; it < 14; it++) for (let k = 0; k < n - 1; k++) { const d = p[k + 1].clone().sub(p[k]), l = d.length(), e = (l - P) / l / 2;
        if (l > P * 1.0) { p[k].addScaledVector(d, e); p[k + 1].addScaledVector(d, -e); } }
      rec.push(p.map((x) => x.clone())); }
    return { list, rec, sign }; }
  const whips = [[A, -1, 3], [A, 1, 5], [B, -1, 8], [B, 1, 13]].map((a) => whip(...a));

  const setLink = (g, a, b, i, up) => { g.position.copy(a).add(b).multiplyScalar(0.5);
    const x = b.clone().sub(a).normalize(), y = up.clone().addScaledVector(x, -up.dot(x)).normalize(), z = x.clone().cross(y);
    g.quaternion.setFromRotationMatrix(new THREE.Matrix4().makeBasis(x, y, z));
    g.rotateX(i % 2 ? 1.18 : -0.38); };
  function chains(f) {
    for (const [ch, t0, amp] of [[A, 0, 1], [B, 2, 0.8]]) {
      const e = outCubic(span(f, t0, TAUT)), after = f - TAUT, P = PITCH * ch.scale;
      const strain = smooth(span(f, TAUT, HIT));
      const vib = after > 0 ? Math.exp(-after * 0.35) * Math.cos(after * 2.1) * 0.3 + Math.sin(f * 5.1) * 0.05 * strain : 0;
      const pt = (s) => { const u = s / 13;
        const x = C.clone().addScaledVector(ch.d, s * (1 - 0.03 * (1 - e)));
        const w = (1 - e) * (1 - u * u);
        x.addScaledVector(ch.up, -w * 7 * amp * (ch === A ? 1 : -1) + vib * Math.cos(u * 3));
        x.z = ch.z + (1 - e) * (5 + 3 * Math.cos(u * 4 + 1)) - vib * 0.5; return x; };
      for (const o of ch.nodes) { o.g.visible = f < HIT; if (f < HIT) setLink(o.g, pt((o.i - 0.5) * P), pt((o.i + 0.5) * P), o.i, ch.up); }
    }
    if (f < HIT) return;
    const s = Math.min((f - HIT) * SUB, 33.9 * SUB), k = Math.floor(s), u = s - k;
    for (const w of whips) w.list.forEach((o, j) => { const P = (m) => w.rec[k][m].clone().lerp(w.rec[k + 1][m], u);
      const a = P(j), b = P(j + 1); o.g.visible = Math.max(a.z, b.z) < CAM_Z - 1.2;
      setLink(o.g, w.sign > 0 ? a : b, w.sign > 0 ? b : a, o.i, V(0, 1, 0.3)); });
  }

  // --- ilustracja jak płyta: gęste pęknięcia przy ogniwie, duże płaty na brzegach
  const seeds = [[C.x, C.y]];
  for (const [n, rad] of [[7, 1.5], [10, 3.3], [11, 5.8], [12, 9], [8, 12.5]]) for (let i = 0; i < n; i++) {
    const a = (i + r() * 0.75) / n * 6.283, q = rad * (0.82 + r() * 0.36);
    const p = [C.x + Math.cos(a) * q * 1.15, C.y + Math.sin(a) * q * 0.8];
    if (Math.abs(p[0]) < 10 && Math.abs(p[1]) < 5.8) seeds.push(p); }
  const shards = voronoi(seeds).map((c) => { const o = R.piece(jag(c, 0.13), 0.34, rough), d = o.c.clone().sub(C);
    const L = Math.max(0.4, d.length()), k = 1 / (1 + L * 0.13); d.normalize();
    o.fly = { p: o.c.clone(), v: d.multiplyScalar(5 + 13 * r() * k + 5).add(V(0, 3 * r(), 17 + 26 * k + r() * 14)),
      axis: axis(r), w: (2 + r() * 6) * (0.5 + k), g: 16 };
    o.lag = L * 0.42; o.near = Math.exp(-L * 0.35);
    o.tilt = V((r() - 0.5) * 0.16, (r() - 0.5) * 0.16, 0); return o; });

  // --- drobiny: kruszywo, iskry, żelazne odpryski
  const rand = (a, b) => lerp(a, b, r());
  const chips = swarm(scene, new THREE.TetrahedronGeometry(0.17), rough, [...Array(150)].map(() => { const a = r() * 6.283, L = r() ** 0.7 * 7;
    return { born: HIT + L * 0.4, p: V(C.x + Math.cos(a) * L, C.y + Math.sin(a) * L * 0.7, 0.2),
      v: V(Math.cos(a) * rand(3, 16), Math.sin(a) * rand(3, 14) + 3, rand(6, 34)), axis: axis(r), w: rand(6, 26), g: 26,
      s: rand(0.3, 1.5), k: V(rand(0.5, 1.4), rand(0.4, 1.2), rand(0.4, 1)) }; }));
  const dust = swarm(scene, new THREE.TetrahedronGeometry(0.09), rough, [...Array(70)].map(() => { const u = rand(-9, 9), ch = r() < 0.6 ? A : B;
    const p = C.clone().addScaledVector(ch.d, u); p.z = 0.2;
    return { born: TAUT + r() * 8, p, v: V(rand(-4, 4), rand(-1, 6), rand(3, 12)), axis: axis(r), w: 14, g: 30, s: rand(0.3, 1.2) }; }));
  const frag = swarm(scene, new THREE.IcosahedronGeometry(0.2, 0), iron, [...Array(16)].map(() => { const a = r() * 6.283;
    return { born: HIT, p: C.clone().setZ(0.8), v: V(Math.cos(a) * rand(4, 15), Math.sin(a) * rand(4, 12), rand(12, 40)), axis: axis(r),
      w: rand(8, 24), g: 20, s: rand(0.4, 1.3), k: V(1, 0.6, 0.8) }; }));
  const spark = new THREE.MeshBasicMaterial({ color: new THREE.Color(1.0, 0.5, 0.26), toneMapped: false, transparent: true,
    blending: THREE.AdditiveBlending, depthWrite: false });
  const sparks = swarm(scene, new THREE.OctahedronGeometry(0.03, 0), spark, [...Array(90)].map(() => { const a = r() * 6.283, q = rand(5, 30);
    return { born: HIT + r() * 1.5, p: C.clone().setZ(0.9), v: V(Math.cos(a) * q, Math.sin(a) * q, rand(2, 24)), axis: V(0, 1, 0), w: 0,
      g: 30, drag: 2.2, s: rand(0.5, 1.5), along: 0.16, life: rand(0.12, 0.42) }; }), true);
  const flash = glow(scene, 0xffa27a, 9), heat = R.point(0xf07848, 0, 9, [C.x, C.y, 2.2]);

  return R.api((f) => {
    chains(f);
    const crack = smooth(span(f, TAUT + 1, HIT)), tau = (f - HIT) / 60;
    state.whole = crack <= 0; state.oldLit = smooth(span(f, 1, TAUT)) * 0.75 + span(f, HIT, HIT + 5) * 0.25;
    state.newLit = 0.85 * (1 - smooth(span(f, 36, 47)));
    for (const o of shards) {
      if (f < HIT + o.lag) { const p = crack * (0.25 + o.near); o.node.position.copy(o.c);
        o.node.position.z = -0.5 * o.near * crack + Math.sin(f * 5.1 + o.id) * 0.02 * crack;
        o.node.rotation.set(o.tilt.x * p, o.tilt.y * p, 0); }
      else { const q = o.fly; if (!q.q) { q.p.z = -0.5 * o.near; q.q = new THREE.Quaternion().setFromEuler(new THREE.Euler(
        o.tilt.x * (0.25 + o.near), o.tilt.y * (0.25 + o.near), 0)); }
        fly(o.node, q, (f - HIT - o.lag) / 60); }
    }
    halves.forEach((h, i) => { h.visible = f >= HIT; const s = i ? 1 : -1;
      fly(h, { p: C.clone().setZ(A.z), v: A.d.clone().multiplyScalar(s * (i ? 17 : 21)).add(V(0, -s * 9, i ? 25 : 19)), axis: V(0.3, s * 0.6, 0.8 * s).normalize(),
        w: 11, g: 14 }, tau); if (h.position.z > CAM_Z - 1.4) h.visible = false; h.scale.setScalar(A.scale); });
    chips(f); dust(f); frag(f); sparks(f);
    const strain = smooth(span(f, 12, HIT)) * (f < HIT ? 1 : 0), burst = f >= HIT ? Math.exp(-(f - HIT) * 0.3) : 0;
    heat.intensity = strain * 13 + burst * 95; hotCore.emissiveIntensity = 0.04 + 1.5 * Math.exp(-Math.max(0, f - HIT) * 0.17);
    flash.position.set(C.x, C.y, 1.6);
    flash.material.opacity = strain * 0.16 + burst * 0.75; flash.scale.setScalar(3 + burst * 8);
  });
}
