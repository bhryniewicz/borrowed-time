// Klatki zmiany bohatera: node render.mjs <condemned|butcher|penitent|gambler|clockmaker> --out=DIR
//   [--frames=0,5,12] [--samples=N]. THREE_DIR – katalog pakietu three (domyślnie ./node_modules/three).
// `--frames` nie zapisuje pełnych danych ruchu (data.json) – do pack.py potrzebny render całości.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), up = path.join(here, '..'), repo = path.join(here, '../../../..');
const req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three');
const kind = process.argv[2];
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out', kind));
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png', '.ttf': 'font/ttf' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/game/') ? path.join(repo, u.slice(6))
    : path.join(up, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (!/GPU stall|favicon/.test(m.text())) console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/char_enter/index.html?kind=${kind}`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const total = await page.evaluate('api.frames'), pick = arg('frames', '');
const list = pick ? pick.split(',').map(Number) : [...Array(total).keys()], t0 = Date.now();
for (const i of list) {
  const res = await page.evaluate(([f, s]) => api.render(f, s), [i, Number(arg('samples', 0))]);
  for (const [k, v] of Object.entries(res))
    fs.writeFileSync(path.join(out, `${k}_${String(i).padStart(3, '0')}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
console.log(kind, list.length, 'klatek', Math.round((Date.now() - t0) / 1000), 's');
fs.writeFileSync(path.join(out, pick ? 'data_part.json' : 'data.json'), JSON.stringify(await page.evaluate('api.data()')));
await br.close();
srv.close();
