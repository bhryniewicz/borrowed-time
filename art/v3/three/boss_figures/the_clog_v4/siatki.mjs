// THREE_DIR=<pakiet three> node siatki.mjs <katalog wyników> taśma:klatka … – siatki figury (figure.js) dla raster.c, bez przeglądarki
import { register } from 'node:module'; import fs from 'node:fs'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const T = pathToFileURL(path.join(process.env.THREE_DIR, 'build/three.module.js')).href;
register('data:text/javascript,' + encodeURIComponent(`export const resolve = (s, c, n) => s === 'three' ? { url: ${JSON.stringify(T)}, shortCircuit: true } : n(s, c);`));
const THREE = await import(T), { build, REST } = await import('./figure.js'), [out, ...jobs] = process.argv.slice(2), rest = build(...REST).L; fs.mkdirSync(out, { recursive: true });
const nrm = (pos, idx) => { const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3)); if (idx) g.setIndex(idx); g.computeVertexNormals(); return g.getAttribute('normal').array; };
for (const j of jobs) { const [n, i] = j.split(':'), G = build(n, +i), q = G.q, B = [Buffer.from(new Float32Array([G.tear ?? 1, q.thin ?? 0, q.ph, q.rip, q.dis, q.dim, G.L.length, 0]).buffer)]; if (G.L.length !== rest.length) throw new Error('części poza i spoczynek różne');
  G.L.forEach((m, k) => { const r = rest[k], nv = m.pos.length / 3, N = nrm(m.pos, m.idx), R = (r.nr ??= nrm(r.pos, r.idx)), D = new Float32Array(nv * 16), I = m.idx ? new Int32Array(m.idx) : Int32Array.from({ length: nv }, (_, a) => a); if (r.pos.length !== m.pos.length) throw new Error('siatka ' + k);
    for (let v = 0; v < nv; v++) { for (let c = 0; c < 3; c++) { D[v * 16 + c] = m.pos[v * 3 + c]; D[v * 16 + 3 + c] = r.pos[v * 3 + c]; D[v * 16 + 6 + c] = N[v * 3 + c]; D[v * 16 + 9 + c] = R[v * 3 + c]; } for (let c = 0; c < 4; c++) D[v * 16 + 12 + c] = r.a[v * 4 + c]; }
    B.push(Buffer.from(new Int32Array([nv, I.length]).buffer), Buffer.from(m.b.slice(0, 4).buffer), Buffer.from(D.buffer), Buffer.from(I.buffer)); });
  fs.writeFileSync(path.join(out, `${n}_${i}.bin`), Buffer.concat(B)); console.log(n, i, 'ok'); }
