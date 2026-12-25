// Efekty pułapek: postawienie, naprawa, zniszczenie, włożenie kryształu, obrys miejsca.
// Jednostka = 1 komórka (klatka 120x120, w grze x2), y = 0 to dół klatki, x = 0 środek.
// Kanały: R = jasność, G = materiał*16 (M w pack.py), B = numer części*8 (linie między częściami).
import * as THREE from 'three';
const N = 120, SS = 8, TAU = Math.PI * 2;
const M = { wood: 1, iron: 2, brass: 3, steam: 4, smoke: 5, steel: 6, spark: 7, hot: 8, white: 9, shadow: 10, gline: 11, gfill: 12, gsoft: 13, streak: 14 };
const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setSize(N * SS, N * SS, false); R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N, 0, -400, 400);
let s; const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
const NOISE = `float h(vec3 p){return fract(sin(dot(p,vec3(12.9898,78.233,37.719)))*43758.5453);}
 float ns(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
  return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z);}`;
// flat = stała jasność; grain = słoje/kucie; steam = strzępiona para (uniform cut = ile zjedzone)
function mat(code, { flat = 0, grain = 0, steam = 0, smooth = 0, id = 0 } = {}) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide, uniforms: { cut: { value: 0 }, sd: { value: rnd() * 40 }, dim: { value: 1 } },
    vertexShader: `uniform float sd; varying vec3 n,p,q; ${NOISE} void main(){ vec3 o=position; ${steam ? 'o*=.72+.62*ns(position*1.9+sd);' : ''} vec4 w=modelMatrix*vec4(o,1.); p=w.xyz; q=position; n=mat3(modelMatrix)*normal; gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: `uniform float cut,sd,dim; varying vec3 n,p,q; ${NOISE}
     void main(){
      vec3 f=${steam ? 'normalize(normalize(cross(dFdx(p),dFdy(p)))*.8+normalize(n)*.5)' : smooth ? 'normalize(n)' : 'normalize(cross(dFdx(p),dFdy(p)))'}; if(f.z<0.) f=-f;
      float l=${flat ? flat.toFixed(2) : 'clamp(dot(f,normalize(vec3(-.55,.72,.42)))*.6+.4,0.,1.)'};
      ${grain === 1 ? 'l*=.72+.5*ns(vec3(q.x*.16,q.y*1.1,q.z*1.1)+sd);' : ''}
      ${grain === 2 ? 'l*=.8+.4*ns(q*.45+sd);' : ''}
      ${steam ? 'float k=ns(p*.17+sd)*.6+ns(p*.4+sd)*.4; if(k*(.45+.75*abs(normalize(n).z))<cut) discard; l=l*.7+k*.5-.14;' : ''}
      gl_FragColor=vec4(clamp(l*dim,0.,1.),${code}.*16./255.,${id}.*8./255.,1.); }` });
}
const mesh = (g, m, par) => { const o = new THREE.Mesh(g, m); par.add(o); return o; };
const box = (w, h, d, m, par, x = 0, y = 0, z = 0) => { const o = mesh(new THREE.BoxGeometry(w, h, d), m, par); o.position.set(x, y, z); return o; };
const sets = {};
const PITCH = .3; // tyle samo „z góry", co na sprite'ach pułapek
const floorRoot = (sc, y) => { const g = new THREE.Group(); g.rotation.x = PITCH; g.position.y = y; sc.add(g); return g; };
const star = (k, r, ri, jag = 0) => { const h = new THREE.Shape(); for (let i = 0; i < k * 2; i++) { const a = i / (k * 2) * TAU + Math.PI / 2, q = i % 2 ? ri : r * (1 - jag * (i % 4 ? .5 : 0)); h[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); } return new THREE.ShapeGeometry(h); };
const ball = new THREE.IcosahedronGeometry(1, 4);
const puff = (sc, code) => mesh(ball, mat(code, { steam: 1 }), sc);
const putPuff = (m, x, y, z, r, cut) => { m.visible = r > .6 && cut < .85; m.position.set(x, y, z); m.scale.setScalar(Math.max(r, .01)); m.material.uniforms.cut.value = cut; };
const gearGeo = (r, t, d) => { const h = new THREE.Shape(); for (let i = 0; i < t * 4; i++) { const a = i / (t * 4) * TAU, q = i % 4 < 2 ? r : r * .76; h[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); } const o = new THREE.Path(); o.absarc(0, 0, r * .34, 0, TAU, true); h.holes.push(o); const g = new THREE.ExtrudeGeometry(h, { depth: d, bevelEnabled: false }); g.translate(0, 0, -d / 2); return g; };

{ // ---- POSTAWIENIE: 0–1 spada, 2 uderza (hit), 3 wieko odskakuje, 4 ściany puszczają, 5 para zasłania pole (tu gra pokazuje pułapkę), 6 rzednie, 7 pusto
  s = 11; const sc = new THREE.Scene(), Y0 = 12, W = 66, H = 46, D = 44, root = floorRoot(sc, Y0), crate = new THREE.Group(); root.add(crate);
  const wall = (w, id) => { // ściana z desek, okucia w narożach, oś obrotu na dole
    const g = new THREE.Group(), n = 5; g.userData.planks = [];
    for (let i = 0; i < n; i++) box(w, H / n - 1, 3, mat(M.wood, { grain: 1, id }), g, 0, (i + .5) * H / n, 0).material.uniforms.dim.value = [1, .82, .96, .78, .92][i];
    box(w, H, 1.5, mat(M.wood, { flat: .02, id }), g, 0, H / 2, -.6);
    for (const x of [-1, 1]) { box(6, H + .5, 5, mat(M.iron, { grain: 2, id: id + 1 }), g, x * (w / 2 - 2.6), H / 2, .4); for (const y of [5, H / 2, H - 5]) mesh(new THREE.SphereGeometry(1.5, 8, 6), mat(M.brass, { smooth: 1 }), g).position.set(x * (w / 2 - 2.6), y, 3.4); }
    return g; };
  const walls = [[W, 0, D / 2, 0], [W, 0, -D / 2, Math.PI], [D, W / 2, 0, Math.PI / 2], [D, -W / 2, 0, -Math.PI / 2]].map(([w, x, z, ry], k) => { const p = new THREE.Group(); p.position.set(x, 0, z); p.rotation.y = ry; crate.add(p); const q = wall(w, 2 + k * 2); p.add(q); return q; });
  // znak firmy na froncie: mosiężna tabliczka z krzyżem
  { const f = walls[0]; box(19, 23, 2, mat(M.brass, { grain: 2, id: 12 }), f, 0, H / 2, 2.2); box(3, 16, 2, mat(M.wood, { flat: .02, id: 12 }), f, 0, H / 2, 3.2); box(10, 3, 2, mat(M.wood, { flat: .02, id: 12 }), f, 0, H / 2 + 2.5, 3.2); }
  const lid = new THREE.Group(); root.add(lid);
  for (let i = 0; i < 5; i++) box(W + 5, 4, (D + 5) / 5 - 1, mat(M.wood, { grain: 1, id: 14 }), lid, 0, 0, (i - 2) * (D + 5) / 5);
  box(W + 4, 3, D + 4, mat(M.wood, { flat: .05, id: 14 }), lid, 0, -.3, 0);
  for (const x of [-1, 1]) box(6, 6, D + 7, mat(M.iron, { grain: 2, id: 15 }), lid, x * (W / 2 - 9), .3, 0);
  const shadow = mesh(new THREE.CircleGeometry(1, 40), mat(M.shadow, { flat: .1 }), sc);
  const streaks = []; for (let i = 0; i < 9; i++) streaks.push({ m: mesh(new THREE.BoxGeometry(1, 1, 1), mat(M.streak, { flat: .5 }), sc), x: -36 + i * 9, l: rr(10, 26) });
  const dust = []; for (let i = 0; i < 30; i++) dust.push({ m: puff(sc, M.steam), d: i % 2 ? 1 : -1, v: rr(8, 34), r: rr(3.5, 7.5), y: rr(1, 6) });
  const st = []; for (let i = 0; i < 46; i++) st.push({ m: puff(sc, M.steam), a: rr(-1, 1), y: rr(0, 1), r: rr(9, 17), z: rr(-20, 60), late: rr(0, 1) });
  const pl = []; for (let i = 0; i < 12; i++) { const g = new THREE.Group(); sc.add(g); const k = i % 3 === 2; box(k ? 5 : rr(18, 30), k ? 20 : 7, 3, mat(k ? M.iron : M.wood, { grain: k ? 2 : 1, id: 16 + i }), g); pl.push({ g, d: i % 2 ? 1 : -1, v: rr(.55, 1), u: rr(.1, 1), r0: rr(0, 3), sp: rr(.7, 1.4) }); }
  const flash = []; for (let i = 0; i < 16; i++) flash.push({ m: mesh(new THREE.BoxGeometry(1, 1, 1), mat(M.spark, { flat: i % 3 ? .5 : .95 }), sc), d: i % 2 ? 1 : -1, a: rr(.1, .9), v: rr(8, 20) });
  sets.place = { n: 8, sc, pose(i) {
    const cy = [47, 14, 0, 0, 0][i] ?? 0, tilt = [.16, .07, 0, 0, 0][i] ?? 0;
    crate.visible = i < 5; crate.position.y = cy; crate.rotation.set(0, -.42, tilt);
    walls.forEach((w, k) => { w.rotation.x = i === 4 ? [.12, .3, .26, .3][k] : i === 3 ? .05 : 0; });
    lid.visible = i < 6;
    const L = [[0, cy + H + 1, 0, tilt], [0, cy + H + 1, 0, tilt], [0, H + 1, 0, 0], [4, H + 15, .1, -.34], [10, H + 27, .35, -.72], [16, H + 14, .9, -1.3]][Math.min(i, 5)];
    lid.position.set(L[0] - (i < 2 ? tilt * (H + 1) : 0), L[1], 0); lid.rotation.set(L[2], -.42, L[3]);
    shadow.visible = i < 5; shadow.position.set(0, Y0 - 1, -200); shadow.scale.set([30, 42, 52, 52, 52][i] ?? 1, [6, 9, 11, 11, 11][i] ?? 1, 1);
    for (const p of streaks) { p.m.visible = i < 2; const b = Y0 + cy + H + 16 + (i ? 4 : 2); p.m.scale.set(1.2, p.l * (i ? 1.5 : .6), 1); p.m.position.set(p.x, b + p.l * (i ? .75 : .3), -150); }
    for (const p of dust) { const k = [0, 0, .35, .7, .9, 1, 1, 1][i]; const on = i > 1 && i < 6; putPuff(p.m, p.d * (29 + p.v * k * .55), p.y + k * 5, 90 - p.v, on ? p.r * (i === 2 ? .85 : 1) : 0, [0, 0, .15, .3, .45, .58, 1, 1][i]); }
    for (const p of st) {
      if (i < 3 || i > 6) { p.m.visible = false; continue; }
      const f = { 3: [22, 62, 26, .55, .27], 4: [34, 52, 50, .85, .24], 5: [42, 12, 82, 1.15, .14], 6: [40, 24, 74, 1, .40] }[i];
      putPuff(p.m, p.a * f[0], f[1] + p.y * f[2], i < 5 ? p.z - (i === 3 ? 30 : 40) : p.z + 40, p.late > { 3: .45, 4: .8, 5: 2, 6: .8 }[i] ? 0 : p.r * f[3], f[4]);
    }
    pl.forEach((p) => { p.g.visible = i === 5 || i === 6; const u = i === 5 ? .72 : 1; p.g.position.set(p.d * (12 + 32 * p.v * u), i === 5 ? 12 + p.u * 46 : 6 + p.u * 10, i === 5 ? 60 + p.u * 60 : 110); p.g.rotation.set(.5, .3, p.r0 + (i === 6 ? p.sp : 0)); p.g.scale.setScalar(i === 5 ? 1 : .55); });
    for (const p of flash) { p.m.visible = i === 2 || i === 3; const u = i === 2 ? .8 : 1.5; p.m.position.set(p.d * (38 + Math.cos(p.a) * p.v * u * .7), 5 + Math.sin(p.a) * p.v * u, 200); p.m.rotation.z = p.d * p.a; p.m.scale.set(i === 2 ? 5 : 2, 1.4, 1); }
  } };
}
{ // ---- NAPRAWA: 0 klucz łapie nakrętkę, 1–2 pociągnięcie (hit 2), 3 cofnięcie, 4–5 pociągnięcie (hit 5), 6 błysk dokręcenia, 7 gasnące iskry
  s = 407; const sc = new THREE.Scene(), CX = -12, CY = 48;
  const ANG = [.95, .55, .02, .75, .3, -.2, -.24, 0];
  const nut = new THREE.Group(); nut.position.set(CX, CY, 0); sc.add(nut);
  const pl = mesh(new THREE.CylinderGeometry(15, 16, 4, 28), mat(M.iron, { grain: 2, id: 1 }), nut); pl.rotation.x = Math.PI / 2; pl.position.z = -8;
  for (let i = 0; i < 6; i++) { const b = mesh(new THREE.SphereGeometry(1.5, 8, 6), mat(M.brass, { smooth: 1 }), nut); b.position.set(Math.cos(i * TAU / 6) * 12.6, Math.sin(i * TAU / 6) * 12.6, -5); }
  const hex = new THREE.Group(); nut.add(hex); const hx = mesh(new THREE.CylinderGeometry(6.6, 7.6, 9, 6), mat(M.brass, { grain: 2, id: 3 }), hex); hx.rotation.x = Math.PI / 2; const bolt = mesh(new THREE.CylinderGeometry(3, 3, 12, 12), mat(M.iron, { id: 4 }), hex); bolt.rotation.x = Math.PI / 2;
  const w = new THREE.Group(); sc.add(w); { // klucz płaski: szczęka obejmuje nakrętkę, trzonek w prawo
    const h = new THREE.Shape(); const r = 13.5, o = .5; h.moveTo(-6.6, 11.6); for (let i = 0; i <= 20; i++) { const a = 2.0 - i / 20 * (2.0 - o) ; h.lineTo(Math.cos(a) * r, Math.sin(a) * r); }
    h.lineTo(20, 4.4); h.lineTo(50, 3.9); for (let i = 0; i <= 14; i++) { const a = 2.45 - i / 14 * 4.9; h.lineTo(56 + Math.cos(a) * 6.6, Math.sin(a) * 6.6); } h.lineTo(50, -3.9); h.lineTo(20, -4.4);
    for (let i = 0; i <= 20; i++) { const a = -o - i / 20 * (2.0 - o); h.lineTo(Math.cos(a) * r, Math.sin(a) * r); }
    h.lineTo(-6.6, -7); h.lineTo(4, -7); h.lineTo(7.6, 0); h.lineTo(4, 7); h.lineTo(-6.6, 7);
    const c = new THREE.Path(); c.absarc(56, 0, 3, 0, TAU, true); h.holes.push(c);
    const g = new THREE.ExtrudeGeometry(h, { depth: 3, bevelEnabled: true, bevelThickness: 2, bevelSize: 1.3, bevelSegments: 1, curveSegments: 10 }); mesh(g, mat(M.steel, { id: 6 }), w).position.z = 1;
    box(24, 1.6, 1, mat(M.steel, { flat: .12, id: 6 }), w, 34, 0, 6.6); }
  const sp = []; for (let i = 0; i < 60; i++) { const wv = [1, 2, 4, 5, 5, 6][i % 6]; sp.push({ m: mesh(new THREE.BoxGeometry(1, 1, 1), mat(i % 4 === 0 ? M.white : M.spark, { flat: i % 4 === 0 ? .95 : i % 3 ? .6 : .3 }), sc), b: wv, a: rr(.2, 3.6), v: rr(9, 19), l: 1 + Math.floor(rr(1, 3.4)) }); }
  const f1 = mesh(star(8, 26, 6, 1), mat(M.spark, { flat: .6 }), sc), f2 = mesh(star(8, 17, 5, 1), mat(M.white, { flat: .95 }), sc);
  const ring = mesh(new THREE.TorusGeometry(24, 1.1, 6, 48), mat(M.spark, { flat: .6 }), sc);
  const st = []; for (let i = 0; i < 12; i++) st.push({ m: puff(sc, M.steam), x: rr(-10, 10), v: rr(4, 8), r: rr(4, 7), b: i % 2 ? 2 : 5 });
  sets.repair = { n: 8, sc, pose(i) {
    const a = ANG[i]; nut.visible = i < 7; w.visible = i < 7; w.position.set(CX + (i === 0 ? 5 : 0), CY + (i === 0 ? 3 : 0), 0); w.rotation.z = a; hex.rotation.z = [.95, .55, .02, .02, .3 - .75 + .02, -.2 - .75 + .02, -.97, 0][i];
    if (i === 3) w.position.x += 2;
    f1.visible = i === 2 || i === 5 || i === 6; f2.visible = f1.visible; f1.position.set(CX, CY, 60); f2.position.set(CX, CY, 61); const k = i === 2 ? .5 : i === 5 ? .6 : 1.2; f1.scale.setScalar(k); f2.scale.setScalar(k); f1.rotation.z = f2.rotation.z = i * .3;
    ring.visible = i === 6; ring.position.set(CX, CY, 40);
    for (const p of sp) { const u = i - p.b; p.m.visible = u >= 0 && u < p.l; const t = u + .55, vx = Math.cos(p.a) * p.v, vy = Math.sin(p.a) * p.v + 4; p.m.position.set(CX + vx * t * 1.1, CY + vy * t - 4.2 * t * t, 80); p.m.rotation.z = Math.atan2(vy - 8.4 * t, vx); p.m.scale.set(u ? 3.2 - u * .8 : 6, 1.5, 1); }
    for (const p of st) { const u = i - p.b; putPuff(p.m, CX + p.x + u * 2, CY + 14 + u * p.v * 1.6, -60, u >= 0 && u < 3 ? p.r * (.8 + u * .25) : 0, .25 + u * .14); }
  } };
}
{ // ---- ZNISZCZENIE: 0 błysk (hit), 1 rozrost, 2–4 para i odłamki w locie, 5–6 odłamki na posadzce, para w górę, 7 ostatnie strzępy
  s = 92; const sc = new THREE.Scene(), CY = 44, T = [0, .06, .14, .24, .35, .48, .62, .78];
  const f0 = mesh(star(11, 52, 20, 1), mat(M.hot, { flat: .2 }), sc), f1 = mesh(star(11, 40, 16, 1), mat(M.hot, { flat: .6 }), sc), f2 = mesh(star(11, 25, 11, 1), mat(M.white, { flat: .95 }), sc);
  [f0, f1, f2].forEach((m, k) => m.position.set(0, CY, 150 + k));
  const geo = [() => gearGeo(rr(7, 10), 8, 3), () => new THREE.BoxGeometry(rr(9, 15), rr(6, 9), 2), () => { const g = new THREE.CylinderGeometry(2.8, 2.8, rr(12, 17), 9, 1); return g; }, () => { const h = new THREE.Shape(); const n = 5; for (let i = 0; i < n; i++) { const a = i / n * TAU, q = rr(4, 8); h[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); } return new THREE.ExtrudeGeometry(h, { depth: 2, bevelEnabled: false }); }, () => new THREE.TorusGeometry(rr(5, 7), 1.6, 6, 14, 4.2)];
  const sh = []; for (let i = 0; i < 18; i++) { const a = .15 + (i + rr(-.3, .3)) / 17 * (Math.PI - .3), brass = i % 6 === 4;
    const m = mesh(geo[i % 5](), mat(brass ? M.brass : M.iron, { grain: 2, id: 1 + i }), sc); sh.push({ m, a, v: rr(300, 470), fl: rr(3, 13), sp: rr(5, 13) * (i % 2 ? 1 : -1), r0: rr(0, 6), z: 60 + i * 9 }); }
  const riv = []; for (let i = 0; i < 40; i++) riv.push({ m: mesh(new THREE.BoxGeometry(1, 1, 1), mat(i % 3 ? M.spark : M.hot, { flat: i % 2 ? .6 : .35 }), sc), a: rr(0, Math.PI), v: rr(160, 330), l: rr(.12, .42) });
  const st = []; for (let i = 0; i < 64; i++) { const a = rr(0, TAU), q = Math.sqrt(rnd()); st.push({ m: puff(sc, i % 5 < 2 ? M.smoke : M.steam), x: Math.cos(a) * q, y: Math.sin(a) * q, r: rr(8, 16), l: rr(.4, 1.05), z: i % 5 < 2 ? rr(-120, -40) : rr(-60, 40) }); }
  const jets = []; for (let i = 0; i < 40; i++) jets.push({ m: puff(sc, M.steam), a: [.35, .95, 2.05, 2.8][i % 4], k: Math.floor(i / 4) / 10, r: rr(3, 6) });
  sets.destroyed = { n: 8, sc, pose(i) {
    const t = T[i]; [f0, f1, f2].forEach((m, k) => { m.visible = i === 0 || (i === 1 && k < 2); m.scale.setScalar(i ? [.95, .6][k] ?? 1 : 1); m.rotation.z = i * .3; });
    for (const p of sh) { p.m.visible = i > 0 && !(i === 7); const e = (1 - Math.exp(-4.5 * t)) / 4.5; let y = CY + Math.sin(p.a) * p.v * e * 1.1 - 400 * t * t; const land = y < p.fl; if (land) y = p.fl; const x = Math.max(-51, Math.min(51, Math.cos(p.a) * p.v * e * .8));
      p.m.position.set(x, y, p.z); const q = land ? p.r0 : p.r0 + p.sp * t; p.m.rotation.set(land ? 1.0 : .4 + q * .3, .35, q); p.m.scale.setScalar(i === 6 ? .8 : 1); if (i === 6 && p.z % 2) p.m.visible = false; }
    for (const p of riv) { p.m.visible = i > 0 && t < p.l; const e = (1 - Math.exp(-5 * t)) / 5, vx = Math.cos(p.a) * p.v, vy = Math.sin(p.a) * p.v; p.m.position.set(vx * e, CY + vy * e - 120 * t * t, 260); p.m.rotation.z = Math.atan2(vy * Math.exp(-5 * t) - 240 * t, vx * Math.exp(-5 * t)); p.m.scale.set(i < 3 ? 7 : 3.4, 1.6, 1); }
    const G = [15, 26, 33, 37, 40, 42, 43, 44][i];
    for (const p of st) { const k = t / p.l; const x = p.x * G, up = 62 * t * (.6 + p.l * .7);
      putPuff(p.m, x, Math.max(6, CY + p.y * G * .82 + up), p.z, k < 1 ? p.r * [.7, 1, 1.1, 1.1, 1.05, .95, .85, .7][i] : 0, [.1, .16, .2, .26, .33, .41, .48, .53][i]); }
    for (const p of jets) { const L = [0, 46, 60, 66, 0, 0, 0, 0][i]; const d = 14 + p.k * L; putPuff(p.m, Math.cos(p.a) * d, CY + Math.sin(p.a) * d * .9, 30, L ? p.r * (1.2 - p.k * .6) : 0, [0, .15, .28, .45][i] ?? 1); }
  } };
}
{ // ---- KRYSZTAŁ (sama biel bone, gra zabarwia): 0 kryształ nad gniazdem, 1 wchodzi, 2 błysk (hit), 3 fala, 4 fala gaśnie, 5 iskry
  s = 63; const sc = new THREE.Scene(), CY = 54;
  const c = new THREE.Group(); sc.add(c); { const a = mesh(new THREE.CylinderGeometry(8, 8, 15, 6), mat(M.white, { id: 1 }), c), b = mesh(new THREE.ConeGeometry(8, 11, 6), mat(M.white, { id: 1 }), c), d = mesh(new THREE.ConeGeometry(8, 11, 6), mat(M.white, { id: 1 }), c); b.position.y = 13; d.position.y = -13; d.rotation.x = Math.PI; }
  const f1 = mesh(star(8, 56, 7, 1), mat(M.white, { flat: .5 }), sc), f2 = mesh(star(8, 42, 7, 1), mat(M.white, { flat: .95 }), sc), core = mesh(new THREE.CircleGeometry(15, 32), mat(M.white, { flat: .95 }), sc);
  const rings = [0, 1].map((k) => { const g = new THREE.Group(); sc.add(g); for (let i = 0; i < 24; i++) { const t = mesh(new THREE.TorusGeometry(1, 1, 5, 6, TAU / 24 * .96), mat(M.white, { flat: k ? .95 : .5 }), g); t.userData.i = i; } return g; });
  const setRing = (g, r, th, keep) => { g.visible = r > 0; g.position.set(0, CY, 20); g.children.forEach((t) => { const i = t.userData.i; t.geometry.dispose(); t.geometry = new THREE.TorusGeometry(Math.max(r, 1), th, 5, 6, TAU / 24 * (keep === 1 ? 1.02 : .8)); t.rotation.z = i * TAU / 24; t.visible = keep === 1 || i % 3 !== 2 - (keep < .5 ? i % 2 : 0); }); };
  const streak = [-9, -3, 4, 10].map((x, k) => ({ m: mesh(new THREE.BoxGeometry(1.4, 1, 1), mat(M.white, { flat: .3 }), sc), x, l: [12, 22, 18, 10][k] }));
  const sp = []; for (let i = 0; i < 26; i++) { const d = i % 3 === 0; const g = d ? star(4, 7, 2.4) : new THREE.BoxGeometry(2.8, 2.8, 1); sp.push({ m: mesh(g, mat(M.white, { flat: i % 2 ? .95 : .55 }), sc), a: i / 26 * TAU * 5.17, r: rr(20, 44), up: rr(5, 12), l: 3 + (i * 7 % 5 > 1 ? 2 : i % 2) }); }
  sets.upgrade = { n: 6, sc, pose(i) {
    c.visible = i < 2; c.position.set(0, CY + (i ? 9 : 36), 0); c.rotation.set(.2, .35 + i * .5, 0);
    for (const p of streak) { p.m.visible = i < 2; p.m.scale.y = p.l * (i ? 1.3 : .7); p.m.position.set(p.x, CY + (i ? 38 : 62) + p.l * (i ? .65 : .35), -30); }
    f1.visible = i >= 1 && i < 4; f2.visible = i === 2 || i === 3; core.visible = i === 2; core.position.set(0, CY, 62);
    const k = [0, .34, 1, .62][i] ?? 1; f1.scale.setScalar(k); f2.scale.setScalar(i === 3 ? .5 : 1); f1.position.set(0, CY - (i === 1 ? 6 : 0), i === 1 ? -10 : 60); f2.position.set(0, CY, 61); f1.rotation.z = f2.rotation.z = i === 3 ? TAU / 16 : 0;
    setRing(rings[0], [0, 0, 24, 40, 50, 0][i], [1, 1, 2.6, 2.2, 1.2, 1][i], i === 4 ? .4 : 1); setRing(rings[1], [0, 0, 27, 43.5, 0, 0][i], 1.3, 1);
    for (const p of sp) { const u = i - 2; p.m.visible = u >= 0 && i < p.l + 1; const q = p.r * [.7, 1, 1.12, 1.18][Math.max(u, 0)]; p.m.position.set(Math.cos(p.a) * q, CY + Math.sin(p.a) * q + p.up * Math.max(u, 0), 80); p.m.scale.setScalar([1, 1.1, .9, .7][Math.max(u, 0)]); }
  } };
}
{ // ---- MIEJSCE (pętla): kreski biegną po obrysie stopy pułapki, narożne okucia stoją, strzałka kiwa się nad polem
  const sc = new THREE.Scene(), FR = 6, root = floorRoot(sc, 16), W = 100, D = 38, H = 92;
  root.rotation.x = .42;
  const plate = mesh(new THREE.PlaneGeometry(W, D), mat(M.gfill, { flat: .5 }), root); plate.rotation.x = -Math.PI / 2; plate.position.y = -.5;
  const corn = mat(M.gline, { flat: .9 }), L = 13;
  for (const x of [-1, 1]) for (const z of [-1, 1]) { const f = z > 0 ? corn : mat(M.gsoft, { flat: .5 }); box(L, 2, 4, f, root, x * (W / 2 - L / 2), 0, z * D / 2); box(2.2, 2, 11, f, root, x * W / 2, 0, z * (D / 2 - 4.5));
    box(2.2, 11, 2, f, root, x * W / 2, 5.5, z * D / 2); }
  // górne naroża bryły: ile miejsca w górę zajmie pułapka
  for (const x of [-1, 1]) { box(L, 2, 2, corn, root, x * (W / 2 - L / 2), H, D / 2); box(2.2, 11, 2, corn, root, x * W / 2, H - 5.5, D / 2); }
  const per = 2 * (W + D), K = 23, step = per / K, dash = [];
  for (let i = 0; i < K; i++) dash.push(mesh(new THREE.BoxGeometry(1, 1.8, 1), mat(M.gsoft, { flat: .5 }), root));
  const at = (d) => { d = ((d % per) + per) % per; if (d < W) return [d - W / 2, D / 2, 0]; d -= W; if (d < D) return [W / 2, D / 2 - d, 1]; d -= D; if (d < W) return [W / 2 - d, -D / 2, 0]; return [-W / 2, d - W - D / 2, 1]; };
  const arrow = new THREE.Group(); sc.add(arrow); { const h = new THREE.Shape([[-4, 14], [4, 14], [4, 2], [11, 2], [0, -11], [-11, 2], [-4, 2]].map((p) => new THREE.Vector2(...p))); mesh(new THREE.ExtrudeGeometry(h, { depth: 4, bevelEnabled: false }), corn, arrow); }
  sets.ghost = { n: FR, sc, pose(i) {
    dash.forEach((m, k) => { const d = (k + i / FR) * step % per, [x, z, v] = at(d); let room = 99; for (const e of [0, W, W + D, 2 * W + D, per]) room = Math.min(room, Math.abs(d - e)); const l = Math.min(step * .5, room * 2); m.visible = l > 1.2; m.position.set(x, 0, z); m.scale.set(v ? 2 : l, 1, v ? l : 3); });
    arrow.position.set(0, 56 + [0, -1, -3, -4, -3, -1][i], 0);
  } };
}
window.api = { sets: Object.fromEntries(Object.entries(sets).map(([k, v]) => [k, v.n])), render(k, i) { sets[k].pose(i); R.render(sets[k].sc, cam); return R.domElement.toDataURL('image/png'); } };
window.ready = true;
