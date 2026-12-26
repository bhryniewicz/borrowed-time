// Rozdzielnia: skrzydła płyty czołowej na zawiasach, bezpieczniki, żarówki, wskaźniki, izolatory, bańka z cewką.
// 1 jednostka = 1 px panelu 519×1080, y w dół = −y. Płaszczyzna z=0 trafia 1:1 w piksele także w perspektywie.
import * as THREE from 'three';

const W = 519, H = 1080, S = 3, D = 1400;
export const UP = [4, 14, 34, 60, 86, 118, 109, 112], LO = [4, 14, 34, 60, 86, 118, 109, 112];
const DOOR = { up: { x0: 100, x1: 418, y0: 232, y1: 578 }, lo: { x0: 104, x1: 417, y0: 694, y1: 946 } };

const MAT = {                                    // barwa, czy świeci (kanał emi)
  plate: ['#4b4b5b'], rim: ['#3a3a48'], dark: ['#1c1b20'], steel: ['#5f6172'], bright: ['#8d909e'], cap: ['#4a4b5a'],
  porc: ['#a88d92'], porcd: ['#54495a'], red: ['#a01a1c'], cable: ['#25242c'], face: ['#a58f92'], glass: ['#1c3358', .3],
  hot: ['#6fb0ee', 1], bulb: ['#22334f', .25], tick: ['#1b1a1d'], needle: ['#ac1717'],
};

