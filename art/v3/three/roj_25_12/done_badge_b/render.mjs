// node render.mjs <OUT> [nazwa,nazwa…]   (THREE_DIR = katalog pakietu three)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(process.env.THREE_DIR, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.setDefaultTimeout(0);
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 0 });
const bad = await page.evaluate('window.failed'); if (bad) { console.error(bad); process.exit(1); }
for (const n of (process.argv[3] || 'l1,l2,g0,g1,g2,g3,g4').split(',')) {
  const res = await page.evaluate((k) => api.render(k), n);
  for (const [k, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${n}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
  console.log(n);
}
await br.close(); srv.close();
