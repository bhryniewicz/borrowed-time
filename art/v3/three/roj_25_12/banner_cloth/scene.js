// Sztandar na mosiężnym drążku: jedna bryła opisana stanem (rozwinięty … zwinięty w pas, pas przesuwany o falę).
// Jednostka = 1 komórka grafiki (2 px ekranu), y w dół, płótno 450×180. Dwa przebiegi: jasność i numer części.
import * as THREE from 'three';

const W = 450, H = 180, SS = 4, CX = W / 2;
export const ROD_Y = 14, SOCK_Y = 31, PITCH = 52;
const ID = { cloth: 1, tab: 2, roll: 3, brass: 4, ring: 5, hole: 6 };
const lerp = (a, b, t) => a + (b - a) * t;

// stany: p = stopień zwinięcia, roll = [oś rulonu, promień], sock = skala gniazd, dx = przesunięcie pasa
const MORPH = [[0, 0, 0, 0], [.06, 149, 4.5, 0], [.2, 121, 5.8, 0], [.42, 93, 6.8, 0], [.68, 71, 7, .45], [.9, 55, 6.2, .8], [1.04, 46, 5, 1.08], [1, 48, 4.5, 1]];
const SHIFT = [[5, 2.2], [18, 3.6], [34, 3.4], [47, 2], [54, .8], [52, 0]];
const states = [
  ...MORPH.map(([p, roll, rr, sock], i) => ({ name: `morph${i}`, p, roll, rr, sock, dx: 0, gust: 0, turn: i / 7 * 2 })),
  ...SHIFT.map(([dx, gust], i) => ({ name: `shift${i}`, p: 1, roll: 48, rr: 4.5, sock: 1, dx, gust, turn: dx / 52 })),
].map((s) => ({ ...s, half: lerp(196, 168, s.p), rod: lerp(213, 186, s.p), rodR: lerp(4, 3, Math.min(1, s.p)), gear: lerp(11, 6.5, Math.min(1, s.p)) }));

/** Fałdy: składowa o okresie jednej fali (jedzie z pasem) + swobodne fałdy dużego płata. */
function height(x, y, s) {
  const k = 168 / s.half, u = (x * k + s.dx) / PITCH * Math.PI * 2, drop = Math.max(0, y - ROD_Y);
  const per = 1.5 * Math.cos(u + .4) + 1.0 * Math.sin(2 * u + drop * .02) + .45 * Math.sin(5 * u + 1);
  const n = x / s.half, d = drop / 150, big = 1 - Math.min(1, s.p);
  const calm = 1 - .72 * Math.exp(-((n / .72) ** 6) - (((y - 74) / 44) ** 6)) * big; // spokój pod napisem
  const wild = (6.5 * Math.sin(n * 13 + d * 1.6 + .6) + 3.4 * Math.sin(n * 23 - d * 2.3 + 2) + 1.6 * Math.sin(n * 47 + d * 3)) * (.35 + .85 * d);
  const squeeze = Math.sin(Math.PI * Math.min(1, Math.max(0, s.p))) * 1.6 * Math.sin(x * .33 + y * .03);
  const gust = s.gust * Math.sin(x * .075 + s.dx * .11 + y * .06);
  const nearRoll = s.roll ? 5 * Math.exp(-Math.max(0, s.roll - s.rr - y) / 5) : 0; // płótno wchodzi na rulon
  return per * (.7 + .3 * s.p) + wild * big * calm + squeeze + gust + nearRoll;
}

