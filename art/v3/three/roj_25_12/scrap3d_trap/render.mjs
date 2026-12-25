// THREE_DIR=<pakiet three> node render.mjs <katalog_na_surowe>
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), out = process.argv[2];
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR;
const html = `<script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script>
<script type="module">import {shoot} from '/scene.js'; window.shoot=shoot;</script>`;
const srv = http.createServer((q, r) => {
  if (q.url === '/') { r.writeHead(200, { 'content-type': 'text/html' }); r.end(html); return; }
  const f = q.url.startsWith('/three/') ? path.join(three, q.url.slice(7)) : path.join(here, q.url);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log(e));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.shoot', null, { timeout: 60000 });
fs.mkdirSync(out, { recursive: true });
for (const k of ['1', '2', '1_s', '2_s']) fs.writeFileSync(path.join(out, `raw_${k}.png`), Buffer.from((await page.evaluate((x) => shoot(x), k)).split(',')[1], 'base64'));
await br.close(); srv.close();
