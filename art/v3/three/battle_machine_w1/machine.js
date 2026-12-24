// Maszyna bitewna, wariant 1 – bryła panelu. three.js = aparat poza grą. Jednostka 1 = 320 px panelu (kit bębna),
// kamera prostopadła, więc każdy px sceny = px panelu 520×1080 (x od 1400 px ekranu, y w dół).
import * as THREE from 'three';
import { stone, metal, rivet, chain, MAT, fbm3, noise3, shadows, clamp } from '/bonus_drum/kit.js';
import { makeRenderer, envFrom } from '/transitions/common.js';

const W = 520, H = 1080, U = 320, AX = 260.5;
const X = (x) => (x - W / 2) / U, Y = (y) => (H / 2 - y) / U, Z = (z) => z / U;
export const PIECES = ['crown', 'jaw_top', 'jaw_bottom', 'arm_left', 'arm_right', 'clock', 'spells', 'lever', 'banners'];
export const LAYERS = ['all', 'depth', 'stone', ...PIECES];
let r, scene, cam, G = {}, cur, lights;

const add = (m) => { G[cur].add(m); return m; };
const dark = MAT.stone.clone(); dark.color.set(0x3c3c44);
const dim = MAT.stone.clone(); dim.color.set(0xb0b0b8);
MAT.stone.color.set(0xd6d6de);
MAT.iron.roughness = 0.42; MAT.iron.color.set(0xd6d2de);
/** Faktura kamienia i żelaza z położenia (plamy, dziobanie, rdza) – bez map UV. */
function grain(m, amp, bump, rust) {
  m.onBeforeCompile = (s) => {
    s.vertexShader = s.vertexShader.replace('#include <common>', '#include <common>\nvarying vec3 vW;').replace('#include <project_vertex>', '#include <project_vertex>\nvW=(modelMatrix*vec4(transformed,1.)).xyz*320.;');
    s.fragmentShader = s.fragmentShader.replace('#include <common>', `#include <common>
varying vec3 vW;
float h3(vec3 p){p=fract(p*.3183099+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float n3(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
float fb(vec3 p){return n3(p)*.5+n3(p*2.1)*.3+n3(p*4.3)*.2;}`)
      .replace('#include <color_fragment>', `#include <color_fragment>
float bl=fb(vW/vec3(15.,9.,12.)+7.); float pt=smoothstep(.62,.72,n3(vW/3.2+30.));
diffuseColor.rgb*=1.+(bl-.5)*${amp.toFixed(2)}-pt*.35;
diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.33,.16,.15),smoothstep(.62,.74,fb(vW/vec3(9.,14.,9.)+60.))*${rust.toFixed(2)});`)
      .replace('#include <normal_fragment_maps>', `#include <normal_fragment_maps>
vec3 q=vW/5.; float e=.35,b0=fb(q); normal=normalize(normal-vec3(fb(q+vec3(e,0,0))-b0,fb(q+vec3(0,e,0))-b0,0.)*${bump.toFixed(2)});`);
  };
  m.customProgramCacheKey = () => `${amp}_${bump}_${rust}`;
}
grain(MAT.stone, 1.0, 0.9, 0.12); const face = MAT.stone.clone(); face.color.set(0xc4c4cc); grain(face, 0.4, 0.25, 0.0);
grain(dark, 1.0, 1.1, 0); grain(dim, 1.3, 1.1, 0.05); grain(MAT.iron, 0.7, 0.35, 0.55);
const drumM = MAT.iron.clone(); drumM.metalness = 0.15; drumM.roughness = 0.8; drumM.color.set(0xa09ca8); drumM.emissive.set(0x17161c); grain(drumM, 0.7, 0.4, 0.5);
const clothM = MAT.cloth.clone(); clothM.color.set(0xb08a9c);
MAT.iron.metalness = 0.6; MAT.iron.roughness = 0.5;
const inkMat = new THREE.MeshStandardMaterial({ color: 0x08080a, roughness: 1 });

