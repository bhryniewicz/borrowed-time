// THREE_DIR=<pakiet three> node siatki.mjs <wynik> <px> taśma:klatka … – siatki z figure.js do rastra (raster.c); bez przeglądarki.
// Na klatkę: <wynik>/<taśma>_<klatka>.siatka (nagłówek pól + części) i _3.f32 (pola szkła dla paint.py)
import fs from 'node:fs'; import { registerHooks } from 'node:module'; import { pathToFileURL } from 'node:url';
registerHooks({ resolve: (s, c, next) => s === 'three' ? { url: pathToFileURL(process.env.THREE_DIR + '/build/three.module.js').href, shortCircuit: true } : next(s, c) });
const { build, gadget, REST } = await import('./figure.js'), [out, px, ...jobs] = process.argv.slice(2), FL = ['level', 'slosh', 'ph', 'boil', 'flow', 'pulse', 'light', 'stir', 'crack'];
fs.mkdirSync(out, { recursive: true }); fs.writeFileSync(out + '/meta.json', JSON.stringify({ px: +px })); const rest0 = build(...REST), F = (a) => Buffer.from(new Float32Array(a).buffer), I = (a) => Buffer.from(new Int32Array(a).buffer);
for (const j of jobs) { const [n, i] = j.split(':'), fx = n === 'mount' || n === 'cup', c = fx ? gadget(n) : build(n, +i), rest = fx ? c : rest0, q = c.q; if (c.L.length !== rest.L.length) throw new Error('części poza i spoczynek różne');
  const o = [F([c.tear ?? 1, q.thin, q.ph, q.rip, q.dis, q.dim]), I([c.L.length])];
  c.L.forEach((m, k) => { const r = rest.L[k]; if (m.pos.length !== r.pos.length) throw new Error('siatka ' + k); o.push(I([m.pos.length / 3, m.idx ? m.idx.length : 0]), F(m.pos), F(r.pos), F(r.a), F(m.b.slice(0, 4)), I(m.idx || [])); });
  fs.writeFileSync(`${out}/${n}_${i}.siatka`, Buffer.concat(o)); fs.writeFileSync(`${out}/${n}_${i}_3.f32`, F(FL.map((k) => q[k]))); }
