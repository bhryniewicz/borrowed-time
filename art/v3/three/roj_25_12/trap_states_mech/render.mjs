// node render.mjs <surowe> [id…] – renderuje sceny ../trap_<id>/scene.js (tylko odczyt, zaczepy wstrzykiwane przy serwowaniu) w stanach damaged/broken
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR, raw = process.argv[2];
const W = (root, mk, name) => `window.wreck({ THREE, root: ${root}, mk: ${mk}, name: ${name} });`;
const inv = (o) => `(o) => Object.keys(${o}).find((k) => ${o}[k] === `;
const HOOK = {
  horn_crusher: [['const G = build(f), out = {}', `const G = build(f); ${W('G', '(g, m) => put(G, g, m)', inv('M') + 'o.userData.m)')} const out = {}`],
    ['snap(\'glow\');\n  return out;', 'snap(\'glow\');\n  out.touch = touchPass(THREE, r, cam, G, 1); out.touch0 = touchPass(THREE, r, cam, G, 0); return out;']],
  salt_pump: [['build(f === 1);', `build(false); ${W('G', '(g, m) => add(g, P[m])', inv('P') + 'o.userData.id)')}`],
    ["pass('lit', () => w);", "pass('lit', () => w); out.touch = touchPass(THREE, r, cam, G, 1); out.touch0 = touchPass(THREE, r, cam, G, 0);"]],
  exorcism_bell: [["const g = build(kind === 'work'), out = {}, all = [];", `const g = build(false), out = {}, all = []; ${W('g', '(q, m) => mesh(q, M[m], g)', inv('M') + 'o.userData.mat)')}`],
    ["console.log(kind, 'części:', part);", "console.log('części', part); out.touch = touchPass(THREE, r, cam, g, 1); out.touch0 = touchPass(THREE, r, cam, g, 0);"]],
  relic_mill: [['sc.add(g);\n', `${W('g', '(q, m) => add(g, q, m)', '(o) => parts[o.pid]')} if (next > 255) throw new Error('części ' + next); sc.add(g);\n`],
    ["snap('id');\n", "snap('id'); o.touch = touchPass(THREE, r, cam, g, 1); o.touch0 = touchPass(THREE, r, cam, g, 0);\n"]],
};
const only = process.argv.slice(3), br = await pw.chromium.launch();
for (const id of Object.keys(HOOK)) {
  if (only.length && !only.includes(id)) continue;
  const srv = http.createServer((q, r) => {
    const u = q.url.split('?')[0], js = u.endsWith('.js');
    if (u === '/favicon.ico') { r.writeHead(404); r.end(); return; }
    let s = fs.readFileSync(u.startsWith('/three/') ? path.join(three, u.slice(7)) : u === '/scene.js' ? path.join(here, `../trap_${id}/scene.js`) : path.join(here, js ? u : 'index.html'), 'utf8');
    if (u === '/scene.js') for (const [a, b] of HOOK[id]) { if (!s.includes(a)) throw new Error(`${id}: brak zaczepu ${a}`); s = s.replace(a, () => b); }
    r.writeHead(200, { 'content-type': js ? 'text/javascript' : 'text/html' }); r.end(s);
  }).listen(0, '127.0.0.1');
  await new Promise((ok) => srv.on('listening', ok));
  const page = await br.newPage(); page.on('console', (m) => console.log(`[${id}]`, m.text()));
  await page.goto(`http://127.0.0.1:${srv.address().port}/`);
  await page.waitForFunction('window.ok || window.failed', null, { timeout: 60000 });
  const bad = await page.evaluate('window.failed'); if (bad) throw new Error(bad);
  for (const st of ['damaged', 'broken']) {
    const out = path.join(raw, `${id}_${st}`); fs.mkdirSync(out, { recursive: true });
    const res = await page.evaluate(async ([k, s]) => { window.WRECK = [k, s]; if (window.shoot) return window.shoot('idle'); return (window.api || await import('/scene.js')).render(0); }, [id, st]);
    const n = { salt_pump: (k) => `${k}_000`, exorcism_bell: (k) => `idle_${k}` }[id] || ((k) => `${k}_0`);
    for (const [k, v] of Object.entries(res)) fs.writeFileSync(path.join(out, `${k.startsWith('touch') ? k : n(k)}.png`), Buffer.from(v.split(',')[1], 'base64'));
    if (id === 'relic_mill') fs.writeFileSync(path.join(out, 'parts.json'), JSON.stringify(await page.evaluate('api.parts')));
  }
  await page.close(); srv.close();
}
await br.close();
