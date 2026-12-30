// Podmalówki G6 (30.12.2026): nowe symbole automatów – zawór na rurze i list gończy (bębny 3×3), sterta zaworów
// i super jackpot (wielki bęben bonusu). Klocki: /kit.js, komórki i czaszka Szefa: /g3.js (G3).
import * as THREE from 'three';
import { smooth } from '/kit.js';
import { Cells, skull } from '/g3.js';
import { tube as taper } from '/prizekit.js';

const TAU = Math.PI * 2;
const RED = { ramp: 'red' }, STEEL = { ramp: 'steel' };

/** Koło zaworu jak w ikonie waluty (osiem garbów, cztery szprychy, stalowa nakrętka), pełna bryła: przód = +z grupy. */
function wheel(k, to, part, o = {}) {
  const R = 0.80, r = o.r ?? 0.155, g = new THREE.TorusGeometry(R, r, 32, 192), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i), y = p.getY(i), d = Math.hypot(x, y), a = Math.atan2(y, x), f = (d + (d > R ? 0.07 : 0.02) * Math.cos(8 * a)) / d;
    p.setXY(i, x * f, y * f);
  }
  g.computeVertexNormals();
  k.add(g, { ...RED, to, part, tone: o.tone });
  for (const a of [0, Math.PI / 2])
    k.add(new THREE.CylinderGeometry(0.115, 0.115, 1.5, 32), { ...RED, to, part, rot: [0, 0, a + (o.spin ?? 0)], tone: o.tone });
  k.turn([[0, 0.2], [0.2, 0.2], [0.29, 0.13], [0.31, 0], [0.31, -0.2]], { ...RED, to, part, tone: o.tone });
  const hex = Array.from({ length: 6 }, (_, i) => [0.19 * Math.cos(i * TAU / 6), 0.19 * Math.sin(i * TAU / 6)]);
  k.plate(hex, { ...STEEL, to, part: part + 1, h: 0.12, bevel: 0.035, pos: [0, 0, 0.2] });
  if (!o.plain) k.ball(0.09, { ...STEEL, to, part: part + 2, pos: [0, 0, 0.36], tone: 1.2, scale: [1, 1, 0.6] });
}

