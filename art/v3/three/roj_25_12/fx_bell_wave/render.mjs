// THREE_DIR=<pakiet three> node render.mjs --out=DIR
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
const here = path.dirname(fileURLToPath(import.meta.url));
const { chromium } = createRequire(import.meta.url)('playwright');
const three = process.env.THREE_DIR || path.join(here, '../../node_modules/three');
const out = (process.argv.find((a) => a.startsWith('--out=')) || `--out=${here}/out`).slice(6);
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
});
await new Promise((ok) => srv.listen(0, '127.0.0.1', ok));
const br = await chromium.launch();
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
page.on('pageerror', (e) => console.error('[page]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready', null, { timeout: 60000 });
const save = (n, url) => fs.writeFileSync(path.join(out, n), Buffer.from(url.split(',')[1], 'base64'));
for (let i = 0; i < await page.evaluate('api.frames'); i++) save(`wave_${i}.png`, await page.evaluate((f) => api.wave(f), i));
for (const [k, v] of Object.entries(await page.evaluate('api.marks()'))) for (const [p, u] of Object.entries(v)) save(`${k}_${p}.png`, u);
await br.close(); srv.close();
