// Pomieszczenie „LOCH” (bg3d_a): geometria z geo.json + rekwizyty; każda grupa świateł renderowana osobno (relighting w paint.py).
import * as T from 'three';
import { mergeGeometries } from 'three/addons/utils/BufferGeometryUtils.js';
const G = await (await fetch('/geo.json')).json();
const ss = +new URLSearchParams(location.search).get('ss') || 1, PW = 1548, PH = 1080;
let seed = 11; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647, R = (a, b) => a + (b - a) * rnd();
const X = (px) => (px - G.CX) / G.S, V = (...a) => new T.Vector3(...a);

// ---------- materiały: faktura z szumu w przestrzeni świata (bez tekstur, bez plastiku) ----------
const NOISE = `
float h3(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);
 return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fb(vec3 p){return n3(p)*.5+n3(p*2.1+3.)*.27+n3(p*4.3+7.)*.15+n3(p*8.7)*.08;}
varying vec3 vW;`;
function mat(o, f = 2.2, bump = .5, tone = .5) {
  const m = new T.MeshStandardMaterial({ vertexColors: true, roughness: .92, metalness: 0, ...o });
  m.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vW;')
      .replace('#include <project_vertex>', '#include <project_vertex>\nvW=(modelMatrix*vec4(transformed,1.)).xyz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n' + NOISE)
      .replace('#include <color_fragment>', `#include <color_fragment>\ndiffuseColor.rgb*=mix(${(1 - tone).toFixed(3)},${(1 + tone).toFixed(3)},fb(vW*${f.toFixed(2)}));`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>\n{vec3 q=vW*${(f * 2).toFixed(2)};float e=.12,b=fb(q);
        vec3 g=vec3(fb(q+vec3(e,0,0))-b,fb(q+vec3(0,e,0))-b,fb(q+vec3(0,0,e))-b)/e; normal=normalize(normal-(viewMatrix*vec4(g,0.)).xyz*${bump.toFixed(2)});}`);
  };
  return m;
}
const M = {
  wall: mat({ roughness: .95 }, 2.6, .55, .5), floor: mat({ roughness: .8 }, 1.7, .35, .35), dark: mat({ roughness: 1 }, 2, .2, .3),
  iron: mat({ roughness: .55, metalness: .35 }, 5, .4, .45), cloth: mat({ roughness: 1, side: T.DoubleSide }, 3, .25, .35),
  wax: mat({ roughness: .7 }, 4, .2, .2), flame: new T.MeshBasicMaterial({ vertexColors: true }), puddle: new T.MeshStandardMaterial({ vertexColors: true, roughness: 1, metalness: 0 }),
};
const C = { stone: 0x5d5a6a, trim: 0x6d6978, floor: 0x55525f, grout: 0x17161d, iron: 0x3c3a45, brass: 0x6a4a34, cloth: 0x7a1c33, cross: 0xa07a74, wax: 0xb23a34, wood: 0x4a3638, water: 0x0b0b12 };
const bins = {}; let nid = 1;
function add(kind, g, color, { v = 1, id, m } = {}) {
  if (m) g.applyMatrix4(m); if (g.index) g = g.toNonIndexed();
  const n = g.attributes.position.count, c = new T.Color(color).multiplyScalar(v), col = new Float32Array(n * 3), ic = new Float32Array(n * 3);
  const k = id ?? nid++, q = [(k * 97 % 251) / 255, (k * 57 % 241) / 255, (k * 151 % 239) / 255];
  for (let i = 0; i < n; i++) { col.set([c.r, c.g, c.b], i * 3); ic.set(q, i * 3); }
  const o = new T.BufferGeometry(); o.setAttribute('position', g.attributes.position); o.setAttribute('normal', g.attributes.normal);
  o.setAttribute('color', new T.BufferAttribute(col, 3)); o.setAttribute('idc', new T.BufferAttribute(ic, 3)); (bins[kind] ??= []).push(o); return k;
}
const mx = (x, y, z, rx = 0, ry = 0, rz = 0, s = 1) => new T.Matrix4().compose(V(x, y, z), new T.Quaternion().setFromEuler(new T.Euler(rx, ry, rz)), typeof s === 'number' ? V(s, s, s) : V(...s));
const shape = (p) => new T.Shape(p.map(([a, b]) => new T.Vector2(a, b)));
const stone = (p, d, b = .03) => new T.ExtrudeGeometry(shape(p), { depth: d, bevelEnabled: true, bevelThickness: b, bevelSize: b * .7, bevelOffset: -b * .7, bevelSegments: 2, curveSegments: 1 });
const box = (w, h, d) => new T.BoxGeometry(w, h, d);
const slab = (w, h, d, b = .03) => { const g = stone([[-w / 2, -h / 2], [w / 2, -h / 2], [w / 2, h / 2], [-w / 2, h / 2]], d - 2 * b, b); g.translate(0, 0, -d / 2 + b); return g; };

// ---------- ściana ----------
for (const p of G.wall) add('wall', stone(p, .1), C.stone, { v: R(.62, 1.05), m: mx(0, 0, -.13 + R(-.03, .035)) });
{ // zaprawa z otworami
  const s = shape([[-13, -1], [13, -1], [13, 4.8], [-13, 4.8]]);
  for (const a of G.arches) s.holes.push(new T.Path(a.hole.map(([x, y]) => new T.Vector2(x + a.x, y))));
  add('dark', new T.ExtrudeGeometry(s, { depth: .1, bevelEnabled: false }), C.grout, { m: mx(0, 0, -.2) });
}
for (const a of G.arches) {
  const deep = a.kind === 'niche' || a.kind === 'blind' ? .55 : .8;
  for (const p of a.outer) add('wall', stone(p, .16, .035), C.trim, { v: R(.75, 1.1), m: mx(a.x, 0, -.02) });
  for (const p of a.inner) add('wall', stone(p, deep, .03), C.stone, { v: R(.7, 1), m: mx(a.x, 0, -deep - .06) });
  const w = a.w, top = a.s + a.w * 1.3;
  if (a.kind === 'niche' || a.kind === 'blind') {
    for (let y = a.y0; y < top; y += .34) for (let x = -w - .3; x < w + .3; x += .5) add('wall', slab(.49, .33, .1), C.stone, { v: R(.55, .85), m: mx(a.x + x + (Math.round(y / .34) % 2) * .22, y + .17, -deep - .1) });
    if (a.y0 > .3) { // parapet + cokół
      add('wall', slab(w * 2 + .5, .13, .75), C.trim, { v: 1.05, m: mx(a.x, a.y0, -.15) });
      for (let i = 0; i < 3; i++) add('wall', slab(w * .62, .4, .3), C.stone, { v: R(.7, .95), m: mx(a.x + (i - 1) * w * .64, .22, .02) });
    } else add('wall', slab(w * 2 + .4, .2, .6), C.trim, { m: mx(a.x, .06, -.1) });
  }
  if (a.kind === 'stairs') {
    const n = 15, run = .27, rise = .165; let z = -.05;
    for (let i = 0; i < n; i++, z -= run) {
      const hw = w * (1 - i * .026); let x = -hw;
      while (x < hw - .05) { const l = Math.min(R(.4, .75), hw - x); add('wall', slab(l - .015, rise, run + .06, .022), C.trim, { v: R(.85, 1.15), m: mx(a.x + x + l / 2, rise * (i + .5) + R(-.008, .008), z - run / 2, 0, R(-.02, .02)) }); x += l; }
    }
    for (const s of [-1, 1]) for (let i = 0; i < 8; i++) for (let j = 0; j < 12; j++)
      add('wall', slab(.2, .33, .62), C.stone, { v: R(.6, 1), m: mx(a.x + s * (w * (1 - i * .055) + .06), j * .34 + .1, -.6 - i * .62) });
  } else if (a.kind === 'passage' || a.kind === 'gate') {
    for (const s of [-1, 1]) for (let i = 0; i < 7; i++) for (let j = 0; j < 11; j++)
      add('wall', slab(.2, .33, .7), C.stone, { v: R(.6, 1), m: mx(a.x + s * (w + .05), j * .34 + .15, -.8 - i * .72) });
    for (let j = 0; j < 12; j++) for (let i = 0; i < 4; i++) add('wall', slab(.5, .33, .1), C.stone, { v: R(.5, .8), m: mx(a.x - .75 + i * .5, j * .34 + .15, -5.4) });
    if (a.kind === 'gate') {
      const b = new T.CylinderGeometry(.032, .032, 3.4, 8), id = nid++;
      for (let i = -3; i <= 3; i++) { add('iron', b.clone(), C.iron, { id, m: mx(a.x + i * .2, 1.7, -.42) }); add('iron', new T.ConeGeometry(.05, .14, 6), C.iron, { id, m: mx(a.x + i * .2, .06, -.42, Math.PI) }); }
      for (const y of [.45, 1.1, 1.75, 2.4]) { add('iron', box(1.4, .07, .05), C.iron, { id, m: mx(a.x, y, -.4) }); for (let i = -3; i <= 3; i++) add('iron', new T.SphereGeometry(.035, 6, 5), C.iron, { id, v: 1.5, m: mx(a.x + i * .2, y, -.36) }); }
      add('iron', slab(.26, .3, .1), C.iron, { v: 1.6, m: mx(a.x + .3, 1.28, -.35) });
    }
  }
}
// ---------- filary ----------
for (const x of G.columns) {
  const z = .2; let y = .42;
  add('wall', slab(.74, .26, .7, .04), C.trim, { v: R(.8, 1), m: mx(x, .13, z) }); add('wall', slab(.6, .14, .58, .05), C.trim, { m: mx(x, .32, z) });
  add('wall', new T.TorusGeometry(.23, .055, 8, 20), C.trim, { m: mx(x, .43, z, Math.PI / 2) });
  while (y < 2.95) { const h = Math.min(R(.45, .75), 2.98 - y); add('wall', new T.CylinderGeometry(.2 + R(-.008, .008), .205, h - .02, 14, 1), C.trim, { v: R(.75, 1.08), m: mx(x + R(-.006, .006), y + h / 2, z) }); y += h; }
  add('wall', new T.TorusGeometry(.21, .04, 8, 20), C.trim, { m: mx(x, 2.93, z, Math.PI / 2) }); add('wall', new T.CylinderGeometry(.33, .2, .2, 14), C.trim, { v: .95, m: mx(x, 3.05, z) });
  add('wall', slab(.76, .13, .66, .04), C.trim, { v: 1.08, m: mx(x, 3.21, z) }); add('wall', slab(.5, 1.2, .34, .05), C.stone, { v: .85, m: mx(x, 3.88, .1) });
}
// ---------- posadzka ----------
{ const g = new T.PlaneGeometry(26, 24); g.rotateX(-Math.PI / 2); add('dark', g, C.grout, { m: mx(0, -.075, 6) }); }
for (const f of G.floor) {
  const g = stone(f.p.map(([x, z]) => [x - f.c[0], -(z - f.c[1])]), .1, .035); g.rotateX(-Math.PI / 2);
  add('floor', g, C.floor, { v: f.v, m: mx(f.c[0], -.13 + f.h, f.c[1], f.t[0], 0, f.t[1]) });
}
for (const p of G.puddles) { const g = new T.ShapeGeometry(shape(p.map(([x, z]) => [x, -z]))); g.rotateX(-Math.PI / 2); add('puddle', g, C.water, { m: mx(0, .012, 0) }); }
{ // kratka odpływowa
  const [x, z, w, d] = G.grate, id = nid++;
  add('dark', box(w * 2, .02, d * 2), 0x050508, { m: mx(x, -.12, z) });
  for (const s of [-1, 1]) { add('iron', box(w * 2 + .16, .08, .09), C.iron, { id, v: 1.3, m: mx(x, .01, z + s * d) }); add('iron', box(.09, .08, d * 2), C.iron, { id, v: 1.3, m: mx(x + s * w, .01, z) }); }
  for (let i = -6; i <= 6; i++) add('iron', box(.055, .06, d * 2), C.iron, { id, v: 1.2, m: mx(x + i * w / 7, 0, z) });
  add('iron', box(w * 2, .05, .05), C.iron, { id, v: 1.2, m: mx(x, .015, z) });
}
// ---------- rury, łańcuchy, rekwizyty ----------
function pipe(P, r, color = C.iron, fl = 1.7) {
  const id = nid++, c = new T.CurvePath();
  for (let i = 1; i < P.length; i++) {
    const a = P[i - 1].clone(), b = P[i].clone(), d = b.clone().sub(a).normalize(), cut = r * 2.2;
    if (i > 1) a.addScaledVector(d, cut); if (i < P.length - 1) b.addScaledVector(d, -cut); c.add(new T.LineCurve3(a, b));
    if (i < P.length - 1) c.add(new T.QuadraticBezierCurve3(b, P[i], P[i].clone().addScaledVector(P[i + 1].clone().sub(P[i]).normalize(), cut)));
    for (let t = .7; t < a.distanceTo(b); t += 1.9) { const m = new T.Matrix4().compose(a.clone().addScaledVector(d, t), new T.Quaternion().setFromUnitVectors(V(0, 1, 0), d), V(1, 1, 1)); add('iron', new T.CylinderGeometry(r * fl, r * fl, .07, 14), color, { v: 1.3, m }); }
  }
  add('iron', new T.TubeGeometry(c, 160, r, 12), color, { id });
}
pipe([V(-11, 3.74, .5), V(X(505), 3.74, .5), V(X(505), 3.5, .5), V(X(1130), 3.5, .5), V(X(1130), 3.8, .5), V(11, 3.8, .5)], .085);
pipe([V(-11, 3.98, .42), V(11, 3.98, .42)], .05, C.brass);
pipe([V(X(548), 3.5, .5), V(X(548), .2, .22)], .05, C.brass);
function wheel(x, y, z, r) { const id = nid++; add('iron', new T.TorusGeometry(r, r * .16, 8, 24), 0x7c2430, { id, m: mx(x, y, z) }); for (let i = 0; i < 3; i++) add('iron', box(r * 2, r * .16, r * .16), 0x7c2430, { id, m: mx(x, y, z, 0, 0, i * Math.PI / 3) }); add('iron', new T.SphereGeometry(r * .28, 8, 6), C.iron, { id, v: 1.4, m: mx(x, y, z + .02) }); }
wheel(X(548), 1.72, .55, .16); add('iron', new T.CylinderGeometry(.1, .1, .22, 12), C.brass, { m: mx(X(548), 1.72, .36) });
function chain(P, s = .055) { // ogniwa wzdłuż krzywej
  const c = new T.CatmullRomCurve3(P), n = Math.round(c.getLength() / (s * 2.3)), id = nid++;
  for (let i = 0; i <= n; i++) { const p = c.getPointAt(i / n), t = c.getTangentAt(i / n), q = new T.Quaternion().setFromUnitVectors(V(0, 1, 0), t).multiply(new T.Quaternion().setFromAxisAngle(V(0, 1, 0), i % 2 ? 1.35 : .1));
    add('iron', new T.TorusGeometry(s, s * .3, 6, 10), C.iron, { id, v: 1.35, m: new T.Matrix4().compose(p, q, V(.8, 1.5, 1)) }); }
}
chain([V(X(430), 3.7, .6), V(X(434), 2.8, .6), V(X(431), 1.75, .6)]); { const id = nid++; add('iron', new T.TorusGeometry(.13, .03, 8, 18), C.iron, { id, v: 1.4, m: mx(X(431), 1.55, .6) }); }
chain([V(X(300), 3.7, .55), V(X(304), 3.1, .55), V(X(300), 2.55, .55)]); add('iron', new T.TorusGeometry(.1, .03, 8, 14, 4.4), C.iron, { v: 1.4, m: mx(X(300), 2.4, .55, 0, 0, 2.4) });
chain([V(X(1140), 3.75, .6), V(X(1141), 2.6, .6), V(X(1139), 1.4, .6)]);
function banner(x, w = .3, top = 3.32, len = 1.75) {
  const g = new T.PlaneGeometry(w * 2, 1, 14, 24), p = g.attributes.position;
  for (let i = 0; i < p.count; i++) { const u = p.getX(i) / w, v = .5 - p.getY(i), tip = len * (.78 + .22 * (1 - Math.abs(u))); p.setXYZ(i, u * w * (1 - .05 * v), top - v * tip, .2 + .05 * Math.sin(u * 5 + v * 3) * (.3 + v) + .02 * Math.sin(v * 9)); }
  g.computeVertexNormals(); const id = add('cloth', g, C.cloth);
  for (const [a, b, dy] of [[.075, .46, .0], [.31, .075, .07]]) { const q = new T.PlaneGeometry(a, b, 6, 8), r = q.attributes.position; for (let i = 0; i < r.count; i++) { const X0 = r.getX(i), Y0 = r.getY(i) + dy, u = X0 / w, v = (.62 - Y0) / len; r.setXYZ(i, X0, top - .62 + Y0, .275 + .05 * Math.sin(u * 5 + v * 3) * (.3 + v) + .02 * Math.sin(v * 9)); } q.computeVertexNormals(); add('cloth', q, C.cross, { v: 1.1 }); }
  add('iron', new T.CylinderGeometry(.035, .035, w * 2 + .24, 8), C.iron, { v: 1.4, m: mx(x, top + .02, .24, 0, 0, Math.PI / 2) });
  for (const s of [-1, 1]) add('iron', new T.SphereGeometry(.055, 8, 6), C.brass, { m: mx(x + s * (w + .14), top + .02, .24) });
  const k = bins.cloth.length; for (const o of bins.cloth.slice(k - 3)) o.translate(x, 0, 0); return id;
}
G.banners.forEach((x) => banner(x));
const flames = [];
function candle(x, y, z, h, r = .055, light = 0) {
  add('wax', new T.CylinderGeometry(r * .92, r, h, 12), C.wax, { v: R(.85, 1.1), m: mx(x, y + h / 2, z) }); add('wax', new T.CylinderGeometry(r * 1.5, r * 1.8, .03, 12), C.wax, { v: .8, m: mx(x, y + .015, z) });
  for (let i = 0; i < 3; i++) add('wax', new T.CapsuleGeometry(r * .22, h * R(.2, .5), 3, 6), C.wax, { v: 1.15, m: mx(x + Math.cos(i * 1.9 + .6) * r * .9, y + h * .75, z + Math.sin(i * 1.9 + .6) * r * .9) });
  add('flame', new T.SphereGeometry(r * .62, 10, 10), 0xff4a30, { m: mx(x, y + h + r * 1.2, z, 0, 0, 0, [1, 2.1, 1]) }); add('flame', new T.SphereGeometry(r * .32, 8, 8), 0xffa070, { m: mx(x, y + h + r * .95, z + r * .5, 0, 0, 0, [1, 1.8, 1]) });
  if (light) flames.push([x, y + h + .16, z + .1, light]);
}
for (const [px, w] of [[688, .6], [1392, .5]]) { const x = X(px), y = .59; candle(x - .1, y, -.15, .46, .075, 5.5); candle(x + .16, y, -.02, .3, .07); candle(x - .33, y, -.05, .2, .06); if (w > .55) candle(x + .38, y, -.2, .38, .06); }
{ // kandelabr
  const x = X(1250), z = .75, id = nid++; const cyl = (a, b, h, y) => add('iron', new T.CylinderGeometry(a, b, h, 12), C.iron, { id, v: 1.25, m: mx(x, y, z) });
  cyl(.03, .04, 1.55, .9); cyl(.06, .28, .1, .1); cyl(.09, .05, .1, 1.62); cyl(.055, .055, .08, .8);
  for (let i = 0; i < 3; i++) add('iron', new T.CapsuleGeometry(.03, .2, 3, 6), C.iron, { id, v: 1.2, m: mx(x + Math.cos(i * 2.1 + .5) * .24, .06, z + Math.sin(i * 2.1 + .5) * .24) });
  for (const [dx, y, h] of [[-.42, 1.92, .3], [-.21, 1.98, .36], [0, 2.06, .46], [.21, 1.98, .34], [.42, 1.92, .27]]) {
    if (dx) add('iron', new T.TubeGeometry(new T.QuadraticBezierCurve3(V(x, 1.62, z), V(x + dx * 1.1, 1.55, z), V(x + dx, y, z)), 14, .028, 8), C.iron, { id, v: 1.25 }); else cyl(.03, .03, .45, 1.83);
    add('iron', new T.CylinderGeometry(.095, .05, .05, 12), C.iron, { id, v: 1.4, m: mx(x + dx, y, z) }); candle(x + dx, y + .02, z, h, .05, dx === 0 ? 9 : 0);
  }
}
function barrel(x, z, s = 1, lay = 0) {
  const P = []; for (let i = 0; i <= 10; i++) { const t = i / 10; P.push(new T.Vector2(.27 + .07 * Math.sin(t * Math.PI), t * .82)); }
  const b = mx(x, lay ? .33 * s : 0, z, lay ? Math.PI / 2 : 0, 0, lay, s), id = nid++;
  add('wax', new T.LatheGeometry(P, 18), C.wood, { id, m: b }); add('wax', new T.CylinderGeometry(.26, .26, .02, 18), C.wood, { v: .8, m: b.clone().multiply(mx(0, .8, 0)) });
  for (const t of [.12, .3, .7, .88]) add('iron', new T.TorusGeometry(.275 + .07 * Math.sin(t * Math.PI), .02, 6, 20), C.iron, { v: 1.3, m: b.clone().multiply(mx(0, t * .82, 0, Math.PI / 2)) });
}
barrel(X(490), .62, 1.02); barrel(X(446), 1.0, .85); barrel(X(1092), .6, .95);
function crate(x, z, s, r) { const b = mx(x, s / 2, z, 0, r); add('wax', slab(s, s, s, .02), C.wood, { v: .8, m: b }); for (const y of [-1, 1]) for (const k of [0, 1]) add('wax', slab(s * 1.05, s * .16, s * 1.05, .02), C.wood, { v: 1.1, m: b.clone().multiply(mx(0, y * s * .42, 0)) }); }
crate(X(1048), .75, .5, .2);

// ---------- scena ----------
const root = new T.Group(), scene = new T.Scene(); scene.background = new T.Color(0x020204); scene.add(root);
const meshes = {}; for (const [k, l] of Object.entries(bins)) { const m = new T.Mesh(mergeGeometries(l), M[k]); m.castShadow = k !== 'flame' && k !== 'puddle' && k !== 'wax'; m.receiveShadow = k !== 'flame'; root.add(m); meshes[k] = m; }
const L = { amb: [], green: [], red: [] };
const spot = (grp, c, i, p, t, ang, pen, sz = 2048, decay = 0) => { const s = new T.SpotLight(c, i, 0, ang, pen, decay); s.position.set(...p); s.target.position.set(...t); s.castShadow = true; s.shadow.mapSize.set(sz, sz); s.shadow.bias = -.0006; s.shadow.normalBias = .02; s.shadow.radius = 5; s.shadow.camera.near = .3; s.shadow.camera.far = 40; root.add(s, s.target); L[grp].push(s); return s; };
const point = (grp, c, i, p, d = 2, sh = true) => { const s = new T.PointLight(c, i, 0, d); s.position.set(...p); s.castShadow = sh; s.shadow.mapSize.set(1024, 1024); s.shadow.bias = -.004; s.shadow.normalBias = .03; s.shadow.radius = 6; s.shadow.camera.near = .08; root.add(s); L[grp].push(s); };
{ const h = new T.HemisphereLight(0xaaa4d0, 0x2a2436, 1.1); root.add(h); L.amb.push(h); }
spot('amb', 0xb4b0dc, 1.7, [-9, 13, 13], [1, 0, 2], .75, .6);
for (const px of [322, 911]) point('amb', 0x8f95c8, 16, [X(px), 2.5, -3.4], 1.5);
const sx = X(137);
for (const [i, j] of [[-.3, 0], [.3, .1], [0, .35], [0, -.3], [-.15, .2], [.18, -.15]]) spot('green', 0x7fd08a, 1.1, [sx - .55 + i, 4.6 + j, -4.2], [sx + 1.6 + i, 0, 3], .7, .9, 1024); point('green', 0x74c884, 3.2, [sx, 3.0, -2.2], 1.4); point('green', 0x6fc080, 7, [sx + .1, 2.1, 1.5], 1.6); point('green', 0x6fc080, 2.2, [sx + 2.6, .9, 2.4], 1.3, false);
for (const [x, y, z, i] of flames) { point('red', 0xff3a30, i, [x, y, z], 2.2); point('red', 0xff3a34, i * .55, [x, y + .1, z + 1.0], 2.3); };
const cam = new T.PerspectiveCamera(); { // obiektyw przesunięty: piony zostają pionowe, ściana od frontu, podłoga z góry
  const D = 44, H = 18.3, f = G.S * D, n = 20, k = n / f, hy = 330 - H * G.S; cam.position.set(0, H, D);
  cam.updateMatrixWorld(); cam.projectionMatrix.makePerspective(-G.CX * k, (PW - G.CX) * k, hy * k, (hy - PH) * k, n, 70); cam.projectionMatrixInverse.copy(cam.projectionMatrix).invert(); }
const ren = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true }); ren.setPixelRatio(1); ren.setSize(PW * ss, PH * ss); ren.shadowMap.enabled = true; ren.shadowMap.type = T.PCFShadowMap; document.body.append(ren.domElement);
const flat = (frag) => new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'attribute vec3 idc;varying vec3 vI;varying vec3 vP;varying vec3 vN;void main(){vI=idc;vP=(modelMatrix*vec4(position,1.)).xyz;vN=normal;gl_Position=projectionMatrix*viewMatrix*vec4(vP,1.);}', fragmentShader: `varying vec3 vI;varying vec3 vP;varying vec3 vN;void main(){${frag}}` });
const aux = { id: flat('gl_FragColor=vec4(vI,1.);'), normal: flat('gl_FragColor=vec4(normalize(vN)*.5+.5,1.);'), // z świata -6..18 w dwóch bajtach, wysokość 0..5 w trzecim
  depth: flat('float d=clamp((vP.z+6.)/24.,0.,.9999)*255.;gl_FragColor=vec4(floor(d)/255.,fract(d),clamp(vP.y/5.,0.,1.),1.);') };
window.api = { render(k) {
  for (const g in L) for (const l of L[g]) l.visible = k === 'mirror' || g === k;
  scene.overrideMaterial = aux[k] ?? null; const mir = k === 'mirror'; root.scale.y = mir ? -1 : 1; meshes.floor.visible = meshes.puddle.visible = !mir; meshes.dark.visible = !mir || true;
  if (mir) meshes.dark.visible = false; else meshes.dark.visible = true;
  ren.render(scene, cam); return ren.domElement.toDataURL('image/png'); } };
window.ready = true;