export const ICONS = {
  // zawór na kawałku rury, lekko z góry i z boku – obrys inny niż okrągła Pieczęć
  scrap(k) {
    k.root.scale.setScalar(0.88);  // koło mieści się w kadrze
    const tube = (r, len, pos, rot, o) => k.add(new THREE.CylinderGeometry(r, r, len, 64), { ...o, pos, rot });
    const side = [0, 0, Math.PI / 2];
    tube(0.27, 1.9, [0, -0.78, 0], side, { ...STEEL, part: 1 });
    for (const s of [-1, 1]) {
      tube(0.40, 0.17, [s * 0.86, -0.78, 0], side, { ...STEEL, part: 3 + s });
      tube(0.40, 0.12, [s * 0.68, -0.78, 0], side, { ...STEEL, part: 8 + s, tone: 0.8 });
    }
    k.ball(0.40, { ...STEEL, part: 5, pos: [0, -0.74, 0.02], scale: [1.05, 0.95, 1] });
    tube(0.21, 0.34, [0, -0.36, 0.05], [0, 0, 0], { ...STEEL, part: 6 });
    k.add(new THREE.CylinderGeometry(0.30, 0.30, 0.13, 6), { ramp: 'gold', part: 10, pos: [0, -0.27, 0.08], rot: [0.25, 0.3, 0] });
    tube(0.10, 0.3, [0, -0.17, 0.05], [0, 0, 0], { ...STEEL, part: 11 });
    const g = new THREE.Group();
    g.position.set(0, 0.50, 0.5);
    g.rotation.set(-0.72, 0.16, 0.10);
    k.root.add(g);
    wheel(k, g, 12, { spin: 0.42, plain: true });
  },

  // list gończy: pergamin na gwoździu, czarna rogata sylwetka z czerwonymi oczami, lakowa pieczęć nagrody na wstędze
  wanted(k) {
    const g = new THREE.Group();
    g.rotation.z = 0.05;
    k.root.add(g);
    const o = (p, z, e) => ({ to: g, part: p, pos: [0, 0, z], bevel: 0, h: 0.02, ...e });
    k.plate([[-0.76, 1.0], [-0.50, 1.03], [-0.44, 0.97], [-0.1, 1.02], [0.3, 1.0], [0.36, 1.05], [0.78, 1.01], [0.80, 0.62], [0.74, 0.55], [0.79, 0.1],
      [0.76, -0.40], [0.80, -0.62], [0.76, -1.0], [0.44, -1.03], [0.38, -0.95], [0.08, -1.02], [-0.30, -0.99], [-0.42, -1.04], [-0.52, -0.98], [-0.80, -1.0],
      [-0.77, -0.6], [-0.70, -0.5], [-0.78, -0.1], [-0.76, 0.5], [-0.80, 0.6]], { to: g, ramp: 'paper', part: 1, h: 0.05, bevel: 0.03 });
    k.plate([[-0.80, -1.0], [-0.50, -0.98], [-0.79, -0.66]], o(2, 0.09, { ramp: 'cloth', tone: 0.6, h: 0.05, bevel: 0.02 }));  // podwinięty róg
    const frame = [[-0.62, 0.72], [0.62, 0.72], [0.62, -0.48], [-0.62, -0.48]], inn = frame.map(([x, y]) => [x * 0.93, (y - 0.12) * 0.93 + 0.12]);
    k.plate(frame, o(1, 0.085, { ramp: 'cloth', tone: 0.6, holes: [inn] }));  // ramka portretu
    const m = (p) => [...p, ...p.slice().reverse().filter(([x]) => x).map(([x, y]) => [-x, y])];
    k.plate(m([[0, 0.24], [0.16, 0.24], [0.26, 0.34], [0.40, 0.42], [0.47, 0.64], [0.55, 0.44], [0.50, 0.24], [0.34, 0.10], [0.27, 0.05], [0.27, -0.08], [0.18, -0.21],
      [0.24, -0.27], [0.46, -0.32], [0.57, -0.47], [0, -0.47]]), o(3, 0.11, { ramp: 'ink' }));
    for (const s of [-1, 1]) k.plate([[s * 0.05, 0.0], [s * 0.21, 0.12], [s * 0.19, -0.01], [s * 0.10, -0.05]], o(3, 0.16, { ramp: 'green' }));
    for (const [x0, x1, y] of [[-0.58, -0.10, -0.64], [-0.40, -0.12, -0.78]])  // kreski w miejscu tekstu
      k.plate([[x0, y], [x1, y + 0.01], [x1, y - 0.05], [x0, y - 0.05]], o(1, 0.085, { ramp: 'cloth', tone: 0.6 }));
    for (const s of [-1, 1])  // wstęga pod pieczęcią
      k.plate([[0.30 + s * 0.02, -0.66], [0.30 + s * 0.26, -0.72], [0.30 + s * 0.34, -1.12], [0.30 + s * 0.20, -1.04], [0.30 + s * 0.08, -1.14]],
        { to: g, ramp: 'red', part: 5 + s, h: 0.04, bevel: 0.02, pos: [0, 0, 0.12], tone: 0.8 });
    const wax = Array.from({ length: 90 }, (_, i) => { const a = i / 90 * TAU, r = 0.31 + 0.02 * Math.cos(7 * a + 1); return [r * Math.cos(a), r * Math.sin(a)]; });
    k.plate(wax, { to: g, ramp: 'red', part: 7, h: 0.08, bevel: 0.07, pos: [0.32, -0.62, 0.2], tone: 1.05 });
    k.ring(0.19, 0.03, { to: g, ramp: 'red', part: 7, pos: [0.32, -0.62, 0.36], tone: 0.7 });
    k.ball(0.09, { to: g, ramp: 'red', part: 7, pos: [0.32, -0.62, 0.36], tone: 1.5 });
    k.plate(smooth([[-0.02, 0.90], [0.10, 0.80], [0.16, 0.70], [0.06, 0.74], [-0.03, 0.82]]), o(8, 0.10, { ramp: 'cloth', tone: 0.5 }));  // cień gwoździa
    k.ball(0.135, { to: g, ramp: 'steel', part: 9, pos: [-0.02, 0.90, 0.25], tone: 1.1 });
  },

  // „dużo Zaworów”: sterta kół, na wierzchu jedno od frontu (układ jak sterta monet)
  big_scrap(k) {
    const c = new Cells(k, 21.5, 15.5, 22);
    let part = 1;
    const put = (x, y, z, s, rot, o) => {
      const g = new THREE.Group();
      g.position.set(...c.at(x, y, z)); g.rotation.set(...rot); g.scale.setScalar(s);
      c.g.add(g);
      wheel(k, g, part, o);
      part += 3;
    };
    put(12.5, 20.5, -6, 7.6, [-1.0, 0, 0.10], { r: 0.2, plain: true, spin: 0.5, tone: 0.8 });
    put(30.5, 20.5, -6, 7.6, [-1.0, 0, -0.10], { r: 0.2, plain: true, spin: 0.2, tone: 0.8 });
    put(7.8, 25.2, 2, 7.6, [-1.02, 0, 0.04], { r: 0.2, plain: true, spin: 0.3 });
    put(35.2, 25.2, 2, 7.6, [-1.02, 0, -0.04], { r: 0.2, plain: true, spin: 0.6 });
    put(21.5, 25.8, 8, 7.8, [-1.02, 0, 0], { r: 0.2, plain: true, spin: 0.4 });
    put(21.5, 10.8, 10, 10.6, [-0.12, 0, 0.12], {});
  },

  // super jackpot: Szef cały ze złota, w koronie, na tle gwiazdy promieni – ważniejszy niż zwykły jackpot
  super_jackpot(k) {
    const c = new Cells(k, 22.5, 15.5, 22);
    const star = (n, R, r, turn) => Array.from({ length: n * 2 }, (_, i) => {
      const a = (i + turn) / n * Math.PI, d = i % 2 ? r : R;
      return [22.5 + d * 1.36 * Math.cos(a), 16.6 + d * Math.sin(a)];
    });
    c.poly(star(14, 15.6, 10.5, 1), -14, { ramp: 'red', part: 2, h: 0.4, bevel: 0.2, tone: 0.8 });  // dwie gwiazdy promieni
    c.poly(star(14, 14.6, 8.5, 0), -12, { ramp: 'wood', part: 1, h: 0.4, bevel: 0.3 });
    for (const q of [-1, 1]) {
      const x = (v) => 22.5 + q * v;
      const horn = [[6, 16.4], [10.6, 16.2], [15, 14.6], [18.2, 11], [19.2, 4.4]].map(([a, y]) => new THREE.Vector3(...c.at(x(a), y, a > 14 ? (a - 14) * 0.3 : 0)).toArray());
      k.add(taper(horn, (u) => (1 - u) ** 0.72 * 3.7 * (1 + 0.055 * Math.sin(u * 62)) + 0.12, 160, 32), { to: c.g, ramp: 'steel', part: 3, tone: q < 0 ? 1.05 : 0.85 });
      const cv = new THREE.CatmullRomCurve3(horn.map((p) => new THREE.Vector3(...p)));
      for (let i = 0; i < 4; i++) {
        const u = 0.30 + i * 0.14, t = cv.getTangent(u);
        const m = k.add(new THREE.TorusGeometry((1 - u) ** 0.72 * 3.7 + 0.04, 0.3, 12, 48), { to: c.g, ramp: 'steel', part: 23 + i, tone: 0.8, pos: cv.getPoint(u).toArray() });
        m.quaternion.setFromUnitVectors(new THREE.Vector3(0, 0, 1), t);
      }
    }
    skull(c, 22.5, 19.2, 8, 19.5, true);
    // korona: pięć zębów z kulkami, obręcz z rubinami
    const top = [[14.4, 9.6], [13.2, 2.6], [17.2, 5.8], [19, 1.8], [20.9, 5.2], [22.5, -0.2], [24.1, 5.2], [26, 1.8], [27.8, 5.8], [31.8, 2.6], [30.6, 9.6]];
    c.poly(top, 17, { ramp: 'gold', part: 10, h: 1.2, bevel: 0.4, tone: 0.8 });
    for (const [x, y] of [top[1], top[3], top[5], top[7], top[9]]) c.ball(x, y, 18.4, y < 0 ? 1.25 : 1, { ramp: 'gold', part: 11, tone: 1.2 });
    c.poly([[13.8, 8], [31.2, 8], [30.8, 11.6], [14.2, 11.6]], 18, { ramp: 'gold', part: 12, h: 1.2, bevel: 0.6, tone: 1.15 });
    for (const [x, r] of [[17.4, 1], [22.5, 1.5], [27.6, 1]])
      c.geo(new THREE.OctahedronGeometry(r, 0), x, 9.8, 20.4, { ramp: 'red', part: 13, scale: [1.15, 1.15, 0.6], rot: [0, 0.35, 0], tone: 1.3 });
  },
};
