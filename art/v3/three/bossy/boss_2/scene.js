// Boss 2 – golem-piec (28.12.2026). three.js to tylko aparat: lalka z brył w układzie ilustracji autora (1 jednostka = 1 px
// ilustracji 1671×941, zero = środek stóp), pozy taśm i trzy przebiegi: lit (plamy światła), glow (żar), depth (cienie styku).
// Malowanie, dym i składanie taśm: pack.py.
import * as THREE from 'three';
const W = 1200, H = 1000, GROUND = 70, SHIFT = 40; // kadr; stopy H-GROUND, środek W/2+SHIFT (przed odbiciem)
const V = (x, y, z) => new THREE.Vector3(x, y, z), P = (x, y, z) => V(x - 845, 905 - y, z);
const YAW = -0.44, TAU = Math.PI * 2;
export const COUNT = { idle: 8, walk: 16, attack: 14, hit: 4, die: 14, charge: 8, vent: 14 };

const NOISE = `
float h1(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.x+p.y)*p.z); }
vec3 h3(vec3 p){ p=fract(p*vec3(.1031,.1030,.0973)); p+=dot(p,p.yxz+33.33); return fract((p.xxy+p.yxx)*p.zyx); }
float vn(vec3 p){ vec3 i=floor(p),f=fract(p); f=f*f*(3.-2.*f);
 return mix(mix(mix(h1(i),h1(i+vec3(1,0,0)),f.x),mix(h1(i+vec3(0,1,0)),h1(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h1(i+vec3(0,0,1)),h1(i+vec3(1,0,1)),f.x),mix(h1(i+vec3(0,1,1)),h1(i+vec3(1,1,1)),f.x),f.y),f.z); }`;
