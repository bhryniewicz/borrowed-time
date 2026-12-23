// Nieruchome części bębna destylacji (z przezroczystością, w skali ekranu: 235 px na jednostkę):
//   frame   – żelazna rama okna z miedzianymi rurami i korytkiem na pasek szansy pod spodem,
//   pawl    – mosiężny pazur, który przeskakuje po kołkach (w grze obracany wokół sworznia),
//   console – pulpit wariantu B pod oknem; key_go / key_take – jego dwa klawisze,
//   photo   – zdjęcie bębna na druk „Destyluj dalej”.
import * as THREE from 'three';
import { accumulate, toPng } from '/transitions/common.js';
import { STEP, at, clamp, fbm3, metal, paint, rivet, shadows, stone, studio } from './kit.js';
import { build } from './drum.js';

const PX = 235;
function octo(w, h, c, P = THREE.Shape) {
  const s = new P();
  s.moveTo(-w + c, -h); s.lineTo(w - c, -h); s.lineTo(w, -h + c); s.lineTo(w, h - c);
  s.lineTo(w - c, h); s.lineTo(-w + c, h); s.lineTo(-w, h - c); s.lineTo(-w, -h + c); s.closePath();
  return s;
}
function slab(w, h, c, depth, bevel, kind, hammer = 0) {
  const g = new THREE.ExtrudeGeometry(octo(w - bevel, h - bevel, c), { depth, bevelThickness: bevel, bevelSize: bevel, bevelSegments: 5, curveSegments: 1 });
  return metal(g, kind, hammer);
}
function band(w, h, c, t, depth, bevel, kind) {
  const s = octo(w + t, h + t, c + t * 0.6);
  s.holes.push(octo(w, h, c, THREE.Path));
  return metal(new THREE.ExtrudeGeometry(s, { depth, bevelThickness: bevel, bevelSize: bevel, bevelOffset: -bevel, bevelSegments: 5, curveSegments: 1 }), kind, 0);
}
/** Rura po punktach z kołnierzami na końcach i przy zgięciach. */
function pipe(pts, r, kind = 'copper') {
  const g = new THREE.Group(), path = new THREE.CurvePath(), v = pts.map((p) => new THREE.Vector3(...p)), bend = 0.05;
  let a = v[0];
  for (let i = 1; i < v.length; i++) {
    const last = i === v.length - 1, d = v[i].clone().sub(v[i - 1]).normalize();
    const e = last ? v[i] : v[i].clone().addScaledVector(d, -bend);
    path.add(new THREE.LineCurve3(a, e));
    if (!last) {
      const d2 = v[i + 1].clone().sub(v[i]).normalize(), q = v[i].clone().addScaledVector(d2, bend);
      path.add(new THREE.QuadraticBezierCurve3(e, v[i], q));
      a = q;
    }
  }
  g.add(metal(new THREE.TubeGeometry(path, 160, r, 20), kind, 0.0012));
  const flange = (p, dir, k = 'brass') => {
    const f = metal(new THREE.CylinderGeometry(r * 1.38, r * 1.38, 0.022, 24), k, 0);
    f.quaternion.setFromUnitVectors(new THREE.Vector3(0, 1, 0), dir);
    f.position.copy(p);
    g.add(f);
  };
  for (let i = 1; i < v.length; i++) {
    const d = v[i].clone().sub(v[i - 1]).normalize(), l = v[i].distanceTo(v[i - 1]);
    if (l > 0.16) for (const s of [0.07, l - 0.07]) flange(v[i - 1].clone().addScaledVector(d, s), d);
    if (l > 0.7) flange(v[i - 1].clone().addScaledVector(d, l / 2), d);
  }
  return g;
}

