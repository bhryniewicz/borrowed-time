// node render.mjs --out=DIR   (THREE_DIR = katalog pakietu three; Playwright globalny)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = (process.argv.find((a) => a.startsWith('--out=')) || '--out=out').slice(6);
fs.mkdirSync(out, { recursive: true });
const html = '<script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module" src="/scene.js"></script>';
const srv = http.createServer((q, r) => {
  if (q.url === '/') { r.writeHead(200, { 'content-type': 'text/html' }); r.end(html); return; }
  const f = q.url.startsWith('/three/') ? path.join(three, q.url.slice(7)) : path.join(here, q.url);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready', null, { timeout: 60000 });
for (const w of await page.evaluate(() => window.names)) for (const [k, v] of Object.entries(await page.evaluate((x) => window.render(x), w)))
  fs.writeFileSync(path.join(out, `${w}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
await br.close(); srv.close();
