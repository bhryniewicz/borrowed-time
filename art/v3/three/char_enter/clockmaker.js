// ZEGARMISTRZ: koperta zegarka nadlatuje od kamery i osiada na kadrze, przysłona ze stalowych listków zamyka się obrotem
// (HIT – zatrzask, wskazówki stają na XII), koła zębate przeskakują o ząb, przysłona otwiera się, a zegarek mija kamerę.
import * as THREE from 'three';
import { PAL, rng, envFrom } from '../transitions/common.js';
import { canvas, ctex, surfaces, smooth, outCubic } from '../transitions/office.js';
import { rig, V, CAM_Z, axis, swarm, span, lerp } from './aparat.js';

const HIT = 20, OPEN = 27, C = V(1.7, 0, 0), BLADES = 10;

export async function make() {
  const R = rig({ exposure: 1.35, keyInt: 3.6, domeInt: 1.9 }), { scene, state } = R, r = rng(31), { std } = surfaces();
  const font = new FontFace('Grenze', 'url(/game/assets/fonts/GrenzeGotisch-Variable.ttf)', { weight: '100 900' });
  document.fonts.add(await font.load());
  scene.environment = envFrom(R.renderer, 0x07080a, [[0xccc4cc, 5, [-9, 11, 9], 9, 5], [PAL.grace, 2.6, [13, 2, 7], 4, 9],
    [0x6b5a8c, 2, [0, -12, 7], 12, 4]]);
  scene.environmentIntensity = 0.85;
  const steel = std([0.2, 0.2, 0.235], 0.16, { rust: 0.2, rustCol: [0.16, 0.13, 0.11], bumpScale: 3, metalness: 0.75 });
  const brass = std([0.33, 0.255, 0.17], 0.35, { rust: 0.6, rustCol: [0.1, 0.13, 0.1], bumpScale: 4, metalness: 0.75 });
  const dark = std([0.13, 0.13, 0.155], 0.35, { rust: 0.25, bumpScale: 5 });
  const bevel = (s, d, bv = 0.05, seg = 24) => { const g = new THREE.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: bv,
    bevelThickness: bv, bevelSegments: 2, curveSegments: seg }); g.translate(0, 0, -d / 2); return g; };
  const add = (g, geo, m, x = 0, y = 0, z = 0) => { const q = new THREE.Mesh(geo, m); q.position.set(x, y, z); q.castShadow = q.receiveShadow = true;
    g.add(q); return q; };
  const gearShape = (rad, n, h, spokes, inner = 0) => { const s = new THREE.Shape(), d = 6.283 / n;
    for (let i = 0; i < n; i++) for (const [k, q] of [[0, rad], [0.18, rad], [0.3, rad + h], [0.55, rad + h], [0.67, rad]]) {
      const t = (i + k) * d, x = Math.cos(t) * q, y = Math.sin(t) * q; if (!i && !k) s.moveTo(x, y); else s.lineTo(x, y); }
    s.closePath();
    if (inner) { const p = new THREE.Path(); p.absarc(0, 0, inner, 0, Math.PI * 2, true); s.holes.push(p); return s; }
    const a = rad * 0.26, b = rad * 0.8, gap = 0.13 + 0.12 / rad;
    for (let i = 0; i < spokes; i++) { const t0 = i / spokes * 6.283 + gap, t1 = (i + 1) / spokes * 6.283 - gap, p = new THREE.Path();
      p.absarc(0, 0, b, t0, t1, false); p.absarc(0, 0, a, t1 - gap, t0 + gap, true); p.closePath(); s.holes.push(p); }
    return s; };
  const gear = (rad, n, th, m, spokes = 5) => { const g = new THREE.Group(); add(g, bevel(gearShape(rad, n, Math.min(0.32, rad * 0.16), spokes), th, 0.04, 10), m);
    add(g, new THREE.CylinderGeometry(rad * 0.13, rad * 0.16, th + 0.35, 20), steel).rotation.x = Math.PI / 2; return g; };

  // --- przysłona: listki z krzywą krawędzią, każdy minimalnie skręcony (cykliczna zakładka)
  const iris = new THREE.Group(); iris.position.copy(C); scene.add(iris);
  const bs = new THREE.Shape(); bs.moveTo(-1.2, 0.03); bs.quadraticCurveTo(6, -1.5, 14.5, -0.9); bs.lineTo(14.5, 13); bs.lineTo(-1.2, 7); bs.closePath();
  const bg = bevel(bs, 0.07, 0.035), leaves = [...Array(BLADES)].map((_, i) => { const h = new THREE.Group(); h.rotation.z = i / BLADES * 6.283;
    const m = add(h, bg, i % 2 ? steel : dark);
    for (const [x, y] of [[3.0, 0.1], [4.6, 0.02], [6.4, 0.1], [8.4, 0.3]])
      add(m, new THREE.CylinderGeometry(0.1, 0.12, 0.14, 12), brass, x, y, 0.08).rotation.x = Math.PI / 2;
    m.rotation.y = -0.05; iris.add(h); return m; });
  const hub = new THREE.Group(); iris.add(hub); add(hub, bevel(gearShape(0.95, 20, 0.17, 5), 0.16, 0.03), brass, 0, 0, 0.32);
  add(hub, new THREE.CylinderGeometry(0.22, 0.3, 0.6, 20), steel, 0, 0, 0.4).rotation.x = Math.PI / 2;

  // --- zegarek: zębata obręcz, pierścień z cyframi, wskazówki
  const w = new THREE.Group(); scene.add(w);
  const ringT = ctex(canvas(2048, 2048, (x, W) => { const c = W / 2, k = c / 5.05; x.fillStyle = '#6b5c50'; x.fillRect(0, 0, W, W); const q = rng(4);
    for (let i = 0; i < 260; i++) { const a = q() * 6.283, d = (3.4 + q() * 1.7) * k, s = 20 + q() * 110, X = c + Math.cos(a) * d, Y = c + Math.sin(a) * d;
      const g = x.createRadialGradient(X, Y, 0, X, Y, s);
      g.addColorStop(0, `rgba(${q() < 0.5 ? '28,20,18' : '96,84,72'},${q() * 0.3})`); g.addColorStop(1, 'rgba(28,20,18,0)'); x.fillStyle = g; x.fillRect(0, 0, W, W); }
    x.strokeStyle = x.fillStyle = '#141114'; for (const d of [3.62, 4.72, 4.95]) { x.lineWidth = 6; x.beginPath(); x.arc(c, c, d * k, 0, 7); x.stroke(); }
    for (let i = 0; i < 60; i++) { x.save(); x.translate(c, c); x.rotate(i / 60 * 6.283); x.fillRect(i % 5 ? -3 : -8, -4.95 * k, i % 5 ? 6 : 16, 0.23 * k); x.restore(); }
    x.textAlign = 'center'; x.textBaseline = 'middle'; x.font = '700 190px Grenze';
    ['XII', 'I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X', 'XI'].forEach((s, i) => { x.save(); x.translate(c, c); x.rotate(i / 12 * 6.283);
      x.scale(0.82, 1); x.fillText(s, 0, -4.17 * k); x.restore(); }); }));
  const rs = new THREE.Shape(); rs.absarc(0, 0, 5.0, 0, Math.PI * 2, false); const rh = new THREE.Path(); rh.absarc(0, 0, 3.5, 0, Math.PI * 2, true); rs.holes.push(rh);
  const rg = new THREE.ShapeGeometry(rs, 96), uv = rg.attributes.uv, rp = rg.attributes.position;
  for (let i = 0; i < uv.count; i++) uv.setXY(i, rp.getX(i) / 10.1 + 0.5, rp.getY(i) / 10.1 + 0.5);
  add(w, rg, new THREE.MeshStandardMaterial({ map: ringT, color: 0xb8aea4, roughness: 0.75, side: THREE.DoubleSide }), 0, 0, 0.2);
  add(w, new THREE.TorusGeometry(3.48, 0.13, 12, 90), brass, 0, 0, 0.2);
  const lathe = new THREE.LatheGeometry([[5.0, -0.5], [4.98, 0.3], [5.12, 0.52], [5.4, 0.6], [5.75, 0.45], [5.95, 0.1], [5.95, -0.35], [5.7, -0.55],
    [5.0, -0.5]].reverse().map((p) => new THREE.Vector2(...p)), 110); lathe.rotateX(Math.PI / 2);
  add(w, lathe, brass); const rim = add(w, bevel(gearShape(5.9, 72, 0.3, 0, 5.6), 0.3, 0.04), steel, 0, 0, -0.35);
  const hands = new THREE.Group(); hands.position.z = 0.75; w.add(hands);
  const hand = (L, wd, m) => { const s = new THREE.Shape(); s.moveTo(-wd * 0.35, -L * 0.2); s.lineTo(wd * 0.35, -L * 0.2); s.lineTo(wd * 0.3, L * 0.5);
    s.quadraticCurveTo(wd * 1.8, L * 0.66, wd * 0.28, L * 0.78); s.lineTo(0, L); s.lineTo(-wd * 0.28, L * 0.78);
    s.quadraticCurveTo(-wd * 1.8, L * 0.66, -wd * 0.3, L * 0.5); s.closePath();
    const h = new THREE.Path(); h.absellipse(0, L * 0.655, wd * 0.5, wd * 0.62, 0, 7); s.holes.push(h);
    const g = new THREE.Group(); add(g, bevel(s, 0.07, 0.03), m); hands.add(g); return g; };
  const hH = hand(2.75, 0.34, dark), hM = hand(4.1, 0.26, dark); hM.position.z = 0.16;
  add(hands, new THREE.CylinderGeometry(0.2, 0.26, 0.5, 20), brass).rotation.x = Math.PI / 2;
  // koła w rogach kadru
  const gears = [[-6.4, 3.1, 0.75, 2.5, 26, brass, 5], [-8.6, -0.6, 0.45, 1.75, 18, dark, 4], [-5.7, -3.6, 0.8, 2.1, 22, dark, 5],
    [8.9, 4.0, 0.6, 1.9, 20, dark, 5], [8.8, -3.7, 0.7, 2.3, 24, brass, 6]].map(([x, y, z, q, n, m, sp]) => { const g = gear(q, n, 0.3, m, sp); scene.add(g);
    return { g, p: V(x, y, z + 0.75), n, d: V(x, y).normalize(), s: x * y > 0 ? 1 : -1, at: r() * 3 }; });

  const sparkM = new THREE.MeshBasicMaterial({ color: new THREE.Color(0.75, 0.62, 0.42), toneMapped: false, transparent: true,
    blending: THREE.AdditiveBlending, depthWrite: false });
  const sparks = swarm(scene, new THREE.OctahedronGeometry(0.03, 0), sparkM, [...Array(46)].map(() => { const a = r() * 6.283, v = 6 + r() * 15;
    return { born: HIT + r(), p: C.clone().add(V(Math.cos(a) * 0.9, Math.sin(a) * 0.9, 0.7)), v: V(Math.cos(a) * v, Math.sin(a) * v, 3 + r() * 9),
      axis: V(0, 1, 0), w: 0, g: 26, drag: 2.4, s: 0.5 + r(), along: 0.12, life: 0.1 + r() * 0.2 }; }), true);
  const screws = swarm(scene, new THREE.CylinderGeometry(0.09, 0.09, 0.07, 10), brass, [...Array(34)].map(() => { const a = r() * 6.283;
    return { born: OPEN + r() * 3, p: C.clone().add(V(Math.cos(a) * 5 * r(), Math.sin(a) * 4 * r(), 0.8)),
      v: V(Math.cos(a) * 12 * r(), Math.sin(a) * 10 * r() + 4, 10 + r() * 30), axis: axis(r), w: 14 * r(), g: 24, s: 0.7 + r() }; }));
  const green = R.point(PAL.grace, 0, 18, [C.x, C.y, 3]);

  // przeskok zapadki: kąt rośnie skokami z krótkim odbiciem
  const tick = (f, per) => { const k = Math.floor(f / per), u = f / per - k;
    return k + (u < 0.45 ? outCubic(u / 0.45) * 1.12 : lerp(1.12, 1, Math.min(1, (u - 0.45) / 0.25))); };
  return R.api((f) => {
    const cl = span(f, 5, HIT), op = span(f, OPEN, 44), shut = Math.pow(cl, 1.45), go = Math.pow(op, 1.55), closing = f < HIT;
    state.whole = f < HIT + 2; state.oldLit = smooth(span(f, 0, 7)); state.newLit = 0.95 * (1 - smooth(span(f, 36, 47)));
    // listki: odsunięcie krawędzi od środka i obrót całości
    const d = closing ? (1 - shut) * 10.5 : go * 13.5;
    leaves.forEach((m) => { m.position.set(-d * 0.45, d, 0); m.rotation.z = closing ? (1 - shut) * 0.5 : go * 0.55; });
    iris.rotation.z = closing ? (1 - shut) * 1.15 : -go * 1.5; iris.position.z = 0.25 + go * 3.2; iris.visible = f > 4 && op < 1;
    hub.visible = f > HIT - 5 && op < 0.6; hub.position.z = lerp(9, 0, outCubic(span(f, HIT - 5, HIT))) + go * 26; hub.rotation.z = -tick(f, 3) * 0.314;
    // zegarek: od kamery na kadr; po zatrzasku mija kamerę
    const a = outCubic(span(f, 1, HIT - 4)), z = lerp(12.2, 0.9, a) + Math.pow(op, 1.7) * 15; w.visible = f > 1 && z < CAM_Z - 0.6;
    w.position.set(C.x * Math.min(1, a * 1.1), lerp(0.6, 0, a), z); w.rotation.set(lerp(0.55, 0, a), lerp(-0.5, 0, a), lerp(0.9, 0, a) - go * 0.8);
    rim.rotation.z = tick(f, 3) * 0.0873;
    const back = 1 - span(f, 3, HIT) ** 1.6; hM.rotation.z = closing ? -back * 7.5 : -go * 5; hH.rotation.z = closing ? -back * 2.2 : -go * 1.4;
    for (const g of gears) { const e = outCubic(span(f, 4 + g.at, HIT - 3 + g.at)), q = Math.pow(span(f, OPEN - 1 + g.at, 43), 1.8);
      g.g.visible = f > 4; g.g.position.copy(g.p).addScaledVector(g.d, (1 - e) * 7 + q * 9); g.g.position.z += (1 - e) * 5 + q * 6;
      g.g.rotation.z = g.s * tick(f, 3) * 6.283 / g.n + g.s * ((1 - e) * 2 + q * 2.4); }
    sparks(f); screws(f);
    green.intensity = 26 * smooth(span(f, 10, HIT)) * (1 - op) + (f >= HIT ? 60 * Math.exp(-(f - HIT) * 0.35) : 0);
  });
}
