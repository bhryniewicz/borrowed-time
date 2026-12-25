// THREE_DIR=<pakiet three> node render.mjs <katalog wyników>
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process';
const here = import.meta.dirname, req = createRequire(import.meta.url), three = process.env.THREE_DIR, out = process.argv[2];
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready', null, { timeout: 60000 });
for (const [a, n] of [['idle', 6], ['walk', 8], ['hit', 4], ['die', 8]]) for (let f = 0; f < n; f++) for (const [k, v] of Object.entries(await page.evaluate(([a, b, c]) => api.render(a, b, c), [a, f, n]))) fs.writeFileSync(path.join(out, `${k}_${a}_${f}.png`), Buffer.from(v.split(',')[1], 'base64'));
await br.close(); srv.close();
