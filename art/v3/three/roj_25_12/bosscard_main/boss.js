// AUDYTOR GENERALNY – ciało z sculpt.py + skrzydła, płaszcz, przepaska, ogony (wymiary ze sprite'a boss_main).
import { THREE, mat, glow, mesh, group, rnd } from './kit.js';
group('boss');
const skin = mat({ scale: [2.2, 3, 2.2], amp: .32, bump: .08, rough: .62, color: '#9c8894', tint: '#d8b4bc' });
const face = mat({ scale: [6, 6, 6], amp: .30, bump: .06, rough: .62, color: '#a08c94', tint: '#c79aa8' });
const horn = mat({ scale: [5, 5, 5], amp: .5, bump: .15, rough: .4, color: '#a3191d', tint: '#5a1a22' });
const iron = mat({ scale: [4, 4, 4], amp: .5, bump: .18, rough: .42, metal: .35, color: '#474055', tint: '#b8a0b0' });
const robe = mat({ scale: [3, 1.2, 3], amp: .4, bump: .10, rough: .85, color: '#302944', side: THREE.DoubleSide, tint: '#a890a8' });
const cloth = mat({ scale: [5, 1.4, 5], amp: .35, bump: .03, rough: .9, color: '#86606f', side: THREE.DoubleSide, tint: '#c8a0a8' });
const wing = mat({ leak: true, scale: [1.6, 1.6, 1.6], amp: .5, bump: .16, rough: .70, color: '#322a48', side: THREE.DoubleSide, tint: '#a890a0' });
const bone = mat({ scale: [3, 3, 3], amp: .5, bump: .15, rough: .6, color: '#4a4058', tint: '#a890a0' });
const metal = mat({ scale: [5, 5, 5], amp: .45, bump: .12, rough: .35, metal: .4, color: '#a08a92' });
const tie = mat({ scale: [5, 3, 5], amp: .4, bump: .1, rough: .7, color: '#a5181f', side: THREE.DoubleSide });

async function load(n, m) {
  const g = new THREE.BufferGeometry(), f = async (e, T) => new T(await (await fetch(`/raw/${n}.${e}`)).arrayBuffer());
  g.setAttribute('position', new THREE.BufferAttribute(await f('v', Float32Array), 3)); g.setAttribute('normal', new THREE.BufferAttribute(await f('n', Float32Array), 3)); g.setIndex(new THREE.BufferAttribute(await f('i', Uint32Array), 1));
  return mesh(g, m);
}
const grid = (nu, nv, fn, m, leak) => {
  const g = new THREE.PlaneGeometry(1, 1, nu, nv), p = g.attributes.position, L = new Float32Array(p.count);
  for (let j = 0, k = 0; j <= nv; j++) for (let i = 0; i <= nu; i++, k++) { const r = fn(i / nu, j / nv); p.setXYZ(k, r[0], r[1], r[2]); L[k] = r[3] || 0; }
  if (leak) g.setAttribute('leak', new THREE.BufferAttribute(L, 1)); g.computeVertexNormals(); return mesh(g, m);
};
const V = (a) => new THREE.Vector3(...a), lerp = (a, b, t) => a + (b - a) * t, sst = (a, b, x) => { const t = Math.min(1, Math.max(0, (x - a) / (b - a))); return t * t * (3 - 2 * t); };
function limb(m, pts, r0, r1, pow = 1, seg = 60) { // rura o zmiennej grubości
  const c = new THREE.CatmullRomCurve3(pts.map(V)), g = new THREE.TubeGeometry(c, seg, 1, 10), p = g.attributes.position, q = new THREE.Vector3(), o = new THREE.Vector3();
  for (let i = 0; i < p.count; i++) { const t = Math.floor(i / 11) / seg; c.getPointAt(t, o); q.fromBufferAttribute(p, i).sub(o).multiplyScalar(lerp(r0, r1, Math.pow(t, pow)) * (1 + .07 * Math.sin(t * 40))).add(o); p.setXYZ(i, q.x, q.y, q.z); }
  g.computeVertexNormals(); return mesh(g, m);
}
// ---------- skrzydła ----------
const Wr = [4.15, 9.35, -1.5];
const FING = [ // od nadgarstka: krawędź zewnętrzna, palce A-C, ramię do barku (= krawędź błony przy ciele)
  [Wr, [5.2, 9.1, -1.5], [6.5, 8.05, -1.2], [7.65, 6.3, -.8], [8.35, 4.2, -.3], [8.35, 2.1, .2], [7.75, .45, .6]],
  [Wr, [5.0, 8.4, -1.75], [5.9, 7.0, -1.6], [6.4, 5.5, -1.2], [6.42, 3.75, -.6]],
  [Wr, [4.45, 8.3, -1.9], [4.75, 6.9, -1.85], [4.7, 5.3, -1.5], [4.4, 3.85, -.9]],
  [Wr, [3.75, 8.4, -1.9], [3.6, 7.5, -1.85], [3.4, 6.5, -1.6], [3.15, 5.45, -1.2]],
  [Wr, [3.35, 8.25, -1.5], [2.3, 7.65, -1.0], [1.5, 7.0, -.75], [1.2, 5.9, -.7]]];
