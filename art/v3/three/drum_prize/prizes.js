// Pokazy wygranych wielkiego bębna: jedna scena na nagrodę, update(t) – czysta funkcja czasu (30 kl./s).
// Zdarzenia (s) idą do manifestu: `hit` – kulminacja (wstrząs, błysk), `out` – początek wyjścia (tu wskakuje klik),
// `still` – klatka dla „Ogranicz ruch”.
import * as K from './prizekit.js';
import * as M from './models.js';
const { THREE, add, grp, mat, box, ball, tube, seg, lerp, clamp, smooth, outC, inC, backOut, wob, Drops, rng } = K;

const out = (g, t, a, b) => {  // wyjście: przysiad i zapadnięcie w punkt
  const u = seg(t, a, b);
  g.scale.setScalar(u <= 0 ? 1 : u < 0.3 ? 1 + 0.1 * (u / 0.3) : 1.1 * (1 - ((u - 0.3) / 0.7) ** 2) + 0.001);
  return u;
};
const land = (g, t) => { const w = wob(t + 0.03, 4, 12) * 0.12; g.scale.x *= 1 + w; g.scale.y *= 1 - w; };
const star = (parent, k = 'B') => {  // czteroramienny błysk
  const g = grp(parent), m = mat(k, K.FX + 1, { flat: true });
  add(g, box(2, 34, 1, 0.1), m); add(g, box(34, 2, 1, 0.1), m); add(g, box(6, 6, 1, 0.1), m);
  return g;
};
const glint = (name) => { const m = mat('B', K.FX, { flat: true }); m.uniforms.over.value = K.TOK.indexOf(name); return m; };  // płaska barwa po nazwie tokenu
const ring = (parent, k, dither) => add(parent, new THREE.RingGeometry(0.93, 1, 72), mat(k, K.FX, { flat: true, dither }));

// strumienie: każdy to sznur kropli o tej samej drodze i coraz późniejszym starcie (łuk chlustu); aim(i) → [kąt/π, prędkość]
const jets = (r, n, t0, len, aim, p, z = 1) => [...Array(n)].flatMap((_, i) => {
  const [a, s] = aim(i), w = 3 + r() * 3.4, d = r() * 0.04, vz = (r() - 0.3) * 60 * z, life = 0.5 + r() * 0.25;
  return [...Array(len)].map((__, j) => ({ p: [p[0] + (r() - 0.5) * 2, p[1] + (r() - 0.5) * 2, p[2]],
    v: [Math.cos(a * Math.PI) * s * (1 - j * 0.014), Math.sin(a * Math.PI) * s * (1 - j * 0.014), vz],
    t0: t0 + d + j * 0.011, r: w * (j ? 0.62 + 0.3 * Math.sin(j * 1.3 + i) ** 2 : 1.15) * (1 - j / len * 0.45), life }));
});

