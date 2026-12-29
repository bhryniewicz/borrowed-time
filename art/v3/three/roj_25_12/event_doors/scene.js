// Dwoje drzwi obcych firm w tym samym murze lochu (m=mystery: skrzydło Siarki ze świecącym „?” zamiast okna i wideł). Warstwy: f = futryna (otwór pusty), d0…d4 = skrzydło na lewym
// zawiasie, otwierane do środka, k = łańcuch z kłódką (dziś zamknięte). Próg y = 2.25, otwór: łuk 2×2, szczyt y = 7.55.
import { THREE, M, mat, glow, mesh, group, box, cyl, rnd, pick, vary, G } from './kit.js';
import { V, tube, slab, emblem } from './shapes.js';
const HEAVEN = M === 'heaven', Y0 = 2.25, YS = 5.3, YT = 7.55, HW = 2.0, ZD = -.55;
const ANG = [0, .26, .66, 1.12, 1.46];
const stone = mat({ scale: [2.2, 2.2, 2.2], amp: .6, bump: .30, rough: .95, color: '#ffffff' });
const iron = mat({ scale: [4, 4, 4], amp: .5, bump: .16, rough: .55, metal: .3, color: '#4b4657' });
const steel = mat({ scale: [5, 5, 5], amp: .35, bump: .08, rough: .35, metal: .4, color: '#a7adbf' });
const paper = mat({ scale: [4, 4, 4], amp: .25, bump: .03, rough: .9, color: '#ffffff' });
const white = mat({ scale: [1.6, 1.6, 1.6], amp: .28, bump: .04, rough: .55, color: '#d3d1dc', tint: '#e4e8f6' });
const paint = mat({ scale: [7, .8, 7], amp: .34, bump: .09, rough: .55, color: '#c3c6d8' });
const inset = mat({ scale: [7, .8, 7], amp: .3, bump: .07, rough: .6, color: '#8f9bbd' });
const blue = mat({ scale: [3, 3, 3], amp: .3, bump: .05, rough: .5, color: '#2f5c9e' });
const rope = mat({ scale: [9, 9, 9], amp: .4, bump: .15, rough: .9, color: '#355f9c' });
const leaf = mat({ scale: [6, 3, 6], amp: .4, bump: .08, rough: .7, color: '#4f6f80', side: THREE.DoubleSide });
const petal = mat({ scale: [6, 6, 6], amp: .15, bump: .04, rough: .7, color: '#efeaf4', side: THREE.DoubleSide });
const wood = mat({ scale: [7, .7, 7], amp: .6, bump: .22, rough: .5, color: '#8a2222' });
const woodD = mat({ scale: [7, .7, 7], amp: .6, bump: .2, rough: .6, color: '#541619' });
const copper = mat({ scale: [4, 4, 4], amp: .5, bump: .1, rough: .45, metal: .3, color: '#8a4436' });
const lac = mat({ scale: [3, 3, 3], amp: .4, bump: .08, rough: .4, color: '#7a1c1e' });
const arc = (w, y0, y1, bottom, P = THREE.Shape, cx = 0) => { const p = new P(), h = y1 - y0, r = (w * w + h * h) / (2 * w), a = Math.asin(h / r); p.moveTo(cx - w, bottom); p.lineTo(cx - w, y0); p.absarc(cx - w + r, y0, r, Math.PI, Math.PI - a, true); p.absarc(cx + w - r, y0, r, a, 0, true); p.lineTo(cx + w, bottom); p.closePath(); return p; };
const line = (w, y0, y1, z, bottom = Y0) => arc(w, y0, y1, bottom).getSpacedPoints(150).slice(0, -1).filter((p) => p.y > bottom + .02).map((p) => [p.x, p.y, z]);
const inside = (x, y, g) => { if (y < YS) return Math.abs(x) < HW + g; const w = HW, h = YT - YS, r = (w * w + h * h) / (2 * w); return Math.hypot(Math.abs(x) + r - w, y - YS) < r + g; };
function fork(m, at, s) { const P = []; for (let i = 0; i <= 20; i++) { const a = Math.PI + Math.PI * i / 20; P.push([at[0] + Math.cos(a) * .42 * s, at[1] + (.4 + Math.sin(a) * .42) * s, at[2]]); }
  tube(m, P, .085 * s); cyl(m, [at[0], at[1] - .62 * s, at[2]], [at[0], at[1], at[2]], .085 * s, '#ffffff'); mesh(new THREE.TorusGeometry(.17 * s, .065 * s, 10, 28), m, [at[0], at[1] - .78 * s, at[2]]);
  for (const x of [-1, 1]) mesh(new THREE.ConeGeometry(.085 * s, .5 * s, 10), m, [at[0] + x * .385 * s, at[1] + .64 * s, at[2]], [0, 0, x * .18]); }
