// Render: node render.mjs <drum_win|drum_lose|frame|pawl|console|key_go|key_take|photo> [--frames=0,5] [--samples=N] [--out=DIR]
// Zdjęcie (photo) potrzebuje gotowych znaków: najpierw gen_symbols.py.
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
const kind = process.argv[2];
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out', kind));
fs.mkdirSync(out, { recursive: true });

const root = path.join(here, '..');
const SYM = path.join(here, '../../../../assets/ui/alembic_distill');
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png', '.ttf': 'font/ttf' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/sym/') ? path.join(SYM, `sym_${u.slice(5)}`)
    : u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/transitions/') ? path.join(root, u) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader',
  '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/?kind=${kind}`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const total = await page.evaluate('api.frames');
const pick = arg('frames', '');
const list = pick ? pick.split(',').map(Number) : [...Array(total).keys()];
const samples = Number(arg('samples', 0));
const save = (name, url) => fs.writeFileSync(path.join(out, name), Buffer.from(url.split(',')[1], 'base64'));
for (const i of list) {
  const t0 = Date.now();
  const res = await page.evaluate(([f, s]) => api.render(f, s), [i, samples]);
  for (const [k, v] of Object.entries(res)) save(`${k}_${String(i).padStart(3, '0')}.png`, v);
  console.log(kind, i, `${Date.now() - t0} ms`);
}
const data = await page.evaluate('api.data ? api.data() : null');
if (data) fs.writeFileSync(path.join(out, 'data.json'), JSON.stringify(data));
await br.close();
srv.close();
