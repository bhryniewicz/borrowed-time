// THREE_DIR=<…/three> node render.mjs <katalog wyjściowy> [rzecz,rzecz]  → <rzecz>_{id,lit}.png
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch(), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[err]', e.message));
for (const k of (process.argv[3] || 'battle,mini_boss,floor_boss,boss,shop,event,portal,event_nimbus,event_sulphur,mystery,crystal,gift_palm,gift_parcel,gift_flame,wager,good_horseshoe,good_clover,good_halo,bad_warning,bad_skull,bad_seal,bad_claw,bad_gear,bad_hourglass,bad_eye,bad_candle,bad_horseshoe,bad_raven,bad_cat,wager_coin,regroup,' + ['skull', 'helm', 'beast', 'shade'].map((s) => `mini_boss_${s},floor_boss_${s},boss_${s}`).join(',') + ',link,cap_l,cap_r,here').split(',')) {
  await page.goto(`http://127.0.0.1:${srv.address().port}/?kind=${k}`);
  await page.waitForFunction('window.ready || window.failed', null, { timeout: 300000 });
  const bad = await page.evaluate('window.failed'); if (bad) { console.error(k, bad); process.exitCode = 1; break; }
  for (const [n, v] of Object.entries(await page.evaluate('window.out'))) fs.writeFileSync(path.join(out, `${k}_${n}.png`), Buffer.from(v.split(',')[1], 'base64'));
}
await br.close(); srv.close();
