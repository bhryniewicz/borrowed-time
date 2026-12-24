// Render: node render.mjs [--out=DIR] [--only=hood_base,…] – warstwy kaptura i lampki (hood.js)
// THREE_DIR – katalog pakietu three (domyślnie ./node_modules/three), OUT – katalog wyników.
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
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out'));
fs.mkdirSync(out, { recursive: true });

const root = (process.env.V3_THREE || path.join(here, '..'));
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png', '.ttf': 'font/ttf' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : /^\/(transitions|bonus_drum)\//.test(u) ? path.join(root, u)
    : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader',
  '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (!m.text().includes('GPU stall')) console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
await page.evaluate((n) => { window.SAMPLES = n; }, +arg('samples', 24));
const only = arg('only', '');
const list = only ? only.split(',') : await page.evaluate('api.LAYERS');
for (const n of list) {
  const t0 = Date.now();
  const url = await page.evaluate((k) => api.render(k), n);
  fs.writeFileSync(path.join(out, `${n}.png`), Buffer.from(url.split(',')[1], 'base64'));
  console.log(n, `${Date.now() - t0} ms`);
}
await br.close();
srv.close();
