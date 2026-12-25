// THREE_DIR=<pakiet three> node render.mjs <katalog surowych> [stany po przecinku]; Playwright globalny.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const page0 = '<!doctype html><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module">try{window.api=await import("/scene.js");window.ready=1}catch(e){window.failed=String(e.stack||e)}</script>';
const srv = http.createServer((q, r) => {
  if (q.url === '/') { r.writeHead(200, { 'content-type': 'text/html' }); r.end(page0); return; }
  const f = q.url.startsWith('/three/') ? path.join(three, q.url.slice(7)) : path.join(here, q.url);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.on('console', (m) => { if (m.type() === 'error') console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready || window.failed');
const bad = await page.evaluate('window.failed'); if (bad) { console.error(bad); process.exit(1); }
const only = process.argv[3]?.split(',');
for (const n of only || await page.evaluate('Object.keys(api.states)')) {
  const res = await page.evaluate((k) => api.render(api.states[k]), n);
  for (const [k, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${n}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
await br.close(); srv.close();
