// THREE_DIR=<…>/node_modules/three node render.mjs <katalog roboczy>  (Playwright globalny; tekstury z base.py: <roboczy>/base/*.png)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, work = process.argv[2], only = process.argv[3], out = path.join(work, 'raw');
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/base/') ? path.join(work, u) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.png': 'image/png' }[path.extname(f)] || 'text/html' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
let br, page;
const open = async () => {                          // świeża przeglądarka co 6 ujęć – pamięć
  if (br) await br.close();
  br = await pw.chromium.launch(); page = await br.newPage();
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const bad = await page.evaluate('window.failed');
if (bad) { console.error(bad); process.exit(1); }
};
await open(); let cnt = 0;
for (const n of await page.evaluate('api.shots')) {
  if (only && !n.startsWith(only)) continue;
  if (++cnt % 6 === 0) await open();
  for (const [k, v] of Object.entries(await page.evaluate((q) => api.render(q), n)))
    fs.writeFileSync(path.join(out, `${n}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
await br.close(); srv.close();
