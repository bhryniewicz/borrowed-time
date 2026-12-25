// THREE_DIR=<…>/three node render.mjs <katalog na surowe>
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), out = process.argv[2];
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  if (u === '/') { r.writeHead(200, { 'content-type': 'text/html' }); r.end('<script type="module" src="/scene.js"></script>'); return; }
  const f = u.startsWith('/three/') ? path.join(process.env.THREE_DIR, u.slice(7)) : path.join(here, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
for (const [kind, n] of [['mist', 8], ['drip', 12], ['separate', 8]]) {
  await page.goto(`http://127.0.0.1:${srv.address().port}/?kind=${kind}`);
  await page.waitForFunction('window.ready', null, { timeout: 60000 });
  for (let i = 0; i < n; i++) for (const [k, v] of Object.entries(await page.evaluate((f) => api.render(f), i)))
    fs.writeFileSync(path.join(out, `${k}_${i}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
await br.close(); srv.close();
