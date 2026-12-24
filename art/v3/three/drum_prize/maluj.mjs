// Klatki malowanej sceny: THREE_DIR=<pakiet three> node maluj.mjs krew --out=DIR [--frames=0,24,30] [--samples=6] [--jobs=4] [--dalej]
// --dalej = tylko brakujące klatki. Zapisuje DIR/<klatka>.raw (trzy warstwy 768×600 RGBA premultiplied, od dołu) i DIR/data.json; potem maluj.py.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw;
try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR || path.join(here, '../node_modules/three'), name = process.argv[2];
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out', name)), samples = Number(arg('samples', 6)), jobs = Number(arg('jobs', 4));
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png' };
const srv = http.createServer((q, r) => {
  const u = decodeURIComponent(q.url.split('?')[0]), f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch();
const open = async () => {
  const page = await br.newPage();
  page.on('console', (m) => { if (m.type() === 'error') console.log('[page]', m.text().slice(0, 600)); });
  await page.goto(`http://127.0.0.1:${srv.address().port}/scene.html?s=${name}`);
  await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
  const bad = await page.evaluate('window.failed');
  if (bad) { console.error(bad); process.exit(1); }
  return page;
};
const first = await open(), info = await first.evaluate('({ T: api.T, frames: api.frames })');
const have = (i) => process.argv.includes('--dalej') && fs.existsSync(path.join(out, `${String(i).padStart(3, '0')}.raw`));
const list = (arg('frames', '') ? arg('frames', '').split(',').map(Number) : [...Array(info.frames).keys()]).filter((i) => !have(i));
fs.writeFileSync(path.join(out, 'data.json'), JSON.stringify(info));
const t0 = Date.now(), pages = [first, ...await Promise.all([...Array(Math.max(0, Math.min(jobs, list.length) - 1))].map(open))], todo = [...list];
let crashes = 0;
await Promise.all(pages.map(async (page) => {
  while (todo.length) { const i = todo.shift();
    try { const b = await page.evaluate(([k, n]) => api.frame(k, n), [i, samples]);
      fs.writeFileSync(path.join(out, `${String(i).padStart(3, '0')}.raw`), Buffer.from(b, 'base64'));
    } catch (e) { if (++crashes > 12) throw e;      // brak pamięci zabija kartę przeglądarki – nowa karta, ta sama klatka
      todo.unshift(i); await page.close().catch(() => {}); page = await open(); } }
}));
console.log(name, list.length, 'kl.', ((Date.now() - t0) / 1000).toFixed(0), 's');
await br.close();
srv.close();
