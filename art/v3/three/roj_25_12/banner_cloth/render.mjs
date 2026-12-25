// THREE_DIR=<pakiet three> node render.mjs --out=DIR [--samples=24] [--only=big,small]; potem pack.py DIR.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out'));
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader',
  '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/index.html`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
const bad = await page.evaluate('window.failed');
if (bad) { console.error(bad); process.exit(1); }
const states = await page.evaluate('api.states');
fs.writeFileSync(path.join(out, 'states.json'), JSON.stringify(states));
const only = arg('only', '');
for (const s of states) {
  if (only && !only.split(',').includes(s.name)) continue;
  const res = await page.evaluate(([n, k]) => api.shot(n, k), [s.name, Number(arg('samples', 24))]);
  for (const k of ['lum', 'id']) fs.writeFileSync(path.join(out, `${s.name}_${k}.png`), Buffer.from(res[k].split(',')[1], 'base64'));
}
await br.close();
srv.close();