const rivet = (m, x, y, z, r = .07) => mesh(new THREE.SphereGeometry(r, 14, 10), m, [x, y, z]);

// ---------- futryna ----------
group('f');
for (let r = 0; r < 14; r++) { const y = .3 + r * .66; for (let x = -6 + (r % 2) * .6; x < 6.4;) { const w = rnd(1.0, 1.7), c = x + w / 2;
  for (const [q, u] of inside(c, y, .4 + w * .5) ? [-1, 0, 1].map((k) => [c + k * w / 3, w / 3]) : [[c, w]]) if (!inside(q, y, .34 + u * .5)) box(stone, [q, y, -.75 + rnd(-.07, .07)], [u - .05, .60, .8], vary(pick(HEAVEN ? ['#4a4558', '#413c4f', '#544d62'] : ['#4a3d49', '#40343f', '#554450']), .14), [0, 0, rnd(-.008, .008)]); x += w; } }
{ const w = new THREE.Shape(); w.moveTo(-7, -1); w.lineTo(7, -1); w.lineTo(7, 10); w.lineTo(-7, 10); w.closePath(); w.holes.push(arc(HW, YS, YT, Y0, THREE.Path)); mesh(new THREE.ExtrudeGeometry(w, { depth: .3, bevelEnabled: false, curveSegments: 40 }), mat({ color: '#1d1a24', amp: .3 }), [0, 0, -1.2]); }
for (let z = -.4; z < 8; z += 1.35) for (let x = -7 + ((z * 2) % 2) * .4; x < 7; x += 1.8) box(stone, [x, Y0 - .33, z], [1.74, .3, 1.3], vary(HEAVEN ? '#4d475a' : '#4a3a42', .12));
{ const o = arc(HW + .62, YS, YT + .78, Y0 - .15); // zachodzi pod próg: otwór nie może dotykać brzegu
  o.holes.push(arc(HW, YS, YT, Y0, THREE.Path)); mesh(new THREE.ExtrudeGeometry(o, { depth: .75, bevelThickness: .06, bevelSize: .05, bevelOffset: -.05, bevelSegments: 2, curveSegments: 40 }), HEAVEN ? white : iron, [0, 0, -.7]); }
