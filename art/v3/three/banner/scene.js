// Bordowy sztandar na wietrze: jeden długi płat (pas pod napis + postrzępiony koniec) w kadrze 1566×171 px ekranu.
// Jednostka sceny = 1 px ekranu; y w dół jak w grze. Fałdy to geometria (cień własny i rzucany), brzegi to maska.
import * as THREE from 'three';
import { fbm, mapTex, rng } from '../transitions/common.js';

const W = 1566, H = 171, SS = 2, TAIL = 1380;
const TOP = 17, BOT = 154; // brzegi tkaniny
const smooth = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); };

const N = 512, big = fbm(N, 5, 4, 4), small = fbm(N, 21, 16, 4);
const at = (g, x, y) => { // próbka szumu z interpolacją
  const u = ((x % N) + N) % N, v = ((y % N) + N) % N, i = Math.floor(u), j = Math.floor(v), a = u - i, b = v - j;
  const p = (q, r) => g[(r % N) * N + (q % N)];
  return (p(i, j) * (1 - a) + p(i + 1, j) * a) * (1 - b) + (p(i, j + 1) * (1 - a) + p(i + 1, j + 1) * a) * b;
};

/** Wysokość tkaniny: skośne fałdy ciągnięte wiatrem – ostry grzbiet, łagodny stok – ku końcowi gęstsze i głębsze. */
function height(x, y, left) {
  const tip = left ? 1 - smooth(0, W - TAIL + 260, x) : smooth(TAIL - 260, W, x);
  if (left) x += 3170; // inny kawałek płótna niż prawy koniec
  const n = at(big, x * 0.33, y * 0.6) - 0.5, m = at(big, x * 0.5 + 200, y * 1.1 + 90) - 0.5;
  const fold = (len, slant, ph, warp) => {
    const t = (x + y * slant + n * warp) / len + ph;
    const f = t - Math.floor(t);
    return f < 0.58 ? smooth(0, 0.58, f) : 1 - smooth(0.58, 1, f);
  };
  const v = y / H - 0.5;
  let z = 15 * fold(250, 0.95, 0.1, 210) * (0.55 + 0.9 * (at(big, x * 0.21 + 40, 11)));
  z += 6 * fold(97, 1.5, 0.4, 190) * smooth(0.42, 0.62, at(big, x * 0.4 + 310, y * 0.5 + 20));
  z += 13 * tip * fold(78, 0.55, 0.2, 110) + 3.5 * tip * fold(31, 0.9, 0.6, 130);
  z += 1.6 * fold(43, 2.1, 0.3, 260) * smooth(0.45, 0.65, at(big, x * 0.5 + 77, y * 0.4 + 140));
  z += 10 * m + 3 * (at(small, x * 0.9, y * 0.9) - 0.5);
  z += 9 * Math.cos(v * Math.PI); // lekkie wybrzuszenie – brzegi uciekają w cień
  return z;
}