function S(x0, y0, x1, y1, zf, d = 24, o = {}) {
  const m = stone((x1 - x0) / U, (y1 - y0) / U, d / U, x0 * 1.7 + y0 * 0.31, { r: 0.008, chip: 0.014, rough: 0.004, res: 0.0095, ...o });
  m.position.set(X((x0 + x1) / 2), Y((y0 + y1) / 2), Z(zf - d / 2));
  if (o.mat) m.material = o.mat;
  return add(m);
}
const shp = (pts) => { const s = new THREE.Shape(); pts.forEach(([x, y], i) => (i ? s.lineTo(X(x), Y(y)) : s.moveTo(X(x), Y(y)))); s.closePath(); return s; };
const oct = (x0, y0, x1, y1, c) => [[x0 + c, y0], [x1 - c, y0], [x1, y0 + c], [x1, y1 - c], [x1 - c, y1], [x0 + c, y1], [x0, y1 - c], [x0, y0 + c]];
/** Płyta z konturu (px panelu) z otworami; zf – wysokość lica. */
function P(pts, zf, d = 8, { holes = [], bev = 2, kind = 'iron', mat } = {}) {
  const s = shp(pts); holes.forEach((h) => s.holes.push(shp(h)));
  const g = new THREE.ExtrudeGeometry(s, { depth: Z(d - bev), bevelEnabled: bev > 0, bevelSize: Z(bev), bevelThickness: Z(bev), bevelSegments: 2, bevelOffset: -Z(bev), curveSegments: 1 });
  g.translate(0, 0, Z(zf - d));
  const m = metal(g, kind, 0);
  if (mat) m.material = mat;
  return add(m);
}
const riv = (x, y, z, rr = 3.4) => { const m = rivet(rr / U); m.position.set(X(x), Y(y), Z(z)); return add(m); };
/** Kolec: czterościenny grot od (x,y) w kierunku a (stopnie, 90 = w górę). */
function spike(x, y, z, a, len, w, flat = 0.7) {
  const g = new THREE.ConeGeometry(w / U, len / U, 4, 1); g.rotateY(Math.PI / 4 * 0); g.scale(1, 1, flat); g.translate(0, len / 2 / U, 0);
  const gg = g.toNonIndexed(); gg.computeVertexNormals();
  const m = metal(gg, 'iron', 0); m.rotation.z = (a - 90) * Math.PI / 180; m.position.set(X(x), Y(y), Z(z)); return add(m);
}
const EMB = [[0.004, 0.002, 0.003], [0.024, 0.006, 0.007], [0.08, 0.008, 0.009], [0.2, 0.009, 0.009], [0.42, 0.008, 0.008], [0.87, 0.012, 0.012]];
const emberMat = new THREE.MeshBasicMaterial({ vertexColors: true, side: THREE.DoubleSide, toneMapped: false });
const emberAt = (v) => { const k = clamp(v) * (EMB.length - 1), i = Math.min(EMB.length - 2, Math.floor(k)), f = k - i; return EMB[i].map((c, j) => c + (EMB[i + 1][j] - c) * f); };
/** Żar: gęsta siatka z szumem; hot = średnia jasność. */
function ember(x0, y0, x1, y1, z, hot = 0.5, fn = null) {
  const g = new THREE.PlaneGeometry((x1 - x0) / U, (y1 - y0) / U, Math.ceil((x1 - x0) / 2), Math.ceil((y1 - y0) / 2));
  g.translate(X((x0 + x1) / 2), Y((y0 + y1) / 2), Z(z));
  const p = g.attributes.position, c = new Float32Array(p.count * 3);
  for (let i = 0; i < p.count; i++) {
    const x = p.getX(i) * U, y = p.getY(i) * U, n = fbm3(x / 26 + 9, y / 26, 3, 4), v = 1 - Math.abs(fbm3(x / 13, y / 13 + 40, 7, 3) - 0.5) * 7;
    let h = hot + (n - 0.5) * 1.5 + Math.max(0, v) * 0.22; if (fn) h *= fn(x + W / 2, H / 2 - y);
    emberAt(h).forEach((k, j) => { c[i * 3 + j] = k; });
  }
  g.setAttribute('color', new THREE.BufferAttribute(c, 3));
  const m = new THREE.Mesh(g, emberMat); m.userData.noShadow = true; return add(m);
}
/** Pęknięcie z żarem: łamana wstęga na kamieniu. */
function crack(pts, z, w = 3) {
  const strip = (hw, zz, mat, heat) => {
    const v = [], c = [], id = [];
    pts.forEach(([x, y], i) => {
      const [ax, ay] = pts[Math.max(0, i - 1)], [bx, by] = pts[Math.min(pts.length - 1, i + 1)], l = Math.hypot(bx - ax, by - ay) || 1;
      const k = hw * (i === 0 || i === pts.length - 1 ? 0.3 : 1), nx = -(by - ay) / l * k, ny = (bx - ax) / l * k;
      v.push(X(x + nx), Y(y + ny), Z(zz), X(x - nx), Y(y - ny), Z(zz));
      const e = emberAt(heat * (i === 0 || i === pts.length - 1 ? 0.6 : 1)); c.push(...e, ...e);
      if (i) id.push(i * 2 - 2, i * 2 - 1, i * 2, i * 2 - 1, i * 2 + 1, i * 2);
    });
    const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(v, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(c, 3)); g.setIndex(id);
    const m = new THREE.Mesh(g, mat); m.userData.noShadow = true; add(m);
  };
  strip(w / 2 + 2, z, new THREE.MeshBasicMaterial({ color: 0x050506, side: THREE.DoubleSide }), 0);
  strip(w / 2, z + 0.6, emberMat, 0.86);
}
const glow = (x, y, z, i, c = 0xff2412) => { const l = new THREE.PointLight(c, i, 1.0, 2); l.position.set(X(x), Y(y), Z(z)); add(l); };

