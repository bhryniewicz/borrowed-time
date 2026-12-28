// THREE_DIR=<pakiet three> node render.mjs <katalog wyników> [taśma:klatka …] – bufory bryły (f32) + meta.json
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), three = process.env.THREE_DIR;
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const boss = here, [out, ...only] = process.argv.slice(2), kit = path.join(here, '../../bossy/kit');
// scena z kitu, tylko kadr liczony pasami: programowy OpenGL gubi kontekst przy długich klatkach
const stage = fs.readFileSync(path.join(kit, 'stage.js'), 'utf8').replace('R.clear(); R.render(scene, cam);', `R.clear(); R.autoClear = false; T.scissorTest = true; const one = new Uint8Array(4), gl = R.getContext();
  for (let y = 0; y < h; y += 60) { T.scissor.set(0, y, w, 60); R.setRenderTarget(T); R.render(scene, cam); gl.finish(); await new Promise((k) => setTimeout(k)); }`);
if (!stage.includes('T.scissor.set')) throw new Error('kit/stage.js się zmienił');
 fs.mkdirSync(out, { recursive: true });
const srv = http.createServer((r, s) => {
  const u = r.url.split('?')[0];
  if (u.startsWith('/save/')) { r.pipe(fs.createWriteStream(path.join(out, path.basename(u) + '.f32'))).on('finish', () => s.end()); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : u.startsWith('/boss/') ? path.join(boss, u.slice(6)) : u === '/' ? path.join(kit, 'index.html') : u === '/kit/stage.js' ? '\0stage' : path.join(here, u.slice(5));
  if (f === '\0stage') { s.writeHead(200, { 'content-type': 'text/javascript' }); s.end(stage); return; }
  if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': { '.js': 'text/javascript', '.html': 'text/html' }[path.extname(f)] || 'application/octet-stream' }); fs.createReadStream(f).pipe(s);
}).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'] });
const page = await br.newPage(); page.on('console', (m) => console.log('[page]', m.text().slice(0, 3000))); page.on('pageerror', (e) => { console.log('ERR', e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready', null, { timeout: 180000 });
const meta = await page.evaluate('window.meta'); meta.sample = meta.px; meta.px = 64;   // próbki co 2 px bufora (farba.py powiela), 4× szybciej
 const jobs = only.length ? only.map((x) => x.split(':')) : meta.tapes.flatMap((t) => Array.from({ length: t.frames }, (_, i) => [t.name, i]));
fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify(meta));
for (const [t, i] of jobs) if (!only.length && fs.existsSync(path.join(out, `${t}_${i}_2.f32`))) continue; else console.log(t, i, await page.evaluate(([a, b]) => window.go(a, b), [t, +i]), 'ms');
await br.close(); srv.close();
