// Render brył: THREE_DIR=<…>/node_modules/three node render.mjs <katalog> [folder sceny, domyślnie char_glyphs]
// → <znak>_{id,nrm}_000.png (84×84, ×8)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), root = path.join(here, '..');
const pw = createRequire(import.meta.url)(path.join(execSync('npm root -g').toString().trim(), 'playwright'));
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three');
const out = process.argv[2] || path.join(here, 'out');
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(root, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
  ...(fs.existsSync('/opt/pw-browsers/chromium') && { executablePath: '/opt/pw-browsers/chromium' }) });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/${process.argv[3] || 'char_glyphs'}/index.html`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
for (const k of await page.evaluate('[...api.kinds]')) {
  const res = await page.evaluate((n) => api.render(n), k);
  for (const [n, u] of Object.entries(res)) fs.writeFileSync(path.join(out, `${n}_000.png`), Buffer.from(u.split(',')[1], 'base64'));
  console.log(k);
}
await br.close();
srv.close();
