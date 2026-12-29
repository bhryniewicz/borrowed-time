// THREE_DIR=<pakiet three> node siatki.mjs <wynik> <px> taśma … – z figure.js: siatki części litych do rastra (raster.c) i zaczepy dymu (dym.py); bez przeglądarki.
// Na klatkę: <wynik>/<taśma>_<klatka>_<tyl|przod>.siatka; na taśmę: <taśma>.zaczepy (float32: klatki × zaczepy × xyz); raz zaczepy.json (opis zaczepów) i meta.json (punkty latarni dla gry)
import fs from 'node:fs'; import { registerHooks } from 'node:module'; import { pathToFileURL } from 'node:url';
registerHooks({ resolve: (s, c, next) => s === 'three' ? { url: pathToFileURL(process.env.THREE_DIR + '/build/three.module.js').href, shortCircuit: true } : next(s, c) });
const { build, REST, TAPES, glass, landing, lampAt, pose } = await import('./figure.js'), [out, px, ...jobs] = process.argv.slice(2);
fs.mkdirSync(out, { recursive: true }); const rest = build(...REST), F = (a) => Buffer.from(new Float32Array(a).buffer), I = (a) => Buffer.from(new Int32Array(a).buffer);
const kindOf = (c) => { const k = Array(c.L.length).fill('dym'); for (const [n, a, b] of c.solid) for (let i = a; i < b; i++) k[i] = n; return k; }, kind = kindOf(rest);
// zaczepy: wierzchołki powierzchni szaty i rąk losowane proporcjonalnie do pola części; ten sam wierzchołek w każdej pozie
let seed = 7; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647, AN = [];
rest.L.forEach((m, k) => { if ((kind[k] !== 'dym' && kind[k] !== 'smuga') || !m.idx) return; let area = 0, wm = 0; for (let i = 0; i < m.idx.length; i += 3) { const [a, b, c] = [0, 1, 2].map((j) => m.idx[i + j] * 3), P = m.pos; area += Math.abs((P[b] - P[a]) * (P[c + 1] - P[a + 1]) - (P[c] - P[a]) * (P[b + 1] - P[a + 1])) / 2; } for (let i = 3; i < m.a.length; i += 4) wm = Math.max(wm, Math.abs(m.a[i]));
  const n = kind[k] === 'smuga' ? 26 : Math.max(5, Math.min(60, Math.round(area * 6.5 + 4))); for (let j = 0; j < n; j++) { let i; do i = Math.floor(rnd() * m.pos.length / 3); while (Math.abs(m.a[i * 4 + 1]) > .85); AN.push({ k, i, mat: m.b[0], u: +m.a[i * 4].toFixed(3), v: +m.a[i * 4 + 1].toFixed(3), w: +wm.toFixed(3), kind: kind[k] }); } });
fs.writeFileSync(out + '/zaczepy.json', JSON.stringify(AN)); const meta = { px: +px, tapes: TAPES, land: landing(), lampAt: lampAt('lamp', 0), glass: Object.fromEntries(TAPES.map((t) => [t.name, glass(t.name)])), pose: Object.fromEntries(TAPES.map((t) => [t.name, Array.from({ length: t.frames }, (_, i) => pose(t.name, i))])) };
for (const j of jobs) { const T = TAPES.find((t) => t.name === j), A = [];
  for (let i = 0; i < (T?.frames ?? 1); i++) { const c = build(j, i), q = c.q; if (c.L.length !== rest.L.length) throw new Error('części poza i spoczynek różne'); for (const z of AN) A.push(...c.L[z.k].pos.slice(z.i * 3, z.i * 3 + 3));
    for (const w of j === 'lamp' ? ['przod'] : ['tyl', 'przod']) { const S = c.L.map((m, k) => k).filter((k) => kind[k] === w && (j !== 'lamp' || (k >= c.lamp0 && k < c.lamp1))), o = [F([0, 0, 0, 0, -9, q.dim]), I([S.length])];
      S.forEach((k) => { const m = c.L[k], r = rest.L[k]; o.push(I([m.pos.length / 3, m.idx ? m.idx.length : 0]), F(m.pos), F(r.pos), F(r.a), F(m.b.slice(0, 4)), I(m.idx || [])); }); fs.writeFileSync(`${out}/${j}_${i}_${w}.siatka`, Buffer.concat(o)); } }
  fs.writeFileSync(`${out}/${j}.zaczepy`, F(A)); }
fs.writeFileSync(out + '/meta.json', JSON.stringify(meta));
