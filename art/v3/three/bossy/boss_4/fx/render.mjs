// Podmalówka dzwonu: THREE_DIR=<pakiet three 0.170> node render.mjs --out=DIR → bell_<0…8>.png
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=').slice(1).join('=');
const out = arg('out', 'out');
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (!/GPU stall|favicon/.test(m.text())) console.log('[page]', m.text()); });
page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/index.html`);
await page.waitForFunction('window.api', null, { timeout: 60000 });
for (let i = 0; i < await page.evaluate('api.n'); i++) {
  const res = await page.evaluate((x) => api.shot(x), i);
  fs.writeFileSync(path.join(out, `bell_${i}.png`), Buffer.from(res.split(',')[1], 'base64'));
}
await br.close();
srv.close();
