// THREE_DIR=<pakiet three> node render.mjs <surowe> [taśma…]  → <taśma>_<klatka>_{id,nrm,pos}.png
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), out = process.argv[2], only = process.argv.slice(3);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(process.env.THREE_DIR, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready', null, { timeout: 60000 });
const strips = await page.evaluate('STRIPS');
for (const [n, s] of Object.entries(strips)) if (!only.length || only.includes(n)) for (let f = 0; f < s.n; f++)
  for (const [k, v] of Object.entries(await page.evaluate(([a, b]) => shoot(a, b), [n, f]))) fs.writeFileSync(path.join(out, `${n}_${f}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
await br.close(); srv.close();
