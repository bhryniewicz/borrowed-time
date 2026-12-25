// THREE_DIR=<pakiet three> node render.mjs <katalog na surowe>  -> <odmiana>_tone.png + <odmiana>_id.png (32 px na komórkę)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), out = process.argv[2];
const pw = createRequire(import.meta.url)(path.join(execSync('npm root -g').toString().trim(), 'playwright'));
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.json': 'application/json' };
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  const f = u.startsWith('/three/') ? path.join(process.env.THREE_DIR, u.slice(7)) : u === '/tokens.json'
    ? path.join(here, '../../../../../assets/palette/tokens.json') : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
  fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/`);
await page.waitForFunction('window.ready', null, { timeout: 60000 });
fs.mkdirSync(out, { recursive: true });
for (const k of await page.evaluate('keys')) {
  const res = await page.evaluate((n) => render(n), k);
  ['tone', 'id'].forEach((n, i) => fs.writeFileSync(path.join(out, `${k}_${n}.png`), Buffer.from(res[i].split(',')[1], 'base64')));
}
await br.close(); srv.close();
