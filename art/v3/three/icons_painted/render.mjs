// Podmalówki ikon: node render.mjs <grupa> <katalog> [ikona,ikona…]   (woła to art/v3/gen_icons_painted.py)
// Z <grupa>.js bierze ICONS i zapisuje <ikona>_lum.png (światło) i <ikona>_id.png (R = rampa, G = numer części).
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
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three');
const [group, out, only] = process.argv.slice(2);
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader',
  '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (m.type() === 'error') console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/?group=${group}`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
for (const k of only ? only.split(',') : await page.evaluate('kinds')) {
  const res = await page.evaluate((n) => shoot(n), k);
  for (const [p, v] of Object.entries(res)) {
    fs.writeFileSync(path.join(out, `${k}_${p}.png`), Buffer.from(v.split(',')[1], 'base64'));
  }
  console.log(group, k);
}
await br.close();
srv.close();
