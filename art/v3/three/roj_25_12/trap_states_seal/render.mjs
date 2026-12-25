// THREE_DIR=<pakiet three> node render.mjs <katalog> – sceny pułapek (../trap_<id>/scene.js, bez zmian na dysku) w stanach ok / damaged / broken
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, out = process.argv[2];
const LIT = [['new THREE.PointLight(0xffffff, i, 0, 1.6)', 'new THREE.PointLight(0xffffff, i * window.__lit(x, y, z), 0, 1.6)'], ['window.shoot =', 'window.__M = M; window.shoot ='], ['g = build(work), out', 'g = window.__mod(build(work)), out']];
// wstrzyknięcia w pamięci: [szukany tekst, zamiana]; każdy musi wystąpić
const PATCH = {
  seal_generator: LIT, curse_splitter: LIT,
  cleansing_furnace: [["sc.add(build(frame === 'work'))", "window.__mat = mat; sc.add(window.__mod(build(frame === 'work')))"]],
  sin_archive: [['g = build(f), o = {}', 'g = (window.__add = add, window.__parts = parts, window.__mod(build(f))), o = {}'], ['k * (f ? 1.5 : 1)', 'k * window.__lit(x, y, z)']],
};
const scene = (t) => { let s = fs.readFileSync(path.join(here, `../trap_${t}/scene.js`), 'utf8');
  for (const [a, b] of PATCH[t]) { if (!s.includes(a)) throw Error(`${t}: brak „${a}”`); s = s.replace(a, () => b); } return s; };
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0], m = u.match(/^\/scene\/(\w+)\.js$/);
  if (m) { r.writeHead(200, { 'content-type': 'text/javascript' }); r.end(scene(m[1])); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(here, u === '/' ? 'index.html' : u);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.html') ? 'text/html' : 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (const t of (process.argv[3] || Object.keys(PATCH).join()).split(',')) {
  const page = await br.newPage();
  page.on('console', (m) => m.type() === 'log' && console.log('[page]', m.text())); page.on('pageerror', (e) => console.log('[error]', e.message));
  await page.goto(`http://127.0.0.1:${srv.address().port}/?t=${t}`);
  await page.waitForFunction('window.ready || window.failed', null, { timeout: 120000 });
  const bad = await page.evaluate('window.failed'); if (bad) throw Error(bad);
  for (const s of ['ok', 'damaged', 'broken']) {
    const d = path.join(out, t, s); fs.mkdirSync(d, { recursive: true });
    const arch = t === 'sin_archive';
    for (const [k, v] of Object.entries(await page.evaluate((q) => window.go(q), s)))
      fs.writeFileSync(path.join(d, arch ? `${k}_0.png` : `idle_${k}.png`), Buffer.from(v.split(',')[1], 'base64'));
    if (arch) fs.writeFileSync(path.join(d, 'parts_0.json'), JSON.stringify(await page.evaluate('api.parts')));
  }
  console.log(t); await page.close();
}
await br.close(); srv.close();
