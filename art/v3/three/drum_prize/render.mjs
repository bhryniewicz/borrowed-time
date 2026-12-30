// Pokaz wygranej wielkiego bębna: THREE_DIR=<pakiet three> node render.mjs --out=DIR [--only=big_blood,jackpot] [--step=3]
// Zapisuje <nagroda>.idx (numery barw 440×320 na klatkę) i <nagroda>.json; potem pack.py DIR.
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
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out')), step = Number(arg('step', 1));
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html' };
// kit pokazu jest pod /prizekit.js, bo ikony (g3.js, g1.js, coin.js) importują swoje klocki spod /kit.js
const ALIAS = { '/prizekit.js': 'kit.js', '/kit.js': '../icons_painted/kit.js', '/coin.js': '../icons_painted/coin.js', '/g1.js': '../ikony/G1/g1.js',
  '/g3.js': '../ikony/G3/g3.js', '/ruch.js': '../ikony/G1/kapsula/ruch.js' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]);
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, ALIAS[u] ?? u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
const page = await br.newPage();
page.on('console', (m) => { if (m.type() === 'error') console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/index.html`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const list = arg('only', '') ? arg('only', '').split(',') : await page.evaluate('Object.keys(api.PRIZES)');
for (const id of list) {
  const info = await page.evaluate((s) => api.open(s), id);
  const buf = [];
  for (let i = 0; i < info.frames; i += step) buf.push(Buffer.from(await page.evaluate((k) => api.frame(k), i), 'base64'));
  fs.writeFileSync(path.join(out, `${id}.idx`), Buffer.concat(buf));
  fs.writeFileSync(path.join(out, `${id}.json`), JSON.stringify({ ...info, frames: buf.length }));
  console.log(id, buf.length);
}
await br.close();
srv.close();
