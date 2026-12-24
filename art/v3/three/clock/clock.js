// ZEGAR TERMINU: kieszonkowy zegarek Zegarmistrza zamiast klepsydry (makieta 24.12.2026). Aparat równoległy na wprost,
// 10 px gry = 1, kadr 160×160 px ze środkiem w (0, 0); tarcza ma środek w (0, CY). Każda warstwa osobno, w tym samym
// kadrze – gra składa je w scripts/ui/j4/clock_niche.gd, a cień koperty na tarczy jest już policzony.
// Mechanizm: 48 klatek = 8 tyknięć po pół zęba; koła 20 / 12 / 8 zębów mają symetrię co 4 zęby, więc pętla się domyka,
// a puszczona wstecz jest cofaniem czasu.
import * as THREE from 'three';
import { envFrom, rng, fbm, accumulate, makeRenderer } from '../transitions/common.js';
import { surfaces, canvas, ctex } from './kit.js';

export const SIZE = 160,
  SS = 4,
  CY = -0.4,
  FRAMES = 48,
  TICKS = 8;
export const LAYERS = [
  'back',
  'case',
  'dial_a_full',
  'dial_a_spent',
  'dial_a_alarm',
  'dial_b_full',
  'dial_b_spent',
  'dial_b_alarm',
  'hand_a',
  'hand_b',
  'move',
];
const R = 4.72,
  HOLE = 3.15,
  TAU = Math.PI * 2,
  RED = 0.1; // promień tarczy, otwór na mechanizm, czerwone pole

/** Tarcza na płótnie: `kind` full – kość, spent – wypalona, alarm – czerwona emalia. `ring` = wariant B. */
function face(kind, ring) {
  const S = 1024,
    c = S / 2,
    k = S / 2 / R,
    r = rng(11),
    a = fbm(256, 5, 6, 6),
    b = fbm(256, 8, 20, 4);
  const base = { full: [206, 180, 169], spent: [50, 47, 60], alarm: [170, 9, 14] }[kind];
  const ink = { full: '#1b1a1d', spent: '#747084', alarm: '#25080b' }[kind];
  return ctex(
    canvas(S, S, (x) => {
      const im = x.createImageData(S, S);
      for (let i = 0; i < S * S; i++) {
        const px = i % S,
          py = Math.floor(i / S),
          j = (py >> 2) * 256 + (px >> 2);
        const d = Math.hypot(px - c, py - c) / c,
          m = 0.74 + a[j] * 0.52 - Math.max(0, b[j] - 0.56) * 1.3 - Math.max(0, d - 0.8) * 0.9;
        for (let q = 0; q < 3; q++) im.data[i * 4 + q] = base[q] * m;
        im.data[i * 4 + 3] = 255;
      }
      x.putImageData(im, 0, 0);
      x.translate(c, c);
      const out = R * 0.97 * k,
        wide = (ring ? 0.62 : 0.8) * k;
      if (kind === 'full') {
        // ostatnie 10% terminu: czerwone pole przy XII
        x.beginPath();
        x.arc(0, 0, out, -TAU / 4 - RED * TAU, -TAU / 4);
        x.arc(0, 0, out - wide, -TAU / 4, -TAU / 4 - RED * TAU, true);
        x.closePath();
        x.fillStyle = '#a51518';
        x.fill();
      }
      x.strokeStyle = x.fillStyle = ink;
      x.lineWidth = 0.09 * k;
      x.beginPath();
      x.arc(0, 0, out - wide, 0, TAU);
      x.stroke();
      if (ring) {
        x.beginPath();
        x.arc(0, 0, (HOLE + 0.12) * k, 0, TAU);
        x.lineWidth = 0.2 * k;
        x.stroke();
      }
      for (let i = 0; i < 12; i++) {
        // pałki jak rzymskie cyfry na wielkiej tarczy Zegarmistrza
        const bars = { 0: 2, 3: 3, 6: 2, 9: 2 }[i] || 1,
          main = i % 3 === 0;
        x.save();
        x.rotate((i / 12) * TAU);
        const w = (main ? 0.25 : 0.24) * k,
          h = (ring ? (main ? 1.05 : 0.7) : main ? 1.45 : 0.95) * k,
          g = 0.42 * k;
        for (let j = 0; j < bars; j++) {
          const bx = (j - (bars - 1) / 2) * g;
          x.beginPath();
          x.moveTo(bx - w * 0.62, -out + 3);
          x.lineTo(bx + w * 0.62, -out + 3);
          x.lineTo(bx + w * 0.4, -out + h);
          x.lineTo(bx - w * 0.4, -out + h);
          x.fill();
        }
        x.restore();
      }
      x.globalAlpha = kind === 'spent' ? 0.35 : 0.5;
      x.lineWidth = 2.4; // pęknięcia emalii
      for (let i = 0; i < 5; i++) {
        let t = r() * TAU,
          d = out;
        x.beginPath();
        x.moveTo(Math.cos(t) * d, Math.sin(t) * d);
        for (let s = 0; s < 6; s++) {
          d -= (0.2 + r() * 0.4) * k;
          t += (r() - 0.5) * 0.22;
          x.lineTo(Math.cos(t) * d, Math.sin(t) * d);
        }
        x.stroke();
      }
    }),
  );
}

