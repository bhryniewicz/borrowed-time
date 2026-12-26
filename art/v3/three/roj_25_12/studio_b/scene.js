// Plansza studia „studio_b": szyld nad drzwiami lochu, świeca na półce klucza łuku. 1 jednostka = 100 px w płaszczyźnie z=0.
// Każde światło to osobny render (relighting i malowanie w paint.py). Znak studia (m_*) – ta sama sceneria świateł, osobna bryła.
import * as T from 'three';
const ss = +new URLSearchParams(location.search).get('ss') || 1;
let seed = 23; const rnd = () => (seed = (seed * 16807) % 2147483647) / 2147483647, R = (a, b) => a + (b - a) * rnd();
const NOISE = `
float h3(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);
 return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
 mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fb(vec3 p){return n3(p)*.5+n3(p*2.1+3.)*.27+n3(p*4.3+7.)*.15+n3(p*8.7)*.08;}
varying vec3 vW;`;
function mat(o, f, bump, tone, st = [1, 1, 1]) {
  const m = new T.MeshStandardMaterial({ roughness: .92, metalness: 0, side: T.DoubleSide, ...o });
  const S = `vec3(${st.map((v) => v.toFixed(2)).join(',')})`;
  m.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vW;')
      .replace('#include <project_vertex>', '#include <project_vertex>\nvW=(modelMatrix*vec4(transformed,1.)).xyz;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', '#include <common>\n' + NOISE)
      .replace('#include <color_fragment>', `#include <color_fragment>\ndiffuseColor.rgb*=mix(${(1 - tone).toFixed(3)},${(1 + tone).toFixed(3)},fb(vW*${S}*${f.toFixed(2)}+20.));`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>\n{vec3 q=vW*${S}*${(f * 2).toFixed(2)}+20.;float e=.12,b=fb(q);
        vec3 g=vec3(fb(q+vec3(e,0,0))-b,fb(q+vec3(0,e,0))-b,fb(q+vec3(0,0,e))-b)/e; normal=normalize(normal-(viewMatrix*vec4(g,0.)).xyz*${bump.toFixed(2)});}`);
  };
  return m;
}
const M = {
  wall: mat({ color: 0x5d5a66 }, 1.8, .3, .6), trim: mat({ color: 0x716d79 }, 1.8, .3, .5), dark: mat({ color: 0x0c0b10 }, 2, .1, .3),
  wood: mat({ color: 0x55403f }, 2.2, .3, .7, [.35, 2.6, 1]), door: mat({ color: 0x4a393b }, 2.4, .5, .7, [2.8, .3, 1]),
  iron: mat({ color: 0x55525f, roughness: .5, metalness: .35 }, 3, .3, .5), statue: mat({ color: 0x67646f }, 1.8, .2, .5),
  hole: new T.MeshBasicMaterial({ color: 0x020203, side: T.DoubleSide }), wax: mat({ color: 0xa8827f, roughness: .6 }, 3, .2, .25),
  cloth: mat({ color: 0x7a1c30 }, 2.5, .35, .5, [1.6, .3, 1]),
};
const main = new T.Scene(), mark = new T.Scene(); let cur = main, nid = 1, grp = 0;   // grp > 0: wspólny numer bryły (bez tuszu między częściami)
function add(g, m, x = 0, y = 0, z = 0, rx = 0, ry = 0, rz = 0) {
  const o = new T.Mesh(g, M[m]); o.position.set(x, y, z); o.rotation.set(rx, ry, rz); o.castShadow = o.receiveShadow = true;
  const k = grp || nid++; o.userData.id = new T.Color().setRGB((k * 97 % 251) / 255, (k * 57 % 241) / 255, (k * 151 % 239) / 255, T.LinearSRGBColorSpace); cur.add(o); return o;
}
// kamień: pudełko ze ściętymi, wyszczerbionymi krawędziami
function block(w, h, d, j = .05) {
  const s = new T.Shape(), c = () => R(.03, .11), a = w / 2, b = h / 2, q = () => R(-j, j) * .5;
  const p = [[-a + c(), -b + q()], [q() * 2, -b + q()], [a - c(), -b + q()], [a + q(), -b + c()], [a + q(), b - c()], [a - c(), b + q()], [q() * 2, b + q()], [-a + c(), b + q()], [-a + q(), b - c()], [-a + q(), -b + c()]];
  s.setFromPoints(p.map((v) => new T.Vector2(...v)));
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: .035, bevelThickness: .06, bevelSegments: 2 });
}
const shp = (pts) => new T.Shape(pts.map((v) => new T.Vector2(...v)));
const tube = (pts, r, n = 40) => new T.TubeGeometry(new T.CatmullRomCurve3(pts.map((p) => new T.Vector3(...p))), n, r, 10);
const cyl = (r0, r1, h, n = 20) => new T.CylinderGeometry(r0, r1, h, n);
function chain(x, y0, y1, z, s = .17) { let i = 0; for (let y = y0; y > y1; y -= s * 1.55, i++) { const g = new T.TorusGeometry(s * .62, s * .2, 8, 14); g.scale(.72, 1.25, 1); add(g, 'iron', x + R(-.01, .01), y, z, 0, i % 2 ? 1.45 : .12, R(-.05, .05)); } }

// ---------- łuk ostry: dwa okręgi ----------
const HW = 2.75, OFF = 1.0, RR = HW + OFF, SY = -5.85;                        // połowa szerokości, przesunięcie środków, promień, poziom oparcia
const inArch = (x, y, m = 0) => y > SY ? Math.hypot(Math.abs(x) + OFF, y - SY) < RR + m : Math.abs(x) < HW + m;
const NX = 7.45, NW = 1.35, NOFF = .8, NR = NW + NOFF, NY = 1.2;                 // nisze posągów
const inNiche = (x, y, m = 0) => { const u = Math.abs(Math.abs(x) - NX); return y > NY ? Math.hypot(u + NOFF, y - NY) < NR + m : u < NW + m; };
{ // mur
  let row = 0; for (let y = -6; y < 6.2; y += .74, row++) {
    let x = -11.5 + (row % 2) * .7; while (x < 11.5) {
      const w = R(1.05, 1.75), cx = x + w / 2, cy = y + .37, h = .68; x += w + .05;
      const t = (f) => { let n = 0; for (const [a, b] of [[-.42, -.4], [.42, -.4], [-.42, .4], [.42, .4], [0, 0]]) n += f(cx + a * w, cy + b * h, .3) ? 1 : 0; return n; };
      if (t(inArch) || t((x, y) => inNiche(x, y, .1))) { for (let i = 0; i < 4; i++) { const sx = cx + ((i + .5) / 4 - .5) * w, out = (f) => [-1, 0, 1].every((a) => [-1, 1].every((b) => !f(sx + a * w / 8, cy + b * h / 2, .12))); if (out(inArch) && out(inNiche)) add(block(w / 4 - .03, h, .5), 'wall', sx, cy, -1 + R(-.05, .07)); } continue; }
      add(block(w, h, .5), 'wall', cx, cy, -1 + R(-.05, .07), R(-.015, .015), R(-.02, .02), R(-.008, .008));
    }
  }
  const s = shp([[-13, -8], [13, -8], [13, 8], [-13, 8]]);                      // zaprawa z otworami
  const hole = (f) => { const p = new T.Path(); f.forEach((v, i) => (i ? p.lineTo(...v) : p.moveTo(...v))); s.holes.push(p); };
  const arc = (cx, hw, off, r, sy, m = 0) => { const p = [[cx - hw - m, -7.9]], a = Math.acos(off / (r + m)); for (let i = 0; i <= 20; i++) { const t = a * i / 20; p.push([cx + off - (r + m) * Math.cos(t), sy + (r + m) * Math.sin(t)]); } for (let i = 20; i >= 0; i--) { const t = a * i / 20; p.push([cx - off + (r + m) * Math.cos(t), sy + (r + m) * Math.sin(t)]); } p.push([cx + hw + m, -7.9]); return p; };
  hole(arc(0, HW, OFF, RR, SY)); for (const q of [-1, 1]) hole(arc(q * NX, NW, NOFF, NR, NY)); add(new T.ExtrudeGeometry(s, { depth: .3, bevelEnabled: false }), 'dark', 0, 0, -1);
  // klińce
  const vous = (cx, off, r, sy, th, n, d) => { const am = Math.acos(off / r); for (const q of [-1, 1]) for (let i = 0; i < n; i++) { const a0 = am * i / n - .0, da = am / n; const a = a0 + da / 2, rc = r + th / 2, w = rc * da - .04;
    add(block(w, th + R(-.03, .06), d), 'trim', cx + q * (rc * Math.cos(a) - off), sy + rc * Math.sin(a), -.95, 0, 0, q * (a - Math.PI / 2)); } };
  vous(0, OFF, RR, SY, .62, 7, .75); for (const q of [-1, 1]) { vous(q * NX, NOFF, NR, NY, .4, 5, .62); for (let y = NY - .4; y > -6.5; y -= .8) for (const e of [-1, 1]) add(block(.62, .74, .62), 'trim', q * NX + e * (NW + .3), y, -.95); }
}
{ // drzwi
  for (let i = -5; i <= 5; i++) add(new T.BoxGeometry(.5, 6, .2), 'door', i * .53, -5, -1.35 + R(-.03, .03));
  for (const y of [-3.05, -4.85]) { add(new T.BoxGeometry(6, .24, .1), 'iron', 0, y, -1.18); for (let x = -2.5; x < 2.6; x += .5) add(new T.SphereGeometry(.065, 10, 8), 'iron', x, y, -1.11); }
  add(new T.BoxGeometry(1.5, .95, .1), 'iron', 0, -3.95, -1.18); add(new T.BoxGeometry(1.2, .66, .14), 'hole', 0, -3.95, -1.17).userData.glow = 1;
  for (let i = -2; i <= 2; i++) add(cyl(.04, .04, .8, 8), 'iron', i * .24, -3.95, -1.02);
}
{ // półka na kluczu łuku, świeca, ogarki
  add(block(.95, .95, .7), 'trim', 0, -2.15, -.8); add(block(2.1, .2, 1.25, .03), 'trim', 0, -2.02, -.55); add(block(1.5, .2, 1.0, .03), 'trim', 0, -2.26, -.55);
  const candle = (x, z, r, h, lean) => { grp = nid++; const p = []; for (let i = 0; i <= 14; i++) { const t = i / 14; p.push(new T.Vector2(r * (1.12 - .12 * t + .05 * Math.sin(t * 9 + x * 5)), t * h)); } p.push(new T.Vector2(r * .82, h + .035), new T.Vector2(r * .55, h - .03), new T.Vector2(.001, h - .05));
    add(new T.LatheGeometry(p, 24), 'wax', x, -1.9, z, 0, 0, lean); const g = new T.SphereGeometry(1, 18, 10); g.scale(r * 1.75, .06, r * 1.5); add(g, 'wax', x, -1.88, z);
    for (let i = 0; i < 7; i++) { const a = R(.2, 2.95), l = R(.2, .8) * h, q = r * 1.03; add(tube([[Math.cos(a) * q * .9, h, Math.sin(a) * q * .9], [Math.cos(a) * q, h - l * .4, Math.sin(a) * q], [Math.cos(a) * q * 1.05, h - l, Math.sin(a) * q * 1.05]], R(.025, .05), 12), 'wax', x, -1.9, z); const b = new T.SphereGeometry(R(.04, .065), 10, 8); b.scale(1, 1.4, 1); add(b, 'wax', x + Math.cos(a) * q * 1.05, -1.9 + h - l, z + Math.sin(a) * q * 1.05); }
    add(tube([[0, h - .06, 0], [.005, h + .05, 0], [.03, h + .12, 0]], .014, 8), 'hole', x, -1.9, z); grp = 0; };
  candle(0, .25, .185, .86, 0); candle(-.55, .1, .15, .34, .02); candle(.52, .15, .13, .22, -.03); candle(.8, .02, .1, .45, .02);
  for (const [x, l] of [[-.62, .5], [-.44, .28], [.1, .62], [.22, .3], [.6, .44]]) add(tube([[x, -1.9, .62], [x, -2.0, .76], [x, -2.1, .78], [x, -1.95 - l, .76]], .035, 14), 'wax');
}
{ // szyld: żelazna rama, deski, nity, łańcuchy
  const w = 10, h = 2.55, y = 1.42, z = -.05;
  for (let i = 0; i < 3; i++) add(new T.BoxGeometry(w - .3, h / 3 - .035, .14), 'wood', 0, y + (i - 1) * h / 3, z + R(-.012, .012), R(-.01, .01));
  const bar = (bw, bh, x, yy) => add(block(bw, bh, .16, .03), 'iron', x, yy, z); bar(w + .15, .2, 0, y + h / 2); bar(w + .15, .2, 0, y - h / 2); bar(.2, h, -w / 2, y); bar(.2, h, w / 2, y);
  for (const q of [-1, 1]) for (const e of [-1, 1]) { const s = shp([[0, 0], [1.15, 0], [.95, .13], [.42, .2], [.2, .42], [.13, .95], [0, 1.15]]); const o = add(new T.ExtrudeGeometry(s, { depth: .07, bevelEnabled: true, bevelSize: .02, bevelThickness: .02, bevelSegments: 1 }), 'iron', q * -w / 2, y - e * h / 2, z + .17); o.scale.set(q, e, 1);
    for (const [a, b] of [[.18, .18], [.7, .09], [.09, .7]]) add(new T.SphereGeometry(.055, 10, 8), 'iron', q * (-w / 2 + a), y + e * (-h / 2 + b), z + .29); }
  for (const x of [-3.7, 3.7]) { add(new T.TorusGeometry(.16, .045, 8, 18), 'iron', x, y + h / 2 + .2, z + .06); chain(x, 5.9, y + h / 2 + .32, z + .06); }
}
// posąg w kapturze z księgą
function statue(cx, face) {
  const G = new T.Group(); G.position.set(cx, 0, -1.55); G.rotation.y = face; cur.add(G); const put = (o) => { cur.remove(o); G.add(o); return o; };
  const body = new T.CylinderGeometry(.62, 1.02, 6.4, 90, 40, true); { const p = body.attributes.position; for (let i = 0; i < p.count; i++) { let x = p.getX(i), y = p.getY(i), z = p.getZ(i); const t = (3.2 - y) / 6.4, a = Math.atan2(z, x), f = 1 + (.03 + .09 * t) * Math.sin(a * 11 + Math.sin(y * .8) * .8) + .04 * Math.sin(a * 5 + 1); const sh = y > 2.5 ? Math.sqrt(Math.max(0, 1 - ((y - 2.5) / .75) ** 2)) * .85 + .15 : 1; p.setXYZ(i, x * f * sh * 1.08, y, z * f * sh * .75); } body.computeVertexNormals(); } put(add(body, 'statue', 0, -2.6, 0));
  const hood = new T.SphereGeometry(1, 80, 60); { const p = hood.attributes.position; for (let i = 0; i < p.count; i++) { let x = p.getX(i), y = p.getY(i), z = p.getZ(i); const peak = Math.max(0, y) ** 3 * .28, e = Math.hypot(x / .6, (y + .16) / .72); let zz = z, k = 1; if (z > 0 && e < 1) { zz = z - 1.25 * Math.min(1, (1 - e) * 3.2); } else if (z > 0 && e < 1.3) k = 1 + .07 * (1.3 - e) / .3; const drape = y < -.4 ? 1 + (-.4 - y) * .75 : 1; const fold = 1 + .022 * Math.sin(Math.atan2(z, x) * 13 + y * 4) * (y < .6); p.setXYZ(i, x * .5 * drape * k * fold * (1 - .22 * Math.max(0, y)), (y + peak) * .66, (zz * .56 + peak * .25) * k); } hood.computeVertexNormals(); } put(add(hood, 'statue', 0, 1.02, .08, .2));
  const inn = new T.SphereGeometry(1, 24, 18); inn.scale(.315, .46, .12); put(add(inn, 'hole', 0, .84, .27, .2));
  for (const q of [-1, 1]) { put(add(tube([[q * .48, .2, 0], [q * .68, -.45, .15], [q * .6, -.98, .45], [q * .14, -1.0, .72]], .25, 30), 'statue')); }
  put(add(new T.BoxGeometry(.78, .98, .2), 'trim', 0, -.72, .8, -.22, 0, .06)); put(add(new T.BoxGeometry(.1, .5, .05), 'iron', 0, -.68, .92, -.22, 0, .06)); put(add(new T.BoxGeometry(.32, .1, .05), 'iron', 0, -.58, .94, -.22, 0, .06));
  add(new T.BoxGeometry(4, 12, .1), 'dark', cx, 0, -2.6);
}
statue(-NX, .42); statue(NX, -.42);
{ // rury i proporce
  for (const [y, r] of [[4.62, .17], [5.05, .1]]) { for (const [a, b] of [[-11, -1.4], [1.4, 11]]) { add(cyl(r, r, b - a), 'iron', (a + b) / 2, y, -.15, 0, 0, Math.PI / 2); for (let x = a + .8; x < b; x += 2.3) add(cyl(r * 1.45, r * 1.45, .16), 'iron', x, y, -.15, 0, 0, Math.PI / 2); } }
  for (const q of [-1, 1]) { add(tube([[q * 1.4, 4.62, -.15], [q * 1.15, 4.66, -.15], [q * 1.05, 4.9, -.15], [q * 1.05, 6.2, -.15]], .17), 'iron');
    const s = shp([[-.36, 0], [.36, 0], [.37, -2.0], [.2, -1.78], [.02, -2.45], [-.18, -1.82], [-.34, -2.15]]); const g = new T.ShapeGeometry(s, 4); add(g, 'cloth', q * 5.55, 4.4, -.12, .02, q * .1); add(cyl(.05, .05, 1.1), 'iron', q * 5.55, 4.42, -.1, 0, 0, Math.PI / 2); }
}

// ---------- znak studia: żelazny ostrołuk, świeca między rogami ----------
cur = mark; {
  const arch = (hw, off, sy, bot, k = 1) => { const r = hw + off, a = Math.acos(off / r), p = [[-hw, bot]]; for (let i = 0; i <= 18; i++) p.push([off - r * Math.cos(a * i / 18), sy + r * Math.sin(a * i / 18)]); for (let i = 17; i >= 0; i--) p.push([r * Math.cos(a * i / 18) - off, sy + r * Math.sin(a * i / 18)]); p.push([hw, bot]); return p; };
  const ex = (s, d, b = .05) => new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: true, bevelSize: b, bevelThickness: b, bevelSegments: 3 });
  const o = shp(arch(1.35, .75, -.1, -1.6)), i = arch(1.12, .72, -.1, -1.38); o.holes.push(new T.Path(i.map((v) => new T.Vector2(...v)))); add(ex(o, .3), 'iron', 0, 0, 0); add(new T.ExtrudeGeometry(shp(arch(1.2, .72, -.1, -1.45)), { depth: .06, bevelEnabled: false }), 'door', 0, 0, .02);
  for (const [x, y] of [[-1.24, -1.49], [1.24, -1.49], [-1.24, -.1], [1.24, -.1], [0, 1.68]]) add(new T.SphereGeometry(.085, 14, 10), 'iron', x, y, .36);
  for (const q of [-1, 1]) for (let k = 0, n = 130, g0 = (grp = nid++); k < n; k++) { const t = k / n, a = -1.9 + t * 2.75, r = .62 + .12 * t; add(new T.SphereGeometry(.2 * (1 - t) ** .8 + .012 + .009 * Math.max(0, Math.sin(k * .55)) * (1 - t), 14, 10), 'trim', q * (r * Math.cos(a) * 1.05 + .02), -.36 + r * Math.sin(a) * 1.05, .22); }
  grp = nid++; const p = []; for (let k = 0; k <= 12; k++) p.push(new T.Vector2(.19 * (1.15 - .15 * k / 12), k / 12 * 1.0)); p.push(new T.Vector2(.13, 1.03), new T.Vector2(.001, .97)); add(new T.LatheGeometry(p, 24), 'wax', 0, -1.18, .3);
  for (const [x, l] of [[-.13, .5], [.04, .3], [.15, .62]]) { add(tube([[x, -.2, .44], [x * 1.1, -.2 - l * .5, .48], [x * 1.1, -.2 - l, .48]], .035, 10), 'wax'); add(new T.SphereGeometry(.05, 10, 8), 'wax', x * 1.1, -.2 - l, .48); }
  const g = new T.SphereGeometry(1, 20, 12); g.scale(.36, .07, .25); add(g, 'wax', 0, -1.17, .3); grp = 0; add(tube([[0, -.2, .3], [.02, -.08, .3]], .02, 6), 'hole');
}

// ---------- kamery, światła, przebiegi ----------
const r = new T.WebGLRenderer({ antialias: true, preserveDrawingBuffer: true, alpha: true }); r.shadowMap.enabled = true; r.shadowMap.type = T.PCFSoftShadowMap; document.body.append(r.domElement);
const FL = new T.Vector3(0, -.72, .45), CZ = 22;
const cam = new T.PerspectiveCamera(2 * Math.atan(5.4 / CZ) * 180 / Math.PI, 16 / 9, 1, 60); cam.position.set(0, 0, CZ);
const mc = new T.PerspectiveCamera(2 * Math.atan(2 / 12) * 180 / Math.PI, .8, 1, 30); mc.position.set(0, .05, 12);
function lights(k) {
  const L = new T.Group(), pt = (c, i, p, d, sh) => { const l = new T.PointLight(c, i, 0, d); l.position.copy(p); if (sh) { l.castShadow = true; l.shadow.mapSize.set(2048, 2048); l.shadow.bias = -.002; l.shadow.normalBias = .02; l.shadow.radius = 5; l.shadow.camera.near = .2; } L.add(l); };
  if (k === 'amb') { L.add(new T.HemisphereLight(0xc8d0e0, 0x30303a, 1.1)); const d = new T.DirectionalLight(0xd0d8e8, 1.6); d.position.set(-6, 9, 8); L.add(d); }
  if (k === 'key') pt(0xffffff, 7, FL.clone().add(new T.Vector3(0, .1, .75)), 1.25, true);
  if (k === 'fill') pt(0xffffff, 9, new T.Vector3(0, -.9, 3.2), 1.35, true);
  if (k === 'green') pt(0xffffff, 5, new T.Vector3(0, -3.95, -.55), 1.8, false);
  if (k === 'm_lit') { L.add(new T.HemisphereLight(0xb8c0d0, 0x201c24, .7)); const d = new T.DirectionalLight(0xdfe4f0, 2.2); d.position.set(-4, 5, 5); d.castShadow = true; d.shadow.mapSize.set(2048, 2048); d.shadow.camera.left = d.shadow.camera.bottom = -3; d.shadow.camera.right = d.shadow.camera.top = 3; d.shadow.normalBias = .02; L.add(d); pt(0xff4040, 2.2, new T.Vector3(0, .15, .9), 1.6, false); }
  return L;
}
const idm = new Map(), idMat = (o) => { if (!idm.has(o)) idm.set(o, new T.MeshBasicMaterial({ color: o.userData.id, side: T.DoubleSide })); return idm.get(o); };
const dm = new T.ShaderMaterial({ side: T.DoubleSide, vertexShader: 'varying float z;void main(){vec4 w=modelMatrix*vec4(position,1.);z=w.z;gl_Position=projectionMatrix*viewMatrix*w;}', fragmentShader: 'varying float z;void main(){gl_FragColor=vec4(vec3((z+3.)/5.),1.);}' });
window.api = { render(k) {
  const m = k[0] === 'm' && k[1] === '_', S = m ? mark : main, c = m ? mc : cam; r.setSize((m ? 640 : 1920) * ss, (m ? 800 : 1080) * ss); r.setClearColor(0, m ? 0 : 1);
  const id = k.endsWith('id'), swaps = []; r.outputColorSpace = id || k === 'depth' ? T.LinearSRGBColorSpace : T.SRGBColorSpace;
  if (id || k === 'depth') S.traverse((o) => { if (o.isMesh) { swaps.push([o, o.material]); o.material = id ? idMat(o) : dm; } });
  const L = lights(k); S.add(L); r.render(S, c); S.remove(L); swaps.forEach(([o, q]) => (o.material = q)); return r.domElement.toDataURL('image/png');
} };
window.ready = true;
