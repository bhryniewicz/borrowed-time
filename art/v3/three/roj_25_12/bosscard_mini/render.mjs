// THREE_DIR=<.../node_modules/three> node render.mjs --out=<katalog roboczy> [--q=16] [--layers=amb,green,...]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).slice(n.length + 3);
const out = arg('out', '/tmp/bg3d'), q = +arg('q', 8), three = process.env.THREE_DIR; fs.mkdirSync(out, { recursive: true });
const font = path.join(here, '../../../../../assets/fonts/GrenzeGotisch-Variable.ttf');
const srv = http.createServer((r, s) => {
  const u = r.url.split('?')[0];
  if (u.startsWith('/save/')) { r.pipe(fs.createWriteStream(path.join(out, path.basename(u).replace(':', '_') + '.f32'))).on('finish', () => s.end()); return; }
  const f = u === '/font.ttf' ? font : u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.html': 'text/html' }[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(s);
}).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.setDefaultTimeout(0); page.on('console', (m) => console.log('[page]', m.text().slice(0, 1500))); page.on('pageerror', (e) => { console.log('ERR', e.stack); process.exit(1); });
const LAY = arg('layers', 'room:amb,room:red,room:green,room:warm,room:emit,room:normal,boss:amb,boss:key,boss:red,boss:green,boss:emit,boss:normal,boss:mask,front:amb,front:red,front:green,front:emit,front:normal,front:mask').split(',');
await page.goto(`http://127.0.0.1:${srv.address().port}/?g=${[...new Set(LAY.map((l) => l.split(':')[0]))]}`); await page.waitForFunction('window.ready', null, { timeout: 600000 });
for (const l of LAY) { const [g, n] = l.split(':'); console.log(l, await page.evaluate(([a, b, c]) => window.go(a, b, c), [g, n, q]), 'ms'); }
await br.close(); srv.close();
