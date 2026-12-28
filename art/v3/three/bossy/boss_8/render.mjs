// THREE_DIR=<...>/node_modules/three node render.mjs <katalog tekstur z matte.py> <katalog wyników> [stan[:klatka,klatka] ...]
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const pw = createRequire(import.meta.url)(path.join(execSync('npm root -g').toString().trim(), 'playwright'));
const [tex, out, ...only] = process.argv.slice(2);
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png', '.json': 'application/json' };
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(process.env.THREE_DIR, u.slice(7))
    : u.startsWith('/tex/') ? path.join(tex, u.slice(5)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const meta = await page.evaluate('api.meta');
fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify(meta));
for (const [state, n] of Object.entries(meta.frames)) {
  const pick = only.find((o) => o.split(':')[0] === state);
  if (only.length && !pick) continue;
  const list = pick && pick.includes(':') ? pick.split(':')[1].split(',').map(Number) : [...Array(n).keys()];
  for (const i of list) {
    const url = await page.evaluate(([s, k]) => api.render(s, k), [state, i]);
    fs.writeFileSync(path.join(out, `${state}_${String(i).padStart(2, '0')}.png`), Buffer.from(url.split(',')[1], 'base64'));
  }
  console.log(state, list.length);
}
await br.close();
srv.close();
