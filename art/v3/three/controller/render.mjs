// Render klatek „Wizyty kontrolera”: node render.mjs <stamp|siren|burst|sign|tape> --out=DIR [--stamp=KONTROLA]
//   [--frames=0,5] [--samples=N]. THREE_DIR – katalog pakietu three (wersja jak w ../transitions/package.json).
// Każda klatka = PNG z kanałem alfa (kolor już pomnożony przez alfę – pack.py i Godot tak go traktują).
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), up = path.dirname(here), repo = path.join(here, '../../../..');
const req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(up, 'transitions/node_modules/three');
const kind = process.argv[2];
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out', kind));
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png', '.ttf': 'font/ttf' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/game/') ? path.join(repo, u.slice(6))
    : path.join(up, u);
  if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (!/GL Driver|GPU stall/.test(m.text())) console.log('[page]', m.text()); });
const stamp = encodeURIComponent(arg('stamp', 'KONTROLA'));
await page.goto(`http://127.0.0.1:${srv.address().port}/controller/index.html?kind=${kind}&stamp=${stamp}`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const total = await page.evaluate('api.frames'), pick = arg('frames', '');
const list = pick ? pick.split(',').map(Number) : [...Array(total).keys()];
for (const i of list) {
  const t0 = Date.now(), url = await page.evaluate(([f, s]) => api.render(f, s), [i, Number(arg('samples', 0))]);
  fs.writeFileSync(path.join(out, `f_${String(i).padStart(3, '0')}.png`), Buffer.from(url.split(',')[1], 'base64'));
  console.log(kind, i, `${Date.now() - t0} ms`);
}
await br.close();
srv.close();