function gearShape(n, m, spokes, hub) {
  const ro = (m * n) / 2 + m * 0.75,
    ri = (m * n) / 2 - m * 0.85,
    s = new THREE.Shape(),
    st = TAU / n;
  for (let i = 0; i < n; i++)
    for (const [o, q] of [
      [-0.3, ri],
      [-0.16, ro],
      [0.16, ro],
      [0.3, ri],
    ]) {
      const a = (i + o) * st,
        p = [Math.cos(a) * q, Math.sin(a) * q];
      if (i || o !== -0.3) s.lineTo(...p);
      else s.moveTo(...p);
    }
  s.closePath();
  const rim = ri - m * 1.15,
    pad = (0.09 / rim) * 1.6;
  if (rim - hub > 0.25)
    for (let i = 0; i < spokes; i++) {
      const h = new THREE.Path(),
        a0 = ((i + 0.0) / spokes) * TAU,
        a1 = a0 + TAU / spokes;
      h.absarc(0, 0, rim, a0 + pad, a1 - pad, false);
      h.absarc(0, 0, hub, a1 - (pad * rim) / hub, a0 + (pad * rim) / hub, true);
      h.closePath();
      s.holes.push(h);
    }
  return s;
}

export function make() {
  const renderer = makeRenderer(SIZE * SS, SIZE * SS);
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFShadowMap;
  renderer.toneMappingExposure = 1.1;
  const scene = new THREE.Scene(),
    cam = new THREE.OrthographicCamera(-8, 8, 8, -8, 0.1, 80);
  cam.position.z = 30;
  scene.environment = envFrom(renderer, 0x0d0b12, [
    [0xffeee4, 6, [-7, 9, 8], 6, 4],
    [0xef4a3a, 2.2, [11, -5, 5], 5, 8],
    [0x8f86a8, 3, [8, 9, 5], 6, 4],
  ]);
  scene.environmentIntensity = 0.65;
  const lamp = (c, i) => {
    const l = new THREE.DirectionalLight(c, i);
    l.castShadow = true;
    l.shadow.mapSize.set(2048, 2048);
    const s = l.shadow.camera;
    s.left = s.bottom = -9;
    s.right = s.top = 9;
    s.near = 1;
    s.far = 70;
    l.shadow.bias = -0.0006;
    l.shadow.normalBias = 0.02;
    scene.add(l, l.target);
    return l;
  };
  const key = lamp(0xfff0e6, 3.2),
    dome = lamp(0xb4a8c8, 1.7);
  const { std } = surfaces(),
    ghost = new THREE.MeshBasicMaterial({ colorWrite: false, depthWrite: false });
  const G = Object.fromEntries(
    ['back', 'case', 'dial', 'hand_a', 'hand_b', 'move'].map((n) => {
      const g = new THREE.Group();
      scene.add(g);
      g.position.y = CY;
      return [n, g];
    }),
  );
  const put = (g, geo, mat, x = 0, y = 0, z = 0) => {
    const m = new THREE.Mesh(geo, mat);
    m.position.set(x, y, z);
    m.castShadow = m.receiveShadow = true;
    m.userData.mat = mat;
    g.add(m);
    return m;
  };
  const ext = (s, d, b = 0.05) =>
    new THREE.ExtrudeGeometry(s, {
      depth: d,
      bevelThickness: b,
      bevelSize: b,
      bevelOffset: -b,
      bevelSegments: 3,
      curveSegments: 72,
    });
  const lathe = (p) => {
    const g = new THREE.LatheGeometry(p.map((q) => new THREE.Vector2(...q)).reverse(), 128);
    g.rotateX(Math.PI / 2);
    return g;
  };
  const iron = std([0.3, 0.29, 0.37], [3, 1], { rust: 0.45, rustCol: [0.2, 0.09, 0.1] });
  const dark = std([0.15, 0.145, 0.185], [2, 1], { rust: 0.2 });
  const stone = std([0.15, 0.155, 0.225], 0.3, { rust: 0, metalness: 0, bumpScale: 9 });
  stone.envMapIntensity = 0.4;
  const pit = std([0.06, 0.058, 0.075], 0.2, { rust: 0, metalness: 0, bumpScale: 8 });
  pit.envMapIntensity = 0.2;
  const brass = std([0.62, 0.45, 0.4], 0.6, { rust: 0.45, rustCol: [0.24, 0.12, 0.13], bumpScale: 2 });
  const steel = std([0.5, 0.48, 0.58], 0.6, { rust: 0.3, rustCol: [0.2, 0.1, 0.12], bumpScale: 2 });
  const ruby = new THREE.MeshStandardMaterial({ color: 0xa01018, roughness: 0.15, emissive: 0x30030a });
  const blood = new THREE.MeshStandardMaterial({ color: 0x8a0d10, roughness: 0.16, emissive: 0x1c0202 });

  // --- kamienna rozeta (zakrywa czaszkę wypaloną w ramie panelu)
  G.back.position.y = 0;
  put(G.back, new THREE.CircleGeometry(6.2, 96), pit, 0, 0, -1.6);
  put(
    G.back,
    lathe([
      [5.9, -1.6],
      [5.95, -0.75],
      [6.1, -0.5],
      [6.45, -0.45],
      [6.65, -0.62],
      [6.75, -1.6],
    ]),
    stone,
  );
  // --- koperta: toczony pierścień z karbami, koronka i pałąk
  const rim = [
    [4.62, 0.35],
    [4.66, 0.75],
    [4.86, 1.0],
    [5.0, 1.02],
    [5.06, 0.86],
    [5.2, 0.86],
    [5.3, 0.98],
    [5.52, 0.8],
    [5.66, 0.4],
    [5.68, 0],
    [5.5, -0.5],
    [4.6, -0.6],
  ];
  put(G.case, lathe(rim), iron);
  for (let i = 0; i < 48; i++) {
    const a = (i / 48) * TAU,
      m = put(G.case, new THREE.BoxGeometry(0.34, 0.16, 0.18), dark, Math.cos(a) * 5.5, Math.sin(a) * 5.5, 0.76);
    m.rotation.set(0, 0.55, 0);
    m.rotation.order = 'ZYX';
    m.rotation.z = a;
  }
  put(G.case, new THREE.CylinderGeometry(0.62, 0.8, 0.7, 24), iron, 0, 5.8, 0);
  const crown = put(G.case, new THREE.CylinderGeometry(0.78, 0.78, 0.55, 24), brass, 0, 6.3, 0);
  for (let i = 0; i < 16; i++) {
    const a = (i / 16) * TAU;
    put(
      G.case,
      new THREE.BoxGeometry(0.1, 0.55, 0.12),
      dark,
      Math.sin(a) * 0.79,
      crown.position.y,
      Math.cos(a) * 0.79,
    ).rotation.y = a;
  }
  put(G.case, new THREE.TorusGeometry(0.95, 0.17, 14, 48), iron, 0, 7.0, 0);
  // krew na kopercie (jak na godle Zegarmistrza): plama z prawej-dołu i zaciek
  const drop = (a, q, s, l = 1) => {
    const m = put(G.case, new THREE.SphereGeometry(1, 20, 14), blood, Math.cos(a) * q, Math.sin(a) * q, 0.82);
    m.scale.set(s, s * l, 0.16);
  };
  [
    [-0.72, 5.28, 0.34],
    [-0.8, 5.32, 0.38],
    [-0.9, 5.25, 0.33],
    [-0.99, 5.3, 0.24],
    [-0.64, 5.4, 0.2],
    [-1.12, 5.35, 0.12],
    [-0.8, 5.55, 0.22, 2.0],
  ].forEach((d) => drop(...d));
  // --- tarcze
  const disc = put(G.dial, new THREE.CircleGeometry(R, 128), dark),
    hoop = put(G.dial, new THREE.RingGeometry(HOLE, R, 128), dark);
  const lip = put(
    G.dial,
    lathe([
      [HOLE - 0.16, -0.3],
      [HOLE - 0.14, 0.06],
      [HOLE, 0.12],
      [HOLE + 0.13, 0.02],
    ]),
    steel,
  );
  const faces = {};
  for (const k of ['full', 'spent', 'alarm'])
    for (const v of ['a', 'b'])
      faces[`${v}_${k}`] = new THREE.MeshStandardMaterial({
        map: face(k, v === 'b'),
        roughness: k === 'spent' ? 0.9 : 0.5,
        metalness: 0.02,
        envMapIntensity: 0.5,
        ...(k === 'alarm' ? { emissive: 0x240002 } : {}),
      });
  // --- wskazówki (na XII): A – gruba gotycka lanca, B – wąska i jasna, czytelna nad mechanizmem
  const poly = (p) => new THREE.Shape(p.map((q) => new THREE.Vector2(...q)));
  const black = std([0.1, 0.09, 0.115], 0.5, { rust: 0.1 });
  const pale = std([0.78, 0.68, 0.66], 0.5, { rust: 0.25, metalness: 0.2, bumpScale: 2 });
  const mir = (p) => [
    ...p,
    ...p
      .slice()
      .reverse()
      .filter((q) => q[0])
      .map(([x, y]) => [-x, y]),
  ];
  put(
    G.hand_a,
    ext(
      poly(
        mir([
          [0, -1.5],
          [0.34, -1.2],
          [0.2, -0.5],
          [0.24, 0.6],
          [0.2, 2.3],
          [0.56, 2.75],
          [0.22, 3.15],
          [0, 4.4],
        ]),
      ),
      0.14,
      0.09,
    ),
    black,
    0,
    0,
    0.45,
  );
  put(G.hand_a, new THREE.CylinderGeometry(0.62, 0.68, 0.26, 40), black, 0, 0, 0.6).rotation.x = Math.PI / 2;
  put(G.hand_a, new THREE.SphereGeometry(0.42, 32, 16), ruby, 0, 0, 0.66).scale.z = 0.5;
  const hb = poly(
    mir([
      [0, -0.95],
      [0.26, -0.75],
      [0.15, -0.3],
      [0.13, 2.7],
      [0.5, 3.15],
      [0.2, 3.5],
      [0, 4.5],
    ]),
  );
  put(G.hand_b, ext(hb, 0.12, 0.07), pale, 0, 0, 0.6);
  put(G.hand_b, new THREE.CylinderGeometry(0.4, 0.44, 0.24, 32), black, 0, 0, 0.72).rotation.x = Math.PI / 2;
  put(G.hand_b, new THREE.SphereGeometry(0.25, 24, 12), ruby, 0, 0, 0.8).scale.z = 0.5;
  // --- mechanizm
  const M = 0.2,
    axis = [];
  put(G.move, new THREE.CircleGeometry(3.4, 64), pit, 0, 0, -1.5);
  const cock = poly([
    [-3.3, -2.2],
    [-1.6, -3.2],
    [2.8, -2.4],
    [3.1, -0.9],
    [0.2, -1.9],
  ]);
  put(G.move, ext(cock, 0.1), dark, 0, 0, -1.35);
  const gear = (n, spokes, x, y, z, mat, hub) => {
    const g = new THREE.Group();
    g.position.set(x, y, z);
    G.move.add(g);
    put(g, ext(gearShape(n, M, spokes, hub), 0.14, 0.035), mat);
    put(g, new THREE.CylinderGeometry(hub * 0.75, hub * 0.8, 0.3, 24), steel, 0, 0, 0.15).rotation.x = Math.PI / 2;
    put(g, new THREE.SphereGeometry(hub * 0.46, 20, 12), ruby, 0, 0, 0.32).scale.z = 0.5;
    axis.push({ g, n, x, y });
    return g;
  };
  gear(20, 5, -0.9, -0.8, -1.1, brass, 0.42);
  gear(12, 3, 1.16, 1.65, -1.1, steel, 0.34);
  gear(8, 4, 1.5, -0.32, -0.75, brass, 0.36);
  const bal = new THREE.Group();
  bal.position.set(-1.3, 1.45, -0.5);
  G.move.add(bal);
  put(bal, new THREE.TorusGeometry(1.2, 0.13, 12, 64), steel);
  for (let i = 0; i < 3; i++) {
    const m = put(bal, new THREE.BoxGeometry(1.2, 0.16, 0.1), steel);
    m.rotation.z = (i / 3) * TAU + Math.PI / 2;
    m.position.set(Math.cos(m.rotation.z) * 0.6, Math.sin(m.rotation.z) * 0.6, 0);
  }
  for (let i = 0; i < 6; i++)
    put(
      bal,
      new THREE.SphereGeometry(0.15, 12, 8),
      brass,
      Math.cos((i / 6) * TAU) * 1.2,
      Math.sin((i / 6) * TAU) * 1.2,
      0.08,
    );
  put(bal, new THREE.SphereGeometry(0.2, 16, 10), ruby, 0, 0, 0.12);

  const ease = (x) => {
    const t = Math.min(1, Math.max(0, x));
    return t * t * (3 - 2 * t);
  };
  function pose(f) {
    // f w klatkach; tyknięcie: połowa ruchu, połowa postoju
    const q = f / (FRAMES / TICKS),
      t = Math.floor(q) + ease((q - Math.floor(q)) / 0.5),
      teeth = t / 2;
    axis[0].g.rotation.z = (-teeth / axis[0].n) * TAU;
    for (let i = 1; i < 3; i++) {
      const a = axis[i - 1],
        b = axis[i],
        phi = Math.atan2(b.y - a.y, b.x - a.x);
      const p = ((phi - a.g.rotation.z) / TAU) * a.n;
      b.g.rotation.z = phi + Math.PI - ((0.5 - p) / b.n) * TAU;
    }
    bal.rotation.z = Math.cos((((f / FRAMES) * TICKS) / 2) * TAU) * 1.0;
  }

  function shot(layer, frame, n) {
    const r = rng(7),
      dial = layer.startsWith('dial'),
      ringed = layer.startsWith('dial_b'),
      group = dial ? 'dial' : layer;
    for (const [k, g] of Object.entries(G)) {
      g.visible = k === group || (k === 'case' && (dial || layer === 'move')) || (k === 'dial' && layer === 'move');
      g.traverse((m) => {
        if (m.isMesh) m.material = k === group ? m.userData.mat : ghost;
      });
    }
    disc.visible = dial && !ringed;
    hoop.visible = lip.visible = ringed || layer === 'move';
    if (dial) disc.material = hoop.material = faces[layer.slice(5)];
    const o = accumulate(renderer, n, (i) => {
      pose(frame + (i / n - 0.5) * 0.5);
      key.position.set(-6 + (r() - 0.5) * 2, 9 + (r() - 0.5) * 2, 12 + (r() - 0.5) * 2);
      const an = i * 2.39996,
        el = 0.35 + (i + 0.5) / n;
      dome.position.set(Math.cos(an) * Math.cos(el) * 24, Math.sin(an) * Math.cos(el) * 24, Math.sin(el) * 24);
      const s = SIZE * SS;
      cam.setViewOffset(s, s, r() - 0.5, r() - 0.5, s, s);
      renderer.render(scene, cam);
    });
    const c = document.createElement('canvas');
    c.width = o.w;
    c.height = o.h;
    const x = c.getContext('2d'),
      im = x.createImageData(o.w, o.h);
    for (let y = 0; y < o.h; y++)
      for (let i = 0; i < o.w; i++) {
        const s = ((o.h - 1 - y) * o.w + i) * 4,
          d = (y * o.w + i) * 4;
        const a = o.sum[s + 3];
        for (let k = 0; k < 3; k++) im.data[d + k] = a > 0 ? (o.sum[s + k] / a) * 255 : 0;
        im.data[d + 3] = a;
      }
    x.putImageData(im, 0, 0);
    return c.toDataURL('image/png');
  }
  return { shot, LAYERS, FRAMES };
}
