// THREE_DIR=<pakiet three> [K=4] node render.mjs <katalog wyników> <taśma:klatka …> – bufory f32 (scena.js), kadr z ../mat.json
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const boss = path.dirname(path.dirname(fileURLToPath(import.meta.url))), kit = path.join(boss, '../../bossy/kit'), three = process.env.THREE_DIR, req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const [out, ...jobs] = process.argv.slice(2), K = +(process.env.K || 4), kadr = JSON.parse(fs.readFileSync(path.join(boss, 'mat.json'))).kadr; fs.mkdirSync(out, { recursive: true });
const page0 = '<!doctype html><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module" src="/boss/mat/scena.js"></script>';
const srv = http.createServer((r, s) => {
  const u = r.url.split('?')[0];
  if (u === '/') { s.writeHead(200, { 'content-type': 'text/html' }); s.end(page0); return; }
  if (u.startsWith('/save/')) { r.pipe(fs.createWriteStream(path.join(out, path.basename(u) + '.f32'), { flags: r.url.endsWith('?0') ? 'w' : 'a' })).on('finish', () => s.end()); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/boss/') ? path.join(boss, u.slice(6)) : path.join(kit, path.basename(u));
  if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(s);
}).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'] });
const page = await br.newPage(); page.on('console', (m) => { if (!/GPU stall/.test(m.text())) console.error('[page]', m.text().slice(0, 2000)); }); page.on('pageerror', (e) => { console.error('ERR', e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready', null, { timeout: 180000 });
for (const j of jobs) { const [t, i] = j.split(':'); console.log(j, await page.evaluate((a) => window.go(...a), [t, +i, kadr, K]), 'ms'); }
await br.close(); srv.close();
