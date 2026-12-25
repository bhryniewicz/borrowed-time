// node render.mjs <katalog raw> [lista zestawów]   (THREE_DIR = pakiet three; Playwright globalny)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
const pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright'));
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three'), out = process.argv[2];
fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/html' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch();
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
page.on('pageerror', (e) => { console.error(e); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready');
const tapes = await page.evaluate('api.tapes');
for (const k of (process.argv[3] || Object.keys(tapes).join()).split(',')) {
  for (let i = 0; i < tapes[k]; i++) for (const p of ['id', 'lit', ...(k === 'vent' ? ['steam'] : [])]) {
    const u = await page.evaluate((a) => api.render(...a), [k, i, p]);
    fs.writeFileSync(path.join(out, `${k}_${i}_${p}.png`), Buffer.from(u.split(',')[1], 'base64'));
  }
  console.log(k, tapes[k]);
}
await br.close(); srv.close();
