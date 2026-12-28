// THREE_DIR=<.../node_modules/three> node render.mjs --raw=<katalog z prep.py> [--only=walk,idle] [--f=0,5]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
import { COUNT } from './poses.js';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).slice(n.length + 3), raw = arg('raw', ''), three = process.env.THREE_DIR, fsel = arg('f', '');
const srv = http.createServer((r, s) => { const u = r.url.split('?')[0], f = u.startsWith('/raw/') ? path.join(raw, u.slice(5)) : u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; } s.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png' }[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(s); }).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text().slice(0, 900))); page.on('pageerror', (e) => { console.log('ERR', e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready', null, { timeout: 180000 });
for (const s of arg('only', Object.keys(COUNT).join(',')).split(',')) for (let i = 0; i < COUNT[s]; i++) { if (fsel && !fsel.split(',').includes(String(i))) continue;
  const o = await page.evaluate(([a, b]) => window.go(a, b), [s, i]); fs.writeFileSync(path.join(raw, `f_${s}_${String(i).padStart(2, '0')}.png`), Buffer.from(o.png, 'base64')); fs.writeFileSync(path.join(raw, `f_${s}_${String(i).padStart(2, '0')}.json`), JSON.stringify({ hat: o.hat, ...o.pose })); }
await br.close(); srv.close();
