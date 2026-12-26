// THREE_DIR=<.../node_modules/three> node render.mjs --m=rep|booth|seal --out=<katalog roboczy> [--q=16] [--layers=amb,green,...]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).slice(n.length + 3);
const out = arg('out', '/tmp/bosscard'), q = +arg('q', 16), three = process.env.THREE_DIR; fs.mkdirSync(out, { recursive: true });
const font = path.join(here, '../../../../../assets/fonts/GrenzeGotisch-Variable.ttf');
const mod = arg('m', 'rep'), GR = { rep: ['m0', 'm1'], booth: ['b'], seal: ['f0', 'f1', 'f2'] }[mod], LS = { rep: 'amb,key,volt,lamp,fill,emit,normal,depth', booth: 'amb,key,volt,disc,far,emit,normal,depth', seal: 'amb,key,fill,emit,normal,depth' }[mod];
const DEF = GR.flatMap((g) => LS.split(',').map((l) => `${g}_${l}`)).join(',');
const srv = http.createServer((r, s) => {
  const u = r.url.split('?')[0];
  if (u.startsWith('/save/')) { r.pipe(fs.createWriteStream(path.join(out, path.basename(u) + '.f32'))).on('finish', () => s.end()); return; }
  const f = u.startsWith('/raw/') ? path.join(out, u.slice(5)) : u === '/font.ttf' ? font : u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.html': 'text/html' }[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(s);
}).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.on('console', (m) => console.log('[page]', m.text().slice(0, 1500))); page.on('pageerror', (e) => { console.log('ERR', e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/?m=${mod}&s=${arg('scale', 1)}`); await page.waitForFunction('window.ready', null, { timeout: 120000 });
for (const l of arg('layers', DEF).split(',')) console.log(l, await page.evaluate(([a, b]) => window.go(a, b), [l, q]), 'ms');
await br.close(); srv.close();
