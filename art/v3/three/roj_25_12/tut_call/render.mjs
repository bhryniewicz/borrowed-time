// THREE_DIR=<.../node_modules/three> node render.mjs <katalog roboczy> <sceny po przecinku|all> [próbki=20] [warstwy]
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { execSync } from 'node:child_process';
const here = import.meta.dirname, req = createRequire(import.meta.url), [, , out, which = 'all', q = '20', only = 'amb,key,green,red,emit,depth'] = process.argv, three = process.env.THREE_DIR; fs.mkdirSync(out, { recursive: true });
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const JOBS = { bubble: [['bubble', 'bubble', { down: 0 }], ['bubble_down', 'bubble', { down: 1 }]], office: [['office', 'office']], window: [['window', 'window']], small: [['small', 'small']], incoming: [['incoming', 'incoming']],
  buttons: ['answer', 'decline'].flatMap((k) => [0, 1, 2].map((s) => [`${k}_${s}`, 'button', { kind: k, state: s }])).concat([0, 1, 2].map((s) => [`close_${s}`, 'close', { state: s }])), ring: [...Array(8).keys()].map((f) => [`ring_${f}`, 'ring', { f }]) };
const srv = http.createServer((r, s) => {
  const u = r.url.split('?')[0]; if (u.startsWith('/save/')) { r.pipe(fs.createWriteStream(path.join(out, path.basename(u) + '.f32'))).on('finish', () => s.end()); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u); if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(s);
}).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const page = await br.newPage(); page.setDefaultTimeout(0); page.on('console', (m) => console.log('[page]', m.text().slice(0, 800))); page.on('pageerror', (e) => { console.log('ERR', e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready');
for (const w of which === 'all' ? Object.keys(JOBS) : which.split(',')) for (const [id, sc, a] of JOBS[w]) {
  const t = Date.now(), size = await page.evaluate(([n, x]) => window.make(n, x), [sc, a]);
  for (const l of only.split(',').filter((x) => x !== 'depth' || sc === 'office')) await page.evaluate((x) => window.layer(...x), [`${id}.${l}`, l, l === 'amb' ? +q * 2 : +q]);
  fs.writeFileSync(path.join(out, id + '.json'), JSON.stringify(size)); console.log(id, Date.now() - t, 'ms');
}
await br.close(); srv.close();
