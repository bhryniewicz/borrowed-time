// THREE_DIR=<pakiet three> node render.mjs <bufory> [id…] – surowe bufory RGBA (dół -> góra): 164×138 rysunek, 120×120 widok sprite'a.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), [out, ...only] = process.argv.slice(2);
const VIEW = JSON.parse(fs.readFileSync(path.join(here, 'views.json'), 'utf8'));
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(process.env.THREE_DIR, u.slice(7)) : u.startsWith('/trap/') ? path.join(here, '..', `trap_${u.slice(6)}`) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); return r.end(); }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
for (const k of only.length ? only : Object.keys(VIEW)) {
  const page = await br.newPage();
  page.on('console', (m) => { if (m.type() !== 'warning') console.log(m.text()); }); page.on('pageerror', (e) => console.log('[err]', k, e.message));
  await page.goto(`http://127.0.0.1:${srv.address().port}/`);
  await page.waitForFunction('window.ready', null, { timeout: 60000 });
  const res = await page.evaluate(([n, v]) => draw(n, 164, 138, v, 3.2), [k, VIEW[k]]);
  for (const [n, a] of Object.entries(res)) fs.writeFileSync(path.join(out, `${k}_${n}.raw`), Buffer.from(a));
  await page.close();
}
await br.close(); srv.close();
