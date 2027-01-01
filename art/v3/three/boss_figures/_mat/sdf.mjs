// Przejściówka dla bossów z pola odległości (SDF, bossy/kit: main, mini) → bufory f32 w układzie mat_look.z_plikow.
// THREE_DIR=<pakiet three> [PX=128] node sdf.mjs <katalog bossa> <katalog wyników> taśma:klatka …     Farba: sdf.py.
// Pozy, taśmy i uniformy: figure.js bossa (bez zmian). Bryła: mat_sdf.js bossa, `export const MAT` = GLSL funkcji (bez deklaracji
// uniformów) z `vec2 map(vec3 p)` → (odległość, numer części) i `vec2 spocz(vec3 p, float c)` → położenie na ciele [j.]. Materiał = numer części.
import http from 'node:http'; import fs from 'node:fs'; import path from 'node:path'; import { createRequire } from 'node:module'; import { fileURLToPath } from 'node:url'; import { execSync } from 'node:child_process';
const here = path.dirname(fileURLToPath(import.meta.url)), req = createRequire(import.meta.url), three = process.env.THREE_DIR, [boss, out, ...jobs] = process.argv.slice(2); fs.mkdirSync(out, { recursive: true });
let pw; try { pw = req('playwright'); } catch { pw = req(path.join(execSync('npm root -g').toString().trim(), 'playwright')); }
const LIB = fs.readFileSync(path.join(here, '../../bossy/kit/stage.js'), 'utf8').match(/const LIB = `([\s\S]*?)`;/)[1];
const MAIN = `
vec3 nrm(vec3 p){vec2 e=vec2(.02,-.02);return normalize(e.xyy*map(p+e.xyy).x+e.yyx*map(p+e.yyx).x+e.yxy*map(p+e.yxy).x+e.xxx*map(p+e.xxx).x);}
void main(){ float cp=cos(uPitch),sp=sin(uPitch); vec2 s=mix(uView.xy,uView.zw,uv0),h; vec3 fw=vec3(0.,-sp,-cp),up=vec3(0.,cp,-sp),ro=vec3(s.x,0.,0.)+up*s.y-fw*12.; float t=0.; bool hit=false;
 for(int i=0;i<130;i++){h=map(ro+fw*t); if(h.x<.005){hit=true;break;} t+=h.x*.8; if(t>24.)break;}
 o0=o1=o2=vec4(0.); if(!hit)return; vec3 p=ro+fw*t,n=nrm(p); o0=vec4(n.x,dot(n,up),-dot(n,fw),h.y); o1=vec4(spocz(p,h.y),12.-t,h.y); }`;
const PAGE = `import * as THREE from 'three'; import { GLSL, uniforms, pose, TAPES, VIEW } from '/boss/figure.js'; import { MAT } from '/boss/mat_sdf.js';
const R=new THREE.WebGLRenderer(), S=${+(process.env.PX || 128)}, V=()=>({value:new THREE.Vector3()}), U={uView:{value:new THREE.Vector4()},uPitch:{value:VIEW.pitch},uLightA:V(),uLightB:V(),uReach:{value:new THREE.Vector2(...VIEW.reach)},...uniforms(THREE)};
const decl=GLSL.match(/uniform [^;]*;/g).join('\\n');
const mat=new THREE.RawShaderMaterial({glslVersion:THREE.GLSL3,uniforms:U,vertexShader:'in vec3 position; out vec2 uv0; void main(){uv0=position.xy*.5+.5;gl_Position=vec4(position.xy,0.,1.);}',fragmentShader:${JSON.stringify(LIB)}+decl+MAT+${JSON.stringify(MAIN)}});
const sc=new THREE.Scene(),cam=new THREE.Camera(),q=new THREE.Mesh(new THREE.PlaneGeometry(2,2),mat); q.frustumCulled=false; sc.add(q);
window.go=async(name,i)=>{const t0=performance.now(),tp=TAPES.find(x=>x.name===name),v=tp.view,w=Math.round((v[2]-v[0])*S),h=Math.round((v[3]-v[1])*S),T=new THREE.WebGLRenderTarget(w,h,{count:3,type:THREE.FloatType,minFilter:THREE.NearestFilter,magFilter:THREE.NearestFilter,depthBuffer:false});
 U.uView.value.set(...v); pose(U,name,i/tp.frames,i); R.setRenderTarget(T); R.clear(); R.render(sc,cam);
 for(let k=0;k<3;k++){const b=new Float32Array(w*h*4); R.readRenderTargetPixels(T,0,0,w,h,b,undefined,k); await fetch('/save/'+name+'_'+i+'_'+k,{method:'POST',body:b.buffer});} T.dispose(); return Math.round(performance.now()-t0);};
window.meta={px:S,tapes:TAPES}; window.ready=true;`;
const srv = http.createServer((r, s) => { const u = r.url.split('?')[0];
  if (u.startsWith('/save/')) { r.pipe(fs.createWriteStream(path.join(out, path.basename(u) + '.f32'))).on('finish', () => s.end()); return; }
  if (u === '/' || u === '/page.js') { s.writeHead(200, { 'content-type': u === '/' ? 'text/html' : 'text/javascript' }); s.end(u === '/' ? '<!doctype html><script type="importmap">{"imports":{"three":"/three/build/three.module.js"}}</script><script type="module" src="/page.js"></script>' : PAGE); return; }
  const f = u.startsWith('/three/') ? path.join(three, u.slice(7)) : path.join(boss, u.slice(6)); if (!fs.existsSync(f)) { s.writeHead(404); s.end(); return; }
  s.writeHead(200, { 'content-type': 'text/javascript' }); fs.createReadStream(f).pipe(s); }).listen(0, '127.0.0.1'); await new Promise((k) => srv.on('listening', k));
const br = await pw.chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] }), page = await br.newPage();
page.on('console', (m) => console.log('[page]', m.text().slice(0, 2500))); page.on('pageerror', (e) => { console.log('ERR', e.stack); process.exit(1); });
await page.goto(`http://127.0.0.1:${srv.address().port}/`); await page.waitForFunction('window.ready', null, { timeout: 180000 }); fs.writeFileSync(path.join(out, 'meta.json'), JSON.stringify(await page.evaluate('window.meta')));
for (const j of jobs) { const [t, i] = j.split(':'); console.log(t, i, await page.evaluate(([a, b]) => window.go(a, b), [t, +i]), 'ms'); }
await br.close(); srv.close();
