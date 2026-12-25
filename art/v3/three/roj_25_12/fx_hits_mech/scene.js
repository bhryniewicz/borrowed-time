// Trafienia mechaniczne: szczęki i odpryski rogu (crush), wir pyłu młyna (grind), gwiazdki-nity (stun).
// Jednostka = 1 komórka (klatka 80x80, w grze x2); y = 0 to dół klatki. R = jasność, G = materiał / 8 (M w pack.py).
import * as THREE from 'three';
const N = 80, SS = 10, TAU = Math.PI * 2;
const M = { dust: 1, horn: 2, iron: 3, brass: 4, flash: 5 };
const R = new THREE.WebGLRenderer({ alpha: true, antialias: false, preserveDrawingBuffer: true });
R.setSize(N * SS, N * SS, false); R.setClearColor(0, 0); R.outputColorSpace = THREE.LinearSRGBColorSpace;
const cam = new THREE.OrthographicCamera(-N / 2, N / 2, N, 0, -300, 300);
let s; const rnd = () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };
const rr = (a, b) => a + (b - a) * rnd();
// flat = stała jasność (błysk); rings = słoje rogu
function mat(code, { flat = 0, rings = 0, smooth = 0 } = {}) {
  return new THREE.ShaderMaterial({ side: THREE.DoubleSide,
    vertexShader: `varying vec3 n,p,q; void main(){ vec4 w=modelMatrix*vec4(position,1.); p=w.xyz; q=position; n=mat3(modelMatrix)*normal; gl_Position=projectionMatrix*viewMatrix*w; }`,
    fragmentShader: `varying vec3 n,p,q; void main(){
     
      vec3 f=${smooth ? 'normalize(n)' : 'normalize(cross(dFdx(p),dFdy(p)))'}; if(f.z<0.) f=-f;
      float l=${flat ? flat.toFixed(2) : 'clamp(dot(f,normalize(vec3(-.55,.72,.42)))*.55+.45,0.,1.)'};
      ${rings ? 'if(fract(q.y*.42)<.36) l*=.55;' : ''}
      gl_FragColor=vec4(l,${code}./8.,0.,1.); }` });
}
const mesh = (g, m, par) => { const o = new THREE.Mesh(g, m); par.add(o); return o; };
const sets = {};
const starShape = (k, r, ri, jag = 0) => { const h = new THREE.Shape(); for (let i = 0; i < k * 2; i++) { const a = i / (k * 2) * TAU + Math.PI / 2, q = i % 2 ? ri : r * (1 - jag * (i % 4 ? .45 : 0)); h[i ? 'lineTo' : 'moveTo'](Math.cos(a) * q, Math.sin(a) * q); } return h; };