/** Kształt: brzegi z drobnymi ubytkami, koniec w strzępach (najdłuższy tuż pod osią), luźne nitki. */
function silhouette(left) {
  const c = document.createElement('canvas');
  c.width = W * SS; c.height = H * SS;
  const g = c.getContext('2d'), r = rng(left ? 31 : 8), far = left ? 137 : 0;
  g.scale(SS, SS);
  if (left) { g.translate(W, 0); g.scale(-1, 1); } // lewy koniec: te same narzędzia, inne strzępy
  g.fillStyle = g.strokeStyle = '#fff';
  const edge = (x, s) => (at(big, x * 0.6 + far, s) - 0.5) * 9 + (at(small, x * 1.3 + far, s + 60) - 0.5) * 5;
  const up = [], down = [];
  for (let x = -10; x <= TAIL + 30; x += 2) {
    const wear = 0.6 + 1.2 * smooth(TAIL - 300, TAIL + 30, x);
    up.push([x, TOP + edge(x, 30) * wear]);
    down.push([x, BOT + edge(x, 200) * wear]);
  }
  // strzępy: [x, y] czubków i wcięć od góry do dołu
  const teeth = left ? [[1452, 22], [1418, 34], [1496, 44], [1474, 50], [1549, 61], [1490, 71], [1522, 82], [1455, 90],
    [1501, 103], [1530, 113], [1462, 122], [1438, 133], [1474, 145], [1420, 151]] : [[1428, 24], [1470, 31], [1441, 43], [1512, 52], [1466, 66], [1536, 76], [1504, 84], [1558, 97],
    [1484, 108], [1506, 117], [1446, 124], [1462, 135], [1412, 141], [1426, 150]];
  const tip = [];
  let prev = up[up.length - 1];
  for (const p of [...teeth, down[down.length - 1]]) { // postrzępiony odcinek między punktami
    const len = Math.hypot(p[0] - prev[0], p[1] - prev[1]), k = Math.max(2, Math.round(len / 4));
    for (let i = 1; i <= k; i++) {
      const t = i / k, j = i < k ? 1 : 0;
      const bow = Math.sin(t * Math.PI) * 3;
      tip.push([prev[0] + (p[0] - prev[0]) * t + (r() - 0.5) * 6 * j - bow, prev[1] + (p[1] - prev[1]) * t + (r() - 0.5) * 2.4 * j]);
    }
    prev = p;
  }
  g.beginPath();
  [...up, ...tip, ...down.reverse()].forEach((p, i) => (i ? g.lineTo(...p) : g.moveTo(...p)));
  g.closePath();
  g.fill();
  g.globalCompositeOperation = 'destination-out'; // rozdarcia wzdłuż osnowy i dziurki
  const rip = (x, y, len, w, dy) => {
    g.beginPath(); g.moveTo(x, y);
    g.quadraticCurveTo(x - len * 0.5, y + dy * 0.4 - w, x - len, y + dy);
    g.quadraticCurveTo(x - len * 0.5, y + dy * 0.6 + w, x, y + w * 1.2);
    g.fill();
  };
  if (left) { rip(1422, 34, 66, 2.4, 5); rip(1492, 71, 104, 3.0, -2); rip(1458, 90, 52, 2.4, 3); rip(1440, 133, 70, 2.6, -4); }
  else { rip(1444, 43, 74, 2.6, 4); rip(1470, 66, 92, 3.0, 2); rip(1488, 108, 84, 2.8, -3); rip(1448, 125, 60, 2.2, -5); }
  for (const [x, y, a, b] of left ? [[1404, 112, 4.4, 2.2], [1388, 47, 3, 1.8]] : [[1392, 58, 5, 2.4], [1356, 131, 4, 2.2], [1421, 92, 3.4, 1.8], [1290, 33, 2.6, 1.6]]) {
    g.beginPath(); g.ellipse(x, y, a, b, 0.4, 0, 7); g.fill();
  }
  g.globalCompositeOperation = 'source-over';
  g.lineCap = 'round';
  const thread = (x, y, dx, dy) => {
    g.lineWidth = 0.9 + r() * 0.7;
    g.beginPath(); g.moveTo(x, y);
    g.bezierCurveTo(x + dx * 0.4, y + dy * 0.1 + (r() - 0.5) * 5, x + dx * 0.7, y + dy + (r() - 0.5) * 5, x + dx, y + dy);
    g.stroke();
  };
  for (const [x, y] of teeth) if (r() < 0.8) thread(x - 5, y, 9 + r() * 12, (r() - 0.35) * 9);
  for (let i = 0; i < 26; i++) { // nitki z dolnego i górnego brzegu
    const x = 30 + r() * (TAIL - 30), low = r() < 0.72;
    thread(x, (low ? BOT : TOP) + edge(x, low ? 200 : 30) * 0.6 + (low ? -2 : 2), (r() - 0.3) * 16, (low ? 1 : -1) * (3 + r() * 6));
  }
  return c;
}

