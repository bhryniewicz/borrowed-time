// THREE_DIR=<…/three> node render.mjs <katalog wyjściowy>  → {idle,work}<klatka>_{id,lit,glow}.png (pozy: poses.json)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
const poses = JSON.parse(fs.readFileSync(path.join(here, 'poses.json')));
for (const pose of ['idle', 'work'].flatMap((a) => poses[a].map((p, i) => a + i))) {
  await page.goto(`http://127.0.0.1:${srv.address().port}/?p=${encodeURIComponent(JSON.stringify(poses[pose.slice(0, 4)][+pose.slice(4)]))}`);
  await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
  const bad = await page.evaluate('window.failed'); if (bad) { console.error(bad); process.exitCode = 1; break; }
  for (const [k, v] of Object.entries(await page.evaluate('window.out'))) fs.writeFileSync(path.join(out, `${pose}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify(await page.evaluate('window.meta')));
await br.close(); srv.close();
