// THREE_DIR=<pakiet three> node render.mjs <katalog roboczy> [id…]  → <katalog>/<id>/<stan>_<przebieg>.png (stan: 0 zdrowa, 1 uszkodzona, 2 zniszczona)
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process';
const here = import.meta.dirname, req = createRequire(import.meta.url), three = process.env.THREE_DIR, out = process.argv[2];
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const ids = process.argv.length > 3 ? process.argv.slice(3) : ['resonance_cage', 'mist_compressor', 'soul_separator', 'ecto_still'];
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  if (u.startsWith('/page/')) { r.writeHead(200, { 'content-type': 'text/html' }); r.end(`<!doctype html><meta charset="utf-8"><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module" src="/${u.slice(6)}/scene.js"></script>`); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch();
for (const id of ids) {
  const page = await br.newPage(), dir = path.join(out, id); fs.mkdirSync(dir, { recursive: true });
  page.on('console', (m) => m.type() === 'error' && console.log(`[${id}]`, m.text())); page.on('pageerror', (e) => console.log(`[${id}]`, e.message));
  await page.goto(`http://127.0.0.1:${srv.address().port}/page/${id}`);
  await page.waitForFunction('window.ready', null, { timeout: 60000 });
  for (const s of [0, 1, 2]) {
    for (const [k, v] of Object.entries(await page.evaluate((x) => window.shoot(x), s))) fs.writeFileSync(path.join(dir, `${s}_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
    if (await page.evaluate('!!window.parts')) fs.writeFileSync(path.join(dir, `${s}_data.json`), JSON.stringify(await page.evaluate('window.parts()')));
  }
  await page.close();
}
await br.close(); srv.close();
