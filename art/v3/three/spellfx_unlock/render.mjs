// THREE_DIR=<pakiet three> node render.mjs <katalog> [taśma,taśma…] – klatki <taśma>_<i>_{lum,id}.png (jak icons_painted)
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
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three');
const [out, only] = process.argv.slice(2);
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7))
    : u === '/kit.js' ? path.join(here, '../icons_painted/kit.js')
    : u.startsWith('/icons/') ? path.join(here, '../icons_painted', path.basename(u)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : f.endsWith('.json') ? 'application/json' : 'text/javascript' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (m.type() === 'error') console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const tapes = JSON.parse(fs.readFileSync(path.join(here, 'tapes.json')));
for (const k of only ? only.split(',') : Object.keys(tapes)) {
  for (let i = 0; i < tapes[k].frames; i++) {
    const res = await page.evaluate(([n, f, t]) => shot(n, f, t), [k, i, tapes[k]]);
    for (const [p, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${k}_${i}_${p}.png`), Buffer.from(v.split(',')[1], 'base64'));
  }
  console.log(k, tapes[k].frames);
}
await br.close();
srv.close();
