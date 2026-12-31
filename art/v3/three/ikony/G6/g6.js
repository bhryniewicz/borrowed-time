// Podmalówki G6 (30.12.2026): nowe symbole automatów – list gończy (bębny 3×3), sterta zaworów
// (wielki bęben bonusu). Zawór na bębnach 3×3 to ikona licznika (G4, icon_scrap.png). Klocki: /kit.js, komórki: /g3.js (G3).
import * as THREE from 'three';
import { mirror, smooth } from '/kit.js';
import { Cells } from '/g3.js';

const TAU = Math.PI * 2;
// znak firmy: czaszka z rogami i trzema zębami (jak na monecie, icons_painted/coin.js)
const SKULL = mirror([[0, 0.22], [0.22, 0.23], [0.35, 0.29], [0.40, 0.44], [0.41, 0.64], [0.52, 0.56], [0.58, 0.36], [0.54, 0.14],
  [0.43, 0.02], [0.42, -0.18], [0.34, -0.29], [0.27, -0.33], [0.26, -0.58], [0.16, -0.60], [0.16, -0.42], [0.07, -0.42], [0.07, -0.60], [0, -0.60]]);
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
  // list gończy: pergamin na gwoździu, czarna rogata sylwetka z czerwonymi oczami, okrągły lak firmy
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
    // okrągły lak firmy w prawym dolnym rogu, po skosie, zachodzi na oba brzegi druku (autor 31.12.2026)
    const seal = new THREE.Group();
    seal.position.set(0.63, -0.76, 0.2); seal.rotation.z = -0.35;
    g.add(seal);
    const wax = Array.from({ length: 120 }, (_, i) => { const a = i / 120 * TAU, r = 0.43 + 0.012 * Math.cos(5 * a + 1); return [r * Math.cos(a), r * Math.sin(a)]; });
    k.plate(wax, { to: seal, ramp: 'red', part: 7, h: 0.06, bevel: 0.07 });
    k.ring(0.345, 0.028, { to: seal, ramp: 'red', part: 7, pos: [0, 0, 0.14], tone: 1.3 });
    const head = SKULL.map(([x, y]) => [x * 0.47, y * 0.47]), eye = [[0.045, -0.055], [0.045, 0.045], [0.155, 0.065], [0.155, -0.055]];
    k.plate(head, { to: seal, ramp: 'ink', part: 7, h: 0.05, bevel: 0, pos: [0, 0, 0.18], holes: [eye, eye.map(([x, y]) => [-x, y]).reverse()] });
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
};
