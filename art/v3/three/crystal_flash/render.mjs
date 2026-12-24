// Błysk kryształu: THREE_DIR=<pakiet three> node render.mjs --out=DIR [--stones=garnet,opal]; potem pack.py DIR.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), repo = path.join(here, '../../../..');
const req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out'));
fs.mkdirSync(out, { recursive: true });
const icons = Object.fromEntries(JSON.parse(fs.readFileSync(path.join(repo, 'data/assets.json'))).assets
  .filter((a) => a.id.startsWith('icon_crystal_')).map((a) => [a.id.slice(13), a.file]));
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7))
    : u.startsWith('/icons/') ? path.join(repo, icons[path.basename(u, '.png')]) : path.join(here, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (m.type() === 'error') console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/index.html`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const list = arg('stones', '') ? arg('stones', '').split(',') : await page.evaluate('Object.keys(api.STONES)');
for (const id of list) {
  const fr = await page.evaluate((s) => api.strip(s), id);
  fr.forEach((u, i) => fs.writeFileSync(path.join(out, `${id}_${String(i).padStart(2, '0')}.png`),
    Buffer.from(u.split(',')[1], 'base64')));
  console.log(id, fr.length);
}
await br.close();
srv.close();