export function make() {
  const ren = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true });
  ren.setSize(W * SS, H * SS);
  ren.setClearColor(0, 1);
  ren.shadowMap.enabled = true;
  ren.shadowMap.type = THREE.PCFShadowMap;
  ren.toneMapping = THREE.NoToneMapping;
  ren.outputColorSpace = THREE.LinearSRGBColorSpace;
  const cam = new THREE.OrthographicCamera(-CX, CX, H / 2, -H / 2, 1, 600);
  cam.position.z = 300;
  ren.localClippingEnabled = true; // gniazda chowają się za bocznym zawinięciem
  const edge = [new THREE.Plane(new THREE.Vector3(1, 0, 0), 162), new THREE.Plane(new THREE.Vector3(-1, 0, 0), 162)];
  const mats = {};
  for (const k in ID) mats[k] = [k === 'brass' || k === 'ring'
    ? new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: .38, metalness: .15, side: THREE.DoubleSide })
    : new THREE.MeshStandardMaterial({ color: 0xffffff, roughness: 1, side: THREE.DoubleSide }),
  new THREE.MeshBasicMaterial({ color: new THREE.Color().setRGB(ID[k] / 255 * 20, 0, 0, THREE.LinearSRGBColorSpace), side: THREE.DoubleSide })];

  for (const k of ['ring', 'hole']) for (const m of mats[k]) m.clippingPlanes = edge;

  function build(s) {
    const g = new THREE.Group(), RZ = lerp(9, 5.5, Math.min(1, s.p)); // drążek bliżej pasa = krótszy cień
    const add = (geo, k, x, y, z, rot) => {
      const m = new THREE.Mesh(geo, mats[k][0]);
      m.position.set(x, H / 2 - y, z);
      if (rot) m.rotation.set(...rot);
      m.castShadow = m.receiveShadow = true;
      m.userData.k = k;
      g.add(m);
      return m;
    };
    const lathe = (prof, k, x, y, z, a = -Math.PI / 2) => add(new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(r, t)), 32), k, x, y, z, [0, 0, a]);
    // płótno
    const bot = s.roll || 174, h = bot - ROD_Y, geo = new THREE.PlaneGeometry(s.half * 2, h, Math.round(s.half * 2), Math.round(h));
    const P = geo.attributes.position;
    for (let i = 0; i < P.count; i++) P.setZ(i, height(P.getX(i), ROD_Y + h / 2 - P.getY(i), s));
    geo.computeVertexNormals();
    add(geo, 'cloth', 0, ROD_Y + h / 2, 0);
    // drążek, tuleje, groty z rogami
    add(new THREE.CylinderGeometry(s.rodR, s.rodR, s.rod * 2 - 20, 24), 'brass', 0, ROD_Y, RZ, [0, 0, Math.PI / 2]);
    for (const q of [-1, 1]) {
      const R = s.rodR, x = q * (s.rod - 12), a = -q * Math.PI / 2;
      lathe([[-7, R], [-7, R + 2], [-5, R + 2], [-4, R + .6], [-1, R + .6], [0, R + 2.6], [2, R + 2.6], [3, R * .7], [5, R * .7], [7, R + .8], [9, R * .7], [11.5, .1]].map(([t, r]) => [t, r]), 'brass', x, ROD_Y, RZ, a);
      const horn = new THREE.CatmullRomCurve3([[0, 0], [q * 3.4, 1.5], [q * 5, 5], [q * 3.6, 9]].map(([u, v]) => new THREE.Vector3(u, v * R / 4, 0)));
      add(new THREE.TubeGeometry(horn, 12, .95, 8), 'brass', x + q, ROD_Y - R - .5, RZ);
    }
    // szlufki jadą z pasem; przycięte do szerokości płótna
    const k = s.half / 168;
    for (let i = -4; i <= 5; i++) {
      const c = (i * PITCH - s.dx) * k, a = Math.max(c - 6.5, -s.half + 1), b = Math.min(c + 6.5, s.half - 1);
      if (b - a > 1.5) add(new THREE.CylinderGeometry(s.rodR + 1.6, s.rodR + 1.6, b - a, 24, 1), 'tab', (a + b) / 2, ROD_Y, RZ, [0, 0, Math.PI / 2]);
    }
    // koło zębate firmy na środku drążka
    const G = s.gear, sh = new THREE.Shape(), T = 8;
    for (let i = 0; i < T * 4; i++) {
      const an = (Math.floor(i / 4) + [.0, .14, .42, .56][i % 4]) / T * Math.PI * 2 - .28 * Math.PI * 2 / T, r = [0, 3].includes(i % 4) ? G * .78 : G;
      sh[i ? 'lineTo' : 'moveTo'](Math.cos(an) * r, Math.sin(an) * r);
    }
    add(new THREE.ExtrudeGeometry(sh, { depth: 3, bevelEnabled: true, bevelSize: .5, bevelThickness: .6, bevelSegments: 1 }), 'brass', 0, ROD_Y, 14, [0, 0, -s.turn * Math.PI / 4]);
    add(new THREE.CylinderGeometry(G * .5, G * .5, 3, 32), 'hole', 0, ROD_Y, 17.5, [Math.PI / 2, 0, 0]);
    // rulon na dole
    if (s.roll) {
      const prof = [], L = s.half + 2;
      for (let t = -L; t <= L; t += 2) prof.push([t, s.rr + .35 * Math.sin((t * 168 / s.half + s.dx) / PITCH * Math.PI * 4)]);
      lathe(prof, 'roll', 0, s.roll, 8);
      for (const q of [-1, 1]) lathe([[0, .1], [0, s.rr * .85], [2.5, s.rr * .85], [3, 1.4], [5, 1.4], [6, 2.3], [8, 2.3], [9, .1]], 'brass', q * L, s.roll, 8, -q * Math.PI / 2);
    }
    // boczne zawinięcia pasa – za nimi znikają gniazda
    if (s.p > .5) {
      const r = 5 * Math.min(1, (s.p - .5) * 2.2), top = ROD_Y + s.rodR, hh = s.roll - s.rr - top;
      for (const q of [-1, 1]) add(new THREE.CylinderGeometry(r, r * 1.1, hh, 24), 'roll', q * (s.half - r + .5), top + hh / 2, 6);
    }
    if (s.sock) for (let i = 0; i < 8; i++) {
      const x = ((i - 2.5) * PITCH - s.dx) * k;
      if (Math.abs(x) > s.half + 4) continue;
      add(new THREE.TorusGeometry(11.6 * s.sock, 1.7, 12, 48), 'ring', x, SOCK_Y, 3.6 + s.gust);
      add(new THREE.CircleGeometry(11.6 * s.sock, 40), 'hole', x, SOCK_Y, 3.8 + s.gust);
    }
    return g;
  }

  function shot(name, samples) {
    const s = states.find((q) => q.name === name), g = build(s), scene = new THREE.Scene();
    const hemi = new THREE.HemisphereLight(0xffffff, 0x777777, .85), sun = new THREE.DirectionalLight(0xffffff, 2.3);
    sun.castShadow = true;
    sun.shadow.mapSize.set(2048, 1024);
    Object.assign(sun.shadow.camera, { left: -240, right: 240, top: 110, bottom: -110, near: 1, far: 900 });
    sun.shadow.bias = -.002; sun.shadow.normalBias = .4;
    scene.add(g, hemi, sun, sun.target);
    const n = W * SS * H * SS, acc = new Float32Array(n), buf = new Uint8Array(n * 4), gl = ren.getContext();
    for (let i = 0; i < samples; i++) {
      const a = i * 2.39996, q = Math.sqrt((i + .5) / samples) * .3;
      sun.position.set(-.62 + Math.cos(a) * q, .72 + Math.sin(a) * q, .72).normalize().multiplyScalar(400);
      ren.render(scene, cam);
      gl.readPixels(0, 0, W * SS, H * SS, gl.RGBA, gl.UNSIGNED_BYTE, buf);
      for (let j = 0; j < n; j++) acc[j] += buf[j * 4];
    }
    const c = document.createElement('canvas');
    c.width = W * SS; c.height = H * SS;
    const t = c.getContext('2d'), im = t.createImageData(W * SS, H * SS);
    for (let j = 0; j < n; j++) {
      const y = H * SS - 1 - Math.floor(j / (W * SS)), i = (y * W * SS + j % (W * SS)) * 4;
      im.data[i] = im.data[i + 1] = im.data[i + 2] = acc[j] / samples; im.data[i + 3] = 255;
    }
    t.putImageData(im, 0, 0);
    g.traverse((m) => { if (m.isMesh) m.material = mats[m.userData.k][1]; });
    ren.render(scene, cam);
    const res = { lum: c.toDataURL(), id: ren.domElement.toDataURL() };
    g.traverse((m) => m.isMesh && m.geometry.dispose());
    return res;
  }
  return { states, shot };
}