const OW = 0.555, OH = 0.615;
function frame() {
  const g = new THREE.Group(), t = 0.075;
  g.add(at(band(OW, OH, 0.08, t, 0.12, 0.018, 'iron'), 0, 0, 1.0));
  g.add(at(band(OW - 0.003, OH - 0.003, 0.08, 0.03, 0.04, 0.012, 'brass'), 0, 0, 1.125));
  const w = OW + t * 0.6, h = OH + t * 0.6, z = 1.137;
  for (let i = -3; i <= 3; i++) for (const s of [-1, 1]) g.add(at(rivet(0.012, 'brass'), i * 0.14, s * h, z));
  for (let i = -3; i <= 3; i++) for (const s of [-1, 1]) g.add(at(rivet(0.012, 'brass'), s * w, i * 0.15, z));
  for (const s of [-1, 1]) {  // miedziane rury wzdłuż boków, wpuszczone w ramę u góry i u dołu
    const x = s * (OW + t + 0.036);
    g.add(pipe([[x - s * 0.06, 0.55, 0.98], [x - s * 0.02, 0.55, 1.1], [x, 0.50, 1.1], [x, -0.50, 1.1], [x - s * 0.02, -0.55, 1.1], [x - s * 0.06, -0.55, 0.98]], 0.03));
    for (const y of [0.28, -0.28]) g.add(at(metal(new THREE.BoxGeometry(0.1, 0.045, 0.04), 'iron', 0), x - s * 0.025, y, 1.13), at(rivet(0.012, 'iron'), x - s * 0.055, y, 1.152));
  }
  const tip = new THREE.Shape();  // grot wskazujący linię, z lewej (z prawej – zapadka)
  tip.moveTo(-0.07, 0); tip.lineTo(0.045, 0.045); tip.lineTo(0.024, 0); tip.lineTo(0.045, -0.045); tip.closePath();
  const a = metal(new THREE.ExtrudeGeometry(tip, { depth: 0.026, bevelThickness: 0.012, bevelSize: 0.01, bevelSegments: 3 }), 'brass', 0);
  a.rotation.y = Math.PI;
  g.add(at(a, -(OW + 0.03), 0, 1.2));
  // korytko paska szansy: 300 × 12 px światła, środek 0,79 jednostki pod środkiem bębna
  const y = -0.79;
  g.add(at(band(0.64, 0.028, 0.004, 0.03, 0.05, 0.008, 'iron'), 0, y, 1.0));
  g.add(at(band(0.64, 0.028, 0.004, 0.01, 0.02, 0.003, 'brass'), 0, y, 1.045));
  for (const s of [-1, 1]) {
    g.add(at(slab(0.035, 0.06, 0.02, 0.05, 0.01, 'iron'), s * 0.695, y, 1.0), at(rivet(0.014, 'brass'), s * 0.697, y, 1.062));
    g.add(at(metal(new THREE.CylinderGeometry(0.016, 0.016, 0.11, 16), 'copper', 0), s * 0.5, y + 0.07, 1.02));
  }
  return g;
}

function pawl() {
  const s = new THREE.Shape(), g = new THREE.Group();
  s.moveTo(-0.17, 0); s.quadraticCurveTo(-0.1, 0.034, -0.03, 0.042); s.absarc(0, 0, 0.05, Math.PI * 0.6, -Math.PI * 0.6, true);
  s.quadraticCurveTo(-0.1, -0.034, -0.17, 0);
  g.add(metal(new THREE.ExtrudeGeometry(s, { depth: 0.04, bevelThickness: 0.014, bevelSize: 0.011, bevelSegments: 5, curveSegments: 20 }), 'brass', 0.001));
  g.add(at(metal(new THREE.TorusGeometry(0.032, 0.009, 12, 30), 'iron', 0), 0, 0, 0.055), at(rivet(0.024, 'iron'), 0, 0, 0.052));
  g.position.z = 1.18;
  return g;
}

function desk() {  // 324 × 126 px: kamienna płyta w żelaznej ramie, dwa gniazda klawiszy
  const g = new THREE.Group(), W = 0.68, H = 0.26;
  g.add(at(stone(W * 2, H * 2, 0.1, 5, { r: 0.012, chip: 0.012 }), 0, 0, 0.93));
  g.add(at(band(W - 0.03, H - 0.03, 0.03, 0.03, 0.05, 0.012, 'iron'), 0, 0, 0.98));
  for (const s of [-1, 1]) {
    const y = s * 0.114;
    g.add(at(band(0.616, 0.092, 0.018, 0.016, 0.03, 0.004, 'brass'), 0, y, 0.985));
    g.add(at(slab(0.618, 0.094, 0.018, 0.004, 0.001, 'iron'), 0, y, 0.978));
    for (const k of [-1, 1]) g.add(at(rivet(0.012, 'brass'), k * (W - 0.015), s * (H - 0.015), 1.04));
  }
  return g;
}

function key(kind) {  // 286 × 42 px
  const g = new THREE.Group(), go = kind === 'key_go';
  g.add(at(slab(0.609, 0.087, 0.02, 0.05, 0.018, go ? 'brass' : 'iron', 0.0015), 0, 0, 0.99));
  const p = slab(0.578, 0.062, 0.014, 0.006, 0.003, 'iron', 0.001), c = p.geometry.attributes.color, q = p.geometry.attributes.position;
  const base = new THREE.Color(go ? 0x14301c : 0x1d1c24), hi = new THREE.Color(go ? 0x336a3c : 0x3c3a48);
  for (let i = 0; i < c.count; i++) base.clone().lerp(hi, clamp(fbm3(q.getX(i) * 8, q.getY(i) * 16, 2) * 1.5 - 0.35)).toArray(c.array, i * 3);
  p.material = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.5, metalness: 0.25 });
  g.add(at(p, 0, 0, 1.063));
  for (const s of [-1, 1]) g.add(at(rivet(0.011, go ? 'iron' : 'brass'), s * 0.592, 0, 1.055));
  return g;
}

