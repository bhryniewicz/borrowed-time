// THREE_DIR=… node render.mjs --out=DIR [--draft] – tło (jasne/ciemne), maski i 12 klatek ramienia z latarnią.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)); const req = createRequire(import.meta.url);
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const three = process.env.THREE_DIR; const out = (process.argv.find((a) => a.startsWith('--out=')) || '--out=out').slice(6);
const draft = process.argv.includes('--draft'); fs.mkdirSync(out, { recursive: true });
const html = `<script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module">
import * as T from 'three';
const fs=await (await fetch('/scene.frag')).text(); const r=new T.WebGLRenderer({preserveDrawingBuffer:true}); r.outputColorSpace=T.LinearSRGBColorSpace;
const u={uOff:{value:new T.Vector2()},uPose:{value:1},uLight:{value:1},uSway:{value:0},uMode:{value:0},uArm:{value:1}};
const s=new T.Scene(),c=new T.Camera(); const mt=new T.ShaderMaterial({uniforms:u,fragmentShader:fs,vertexShader:'void main(){gl_Position=vec4(position.xy,0.,1.);}'});
s.add(new T.Mesh(new T.PlaneGeometry(2,2),mt)); const TS=120; r.setSize(TS,TS,false); const cv=document.createElement('canvas'),g=cv.getContext('2d');
window.shot=async(o)=>{ const [x,y,w,h]=o.box; cv.width=w;cv.height=h; u.uPose.value=o.pose;u.uLight.value=o.light;u.uSway.value=o.sway;u.uMode.value=o.mode;u.uArm.value=o.arm;
 for(let j=0;j<h;j+=TS)for(let i=0;i<w;i+=TS){ u.uOff.value.set(x+i,1080-(y+j)-TS); r.render(s,c); g.drawImage(r.domElement,i,j); }
 return cv.toDataURL('image/png'); }; window.ready=1;</script>`;
const srv = http.createServer((q, r) => { if (q.url === '/') { r.writeHead(200, { 'content-type': 'text/html' }); r.end(html); return; }
  const f = q.url.startsWith('/three/') ? path.join(three, q.url.slice(7)) : path.join(here, q.url);
  if (!fs.existsSync(f)) { r.writeHead(404); r.end(); return; }
  r.writeHead(200, { 'content-type': f.endsWith('.js') ? 'text/javascript' : 'text/plain' }); fs.createReadStream(f).pipe(r); }).listen(0, '127.0.0.1');
await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--disable-dev-shm-usage', '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const pg = await br.newPage(); pg.on('console', (m) => { if (!m.text().includes('GPU stall')) console.log(m.text().slice(0, 900)); }); pg.on('pageerror', (e) => console.log(String(e)));
await pg.goto(`http://127.0.0.1:${srv.address().port}/`); await pg.waitForFunction('window.ready', null, { timeout: 60000 });
const save = async (n, o) => { const t = Date.now(); const d = await pg.evaluate((q) => shot(q), o); fs.writeFileSync(path.join(out, n + '.png'), Buffer.from(d.split(',')[1], 'base64')); console.log(n, Date.now() - t); };
const A = JSON.parse(fs.readFileSync(path.join(here, 'anim.json'))); const F = [0, 0, 1920, 1080];
const base = { box: F, pose: 1, light: 1, sway: 0, mode: 0, arm: 0 };
if (draft) { await save('draft', { ...base, arm: 1 }); await save('draft0', { ...base, arm: 1, pose: 0, light: 0.12, box: [400, 0, 640, 1080] }); }
else { await save('bg', base); await save('dark', { ...base, light: 0.05 }); await save('bg_m', { ...base, mode: 1 });
  for (let i = 0; i < A.frames.length; i++) { const f = A.frames[i]; const o = { box: A.box, pose: f[0], light: f[1], sway: f[2], arm: 1 };
    await save('f' + i, { ...o, mode: 0 }); await save('m' + i, { ...o, mode: 1 }); } }
await br.close(); srv.close();
