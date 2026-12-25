// THREE_DIR=<…/three> node render.mjs <surowe> [id…] – sceny z ../trap_<id>/ (tylko odczyt) + mods/<id>.js → <surowe>/<id>_<stan>/
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), raw = process.argv[2];
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
// marker, przed którym wchodzi uszkodzenie (po kamerze), nazwa three w scenie, odczyt przebiegów
const CFG = {
  fear_condenser: ['const idm =', 'THREE', 'window.ready && shoot()', (k) => `${k}.png`],
  sacred_light: ['const r = new THREE.WebGLRenderer', 'THREE', 'window.shots', (k) => (k === 'pts' ? 'pts.json' : `raw_${k}.png`)],
  sigil_projector: ['const VS =', 'THREE', 'window.result', (k) => (k === 'data' ? 'data.json' : `${k}.png`)],
  penance_clock: ['const rd = new', 'T', 'window.ready && window.out', (k) => `idle_${k}.png`],
};
let id = '';
const scene = () => {
  const s = fs.readFileSync(path.join(here, `../trap_${id}/scene.js`), 'utf8'), [mark, three] = CFG[id], at = s.indexOf(mark);
  if (at < 0) throw new Error(`brak znacznika ${mark}`);
  return `${s.slice(0, at)}\n{ const X = ${three};\n${fs.readFileSync(path.join(here, 'common.js'), 'utf8')}\n${fs.readFileSync(path.join(here, `mods/${id}.js`), 'utf8')}\n}\n${s.slice(at)}`;
};
const srv = http.createServer((q, r) => {
  const u = q.url.split('?')[0];
  if (u === '/') { r.writeHead(200, { 'content-type': 'text/html' }); r.end('<!doctype html><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module" src="/scene.js"></script>'); return; }
  if (u === '/scene.js') { r.writeHead(200, { 'content-type': 'text/javascript' }); r.end(scene()); return; }
  const f = path.join(process.env.THREE_DIR, u.slice(7));
  if (!u.startsWith('/three/') || !fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(r);
}).listen(0, '127.0.0.1');
await new Promise((ok) => srv.on('listening', ok));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
for (id of process.argv.length > 3 ? process.argv.slice(3) : Object.keys(CFG)) {
  for (const st of ['base', 'damaged', 'broken']) {
    const page = await br.newPage(); let err = null;
    page.on('console', (m) => { if (!/GPU stall|GL Driver/.test(m.text())) console.log(id, st, m.text()); }); page.on('pageerror', (e) => { err = e; });
    await page.goto(`http://127.0.0.1:${srv.address().port}/?state=${st}`);
    const t = Date.now(); let res = null;
    while (!res && !err && Date.now() - t < 120000) { res = await page.evaluate(CFG[id][2]); if (!res) await new Promise((k) => setTimeout(k, 200)); }
    if (!res) { console.error(id, st, String(err?.stack || err || 'timeout')); process.exitCode = 1; await page.close(); continue; }
    const out = path.join(raw, `${id}_${st}`); fs.mkdirSync(out, { recursive: true });
    for (const [k, v] of Object.entries(res)) fs.writeFileSync(path.join(out, CFG[id][3](k)), typeof v === 'string' ? Buffer.from(v.split(',')[1], 'base64') : JSON.stringify(v));
    await page.close();
  }
}
await br.close(); srv.close();
