// THREE_DIR=<pakiet three> node render.mjs <katalog wyników> [parts] – mapy kolby i podmalówki efektów bossa 5
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), up = path.dirname(here), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, [out, only] = process.argv.slice(2), PX = 82;
const USED = { idle: 8, walk: 16, attack: 9, hit: 4, die: 4 };  // od piątej klatki śmierci kolby nie ma
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(up, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.setDefaultTimeout(0);
page.on('console', (m) => { if (!/GPU stall|ReadPixels|favicon/.test(m.text())) console.log('[page]', m.text()); });
page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/fx/index.html`);
await page.waitForFunction('window.api', null, { timeout: 120000 });
const save = (n, s) => fs.writeFileSync(path.join(out, `${n}.png`), Buffer.from(s.split(',')[1], 'base64'));
save('glass_empty', await page.evaluate('api.glass(0)'));
save('glass_full', await page.evaluate('api.glass(1)'));
for (const p of await page.evaluate('api.parts')) save(p, await page.evaluate((x) => api.part(x), p));
if (only !== 'parts') for (const [s, n] of Object.entries(USED)) for (let i = 0; i < n; i++) {
  save(`map_${s}_${i}`, await page.evaluate(([a, b, c]) => api.map(a, b, c), [s, i, PX]));
  console.log(s, i);
}
fs.writeFileSync(path.join(out, 'views.json'), JSON.stringify(await page.evaluate('api.VIEW')));
await br.close(); srv.close();
