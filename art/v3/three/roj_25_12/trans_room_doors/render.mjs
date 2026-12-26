// THREE_DIR=<…>/node_modules/three node render.mjs <katalog wyników> [scena,scena]  (Playwright globalny)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = process.argv[2], only = process.argv[3]?.split(',');
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
page.on('pageerror', (e) => { console.error(e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.api', null, { timeout: 120000 });
for (const [s, n] of Object.entries(await page.evaluate('api.list'))) {
  if (only && !only.includes(s)) continue;
  for (let i = 0; i < n; i++) for (const [k, v] of Object.entries(await page.evaluate(([a, b]) => api.render(a, b), [s, i])))
    fs.writeFileSync(path.join(out, `${s}_${i}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
  console.log(s, n);
}
fs.writeFileSync(path.join(out, 'mats.json'), JSON.stringify(await page.evaluate('api.mats')));
await br.close(); srv.close();