export function make() {
  const ren = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
  ren.setSize(W * SS, H * SS);
  ren.setClearColor(0, 0);
  ren.shadowMap.enabled = true;
  ren.shadowMap.type = THREE.PCFShadowMap;
  ren.toneMapping = THREE.NoToneMapping;
  const cam = new THREE.OrthographicCamera(0, W, 0, -H, 1, 600);
  cam.position.z = 300;
  const scene = new THREE.Scene();
  let shape = null;

  const geo = new THREE.PlaneGeometry(W, H, W / 2, Math.ceil(H / 2));
  geo.translate(W / 2, -H / 2, 0);
  const p = geo.attributes.position;
  let side = null;
  const build = (left) => {
    if (side === left) return;
    side = left;
    shape = silhouette(left);
    for (let i = 0; i < p.count; i++) p.setZ(i, height(p.getX(i), -p.getY(i), left));
    p.needsUpdate = true;
    geo.computeVertexNormals();
  };

  // plamy zużycia (splot dokłada pack.py, już w pikselach pliku)
  const dirt = mapTex(512, (i) => {
    const v = 0.74 + 0.52 * (big[i] - 0.5) * 1.7 + 0.24 * (small[i] - 0.5);
    return [v, v * 0.97, v];
  }, true);
  dirt.repeat.set(W / 700, H / 420);
  const cloth = new THREE.MeshStandardMaterial({
    color: 0x7a2440, map: dirt, roughness: 0.92, metalness: 0, side: THREE.DoubleSide,
  });
  const mesh = new THREE.Mesh(geo, cloth);
  mesh.castShadow = mesh.receiveShadow = true;
  scene.add(mesh, new THREE.HemisphereLight(0xc9a6c4, 0x4a2a40, 1.5));
  const sun = new THREE.DirectionalLight(0xffd9cf, 2.7);
  sun.castShadow = true;
  sun.shadow.mapSize.set(4096, 1024);
  Object.assign(sun.shadow.camera, { left: -900, right: 900, top: 200, bottom: -200, near: 1, far: 1600 });
  sun.shadow.bias = -0.002; sun.shadow.normalBias = 0.6;
  sun.target.position.set(W / 2, -H / 2, 0);
  scene.add(sun, sun.target);

  const flat = document.createElement('canvas');
  flat.width = W * SS; flat.height = H * SS;
  function shot(kind, samples, left) {
    build(left);
    if (kind === 'mask') return shape.toDataURL('image/png');
    const acc = new Float32Array(W * SS * H * SS * 3), gl = ren.getContext(), buf = new Uint8Array(W * SS * H * SS * 4);
    const r = rng(3);
    for (let s = 0; s < samples; s++) { // duże okno światła z lewej-góry = miękki cień
      const a = r() * Math.PI * 2, q = Math.sqrt(r()) * 0.34;
      const d = new THREE.Vector3(-0.72 + Math.cos(a) * q, 0.62 + Math.sin(a) * q, 0.62).normalize().multiplyScalar(800);
      sun.position.copy(sun.target.position).add(d);
      ren.render(scene, cam);
      gl.readPixels(0, 0, W * SS, H * SS, gl.RGBA, gl.UNSIGNED_BYTE, buf);
      for (let i = 0, j = 0; i < buf.length; i += 4) { acc[j++] += buf[i]; acc[j++] += buf[i + 1]; acc[j++] += buf[i + 2]; }
    }
    const g = flat.getContext('2d'), im = g.createImageData(W * SS, H * SS);
    for (let y = 0; y < H * SS; y++) for (let x = 0; x < W * SS; x++) {
      const i = (y * W * SS + x) * 4, j = ((H * SS - 1 - y) * W * SS + x) * 3;
      for (let k = 0; k < 3; k++) im.data[i + k] = acc[j + k] / samples;
      im.data[i + 3] = 255;
    }
    g.putImageData(im, 0, 0);
    return flat.toDataURL('image/png');
  }
  return { shot };
}