const U = { mode: { value: 0 }, fire: { value: 1 }, heat: { value: 0 }, core: { value: V(0, 0, 0) }, cold: { value: 0 }, t: { value: 0 } };
const mats = [];
function mat(rgb, o = {}) {
  const m = new THREE.ShaderMaterial({
    side: THREE.DoubleSide,
    uniforms: { ...U, base: { value: new THREE.Color(...rgb) }, rough: { value: o.rough ?? 0.36 }, emit: { value: o.emit ?? 0 }, spec: { value: o.spec ?? 0.2 }, cell: { value: o.cell ?? 24 } },
    vertexShader: `attribute vec3 rest; varying vec3 vR,vN,vP; varying float vD;
      void main(){ vR=rest; vN=normalize(mat3(modelMatrix)*normal); vec4 w=modelMatrix*vec4(position,1.); vP=w.xyz; vec4 e=viewMatrix*w; vD=-e.z; gl_Position=projectionMatrix*e; }`,
    fragmentShader: `precision highp float; varying vec3 vR,vN,vP; varying float vD;
      uniform float mode,fire,heat,rough,emit,spec,cell,cold,t; uniform vec3 base,core; ${NOISE}
      void main(){
        if(mode>1.5){ float d=clamp((vD-400.)/1200.,0.,1.)*255.; gl_FragColor=vec4(floor(d)/255.,fract(d),0.,1.); return; }
        float n=vn(vR*.02), hot=0.;
        if(emit>.5){ // wnętrze pieca i oczy
          float r=length(vR.xy-vec2(8.,380.))/108.;
          float f=vn(vec3(vR.x*.045,vR.y*.028-t*2.,t*3.))*.65+vn(vec3(vR.x*.11,vR.y*.07-t*4.,7.))*.35;
          hot=emit>1.5?1.:clamp(1.25-r*.95+(f-.5)*1.1,0.12,1.3); hot*=fire;
        }
        if(mode>.5){ gl_FragColor=vec4(vec3(clamp(hot*.75,0.,1.)),1.); return; }
        vec3 q=vR/cell+vn(vR*.05)*.8, ip=floor(q), id=ip; float best=9.;
        for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++)for(int z=-1;z<=1;z++){ vec3 c=ip+vec3(x,y,z); vec3 d=c+h3(c)-q; float l=dot(d,d); if(l<best){best=l;id=c;} }
        vec3 j=h3(id+9.)-.5, N=normalize(normalize(vN)*(gl_FrontFacing?1.:-1.)+j*rough*1.3);
        float key=max(0.,dot(N,normalize(vec3(-.35,.85,.55)))), side=max(0.,dot(N,normalize(vec3(-.9,.1,.35))));
        float back=pow(max(0.,1.-abs(N.z)),2.)*(.45+.55*max(0.,-N.y*.6+.4));
        vec3 toC=core-vP; float dl=length(toC); float bounce=max(0.,dot(N,toC/dl)*.8+.2)*exp(-dl/170.)*fire;
        float sp=pow(max(0.,dot(N,normalize(vec3(-.3,.75,1.)))),14.)*spec;
        vec3 b=base*(.72+.56*n)*(.92+.16*h1(id+3.)); b=mix(b,vec3(.33,.13,.10),smoothstep(.55,.78,vn(vR*.013+5.))*.45);
        vec3 c=b*(.24+1.25*key+.25*side)+vec3(.52,.12,.11)*back*.95+vec3(1.,.27,.12)*bounce*1.1+vec3(.75,.62,.58)*sp;
        c*=mix(.62,1.,smoothstep(-20.,330.,vP.y)); // nogi toną w ciemności jak na ilustracji
        c=mix(c,vec3(.95,.2,.09)*(.4+n),heat*smoothstep(.45,.8,vn(vR*.018+2.)));
        c=mix(c,vec3(dot(c,vec3(.33)))*vec3(.8,.7,.7),cold);
        c=mix(c,mix(vec3(.30,.03,.03),mix(vec3(.86,.17,.08),vec3(1.,.62,.27),smoothstep(.7,1.15,hot)),smoothstep(.1,.7,hot)),step(.5,emit));
        gl_FragColor=vec4(c,1.);
      }`
  });
  mats.push(m); return m;
}
const M = {
  iron: mat([.40, .29, .30], { spec: .3 }), plate: mat([.47, .37, .37], { spec: .4, rough: .4 }), tar: mat([.20, .13, .155], { rough: .95, spec: .1, cell: 20 }),
  horn: mat([.30, .21, .23], { rough: .4, spec: .3, cell: 15 }), wheel: mat([.45, .27, .26], { rough: .35, spec: .45, cell: 15 }), brass: mat([.52, .33, .28], { spec: .5, rough: .3, cell: 13 }),
  dial: mat([.86, .76, .70], { rough: .2, cell: 12 }), dark: mat([.09, .05, .06], { rough: .3, spec: 0 }), fire: mat([1, .3, .1], { emit: 1 }), eye: mat([1, .4, .1], { emit: 2 }),
};
const scene = new THREE.Scene(), root = new THREE.Group(), pelvis = new THREE.Group(), torso = new THREE.Group(), head = new THREE.Group(), stack = new THREE.Group();
scene.add(root); root.add(pelvis); pelvis.add(torso); torso.add(head, stack);
pelvis.position.set(0, 245, 0); head.position.set(-20, 350, 60); const HD = new THREE.Group(); head.add(HD); stack.position.set(58, 425, -40);
const inT = (g) => { g.updateWorldMatrix(true, false); return g; };
// bryła w układzie świata pozy wyjściowej → do węzła (rest = to samo miejsce na ilustracji)
function add(node, geo, m) {
  inT(node); if (geo.index) geo = geo.toNonIndexed(); geo.computeVertexNormals(); smooth(geo);
  geo.setAttribute('rest', geo.attributes.position.clone());
  geo.applyMatrix4(node.matrixWorld.clone().invert());
  const o = new THREE.Mesh(geo, m); node.add(o); return o;
}
function smooth(g) { // wspólne normalne w tych samych punktach (bez zakładek)
  const p = g.attributes.position, n = g.attributes.normal, map = new Map(), k = (i) => `${p.getX(i).toFixed(1)},${p.getY(i).toFixed(1)},${p.getZ(i).toFixed(1)}`;
  for (let i = 0; i < p.count; i++) { const a = map.get(k(i)) || V(0, 0, 0), b = V(n.getX(i), n.getY(i), n.getZ(i)); map.set(k(i), a.add(b)); }
  for (let i = 0; i < p.count; i++) { const f = V(n.getX(i), n.getY(i), n.getZ(i)), a = map.get(k(i)).clone().normalize(); const r = a.dot(f) > .55 ? a : f; n.setXYZ(i, r.x, r.y, r.z); }
}
const hash = (x, y, z) => { const s = Math.sin(x * 12.9898 + y * 78.233 + z * 37.719) * 43758.5453; return s - Math.floor(s); };
function vnoise(x, y, z) { const f = Math.floor, i = [f(x), f(y), f(z)], u = [x - i[0], y - i[1], z - i[2]].map((a) => a * a * (3 - 2 * a)); let s = 0;
  for (let c = 0; c < 8; c++) { const a = [c & 1, c >> 1 & 1, c >> 2]; s += hash(i[0] + a[0], i[1] + a[1], i[2] + a[2]) * a.reduce((w, b, q) => w * (b ? u[q] : 1 - u[q]), 1); } return s; }
