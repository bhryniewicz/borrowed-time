// node render.mjs <katalog_wyjscia> [--scale=1] [--poses=booth,rep_smile,...]; THREE_DIR = pakiet three
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)); const req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.html': 'text/html' }[path.extname(f)] || 'text/plain' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'] });
const page = await br.newPage(); page.setDefaultTimeout(0);
page.on('console', (m) => console.log('[page]', m.text().slice(0, 1500))); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready');
for (const p of arg('poses', 'booth,rep_smile,rep_fury,seal0,seal1,seal2,paper,event').split(',')) {
  const t = Date.now(); const url = await page.evaluate(([a, s]) => renderPose(a, s), [p, Number(arg('scale', 1))]);
  fs.writeFileSync(path.join(out, `${p}.png`), Buffer.from(url.split(',')[1], 'base64')); console.log(p, Date.now() - t, 'ms');
}
await br.close(); srv.close();
