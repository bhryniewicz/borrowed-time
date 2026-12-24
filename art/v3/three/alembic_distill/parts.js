// Nieruchome części bębna destylacji (z przezroczystością, w skali ekranu: 235 px na jednostkę):
//   frame   – żelazna rama okna z miedzianymi rurami i pulpitem na dwa klawisze w dolnej belce,
//   pawl    – mosiężny pazur, który przeskakuje po kołkach (w grze obracany wokół sworznia),
//   key_take / key_go – klawisze BIERZ / DESTYLUJ.
import * as THREE from 'three';
import { accumulate, toPng } from '/transitions/common.js';
import { at, clamp, fbm3, metal, rivet, shadows, studio } from './kit.js';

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
const DESK_Y = -0.655, KEY_X = 0.336, KEY_W = 0.322, KEY_H = 0.118;  // pulpit klawiszy (połowy wymiarów)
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
  // pulpit wpuszczony w dolną belkę ramy: dwa gniazda na klawisze BIERZ / DESTYLUJ (środek 152 px pod środkiem bębna)
  g.add(at(slab(0.715, 0.176, 0.04, 0.12, 0.018, 'iron', 0.0015), 0, DESK_Y, 1.05));
  g.add(at(band(0.69, 0.151, 0.03, 0.012, 0.012, 0.004, 'brass'), 0, DESK_Y, 1.186));
  for (const s of [-1, 1]) {
    g.add(at(band(KEY_W + 0.004, KEY_H + 0.004, 0.018, 0.012, 0.024, 0.004, 'brass'), s * KEY_X, DESK_Y, 1.186));
    const pit = slab(KEY_W, KEY_H, 0.018, 0.002, 0.001, 'iron');
    pit.material = new THREE.MeshStandardMaterial({ color: 0x08070b, roughness: 1 });
    g.add(at(pit, s * KEY_X, DESK_Y, 1.187));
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

function key(kind) {  // 148 × 52 px
  const g = new THREE.Group(), go = kind === 'key_go';
  g.add(at(slab(KEY_W - 0.007, KEY_H - 0.007, 0.02, 0.05, 0.018, go ? 'brass' : 'iron', 0.0015), 0, 0, 0.99));
  const p = slab(KEY_W - 0.034, KEY_H - 0.034, 0.014, 0.006, 0.003, 'iron', 0.001), c = p.geometry.attributes.color, q = p.geometry.attributes.position;
  const base = new THREE.Color(go ? 0x14301c : 0x1d1c24), hi = new THREE.Color(go ? 0x336a3c : 0x3c3a48);
  for (let i = 0; i < c.count; i++) base.clone().lerp(hi, clamp(fbm3(q.getX(i) * 8, q.getY(i) * 16, 2) * 1.5 - 0.35)).toArray(c.array, i * 3);
  p.material = new THREE.MeshStandardMaterial({ vertexColors: true, roughness: 0.5, metalness: 0.25 });
  g.add(at(p, 0, 0, 1.063));
  for (const s of [-1, 1]) g.add(at(rivet(0.011, go ? 'iron' : 'brass'), s * (KEY_W - 0.024), 0, 1.055));
  return g;
}

export async function make(kind) {
  const D = {
    frame: { w: 380, h: 392, cx: 190, cy: 172, mk: frame }, pawl: { w: 72, h: 40, cx: 52, cy: 20, span: 0.4, mk: pawl },
    key_go: { w: 160, h: 64, mk: () => key('key_go') }, key_take: { w: 160, h: 64, mk: () => key('key_take') },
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