function arc() {                         // lewy łuk przez trzy punkty zmierzone na dzisiejszym panelu
  const [[ax, ay], [bx, by], [cx, cy]] = [[114, 190], [159, 90], [238, 28]];
  const d = 2 * (ax * (by - cy) + bx * (cy - ay) + cx * (ay - by));
  const ux = ((ax * ax + ay * ay) * (by - cy) + (bx * bx + by * by) * (cy - ay) + (cx * cx + cy * cy) * (ay - by)) / d;
  const uy = ((ax * ax + ay * ay) * (cx - bx) + (bx * bx + by * by) * (ax - cx) + (cx * cx + cy * cy) * (bx - ax)) / d;
  return { ux, uy, R: Math.hypot(ax - ux, ay - uy), a0: Math.atan2(-(ay - uy), ax - ux), a1: Math.atan2(-(cy - uy), cx - ux) };
}

function build() {
  for (const n of ['stone', ...PIECES]) { G[n] = new THREE.Group(); scene.add(G[n]); }
  const mx = (x, s) => (s ? 2 * AX - x : x);

  cur = 'stone';
  // mur w tle
  for (let row = 0; row < 22; row++) for (let k = -1; k < 10; k++) {
    const y = row * 50 + 3, x = k * 62 + (row % 2) * 31;
    S(x + 1.5, y, x + 60, y + 47, -34 + ((k * 7 + row * 5) % 4), 16, { mat: dark, res: 0.016 });
  }
  add(new THREE.Mesh(new THREE.PlaneGeometry(4, 5), inkMat)).position.z = Z(-48);
  for (const s of [0, 1]) {
    const c = s ? 443 : 78, B = (a, y0, b, y1, z, d, o) => S(c + a, y0, c + b, y1, z, d, o);
    B(-23, -6, 23, 128, -16, 20, { mat: dim });
    B(-26, 128, 26, 197, 2, 40);
    B(-40, 197, 40, 230, 16, 50);
    B(-26, 230, 26, 352, 0, 40); B(-26, 354, 26, 470, 0, 40); B(-26, 472, 26, 602, 0, 40);
    B(-37, 604, 37, 638, 16, 46); B(-25, 638, 25, 748, 0, 40); B(-25, 750, 25, 846, 0, 40);
    B(-33, 847, 33, 881, 14, 44); B(-26, 882, 26, 962, 0, 40);
    B(-35, 962, 35, 1002, 10, 44); B(-45, 1003, 45, 1048, 20, 50);
  }
  // łuk: klińce, za nimi żar
  const A = arc(), pt = (rr, a, s) => [mx(A.ux + Math.cos(a) * rr, s), A.uy - Math.sin(a) * rr];
  const seg = (r0, r1, a0, a1, n = 5) => (s) => { const o = []; for (let i = 0; i <= n; i++) o.push(pt(r1, a0 + (a1 - a0) * i / n, s)); for (let i = n; i >= 0; i--) o.push(pt(r0, a0 + (a1 - a0) * i / n, s)); return o; };
  for (const s of [0, 1]) {
    const n = 5, st = (A.a1 - A.a0) / n, gap = -0.012;
    for (let i = 0; i < n; i++) P(seg(A.R - 37, A.R, A.a0 + st * i + gap, A.a0 + st * (i + 1) - gap)(s), 10 + (i % 2) * 2, 26, { kind: 'stone', bev: 3 });
    P(seg(A.R - 60, A.R - 42, A.a0, A.a1 - 0.10, 14)(s), -8, 14, { kind: 'stone', bev: 2, mat: dim });
    cur = 'stone';
    P(seg(A.R - 35, A.R - 2, A.a0, A.a1, 14)(s), 7, 4, { bev: 0, mat: new THREE.MeshBasicMaterial({ color: new THREE.Color(0.3, 0.008, 0.008), toneMapped: false }) }).userData.noShadow = true;
  }
  S(106, 197, 415, 227, 12, 44); // nadproże
  S(106, 577, 415, 603, 12, 44); // próg
  // okno bębnów: żar pod dziewięcioma tabliczkami
  ember(106, 227, 415, 578, -11, 0.35, (x, y) => { if (y < 247 || y > 564) return 1.75; const c = (a, b, w) => Math.exp(-(((a - b) / w) ** 2)); return 0.55 + 0.75 * Math.max(c(x, 209.5, 26), c(x, 309, 26)) * (0.6 + c(y, 405, 130)) ; });
  for (const y of [235, 352, 460, 571]) for (const x of [160, 209, 260, 309, 360]) glow(x, y, 4, 0.009);
  for (const [x0, x1] of [[116, 204], [215, 304], [315, 404]]) for (const [y0, y1] of [[246, 348], [357, 456], [464, 565]]) {
    P(oct(x0, y0, x1, y1, 12), 0, 14, { kind: 'stone', bev: 3, mat: face, holes: [oct(x0 + 8, y0 + 8, x1 - 8, y1 - 8, 10)] });
    P(oct(x0 + 10, y0 + 10, x1 - 10, y1 - 10, 9), 0.5, 12, { kind: 'stone', bev: 1.5, mat: face });
    P(oct(x0 + 4, y0 + 4, x1 - 4, y1 - 4, 10), -6, 6, { kind: 'stone', bev: 0, mat: dark });
  }
  // zegar, liczniki, dół
  S(108, 604, 160, 676, -10, 24, { mat: dim }); S(361, 604, 413, 676, -10, 24, { mat: dim });
  S(106, 676, 415, 698, 12, 40);
  P(oct(107, 692, 414, 812, 4), 6, 20, { kind: 'stone', bev: 3, holes: [oct(114, 704, 407, 798, 12)] });
  P([[106, 698], [415, 698], [415, 806], [106, 806]], -12, 4, { mat: inkMat, bev: 0 });
  S(106, 806, 415, 829, 12, 40);
  P([[106, 829], [415, 829], [415, 1003], [106, 1003]], -22, 4, { mat: inkMat, bev: 0 });
  S(108, 1004, 209, 1046, 8, 40, { mat: dim }); S(211, 1004, 311, 1046, 8, 40, { mat: dim }); S(313, 1004, 413, 1046, 8, 40, { mat: dim });
  S(-10, 1052, 530, 1100, 0, 40, { mat: dark, res: 0.016 });
  // pęknięcia z żarem
  crack([[62, 498], [70, 511], [66, 522], [77, 535], [74, 549], [84, 561], [82, 574]], 3.5, 3.5); crack([[77, 535], [90, 531], [97, 522]], 3.5, 2.5);
  crack([[58, 1010], [70, 1020], [67, 1030], [80, 1042]], 23.5, 3.5);
  crack([[466, 1008], [452, 1018], [456, 1028], [443, 1040]], 23.5, 3.5);
  crack([[66, 890], [74, 905], [70, 918], [82, 936], [78, 950]], 3.5, 3); crack([[452, 893], [444, 908], [450, 921], [438, 940]], 3.5, 3);

  // --- uzbrojenie ---
  cur = 'crown';
  for (const s of [0, 1]) {
    P(seg(A.R - 1, A.R + 7, A.a0, A.a1, 16)(s), 13, 14, { bev: 1.5 });
    const n = 6; for (let i = 0; i < n; i++) { const a = A.a0 + (A.a1 - A.a0) * (i + 0.62) / n, [x, y] = pt(A.R + 4, a, s); spike(x, y, 8, s ? 180 - a * 180 / Math.PI : a * 180 / Math.PI, i % 2 ? 24 : 32, 7.5); const [rx, ry] = pt(A.R + 3, a, s); riv(rx, ry, 13, 3); }
    // groty na słupach
    const c = s ? 443 : 78;
    spike(c, 100, 14, 90, 88, 27, 0.6); P(oct(c - 17, 99, c + 17, 115, 4), 14, 12, { bev: 3 });
    P([[c - 26, 88], [c - 8, 104], [c + 8, 104], [c + 26, 88], [c + 17, 116], [c - 17, 116]], 14, 8, { bev: 2.5 });
    P(oct(c - 21, 114, c + 21, 128, 3), 12, 24, { bev: 2.5 });
    P(oct(c - 28, 148, c + 28, 164, 1), 8, 6, { bev: 1.5 }); riv(c - 18, 156, 8); riv(c, 156, 8); riv(c + 18, 156, 8);
  }
  P([[AX, 0], [AX + 15, 30], [AX + 25, 44], [AX + 12, 60], [AX, 78], [AX - 12, 60], [AX - 25, 44], [AX - 15, 30]], 24, 16, { bev: 7 });
  P([[AX, 28], [AX + 6, 40], [AX, 56], [AX - 6, 40]], 28, 6, { bev: 0, mat: new THREE.MeshBasicMaterial({ color: new THREE.Color(0.87, 0.012, 0.012), toneMapped: false }) });

  cur = 'jaw_top';
  P(oct(100, 203, 421, 221, 2), 17, 6, { bev: 1.5 });
  for (const x of [116, 150, 184, 218, 303, 337, 371, 405]) riv(x, 212, 17, 3.6);
  P([[238, 199], [283, 199], [289, 212], [283, 225], [238, 225], [232, 212]], 21, 8, { bev: 3 }); riv(AX, 212, 21, 5);
  P([[106, 226], [415, 226], [415, 232], [106, 232]], 13, 8, { bev: 1.5 });
  for (let i = 0; i < 11; i++) spike(121 + i * 27.9, 229, 11, 270, 20, 13, 0.7);
  cur = 'jaw_bottom';
  P(oct(100, 582, 421, 599, 2), 17, 6, { bev: 1.5 });
  for (const x of [116, 164, 212, 309, 357, 405]) riv(x, 590.5, 17, 3.6);
  P([[106, 573], [415, 573], [415, 579], [106, 579]], 13, 8, { bev: 1.5 });
  for (let i = 0; i < 11; i++) spike(121 + i * 27.9, 576, 11, 90, 14, 12, 0.7);

  for (const s of [0, 1]) {
    cur = s ? 'arm_right' : 'arm_left';
    const c = s ? 443 : 78;
    // tarcza ze szczeliną strzelniczą w kształcie krzyża (tego z proporca)
    const w = 4.5, hx = 13, y0 = 254, y1 = 334, yc = 284;
    const cross = [[c - w, y0], [c + w, y0], [c + w, yc - w], [c + hx, yc - w], [c + hx, yc + w], [c + w, yc + w], [c + w, y1], [c - w, y1], [c - w, yc + w], [c - hx, yc + w], [c - hx, yc - w], [c - w, yc - w]];
    P([[c - 26, 236], [c + 26, 236], [c + 26, 322], [c, 356], [c - 26, 322]], 14, 10, { bev: 2.5, holes: [cross] });
    ember(c - 16, 250, c + 16, 326, 10, 0.62); ember(c - 7, 326, c + 7, 337, 10, 0.5); glow(c, 290, 22, 0.012);
    for (const [x, y] of [[-20, 243], [20, 243], [-20, 316], [20, 316]]) riv(c + x, y, 14, 3);
    // łańcuchy na krzyż pod obejmami
    const lk = 0.032, v = (x, y, z) => new THREE.Vector3(X(x), Y(y), Z(z));
    add(chain([v(c - 27, 368, 6), v(c, 412, 12), v(c + 27, 456, 6)], lk)); add(chain([v(c + 27, 368, 6), v(c, 412, 18), v(c - 27, 456, 6)], lk));
    P(oct(c - 29, 358, c + 29, 370, 1), 8, 8, { bev: 1.5 }); P(oct(c - 29, 456, c + 29, 472, 1), 8, 8, { bev: 1.5 });
    for (const x of [-19, 0, 19]) riv(c + x, 464, 8, 3.2);
    P(oct(c - 11, 401, c + 11, 423, 6), 24, 8, { bev: 3 }); riv(c, 412, 24, 4);
    // pionowe szyny okna i kolce na zewnątrz
    const jx = s ? 410 : 110.5; P([[jx - 4.5, 232], [jx + 4.5, 232], [jx + 4.5, 574], [jx - 4.5, 574]], 13, 8, { bev: 1.5 });
    for (const y of [262, 306, 352, 405, 460, 510, 548]) riv(jx, y, 13, 2.8);
    // dolne okucia
    P(oct(c - 40, 612, c + 40, 628, 1), 21, 6, { bev: 1.5 }); for (const x of [-28, 0, 28]) riv(c + x, 620, 21, 3.4);
    P(oct(c - 36, 856, c + 36, 872, 1), 19, 6, { bev: 1.5 }); for (const x of [-26, 0, 26]) riv(c + x, 864, 19, 3.4);
    P(oct(c - 38, 974, c + 38, 990, 1), 15, 6, { bev: 1.5 }); for (const x of [-26, 0, 26]) riv(c + x, 982, 15, 3.4);
    const o = s ? 1 : -1; for (const y of [240, 464, 620, 864]) spike(c + o * (y === 620 ? 38 : y === 864 ? 34 : 27), y, 8, s ? 0 : 180, 18, 6.5);
  }

  cur = 'clock';
  P(oct(159, 610, 362, 674, 12), 12, 16, { bev: 3, holes: [oct(170, 620, 351, 664, 8)] });
  P([[164, 614], [357, 614], [357, 670], [164, 670]], -4, 4, { mat: inkMat, bev: 0 });
  for (const [x, y] of [[166, 628], [166, 656], [355, 628], [355, 656]]) riv(x, y, 12, 3);
  { const v = (x, y, z) => new THREE.Vector3(X(x), Y(y), Z(z));
    for (const s of [0, 1]) for (const y of [628, 656]) add(chain([v(mx(112, s), y, 4), v(mx(136, s), y + 4, 6), v(mx(160, s), y, 8)], 0.028)); }
  for (const x of [211, 310]) { P([[x - 3.5, 702], [x + 3.5, 702], [x + 3.5, 802], [x - 3.5, 802]], 4, 8, { bev: 1.5 }); riv(x, 710, 4, 2.6); riv(x, 794, 4, 2.6); }
  for (const s of [0, 1]) { const f = (a) => a.map(([x, y]) => [mx(x, s), y]); P(f([[104, 694], [140, 694], [116, 722], [104, 722]]), 14, 8, { bev: 1.5 }); P(f([[104, 810], [140, 810], [116, 782], [104, 782]]), 14, 8, { bev: 1.5 }); riv(mx(112, s), 703, 14, 3); riv(mx(112, s), 801, 14, 3); }

  cur = 'spells';
  for (const y0 of [833, 918]) for (const x0 of [112, 213, 314]) {
    const x1 = x0 + 95, y1 = y0 + 82;
    P(oct(x0, y0, x1, y1, 7), 6, 18, { bev: 2.5, holes: [oct(x0 + 6, y0 + 6, x1 - 6, y1 - 6, 6)] });
    P([[x0 + 3, y0 + 3], [x1 - 3, y0 + 3], [x1 - 3, y1 - 3], [x0 + 3, y1 - 3]], -10, 4, { mat: inkMat, bev: 0 });
    for (const [x, y] of [[x0 + 5, y0 + 5], [x1 - 5, y0 + 5], [x0 + 5, y1 - 5], [x1 - 5, y1 - 5]]) riv(x, y, 7, 2.6);
  }

  cur = 'lever';
  const cyl = (x, y, rr, len, z) => { const g = new THREE.CylinderGeometry(rr / U, rr / U, len / U, 36, 6); g.rotateZ(Math.PI / 2); const m = metal(g, 'iron', 0.002); m.material = drumM; m.position.set(X(x), Y(y), Z(z)); return add(m); };
  cyl(437, 543, 47, 26, 0); cyl(427, 543, 50, 7, 0); cyl(467, 543, 38, 26, 0); cyl(467, 543, 42, 6, 0); cyl(488, 543, 15, 18, 4); cyl(499, 543, 19, 6, 4);
  { const a = [464, 517], b = [491, 412], L = Math.hypot(b[0] - a[0], b[1] - a[1]), g = new THREE.CylinderGeometry(5.5 / U, 7 / U, L / U, 12, 6), m = metal(g, 'iron', 0.001);
    m.position.set(X((a[0] + b[0]) / 2), Y((a[1] + b[1]) / 2), Z(44)); m.rotation.z = -Math.atan2(b[0] - a[0], a[1] - b[1]); add(m);
    for (const t of [0.22, 0.7]) { const q = new THREE.Mesh(new THREE.TorusGeometry(7.5 / U, 2.6 / U, 8, 18), MAT.iron); metal(q.geometry, 'iron', 0); q.position.set(X(a[0] + (b[0] - a[0]) * t), Y(a[1] + (b[1] - a[1]) * t), Z(44)); q.rotation.x = Math.PI / 2 - 0.3; q.rotation.y = -0.25; add(q); }
    const ball = new THREE.Mesh(new THREE.SphereGeometry(17 / U, 28, 20), new THREE.MeshStandardMaterial({ color: 0x7a0a0a, roughness: 0.3, metalness: 0.1, emissive: 0x1c0101 })); ball.position.set(X(492), Y(409), Z(46)); add(ball);
    for (let i = 0; i < 8; i++) { const t = i * 45 + 22; spike(492 + Math.cos(t * Math.PI / 180) * 14, 409 - Math.sin(t * Math.PI / 180) * 14, 46, t, 14, 5, 1); } }

  cur = 'banners';
  for (const s of [0, 1]) {
    const c = s ? 446 : 74, g = new THREE.PlaneGeometry(1, 1, 30, 90), p = g.attributes.position;
    for (let i = 0; i < p.count; i++) {
      const u = p.getX(i) + 0.5, v = 0.5 - p.getY(i), jag = (Math.abs((u * 6) % 1 - 0.5) * 22) + noise3(u * 9, 3, s) * 10, L = 150 + 42 * (1 - Math.abs(2 * u - 1)) - jag * (0.5);
      const wv = Math.sin(u * 13 + s + v * 1.5) * 4 * (0.3 + v);
      p.setXYZ(i, X(c - 24 + 48 * u + Math.sin(v * 5) * 1.5), Y(644 + L * v), Z(10 + wv));
    }
    const m = metal(g, 'cloth', 0); m.material = clothM; m.geometry.computeVertexNormals(); add(m);
    for (const [x0, y0, x1, y1] of [[c - 3, 694, c + 3, 758], [c - 15, 712, c + 15, 718]]) { const q = P([[x0, y0], [x1, y0], [x1, y1], [x0, y1]], 19, 2, { bev: 0 }); q.material = new THREE.MeshStandardMaterial({ color: 0x7a4446, roughness: 1 }); }
    P(oct(c - 29, 640, c + 29, 649, 2), 20, 8, { bev: 2 });
  }
  shadows(scene);
  scene.traverse((o) => { if (o.userData.noShadow) o.castShadow = o.receiveShadow = false; });
}

