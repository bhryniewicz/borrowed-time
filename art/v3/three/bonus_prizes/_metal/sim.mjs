// Upadek brył: prawdziwa fizyka (Rapier) → <nagroda>/moves.json (pozycje i obroty co 1/60 s, Int16 w base64).
// RAPIER_DIR=<…/node_modules/@dimforge/rapier3d-compat> node sim.mjs <big_coin|big_scrap>
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url)), id = process.argv[2];
const mod = createRequire(import.meta.url)(process.env.RAPIER_DIR || '@dimforge/rapier3d-compat'), RAPIER = mod.default || mod;
await RAPIER.init();
const plan = await import(path.join(here, '..', id, 'plan.mjs'));
const RATE = 60, SUB = 4, N = Math.ceil(plan.END * RATE) + 2, dt = 1 / RATE / SUB;
const world = new RAPIER.World({ x: 0, y: -plan.G, z: 0 });
world.timestep = dt;
const { bodies, before } = plan.build(world, RAPIER);  // bodies: [{ body, born }] – przed `born` bryła czeka poza światem
const out = new Int16Array(N * bodies.length * 7);
for (const b of bodies) b.body.setEnabled(false);
for (let i = 0; i < N; i++) {
  bodies.forEach(({ body, born }, j) => {
    const o = (i * bodies.length + j) * 7, p = body.translation(), q = body.rotation();
    if (i / RATE + 1e-6 < born) { out[o + 6] = 0; out[o + 1] = 32767; return; }
    out.set([p.x * 4000, p.y * 4000, p.z * 4000, q.x * 32000, q.y * 32000, q.z * 32000, q.w * 32000].map((v) => Math.max(-32767, Math.min(32767, Math.round(v)))), o);
  });
  for (let s = 0; s < SUB; s++) {
    const t = i / RATE + s * dt;
    for (const b of bodies) if (!b.on && t + dt * 0.5 >= b.born) { b.on = true; b.body.setEnabled(true); b.start?.(); }
    before?.(t + dt, t);
    world.step();
  }
}
const far = bodies.map(({ body }) => body.translation()).reduce((m, p) => [Math.max(m[0], Math.abs(p.x)), Math.max(m[1], p.y), Math.max(m[2], Math.abs(p.z))], [0, -9, 0]);
fs.writeFileSync(path.join(here, '..', id, 'moves.json'), JSON.stringify({ rate: RATE, count: bodies.length, frames: N, born: bodies.map((b) => +b.born.toFixed(4)), data: Buffer.from(out.buffer).toString('base64') }));
console.log(id, bodies.length, 'brył', N, 'próbek; koniec: |x|, y, |z| ≤', far.map((v) => v.toFixed(2)).join(' '));
