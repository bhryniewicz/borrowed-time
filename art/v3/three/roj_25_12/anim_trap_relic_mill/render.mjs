// THREE_DIR=<pakiet three> node render.mjs <katalog wyników>  – przebiegi id / lit / red / rest dla taśm idle (6) i work (8) + bare (bez części ruchomych)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three'), out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const bad = await page.evaluate('window.failed'); if (bad) { console.error(bad); process.exit(1); }
for (const [tape, n] of [['idle', 6], ['work', 8]]) for (let k = -1; k < n; k++) {   // -1 = część nieruchoma sama
  const [o, info] = await page.evaluate(([t, i]) => api.render(t, Math.max(i, 0), i < 0), [tape, k]), tag = k < 0 ? `${tape}_bare` : `${tape}_${k}`;
  for (const [p, v] of Object.entries(o)) fs.writeFileSync(path.join(out, `${p}_${tag}.png`), Buffer.from(v.split(',')[1], 'base64'));
  fs.writeFileSync(path.join(out, `info_${tape}.json`), JSON.stringify(info));
}
await br.close(); srv.close();