export async function make() {
  r = makeRenderer(W, H); r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFShadowMap; r.toneMappingExposure = 1.75;
  scene = new THREE.Scene();
  scene.environment = envFrom(r, 0x08070b, [[0xe9e4ff, 5.0, [-3, 7, 5], 7, 2.2], [0x8d86b8, 2.6, [8, 3, 4], 2, 7], [0xff4a3a, 1.0, [0, -8, 4], 8, 2], [0xe6e0ff, 1.6, [2, 2, 12], 1, 5]]);
  scene.environmentIntensity = 0.95;
  cam = new THREE.OrthographicCamera(-W / 2 / U, W / 2 / U, H / 2 / U, -H / 2 / U, 0.1, 10); cam.position.z = 4;
  const mk = (map) => { const l = new THREE.DirectionalLight(0xffffff, 1); l.castShadow = true; l.shadow.mapSize.set(map, map); Object.assign(l.shadow.camera, { left: -1.9, right: 1.9, top: 1.9, bottom: -1.9, near: 0.5, far: 12 }); l.shadow.bias = -0.0006; l.shadow.normalBias = 0.003; scene.add(l, l.target); return l; };
  lights = [mk(2048), mk(2048)];
  build();
}
const ham = (i, b) => { let f = 1, o = 0; while (i > 0) { f /= b; o += f * (i % b); i = Math.floor(i / b); } return o; };