const REACH = [.66, .60, .60, .40];
for (const s of [-1, 1]) {
  const C = FING.map((f) => new THREE.CatmullRomCurve3(f.map(([x, y, z]) => new THREE.Vector3(x * s, y, z))));
  for (let k = 0; k < 4; k++) {
    const ph = rnd(0, 9);
    grid(44, 70, (u, v) => {
      const e = Math.pow(Math.sin(Math.PI * u), .55), rag = .022 * Math.sin(u * 23 + ph) + .016 * Math.sin(u * 51 + ph * 2) + .012 * Math.sin(u * 97);
      const t = v * (1 - (1 - REACH[k]) * e * 1 + rag * e), a = C[k].getPoint(t), b = C[k + 1].getPoint(t), bl = Math.sin(Math.PI * u) * Math.sin(Math.min(1, t * 1.15) * Math.PI * .85);
      const wr = .035 * Math.sin((u * 3 + v * 5) * 5 + ph) * Math.sin(Math.PI * u) + .025 * Math.sin(v * 37 + u * 9) * Math.sin(Math.PI * u) * v;
      return [lerp(a.x, b.x, u), lerp(a.y, b.y, u) + .1 * bl, lerp(a.z, b.z, u) - .55 * bl + wr, sst(.66, 1, v) * (.15 + .85 * Math.sin(Math.PI * u) ** 2) * (.6 + .4 * Math.sin(u * 17 + ph))];
    }, wing, true);
  }
  const f = (q) => q.map(([x, y, z]) => [x * s, y, z + .04]);
  limb(bone, f(FING[0]), .17, .035, .8); for (let k = 1; k < 4; k++) limb(bone, f(FING[k]), .12, .02, .8);
  limb(bone, f([[1.0, 7.1, -.8], [2.0, 7.55, -1.0], [3.2, 8.15, -1.45], [3.85, 8.85, -1.55], Wr]), .34, .19, 1);
  limb(bone, f([[4.3, 9.25, -1.5], [4.05, 9.62, -1.5], [3.72, 9.72, -1.42], [3.42, 9.45, -1.3]]), .21, .012, .9, 24);   // pazur nadgarstka
  mesh(new THREE.SphereGeometry(.27, 16, 12), bone, [Wr[0] * s, Wr[1], Wr[2]]);
}
// ---------- płaszcz: dwie poły od pasa, z przodu rozcięcie ----------
for (const s of [-1, 1]) grid(120, 60, (u, v) => {
  const a = lerp(.40, 3.25, u), fr = 1 - sst(0, .16, u), hem = .05 * Math.sin(u * 61) + .06 * Math.sin(u * 23 + s) + .035 * Math.sin(u * 140);
  const w = lerp(.98, 1, v), fl = .26 * v + 1.75 * Math.pow(v, 2.3), f = (.02 + .15 * v) * Math.sin(u * 34 + 2.2 * Math.sin(v * 2.4 + s) + s) + .05 * v * Math.sin(u * 71 + v * 4);
  const R = w + fl * (.82 + .25 * Math.sin(a)) + f, y = lerp(4.85, .02, v) + hem * v * v * (1 + fr);
  return [s * (Math.sin(a) * R + .12 * v * fr), Math.max(.03, y), Math.cos(a) * R * .78 - .05];
}, robe);
// nogi w półcieniu rozcięcia
for (const s of [-1, 1]) { limb(robe, [[s * .45, 4.6, .1], [s * .72, 2.6, .3], [s * .95, .5, .1]], .5, .30); limb(skin, [[s * .98, .5, .2], [s * 1.15, .22, .75], [s * 1.28, .14, 1.35]], .28, .20, 1, 16);
  for (let i = -1; i < 2; i++) limb(horn, [[s * 1.28 + i * .15, .17, 1.35], [s * 1.33 + i * .19, .16, 1.62], [s * 1.36 + i * .21, .03, 1.80]], .09, .012, 1, 10); }
