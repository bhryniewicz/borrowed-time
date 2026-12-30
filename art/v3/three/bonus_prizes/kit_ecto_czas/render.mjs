// THREE_DIR=<pakiet three> node render.mjs --id=big_souls|big_sand --out=DIR [--mat=mat_b2] [--from=0 --step=1] [--frames=27,40] → DIR/<klatka>_{body,glow}.png; potem pack.py
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, '../../node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out'));
fs.mkdirSync(out, { recursive: true });
const MATTE = ['/mat_presets.js', '/mat_presets.json', '/matte_fluid.js'];  // presety matowe z ../../demon_capsule/
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]), f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : MATTE.includes(u) ? path.join(here, '../../demon_capsule', u) : path.join(here, '..', u === '/' ? 'kit_ecto_czas/index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': path.extname(f) === '.html' ? 'text/html' : 'text/javascript' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => { if (m.type() === 'error' || m.type() === 'warning') console.log('[page]', m.text().slice(0, 1500)); });
await page.goto(`http://127.0.0.1:${srv.address().port}/?id=${arg('id', 'big_souls')}&mat=${arg('mat', '')}`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const n = await page.evaluate('api.FRAMES'), list = [];
if (arg('frames', '')) list.push(...arg('frames', '').split(',').map(Number));
else for (let i = Number(arg('from', 0)); i < n; i += Number(arg('step', 1))) list.push(i);
for (const i of list) {
  const res = await page.evaluate((k) => api.frame(k), i);
  for (const [k, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${String(i).padStart(3, '0')}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
fs.writeFileSync(path.join(out, 'preset.txt'), arg('mat', ''));  // pack.py dobiera obróbkę
fs.writeFileSync(path.join(out, 'events.json'), JSON.stringify(await page.evaluate('api.EVENTS')));
await br.close();
srv.close();