export async function make() {
  const load = (u) => new THREE.TextureLoader().loadAsync(u);
  const [normal, plateT, stoneT] = await Promise.all(['/base/normal.png', '/base/plate.png', '/base/stone.png'].map(load));
  for (const t of [plateT, stoneT]) { t.wrapS = t.wrapT = THREE.MirroredRepeatWrapping; }
  normal.magFilter = THREE.NearestFilter; normal.minFilter = THREE.LinearFilter; normal.generateMipmaps = false;
  const canvas = document.createElement('canvas');
  const gl = new THREE.WebGLRenderer({ canvas, antialias: false, alpha: true, preserveDrawingBuffer: true });
  gl.outputColorSpace = THREE.LinearSRGBColorSpace; THREE.ColorManagement.enabled = false;
  gl.shadowMap.enabled = true; gl.setSize(W * S, H * S);

  function stage() {
    const sc = new THREE.Scene(); let n = 0;
    const add = (geo, m, x = 0, y = 0, z = 0, to = sc) => {
      const o = new THREE.Mesh(geo, null); o.position.set(x, y, z);
      o.userData = { m, id: ++n }; o.castShadow = o.receiveShadow = true; to.add(o); return o;
    };
    const box = (x0, y0, x1, y1, z0, z1, m, to) => add(new THREE.BoxGeometry(x1 - x0, y1 - y0, z1 - z0), m, (x0 + x1) / 2, -(y0 + y1) / 2, (z0 + z1) / 2, to);
    const disc = (r, d, m, x, y, z, to, seg = 40) => { const o = add(new THREE.CylinderGeometry(r, r, d, seg), m, x, -y, z, to); o.rotation.x = Math.PI / 2; return o; };
    const cyl = (r, y0, y1, m, x, z, to, r2 = r) => add(new THREE.CylinderGeometry(r, r2, y1 - y0, 28), m, x, -(y0 + y1) / 2, z, to);
    const ball = (r, m, x, y, z, to, sy = 1) => { const o = add(new THREE.SphereGeometry(r, 28, 20), m, x, -y, z, to); o.scale.y = sy; return o; };
    const tube = (pts, r, m, to) => add(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map((p) => new THREE.Vector3(p[0], -p[1], p[2] || 0))), 60, r, 10), m, 0, 0, 0, to);
    return { sc, add, box, disc, cyl, ball, tube };
  }
  // bezpiecznik porcelanowy: dwa kołpaki, szyjki, okienko z żarem; q = strona widza (+1 / −1)
  const fuse = (k, x, y, h, r, z, to) => {
    k.cyl(r * .82, y - h / 2 + 8, y + h / 2 - 8, 'porc', x, z, to);
    k.cyl(r * .87, y - h * .19, y + h * .19, 'glass', x, z, to);
    { const q = to ? -1 : 1; k.cyl(r * .2, y - h * .19, y + h * .19, 'hot', x + (to ? Math.sign(x) * r * .74 : 0), z + q * r * (to ? .32 : .8), to); }
    for (const s of [-1, 1]) {
      k.cyl(r, y + s * (h / 2 - 5) - 5, y + s * (h / 2 - 5) + 5, 'steel', x, z, to);
      k.cyl(r * .95, y + s * h * .22 - 1.5, y + s * h * .22 + 1.5, 'cap', x, z, to);
      k.cyl(r * .45, y + s * (h / 2 + 3) - 3, y + s * (h / 2 + 3) + 3, 'bright', x, z, to);
    }
  };
  const lamp = (k, x, y, r, z, to) => {            // żarówka w oprawce, trzonkiem w dół
    k.ball(r, 'bulb', x, y - r * .5, z, to, 1.12);
    k.ball(r * .3, 'hot', x + Math.sign(x) * r * .86, y - r * .5, z - r * .4, to, 1.9);
    k.cyl(r * .62, y + r * .45, y + r * 1.15, 'steel', x, z, to);
    k.cyl(r * .85, y + r * 1.15, y + r * 1.55, 'rim', x, z, to);
  };
  const leaf = (k, kind, side, th) => {
    const d = DOOR[kind], w = (d.x1 - d.x0) / 2, h = d.y1 - d.y0, T = 9, g = new THREE.Group();
    g.position.set(side < 0 ? d.x0 : d.x1, 0, 0); g.rotation.y = side * th * Math.PI / 180;
    k.sc.add(g);
    const X = (u) => (side < 0 ? u : -u), bx = (u0, y0, u1, y1, z0, z1, m) => k.box(Math.min(X(u0), X(u1)), y0, Math.max(X(u0), X(u1)), y1, z0, z1, m, g);
    bx(0, d.y0, w, d.y1, -T, 0, 'rim');
    const f = k.add(new THREE.PlaneGeometry(w, h), 'front', X(w / 2), -(d.y0 + h / 2), .15, g);  // lico = prawdziwa płyta v6
    const a = side < 0 ? d.x0 : d.x0 + w, uv = f.geometry.attributes.uv;
    for (let i = 0; i < 4; i++) uv.setXY(i, (a + uv.getX(i) * w) / W, 1 - (d.y1 - uv.getY(i) * h) / H);
    f.userData.dim = 1 - .62 * Math.sin(Math.min(th, 90) * Math.PI / 180);
    // wnętrze: rama z kątownika, blacha, nity
    bx(9, d.y0 + 9, w - 9, d.y1 - 9, -T - 1, -T, 'plate');
    bx(26, d.y0 + 26, 34, d.y1 - 26, -T - 6, -T, 'cable'); bx(40, d.y0 + 26, 46, d.y1 - 26, -T - 5, -T, 'cable');
    for (const [u0, y0, u1, y1] of [[0, d.y0, w, d.y0 + 10], [0, d.y1 - 10, w, d.y1], [0, d.y0, 10, d.y1], [w - 10, d.y0, w, d.y1]]) bx(u0, y0, u1, y1, -T - 7, -T, 'cap');
    for (let y = d.y0 + 30; y < d.y1 - 15; y += 46) for (const u of [5, w - 5]) k.ball(3.6, 'bright', X(u), y, -T - 7, g);
    const z = -T - 16;
    if (kind === 'up' && side < 0) {
      for (const u of [100]) {
        bx(u - 5, d.y0 + 22, u + 5, d.y1 - 22, -T - 4, -T, 'dark');
        for (const y of [294, 405, 516]) fuse(k, X(u), y, 88, 19, z, g);
      }
    } else if (kind === 'up') {
      for (const y of [290, 372, 454, 536]) { bx(22, y + 22, w - 22, y + 30, -T - 12, -T, 'steel'); for (const u of [100]) lamp(k, X(u), y, 14, z, g); }
    } else {
      for (const u of [100]) { bx(u - 5, d.y0 + 22, u + 5, d.y1 - 22, -T - 4, -T, 'dark'); for (const y of [763, 884]) (side < 0 ? lamp : (q, x, yy, r, zz, t) => fuse(q, x, yy, 88, 19, zz, t))(k, X(u), y, 16, z, g); }
      bx(24, 822, w - 24, 829, -T - 14, -T, 'steel');
    }
    const n = kind === 'up' ? 4 : 3;               // zawiasy
    for (let i = 0; i < n; i++) { const y = d.y0 + h * (i + .5) / n; k.cyl(6, y - 15, y + 15, 'steel', side < 0 ? d.x0 : d.x1, 2); k.cyl(7, y - 2, y + 2, 'bright', side < 0 ? d.x0 : d.x1, 2); }
  };

  const persp = (cy) => {
    const c = new THREE.PerspectiveCamera(), n = 200, q = n / D;
    c.position.set(W / 2, -cy, D); c.updateMatrixWorld();
    c.projectionMatrix.makePerspective(-W / 2 * q, W / 2 * q, cy * q, -(H - cy) * q, n, 3000);
    c.projectionMatrixInverse.copy(c.projectionMatrix).invert(); return c;
  };
  const ortho = () => { const c = new THREE.OrthographicCamera(0, W, 0, -H, 1, 1000); c.position.z = 500; return c; };

  const BUILD = {
    ins(k) {                                       // izolatory talerzowe pod iglicami + kulki odgromników
      for (const x of [84, 435]) {
        for (let i = 0; i < 4; i++) { k.cyl(15 + i * 4, 88 + i * 13, 94 + i * 13, 'porc', x, 24, k.sc, 19 + i * 4); k.cyl(11 + i * 3, 94 + i * 13, 101 + i * 13, 'porcd', x, 24); }
        k.ball(6.5, 'bright', x, 41, 24); k.cyl(3, 44, 58, 'steel', x, 22);
      }
    },
    gauges(k) {                                    // wskaźniki wychyłowe po bokach zegara (igły rysuje pack.py)
      for (const x of [135, 383]) {
        k.disc(20, 8, 'steel', x, 642, 4); k.disc(17.5, 9, 'dark', x, 642, 4.4); k.disc(16, 9.6, 'face', x, 642, 5);
        for (let i = 0; i < 7; i++) { const a = Math.PI * (.12 + .76 * i / 6); const m = k.add(new THREE.BoxGeometry(5, 2, 1), i > 4 ? 'needle' : 'tick', x - Math.cos(a) * 12, -642 + Math.sin(a) * 12 - 3, 10.4); m.rotation.z = -a; }
        for (const s of [[-1, -1], [1, -1], [-1, 1], [1, 1]]) k.ball(2.4, 'bright', x + s[0] * 16, 642 + s[1] * 16, 4);
      }
    },
    pipes(k) {                                     // przewody pancerne przy krawędziach + obejmy, zawór na obudowie wajchy
      k.cyl(5.5, 112, 1100, 'rim', 13, 10); k.cyl(3, 170, 1100, 'cable', 23, 6);
      k.tube([[13, 118, 10], [15, 100, 10], [30, 92, 10], [60, 92, 14], [84, 96, 14]], 5.5, 'rim');
      k.cyl(5.5, 566, 1100, 'rim', 506, 10); k.cyl(3, 610, 1100, 'cable', 496, 6);
      k.tube([[506, 572, 10], [505, 556, 10], [497, 548, 10], [484, 545, 10]], 5.5, 'rim');
      for (const y of [150, 640, 780, 920, 1040]) for (const x of [16, 503]) if (x < 100 || y > 600) { k.box(x - 13, y - 5, x + 13, y + 5, 8, 18, 'steel'); k.ball(2.4, 'bright', x + (x < 100 ? 8 : -8), y, 18); }
      k.disc(5, 14, 'steel', 494, 541, 20);
      k.add(new THREE.TorusGeometry(14, 3.4, 12, 40), 'red', 494, -541, 30);
      for (let i = 0; i < 3; i++) { const m = k.add(new THREE.BoxGeometry(26, 4, 4), 'red', 494, -541, 29); m.rotation.z = i * Math.PI / 3 + .3; }
      k.ball(5, 'bright', 494, 541, 33);
      // wiszące kable od zwornika łuku do izolatorów
      for (const s of [-1, 1]) k.tube([[259 + s * 22, 34, 20], [259 + s * 60, 62, 22], [259 + s * 118, 92, 24], [259 + s * 160, 98, 24]], 3, 'cable');
      k.disc(10, 8, 'steel', 259, 30, 18, k.sc, 6); k.ball(5, 'red', 259, 30, 24);
    },
    bulb(k) {                                      // bańka w łuku: oprawka z izolatora, cewka, szkło dorysowuje pack.py
      k.cyl(30, 176, 190, 'steel', 259, 10, k.sc, 36); k.cyl(24, 165, 176, 'porc', 259, 10, k.sc, 29); k.cyl(21, 156, 165, 'porcd', 259, 10);
      for (let i = 0; i < 7; i++) { const t = k.add(new THREE.TorusGeometry(10, 2.1, 10, 32), i % 2 ? 'steel' : 'bright', 259, -(152 - i * 6), 10); t.rotation.x = Math.PI / 2 - .22; }
      k.cyl(3, 104, 156, 'steel', 259, 10); k.ball(8.5, 'bright', 259, 100, 10);
      for (const s of [-1, 1]) { k.cyl(2, 118, 160, 'steel', 259 + s * 24, 10); k.ball(4, 'bright', 259 + s * 24, 116, 10); }
    },
    board(k) {                                     // tablica bezpieczników w dole wnęki
      k.box(112, 838, 409, 936, 0, 8, 'rim'); k.box(118, 844, 403, 930, 8, 9, 'dark');
      for (const y of [851, 923]) k.box(122, y - 5, 399, y + 5, 9, 16, 'steel');
      for (let i = 0; i < 6; i++) fuse(k, 143 + i * 46.8, 887, 74, 15, 26);
      for (const x of [115, 406]) for (const y of [842, 932]) k.ball(3, 'bright', x, y, 8);
      for (const [x, m] of [[111, 'cable'], [119, 'rim'], [402, 'rim'], [410, 'cable']]) k.cyl(3.4, 690, 842, m, x, 6);
    },
    lever(k) {                                     // drążek i gałka (osobne pliki): izolowany drążek dźwigni nożowej
      const a = [463.3, 516.7], b = [491.7, 408.7], dx = b[0] - a[0], dy = b[1] - a[1], L = Math.hypot(dx, dy), g = new THREE.Group();
      g.position.set(a[0], -a[1], 10); g.rotation.z = -Math.atan2(dx, -dy); k.sc.add(g);
      const seg = (r, y0, y1, m) => k.add(new THREE.CylinderGeometry(r, r, y1 - y0, 24), m, 0, (y0 + y1) / 2, 0, g);
      seg(4.4, 0, L - 12, 'bright'); seg(6.4, 0, 14, 'cap');
      for (let i = 0; i < 4; i++) seg(7, 50 + i * 9, 54 + i * 9, 'porc');
    },
    knob(k) { k.ball(18, 'red', 491.7, 408.7, 20); k.cyl(8, 423, 431, 'steel', 489, 6); },
  };
  for (const [n, a] of [['up', UP], ['lo', LO]]) a.forEach((t, i) => { BUILD[`${n}_${i}`] = (k) => { leaf(k, n, -1, t); leaf(k, n, 1, t); }; });

  function render(shot) {
    const k = stage(); BUILD[shot](k);
    const cam = shot.startsWith('up_') ? persp(405) : shot.startsWith('lo_') ? persp(910) : ortho();
    const sun = new THREE.DirectionalLight(0xffffff, 2.3); sun.position.set(W / 2 - 420, -H / 2 + 760, 700); sun.target.position.set(W / 2, -H / 2, 0);
    sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048); sun.shadow.bias = -.002; sun.shadow.normalBias = .6;
    Object.assign(sun.shadow.camera, { left: -600, right: 600, top: 700, bottom: -700, near: 10, far: 2500 });
    k.sc.add(sun, sun.target, new THREE.AmbientLight(0xffffff, 1.0));
    const pass = {}, shoot = (name) => { gl.setClearColor(0, 0); gl.render(k.sc, cam); pass[name] = canvas.toDataURL('image/png'); };
    const each = (f) => k.sc.traverse((o) => { if (o.isMesh) { o.material?.dispose(); o.material = f(o.userData); } });
    each(({ m, dim }) => m === 'front' ? new THREE.MeshBasicMaterial({ map: normal, color: new THREE.Color(dim, dim, dim) })
      : MAT[m][1] ? new THREE.MeshLambertMaterial({ color: MAT[m][0], emissive: MAT[m][0], emissiveIntensity: .45 })
        : new THREE.MeshPhongMaterial({ color: MAT[m][0], specular: 0x1c1d24, shininess: 14 }));
    shoot('col');
    each(({ m }) => new THREE.MeshBasicMaterial({ color: m === 'front' ? 0x00ff00 : MAT[m]?.[1] ? new THREE.Color(MAT[m][1], MAT[m][1], MAT[m][1]) : 0x000000 })); shoot('emi');
    each(({ id }) => new THREE.MeshBasicMaterial({ color: new THREE.Color((id % 16) * 16 / 255 + .02, Math.floor(id / 16) * 16 / 255 + .02, .5) })); shoot('id');
    k.sc.traverse((o) => { if (o.isMesh) { o.material.dispose(); o.geometry.dispose(); } }); sun.shadow.map?.dispose(); sun.dispose();
    return pass;
  }
  return { shots: Object.keys(BUILD), render };
}