box(HEAVEN ? white : iron, [0, Y0 - .06, .2], [5.6, .2, 1.5], '#ffffff'); // próg
if (HEAVEN) {
  tube(blue, line(HW + .31, YS, YT + .39, .1), .06, undefined, undefined, false, 160); tube(white, line(HW + .06, YS, YT + .07, .12), .07, undefined, undefined, false, 160);
  for (const s of [-1, 1]) { const x = s * 3.3; // pilaster ze świetlówką
    mesh(slab(.72, 5.6, .6, .06), white, [x, Y0 + 2.8, -.1]); mesh(slab(.98, .32, .85, .05), white, [x, 8.0, -.05]); mesh(slab(.88, .16, .76, .05), blue, [x, 7.75, -.05]); mesh(slab(1, .36, .85, .05), white, [x, Y0 + .18, -.05]);
    mesh(slab(.32, 4.4, .08, .14), blue, [x, 5.15, .23]); cyl(glow('#9fd0ff', 1), [x, 3.15, .34], [x, 7.15, .34], .075, '#ffffff'); for (const y of [3.05, 7.25]) cyl(steel, [x, y - .12, .34], [x, y + .12, .34], .115, '#ffffff'); }
  mesh(new THREE.CylinderGeometry(.62, .62, .28, 48), blue, [0, YT + .22, .2], [1.57, 0, 0]); mesh(new THREE.TorusGeometry(.62, .07, 12, 60), white, [0, YT + .22, .34]); emblem(steel, [0, YT + .24, .42], .42, G.f);
  // lilie w donicy, automat z numerkami, sznur kolejki
  mesh(new THREE.LatheGeometry([[0, 0], [.3, 0], [.38, .55], [.44, .6], [.40, .66], [0, .6]].map((p) => new THREE.Vector2(...p)), 32), white, [-3.95, Y0 - .18, 1.35]);
  for (let i = 0; i < 9; i++) { const a = i / 9 * 6.28, h = 1.0 + rnd(0, .8), e = [-3.95 + Math.cos(a) * .55, Y0 + .4 + h, 1.35 + Math.sin(a) * .35]; tube(leaf, [[-3.95, Y0 + .4, 1.35], [-3.95 + Math.cos(a) * .2, Y0 + .4 + h * .6, 1.35], e], .03);
    if (i % 2) for (let k = 0; k < 5; k++) { const b = k / 5 * 6.28; const o = mesh(new THREE.SphereGeometry(1, 12, 8), petal, [e[0] + Math.cos(b) * .1, e[1] + .1, e[2] + Math.sin(b) * .1], [0, -b, .7]); o.scale.set(.055, .2, .09); } else { const o = mesh(new THREE.SphereGeometry(1, 12, 8), leaf, [e[0], e[1] - .1, e[2]], [0, a, -.9]); o.scale.set(.06, .42, .14); } }
  mesh(slab(.62, 1.05, .4, .1), white, [4.05, 4.5, .5]); mesh(slab(.5, .3, .08, .05), blue, [4.05, 4.78, .72]); box(paper, [4.05, 4.12, .8], [.3, .42, .03], '#f4f0fa', [-.25, 0, .04]); cyl(steel, [4.05, Y0 - .1, .45], [4.05, 4.0, .45], .07, '#ffffff'); mesh(new THREE.CylinderGeometry(.32, .38, .1, 32), steel, [4.05, Y0 - .1, .45]);
} else {
  for (let i = 0; i < 34; i++) { const p = line(HW + .31, YS, YT + .39, .1)[Math.floor(i * 4.35)]; if (p) rivet(steel, p[0], p[1], .13, .075); }
  tube(copper, line(HW + .60, YS, YT + .76, .05), .13, undefined, undefined, false, 160); tube(lac, line(HW + .05, YS, YT + .06, .12), .07, undefined, undefined, false, 160);
  // godło nad szczytem, dwie czerwone latarnie
  mesh(new THREE.CylinderGeometry(.62, .70, .3, 6), iron, [0, YT + .22, .25], [1.57, 0, 0]); mesh(new THREE.CylinderGeometry(.5, .5, .06, 40), lac, [0, YT + .22, .42], [1.57, 0, 0]); fork(steel, [0, YT + .20, .50], .46);
  for (const s of [-1, 1]) { const x = s * 3.42; cyl(iron, [x, 7.55, -.3], [x, 7.55, .55], .06, '#ffffff'); cyl(iron, [x, 7.0, .55], [x, 7.6, .55], .03, '#ffffff'); mesh(new THREE.ConeGeometry(.36, .3, 6), iron, [x, 6.95, .55]); mesh(new THREE.CylinderGeometry(.2, .24, .72, 20), glow('#ff6a2c', 1), [x, 6.45, .55]);
    for (let i = 0; i < 6; i++) { const a = i / 6 * 6.28 + .5; cyl(iron, [x + Math.cos(a) * .29, 6.05, .55 + Math.sin(a) * .29], [x + Math.cos(a) * .29, 6.85, .55 + Math.sin(a) * .29], .028, '#ffffff'); } mesh(new THREE.CylinderGeometry(.33, .25, .14, 6), iron, [x, 6.02, .55]); }
  // rury z manometrem i zaworem po prawej, teczki po lewej
  tube(copper, [[3.5, Y0 - .2, .3], [3.5, 3.9, .3], [3.6, 4.4, .3], [4.1, 4.6, .3], [6, 4.6, .3]], .17, undefined, undefined, false, 80); tube(iron, [[4.15, Y0 - .2, .2], [4.15, 3.2, .2], [4.35, 3.65, .2], [6, 3.7, .2]], .12, undefined, undefined, false, 80);
  for (const y of [2.7, 3.7]) cyl(steel, [3.5, y - .08, .3], [3.5, y + .08, .3], .24, '#ffffff');
  mesh(new THREE.CylinderGeometry(.36, .36, .16, 40), iron, [3.5, 4.95, .5], [1.57, 0, 0]); mesh(new THREE.CylinderGeometry(.29, .29, .03, 40), paper, [3.5, 4.95, .6], [1.57, 0, 0]); box(lac, [3.56, 5.02, .63], [.045, .28, .02], '#ffffff', [0, 0, -.7]); cyl(iron, [3.5, 4.2, .35], [3.5, 4.7, .45], .06, '#ffffff');
  let y = Y0 - .18; for (let i = 0; i < 9; i++) { const h = rnd(.13, .22), t = -4.0 + rnd(-.12, .12), a = rnd(-.2, .2); box(i % 3 ? paper : lac, [t, y + h / 2, 1.0], [1.15, h, .85], pick(['#d8b5b5', '#c7a0a0', '#e6caca']), [0, a, 0]); box(lac, [t, y + h, 1.0], [1.2, .035, .9], '#ffffff', [0, a, 0]); y += h + .02; }
  mesh(new THREE.CylinderGeometry(.13, .15, .3, 24), paper, [-4.05, y + .16, 1.1]); mesh(new THREE.SphereGeometry(.06, 10, 10), glow('#ffb060', 1), [-4.05, y + .38, 1.1]);
}

