// Zegar terminu: THREE_DIR=<pakiet three> node render.mjs --out=DIR [--layers=case,dial_a_full] [--samples=24]
// potem pack.py DIR.
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
import { createRequire } from 'node:module';
import { fileURLToPath } from 'node:url';
import { execSync } from 'node:child_process';

const here = path.dirname(fileURLToPath(import.meta.url)),
  root = path.join(here, '..');
const req = createRequire(import.meta.url);
let pw;
try {
  pw = req('playwright');
} catch {
  pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright'));
}
const three = process.env.THREE_DIR || path.join(here, 'node_modules/three');
const arg = (n, d) => (process.argv.find((a) => a.startsWith(`--${n}=`)) || `--${n}=${d}`).split('=')[1];
const out = arg('out', path.join(here, 'out'));
fs.mkdirSync(out, { recursive: true });
const mime = { '.js': 'text/javascript', '.html': 'text/html' };
const srv = http
  .createServer((q, r) => {
    const u = decodeURIComponent(q.url.split('?')[0]);
    const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(root, u);
    if (!fs.existsSync(f)) {
      r.writeHead(404);
      r.end();
      return;
    }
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
await page.goto(`http://127.0.0.1:${srv.address().port}/clock/index.html`);
await page.waitForFunction('window.ready || window.failed', null, { timeout: 180000 });
const failed = await page.evaluate('window.failed');
if (failed) {
  console.error(failed);
  process.exit(1);
}
const n = Number(arg('samples', 24)),
  { LAYERS, FRAMES } = await page.evaluate('({ LAYERS: api.LAYERS, FRAMES: api.FRAMES })');
const save = (name, url) => fs.writeFileSync(path.join(out, name), Buffer.from(url.split(',')[1], 'base64'));
const want = arg('layers', '') ? arg('layers', '').split(',') : LAYERS;
for (const l of want)
  for (let f = 0; f < (l === 'move' ? Number(arg('frames', FRAMES)) : 1); f++)
    save(
      l === 'move' ? `move_${String(f).padStart(2, '0')}.png` : `${l}.png`,
      await page.evaluate(([a, b, s]) => api.shot(a, b, s), [l, f, n]),
    );
await br.close();
srv.close();
