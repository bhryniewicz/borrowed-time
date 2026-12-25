// POMIESZCZENIE B – nawiedzone archiwum. To jedyny plik wymieniany przy nowym piętrze (razem z LIGHTS).
import { THREE, scene, mat, glow, box, cyl, mesh, X, Y, F, rnd, pick, vary, canvasTex } from './kit.js';

const stone = mat({ scale: [2.6, 3.2, 3], amp: .7, bump: .35, rough: .95 });
const woodV = mat({ scale: [22, 1.6, 22], amp: .6, bump: .12, rough: .75, tint: '#c0a8a8' });
const woodH = mat({ scale: [1.6, 22, 22], amp: .6, bump: .12, rough: .75, tint: '#c0a8a8' });
const plank = mat({ scale: [9, 9, 9], amp: .5, bump: .1, rough: .72 });
const iron = mat({ scale: [5, 5, 5], amp: .55, bump: .2, rough: .55, metal: .35, tint: '#d8a494' });
const paper = mat({ scale: [6, 6, 6], amp: .3, bump: .1, side: THREE.DoubleSide });
const leather = mat({ scale: [14, 5, 14], amp: .55, bump: .12, rough: .8 });
const C = { stone: '#5d5768', stoneD: '#443f50', wood: '#4d3536', woodD: '#36272b', iron: '#4a4a58', ironD: '#2e2d38',
  bone: '#b9a89c', blood: '#7a2433', plum: '#4b3450', slate: '#454a60', moss: '#43523f', brown: '#5c4238' };
const BIND = [C.blood, C.plum, C.plum, C.slate, C.slate, C.moss, C.brown, C.brown, '#6d5f5c'];

// ---------- ściana ----------
function stones(x0, x1, y0, y1, z = 0) {
  let r = 0;
  for (let y = y0; y < y1 - .02; r++) {
    const h = Math.min(.34, y1 - y); let x = x0 - (r % 2 ? .35 : 0) - rnd(0, .1);
    while (x < x1) {
      const w = rnd(.55, .85), a = Math.max(x, x0), b = Math.min(x + w, x1);
      if (b - a > .05) box(stone, [(a + b) / 2, y + h / 2, z - .15 + rnd(-.018, .018)], [b - a - .022, h - .022, .3], vary(C.stone, .2));
      x += w;
    }
    y += h;
  }
  box(stone, [(x0 + x1) / 2, (y0 + y1) / 2, z - .22], [x1 - x0, y1 - y0, .3], '#221f2a');
}
function wainscot(x0, x1, h = 1.3) {
  box(woodH, [(x0 + x1) / 2, h / 2, .02], [x1 - x0, h, .06], C.woodD);
  box(woodH, [(x0 + x1) / 2, h + .03, .08], [x1 - x0, .09, .18], C.wood);
  box(woodH, [(x0 + x1) / 2, .11, .07], [x1 - x0, .22, .1], C.woodD);
  const n = Math.max(1, Math.round((x1 - x0) / .5)), w = (x1 - x0) / n;
  for (let i = 0; i <= n; i++) box(woodV, [x0 + i * w, h / 2, .07], [.09, h, .06], vary(C.wood));
  for (let i = 0; i < n; i++) box(woodV, [x0 + (i + .5) * w, h / 2 + .06, .055], [w - .2, h - .42, .04], vary(C.wood));
}
function pilaster(px, w = .46) {
  const x = X(px);
  for (let y = .4, i = 0; y < 3; y += .36, i++) box(stone, [x, y + .17, .13], [w - .05 + (i % 2) * .03, .345, .3], vary(C.stone, .15));
  box(stone, [x, .2, .18], [w + .18, .4, .42], vary(C.stone)); box(stone, [x, .43, .16], [w + .08, .07, .36], C.stone);
  box(stone, [x, 2.86, .17], [w + .1, .1, .4], C.stone); box(stone, [x, 3.05, .2], [w + .22, .3, .46], vary(C.stone));
}
stones(X(300), X(1010), 1.3, 3.4); stones(X(1206), X(1600), 0, 3.4); stones(X(-40), X(74), 0, 3.4); stones(X(271), X(305), 0, 3.4);
wainscot(X(340), X(1600));

