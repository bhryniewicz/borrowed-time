// THREE_DIR=<pakiet three> node render.mjs <katalog wyników> [ss=2] [stan:klatka …] – bufory bryły w formacie bossy/kit (f32, 72 px/j.) + meta.json
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), three = process.env.THREE_DIR;
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const [out, ...rest] = process.argv.slice(2), ss = +((rest.find((a) => a.startsWith('ss=')) || 'ss=2').slice(3)), only = rest.filter((a) => a.includes(':')); fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((r, s) => {
  const u = r.url.split('?')[0];
  if (u.startsWith('/save/')) { const c = []; r.on('data', (d) => c.push(d)).on('end', () => { let b = Buffer.concat(c);
    if (ss === 1) { const W = 552, n = b.length / 16 / W, o = Buffer.alloc(b.length * 4); for (let y = 0; y < n * 2; y++) for (let x = 0; x < W * 2; x++) b.copy(o, (y * W * 2 + x) * 16, ((y >> 1) * W + (x >> 1)) * 16, ((y >> 1) * W + (x >> 1)) * 16 + 16); b = o; } // próba: bufor ×2
    fs.writeFileSync(path.join(out, path.basename(u) + '.f32'), b); s.end(); }); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.html': 'text/html' }[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(s);
}).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.setDefaultTimeout(0); page.on('console', (m) => console.log('[page]', m.text().slice(0, 2000)));
await page.goto(`http://127.0.0.1:${srv.address().port}/?ss=${ss}`); await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const bad = await page.evaluate('window.failed'); if (bad) { console.error(bad); await br.close(); process.exit(1); }
const meta = await page.evaluate('api.meta()'); fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify(meta));
const jobs = only.length ? only.map((x) => x.split(':')) : meta.tapes.flatMap((t) => Array.from({ length: t.frames }, (_, i) => [t.name, i]));
for (const [n, i] of jobs) { const t = Date.now(); await page.evaluate(([a, b]) => api.frame(a, b), [n, +i]); console.log(n, i, ((Date.now() - t) / 1000).toFixed(1) + ' s'); }
await br.close(); srv.close();
