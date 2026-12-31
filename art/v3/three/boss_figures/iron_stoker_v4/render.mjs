// Bufory bryły bez przeglądarki: własny rasteryzator w node, mało pamięci, 1–5 s na klatkę.
// THREE_DIR=<pakiet three> [PX=128] node render.mjs <katalog wyników> taśma:klatka …
import fs from 'node:fs'; import path from 'node:path'; import { register } from 'node:module'; import { pathToFileURL } from 'node:url';
register('data:text/javascript,' + encodeURIComponent(`export async function resolve(s, c, n) { return s === 'three' ? { url: ${JSON.stringify(pathToFileURL(path.join(process.env.THREE_DIR, 'build/three.module.js')).href)}, shortCircuit: true } : n(s, c); }`));
const THREE = await import('three'), { build, pose, TAPES, REST } = await import('./figure.js');
const S = +(process.env.PX || 128), FW = 486, FH = 405, X0 = -227 / 32, Y0 = (380 - FH) / 32, W = FW / 32 * S, H = FH / 32 * S, [out, ...jobs] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify({ px: S, heat: Object.fromEntries(TAPES.map((t) => [t.name, Array.from({ length: t.frames }, (_, i) => { const q = pose(t.name, i); return [q.heat, q.flick]; })])) }));
const fr = (x) => x - Math.floor(x), hs = (x, y) => { x = fr(x * 123.34); y = fr(y * 456.21); const d = x * (x + 45.32) + y * (y + 45.32); return fr((x + d) * (y + d)); };
const vn = (x, y) => { const i = Math.floor(x), j = Math.floor(y); let f = x - i, g = y - j; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g); const a = hs(i, j), b = hs(i + 1, j), c = hs(i, j + 1), d = hs(i + 1, j + 1); return (a + (b - a) * f) * (1 - g) + (c + (d - c) * f) * g; };
const Z = new Float32Array(W * H), o = [0, 1, 2].map(() => new Float32Array(W * H * 4)), rest = build(...REST);
for (const job of jobs) { const [name, i] = job.split(':'), t0 = Date.now(), cur = build(name, +i), dis = cur.q.dis || 0; Z.fill(-1e9); o.forEach((b) => b.fill(0));
  if (cur.L.length !== rest.L.length) throw new Error('części poza i spoczynek różne');
  cur.L.forEach((m, k) => { const R = rest.L[k].pos, P = m.pos, a = m.a, b = m.b; if (P.length !== R.length) throw new Error('siatka ' + k);
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(P, 3)); if (m.idx) g.setIndex(m.idx); g.computeVertexNormals(); const N = g.attributes.normal.array, n = m.idx ? m.idx.length : P.length / 3, id = m.idx || null;
    for (let t = 0; t < n; t += 3) { const A = id ? id[t] : t, B = id ? id[t + 1] : t + 1, C = id ? id[t + 2] : t + 2;
      const ax = (P[A * 3] - X0) * S, ay = (P[A * 3 + 1] - Y0) * S, bx = (P[B * 3] - X0) * S, by = (P[B * 3 + 1] - Y0) * S, cx = (P[C * 3] - X0) * S, cy = (P[C * 3 + 1] - Y0) * S, D = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay); if (!(Math.abs(D) > 1e-9)) continue;
      const x0 = Math.max(0, Math.ceil(Math.min(ax, bx, cx) - .5)), x1 = Math.min(W - 1, Math.floor(Math.max(ax, bx, cx) - .5)), y0 = Math.max(0, Math.ceil(Math.min(ay, by, cy) - .5)), y1 = Math.min(H - 1, Math.floor(Math.max(ay, by, cy) - .5));
      for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) { const px = x + .5, py = y + .5, v = ((px - ax) * (cy - ay) - (cx - ax) * (py - ay)) / D, w = ((bx - ax) * (py - ay) - (px - ax) * (by - ay)) / D, u = 1 - v - w; if (u < 0 || v < 0 || w < 0) continue;
        const z = P[A * 3 + 2] * u + P[B * 3 + 2] * v + P[C * 3 + 2] * w, q = y * W + x; if (z <= Z[q]) continue;
        const rz = R[A * 3 + 2] * u + R[B * 3 + 2] * v + R[C * 3 + 2] * w, rx = R[A * 3] * u + R[B * 3] * v + R[C * 3] * w + rz * .55, ry = R[A * 3 + 1] * u + R[B * 3 + 1] * v + R[C * 3 + 1] * w + rz * .35, pt = b[A * 2 + 1];
        if (dis > 0) { const h = Math.max(0, Math.min(1, (y / S + Y0) / 6.5)); if (.6 * vn(rx * 1.7 + pt * .37 + 60, ry * 1.3 + pt * .37 + 60) + .4 * vn(rx * 5 + 90, ry * 4 + 90) < dis * 1.55 - .55 * (1 - h)) continue; }   // koniec śmierci: kruszy się w popiół od góry
        Z[q] = z; let nx = N[A * 3] * u + N[B * 3] * v + N[C * 3] * w, ny = N[A * 3 + 1] * u + N[B * 3 + 1] * v + N[C * 3 + 1] * w, nz = N[A * 3 + 2] * u + N[B * 3 + 2] * v + N[C * 3 + 2] * w; const l = (Math.hypot(nx, ny, nz) || 1) * (nz < 0 ? -1 : 1), e = q * 4;
        o[0][e] = nx / l; o[0][e + 1] = ny / l; o[0][e + 2] = nz / l; o[0][e + 3] = b[A * 2]; o[1][e] = rx; o[1][e + 1] = ry; o[1][e + 2] = z; o[1][e + 3] = pt; for (let j = 0; j < 4; j++) o[2][e + j] = a[A * 4 + j] * u + a[B * 4 + j] * v + a[C * 4 + j] * w; } } });
  o.forEach((b, k) => fs.writeFileSync(path.join(out, `${name}_${i}_${k}.f32`), b)); console.log(name, i, cur.L.length, 'części,', Date.now() - t0, 'ms'); }
