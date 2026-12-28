// THREE_DIR=<pakiet three> node render.mjs <katalog wyników> [taśma:klatka …] – przebiegi id, lit, glow + meta.json
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader"] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const count = await page.evaluate('api.COUNT'), pick = process.argv.slice(3), meta = {};
const jobs = pick.length ? pick.map((p) => p.split(':')).map(([s, i]) => [s, +i]) : Object.entries(count).flatMap(([s, n]) => [...Array(n).keys()].map((i) => [s, i]));
for (const [s, i] of jobs) {
  const res = await page.evaluate(([a, b]) => api.render(a, b), [s, i]);
  meta[`${s}${i}`] = res.meta; delete res.meta;
  for (const [k, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${k}_${s}${i}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
const mf = path.join(out, 'meta.json'), old = pick.length && fs.existsSync(mf) ? JSON.parse(fs.readFileSync(mf)) : {}; // wybrane klatki dopisują się do reszty
fs.writeFileSync(mf, JSON.stringify({ ...old, ...meta }));
await br.close(); srv.close();
