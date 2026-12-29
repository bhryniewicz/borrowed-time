// Ikona STWORÓW w Dzienniku (29.12.2026, ROBOCZA): miniatura bossa głównego. Ta sama bryła i farba co figura w sali
// (boss_figures/main – tu jako base.js), tylko skrzydła węższe i wyższe: rogi zostają widoczne, a cała postać wypełnia
// kwadrat kamienia. Maluje art/v3/gen_journal.py (stwor); 1 piksel ikony = 1 komórka farby.
import * as base from '/boss/base.js';

// nasada skrzydeł, uniesienie, rozpiętość, wysokość nad nasadą i pod nią (krótsze końce)
const ROOT = [1.0, 5.7], LIFT = 4 * Math.PI / 180, SPAN = 0.62, RISE = 1.12, DROP = 0.72;
export const VIEW = { ...base.VIEW, px: 31.2 };  // 4 px bufora na piksel ikony: 7,8 px ikony na jednostkę
export const TAPES = [{ name: 'icon', frames: 1, fps: 1, loop: false, view: [-6.25, -0.25, 6.25, 12.25] }];
export const GLSL = base.GLSL, uniforms = base.uniforms;

export function pose(U, name, u, i) {
  const q = base.pose(U, 'idle', 0, 0), c = Math.cos(LIFT), n = Math.sin(LIFT);
  for (const list of [U.uWing.value, U.uBone.value]) for (const p of list) {
    const s = Math.sign(p.x), x = (Math.abs(p.x) - ROOT[0]) * SPAN, h = p.y - ROOT[1], y = h * (h > 0 ? RISE : DROP);
    p.set(s * (ROOT[0] + x * c - y * n), ROOT[1] + x * n + y * c);
  }
  (TAPES[0].info ??= [])[i] = { glow: [q.eyes, 1] };
  return q;
}
