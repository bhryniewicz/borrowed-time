// Podmalówki propozycji symbolu bonusu (31.12.2026): B – stempel-przyrząd, C – okrągła pieczęć lakowa (napisy i odcisk dokłada buduj.py).
import * as THREE from 'three';

const TAU = Math.PI * 2;

export const ICONS = {
  // stempel: drewniana gałka i trzonek, żelazny kołnierz, gumowa stopa z czerwonym brzegiem
  stamp_tool(k) {
    const turn = (prof, o) => {
      const g = new THREE.LatheGeometry(prof.map((p) => new THREE.Vector2(...p)), 96);
      k.add(g, { rot: [0.22, 0, 0], ...o });
    };
    turn([[0, 0.92], [0.16, 0.90], [0.29, 0.80], [0.34, 0.64], [0.31, 0.48], [0.20, 0.34], [0.15, 0.18], [0.15, 0.02], [0.20, -0.12], [0.30, -0.20], [0, -0.20]], { ramp: 'wood', part: 1, tone: 1.25, rough: 0.35 });
    turn([[0, -0.18], [0.34, -0.18], [0.36, -0.22], [0.36, -0.28], [0, -0.28]], { ramp: 'gold', part: 2 });
    const box = (h, y, w, d, o) => k.add(new THREE.BoxGeometry(w, h, d), { pos: [0, y, 0], rot: [0.22, 0, 0], ...o });
    box(0.26, -0.42, 1.62, 0.7, { ramp: 'steel', part: 3, tone: 0.9 });
    box(0.12, -0.61, 1.72, 0.76, { ramp: 'red', part: 4, tone: 0.95 });
  },
  // sam krążek laku: nierówny brzeg (rowek i napis dokłada buduj.py)
  wax(k) {
    const pts = Array.from({ length: 160 }, (_, i) => { const a = i / 160 * TAU, r = 0.98 + 0.025 * Math.cos(5 * a + 0.6) + 0.015 * Math.cos(9 * a); return [r * Math.cos(a), r * Math.sin(a)]; });
    k.plate(pts, { ramp: 'red', part: 1, h: 0.1, bevel: 0.09 });
  },
};
