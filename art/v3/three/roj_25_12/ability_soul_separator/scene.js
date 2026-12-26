// ROZDARCIE (Separator Dusz): zjawa wydarta ze stwora. 1 jednostka = 1 komórka (2x2 px pliku), (0,0) = kotwica, y w górę.
// Każda klatka = dwa przebiegi: _id (R = część, G = rozjaśnienie) i _nor (normalne); światło i paleta w pack.py.
import * as THREE from 'three';
THREE.ColorManagement.enabled = false;
const S = 6, ID = { soul: 1, smoke: 2, thread: 3, eye: 4, core: 5, tear: 6 };
const V = (x, y, z = 0) => new THREE.Vector3(x, y, z), TAU = Math.PI * 2;
// taśmy: rozmiar w komórkach i kotwica (od lewej-góry) - te same liczby w pack.py
const TAPES = { rip: { w: 80, h: 64, ax: 26, ay: 40, n: 10 }, soul: { w: 52, h: 32, ax: 36, ay: 16, n: 6 }, splash: { w: 64, h: 64, ax: 32, ay: 34, n: 8 } };
let seed = 1; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647;
const lerp = (a, b, t) => a + (b - a) * t;

function kit(root) {
  const ball = new THREE.SphereGeometry(1, 20, 14);
  const blob = (p, r, id, glow = .5, sy = 1, sx = 1) => {
    const m = new THREE.Mesh(ball); m.position.copy(p); m.scale.set(r * sx, r * sy, r); m.userData = { id, glow }; root.add(m); return m;
  };
  // łańcuch kul po krzywej: gładka bryła o zmiennej grubości
  const tube = (pts, rad, id, glow = () => .5) => {
    const c = new THREE.CatmullRomCurve3(pts), n = Math.max(30, Math.ceil(c.getLength() * 2.2));
    for (let i = 0; i <= n; i++) { const t = i / n; blob(c.getPoint(t), Math.max(.32, rad(t)), id, glow(t)); }
    return c;
  };
  const prof = (k) => (t) => { let i = 0; while (i < k.length - 2 && t > k[i + 1][0]) i++; const [a, ra] = k[i], [b, rb] = k[i + 1], u = Math.min(1, Math.max(0, (t - a) / (b - a))); return lerp(ra, rb, u * u * (3 - 2 * u)); };
  // zjawa: głowa w h, twarz obrócona o look (-1..1), ogon = lista punktów
  const ghost = ({ h, r = 7, look = .35, tilt = 0, tail, body, scream = 1, arms = [], strands = [], eyeW = 1 }) => {
    const H = V(h[0], h[1], 3);
    tube([H, ...tail.map((p) => V(...p))], prof(body), ID.soul, (t) => .5 - .2 * t);
    blob(H, r, ID.soul, .56, 1.1, .96);
    const face = (dx, dy, w, hh, id, rot = 0) => {                  // oczodół / usta na przodzie głowy
      const c = Math.cos(tilt), s = Math.sin(tilt), x = dx + look * r * .42, y = dy;
      const m = blob(V(H.x + x * c - y * s, H.y + x * s + y * c, H.z + r + 2), 1, id); m.scale.set(w, hh, .5); m.rotation.z = tilt + rot;
    };
    face(-r * .38, r * .2, r * .2 * eyeW, r * .38, ID.eye, -.45); face(r * .42, r * .2, r * .18 * eyeW, r * .38, ID.eye, .45);
    if (scream > 0) face(r * .02, -r * (.42 + .16 * scream), r * .2, r * .36 * scream, ID.eye);
    for (const a of arms) tube(a.map((p) => V(p[0], p[1], p[2] ?? 6)), prof([[0, 2.5], [.6, 1.7], [.85, 1.9], [1, .5]]), ID.soul, () => .6);
    for (const a of strands) tube(a.map((p) => V(p[0], p[1], p[2] ?? 0)), prof([[0, 3], [.5, 1.6], [1, .3]]), ID.soul, (t) => .36 - .1 * t);
  };
  const thread = (pts, r = .5) => tube(pts.map((p) => V(p[0], p[1], 8)), () => r, ID.thread, () => .8);
  // rana: pionowa, poszarpana szczelina zieleni z jasnym środkiem
  const wound = (k, w) => {
    const z = 10, P = [[1.5, 9], [-1.2, 4.5], [1, 1], [-1.4, -3], [.6, -8]].map(([x, y]) => V(x * k, y * k, z));
    tube(P, (t) => Math.sin(Math.PI * Math.min(1, Math.max(0, t * .96 + .02))) * w, ID.tear);
    if (w > 1.5) tube(P.map((p) => p.clone().setZ(z + 4)), (t) => Math.sin(Math.PI * t) * w * .45, ID.core);
  };
  const puff = (x, y, r, z = 0, glow = .5) => { blob(V(x, y, z), r, ID.smoke, glow); blob(V(x - r * .55, y - r * .3, z + .5), r * .68, ID.smoke, glow); blob(V(x + r * .6, y - r * .15, z), r * .6, ID.smoke, glow); };
  return { blob, tube, prof, ghost, thread, wound, puff };
}

