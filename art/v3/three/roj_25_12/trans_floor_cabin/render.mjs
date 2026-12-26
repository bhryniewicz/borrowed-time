// THREE_DIR=<…>/node_modules/three node render.mjs <katalog wyników> [arkusz,arkusz]  (Playwright globalny)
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
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const bad = await page.evaluate('window.failed');
if (bad) { console.error(bad); process.exit(1); }
const data = await page.evaluate('api.data()');
for (const [n, sh] of Object.entries(data.sheets)) {
  if (only && !only.includes(n)) continue;
  sh.parts = [];
  for (let i = 0; i < sh.n; i++) {
    const r = await page.evaluate(([a, b]) => api.render(a, b), [n, i]);
    sh.parts.push(r.parts);
    for (const k of ['id', 'lit']) fs.writeFileSync(path.join(out, `${n}_${k}_${i}.png`), Buffer.from(r[k].split(',')[1], 'base64'));
  }
  fs.writeFileSync(path.join(out, `${n}.json`), JSON.stringify({ ...sh, s: data.s }));
  console.log(n, sh.n);
}
await br.close(); srv.close();
