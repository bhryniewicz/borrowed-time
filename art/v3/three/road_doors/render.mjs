// THREE_DIR=<pakiet three> node render.mjs --out=DIR [--only=top,left] → DIR/<wariant>_<klatka>_{lit,idm,nrm}.png
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out')), K = JSON.parse(fs.readFileSync(path.join(here, 'kadry.json')));
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]), f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': path.extname(f) === '.html' ? 'text/html' : 'text/javascript' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.setDefaultTimeout(0);
page.on('console', (m) => { if (m.type() === 'error') console.log('[strona]', m.text().slice(0, 1500)); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed');
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
for (const kind of arg('only', 'top,left,right,bottom').split(',')) {
  for (let i = 0; i < K.otwarcie.length; i++) {
    const r = await page.evaluate(([a, o, c, k]) => api.shot(a, o, c, k), [kind, K.otwarcie[i], K[kind], K.gestosc * K.probki]);
    for (const n in r) fs.writeFileSync(path.join(out, `${kind}_${i}_${n}.png`), Buffer.from(r[n].split(',')[1], 'base64'));
  }
  console.log(kind);
}
await br.close();
srv.close();