{ // ---- CRUSH ----
  s = 71; const sc = new THREE.Scene(), CY = 30;
  const T = [0, 0, .045, .10, .17, .25, .34, .44], GAP = [22, 12, 19];
  const iron = mat(M.iron), brass = mat(M.brass), tooth = mat(M.horn), jaws = [-1, 1].map((d) => {
    const g = new THREE.Group(); sc.add(g);
    mesh(new THREE.BoxGeometry(6, 30, 10), iron, g).position.x = d * 6;
    for (const y of [-13, 13]) mesh(new THREE.BoxGeometry(8, 4, 15), iron, g).position.set(d * 6, y, 0);
    const rod = mesh(new THREE.CylinderGeometry(3, 3, 9, 10), mat(M.brass, { smooth: 1 }), g); rod.rotation.z = Math.PI / 2; rod.position.x = d * 12;
    for (let i = 0; i < 4; i++) { const c = mesh(new THREE.ConeGeometry(3.2, 9, 4), tooth, g); c.rotation.z = d * Math.PI / 2; c.position.set(-d * 1.5, -10.5 + i * 7, 3); }
    for (const y of [-6, 6]) mesh(new THREE.SphereGeometry(1.8, 8, 6), brass, g).position.set(d * 6, y, 8);
    g.position.z = 20; g.rotation.y = -d * .25; return g; });
  const f1 = mesh(new THREE.ShapeGeometry(starShape(9, 27, 8, 1)), mat(M.brass, { flat: .8 }), sc), f2 = mesh(new THREE.ShapeGeometry(starShape(9, 20, 6, 1)), mat(M.flash, { flat: .95 }), sc);
  f1.position.set(0, CY, 60); f2.position.set(0, CY, 61);
  const horn = mat(M.horn, { rings: 1 }), chip = mat(M.horn), parts = [];
  const bent = (g, k) => { const p = g.attributes.position; for (let i = 0; i < p.count; i++) p.setX(i, p.getX(i) + k * p.getY(i) ** 2); return g; };
  for (let i = 0; i < 44; i++) {
    const big = i < 8, h = rr(11, 16), r = rr(2.8, 3.7);
    const g = big ? (i % 3 ? bent(new THREE.ConeGeometry(r, h, 7, 5), .045) : bent(new THREE.CylinderGeometry(r * .7, r, h * .55, 7, 3), .04)) : new THREE.TetrahedronGeometry(rr(.9, 1.9));
    const a = big ? -.25 + (i / 7) * (Math.PI + .5) : rr(-.5, Math.PI + .5), v = big ? [195, 135, 225, 150, 245, 130, 215, 185][i] : rr(120, 330);
    parts.push({ m: mesh(g, big ? horn : chip, sc), a, v, big, ph: rr(0, 6), sp: rr(6, 15) * (rnd() < .5 ? -1 : 1), fl: rr(2.5, 6), end: big ? (i % 2 ? .4 : .5) : rr(.16, .42) });
  }
  const puffs = []; for (let i = 0; i < 26; i++) puffs.push({ m: mesh(new THREE.IcosahedronGeometry(1, 2), mat(M.dust, { smooth: 1 }), sc), d: i % 2 ? 1 : -1, v: rr(60, 190), r: rr(2, 4.6), y: rr(1, 4), l: rr(.2, .4) });
  sets.crush = { n: 8, sc, pose(i) {
    const t = T[i];
    jaws.forEach((g, k) => { g.visible = i < 3; g.position.set((k ? 1 : -1) * GAP[Math.min(i, 2)], CY, 20); });
    f1.visible = f2.visible = i === 1 || i === 2; f1.scale.setScalar(i === 1 ? 1 : .62); f2.scale.setScalar(i === 1 ? 1 : .5);
    for (const p of parts) {
      p.m.visible = i > 1 && t < p.end; const e = (1 - Math.exp(-7 * t)) / 7;
      const x = Math.cos(p.a) * p.v * e, y = CY + Math.sin(p.a) * p.v * e - 175 * t * t, rest = y < p.fl;
      p.m.position.set(x, Math.max(y, p.fl), 30); p.m.rotation.set(0, p.ph, rest ? Math.PI / 2 + p.ph * .1 : p.ph + p.sp * t);
    }
    for (const p of puffs) { const k = t / p.l; p.m.visible = i > 1 && k < 1; p.m.position.set(p.d * (6 + p.v * (1 - Math.exp(-6 * t)) / 6), p.y + k * 5, -40); p.m.scale.setScalar(p.r * (k < .3 ? .5 + k * 1.7 : 1.4 * (1 - k))); }
  } };
}
{ // ---- GRIND ----
  s = 905; const sc = new THREE.Scene(), CY = 27, TILT = .3, parts = [];
  for (let i = 0; i < 150; i++) {
    const arm = i % 3, back = rr(0, 1.5), crumb = i % 4 === 0;
    parts.push({ m: mesh(crumb ? new THREE.BoxGeometry(1.5, 1.5, 1.5) : new THREE.IcosahedronGeometry(1, 2), mat(crumb ? M.horn : M.dust, { smooth: !crumb }), sc), crumb, a: arm * TAU / 3 - back, back,
      R: rr(20, 27), h: rr(-4, 4) - back * 4, up: rr(10, 30), r: crumb ? rr(1, 2) : rr(1.6, 3.5) * (1.3 - back * .55), end: rr(4.6, 8.2), ph: rr(0, 6) });
  }
  const arcs = []; for (let i = 0; i < 9; i++) { const g = new THREE.TorusGeometry(20, .75, 5, 16, TAU / 9 * (.45 + .3 * (i % 2))); arcs.push(mesh(g, mat(i % 3 ? M.brass : M.flash, { flat: .8 }), sc)); }
  const sparks = []; for (let i = 0; i < 34; i++) sparks.push({ m: mesh(new THREE.BoxGeometry(1, 1, 1), mat(i % 3 ? M.brass : M.flash, { flat: .9 }), sc), f: 1 + i % 4, a: rr(-2.9, -.25), v: rr(7, 12) });
  sets.grind = { n: 8, sc, pose(i) {
    const grow = [.55, .85, 1, 1.05, 1.12, 1.2, 1.28, 1.35][i], w = -i * .62; // żarno kręci się w jedną stronę
    for (const p of parts) {
      const a = p.a + w, rad = p.R * grow, x = Math.cos(a) * rad, d = -Math.sin(a), k = i / p.end;
      const size = p.r * [.7, 1, 1.15, 1.15, 1.05, .9, .7, .5][i];
      const y = CY + p.h + p.up * (i / 7) ** 1.3 - d * rad * TILT;
      // tył wiru chowa się za ciałem stwora (efekt jest jedną warstwą nad nim)
      p.m.visible = k < 1 && !(d < -.1 && Math.abs(x) < 17) && p.back < .5 + i * .45;
      p.m.position.set(x, y, d * 40); p.m.scale.setScalar(size); p.m.rotation.set(p.ph + i, p.ph * 2 + i, 0);
    }
    arcs.forEach((m, k) => { const a = k * TAU / 9 + w * 1.3, mid = Math.sin(a + .25); m.visible = i < 5 && mid < .1 && (i < 4 || k % 2 === 0); m.rotation.set(-Math.PI / 2 + TILT, 0, 0, 'XYZ'); m.rotateZ(a); m.position.set(0, CY, 50); m.scale.setScalar([.7, 1, 1, 1, 1.05][Math.min(i, 4)]); });
    for (const p of sparks) { const u = i - p.f; p.m.visible = u >= 0 && u < 3; const r = 20 + p.v * (u + .4) * .8, x = Math.cos(p.a) * r, y = CY + Math.sin(p.a) * 20 * TILT + (u + .4) * p.v * .55 - u * u * 2.6; p.m.position.set(x, y, 80); p.m.rotation.z = Math.cos(p.a) * -.6; p.m.scale.set(u ? 1.2 : 3.4, 1.2, 1); }
  } };
}
{ // ---- STUN ----
  const sc = new THREE.Scene(), K = 4, CX = 0, CY = 65, RX = 21, RY = 6.5, FR = 6, stars = [];
  const g = new THREE.ExtrudeGeometry(starShape(5, 6.2, 2.9), { depth: 1, bevelEnabled: true, bevelThickness: 1.6, bevelSize: .5, bevelSegments: 1 });
  for (let i = 0; i < K; i++) { const o = new THREE.Group(); sc.add(o); const b = mesh(g, mat(M.brass), o); mesh(new THREE.SphereGeometry(2.1, 12, 8), mat(M.iron, { smooth: 1 }), o).position.z = 3; stars.push({ o, b }); }
  const dots = []; for (let i = 0; i < K * 6; i++) dots.push(mesh(new THREE.BoxGeometry(1, 1, 1), mat(M.flash, { flat: .7 }), sc));
  sets.stun = { n: FR, sc, pose(i) {
    const ph = i / FR;
    stars.forEach(({ o, b }, k) => { const a = (k + ph) * TAU / K + .2, d = -Math.sin(a); o.position.set(CX + Math.cos(a) * RX, CY - d * RY, d * 30); o.scale.setScalar(.9 + d * .2); b.rotation.z = -ph * TAU / 5; });
    // smuga: kropki gasnące za każdą gwiazdką
    dots.forEach((m, j) => { const k = Math.floor(j / 6), u = j % 6, a = (k + ph) * TAU / K + .2 - .42 - u * .13, d = -Math.sin(a); m.position.set(CX + Math.cos(a) * RX, CY - d * RY, d * 30 - 5); m.scale.set(u < 2 ? 1.9 : 1.1, u < 2 ? 1.9 : 1.1, 1); });
  } };
}
window.api = { sets: Object.fromEntries(Object.entries(sets).map(([k, v]) => [k, v.n])), render(k, i) { sets[k].pose(i); R.render(sets[k].sc, cam); return R.domElement.toDataURL('image/png'); } };
window.ready = true;