// ---------- winda (wejście stworów) ----------
const LX = X(172), LR = .985, LS = 1.62;
{
  const s = new THREE.Shape(); s.moveTo(X(-40), -.3); s.lineTo(X(305), -.3); s.lineTo(X(305), 3.4); s.lineTo(X(-40), 3.4);
  const hole = new THREE.Path(); hole.moveTo(LX - LR, -.1); hole.lineTo(LX - LR, LS); hole.absarc(LX, LS, LR, Math.PI, 0, true); hole.lineTo(LX + LR, -.1);
  s.holes.push(hole);
  mesh(new THREE.ExtrudeGeometry(s, { depth: .3, bevelEnabled: false, curveSegments: 32 }), stone, [0, 0, -.32], [0, 0, 0], C.stoneD);
  for (let i = 0; i < 13; i++) { const a = Math.PI * (i + .5) / 13, r = LR + .15; box(stone, [LX + Math.cos(a) * r, LS + Math.sin(a) * r, .03], [.3, .255, .24 + (i === 6 ? .1 : 0)], vary(C.stone, .15), [0, 0, a]); }
  for (const k of [-1, 1]) for (let y = 0, i = 0; y < LS - .05; y += .325, i++) box(stone, [LX + k * (LR + .15 + (i % 2) * .03), y + .16, .03], [.3 + (i % 2) * .06, .305, .24], vary(C.stone, .15));
  // szyb i kabina
  const B = -1.9;
  for (let y = 0; y < 3; y += .3) for (let x = -1.2; x < 1.2; x += .6) box(stone, [LX + x + .3 + ((y / .3) % 2) * .2, y + .15, B], [.57, .28, .2], vary('#1c1c25', .3));
  for (const k of [-1, 1]) box(stone, [LX + k * 1.15, 1.5, -1], [.2, 3.2, 1.8], C.stoneD);
  box(iron, [LX, 2.75, -1], [2.2, .2, 1.8], C.ironD);
  for (let i = 0; i < 12; i++) box(iron, [LX, .02, -.1 - i * .15], [2, .04, .09], C.iron);
  box(iron, [LX, .05, -.02], [2, .1, .1], C.iron);
  for (const x of [-.55, -.42, .5]) cyl(iron, [LX + x, 0, -1.6], [LX + x, 2.7, -1.6], .025, C.iron);
  // koło ciągowe
  mesh(new THREE.TorusGeometry(.42, .06, 8, 28), iron, [LX + .05, 2.05, -1.55], [0, 0, 0], C.iron);
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 4; cyl(iron, [LX + .05 + Math.cos(a) * .4, 2.05 + Math.sin(a) * .4, -1.55], [LX + .05 - Math.cos(a) * .4, 2.05 - Math.sin(a) * .4, -1.55], .03, C.iron); }
  // krata harmonijkowa, odsunięta w lewo
  const g0 = LX - LR + .02, gw = .098, z = -.02;
  for (let i = 0; i < 8; i++) {
    const x = g0 + i * gw, top = LS + Math.sqrt(Math.max(0, LR * LR - (x - LX) ** 2)) - .03;
    cyl(iron, [x, 0, z], [x, top, z], .015, C.iron);
    if (i < 7) for (let y = .08; y < top - .3; y += .3) { cyl(iron, [x, y, z + .03], [x + gw, y + .3, z + .03], .01, C.iron); cyl(iron, [x + gw, y, z + .02], [x, y + .3, z + .02], .01, C.iron); }
  }
  box(iron, [g0 + 7.3 * gw, 1.2, z + .02], [.07, 2.3, .07], C.iron); box(iron, [g0 + 7.3 * gw + .06, 1.05, z + .06], [.05, .26, .05], C.bone);
  cyl(iron, [LX - LR, LS + .01, z - .05], [LX + LR, LS + .01, z - .05], .035, C.iron);
  // wskaźnik pięter
  const dial = new THREE.CylinderGeometry(.33, .36, .1, 32, 1, false, -Math.PI / 2, Math.PI); dial.rotateX(Math.PI / 2); dial.rotateZ(Math.PI);
  const half = (r, d) => { const h = new THREE.Shape(); h.moveTo(-r, 0); h.lineTo(r, 0); h.absarc(0, 0, r, 0, Math.PI); return new THREE.ExtrudeGeometry(h, { depth: d, bevelEnabled: false, curveSegments: 24 }); };
  mesh(half(.44, .14), iron, [LX, 2.8, .1], [0, 0, 0], C.iron); box(iron, [LX, 2.78, .2], [1.0, .08, .22], C.iron);
  mesh(half(.35, .03), paper, [LX, 2.83, .23], [0, 0, 0], '#85786f');
  for (let i = 0; i < 9; i++) { const a = Math.PI * (i / 8) * .86 + .22; box(iron, [LX + Math.cos(a) * .29, 2.84 + Math.sin(a) * .29, .27], [.07, .022, .01], '#191820', [0, 0, a]); }
  box(iron, [LX - .08, 2.94, .28], [.28, .035, .02], C.blood, [0, 0, 2.2]);
}
for (const p of [18, 322, 612, 984, 1232, 1424]) pilaster(p);

