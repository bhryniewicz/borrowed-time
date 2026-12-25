// Obudowa automatu „prasa urzędowa". Jednostka = 1 px panelu 519×1080 (x w prawo, y W DÓŁ – helpery odwracają), kamera na wprost,
// render ×2 (kratka 2 px = 4×4 próbki). Dwa przebiegi: część+głębokość, światło. Klatki: 0 = stan zwykły, 7 = stan bitewny.
import * as THREE from 'three';

const W = 520, H = 1080, S = 2, RAD = Math.PI / 180;
// ang – koło (°), arm – wysunięcie pancerza i rogów, ndl – wskazówka manometru (°, 90 = góra)
export const POSE = [
  { ang: 200, arm: 0, ndl: 205 }, { ang: 192, arm: 0, ndl: 190 }, { ang: 172, arm: 0, ndl: 160 }, { ang: 140, arm: 0.12, ndl: 125 },
  { ang: 98, arm: 0.4, ndl: 85 }, { ang: 53, arm: 0.72, ndl: 40 }, { ang: 8, arm: 1.08, ndl: -5 }, { ang: -37, arm: 1, ndl: -20 }];
const WH = [35, 714], CR = 21, ROD = 300;
const parts = [null], ids = new Map();

export function make() {
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.setSize(W * S, H * S, false);
  gl.outputColorSpace = THREE.LinearSRGBColorSpace;
  gl.shadowMap.enabled = true;
  const cam = new THREE.OrthographicCamera(0, W, 0, -H, 1, 400);
  cam.position.z = 220;

  function build(i) {
    const P = POSE[i], sc = new THREE.Scene();
    let tag = 's', n = 0;                                    // etykieta grupy: numer części stały między klatkami
    const grp = (t) => { tag = t; n = 0; };
    const add = (geo, mat, x = 0, y = 0, z = 0, mv = 0, to = sc) => {
      const key = tag + n++;
      if (!ids.has(key)) { ids.set(key, parts.length); parts.push([mat, mv]); }
      const m = new THREE.Mesh(geo, null); m.position.set(x, -y, z); m.userData.id = ids.get(key);
      m.castShadow = m.receiveShadow = true; to.add(m); return m;
    };
    const poly = (pts, z0, z1, mat, bev = 2, holes = [], mv = 0) => {
      const mk = (p, C) => { const s = new C(); p.forEach(([x, y], k) => (k ? s.lineTo(x, -y) : s.moveTo(x, -y))); s.closePath(); return s; };
      const s = mk(pts, THREE.Shape); holes.forEach((h) => s.holes.push(mk(h, THREE.Path)));
      const g = new THREE.ExtrudeGeometry(s, { depth: Math.max(z1 - z0 - bev, .1), bevelEnabled: bev > 0, bevelThickness: bev, bevelSize: bev, bevelOffset: -bev, bevelSegments: 1, curveSegments: 1 });
      return add(g, mat, 0, 0, z0, mv);
    };
    const oct = (x0, y0, x1, y1, c) => [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]];
    const plate = (x0, y0, x1, y1, z0, z1, mat, c = 6, bev = 2, holes = [], mv = 0) => poly(oct(x0, y0, x1, y1, c), z0, z1, mat, bev, holes, mv);
    const riv = (x, y, z, r = 3.6, mat = 'rivet', mv = 0) => { const m = add(new THREE.SphereGeometry(r, 12, 8), mat, x, y, z, mv); m.scale.z = .7; return m; };
    const vert = (r, y0, y1, mat, x, z, mv = 0, r1 = r) => add(new THREE.CylinderGeometry(r, r1, y1 - y0, 40), mat, x, (y0 + y1) / 2, z, mv);
    const disc = (r, z0, z1, mat, x, y, mv = 0, r1 = r) => { const m = add(new THREE.CylinderGeometry(r, r1, z1 - z0, 56), mat, x, y, (z0 + z1) / 2, mv); m.rotation.x = Math.PI / 2; return m; };
    const horz = (r, x0, x1, mat, y, z, mv = 0) => { const m = add(new THREE.CylinderGeometry(r, r, x1 - x0, 32), mat, (x0 + x1) / 2, y, z, mv); m.rotation.z = Math.PI / 2; return m; };
    const tube = (pts, r, mat, mv = 0) => add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(([x, y, z]) => new THREE.Vector3(x, -y, z)), false, 'catmullrom', .2), 60, r, 14), mat, 0, 0, 0, mv);
    const bar = (x0, y0, x1, y1, w, z0, z1, mat, mv = 1) => {
      const l = Math.hypot(x1 - x0, y1 - y0), nx = (y1 - y0) / l * w / 2, ny = -(x1 - x0) / l * w / 2;
      return poly([[x0 + nx, y0 + ny], [x1 + nx, y1 + ny], [x1 - nx, y1 - ny], [x0 - nx, y0 - ny]], z0, z1, mat, 1.5, [], mv);
    };
    const mir = (x, s) => (s ? 519 - x : x);

    // ---- mur
    grp('wall');
    plate(-10, -10, 530, 1090, -30, -26, 'gap', 0, 0);
    for (let r = 0; r < 20; r++) for (let k = -1; k < 8; k++) {
      const x = k * 74 + (r % 2) * 37, y = r * 56, j = (k * 7 + r * 5) % 5;
      plate(x + 1.5, y + 1.5, x + 72, y + 54, -26, -17 + j, 'stone', 5, 2);
    }

    // ---- łoże prasy (cokół z paleniskiem)
    grp('bed');
    plate(8, 1040, 511, 1092, -10, 34, 'iron', 4, 3);
    plate(22, 1000, 497, 1046, -10, 26, 'iron', 6, 3, [oct(136, 1010, 383, 1040, 5)]);
    plate(128, 1004, 391, 1044, 24, 29, 'dark', 6, 1.5, [oct(138, 1012, 381, 1038, 4)]);
    plate(134, 1008, 385, 1042, 0, 2, 'ember', 0, 0);
    for (let x = 152; x < 376; x += 18) plate(x - 2.6, 1008, x + 2.6, 1042, 14, 22, 'dark', 1, 1);
    for (const x of [40, 66, 104, 415, 453, 479]) riv(x, 1022, 26);
    for (const x of [30, 96, 162, 228, 291, 357, 423, 489]) riv(x, 1062, 34, 4);

    // ---- słupy prasy: żeliwne stojaki od belki do łoża
    grp('post');
    for (const s of [0, 1]) {
      const q = (x0, y0, x1, y1, ...a) => (s ? plate(519 - x1, y0, 519 - x0, y1, ...a) : plate(x0, y0, x1, y1, ...a));
      q(44, 168, 76, 1004, -10, 14, 'iron', 3, 3);
      q(50, 216, 70, 600, 12, 16, 'dark', 3, 1.5);
      q(28, 800, 106, 1002, -8, 18, 'iron', 6, 3);
      q(20, 984, 114, 1004, 0, 26, 'iron', 4, 3);
      q(20, 796, 114, 816, 0, 26, 'iron', 4, 3);
      for (const x of [34, 100]) for (const y of [806, 994]) riv(mir(x, s), y, 26);
      // górny blok słupa
      q(14, 176, 150, 212, 0, 30, 'iron', 6, 3);
      q(24, 183, 88, 205, 29, 32, 'gold', 4, 1); q(27, 186, 85, 202, 31, 33.5, 'enamel', 3, 1);
      riv(mir(20, s), 194, 30, 3); riv(mir(140, s), 194, 30, 4); riv(mir(104, s), 194, 30, 3);
    }
    // belka nad oknem i ramka pasa na komory
    grp('beam');
    plate(120, 197, 399, 212, -6, 26, 'iron', 2, 3);
    plate(70, 208, 449, 608, -10, 4, 'iron', 14, 2.5, [oct(80, 218, 439, 598, 12)]);
    plate(76, 214, 443, 602, -12, -8, 'belt', 10, 0, [oct(110, 240, 407, 570, 8)]);
    plate(98, 230, 419, 580, -10, 8, 'iron', 14, 3, [oct(110, 241, 407, 569, 9)]);
    plate(103, 235, 414, 575, 6, 10, 'hotrim', 11, 1.5, [oct(108, 240, 409, 570, 9)]);
    for (const [x, y] of [[88, 226], [431, 226], [88, 590], [431, 590]]) riv(x, y, -8, 3.4);

    // ---- łuk kaptura
    grp('arch');
    const arcP = (off, k = 16) => { const o = [], R = 236, cx = 142 + R; const r = R + off;
      const top = Math.acos((cx - 259.5) / r); for (let j = 0; j <= k; j++) { const a = top * j / k; o.push([cx - Math.cos(a) * r, 204 - Math.sin(a) * r]); }
      const b = o.slice(0, -1).reverse().map(([x, y]) => [519 - x, y]); return [...o, ...b]; };
    poly(arcP(-8), -14, -10, 'gap', 0);
    poly(arcP(0), -12, 12, 'iron', 3, [arcP(-17)]);
    poly(arcP(-14), -8, 16, 'dark', 1.5, [arcP(-20)]);
    for (const j of [2, 5, 8, 11, 14]) { const [x, y] = arcP(-8)[j]; riv(x, y, 12, 3); riv(519 - x, y, 12, 3); }
    poly([[259.5, -4], [283, 20], [259.5, 46], [236, 20]], 4, 24, 'iron', 4);
    poly([[259.5, 7], [272, 20], [259.5, 33], [247, 20]], 22, 26, 'enamel', 2);

    // ---- tłoki z obu stron kaptura
    const a = P.ang * RAD, px = WH[0] + Math.cos(a) * CR, py = WH[1] + Math.sin(a) * CR, hx = 60, hy = py - Math.sqrt(ROD * ROD - (px - hx) ** 2);
    const st = hy - (WH[1] - ROD);                                                     // skok −21…21
    for (const s of [0, 1]) {
      grp('cyl' + s);
      const x = mir(112, s), k = s ? -st : st;
      vert(8, 122, 182, 'steel', x, 14);
      vert(25, 56, 124, 'enamel', x, 6); vert(29, 48, 60, 'iron', x, 6); vert(27, 88, 92, 'gold', x, 6);
      vert(29, 118, 130, 'iron', x, 6); vert(20, 36, 50, 'iron', x, 6, 0, 26); vert(8, 28, 38, 'gold', x, 6);
      for (const d of [-18, -6, 6, 18]) { riv(x + d, 54, 6 + Math.sqrt(29 * 29 - d * d) - 1, 2.6); riv(x + d, 124, 6 + Math.sqrt(29 * 29 - d * d) - 1, 2.6); }
      vert(21, 172, 180, 'iron', x, 12);
      grp('pist' + s);
      vert(17, 148 + k * .55, 158 + k * .55, 'steel', x, 16, 1);
    }
    // ---- lewo-góra: szkło z żarem; prawo-góra: manometr
    grp('glass');
    vert(17, 60, 72, 'iron', 38, 6); vert(12, 70, 150, 'glass', 38, 6); vert(17, 148, 178, 'iron', 38, 6); vert(11, 50, 62, 'iron', 38, 6, 0, 16);
    for (const d of [-14, 14]) vert(2, 70, 150, 'dark', 38 + d, 14);
    tube([[38, 54, 4], [38, 30, 4], [48, 16, 4], [80, 14, 4], [104, 18, 4], [112, 32, 4]], 5.5, 'pipe'); horz(8, 62, 70, 'gold', 14.5, 4);
    grp('gauge');
    vert(6, 138, 180, 'pipe', 484, 4); tube([[438, 100, 0], [450, 112, 2], [470, 112, 4]], 5, 'pipe');
    disc(29, -4, 14, 'iron', 484, 112); disc(25, 12, 16, 'gold', 484, 112); disc(21.5, 14, 17, 'dial', 484, 112);
    for (let t = -30; t <= 210; t += 30) { const c = Math.cos(t * RAD), q = Math.sin(t * RAD); bar(484 + c * 15, 112 - q * 15, 484 + c * 20, 112 - q * 20, 2.6, 17, 18, t <= 30 ? 'red' : 'mark', 0); }
    grp('ndl');
    { const c = Math.cos(P.ndl * RAD), q = Math.sin(P.ndl * RAD); bar(484 - c * 5, 112 + q * 5, 484 + c * 15, 112 - q * 15, 3.6, 18, 20, 'mark'); disc(3.6, 18, 21, 'mark', 484, 112, 1); }

    // ---- proporce
    const flag = (x0, x1, y0, y1, z, id) => {
      grp('flag' + id);
      const m = (x0 + x1) / 2, w = x1 - x0;
      horz(3.4, x0 - 5, x1 + 5, 'dark', y0, z + 4);
      poly([[x0, y0], [x1, y0], [x1, y1 - 46], [x1 - w * .1, y1 - 30], [x1 - w * .17, y1 - 38], [x1 - w * .3, y1 - 10], [x1 - w * .38, y1 - 20], [m, y1], [x0 + w * .36, y1 - 24], [x0 + w * .26, y1 - 12], [x0 + w * .16, y1 - 36], [x0 + w * .08, y1 - 28], [x0, y1 - 50]], z, z + 3, 'cloth', .5);
      const cy = y0 + (y1 - y0) * .4;
      poly([[m - 3, cy - 21], [m + 3, cy - 21], [m + 3, cy - 9], [m + 13, cy - 9], [m + 13, cy - 3], [m + 3, cy - 3], [m + 3, cy + 23], [m - 3, cy + 23], [m - 3, cy - 3], [m - 13, cy - 3], [m - 13, cy - 9], [m - 3, cy - 9]], z + 3, z + 4, 'cross', 0);
    };
    flag(3, 43, 222, 440, 16, 0); flag(474, 515, 222, 372, 16, 1);
    flag(38, 96, 826, 980, 20, 2); flag(423, 481, 826, 980, 20, 3);

    // ---- zegar, waluty, zakładki
    grp('fields');
    plate(150, 606, 369, 676, -8, 20, 'iron', 14, 3, [oct(166, 616, 353, 668, 7)]);
    plate(161, 611, 358, 673, 18, 22, 'steel', 9, 1.5, [oct(165, 615, 354, 669, 7)]);
    for (const x of [156, 363]) riv(x, 641, 19, 3);
    plate(98, 684, 421, 812, -8, 16, 'iron', 14, 3, [oct(112, 700, 407, 798, 9)]);
    plate(106, 694, 413, 804, 14, 18, 'steel', 12, 1.5, [oct(111, 699, 408, 799, 9)]);
    plate(112, 818, 407, 996, -8, 18, 'iron', 10, 3, [oct(130, 830, 389, 962, 8)]);
    plate(124, 824, 395, 968, 16, 20, 'steel', 10, 1.5, [oct(129, 829, 390, 963, 8)]);
    plate(140, 972, 379, 992, 17, 20, 'gold', 5, 1); plate(143, 975, 376, 989, 19, 21.5, 'enamel', 4, 1);
    for (const x of [122, 397]) for (const y of [840, 896, 952]) riv(x, y, 18, 3);
    for (const x of [128, 391]) riv(x, 982, 18, 3.4);

    // ---- koło zamachowe, korbowód, wodzik
    grp('whbase');
    plate(-10, 694, 74, 734, 0, 12, 'dark', 4, 2); vert(5, 212, 394, 'steel', 60, 24);
    plate(47, 224, 73, 236, 14, 32, 'iron', 3, 2); plate(47, 330, 73, 342, 14, 32, 'iron', 3, 2);
    grp('wheel');
    const ring = (r0, r1, z0, z1, mat, mv) => { const sh = new THREE.Shape(), h = new THREE.Path(); sh.absarc(0, 0, r1, 0, 7, false); h.absarc(0, 0, r0, 0, 7, true); sh.holes.push(h);
      return add(new THREE.ExtrudeGeometry(sh, { depth: z1 - z0 - 2, bevelEnabled: true, bevelThickness: 2, bevelSize: 2, bevelOffset: -2, bevelSegments: 1, curveSegments: 60 }), mat, WH[0], WH[1], z0, mv); };
    ring(54, 74, 14, 30, 'wheel', 0); ring(62, 65.5, 28, 31.5, 'gold', 0);
    for (let k = 0; k < 6; k++) { const t = a + k * Math.PI / 3, c = Math.cos(t), q = Math.sin(t); bar(WH[0] + c * 10, WH[1] + q * 10, WH[0] + c * 57, WH[1] + q * 57, k ? 9 : 13, 16, 25, 'wheel'); disc(3, 28, 33, 'rivet', WH[0] + c * 58, WH[1] + q * 58, 1); }
    disc(29, 16, 30, 'wheel', ...WH, 1); disc(12, 29, 33, 'iron', ...WH, 1); disc(8, 33, 45, 'gold', px, py, 1);
    grp('rod');
    bar(px, py, hx, hy, 11, 34, 41, 'steel'); disc(11, 34, 43, 'steel', px, py, 1); disc(5.5, 43, 47, 'gold', px, py, 1);
    plate(46, hy - 17, 74, hy + 17, 18, 40, 'steel', 5, 2, [], 1); disc(8, 40, 45, 'gold', hx, hy, 1);

    // ---- prawy dół: kocioł z szybką żaru
    grp('boil');
    vert(34, 640, 780, 'iron', 472, -4); vert(37, 636, 648, 'iron', 472, -4); vert(37, 706, 714, 'iron', 472, -4); vert(37, 772, 784, 'iron', 472, -4);
    vert(22, 616, 638, 'iron', 472, -4, 0, 33); vert(8, 602, 618, 'gold', 472, -4);
    plate(452, 658, 492, 698, 26, 34, 'dark', 6, 2, [oct(459, 665, 485, 691, 4)]); plate(458, 664, 486, 692, 26, 29, 'ember', 0, 0); for (const x of [467, 477]) plate(x - 1.7, 664, x + 1.7, 692, 29, 33, 'dark', 0, .5);
    plate(449, 722, 495, 764, 27, 32, 'gold', 5, 1); plate(452, 725, 492, 761, 31, 33.5, 'enamel', 4, 1);
    poly([[469.5, 730], [474.5, 730], [474.5, 738], [482, 738], [482, 743], [474.5, 743], [474.5, 757], [469.5, 757], [469.5, 743], [462, 743], [462, 738], [469.5, 738]], 33, 35, 'cross', 0);
    tube([[444, 660, 6], [428, 660, 8], [420, 672, 8], [420, 688, 8]], 5.5, 'pipe');

    // ---- obsada wajchy (oś 463,517 – jak dziś)
    grp('lever');
    plate(441, 494, 470, 592, 6, 28, 'iron', 5, 3); disc(24, 6, 34, 'iron', 465, 520); disc(18, 32, 38, 'steel', 464, 520); disc(8, 37, 42, 'gold', 464, 520);
    horz(10, 486, 500, 'steel', 540, 14); horz(6, 499, 508, 'gold', 540, 14);
    for (const y of [504, 582]) riv(449, y, 28, 3); riv(462, 582, 28, 3);

    // ---- pancerz bitewny: wysuwa się zza ramy
    const A = P.arm;
    if (A > 0) for (const s of [0, 1]) {
      grp('horn' + s);
      const e = 1 - A, g = new THREE.Vector3(), pts = [[178, 76], [160, 50], [138, 34], [108, 22], [84, 2]].map(([x, y]) => new THREE.Vector3(mir(x + e * 70, s), -(y + e * 60), 30 - e * 44));
      const cv = new THREE.CatmullRomCurve3(pts), geo = new THREE.TubeGeometry(cv, 48, 13, 16), pa = geo.attributes.position;
      for (let j = 0; j < pa.count; j++) { const u = Math.floor(j / 17) / 48; g.fromBufferAttribute(pa, j); const c = cv.getPointAt(Math.min(u, 1)), k = (1 - u) ** .8 + .03, rg = 1 + (Math.floor(u * 12) % 2 ? .1 : 0) * (u < .7); g.sub(c).multiplyScalar(k * rg).add(c); pa.setXYZ(j, g.x, g.y, g.z); }
      geo.computeVertexNormals(); add(geo, 'horn', 0, 0, 0, 1);
      { const m = add(new THREE.TorusGeometry(13, 4, 10, 30), 'gold', mir(176 + e * 70, s), 72 + e * 60, 30 - e * 44, 1); m.rotation.set(1.2, 0, s ? .6 : -.6); }
      grp('arm' + s);                                                   // kolce na belce i blachy na słupach
      const o = (1 - A) * 26, q = (pts2, ...r) => poly(s ? pts2.map(([x, y]) => [519 - x, y]).reverse() : pts2, ...r);
      for (const x of [84, 140]) q([[x - 11, 180 + o], [x + (x > 100 ? 4 : -4), 132 + o], [x + 11, 180 + o]], 14, 22, 'steel', 4, [], 1);
      q([[-6 - o, 218], [-6 - o, 176], [5 - o, 146], [15 - o, 174], [26 - o, 180], [26 - o, 208], [12 - o, 224]], 30, 38, 'armor', 3, [], 1);
      for (const y of [812, 880, 948]) q([[30 - o * 0, y], [30, y + 40], [6 + o, y + 20]], 2, 14, 'steel', 3, [], 1);
    }
    return sc;
  }
  const idMat = (id) => new THREE.ShaderMaterial({ uniforms: { a: { value: Math.floor(id / 256) / 255 }, b: { value: (id % 256) / 255 } }, side: THREE.DoubleSide,
    vertexShader: 'varying float d;void main(){vec4 p=modelViewMatrix*vec4(position,1.);d=(p.z+220.+36.)/100.;gl_Position=projectionMatrix*p;}',
    fragmentShader: 'uniform float a,b;varying float d;void main(){gl_FragColor=vec4(a,b,clamp(d,0.,1.),1.);}' });

  return {
    frames: POSE.length,
    render(i) {
      const sc = build(i), out = {}, shot = (n) => { gl.render(sc, cam); out[n] = canvas.toDataURL(); };
      gl.shadowMap.enabled = false;
      sc.traverse((m) => { if (m.isMesh) m.material = idMat(m.userData.id); });
      shot('id');
      gl.shadowMap.enabled = true;
      const key = new THREE.DirectionalLight(0xffffff, 2.3);
      key.position.set(-40, 100, 330); key.target.position.set(260, -540, 0); sc.add(key, key.target);
      key.position.set(260 - 260, -540 + 420, 420);
      key.castShadow = true; key.shadow.mapSize.set(4096, 4096); key.shadow.bias = -.002; key.shadow.normalBias = .5; key.shadow.radius = 2;
      Object.assign(key.shadow.camera, { left: -620, right: 620, top: 620, bottom: -620, near: 1, far: 1300 });
      sc.add(new THREE.HemisphereLight(0x9a9a9a, 0x101010, .9));
      const lm = new THREE.MeshLambertMaterial({ color: 0xffffff, side: THREE.DoubleSide });
      sc.traverse((m) => { if (m.isMesh) m.material = lm; });
      shot('lit');
      return out;
    },
    data: () => ({ parts, pose: POSE }),
  };
}