function blob(c, r, amp = 0, f = .03, seg = 40) { const g = new THREE.SphereGeometry(1, seg, Math.round(seg * .7)), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const v = V(p.getX(i), p.getY(i), p.getZ(i)), w = V(v.x * r.x, v.y * r.y, v.z * r.z), k = 1 + amp * (vnoise(w.x * f + c.x, w.y * f + c.y, w.z * f + 50) + .5 * vnoise(w.x * f * 2.3, w.y * f * 2.3 + c.x, w.z * f * 2.3) - .75); w.multiplyScalar(k).add(c); p.setXYZ(i, w.x, w.y, w.z); } return g; }
const quat = (d) => new THREE.Quaternion().setFromUnitVectors(V(0, 1, 0), d.clone().normalize());
function lathe(a, b, prof, seg = 28) { // prof: [t 0–1, promień]
  const len = a.distanceTo(b), g = new THREE.LatheGeometry(prof.map(([t, r]) => new THREE.Vector2(Math.max(r, .01), t * len)), seg); g.applyQuaternion(quat(b.clone().sub(a))); g.translate(a.x, a.y, a.z); return g; }
function tube(pts, r0, r1 = r0, seg = 26, rad = 10) { const c = new THREE.CatmullRomCurve3(pts), g = new THREE.TubeGeometry(c, seg, 1, rad), p = g.attributes.position, n = rad + 1;
  for (let i = 0; i <= seg; i++) { const o = c.getPointAt(i / seg), r = r0 + (r1 - r0) * i / seg; for (let k = 0; k < n; k++) { const q = i * n + k; p.setXYZ(q, o.x + (p.getX(q) - o.x) * r, o.y + (p.getY(q) - o.y) * r, o.z + (p.getZ(q) - o.z) * r); } } return g; }
function ring(c, dir, R, r, seg = 40) { const g = new THREE.TorusGeometry(R, r, 10, seg); g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 0, 1), dir.clone().normalize())); g.translate(c.x, c.y, c.z); return g; }

// --- korpus-kocioł
const BC = V(0, 462, 0), BR = V(205, 222, 185);
const on = (x, y, k = 1) => { const a = (x - BC.x) / BR.x, b = (y - BC.y) / BR.y; return V(x, y, BC.z + BR.z * Math.sqrt(Math.max(0, 1 - a * a - b * b)) * k); };
add(torso, blob(BC, BR, .05, .02, 64), M.iron);
for (const [y, r] of [[572, 9], [300, 10]]) { const k = Math.sqrt(1 - ((y - BC.y) / BR.y) ** 2), g = new THREE.TorusGeometry(1, .05, 8, 60); g.rotateX(Math.PI / 2); g.scale(BR.x * k * 1.0, r * 26, BR.z * k * 1.0); g.translate(0, y, 0); add(torso, g, M.plate);
  for (let i = 0; i < 22; i++) { const a = i / 22 * TAU; add(torso, blob(V(Math.cos(a) * BR.x * k * 1.05, y, Math.sin(a) * BR.z * k * 1.05), V(6, 6, 6), 0, 1, 8), M.brass); } }
