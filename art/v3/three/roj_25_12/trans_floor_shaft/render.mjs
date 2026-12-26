// THREE_DIR=<pakiet three> node render.mjs <katalog roboczy> [warstwa,warstwa...]   (surowe: <warstwa>_c.png, <warstwa>_d.png)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process';
const here = import.meta.dirname, req = createRequire(import.meta.url), three = process.env.THREE_DIR, out = process.argv[2];
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.setDefaultTimeout(600000);
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready', null, { timeout: 120000 });
const all = await page.evaluate(() => window.api.layers);
for (const k of (process.argv[3] ? process.argv[3].split(',') : all)) {
  const t = Date.now(), v = await page.evaluate((a) => window.api.render(a), k);
  for (const p of ['c', 'd']) fs.writeFileSync(path.join(out, `${k}_${p}.png`), Buffer.from(v[p].split(',')[1], 'base64'));
  console.log(k, Date.now() - t, 'ms');
}
await br.close(); srv.close();