function blood() {
  const scene = new THREE.Scene(), g = grp(scene, 0, 4), T = { hit: 0.7, out: 1.3, end: 1.5 };
  const v = M.vise(g), h = M.heart(g), r = rng(7);
  g.rotation.set(0.10, 0, 0);
  h.g.position.x = 1;
  const gush = [...jets(r, 17, T.hit, 15, (i) => [0.5 + (i / 16 - 0.5) * 0.92, 120 + r() * 95], [0, 12, 10]),
    ...jets(r, 5, T.hit + 0.10, 22, (i) => [0.5 + (i / 4 - 0.5) * 0.2, 175 + r() * 40], [0, 8, 12])];
  for (let i = 0; i < 80; i++) {  // luźne krople
    const a = (0.5 + (r() - 0.5) * 1.15) * Math.PI, s = 60 + r() * 170;
    gush.push({ p: [(r() - 0.5) * 12, 6 + r() * 14, 8 + r() * 6], v: [Math.cos(a) * s, Math.sin(a) * s, (r() - 0.35) * 60],
      t0: T.hit + r() * 0.04, r: 1 + r() ** 2 * 3.4, life: 0.5 + r() * 0.35 });
  }
  const id = K.newPart(), red = mat(K.RED, id), drops = new Drops(scene, red, gush, { g: 330, stretch: 0.007 });
  const leak = new Drops(scene, red, [...Array(26)].map((_, i) => ({ p: [(i % 2 ? 1 : -1) * (15 + r() * 3), 14 - r() * 20, 14],
    v: [(i % 2 ? 1 : -1) * r() * 26, r() * 40, 20], t0: 0.2 + i * 0.019, r: 0.9 + r() * 1.3, life: 0.4 })), { g: 330 });
  const meat = new Drops(scene, red, [...Array(12)].map(() => ({ p: [(r() - 0.5) * 16, 4 + r() * 10, 12],
    v: [(r() - 0.5) * 190, 60 + r() * 130, 40], t0: T.hit, r: 2.4 + r() * 2.6, life: 0.75, m: mat(K.RED) })), { g: 360, spin: true, geo: box(2, 1.5, 1.6, 0.4) });
  const pools = [-1, 1].map((q) => {  // krew spływa po szczękach
    const p = grp(v.jaws[(q + 1) / 2], 0, 21, 12.8), m = mat('Dr');
    return [-4, 0.5, 4.6].map((x, i) => { const s = add(p, box(3 + (i % 2) * 1.4, 1, 1.6, 0.5), m, x, 0, 0); s.userData.l = [26, 38, 18][i]; return s; });
  }).flat();
  const cap = v.jaws.map((j) => add(j, box(16, 7, 27, 3), mat(K.RED), 0, 20.5, 0));
  return { T, scene, update(t) {
    const turns = [0.10, 0.28, 0.46].reduce((s, a) => s + smooth(seg(t, a, a + 0.14)), 0);  // trzy szarpnięcia korbą
    const sq = turns / 3, b = t - T.hit, hit = b >= 0;
    v.bar.rotation.x = -turns * 2.2 - (hit ? outC(seg(b, 0, 0.3)) * 5 : 0);
    const gap = 27 - sq * 7 - (hit ? backOut(seg(b, 0, 0.12)) * 8.5 : 0);
    v.jaws[1].position.x = gap + 1; v.jaws[0].position.x = -gap + 1;
    v.screw.scale.x = 1;
    const sh = hit ? 0 : sq * Math.sin(t * 90) * 0.9, bulge = seg(t, 0.55, T.hit);
    h.g.scale.set(1 - sq * 0.27, 1 + sq * 0.16 + bulge * 0.07, 1 + sq * 0.35 + bulge * 0.15);
    h.g.position.set(1 + sh, 3 + sq * 3, sq * 6);
    h.whole.visible = !hit;
    K.setColor(h.red, t > T.hit - 0.07 && !hit ? 'B' : null);
    h.tubes.visible = !hit;
    h.halves.forEach((q, i) => {
      const s = i ? 1 : -1, u = b;
      q.visible = hit && b < 0.62;
      q.position.set(s * (6 + 78 * u), 14 + 120 * u - 240 * u * u, 10 + 60 * u);
      q.rotation.set(u * 3, 0, -s * u * 5);
      q.scale.setScalar(0.9 - 0.55 * seg(b, 0.12, 0.62));
    });
    cap.forEach((c) => { c.visible = hit; });
    pools.forEach((p, i) => { const l = p.userData.l * outC(seg(b, 0.05 + (i % 3) * 0.06, 0.55)); p.visible = l > 1; p.scale.y = Math.max(l, 0.01); p.position.y = 2 - l / 2; });
    const s = out(g, t, T.out, T.end);
    land(g, t);
    g.position.y = 4 - wob(b, 7, 9) * 4;
    leak.at(t); drops.at(t, inC(s), [0, 0, 20]); meat.at(t, inC(s), [0, 0, 20]);
  } };
}

export const PRIZES = { big_blood: blood };
let cur;
export function open(id) {
  cur = PRIZES[id]();
  return { frames: Math.round(cur.T.end * K.FPS), T: cur.T };
}
export function frame(i) {
  cur.update(i / K.FPS);
  const b = K.shoot(cur.scene);
  let s = '';
  for (let k = 0; k < b.length; k += 8192) s += String.fromCharCode(...b.subarray(k, k + 8192));
  return btoa(s);
}