// ---------- rury ----------
const flange = (x, y, z, v) => v ? cyl(iron, [x, y - .04, z], [x, y + .04, z], .125, C.iron) : cyl(iron, [x - .04, y, z], [x + .04, y, z], .125, C.iron);
cyl(iron, [X(330), 3.12, .5], [X(1600), 3.12, .5], .075, C.iron); cyl(iron, [X(330), 2.9, .46], [X(1240), 2.9, .46], .045, C.ironD);
for (const p of [345, 520, 690, 860, 1040, 1180, 1390]) flange(X(p), 3.12, .5);
const wheel = (x, y, z, r = .15) => { mesh(new THREE.TorusGeometry(r, .024, 8, 24), iron, [x, y, z], [0, 0, 0], C.blood); for (let i = 0; i < 3; i++) { const a = i * Math.PI / 3 + .3; cyl(iron, [x + Math.cos(a) * r, y + Math.sin(a) * r, z], [x - Math.cos(a) * r, y - Math.sin(a) * r, z], .014, C.blood); } cyl(iron, [x, y, z - .2], [x, y, z + .03], .03, C.iron); };
for (const [p, y1] of [[1020, .0], [1200, .0]]) { cyl(iron, [X(p), y1, .34], [X(p), 3.12, .34], .055, C.iron); for (const y of [.5, 1.5, 2.5]) flange(X(p), y, .34, 1); }
wheel(X(1200), 1.95, .5); wheel(X(1020), 1.0, .5, .12);

// ---------- szafy kartoteczne ----------
function catalog(x0, x1, h, cols, rows, d = .55) {
  const w = x1 - x0; box(woodH, [(x0 + x1) / 2, h / 2 + .08, d / 2 + .1], [w, h, d], C.woodD);
  box(woodH, [(x0 + x1) / 2, .06, d / 2 + .1], [w + .05, .12, d + .06], C.woodD); box(woodH, [(x0 + x1) / 2, h + .1, d / 2 + .12], [w + .08, .07, d + .1], C.wood);
  const cw = (w - .08) / cols, rh = (h - .1) / rows;
  for (let i = 0; i < cols; i++) for (let j = 0; j < rows; j++) {
    const open = rnd() < .1 ? rnd(.12, .3) : 0, x = x0 + .04 + (i + .5) * cw, y = .14 + (j + .5) * rh, z = d + .1 + open;
    if (open) { box(paper, [x, y + .02, z - open / 2], [cw - .06, rh - .06, open], vary(C.bone)); }
    box(woodH, [x, y, z + .01], [cw - .025, rh - .025, .04], vary(C.wood, .22));
    box(paper, [x, y + rh * .14, z + .035], [cw * .5, rh * .3, .012], vary('#94857b', .2));
    box(iron, [x, y - rh * .2, z + .05], [cw * .28, .03, .04], C.iron);
  }
}
catalog(X(352), X(466), 1.72, 4, 8); catalog(X(472), X(584), 1.42, 4, 6);
const stackBooks = (x, y, z, n, w = .34) => { for (let i = 0; i < n; i++) { const h = rnd(.05, .09); box(leather, [x + rnd(-.03, .03), y + h / 2, z], [w * rnd(.85, 1.1), h, .3], vary(pick(BIND)), [0, rnd(-.2, .2), 0]); box(paper, [x, y + h / 2, z + .02], [w * .8, h * .6, .29], C.bone); y += h; } return y; };
stackBooks(X(380), 1.88, .4, 4); box(leather, [X(435), 2.0, .4], [.36, .26, .36], C.brown, [0, .15, 0]); box(paper, [X(435), 2.02, .59], [.16, .1, .01], C.bone, [0, .15, 0]);
stackBooks(X(500), 1.57, .4, 6); stackBooks(X(548), 1.57, .4, 3, .3);
// zegar
{
  const x = X(400), y = 2.62, z = .2;
  mesh(new THREE.CylinderGeometry(.33, .36, .2, 8), woodV, [x, y, z], [Math.PI / 2, Math.PI / 8, 0], C.wood);
  mesh(new THREE.CylinderGeometry(.24, .24, .04, 30), paper, [x, y, z + .11], [Math.PI / 2, 0, 0], '#a8988c');
  for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; box(iron, [x + Math.cos(a) * .2, y + Math.sin(a) * .2, z + .135], [.05, .016, .01], '#1b1a1d', [0, 0, a]); }
  box(iron, [x + .03, y + .06, z + .15], [.15, .026, .012], '#1b1a1d', [0, 0, 1.1]); box(iron, [x - .07, y + .02, z + .15], [.18, .018, .012], C.blood, [0, 0, 2.8]);
}

