// THREE_DIR=<…>/node_modules/three node render.mjs <katalog na surowe przebiegi>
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
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three');
const out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
page.on('pageerror', (e) => { console.error(e); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.shoot', null, { timeout: 120000 });
const poses = JSON.parse(fs.readFileSync(path.join(here, 'poses.json')));
for (const [loop, list] of Object.entries(poses)) for (const [i, p] of list.entries()) {
  const res = await page.evaluate((q) => window.shoot(q), p), d = path.join(out, `${loop}_${i}`);
  fs.mkdirSync(d, { recursive: true });
  for (const k of ['id', 'lit']) fs.writeFileSync(path.join(d, `${k}.png`), Buffer.from(res[k].split(',')[1], 'base64'));
  fs.writeFileSync(path.join(d, 'data.json'), JSON.stringify(res.data));
}
await br.close();
srv.close();