add(torso, blob(V(80, 588, 20), V(118, 92, 112), .05, .03), M.plate); // jaśniejsza kopuła po prawej
add(torso, tube([on(70, 660, 1.02), on(130, 590, 1.04), on(160, 510, 1.05), on(165, 420, 1.05)], 7), M.brass);
// krata w brzuchu
const GC = V(-4, 392, 112);
U.core.value = V(0, 380, 200);
// drzwiczki rusztu (kraty + obręcz) na zawiasie od strony marszu; `door` otwiera je w taśmie vent
const door = new THREE.Group(), HINGE = V(-134, 392, 150); inT(torso); door.position.copy(HINGE).sub(V(0, 245, 0)); torso.add(door);
const coal = new THREE.Group(); coal.position.copy(GC).sub(V(0, 245, 0)); torso.add(coal);
add(coal, blob(GC, V(108, 108, 96), 0, 1, 48), M.fire);
for (let i = -3; i <= 3; i++) { const x = i * 30, pts = []; for (let k = 0; k <= 10; k++) { const e = -1.25 + 2.5 * k / 10, r = 116, q = Math.sqrt(r * r - x * x); pts.push(V(GC.x + x, GC.y + Math.sin(e) * q, GC.z + Math.cos(e) * q)); } add(door, tube(pts, 6.5), M.dark); }
for (const y of [-44, 34]) { const pts = [], q = Math.sqrt(116 * 116 - y * y); for (let k = 0; k <= 12; k++) { const e = -1.2 + 2.4 * k / 12; pts.push(V(GC.x + Math.sin(e) * q, GC.y + y, GC.z + Math.cos(e) * q)); } add(door, tube(pts, 5), M.dark); }
add(door, ring(V(-4, 392, 168), V(0, .05, 1), 120, 19, 48), M.plate); add(torso, ring(V(-4, 392, 146), V(0, .05, 1), 143, 15, 48), M.iron);
for (let i = 0; i < 12; i++) { const a = i / 12 * TAU; add(door, blob(V(-4 + Math.cos(a) * 121, 392 + Math.sin(a) * 121, 188), V(6.5, 6.5, 6), 0, 1, 8), M.brass); }
add(torso, lathe(V(-4, 392, 40), V(-4, 392, 150), [[0, 175], [.6, 165], [1, 140]], 48), M.iron); // kołnierz paleniska
add(torso, blob(V(-12, 262, 186), V(13, 17, 10), .2, .1, 14), M.eye); // żar kapiący ze szczęki paleniska
add(torso, blob(V(0, 256, 118), V(130, 36, 74), .15, .03), M.iron);
// smoliste barki
const SH = { L: P(655, 400, 0), R: P(1075, 400, 0) };
add(torso, blob(V(-170, 530, 0), V(105, 92, 98), .5, .035, 56), M.tar); add(torso, blob(V(190, 525, -5), V(98, 90, 95), .45, .035, 56), M.tar);
add(torso, blob(V(-95, 600, 45), V(115, 72, 95), .45, .035, 56), M.tar);
// manometr
const gp = on(150, 548, 1.0).add(V(4, 0, 32)), gd = V(.35, .15, 1);
add(torso, lathe(gp.clone().addScaledVector(gd, -34), gp, [[0, 30], [1, 34]]), M.brass); add(torso, ring(gp, gd, 31, 8), M.brass);
{ const g = new THREE.CircleGeometry(30, 28); g.applyQuaternion(new THREE.Quaternion().setFromUnitVectors(V(0, 0, 1), gd.clone().normalize())); g.translate(gp.x, gp.y, gp.z + 4); add(torso, g, M.dial); }
const needle = new THREE.Group(); needle.position.copy(gp.clone().add(V(3, 0, 10)).sub(V(0, 245, 0))); torso.add(needle);
add(needle, tube([gp.clone().add(V(3, -6, 10)), gp.clone().add(V(3, 10, 10)), gp.clone().add(V(3, 26, 10))], 3), M.dark);
// głowa: czoło, oczy, rogi
add(HD, blob(V(-28, 606, 118), V(88, 58, 78), .35, .05, 48), M.tar);
add(HD, tube([V(-104, 640, 158), V(-62, 632, 192), V(-26, 604, 202)], 12, 9), M.tar); add(HD, tube([V(56, 648, 158), V(16, 634, 192), V(-20, 604, 202)], 12, 9), M.tar);
for (const [a, b] of [[V(-78, 622, 187), V(-34, 603, 199)], [V(34, 630, 187), V(-8, 605, 199)]]) add(HD, tube([a, a.clone().lerp(b, .5).add(V(0, -5, 6)), b], 6.5, 3, 10, 8), M.eye);
for (let i = 0; i < 5; i++) { const x = -92 + i * 30; add(HD, tube([V(x, 580, 165 - Math.abs(i - 2) * 8), V(x + 2, 560, 182), V(x + 6, 530 - (i % 2) * 14, 180)], 12, 1.5, 8, 7), M.horn); }
add(HD, tube([V(-92, 640, 90), P(698, 240, 95), P(662, 186, 95), P(674, 134, 98), P(728, 92, 105)], 33, 2.5, 34, 12), M.horn);
add(HD, tube([V(-40, 640, 130), P(812, 205, 150), P(806, 170, 150), P(792, 128, 142)], 21, 2, 22, 10), M.horn);
add(torso, tube([V(112, 640, 70), P(985, 238, 80), P(1008, 200, 84), P(1040, 150, 88)], 29, 2.5, 26, 12), M.horn);
HD.position.set(6, -8, 24); HD.scale.setScalar(1.12); HD.position.add(V(0, -30, -14));
// komin i rury na plecach
const S0 = V(58, 655, -40), S1 = V(98, 812, -52);
add(stack, lathe(S0, S1, [[0, 78], [.1, 78], [.11, 62], [.16, 57], [.55, 54], [.56, 60], [.62, 60], [.63, 54], [.82, 55], [.83, 68], [.97, 68], [.98, 62], [1, 46], [.9, 42], [.7, 40]]), M.iron);
add(stack, ring(S0.clone().lerp(S1, .13), S1.clone().sub(S0), 66, 11), M.plate); add(stack, ring(S0.clone().lerp(S1, .9), S1.clone().sub(S0), 68, 9), M.plate);
const mouth = new THREE.Object3D(); mouth.position.copy(S1.clone().sub(V(58, 670, -40))); stack.add(mouth);
add(torso, tube([V(130, 590, -80), P(1020, 220, -95), P(1060, 200, -95), P(1100, 220, -95), P(1112, 270, -90), P(1112, 340, -70), V(200, 520, -50)], 17, 17, 40), M.iron);
for (const p of [P(1022, 215, -95), P(1110, 262, -92)]) add(torso, ring(p, p.x < 200 ? V(1, .3, 0) : V(0, 1, 0), 18, 7), M.brass);