const EYES = [[728, 1.99], [905, .79]];
// ---------- regał z segregatorami ----------
function shelf(x0, x1, h, rows, d = .48) {
  const w = x1 - x0, z = d / 2 + .08; box(woodV, [(x0 + x1) / 2, h / 2, .1], [w, h, .04], '#1f181d');
  const cols = Math.max(1, Math.round(w / 1)); for (let i = 0; i <= cols; i++) box(woodV, [x0 + w * i / cols, h / 2, z], [.08, h, d], vary(C.wood));
  box(woodH, [(x0 + x1) / 2, h + .04, z + .03], [w + .16, .12, d + .1], C.wood); box(woodH, [(x0 + x1) / 2, .09, z], [w, .18, d], C.woodD);
  const rh = (h - .2) / rows;
  for (let j = 0; j < rows; j++) {
    const y = .2 + j * rh; box(woodH, [(x0 + x1) / 2, y - .02, z], [w, .05, d], C.wood);
    for (let c = 0; c < cols; c++) {
      let x = x0 + w * c / cols + .06; const e = x0 + w * (c + 1) / cols - .06, mode = rnd();
      if (mode < .16) { stackBooks(x + .25, y, z, 4, .4); x += .55; } else if (mode < .3) { for (let k = 0; k < 2; k++) { box(leather, [x + .19, y + .15, z + .02], [.36, .29, .38], vary(C.brown)); box(paper, [x + .19, y + .17, z + .215], [.16, .1, .01], C.bone); x += .4; } }
      while (x < e - .08) {
        const ey = EYES.find(([p, q]) => Math.abs(X(p) - x) < .19 && Math.abs(q - y - .18) < .12); if (ey) { x = X(ey[0]) + .2; continue; }
        const bw = rnd(.065, .12), bh = Math.min(rh - .09, rnd(.3, .42)); if (rnd() < .08) { x += rnd(.08, .22); continue; }
        const lean = rnd() < .1 ? rnd(-.18, .18) : rnd(-.015, .015), col = vary(pick(BIND), .25), bz = z + rnd(-.02, .05);
        box(leather, [x + bw / 2, y + bh / 2, bz], [bw - .008, bh, .34], col, [0, 0, lean]);
        if (rnd() < .75) box(paper, [x + bw / 2, y + bh * .68, bz + .172], [bw * .62, bh * .26, .006], vary('#8d8076', .2), [0, 0, lean]);
        else box(iron, [x + bw / 2, y + bh * .25, bz + .172], [bw * .5, .02, .01], C.iron);
        x += bw;
      }
    }
  }
}
shelf(X(645), X(952), 2.62, 6); shelf(X(1452), X(1560), 2.6, 6);
// drabina
{ const a = [X(872), 0, 1.05], b = [X(850), 2.75, .62]; for (const k of [-.2, .2]) cyl(woodV, [a[0] + k, a[1], a[2]], [b[0] + k, b[1], b[2]], .034, '#94706a'); for (let i = 1; i < 9; i++) { const t = i / 9, x = a[0] + (b[0] - a[0]) * t, y = 2.75 * t, z = 1.05 - .43 * t; cyl(woodH, [x - .2, y, z], [x + .2, y, z], .024, '#94706a'); } }

