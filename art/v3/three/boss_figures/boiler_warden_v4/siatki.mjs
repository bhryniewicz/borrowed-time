// THREE_DIR=<pakiet three> node siatki.mjs <wynik> <px> taśma:klatka … – siatki z figure.js do rastra (raster.c); bez przeglądarki.
// Na klatkę: <wynik>/<taśma>_<klatka>.siatka (nagłówek pól + części), raz meta.json (punkty latarni dla gry)
import fs from 'node:fs'; import { registerHooks } from 'node:module'; import { pathToFileURL } from 'node:url';
registerHooks({ resolve: (s, c, next) => s === 'three' ? { url: pathToFileURL(process.env.THREE_DIR + '/build/three.module.js').href, shortCircuit: true } : next(s, c) });
const { build, REST, TAPES, glass, landing, lampAt } = await import('./figure.js'), [out, px, ...jobs] = process.argv.slice(2);
fs.mkdirSync(out, { recursive: true }); fs.writeFileSync(out + '/meta.json', JSON.stringify({ px: +px, tapes: TAPES, land: landing(), lampAt: lampAt('lamp', 0), glass: Object.fromEntries(TAPES.map((t) => [t.name, glass(t.name)])) })); const rest = build(...REST), F = (a) => Buffer.from(new Float32Array(a).buffer), I = (a) => Buffer.from(new Int32Array(a).buffer);
for (const j of jobs) { const [n, i] = j.split(':'), c = build(n, +i), q = c.q; if (c.L.length !== rest.L.length) throw new Error('części poza i spoczynek różne');
  const o = [F([c.tear ?? 1, q.thin, q.ph, q.rip, q.dis, q.dim]), I([n === 'lamp' ? c.lamp1 - c.lamp0 : c.L.length])];
  c.L.forEach((m, k) => { const r = rest.L[k]; if (n === 'lamp' && (k < c.lamp0 || k >= c.lamp1)) return; if (m.pos.length !== r.pos.length) throw new Error('siatka ' + k); o.push(I([m.pos.length / 3, m.idx ? m.idx.length : 0]), F(m.pos), F(r.pos), F(r.a), F(m.b.slice(0, 4)), I(m.idx || [])); });
  fs.writeFileSync(`${out}/${n}_${i}.siatka`, Buffer.concat(o)); }
