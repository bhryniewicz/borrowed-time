// THREE_DIR=<pakiet three> node render.mjs <katalog wyjściowy> [tylko ta taśma]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready', null, { timeout: 60000 });
const ui = path.join(here, '../../../../../assets/ui/reels');  // symbole gry jako dane do wokseli
await page.evaluate((m) => api.load(m), Object.fromEntries(['bolt', 'mark', 'frenzy', 'rain', 'overtime', 'repair', 'blast']
  .map((k) => [k, 'data:image/png;base64,' + fs.readFileSync(path.join(ui, `sym_${k}.png`), 'base64')])));
for (const [k, t] of Object.entries(await page.evaluate("api.tapes")).filter(([k]) => !process.argv[3] || k === process.argv[3])) for (let i = 0; i < t.frames; i++) for (const l of t.layers)
  fs.writeFileSync(path.join(out, `${k}_${i}_${l}.png`), Buffer.from((await page.evaluate((a) => api.render(...a), [k, i, l])).split(',')[1], 'base64'));
await br.close(); srv.close();