// ---------- witraż ----------
{
  const x = X(1108), w = .6, y0 = 1.32, sp = 2.2;
  const arch = (r, p = new THREE.Shape()) => { p.moveTo(-r, y0); p.lineTo(-r, sp); p.quadraticCurveTo(-r * .85, sp + r * 1.05, 0, sp + r * 1.5); p.quadraticCurveTo(r * .85, sp + r * 1.05, r, sp); p.lineTo(r, y0); p.closePath(); return p; };
  const wall = new THREE.Shape(); wall.moveTo(X(1008) - x, 1.3); wall.lineTo(X(1208) - x, 1.3); wall.lineTo(X(1208) - x, 3.4); wall.lineTo(X(1008) - x, 3.4); wall.holes.push(arch(w, new THREE.Path()));
  mesh(new THREE.ExtrudeGeometry(wall, { depth: .3, bevelEnabled: false }), stone, [x, 0, -.3], [0, 0, 0], C.stoneD);
  const fr = arch(w + .13); fr.holes.push(arch(w, new THREE.Path())); mesh(new THREE.ExtrudeGeometry(fr, { depth: .14, bevelEnabled: false }), stone, [x, 0, 0], [0, 0, 0], C.stone);
  box(stone, [x, y0 - .02, .12], [1.55, .12, .32], C.stone);
  const T = canvasTex(512, 900, (g, W, H) => {
    const cx = W / 2, pal = ['#3b3f63', '#31345a', '#463b63', '#2b3150', '#54406a', '#3a4a5e']; g.fillStyle = '#14131c'; g.fillRect(0, 0, W, H);
    const cell = 64; for (let j = -1; j < 15; j++) for (let i = 0; i < 9; i++) { const X0 = i * cell + (j % 2 ? cell / 2 : 0) - cell / 2, Y0 = j * cell; g.fillStyle = pal[Math.floor(rnd(0, 6))]; g.beginPath(); g.moveTo(X0 + 32, Y0 - 28); g.lineTo(X0 + 61, Y0 + 32); g.lineTo(X0 + 32, Y0 + 92); g.lineTo(X0 + 3, Y0 + 32); g.fill(); }
    // rozeta: pieczęć z rogatym kielichem (motyw firmowy, bez napisu)
    const R = 170, cy = 400; g.fillStyle = '#14131c'; g.beginPath(); g.arc(cx, cy, R + 12, 0, 7); g.fill();
    for (let i = 0; i < 12; i++) { g.fillStyle = i % 2 ? '#6b2536' : '#4f2036'; g.beginPath(); g.moveTo(cx, cy); g.arc(cx, cy, R, i * Math.PI / 6 + .03, (i + 1) * Math.PI / 6 - .03); g.fill(); }
    g.fillStyle = '#14131c'; g.beginPath(); g.arc(cx, cy, 108, 0, 7); g.fill(); g.fillStyle = '#59506f'; g.beginPath(); g.arc(cx, cy, 98, 0, 7); g.fill();
    g.fillStyle = '#17141f'; g.beginPath(); g.arc(cx, cy + 14, 46, 0, 7); g.fill(); g.beginPath(); g.moveTo(cx - 46, cy + 8); g.quadraticCurveTo(cx - 74, cy - 30, cx - 52, cy - 70); g.quadraticCurveTo(cx - 44, cy - 28, cx - 16, cy - 26); g.lineTo(cx + 16, cy - 26); g.quadraticCurveTo(cx + 44, cy - 28, cx + 52, cy - 70); g.quadraticCurveTo(cx + 74, cy - 30, cx + 46, cy + 8); g.fill();
  });
  const p = mesh(new THREE.PlaneGeometry(1.25, 1.95), new THREE.MeshBasicMaterial({ map: T }), [x, 2.24, -.16]); p.castShadow = false;
  for (const k of [-.2, .2]) cyl(iron, [x + k, y0, -.1], [x + k, 2.95, -.1], .016, C.ironD); for (const y of [1.65, 2.05, 2.5]) cyl(iron, [x - .6, y, -.1], [x + .6, y, -.1], .016, C.ironD);
}
// ława pod oknem ze stertą akt
box(woodH, [X(1112), .5, .42], [1.25, .07, .42], C.wood); for (const k of [-.52, .52]) box(woodV, [X(1112) + k, .24, .42], [.09, .48, .36], C.woodD);
stackBooks(X(1070), .54, .42, 5, .36); box(leather, [X(1140), .69, .42], [.4, .28, .34], C.brown, [0, -.1, 0]); box(paper, [X(1140), .7, .6], [.18, .1, .01], C.bone, [0, -.1, 0]);