// ---------- skrzydło ----------
/** „?” wycięte w skrzydle: żar za szybą w nitowanej żelaznej ramie; ten sam kształt co węzeł trasy (route_nodes_c/scene.js, mystery). */
function question(X) {
  const K = .092, CY = 4.93, c = new THREE.CatmullRomCurve3([[-9.4, -8.6], [-8, -14.6], [-.4, -18.2], [7.8, -15], [9.6, -8.4], [5.4, -2], [1, 2.4], [.2, 9]].map(([x, y]) => V([X + x * K, CY - y * K, 0])), false, 'centripetal');
  const band = (w, e) => { const L = [], R = []; for (let i = 0; i <= 80; i++) { const p = c.getPoint(i / 80), d = c.getTangent(i / 80), o = i === 0 ? -e : i === 80 ? e : 0; L.push([p.x + d.x * o - d.y * w, p.y + d.y * o + d.x * w]); R.push([p.x + d.x * o + d.y * w, p.y + d.y * o - d.x * w]); }
    const s = new THREE.Shape(); [...L, ...R.reverse()].forEach(([x, y], i) => (i ? s.lineTo(x, y) : s.moveTo(x, y))); return s; };
  const put = (s, m, d, z, b) => mesh(new THREE.ExtrudeGeometry(s, { depth: d, bevelThickness: b, bevelSize: b, bevelOffset: -b, bevelSegments: 2, curveSegments: 12 }), m, [0, 0, z]);
  put(band(.43, .14), iron, .14, 0, .05); put(band(.235, 0), glow('#ff5a1c', 1), .02, .20, 0); put(band(.13, -.02), glow('#ffb060', 1), .02, .23, 0);
  const at = [X + .2 * K, CY - 17 * K];
  mesh(new THREE.CylinderGeometry(.40, .43, .2, 40), iron, [...at, .08], [1.57, 0, 0]); mesh(new THREE.CircleGeometry(.235, 40), glow('#ff5a1c', 1), [...at, .21]); mesh(new THREE.CircleGeometry(.14, 40), glow('#ffb060', 1), [...at, .23]);
  for (let i = 0; i < 9; i++) { const t = .03 + i * .115, p = c.getPoint(t), d = c.getTangent(t); for (const s of [-1, 1]) rivet(steel, p.x + d.y * .335 * s, p.y - d.x * .335 * s, .2, .045); }
}
function door(n, a) {
  group(n); const g = G[n]; const X = HW; // zawias w x = -HW: geometria przesunięta o +HW, grupa obrócona
  const w = HW - .02, sh = arc(w, YS, YT - .03, Y0 + .04, THREE.Shape, X), hy = 5.5, hr = HEAVEN ? .78 : M === 'mystery' ? .01 : .86;
  const hole = new THREE.Path(); hole.absarc(X, hy, hr, 0, 6.2832, true); sh.holes.push(hole);
  mesh(new THREE.ExtrudeGeometry(sh, { depth: .22, bevelThickness: .03, bevelSize: .03, bevelOffset: -.03, bevelSegments: 2, curveSegments: 40 }), HEAVEN ? paint : wood, [0, 0, -.22]);
  if (HEAVEN) {
    mesh(new THREE.CircleGeometry(hr, 48), glow('#a9d2ff', .85), [X, hy, -.1]); mesh(new THREE.TorusGeometry(hr, .10, 14, 72), white, [X, hy, .04]); mesh(new THREE.TorusGeometry(hr - .14, .03, 10, 72), blue, [X, hy, .02]);
    for (let i = 0; i < 4; i++) { const b = i * Math.PI / 4; cyl(white, [X - Math.cos(b) * hr, hy - Math.sin(b) * hr, 0], [X + Math.cos(b) * hr, hy + Math.sin(b) * hr, 0], .03, '#ffffff'); }
    emblem(steel, [X, hy, .08], .36, g);
    for (const s of [-1, 1]) for (const [y, h] of [[3.18, 1.35]]) { mesh(slab(1.45, h, .10, .06), white, [X + s * .88, y, .02]); mesh(slab(1.2, h - .25, .12, .05), inset, [X + s * .88, y, .03]); }
    mesh(slab(3.3, .2, .12, .05), blue, [X, 4.32, .03]); mesh(slab(1.0, .30, .1, .04), steel, [X, 4.32, .10]); mesh(slab(.74, .09, .06, .03), iron, [X, 4.32, .15]); // szczelina na wnioski
    mesh(slab(.20, .80, .08, .06), steel, [X + 1.62, 4.95, .06]); tube(steel, [[X + 1.62, 5.05, .08], [X + 1.62, 5.05, .28], [X + 1.30, 5.03, .30], [X + 1.12, 4.99, .28]], .05); mesh(new THREE.SphereGeometry(.05, 12, 10), iron, [X + 1.62, 4.72, .12]);
  } else {
    for (let i = -2; i <= 2; i++) box(woodD, [X + i * .72 + .36, 4.0, .005], [.05, 3.4, .06], '#ffffff');
    if (M === 'mystery') question(X); else {
    mesh(new THREE.CircleGeometry(hr, 48), glow('#ff5a1c', 1), [X, hy, -.12]); mesh(new THREE.CircleGeometry(hr * .62, 48), glow('#ffb060', 1), [X, hy - .22, -.11]);
    mesh(new THREE.TorusGeometry(hr + .04, .17, 16, 72), iron, [X, hy, .05]); mesh(new THREE.TorusGeometry(hr + .24, .05, 12, 72), copper, [X, hy, .04]);
    for (let i = 0; i < 10; i++) { const b = i * .6283; rivet(steel, X + Math.cos(b) * (hr + .04), hy + Math.sin(b) * (hr + .04), .22, .065); }
    for (let i = -2; i <= 2; i++) { const L = Math.sqrt(hr * hr - (i * .30) ** 2); cyl(iron, [X + i * .30, hy - L, .04], [X + i * .30, hy + L, .04], .045, '#ffffff'); }
    fork(steel, [X - .75, 3.65, .10], .62);
    }
    for (const y of M === 'mystery' ? [2.72] : [2.72, 4.45]) { mesh(slab(3.8, .34, .12, .04), iron, [X, y, .05]); for (let i = 0; i < 7; i++) rivet(steel, X - 1.65 + i * .55, y, .13, .07); }
    // zawór zamiast klamki
    cyl(steel, [X + 1.18, 3.6, .02], [X + 1.18, 3.6, .34], .09, '#ffffff'); mesh(new THREE.TorusGeometry(.42, .07, 12, 40), lac, [X + 1.18, 3.6, .34]); for (let i = 0; i < 3; i++) { const b = i * Math.PI / 3 + .3; cyl(lac, [X + 1.18 - Math.cos(b) * .4, 3.6 - Math.sin(b) * .4, .34], [X + 1.18 + Math.cos(b) * .4, 3.6 + Math.sin(b) * .4, .34], .04, '#ffffff'); } mesh(new THREE.SphereGeometry(.11, 16, 12), steel, [X + 1.18, 3.6, .38]);
  }
  g.position.set(-HW, 0, ZD); g.rotation.y = a;
}
ANG.forEach((a, i) => door('d' + i, a));

