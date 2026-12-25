// Render: THREE_DIR=<pakiet three> node render.mjs --out=DIR   → mech|tesla|ecto|seal _id/_nrm.png
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, '..');
const req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(root, 'node_modules/three');
const out = (process.argv.find((a) => a.startsWith('--out=')) || `--out=${path.join(here, 'out')}`).slice(6);
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html' };
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7))
    : /^\/(transitions|alembic_distill)\//.test(u) ? path.join(root, u) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); await br.close(); srv.close(); process.exit(1); }
for (const [k, v] of Object.entries(await page.evaluate('api.render()')))
  fs.writeFileSync(path.join(out, `${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
await br.close();
srv.close();