// ---------- piec na akta ----------
{
  const x = X(1326), d = .75;
  box(iron, [x, .92, d / 2], [1.16, 1.5, d], C.ironD); box(iron, [x, .1, d / 2], [1.3, .2, d + .12], C.iron); box(iron, [x, 1.7, d / 2], [1.28, .12, d + .1], C.iron); box(iron, [x, 1.83, d / 2], [.9, .16, d * .75], C.ironD);
  cyl(iron, [x, 1.85, .35], [x, 3.12, .35], .17, C.iron); for (const y of [2.05, 2.65]) cyl(iron, [x, y - .04, .35], [x, y + .04, .35], .215, C.iron);
  const s = new THREE.Shape(); s.moveTo(-.34, 0); s.lineTo(.34, 0); s.lineTo(.34, .42); s.absarc(0, .42, .34, 0, Math.PI); s.closePath();
  const f = mesh(new THREE.ShapeGeometry(s), glow('#ff3a22', 1.6), [x, .5, d + .012]); f.castShadow = false;
  const big = new THREE.Shape(); big.moveTo(-.44, -.1); big.lineTo(.44, -.1); big.lineTo(.44, .42); big.absarc(0, .42, .44, 0, Math.PI); big.closePath(); const h = new THREE.Path(); h.moveTo(-.34, 0); h.lineTo(.34, 0); h.lineTo(.34, .42); h.absarc(0, .42, .34, 0, Math.PI); h.closePath(); big.holes.push(h);
  mesh(new THREE.ExtrudeGeometry(big, { depth: .08, bevelEnabled: false }), iron, [x, .5, d], [0, 0, 0], C.iron);
  for (let i = -2; i <= 2; i++) box(iron, [x + i * .12, .88, d + .05], [.035, .78, .04], '#15141a'); for (const y of [.68, .98]) box(iron, [x, y, d + .05], [.68, .035, .04], '#15141a');
  for (const kx of [-.5, .5]) for (const y of [.35, .8, 1.25, 1.55]) cyl(iron, [x + kx, y, d], [x + kx, y, d + .03], .03, C.iron);
  mesh(new THREE.CylinderGeometry(.11, .11, .06, 24), iron, [x, 1.52, d + .02], [Math.PI / 2, 0, 0], C.iron); mesh(new THREE.CylinderGeometry(.085, .085, .02, 24), paper, [x, 1.52, d + .055], [Math.PI / 2, 0, 0], C.bone); box(iron, [x - .02, 1.54, d + .07], [.09, .014, .01], C.blood, [0, 0, 2.4]);
  // teczki czekające na spalenie
  stackBooks(X(1258), 0, 1.0, 6, .4);
}
// ---------- lampy gazowe ----------
const LAMPS = [[612, 1.98], [984, 1.98]];
for (const [p, y] of LAMPS) {
  const x = X(p), z = .52; cyl(iron, [x, y - .42, .25], [x, y + .2, .25], .025, C.iron); cyl(iron, [x, y - .32, .25], [x, y - .28, z], .025, C.iron); cyl(iron, [x, y - .3, z], [x, y - .14, z], .03, C.iron);
  cyl(iron, [x, y - .15, z], [x, y - .11, z], .1, C.iron); cyl(iron, [x, y + .18, z], [x, y + .22, z], .11, C.iron); cyl(iron, [x, y + .22, z], [x, y + .3, z], .05, C.iron);
  const f = mesh(new THREE.SphereGeometry(.055, 12, 12), glow('#ffb873', 2.4), [x, y, z]); f.scale.y = 1.7; f.castShadow = false;
  for (let i = 0; i < 4; i++) { const a = i * Math.PI / 2 + .78; cyl(iron, [x + Math.cos(a) * .095, y - .12, z + Math.sin(a) * .095], [x + Math.cos(a) * .095, y + .18, z + Math.sin(a) * .095], .009, C.iron); }
}

