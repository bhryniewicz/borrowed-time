// THREE_DIR=<pakiet three> node render.mjs --out=DIR [--ss=2] [--only=s1,s2_bg] [--dalej=1 – tylko brakujące] → DIR/<warstwa>.png (barwa × alfa, ×ss) i meta.json; potem finish.py DIR.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out')); fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => { const u = decodeURIComponent(q.url.split('?')[0]), f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; } r.writeHead(200, { 'content-type': path.extname(f) === '.html' ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r); }).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-dev-shm-usage'] }), page = await br.newPage();
page.on('console', (m) => { if (m.type() !== 'debug' && !/GPU stall/.test(m.text())) console.log('[page]', m.text().slice(0, 1500)); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed'); if (failed) { console.error(failed); await br.close(); process.exit(1); }
const ss = Number(arg('ss', 2)), only = arg('only', '').split(',').filter(Boolean), mf = path.join(out, 'meta.json'), meta = fs.existsSync(mf) ? JSON.parse(fs.readFileSync(mf)) : {};
page.setDefaultTimeout(600000);
for (const id of await page.evaluate('api.LIST')) { if (only.length && !only.some((o) => id === o || id.startsWith(o + '_'))) continue; if (arg('dalej', '') && meta[id] && fs.existsSync(path.join(out, `${id}.png`))) continue; const t = Date.now();
  const res = await page.evaluate(([k, s]) => api.render(k, s), [id, ss]); fs.writeFileSync(path.join(out, `${id}.png`), Buffer.from(res.png.split(',')[1], 'base64')); meta[id] = res.meta; fs.writeFileSync(mf, JSON.stringify(meta)); console.log(id, Date.now() - t, 'ms'); }
fs.writeFileSync(mf, JSON.stringify(meta)); await br.close(); srv.close();
