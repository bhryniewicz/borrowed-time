// Podmalówki klatek kapsuły: node render.mjs <katalog> <zadania.json>   (woła to tasmy.py); zadania = { T, names: [...] }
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
const three = process.env.THREE_DIR;
const [out, jobs] = process.argv.slice(2);
const { T, names } = JSON.parse(fs.readFileSync(jobs));
fs.mkdirSync(out, { recursive: true });
const ALIAS = { '/': 'index.html', '/kit.js': '../../../icons_painted/kit.js', '/g1.js': '../g1.js' };
const mime = { '.js': 'text/javascript', '.html': 'text/html' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, ALIAS[u] ?? u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (m.type() === 'error') console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
for (const n of names) {
  const res = await page.evaluate(([a, b]) => api.shoot(a, b), [n, T]);
  for (const [p, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${n.replaceAll(':', '_')}_${p}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
await br.close();
srv.close();
