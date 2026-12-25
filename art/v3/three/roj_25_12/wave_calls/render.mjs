// THREE_DIR=<…>/node_modules/three node render.mjs <katalog wyników> [--only=start,boss] – przebiegi id / dep / key na klatkę
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three');
const out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
page.on('pageerror', (e) => console.log('[error]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.shoot', null, { timeout: 60000 });
const only = (process.argv.find((a) => a.startsWith('--only=')) || '').slice(7);
for (const [k, n] of Object.entries(await page.evaluate('window.kinds'))) {
  if (only && !only.split(',').includes(k)) continue;
  for (let i = 0; i < n; i++) {
    const res = await page.evaluate(([a, b]) => window.shoot(a, b), [k, i]);
    for (const [p, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${k}_${i}_${p}.png`), Buffer.from(v.split(',')[1], 'base64'));
  }
  console.log(k, n);
}
await br.close();
srv.close();