// przepaska: długa, wystrzępiona, rozwidlona na dole
grid(40, 80, (u, v) => {
  const x = (u - .5) * 2, sp = .95 * (1 - Math.min(1, Math.abs(x + .04) / .34)), rag = .10 * Math.sin(u * 29) + .07 * Math.sin(u * 67 + 1), L = 4.25 - sp * 1 + rag - .16 * Math.abs(x);
  return [x * (.60 + .10 * v) + .06 * Math.sin(v * 4), 4.62 - v * L, .88 + .50 * v + .09 * Math.sin(x * 7 + v * 2.2) * (.3 + v) + .03 * Math.sin(v * 21 + x * 3) + .12 * v * (1 - x * x)];
}, cloth);
for (const s of [-1, 1]) grid(4, 60, (u, v) => [s * (.585 + .10 * v) + (u - .5) * .10 + .06 * Math.sin(v * 4), 4.60 - v * 3.9, .92 + .50 * v + .09 * Math.sin(s * 7 + v * 2.2) * (.3 + v) + .02], tie);
// klamra pasa = pieczęć audytu
mesh(new THREE.CylinderGeometry(.46, .50, .16, 10), metal, [0, 4.72, .86], [Math.PI / 2, 0, 0]); mesh(new THREE.TorusGeometry(.33, .05, 8, 28), iron, [0, 4.72, .96]);
for (let i = 0; i < 8; i++) mesh(new THREE.BoxGeometry(.035, .24, .05), iron, [Math.sin(i * .785) * .20, 4.72 + Math.cos(i * .785) * .20, .945], [0, 0, -i * .785]); mesh(new THREE.SphereGeometry(.11, 14, 10), tie, [0, 4.72, .95]);
// czerwona szarfa na mostku (czerwony pas ze sprite'a – urzędowy krawat)
mesh(new THREE.BoxGeometry(.26, .24, .16), tie, [0, 7.18, .60], [-.25, 0, 0]);
grid(8, 40, (u, v) => { const w = .11 + .13 * sst(0, .8, v) - .24 * sst(.86, 1, v); return [(u - .5) * 2 * w + .02 * Math.sin(v * 9), 7.08 - v * 1.62, .72 + .16 * Math.sin(v * 2.4) - .22 * v * v + .02 * Math.cos((u - .5) * 6)]; }, tie);
// ogon rozdwojony w dwie spirale przy dłoniach
for (const s of [-1, 1]) {
  const p = [[s * .6, 3.6, -1.2], [s * 1.9, 1.7, -.6], [s * 2.5, 2.6, .1]]; for (let i = 0; i <= 12; i++) { const a = 2.6 - i * .72, r = .62 * (1 - i / 15); p.push([s * (3.05 + Math.cos(a) * r), 2.45 + Math.sin(a) * r, .25 + i * .015]); }
  limb(bone, p, .22, .035, .7, 160);
}
// kolce kręgosłupa nad karkiem + oczy
for (const s of [-1, 1]) { const e = mesh(new THREE.SphereGeometry(.075, 14, 12), glow('#ff5a30', 2.4)), k = 1.12, y = .030, z = .465, c = Math.cos(.30), q = Math.sin(.30); e.position.set(s * .225 * k, 8.38 + (y * c - z * q) * k, .30 + (y * q + z * c) * k); e.scale.set(1.35, .60, .7); e.rotation.z = s * .42; }
export const bossReady = Promise.all([load('skin', skin), load('head', face), load('horns', horn), load('armor', iron)]);
