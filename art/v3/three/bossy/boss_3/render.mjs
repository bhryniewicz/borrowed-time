// Boss 3: THREE_DIR=<pakiet three> node render.mjs KATALOG [--only=walk,idle]
// KATALOG ma body.png, pend.png, relief.png (matte.py); wynik: KATALOG/f_<stan>_<nn>.png. Potem paint.py KATALOG.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url));
const pw = createRequire(import.meta.url)(path.join(execSync('npm root -g').toString().trim(), 'playwright'));
const three = process.env.THREE_DIR;
const dir = process.argv[2];
const only = (process.argv.find((a) => a.startsWith('--only=')) || '--only=').slice(7);
const mime = { '.js': 'text/javascript', '.html': 'text/html', '.png': 'image/png' };
const srv = http
  .createServer((q, r) => {
    const u = decodeURIComponent(q.url.split('?')[0]);
    const f = u.startsWith('/three/')
      ? path.join(three, u.slice(7))
      : u.startsWith('/tex/')
        ? path.join(dir, u.slice(5))
        : path.join(here, u);
    if (!fs.existsSync(f)) return r.writeHead(404).end();
    r.writeHead(200, { 'content-type': mime[path.extname(f)] || 'application/octet-stream' });
    fs.createReadStream(f).pipe(r);
  })
  .listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({
  args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
});
const page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text()));
page.on('pageerror', (e) => console.log('[blad]', e.message));
await page.goto(`http://127.0.0.1:${srv.address().port}/index.html`);
await page.waitForFunction('window.api', null, { timeout: 120000 });
const states = await page.evaluate('api.STATES');
for (const [s, n] of Object.entries(states)) {
  if (only && !only.split(',').includes(s)) continue;
  for (let f = 0; f < n; f++) {
    const url = await page.evaluate(([a, b]) => api.shot(a, b), [s, f]);
    fs.writeFileSync(path.join(dir, `f_${s}_${String(f).padStart(2, '0')}.png`), Buffer.from(url.split(',')[1], 'base64'));
  }
}
await br.close();
srv.close();
