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
// klatka 0 pracy = klatka 0 spoczynku; wskazówka wchodzi w czerwone pole i opada po strzale; dysza: cofnięcie → wyrzut (5)
const REST = 1.35, NEEDLE = [REST, .8, .1, -.6, -1.25, -1.6, -.4, .7], SLIDE = [0, -1, -2.4, -3.8, -4.6, 2.6, 1.6, .6], jobs = [['static', 0, REST, 0, true]];
for (let f = 0; f < 6; f++) jobs.push([`idle${f}`, f / 6, REST, 0, false]);
for (let f = 0; f < 8; f++) jobs.push([`work${f}`, (f / 4) % 1, NEEDLE[f], SLIDE[f], false]);
for (const [name, ...arg] of jobs) {
  const s = await page.evaluate((a) => window.shoot(...a), arg);
  for (const k of ['id', 'nrm', 'pos']) fs.writeFileSync(path.join(out, `${name}_${k}.png`), Buffer.from(s[k].split(',')[1], 'base64'));
}
await br.close(); srv.close();