// ---------- podłoga: jodełka ----------
{
  box(stone, [0, -.06, 5], [24, .06, 12], '#121016'); const L = .8, w = .16, cols = ['#4a383e', '#43333b', '#51403f', '#3d3038', '#483b45'];
  const c = Math.SQRT1_2;
  for (let k = -60; k < 60; k++) for (let j = -9; j < 9; j++) for (const h of [0, 1]) {
    const u = k * w + j * 2 * L + (h ? L + w / 2 : L / 2), v = k * w + (h ? w - L / 2 : w / 2);
    const x = (u - v) * c, z = (u + v) * c + 5; if (Math.abs(x) > 9 || z < -.6 || z > 11) continue;
    box(plank, [x, rnd(-.03, -.022), z], [(h ? w : L) - .012, .05, (h ? L : w) - .012], vary(pick(cols), .2), [rnd(-.006, .006), -Math.PI / 4, rnd(-.006, .006)]);
  }
}
// chodnik firmowy
{
  const x0 = -3.95, x1 = 5.45, z0 = 1.95, z1 = 8.95, PX = 220, w = Math.round((x1 - x0) * PX), h = Math.round((z1 - z0) * PX);
  const T = canvasTex(w, h, (g, W, H) => {
    g.clearRect(0, 0, W, H); g.fillStyle = '#3f3340'; g.fillRect(0, 0, W, H);
    const fr = (d, t, c) => { g.strokeStyle = c; g.lineWidth = t; g.strokeRect(d, d, W - 2 * d, H - 2 * d); };
    fr(46, 92, '#5a2836'); fr(100, 12, '#86706c'); fr(16, 8, '#86706c'); fr(160, 8, '#6b3f4b');
    g.fillStyle = '#6b4a50'; for (let x = 60; x < W - 40; x += 74) for (const y of [57, H - 57]) { g.save(); g.translate(x, y); g.rotate(.785); g.fillRect(-11, -11, 22, 22); g.restore(); }
    for (let y = 130; y < H - 100; y += 74) for (const x of [57, W - 57]) { g.save(); g.translate(x, y); g.rotate(.785); g.fillRect(-11, -11, 22, 22); g.restore(); }
    // przygaszony splot: romby jak na adamaszku
    g.strokeStyle = '#4b3e4b'; g.lineWidth = 7; g.save(); g.beginPath(); g.rect(170, 170, W - 340, H - 340); g.clip(); g.beginPath(); for (let i = -H; i < W + H; i += 150) { g.moveTo(i, 0); g.lineTo(i + H * .62, H); g.moveTo(i, 0); g.lineTo(i - H * .62, H); } g.stroke(); g.restore();
    // wielka, ledwo widoczna pieczęć z nazwą
    g.save(); g.translate(W * .47, H / 2); g.scale(1, 1); g.strokeStyle = '#66525c'; g.lineWidth = 12; for (const r of [590, 400]) { g.beginPath(); g.arc(0, 0, r, 0, 7); g.stroke(); }
    g.fillStyle = '#6a5660'; g.font = '170px G'; g.textAlign = 'center'; const tx = 'UNDEVIL INC.  *  '.repeat(2).slice(0, 34); for (let i = 0; i < 34; i++) { g.save(); g.rotate(i / 34 * Math.PI * 2 - 1.05); g.fillText(tx[i], 0, -440); g.restore(); } g.restore();
    // przetarcia i strzępy
    for (let i = 0; i < 900; i++) { const r = rnd(8, 60); g.globalAlpha = rnd(.05, .16); g.fillStyle = rnd() < .55 ? '#241d29' : '#6a5a62'; g.beginPath(); g.ellipse(rnd(0, W), rnd(0, H), r * 2.4, r, 0, 0, 7); g.fill(); }
    g.globalAlpha = 1; g.globalCompositeOperation = 'destination-out'; for (let i = 0; i < 260; i++) { const s = Math.floor(rnd(0, 4)), t = rnd(0, 1), r = rnd(3, rnd(5, 26)); g.beginPath(); g.ellipse(s < 2 ? t * W : (s - 2) * W, s < 2 ? s * H : t * H, s < 2 ? r * 2 : r, s < 2 ? r : r * 2, 0, 0, 7); g.fill(); }
  });
  const m = mat({ scale: [5, 5, 5], amp: .4, bump: .15, rough: 1, map: T, alphaTest: .5 });
  mesh(new THREE.PlaneGeometry(x1 - x0, z1 - z0), m, [(x0 + x1) / 2, .02, (z0 + z1) / 2], [-Math.PI / 2, 0, 0]);
}
// papiery: gęsto przy szafach i w rogach, pusto na polu pułapek
{
  const sheet = (px, py, s = 1) => { const [x, z] = F(px, py); const g = new THREE.PlaneGeometry(.21 * s, .29 * s, 4, 5), a = g.attributes.position, k = rnd(-1, 1); for (let i = 0; i < a.count; i++) a.setZ(i, Math.abs(k) * .05 + k * a.getX(i) * a.getY(i) * 1.8); g.computeVertexNormals(); g.rotateX(-Math.PI / 2); mesh(g, paper, [x, .04, z], [0, rnd(0, 6.3), 0], vary('#a3948a', .15)); };
  const zones = [[330, 640, 345, 415, 17], [640, 960, 352, 405, 7], [1000, 1250, 372, 430, 10], [1180, 1400, 392, 430, 5], [20, 140, 620, 900, 9], [250, 420, 960, 1060, 6], [640, 1100, 1000, 1070, 6], [1150, 1390, 975, 1070, 9]];
  for (const [a, b, c, d, n] of zones) for (let i = 0; i < n; i++) sheet(rnd(a, b), rnd(c, d));
}
// przewrócone krzesło
{
  const [x, z] = F(1130, 408), g = new THREE.Group(), add = (s, p, r = [0, 0, 0]) => { const o = new THREE.Mesh(new THREE.BoxGeometry(...s), woodV.clone()); o.material.color.set('#94706a'); o.position.set(...p); o.rotation.set(...r); o.castShadow = o.receiveShadow = true; g.add(o); };
  for (const a of [-.2, .2]) { add([.05, .48, .05], [a, .24, .2]); add([.05, 1.02, .05], [a, .51, -.2], [.06, 0, 0]); } add([.48, .06, .46], [0, .49, 0]); for (const y of [.7, .85, .98]) add([.4, .07, .03], [0, y, -.19]); add([.4, .035, .035], [0, .2, .2]);
  g.rotation.set(0, .55, -Math.PI / 2 + .0); g.position.set(x - .4, .24, z); scene.add(g);
}
// kartki w powietrzu i oczy w szczelinach regału – „nawiedzone”
for (const [px, py, r] of [[712, 268, .5], [742, 232, 1.1], [768, 205, .2], [806, 188, 1.6], [776, 158, .8], [470, 150, .4]]) mesh(new THREE.PlaneGeometry(.19, .27), paper, [X(px), Y(py), .95], [.5 * Math.sin(r * 5), .8 * Math.cos(r * 7), r], '#a3948a');
for (const [px, py] of EYES) { box(woodV, [X(px), py, .3], [.3, .3, .3], '#0b0a0f'); for (const k of [-.055, .055]) { const e = mesh(new THREE.SphereGeometry(.024, 10, 8), glow('#7fe08a', 2.2), [X(px) + k, py - .02, .5]); e.scale.set(1.15, .8, 1); e.castShadow = false; } }
// skrzynie archiwalne przy lewej krawędzi
for (const [px, py, n] of [[22, 610, 3], [70, 690, 1], [-6, 745, 2]]) { const [x, z] = F(px, py); for (let i = 0; i < n; i++) { const r = rnd(-.2, .2); box(leather, [x + rnd(-.04, .04), .17 + i * .33, z], [.52, .3, .42], vary('#463439'), [0, r, 0]); box(leather, [x, .3 + i * .33, z], [.55, .06, .45], '#54403f', [0, r, 0]); box(paper, [x, .15 + i * .33, z + .22], [.2, .11, .015], C.bone, [0, r, 0]); } }

// Warstwy światła – renderowane osobno, mieszane dopiero w paint.py (kolory i siły tam).
// [x, y, z, siła, promień rozmycia cienia]
export const LIGHTS = {
  green: [[LX + .2, 1.05, -.8, 46, .14], [LX + .1, .8, 1.1, 7, .3]],
  warm: LAMPS.map(([p, y]) => [X(p), y + .05, .95, 14, .07]),
  red: [[X(1326), .95, 1.25, 16, .2]],
  cold: [[X(1108), 2.1, .7, 6, .3]],
};
