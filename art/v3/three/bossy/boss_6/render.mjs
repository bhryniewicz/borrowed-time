// Podmalówka bossa 6: THREE_DIR=<pakiet three> node render.mjs --out=DIR --tex=paint.png [--only=walk:0,4,8] [--ss=1.5]
//   → DIR/<stan>_<nn>.png (RGBA) + DIR/<stan>_<nn>.json (punkty dla piorunów i krwi)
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
const arg = (k, d) => (process.argv.find((a) => a.startsWith(`--${k}=`)) || `--${k}=${d}`).slice(k.length + 3);
const three = process.env.THREE_DIR, out = arg('out', path.join(here, 'out')), tex = arg('tex', '');
fs.mkdirSync(out, { recursive: true });
const root = path.resolve(arg('dir', here)); // fx/ = twarz z umiejętności
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u === '/paint.png' ? tex : path.join(root, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/?ss=${arg('ss', '1.5')}`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); await br.close(); srv.close(); process.exit(1); }
const states = await page.evaluate('api.STATES'), only = arg('only', '');
const jobs = only ? only.split(';').flatMap((s) => { const [n, f] = s.split(':');
  return (f ? f.split(',').map(Number) : [...Array(states[n]).keys()]).map((i) => [n, i]); })
  : Object.entries(states).flatMap(([n, c]) => [...Array(c).keys()].map((i) => [n, i]));
for (const [n, i] of jobs) {
  const t = Date.now(), r = await page.evaluate(([a, b]) => api.frame(a, b), [n, i]);
  const base = path.join(out, `${n}_${String(i).padStart(2, '0')}`);
  fs.writeFileSync(`${base}.png`, Buffer.from(r.png.split(',')[1], 'base64'));
  fs.writeFileSync(`${base}.json`, JSON.stringify(r.pts));
  console.log(n, i, ((Date.now() - t) / 1000).toFixed(1) + 's');
}
await br.close();
srv.close();
