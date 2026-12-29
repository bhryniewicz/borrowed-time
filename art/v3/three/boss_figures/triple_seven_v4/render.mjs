// THREE_DIR=<pakiet three> node render.mjs <katalog bossa> <katalog wyników> [taśma:klatka …] – bufory bryły (f32) + meta.json
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), three = process.env.THREE_DIR;
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const [boss, out, ...only] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((r, s) => {
  const u = r.url.split('?')[0];
  if (u.startsWith('/save/')) { r.pipe(fs.createWriteStream(path.join(out, path.basename(u) + '.f32'), { flags: r.url.endsWith('p=0') ? 'w' : 'a' })).on('finish', () => s.end()); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/boss/') ? path.join(boss, u.slice(6)) : path.join(here, u === '/' ? 'index.html' : u.slice(5));
  if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.html': 'text/html' }[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(s);
}).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-dev-shm-usage'] });
const page = await br.newPage(); page.on('console', (m) => console.log('[page]', m.text().slice(0, 3000))); page.on('pageerror', (e) => { console.log('ERR', e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/?px=${process.env.PX || 128}`); await page.waitForFunction('window.ready', null, { timeout: 180000 });
const meta = await page.evaluate('window.meta'); const jobs = only.length ? only.map((x) => x.split(':')) : meta.tapes.flatMap((t) => Array.from({ length: t.frames }, (_, i) => [t.name, i]));
const MJ = path.join(out, 'meta.json'); meta.light = fs.existsSync(MJ) ? JSON.parse(fs.readFileSync(MJ)).light ?? {} : {};   // wznowienie po padzie przeglądarki
for (const [t, i] of jobs) { meta.light[`${t}_${i}`] = await page.evaluate(([a, b]) => window.light(a, b), [t, +i]); console.log(t, i, await page.evaluate(([a, b]) => window.go(a, b), [t, +i]), 'ms'); fs.writeFileSync(MJ, JSON.stringify(meta)); }
await br.close(); srv.close();
