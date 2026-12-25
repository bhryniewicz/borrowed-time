// THREE_DIR=<…>/node_modules/three node render.mjs <katalog wyników>  → {static,idle0-5,work0-7}_{id,nrm,pos}.png, pts.json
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
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.pts', null, { timeout: 90000 });
fs.writeFileSync(path.join(out, 'pts.json'), JSON.stringify(await page.evaluate('window.pts')));
// wskazówka w pracy: rośnie z ładunkiem, spada po błysku (klatka 5)
const NEEDLE = [-.6, -1.0, -1.45, -1.9, -2.3, -2.5, -1.6, -1.0], jobs = [['static', 0, -.6, true]];
for (let f = 0; f < 6; f++) jobs.push([`idle${f}`, f / 6, -.6, false]);
for (let f = 0; f < 8; f++) jobs.push([`work${f}`, (f * 3 / 8) % 1, NEEDLE[f], false]);
for (const [name, ph, ang, hide] of jobs) {
  const s = await page.evaluate(([p, a, h]) => window.shoot(p, a, h), [ph, ang, hide]);
  for (const k of ['id', 'nrm', 'pos']) fs.writeFileSync(path.join(out, `${name}_${k}.png`), Buffer.from(s[k].split(',')[1], 'base64'));
}
await br.close(); srv.close();