/** Bęben w piwnicy, od dołu i z boku, z naklejonymi znakami. */
async function photo() {
  const r0 = studio(756, 630, 300, { map: 2048, span: 1.8 }), { r, scene } = r0;
  const kinds = [false, true, false, false, true, false, false, false], drum = build(kinds);
  const load = (u) => new THREE.TextureLoader().loadAsync(u);
  const tex = { true: await load('/sym/win.png'), false: await load('/sym/lose.png') };
  for (const k in tex) { tex[k].magFilter = THREE.NearestFilter; tex[k].colorSpace = THREE.SRGBColorSpace; }
  kinds.forEach((k, i) => {
    const m = new THREE.Mesh(new THREE.PlaneGeometry(0.62, 0.62), new THREE.MeshStandardMaterial({ map: tex[k], transparent: true, alphaTest: 0.5, roughness: 0.7 }));
    const a = new THREE.Group(); m.position.z = 1.006; a.add(m); a.rotation.x = -i * STEP; drum.add(a);
  });
  drum.rotation.x = 0.16;
  const g = new THREE.Group(); g.add(drum);
  for (const s of [-1, 1]) {
    for (let i = 0; i < 9; i++) g.add(at(stone(0.3 - (i % 2) * 0.03, 0.32, 0.5, 3 + i + s * 9, { res: 0.02 }), s * 0.98, -1.5 + i * 0.33, 0.1));
    g.add(at(metal(new THREE.CylinderGeometry(0.2, 0.22, 0.14, 8).rotateZ(Math.PI / 2), 'iron', 0.002), s * 0.72, 0, 0));
  }
  scene.add(shadows(g));
  scene.fog = new THREE.Fog(0x07100b, 4.2, 7.2);
  scene.background = new THREE.Color(0x07100b);
  const lamp = new THREE.PointLight(0x7dff8c, 5, 0, 2), top = new THREE.SpotLight(0xffe6d8, 60, 0, 0.5, 0.7, 2);
  top.castShadow = true; top.shadow.mapSize.set(2048, 2048); top.shadow.bias = -0.0005; top.shadow.normalBias = 0.01;
  scene.add(lamp, top, top.target);
  scene.environmentIntensity = 0.6;
  scene.children.filter((o) => o.isDirectionalLight).forEach((o) => { o.visible = false; });
  const cam = new THREE.PerspectiveCamera(33, 756 / 630, 0.1, 20);
  const shot = (i, n) => {
    const u = (i * 0.618) % 1, v = i / n;
    cam.position.set(1.05, -0.35, 3.75); cam.lookAt(0.05, 0.02, 0.3);
    cam.setViewOffset(756, 630, u - 0.5, v - 0.5, 756, 630);
    top.position.set(-1.9 + u * 0.5, 3.0 + v * 0.4, 3.0); top.target.position.set(0, 0.05, 0.8);
    lamp.position.set(0.9 + v * 0.3, -1.7 + u * 0.3, 2.2);
    r.render(scene, cam);
  };
  return { r, shot };
}

export async function make(kind) {
  if (kind === 'photo') {
    const { r, shot } = await photo();
    return { frames: 1, render: (i, n) => ({ photo: toPng(accumulate(r, n || 64, shot), (R, G, B) => [R, G, B]) }) };
  }
  const D = {
    frame: { w: 380, h: 392, cx: 190, cy: 172, mk: frame }, pawl: { w: 72, h: 40, cx: 52, cy: 20, span: 0.4, mk: pawl },
    console: { w: 336, h: 136, mk: desk }, key_go: { w: 300, h: 56, mk: () => key('key_go') }, key_take: { w: 300, h: 56, mk: () => key('key_take') },
  }[kind];
  const { r, scene, shot } = studio(D.w, D.h, PX, { span: 1.1, map: 2048, ...D });
  scene.add(shadows(D.mk()));
  return {
    frames: 1,
    render(i, n) {
      const acc = accumulate(r, n || 96, shot);  // kolor premultiplied + osobna maska krycia
      return { [kind]: toPng(acc, (R, G, B) => [R, G, B]), [`${kind}_a`]: toPng(acc, (R, G, B, A) => [A, A, A]) };
    },
  };
}
