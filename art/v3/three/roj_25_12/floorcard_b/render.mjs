// THREE_DIR=... node render.mjs <katalog_wyj> [base green red]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
const pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); const three = process.env.THREE_DIR;
const out = process.argv[2]; const moods = process.argv.slice(3); if (!moods.length) moods.push('base', 'green', 'red');
const srv = http.createServer((q, r) => { const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r); });
await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (const m of moods) { const p = await br.newPage(); p.on('console', (e) => console.log(e.text())); p.on('pageerror', (e) => console.log(String(e)));
  await p.goto(`http://127.0.0.1:${srv.address().port}/?mood=${m}`); await p.waitForFunction('window.ready', null, { timeout: 180000 });
  const o = await p.evaluate('window.out'); for (const k in o) fs.writeFileSync(path.join(out, `${m}_${k}.png`), Buffer.from(o[k].split(',')[1], 'base64')); await p.close(); }
await br.close(); srv.close();
