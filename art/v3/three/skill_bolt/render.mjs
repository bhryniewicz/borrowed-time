// Klatki „Burzy”: node render.mjs <bolt0…3|hit0…2|arc|jump|crawl|scorch>[,…] --out=DIR [--frames=0,5]
// THREE_DIR – katalog pakietu three 0.188 (jak ../transitions/package.json).
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const base = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(base, '../transitions/node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const here = path.resolve(arg('dir', base));  // --dir: zestawy innej umiejętności (../skill_fx)
const root = arg('out', path.join(here, 'out')), pick = arg('frames', '');
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u);
  if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--ignore-gpu-blocklist'] });
for (const kind of process.argv[2].split(',')) {
  const page = await br.newPage(), out = path.join(root, kind), t0 = Date.now();
  fs.mkdirSync(out, { recursive: true });
  page.on('console', (m) => { if (!/GL Driver|GPU stall/.test(m.text())) console.log('[page]', m.text()); });
  await page.goto(`http://127.0.0.1:${srv.address().port}/index.html?kind=${kind}`);
  await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
  const failed = await page.evaluate('window.failed');
  if (failed) { console.error(failed); process.exit(1); }
  const list = pick ? pick.split(',').map(Number) : [...Array(await page.evaluate('api.frames')).keys()];
  for (const i of list) {
    const url = await page.evaluate((f) => api.render(f), i);
    fs.writeFileSync(path.join(out, `f_${String(i).padStart(2, '0')}.png`), Buffer.from(url.split(',')[1], 'base64'));
  }
  console.log(kind, list.length, `${Date.now() - t0} ms`);
  await page.close();
}
await br.close();
srv.close();
