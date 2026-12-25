// THREE_DIR=<…/node_modules/three> node render.mjs --out=<katalog>
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const out = (process.argv.find((a) => a.startsWith('--out=')) || '--out=out').slice(6);
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(process.env.THREE_DIR, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch();
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
for (let i = 0; i < await page.evaluate('api.frames'); i++)
  for (const [k, v] of Object.entries(await page.evaluate((f) => api.render(f), i)))
    fs.writeFileSync(path.join(out, `${k}_${i}.png`), Buffer.from(v.split(',')[1], 'base64'));
await br.close();
srv.close();
