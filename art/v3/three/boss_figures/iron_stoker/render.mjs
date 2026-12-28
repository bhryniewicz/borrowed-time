// THREE_DIR=<pakiet three> node render.mjs <katalog wyników> [taśma:klatka …] – bufory f32 (972×810×4, wiersze od dołu) + meta.json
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
  if (u.startsWith('/save/')) { q.pipe(fs.createWriteStream(path.join(out, path.basename(u) + '.f32'))).on('finish', () => r.end()); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--disable-dev-shm-usage"] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 60000 });
const failed = await page.evaluate('window.failed');
if (failed) { console.error(failed); process.exit(1); }
const count = await page.evaluate('api.COUNT'), pick = process.argv.slice(3), mf = path.join(out, 'meta.json');
const jobs = pick.length ? pick.map((p) => p.split(':')).map(([s, i]) => [s, +i]) : Object.entries(count).flatMap(([s, n]) => [...Array(n).keys()].map((i) => [s, i]));
for (const [s, i] of jobs) { // meta dopisuje się po każdej klatce, więc przerwany render można wznowić od wybranej
  const m = await page.evaluate(([a, b]) => api.render(a, b), [s, i]), old = fs.existsSync(mf) ? JSON.parse(fs.readFileSync(mf)) : {};
  fs.writeFileSync(mf, JSON.stringify({ ...old, [`${s}_${i}`]: m })); console.log(s, i);
}
await br.close(); srv.close();
