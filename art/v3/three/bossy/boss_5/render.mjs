// THREE_DIR=<pakiet three> node render.mjs <farba.png> <katalog wyników> [--px=72] [taśma:klatka …]
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, [paint, out, ...rest] = process.argv.slice(2);
const px = (rest.find((a) => a.startsWith('--px=')) || '--px=72').slice(5), pick = rest.filter((a) => !a.startsWith('--'));
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u === '/farba.png' ? paint : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : f.endsWith('.png') ? 'image/png' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.setDefaultTimeout(0);
page.on('console', (m) => { if (!/GPU stall|ReadPixels/.test(m.text())) console.log('[page]', m.text()); });
await page.goto(`http://127.0.0.1:${srv.address().port}/?px=${px}`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const count = await page.evaluate('api.COUNT'), mf = path.join(out, 'meta.json');
const meta = fs.existsSync(mf) ? JSON.parse(fs.readFileSync(mf)) : {};
meta.px = +px; meta.loop_units = await page.evaluate('api.LOOP_UNITS');
const jobs = pick.length ? pick.flatMap((p) => { const [s, i] = p.split(':'); return i === undefined ? [...Array(count[s]).keys()].map((k) => [s, k]) : [[s, +i]]; })
  : Object.entries(count).flatMap(([s, n]) => [...Array(n).keys()].map((i) => [s, i]));
for (const [s, i] of jobs) {
  const t0 = Date.now(), res = await page.evaluate(([a, b]) => api.render(a, b), [s, i]);
  meta[`${s}${i}`] = res.meta;
  fs.writeFileSync(path.join(out, `${s}_${i}.png`), Buffer.from(res.lit.split(',')[1], 'base64'));
  console.log(s, i, `${Date.now() - t0} ms`);
}
fs.writeFileSync(mf, JSON.stringify(meta));
await br.close(); srv.close();
