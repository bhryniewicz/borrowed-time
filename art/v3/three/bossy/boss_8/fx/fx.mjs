// Kolec i obręcz bossa 8 (umiejętność). THREE_DIR=<…>/node_modules/three node fx.mjs <raw>  → potem python3 fx.py <raw> <repo>
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path';
import { createRequire } from 'node:module'; import { execSync } from 'node:child_process';
const pw = createRequire(import.meta.url)(path.join(execSync('npm root -g').toString().trim(), 'playwright'));
const out = process.argv[2]; fs.mkdirSync(out, { recursive: true });
const page0 = `<!doctype html><body style="margin:0"><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script>
<script type="module">
import * as THREE from 'three';
const h=(x)=>{const s=Math.sin(x*127.1)*43758.5453;return s-Math.floor(s)};
const R=new THREE.WebGLRenderer({alpha:true,antialias:true,preserveDrawingBuffer:true});document.body.append(R.domElement);
function lights(s){ s.add(new THREE.HemisphereLight(0xb9a4d6,0x3a1420,.55));
 const k=new THREE.DirectionalLight(0xdcc8ee,2.6);k.position.set(-3,4,4);s.add(k);
 const r=new THREE.DirectionalLight(0xff2a2a,4.2);r.position.set(4,-.5,-1.2);s.add(r);
 const b=new THREE.DirectionalLight(0xc02440,1.1);b.position.set(-3,-3,-1);s.add(b);}
const mat=(c)=>new THREE.MeshStandardMaterial({color:c,roughness:.62,metalness:.35,flatShading:true,side:2});
function lathe(p,n,c,j){const g=new THREE.LatheGeometry(p.map(a=>new THREE.Vector2(a[0],a[1])),n);const a=g.attributes.position;
 for(let i=0;i<a.count;i++){const y=a.getY(i),x=a.getX(i),z=a.getZ(i),t=Math.atan2(z,x),q=1+(h(Math.round(y*9)+Math.round(t*2)*7.3)-.5)*j;a.setXYZ(i,x*q,y,z*q);}
 g.computeVertexNormals();return new THREE.Mesh(g,mat(c));}
window.shot=(what)=>{const s=new THREE.Scene();lights(s);let w,H,cam;
 if(what==='spike'){w=360;H=1560;cam=new THREE.OrthographicCamera(-.9,.9,3.9,-3.9,-20,20);cam.position.set(0,.6,5);cam.lookAt(0,0,0);
  const body=[[0,-3.75],[.07,-3.2],[.17,-2.6],[.25,-1.9],[.27,-1.2],[.24,-.7],[.23,-.35]];
  const shaft=[[.2,-.2],[.17,.2],[.18,.6],[.15,1.0],[.16,1.35]];const tip=[[.12,1.6],[.13,1.95],[.085,2.5],[.05,3.1],[0,3.75]];
  const g=new THREE.Group();
  g.add(lathe(body,6,0x574863,.16),lathe(shaft,6,0x50415c,.2),lathe(tip,5,0x6a5876,.14));
  for(const [y,r,t] of [[-.28,.44,.13],[-.05,.33,.08],[1.42,.33,.1],[1.58,.22,.06]]){const m=lathe([[.1,y-t],[r*.9,y-t],[r,y-t*.3],[r*.94,y+t*.6],[.12,y+t]],8,0x5a4862,.22);g.add(m);}
  for(let i=0;i<5;i++){const a=i/5*6.283+.4;const c=new THREE.Mesh(new THREE.ConeGeometry(.055,.34,4),mat(0x5a4862));c.position.set(Math.cos(a)*.5,-.28,Math.sin(a)*.5);c.rotation.z=-Math.PI/2;c.rotation.order='YXZ';c.rotation.y=-a;g.add(c);}
  // strzępy płaszcza, z którego je wyrwał
  for(let i=0;i<4;i++){const sh=new THREE.Shape();const L=.7+h(i*3.1)*.8;sh.moveTo(-.1,0);sh.lineTo(.1,0);sh.lineTo(.06,-L*.6);sh.lineTo(-.02,-L);sh.lineTo(-.05,-L*.5);
   const m=new THREE.Mesh(new THREE.ShapeGeometry(sh),mat(0x4a2c52));m.position.set((i-1.5)*.17,-.38,.32);m.rotation.z=(i-1.5)*.16;g.add(m);}
  g.rotation.y=.5;s.add(g);}
 else{w=1000;H=1000;cam=new THREE.OrthographicCamera(-1.2,1.2,1.2,-1.2,-20,20);cam.position.set(0,0,5);cam.lookAt(0,0,0);
  const g=new THREE.TorusGeometry(1,.052,6,90);const a=g.attributes.position;for(let i=0;i<a.count;i++){const x=a.getX(i),y=a.getY(i),t=Math.atan2(y,x),q=1+(h(Math.round(t*11))-.5)*.05;a.setXYZ(i,x*q,y*q,a.getZ(i));}g.computeVertexNormals();
  const m=mat(0xd02a2a);m.emissive=new THREE.Color(0xa01010);m.emissiveIntensity=.7;s.add(new THREE.Mesh(g,m));
  for(let i=0;i<12;i++){const t=i/12*6.283+.13;const c=new THREE.Mesh(new THREE.ConeGeometry(.035,i%3?.1:.2,4),m);c.position.set(Math.cos(t)*1.07,Math.sin(t)*1.07,0);c.rotation.z=t-Math.PI/2;s.add(c);}}
 R.setSize(w,H);R.setClearColor(0,0);R.render(s,cam);return R.domElement.toDataURL();};
window.ready=true;</script>`;
const srv = http.createServer((q, r) => { if (q.url.startsWith('/three/')) { r.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(path.join(process.env.THREE_DIR, q.url.slice(7))).pipe(r); } else { r.writeHead(200, { 'content-type': 'text/html' }); r.end(page0); } }).listen(0, '127.0.0.1');
await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
const p = await br.newPage(); p.on('console', (m) => console.log(m.text())); p.on('pageerror', (e) => console.log(String(e)));
await p.goto(`http://127.0.0.1:${srv.address().port}/`); await p.waitForFunction('window.ready', null, { timeout: 60000 });
for (const w of ['spike', 'ring']) fs.writeFileSync(path.join(out, `${w}.png`), Buffer.from((await p.evaluate((x) => shot(x), w)).split(',')[1], 'base64'));
await br.close(); srv.close();
