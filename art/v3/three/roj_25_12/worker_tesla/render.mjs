// THREE_DIR=<…>/node_modules/three node render.mjs <katalog wyników>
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
const mime = { '.js': 'text/javascript', '.html': 'text/html' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch();
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
page.on('pageerror', (e) => { console.error(e); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready', null, { timeout: 120000 });
const meta = {};
for (const [f, n] of [['idle', 6], ['attack', 8], ['hit', 4], ['shot', 6]]) for (let i = 0; i < n; i++) {
  const res = await page.evaluate(([k, j]) => window.shoot(k, j), [f, i]);
  meta[`${f}${i}`] = res.meta;
  for (const [k, v] of Object.entries(res.png)) fs.writeFileSync(path.join(out, `${f}${i}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify(meta));
await br.close();
srv.close();