const F = {
  rip(k, K) {
    const spray = (d, r) => { seed = 11; for (let i = 0; i < 7; i++) { const a = -.7 + i * .62 + rnd() * .3, q = d * (.7 + rnd() * .6); if (r * (.6 + rnd() * .7) > .5) K.blob(V(Math.cos(a) * q, Math.sin(a) * q * .9, 9), r * (.6 + rnd() * .7), i % 3 ? ID.smoke : ID.core); } };
    // dłonie zapierają się o brzeg rany w kl. 1-2
    if (k === 0) { K.wound(1, 2); K.blob(V(5, 6, 12), .9, ID.core); K.blob(V(-5, -4, 12), .8, ID.core); }
    if (k === 1) { K.wound(1.05, 3.2); K.ghost({ h: [7, 3], r: 5, tail: [[3, 1], [0, 0]], body: [[0, 5], [1, 3]], look: .6, scream: .8, arms: [[[3, 3, 12], [7, 9, 13], [11, 8, 14]], [[3, -2, 12], [8, -5, 13], [12, -3, 14]]] }); }
    if (k === 2) { K.wound(1.1, 3); K.ghost({ h: [17, 9], r: 6.4, tail: [[11, 5], [5, 2], [0, 0]], body: [[0, 6.4], [.3, 5.8], [.7, 3.4], [1, 2.6]], look: .7, tilt: .1, scream: 1.3, arms: [[[14, 8], [17, 17], [24, 19]], [[13, 2], [20, -1], [26, 2]]] }); spray(9, 1.4); }
    if (k === 3) { K.wound(1.15, 2.9); K.ghost({ h: [31, 19], r: 7.4, tail: [[26, 12], [16, 6], [7, 1], [0, 0]], body: [[0, 7.4], [.22, 6.8], [.5, 3], [.75, 1.6], [1, 2]], look: .5, tilt: .05, scream: 1.7, eyeW: 1.15, arms: [[[26, 17], [23, 25], [27, 32]], [[33, 12], [41, 11], [47, 15]]], strands: [[[29, 13], [26, 5], [20, 2]]] }); spray(14, 1.9); }
    const hov = (h, th, o = {}) => {        // zjawa wisi, dół w strzępach, nić biegnie do rany
      const [x, y] = h, s = o.s ?? 0;
      K.ghost({ h, r: 7.4, tail: [[x - 1, y - 8], [x - 3 + s, y - 16], [x - 7 + s * 1.6, y - 21]], body: [[0, 7.4], [.35, 7], [.7, 3.6], [1, .6]], look: .3, scream: o.scream ?? 1, tilt: o.tilt ?? 0,
        arms: o.arms ?? [[[x - 5, y - 6], [x - 11, y - 8 + s], [x - 14, y - 4 + s]], [[x + 5, y - 6], [x + 11, y - 7 - s], [x + 14, y - 3 - s]]],
        strands: [[[x + 3, y - 9], [x + 5 + s, y - 15], [x + 3 + s * 1.7, y - 20]], [[x - 3, y - 9], [x - 7 + s, y - 13], [x - 11 + s * 1.4, y - 15]]] });
      if (th) K.thread(th);
    };
    if (k === 4) { K.wound(.95, 2); hov([33, 21], [[27, 4], [18, 5], [9, 1], [0, 0]], { s: -2, scream: 1.4 }); spray(18, 1.1); }
    if (k === 5) { K.wound(.8, 1.5); hov([32, 19], [[25, -1], [17, -3], [8, -3], [0, 0]], { s: 0 }); }
    if (k === 6) { K.wound(.75, 1.4); hov([32, 18], [[26, -2], [18, 0], [9, -4], [0, 0]], { s: 2 }); }
    if (k === 7) { K.wound(.7, 1.3); hov([33, 19], [[26, 0], [17, 0], [8, 0], [0, 0]], { s: 0, tilt: -.12, scream: .5 }); }
    if (k === 8) {                           // nić pęka
      K.wound(.55, 1); hov([34, 19], null, { s: 1, tilt: -.2, scream: 1.2, arms: [[[29, 13], [24, 9], [20, 12]], [[39, 14], [46, 15], [50, 18]]] });
      K.thread([[25, -1], [22, 3], [18, 2]]); K.thread([[0, 0], [5, 2], [8, -2], [10, 1]]); for (const [x, y] of [[13, 3], [15, -2], [12, -3]]) K.blob(V(x, y, 9), .9, ID.core);
    }
    if (k === 9) {                           // rusza: ten sam układ co pierwsza klatka lotu
      K.wound(.35, .8); flight(K, 35, 18, 0, .5); for (const [x, y, r] of [[3, 5, 1.2], [7, 3, .8]]) K.blob(V(x, y, 9), r, ID.smoke);
    }
  },
  soul(k, K) { flight(K, 0, 0, k / 6 * TAU, 1); seed = 5; for (let i = 0; i < 5; i++) { const u = ((k / 6) + i / 5) % 1; K.blob(V(-14 - u * 18, Math.sin(i * 2.4) * 7 + u * 2, 2), 1.7 * (1 - u) + .3, ID.smoke, .5); } },
  splash(k, K) {
    const ring = (R, r, n, up, wob, sq = .82) => { seed = 23; for (let i = 0; i < n; i++) { const a = i / n * TAU + rnd() * .35, q = R * (1 - wob / 2 + rnd() * wob); K.puff(Math.cos(a) * q, Math.sin(a) * q * sq + up, r * (.65 + rnd() * .6), rnd() * 6, .4 + rnd() * .2); } };
    const rays = (R0, R1, w, id, n = 8) => { for (let i = 0; i < n; i++) { const a = i / n * TAU + .2, l = i % 2 ? .72 : 1; K.tube([V(Math.cos(a) * R0, Math.sin(a) * R0, 14), V(Math.cos(a) * (R0 + R1 * l) / 2, Math.sin(a) * (R0 + R1 * l) / 2, 14), V(Math.cos(a) * R1 * l, Math.sin(a) * R1 * l, 14)], (t) => w * (1 - t), id); } };
    // język dymu: łeb odlatuje na zewnątrz i w górę, falisty ogon zostaje bliżej środka i niżej; każdy ma inną długość
    const curl = (R, r, n, up, ph, len) => { seed = 23; for (let i = 0; i < n; i++) {
      const a = i / n * TAU + rnd() * .5, q = R * (.6 + rnd() * .42), th = r * (.55 + rnd() * .8), L = len * (.6 + rnd() * .8), s = rnd() < .5 ? -1 : 1, x = Math.cos(a) * q, y = Math.sin(a) * q * .72 + up, P = [];
      for (let j = 0; j <= 5; j++) { const u = j / 5; P.push(V(x * (1 - .35 * u) + s * Math.sin(u * 5 + ph) * (1 + 2.2 * u), y - L * u - Math.max(0, y) * .2 * u, (i % 3) * 3)); }
      K.tube(P, (t) => th * (1 - t) ** .8 * (t < .12 ? .75 + t * 2 : 1), ID.smoke, (t) => .56 - .24 * t);
    } };
    if (k === 0) { K.ghost({ h: [-5, 0], r: 7, tail: [[-12, 1], [-19, 0], [-28, 3]], body: [[0, 7], [.3, 5.6], [.7, 2.6], [1, .5]], look: .9, scream: 1.5 }); K.blob(V(3, 0, 16), 2.6, ID.core); }
    if (k === 1) { ring(9, 4.5, 8, 0, .3); rays(4, 25, 2.4, ID.core); K.blob(V(0, 0, 18), 7, ID.core); for (const [y, r] of [[2, 2.6], [-3, 2]]) K.tube([V(-10, y, 5), V(-18, y * 2, 5), V(-25, y * 2.4, 5)], (t) => r * (1 - t), ID.soul); }
    if (k === 2) { ring(15, 5.6, 11, 1, .35); ring(7, 4.6, 6, 0, .3); rays(17, 29, 1.2, ID.core); K.blob(V(0, 0, 18), 4, ID.core); }
    if (k === 3) { curl(24, 5.6, 11, 4, 0, 9); ring(9, 4, 5, 2, .5); face(K, 0, 5, 1); }
    if (k === 4) { curl(26, 4.6, 11, 7, .7, 12); ring(8, 3, 4, 6, .5); face(K, 0, 9, .85); }
    if (k === 5) { curl(26, 3.4, 10, 9, 1.4, 14); }
    if (k === 6) { curl(25, 2.2, 9, 11, 2.1, 14); }
    if (k === 7) { curl(25, 1.1, 7, 13, 2.8, 10); }
  },
};
// twarz zjawy rozpływająca się w dymie
function face(K, x, y, k) { K.blob(V(x, y, 14), 7.5 * k, ID.smoke, .62, 1.05); for (const [dx, dy, w, h] of [[-2.6, 1.6, 1.5, 2.3], [2.6, 1.6, 1.5, 2.3], [0, -3.4, 1.3, 1.9]]) { const m = K.blob(V(x + dx * k, y + dy * k, 24), 1, ID.eye); m.scale.set(w * k, h * k, .5); } }
// lot w prawo; ph = faza falowania ogona, len = długość smugi
function flight(K, x, y, ph, len) {
  const w = (q, a) => a * Math.sin(ph - q), L = 26 * len;
  K.ghost({ h: [x, y], r: 7.2, look: .85, scream: 1.3, tail: [[x - L * .3, y + w(.8, 1)], [x - L * .62, y + w(2, 2.6)], [x - L, y + w(3.4, 4.6)]], body: [[0, 7.2], [.28, 6.4], [.65, 3], [1, .5]],
    arms: [[[x - 2, y + 4, 7], [x + 5, y + 8 + w(1, .8), 8], [x + 12, y + 6 + w(1, 1.2), 9]], [[x - 2, y - 5, 7], [x + 5, y - 8 + w(2, .8), 8], [x + 12, y - 6 + w(2, 1.2), 9]]],
    strands: [[[x - L * .25, y + 4], [x - L * .55, y + 7 + w(2.4, 1.6)], [x - L * .85, y + 7 + w(3.6, 3)]], [[x - L * .25, y - 4], [x - L * .5, y - 7 + w(2.2, 1.6)], [x - L * .75, y - 8 + w(3.4, 3)]]] });
}

const gl = new THREE.WebGLRenderer({ antialias: false, alpha: true, preserveDrawingBuffer: true });
gl.outputColorSpace = THREE.LinearSRGBColorSpace; gl.setClearColor(0, 0);
window.names = Object.entries(TAPES).flatMap(([t, c]) => Array.from({ length: c.n }, (_, k) => t + k));
window.render = (name) => {
  const t = name.slice(0, -1), c = TAPES[t], sc = new THREE.Scene(); F[t](+name.slice(-1), kit(sc));
  gl.setSize(c.w * S, c.h * S, false);
  const cam = new THREE.OrthographicCamera(-c.ax, c.w - c.ax, c.ay, c.ay - c.h, -100, 100); cam.position.z = 50;
  const out = {}, nor = new THREE.MeshNormalMaterial();
  for (const pass of ['id', 'nor']) {
    sc.traverse((m) => { if (m.isMesh) m.material = pass === 'nor' ? nor : new THREE.MeshBasicMaterial({ color: new THREE.Color(m.userData.id / 16, m.userData.glow, 0) }); });
    gl.render(sc, cam); out[pass] = gl.domElement.toDataURL('image/png');
  }
  return out;
};
window.ready = true;
