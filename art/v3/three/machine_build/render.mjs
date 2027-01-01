// THREE_DIR=<pakiet three> node render.mjs --out=BUF [--frames=0,9,21] → BUF/<back|front>_<nn>_{0,1}.f32 i meta.json; potem pack.py BUF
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
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out'));
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]), f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': path.extname(f) === '.html' ? 'text/html' : 'text/javascript' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.setDefaultTimeout(0);
page.on('console', (m) => { if (m.type() === 'error') console.log('[strona]', m.text().slice(0, 1500)); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed');
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const meta = await page.evaluate('api.meta()');
fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify(meta));
const list = arg('frames', '') ? arg('frames', '').split(',').map(Number) : Array.from({ length: meta.frames }, (_, i) => i);
for (const layer of ['back', 'front']) for (const f of list) {
  const r = await page.evaluate(([l, k]) => api.frame(l, k), [layer, f]);
  r.forEach((s, i) => fs.writeFileSync(path.join(out, `${layer}_${String(f).padStart(2, '0')}_${i}.f32`), Buffer.from(s, 'base64')));
}
await br.close();
srv.close();
