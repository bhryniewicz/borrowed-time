// Kotwice matowych kłębów (mat_dym.py): środek i oba brzegi płatów dymu z figure.js w każdej klatce taśm i w spoczynku.
// THREE_DIR=<pakiet three> node kleby.mjs <wynik>  → <wynik>/kleby.f32 [klatka][płat][31 u][3 v: −1, 0, 1][x, y, z], kleby.json (klatki, numery płatów, pola pozy)
import fs from 'node:fs'; import path from 'node:path'; import { registerHooks } from 'node:module'; import { pathToFileURL } from 'node:url';
registerHooks({ resolve: (s, c, next) => s === 'three' ? { url: pathToFileURL(path.join(process.env.THREE_DIR, 'build/three.module.js')).href, shortCircuit: true } : next(s, c) });
const F = await import('./figure.js'), GRID = { 3731: [90, 40], 793: [60, 12], 867: [50, 16] }, out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const jobs = [F.REST, ...F.TAPES.flatMap((t) => Array.from({ length: t.frames }, (_, i) => [t.name, i]))], A = []; let nr = null; const q = [];
for (const [n, i] of jobs) { const G = F.build(n, i), R = G.L.filter((m) => m.b[0] <= 4 && GRID[m.pos.length / 3]); nr ??= R.map((m) => m.b[1]); q.push(Object.fromEntries(Object.entries(G.q).filter(([, v]) => typeof v === 'number')));
  for (const m of R) { const [nu, nv] = GRID[m.pos.length / 3]; for (let k = 0; k <= 30; k++) for (const j of [0, nv / 2, nv]) { const e = (Math.round(k / 30 * nu) * (nv + 1) + j) * 3; A.push(m.pos[e], m.pos[e + 1], m.pos[e + 2]); } } }
fs.writeFileSync(path.join(out, 'kleby.f32'), new Float32Array(A)); fs.writeFileSync(path.join(out, 'kleby.json'), JSON.stringify({ klatki: jobs.map((j) => j.join(':')), platy: nr, poza: q }));