export async function render(layer) {
  const N = layer === 'depth' ? 1 : (window.SAMPLES || 24);
  for (const k in G) G[k].visible = layer === 'all' || layer === 'depth' || k === layer;
  const gl = r.getContext(), buf = new Uint8Array(W * H * 4), acc = new Float32Array(W * H * 4);
  if (layer === 'depth') { scene.overrideMaterial = new THREE.ShaderMaterial({ side: THREE.DoubleSide, vertexShader: 'varying float z;void main(){vec4 p=modelMatrix*vec4(position,1.);z=p.z*320.;gl_Position=projectionMatrix*viewMatrix*p;}', fragmentShader: 'varying float z;void main(){float v=clamp((z+60.)/128.,0.,1.);gl_FragColor=vec4(vec3(v),1.);}' }); }
  const [key, dome] = lights;
  for (let i = 0; i < N; i++) {
    const jx = N > 1 ? ham(i + 1, 2) - 0.5 : 0, jy = N > 1 ? ham(i + 1, 3) - 0.5 : 0, a = ham(i + 1, 5), b = ham(i + 1, 7);
    cam.setViewOffset(W, H, jx, jy, W, H);
    key.position.set(-2.3 + a * 0.9, 4.2 + b * 0.8, 3.6); key.color.set(0xefeaff); key.intensity = 2.7;
    const ph = a * Math.PI * 2, ct = Math.sqrt(1 - b * 0.96), st = Math.sqrt(1 - ct * ct);
    dome.position.set(Math.cos(ph) * st * 5, Math.sin(ph) * st * 5 + 0.6, ct * 5 + 0.3); dome.color.set(dome.position.y > 0 ? 0xb4b0d4 : 0x7a5560); dome.intensity = 1.5;
    r.render(scene, cam); gl.readPixels(0, 0, W, H, gl.RGBA, gl.UNSIGNED_BYTE, buf);
    for (let k = 0; k < acc.length; k++) acc[k] += buf[k];
  }
  scene.overrideMaterial = null;
  const c = document.createElement('canvas'); c.width = W; c.height = H;
  const x = c.getContext('2d'), im = x.createImageData(W, H);
  for (let y = 0; y < H; y++) for (let k = 0; k < W; k++) {
    const s = ((H - 1 - y) * W + k) * 4, d = (y * W + k) * 4, al = acc[s + 3] / N, q = al > 0 ? 255 / al : 0;
    for (let j = 0; j < 3; j++) im.data[d + j] = acc[s + j] / N * q; im.data[d + 3] = al;
  }
  x.putImageData(im, 0, 0); return c.toDataURL('image/png');
}