// --- ręce: bark → łokieć → mankiet z kołem zaworu
function arm(s) {
  const L = s === 'L', up = new THREE.Group(), fo = new THREE.Group(), hub = new THREE.Group();
  const sh = L ? V(-195, 520, 10) : V(215, 515, 5), el = L ? V(-275, 420, 30) : V(300, 418, 25), cu = L ? P(508, 540, 90) : P(1200, 558, 85), wh = L ? P(464, 635, 145) : P(1268, 650, 140), ax = wh.clone().sub(cu).normalize();
  inT(torso); up.position.copy(sh).sub(V(0, 245, 0)); torso.add(up); fo.position.copy(el).sub(sh); up.add(fo); hub.position.copy(wh).sub(el); fo.add(hub);
  add(up, blob(sh, V(82, 76, 78), .4, .04, 44), M.tar); add(up, lathe(sh, el, [[0, 50], [.4, 62], [.75, 58], [1, 50]]), M.tar); add(up, blob(el, V(58, 58, 58), .3, .05, 32), M.tar);
  add(up, ring(sh.clone().add(L ? V(-60, 52, 10) : V(62, 40, 10)), V(.35, .2, 1), 33, 11, 28), M.brass);
  add(fo, lathe(el, cu, [[0, 44], [.4, 50], [1, 58]]), M.iron);
  add(fo, lathe(cu.clone().addScaledVector(ax, -34), cu.clone().addScaledVector(ax, 74), [[0, 40], [.02, 80], [.2, 82], [.22, 62], [.36, 60], [.38, 70], [.52, 70], [.54, 58], [.7, 58], [.72, 74], [.92, 72], [.94, 40], [1, 24]]), M.iron);
  add(fo, ring(cu.clone().addScaledVector(ax, -22), ax, 80, 9), M.plate); add(fo, ring(cu.clone().addScaledVector(ax, 56), ax, 72, 8), M.brass);
  add(fo, tube([cu.clone().add(V(L ? -60 : 60, 40, 10)), cu.clone().add(V(L ? -98 : 98, 28, 16)), cu.clone().add(V(L ? -96 : 96, -12, 22)), cu.clone().add(V(L ? -62 : 62, -14, 24))], 11), M.iron);
  add(hub, ring(wh, ax, L ? 90 : 86, 13, 48), M.wheel);
  const u = V(1, 0, 0).cross(ax).normalize(), w = ax.clone().cross(u);
  for (let i = 0; i < 6; i++) { const a = i / 6 * TAU, d = u.clone().multiplyScalar(Math.cos(a)).addScaledVector(w, Math.sin(a)); add(hub, tube([wh.clone().addScaledVector(d, 14), wh.clone().addScaledVector(d, 50), wh.clone().addScaledVector(d, 86)], 9, 7, 8, 8), M.wheel); }
  add(hub, lathe(wh.clone().addScaledVector(ax, -40), wh.clone().addScaledVector(ax, 74), [[0, 22], [.3, 30], [.5, 32], [.52, 20], [.72, 18], [.74, 26], [.95, 24], [1, 8]], 14), M.brass);
  return { up, fo, hub, ax };
}
const A = { L: arm('L'), R: arm('R') };
// --- nogi: IK na dwóch kościach, but płasko na posadzce
const LEN1 = 108, LEN2 = 106, ANK = 58;
function leg(x) {
  const th = new THREE.Group(), sh = new THREE.Group(), bo = new THREE.Group(); scene.add(th, sh, bo); const h = x + 3000 * Math.sign(x);
  const o = V(x, 0, 0);
  const put = (n, g, m, dy = 0) => { g.translate(0, 0, 0); const k = add(n, g, m); const r = k.geometry.attributes.rest; for (let i = 0; i < r.count; i++) r.setXYZ(i, r.getX(i) + x, r.getY(i) + dy, r.getZ(i)); };
  put(th, lathe(V(0, 0, 0), V(0, LEN1, 0), [[0, 62], [.35, 74], [.8, 66], [1, 52]]), M.tar, 60); put(th, blob(V(0, 8, 0), V(84, 72, 82), .45, .04, 44), M.tar, 60);
  put(sh, blob(V(0, 0, 0), V(62, 58, 62), .3, .05, 32), M.iron, 0); put(sh, lathe(V(0, 0, 0), V(0, LEN2, 0), [[0, 50], [.2, 58], [.22, 70], [.32, 71], [.34, 62], [.7, 76], [.95, 86], [1, 60]]), M.iron, 0);
  put(sh, ring(V(0, 34, 0), V(0, 1, 0), 68, 9), M.plate); put(sh, ring(V(0, 100, 0), V(0, 1, 0), 81, 8), M.plate);
  put(bo, blob(V(0, 12, 8), V(84, 52, 96), .12, .04, 36), M.iron); const sole = new THREE.CylinderGeometry(88, 94, 26, 26); sole.scale(1, 1, 1.18); sole.translate(0, -45, 12); put(bo, sole, M.plate);
  put(bo, lathe(V(0, -40, 40), V(0, 30, 10), [[0, 82], [.5, 78], [1, 50]]), M.iron); put(bo, tube([V(-74, -26, 60), V(-40, -8, 98), V(0, -2, 110), V(40, -8, 98), V(74, -26, 60)], 11), M.brass);
  return { th, sh, bo };
}
const G = { L: leg(-92), R: leg(92) };
function place(o, a, b) { o.position.copy(a); o.quaternion.copy(quat(b.clone().sub(a))); }
function legTo(s, foot, pitch) { // foot: stopa w układzie root (x, y wysokość, z do przodu)
  root.updateMatrixWorld(true); const hip = pelvis.localToWorld(V(s === 'L' ? -92 : 92, -8, 0)), an = root.localToWorld(V(foot.x, foot.y + ANK, foot.z)), fw = V(Math.sin(root.rotation.y), 0, Math.cos(root.rotation.y));
  const d = an.clone().sub(hip); let l = d.length(); const mx = LEN1 + LEN2 - 1; if (l > mx) { l = mx; } const dir = d.clone().normalize(), a = (LEN1 * LEN1 - LEN2 * LEN2 + l * l) / (2 * l), hh = Math.sqrt(Math.max(0, LEN1 * LEN1 - a * a));
  const pole = fw.clone().add(V((s === 'L' ? -.35 : .35), 0, 0)); pole.addScaledVector(dir, -pole.dot(dir)).normalize();
  const knee = hip.clone().addScaledVector(dir, a).addScaledVector(pole, hh), end = hip.clone().addScaledVector(dir, l);
  place(G[s].th, hip, knee); place(G[s].sh, knee, end); G[s].bo.position.copy(end); G[s].bo.rotation.set(pitch, root.rotation.y + (s === 'L' ? -.3 : .06), 0, 'YXZ');
}
// --- pozy. Pola: px,py,pz miednica; tx,ty,tz tułów; h pochylenie głowy; k komin; aL/aR [bark x, bark z, łokieć x]; wL/wR obrót koła; f stopy
const base = () => ({ px: 0, py: 0, pz: 0, tx: .04, ty: 0, tz: 0, h: 0, hz: 0, k: 0, aL: [0, 0, 0], aR: [0, 0, 0], wL: 0, wR: 0, fL: [-118, 0, 34, 0], fR: [118, 0, -30, 0], fire: 1, heat: 0, cold: 0, n: 0, b: 1, smoke: 1 });
const S = Math.sin, C = Math.cos, STRIDE = 205, DUTY = .62;
const key = (t, ks) => { let i = 0; while (i < ks.length - 2 && t >= ks[i + 1][0]) i++; const [a, x] = ks[i], [b, y] = ks[i + 1]; let u = Math.min(1, Math.max(0, (t - a) / (b - a))); u = u * u * (3 - 2 * u); return x + (y - x) * u; };
function pose(name, i) {
  const p = base(), n = COUNT[name], u = i / n;
  if (name === 'idle') { const s = S(u * TAU); p.b = 1 + .012 * s; p.py = -5 + 3 * s; p.tx = .05 + .012 * s; p.h = .03 * S(u * TAU - .8); p.aL = [-.03 * S(u * TAU - .6), -.02 * s, -.03 * s]; p.aR = [-.03 * S(u * TAU - 1), .02 * s, -.03 * s]; p.fire = .92 + .16 * S(u * TAU - .5); p.n = .25 * S(u * TAU * 2); p.wL = .05 * s; p.wR = -.05 * s; p.k = .01 * s; }
  if (name === 'walk') {
    const foot = (ph) => { ph = ((ph % 1) + 1) % 1; if (ph < DUTY) return [0, STRIDE * (.5 - ph / DUTY), ph < .07 ? -.16 * (1 - ph / .07) : ph > .5 ? .3 * (ph - .5) / .12 : 0]; const v = (ph - DUTY) / (1 - DUTY), e = v * v * (3 - 2 * v); return [46 * S(Math.PI * Math.pow(v, .85)), STRIDE * (-.5 + e), .3 * (1 - v * 1.6)]; };
    const a = foot(u), b = foot(u + .5); p.fL = [-126, a[0], a[1] + 4, a[2]]; p.fR = [126, b[0], b[1] + 4, b[2]]; p.fL[0] -= a[1] * .2; p.fR[0] -= b[1] * .2; // krok bardziej w bok kadru niż przód korpusu
    const w = u * TAU; // lewa ląduje w u = 0: ciężar siada zaraz po kontakcie, potem wspina się na nogę podporową
    const thud = (ph) => { ph = ((ph % .5) + .5) % .5; return ph < .09 ? S(ph / .09 * Math.PI / 2) : Math.exp(-(ph - .09) * 9) ; };
    p.py = -8 - 20 * thud(u) + 7 * S(2 * (w - 1.1)); p.px = -17 * S(w + .15); p.tz = .062 * S(w + .15); p.ty = .15 * C(w); p.tx = .11 + .045 * thud(u - .03);
    p.h = .07 * thud(u - .07) - .03; p.hz = -.05 * S(w + .15); p.k = .045 * thud(u - .09) - .02;
    p.aL = [.34 * C(w - .35), -.05 - .05 * thud(u - .06), -.2 + .16 * C(w - 1)]; p.aR = [-.34 * C(w - .35), .05 + .05 * thud(u - .06), -.2 - .16 * C(w - 1)];
    p.wL = u * TAU / 6 * 2; p.wR = -u * TAU / 6 * 2; p.fire = .85 + .4 * thud(u - .04); p.n = .5 * thud(u - .05);
  }
  if (name === 'attack') { // 0–7 zamach (para rośnie), 8 uderzenie oboma kołami, dalej powrót
    const k = (...v) => key(i, v.map((x, j) => [[0, 4, 6, 8, 9.2, 11, 13.8][j], x]));
    p.tx = k(.05, -.2, -.26, .48, .5, .4, .06); p.py = k(-4, -10, 2, -58, -62, -42, -6); p.pz = k(0, -16, -20, 38, 40, 28, 0); p.ty = k(0, .2, .26, -.34, -.32, -.2, 0);
    p.aL = [k(0, -1.7, -2.05, -.5, -.42, -.38, 0), k(0, -.12, -.16, -.2, -.18, -.1, 0), k(0, -.5, -.5, -.05, 0, -.1, 0)]; p.aR = [k(0, -1.5, -1.9, -.62, -.5, -.42, 0), k(0, .1, .14, -.22, -.22, -.14, 0), k(0, -.5, -.5, -.05, 0, -.1, 0)];
    p.h = k(0, -.12, -.14, .12, .14, .1, 0); p.k = k(0, -.03, -.05, .07, .05, .02, 0); p.fire = k(1, 1.25, 1.45, 1.9, 1.55, 1.2, 1); p.heat = k(0, .12, .25, .3, .2, .08, 0); p.n = k(0, 1.2, 1.7, 1.9, 1.2, .5, 0);
    p.wL = k(0, 1.2, 1.9, 2.1, 2.1, 2.1, 2.094); p.wR = -p.wL; p.fL = [-118, 0, k(34, 34, 40, 84, 84, 80, 34), 0]; p.fL[1] = i === 7 ? 28 : 0;
  }
  if (name === 'hit') { const k = [1, .8, .4, .12][i]; p.tx = .04 - .2 * k; p.tz = -.07 * k; p.ty = .22 * k; p.pz = -26 * k; p.py = -14 * k; p.h = -.18 * k; p.aL = [-.35 * k, -.24 * k, -.25 * k]; p.aR = [-.3 * k, .24 * k, -.25 * k]; p.fire = 1 + .7 * k; p.n = 1.6 * k; p.k = -.06 * k; }
  if (name === 'die') { // zawał kotła: kolana puszczają, runięcie na brzuch, żar gaśnie
    const k = (...v) => key(i, v.map((x, j) => [[0, 2, 4, 6, 7, 9, 13][j], x]));
    p.tx = k(-.12, -.2, .1, .5, .62, .58, .6); p.py = k(-6, -34, -92, -150, -176, -168, -176); p.pz = k(-8, -20, 10, 52, 60, 58, 58); p.tz = k(-.03, -.1, .02, .1, .13, .12, .13); p.ty = k(.1, .16, .05, -.06, -.1, -.1, -.1);
    p.h = k(-.1, -.3, 0, .2, .32, .25, .3); p.hz = k(0, .1, .05, .12, .2, .2, .2); p.k = k(0, .05, .1, .1, .24, .3, .32);
    p.aL = [k(-.2, -.9, -.5, -.7, -.42, -.45, -.42), k(-.1, -.4, -.3, -.35, -.42, -.42, -.42), k(0, -.5, -.3, -.3, .05, .05, .05)]; p.aR = [k(-.2, -.8, -.5, -.7, -.42, -.45, -.42), k(.1, .4, .3, .35, .42, .42, .42), k(0, -.5, -.3, -.3, .05, .05, .05)];
    p.fire = k(1.4, 1.9, 1.7, 1.5, 1.6, .7, .1); p.heat = k(.1, .5, .55, .5, .4, .2, 0); p.cold = k(0, 0, 0, 0, .1, .4, .8); p.n = k(1, 2, 2, 1, -1, -1.5, -1.5); p.fL[2] = k(34, 34, 20, 0, 0, 0, 0); p.fR[2] = k(-30, -30, -40, -60, -60, -60, -60);
    p.wL = i * .1; p.wR = -i * .1;
  }
  if (name === 'charge') { // zapowiedź pary: przysiada, zbiera ciśnienie, dociąga koła do brzucha; drży, żar rośnie
    const s = S(u * TAU), q = S(u * TAU * 2); p.py = -30 + 4 * s; p.pz = -6; p.tx = .2 + .015 * s; p.tz = .012 * q; p.h = .1 + .02 * q; p.k = .03 * q; p.b = 1.02 + .018 * s;
    p.aL = [-.42 + .02 * q, .2, -.5 + .03 * s]; p.aR = [-.42 - .02 * q, -.2, -.5 - .03 * s]; p.wL = u * TAU / 6; p.wR = -p.wL; p.fire = 1.35 + .3 * s; p.heat = .16 + .08 * s; p.n = 1.5 + .25 * q; p.fL = [-140, 0, 40, 0]; p.fR = [138, 0, -34, 0];
  }
  if (name === 'vent') { // 0–3 otwarcie, 4–11 pętla z otwartym rusztem, 12–13 zamknięcie
    const o = [.12, .55, 1.06, .97][i] ?? (i < 12 ? 1 : [.5, .12][i - 12]), v = (i - 4) / 8 * TAU, s = i > 3 && i < 12 ? S(v) : 0, q = i > 3 && i < 12 ? S(2 * v) : 0;
    p.door = o; p.py = -30 + 20 * o + 3 * s; p.pz = -14 * o; p.tx = .2 - .4 * o + .015 * s; p.tz = .01 * q; p.h = .1 - .3 * o + .02 * q; p.k = -.04 * o + .012 * q; p.b = 1.02 + .02 * o + .008 * s;
    p.aL = [-.42 + .72 * o + .03 * s, .2 - .62 * o, -.5 + .3 * o]; p.aR = [-.42 + .72 * o - .03 * s, -.2 + .62 * o, -.5 + .3 * o]; p.wL = TAU / 6 * (i / 8); p.wR = -p.wL; p.fire = 1.4 + .2 * o + .12 * s; p.heat = .14 + .02 * o; p.n = 1.6 - 1.2 * o + .2 * q; p.fL = [-140, 0, 40, 0]; p.fR = [138, 0, -34, 0];
  }
  return p;
}
const armBase = {};
function apply(name, i) {
  const p = pose(name, i); root.rotation.y = YAW; const fwd = V(S(0), 0, 1);
  pelvis.position.set(p.px, 245 + p.py, p.pz); torso.rotation.set(p.tx, p.ty, p.tz); torso.scale.setScalar(p.b); head.rotation.set(p.h, 0, p.hz); stack.rotation.set(p.k, 0, -p.k * .8); needle.rotation.z = -p.n;
  const o = p.door || 0; door.rotation.y = -2.25 * o; coal.scale.set(1 + .08 * o, 1 + .08 * o, 1 - .1 * o);
  for (const s of ['L', 'R']) { const a = p[`a${s}`]; A[s].up.rotation.set(a[0], 0, a[1]); A[s].fo.rotation.set(a[2], 0, 0); A[s].hub.quaternion.setFromAxisAngle(A[s].ax, p[`w${s}`]); }
  scene.updateMatrixWorld(true); legTo('L', V(p.fL[0], p.fL[1], p.fL[2]), p.fL[3]); legTo('R', V(p.fR[0], p.fR[1], p.fR[2]), p.fR[3]); scene.updateMatrixWorld(true);
  U.fire.value = p.fire; U.heat.value = p.heat; U.cold.value = p.cold; const ph = i / COUNT[name] * TAU; U.t.value = .16 * S(ph);
  U.core.value = torso.localToWorld(V(0, 135, 210));
}
const cam = new THREE.OrthographicCamera(-W / 2 - SHIFT, W / 2 - SHIFT, H - GROUND, -GROUND, 1, 3000); cam.position.set(0, 0, 1000);
{ const e = .1; cam.position.set(0, 1000 * S(e), 1000 * C(e)); cam.lookAt(0, 0, 0); }
const ren = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true }); ren.setSize(W, H); ren.outputColorSpace = THREE.LinearSRGBColorSpace; ren.setClearColor(0, 0); document.body.appendChild(ren.domElement);
const at = (o) => { const v = o.getWorldPosition(V(0, 0, 0)).project(cam); return [(v.x + 1) / 2 * W, (1 - v.y) / 2 * H]; };
const grate = new THREE.Object3D(); grate.position.set(0, 135, 200); torso.add(grate);
export function render(name, i) {
  apply(name, i); const out = {};
  for (const [k, m] of [['lit', 0], ['glow', 1], ['depth', 2]]) { U.mode.value = m; ren.render(scene, cam); out[k] = ren.domElement.toDataURL(); }
  out.meta = { mouth: at(mouth), grate: at(grate), wheelL: at(A.L.hub), wheelR: at(A.R.hub), footL: at(G.L.bo), footR: at(G.R.bo) }; return out;
}