// ---------- łańcuch z kłódką (wspólny dla obu firm) ----------
if (!HEAVEN) {
  group('k');
  for (const [p, q] of [[[-2.35, 5.0], [2.35, 3.55]], [[-2.35, 3.45], [2.35, 5.1]]]) for (let i = 0, N = 17; i <= N; i++) { const t = i / N, x = p[0] + (q[0] - p[0]) * t, y = p[1] + (q[1] - p[1]) * t - .22 * Math.sin(Math.PI * t), an = Math.atan2(q[1] - p[1], q[0] - p[0]) - .14 * Math.cos(Math.PI * t);
    const o = mesh(new THREE.TorusGeometry(.13, .042, 10, 24), steel, [x, y, .45 + (p[1] > 4 ? .08 : 0)], [i % 2 ? 1.2 : 0, 0, 0]); o.rotation.set(0, 0, 0); o.rotateZ(an); if (i % 2) o.rotateX(1.15); o.scale.set(1.45, 1, 1); }
  for (const x of [-2.42, 2.42]) for (const y of [x < 0 ? 5.02 : 5.12, x < 0 ? 3.43 : 3.53]) { mesh(new THREE.CylinderGeometry(.24, .28, .14, 6), iron, [x, y, .42], [1.57, 0, 0]); mesh(new THREE.TorusGeometry(.14, .045, 10, 28), steel, [x, y, .56]); rivet(steel, x, y, .5, .07); } // kotwy w futrynie
  mesh(slab(1.0, .84, .34, .12), iron, [0, 3.55, .75]); mesh(slab(.8, .64, .1, .08), steel, [0, 3.55, .93]); tube(steel, [[-.3, 3.9, .75], [-.3, 4.25, .75], [-.18, 4.5, .75], [0, 4.58, .75], [.18, 4.5, .75], [.3, 4.25, .75], [.3, 3.9, .75]], .075);
  mesh(new THREE.CylinderGeometry(.09, .09, .04, 20), iron, [0, 3.62, 1.0], [1.57, 0, 0]); box(iron, [0, 3.46, 1.0], [.07, .24, .04], '#ffffff');
}
export const SPAN = 8, ZC = 0;
const key = [[-4, 11, 10, 60, 1.2]], a = HEAVEN ? [[-3.3, 5.2, 1.1, 10, .9], [3.3, 5.2, 1.1, 10, .9], [0, 5.8, 1.6, 5, .5]] : [[-3.42, 6.4, 1.3, 11, .4], [3.42, 6.4, 1.3, 11, .4], [0, 5.6, 1.4, 6, .5]];
export const LIGHTS = Object.fromEntries(['f', 'd0', 'd1', 'd2', 'd3', 'd4', 'k'].map((n) => [n, { key, a }]));
