// ZATOR, wersja 5: zapchana masa jako gora ciezkiej, ociekajacej tkaniny; kaptur-paszcza na szczycie, szesc krzyczacych kapturow, okno z kolem zaworu, rury na plecach, rece-wypustki z rekawow.
import { THREE, tkanina, miekka, obrecz, kula, pret, rura, dodaj, nowaCzesc } from '/kit/kit.js';
export const KADR = await (await fetch('/fig/kadr.json')).json();
const V = (a) => new THREE.Vector3(...a);
const rozlej = (moc, bok, od = .70) => (p, u, v, F) => { const e = Math.pow(Math.max(0, (v - od) / (1 - od)), 1.7); p.x += Math.cos(u) * moc * e * (.5 + F) + bok * e; p.z += Math.sin(u) * moc * .45 * e; };
// krople: nitki szlamu z ciezka lza na koncu; l = [[x, y, z, dlugosc, grubosc], ...]
const krople = (l, k = 14) => miekka(l.map(([x, y, z, d, r]) => ({ g: 1, p: [[x, y, z, r * 1.25], [x + 2, y - d * .4, z + 8, r * .62], [x - 3, y - d * .8, z + 10, r * .75], [x - 3, y - d, z + 10, r * .98], [x - 3, y - d - r * 1.1, z + 10, 3]] })), { kf: k });
// --- 1 masa: jedna trojkatna gora, brzeg rozlany po posadzce
tkanina([[-30, 1560, -20, 170, 140], [-25, 1400, -10, 300, 210], [-10, 1200, 0, 430, 290], [0, 950, 10, 560, 350], [0, 620, 20, 660, 410], [0, 300, 30, 750, 460], [0, 80, 40, 850, 500], [0, -10, 40, 890, 510]], { poziom: true, nu: 2200, nv: 260, faldy: 15, drobne: .22, gl: [12, 92], skret: .02, luz: 1.9, ziarno: 5, strzepy: { n: 17, dl: .15, ostrosc: .7 }, ksztalt: rozlej(200, 0, .62) });
// --- 2 paszcza: kaptur z ostrolukowym otworem, zwisajace wargi, nitki szlamu w srodku. (x, y) = srodek otworu, s = skala
function pysk(x, y, z, s, { ziarno = 1, dx = 0, u = .25, ogien = 0, n = 9, dol = 1, szer = .118, d = [150, 235, 110], obr = 0 } = {}) {
  const q = (a, b, c, r, t) => [x + a * s, y + b * s, z + c * s, r * s, t * s];
  tkanina([q(dx * 1.0, 205, -50, 14, 14), q(dx * .8, 178, -34, 74, 72), q(dx * .4, 100, -10, 112, 112), q(0, 0, 0, 122, 126), q(0, -110, 0, 118, 116), q(0, -230 * dol, 10, 128, 96), q(0, -400 * dol, 20, 138, 84)], { poziom: true, nu: 900, nv: 200, faldy: n, drobne: .22, gl: [4 * s, 34 * s], luz: 1.5, ziarno, strzepy: { n: n + 1, dl: .42, ostrosc: .75 }, otwor: { u, szer, od: .12, do: .60, zamk: true } });
  kula(98 * s, [x, y + 10 * s, z - 10 * s], 'pustka', [1, 1.35, .8]);
  const cx = x + Math.cos(u * 6.2832) * 100 * s, f = z + 104 * s;
  const lo = (k) => { const q = Math.sin(ziarno * 12.9 + k * 78.2) * 43758.5; return q - Math.floor(q); };   // nitki szlamu w paszczy: trzy rozne, jedna rozciagnieta az do dolnej wargi
  miekka([[-40 + 50 * lo(1), 138, 262, 8], [(lo(3) > .5 ? 1 : -1) * (30 + 14 * lo(4)), 122, 85 + 75 * lo(5), 10]].map(([a, h, e, r]) => ({ g: 1, p: [[cx + a * s, y + h * s, f - 62 * s, r * s * 1.3], [cx + a * .9 * s, y + (h - e * .45) * s, f - 26 * s, r * s * .85], [cx + a * .7 * s, y + (h - e) * s, f - 30 * s, e > 200 ? r * s * 1.5 : 2]] })), { mat: 'szata', krok: 3 });
  const dl = Math.max(...d) * s, yb = y - 172 * s - dl;
  tkanina([[cx, y - 48 * s, f - 78 * s, 26 * s, 22 * s], [cx, y - 112 * s, f - 22 * s, 36 * s, 24 * s], [cx, y - 172 * s, f + 8 * s, 48 * s, 26 * s], [cx - dx * .1 * s, (y - 172 * s + yb) / 2, f + 12 * s, 58 * s, 28 * s], [cx - dx * .2 * s, yb, f + 12 * s, 64 * s, 28 * s]], { poziom: true, nu: 700, nv: 160, faldy: 6, drobne: .15, gl: [5 * s, 20 * s], luz: 1.3, ziarno: ziarno + 5, strzepy: { n: 7, dl: .66, ostrosc: .7 }, mat: 'dlon' });

  if (ogien) miekka([{ g: 1, p: [[cx, y - 78 * s, f - 14 * s, 30 * s], [cx - 6 * s, y - 20 * s, f - 14 * s, 36 * s], [cx + 8 * s, y + 40 * s, f - 14 * s, 19 * s], [cx - 4 * s, y + 104 * s, f - 14 * s, 2]] }, { g: 1, p: [[cx - 14 * s, y - 60 * s, f - 14 * s, 20 * s], [cx - 34 * s, y - 10 * s, f - 14 * s, 15 * s], [cx - 30 * s, y + 44 * s, f - 14 * s, 2]] }, { g: 1, p: [[cx + 14 * s, y - 60 * s, f - 14 * s, 20 * s], [cx + 35 * s, y - 20 * s, f - 14 * s, 14 * s], [cx + 32 * s, y + 24 * s, f - 14 * s, 2]] }], { mat: 'akcent', krok: 3, kf: 12 }); }
pysk(-30, 1530, 80, 1.52, { ziarno: 21, dx: 40, u: .22, n: 11, d: [70, 210, 130], szer: .125 });   // glowa
pysk(-505, 1205, 150, .96, { ziarno: 33, dx: -34, u: .28, d: [120, 330, 190] });                     // lewy bark
pysk(480, 1130, 190, .86, { ziarno: 45, dx: 32, u: .21, d: [240, 90, 150] });                        // prawy bark
pysk(-375, 790, 340, .92, { ziarno: 52, dx: -26, u: .27, d: [230, 130, 60], szer: .135 });
pysk(575, 640, 330, 1.0, { ziarno: 64, dx: 30, u: .22, d: [90, 270, 170], szer: .13 });
pysk(-125, 450, 450, .84, { ziarno: 77, dx: -22, u: .25, d: [80, 60, 170] });
pysk(320, 390, 500, 1.1, { ziarno: 83, dx: 20, u: .24, ogien: 1, dol: .8, szer: .14, d: [60, 110, 40] });
// --- 3 okno z kolem zaworu
const PX = 130, PY = 870, zf = 430, R = 262, ob = nowaCzesc(); obrecz(R, 38, [PX, PY, zf], null, 'metal', 360, { czesc: ob });
for (let i = 0; i < 9; i++) { const a = (i + .3) / 9 * Math.PI * 2; kula(17, [PX + Math.cos(a) * R, PY + Math.sin(a) * R, zf + 34]); }
{ const d = dodaj(new THREE.CylinderGeometry(R - 8, R - 8, 40, 72), 'szklo'); d.position.set(PX, PY, zf); d.rotation.x = Math.PI / 2; pret([PX, PY, 0], [PX, PY, zf], R, R); }
const ko = nowaCzesc(), zk = zf + 74; [[1.72, 1], [.62, 1], [-.42, 1], [-1.45, 1], [-2.55, .94], [2.80, 1]].forEach(([a, l], i) => rura([[PX, PY, zk], [PX + Math.cos(a + .07) * R * .5 * l, PY + Math.sin(a + .07) * R * .5 * l, zk + 4], [PX + Math.cos(a) * R * l, PY + Math.sin(a) * R * l, zk - 30]], 17, 'metal', { czesc: ko }));
kula(46, [PX, PY, zk + 6], 'metal', [1, 1, .6]); kula(20, [PX, PY, zk + 34]);
// wyladowania za szyba: lamane od piasty
const blysk = (a0, l, r, z0) => { const P = []; for (let i = 0; i <= 5; i++) { const t = i / 5, a = a0 + (i % 2 ? .16 : -.16) * (i > 0 && i < 5 ? 1 : 0), d = 46 + (l - 46) * t; P.push([PX + Math.cos(a) * d, PY + Math.sin(a) * d, z0, r * (1 - t) + 3]); } for (let i = 0; i < 5; i++) pret(P[i].slice(0, 3), P[i + 1].slice(0, 3), P[i][3], P[i + 1][3], 'akcent', { czesc: bl }); }, bl = nowaCzesc();
for (const [a, l, r] of [[2.28, 232, 33], [1.12, 222, 31], [.08, 214, 26], [-.95, 232, 35], [-2.02, 222, 32], [-3.0, 205, 24]]) blysk(a, l, r, zf + 34);
// wygladzenie normalnych siatki (bez zabkow na granicach tonow)
function wygladz(m, ile = 10) { const pz = m.geometry.attributes.position, dn = m.geometry.attributes.dane; for (let i = 0; i < pz.count; i++) dn.setX(i, pz.getZ(i) * 1.5);   // smugi bez szwu na zawinieciu
  const N = m.geometry.attributes.normal, I = m.geometry.index.array; for (let k = 0; k < ile; k++) { const S = new Float32Array(N.array.length); for (let i = 0; i < I.length; i += 3) for (let c = 0; c < 3; c++) { const q = N.array[I[i] * 3 + c] + N.array[I[i + 1] * 3 + c] + N.array[I[i + 2] * 3 + c]; for (let j = 0; j < 3; j++) S[I[i + j] * 3 + c] += q; }
    for (let i = 0; i < S.length; i += 3) { const l = Math.hypot(S[i], S[i + 1], S[i + 2]) || 1; for (let c = 0; c < 3; c++) N.array[i + c] = S[i + c] / l; } } return m; }
// skrecony zwoj: n pasm tej samej tkaniny owinietych wokol osi p = [[x, y, z, r], ...]
function zwoj(p, n, obr, mat, dod = [], o = {}) { const c = new THREE.CatmullRomCurve3(p.map((q) => V(q)), false, 'centripetal'), N = 16, G = Array.from({ length: n }, (_, g) => ({ g: g + 1, p: [] }));
  for (let i = 0; i <= N; i++) { const t = i / N, w = t * (p.length - 1), j = Math.min(p.length - 2, Math.floor(w)), r = p[j][3] + (p[j + 1][3] - p[j][3]) * (w - j), P = c.getPoint(t), T = c.getTangent(t), a = new THREE.Vector3().crossVectors(V([0, 0, 1]), T).normalize(), b = new THREE.Vector3().crossVectors(T, a);
    G.forEach((g, k) => { const f = (k / n + obr * t) * Math.PI * 2, e = r * .56 * (1 - .8 * Math.pow(t, 6) * (o.zlej ?? 1)), q = P.clone().addScaledVector(a, Math.cos(f) * e).addScaledVector(b, Math.sin(f) * e); g.p.push([q.x, q.y, q.z, Math.max(2, r * (.54 + .14 * ((k * 7) % 3) / 2))]); }); }
  return wygladz(miekka([...G, ...dod.map((q) => ({ g: 1, p: q }))], { mat, krok: 4, kf: 6, ...o })); }
const sopel = (x, y, z, d, r, w = 0) => [[x, y, z, r * (w ? 1.1 : 1.6)], [x + 4, y - d * .30, z + w * .75, r], [x - 4, y - d * .68, z + w, r * .62], [x + 1, y - d, z + w, 2]];
// powieka: ciezki skrecony zwoj nad oknem, ociekajacy na szybe
zwoj([[-232, 730, 400, 22], [-228, 900, 430, 52], [-150, 1070, 450, 70], [0, 1185, 455, 82], [170, 1215, 455, 86], [340, 1130, 450, 76], [446, 960, 430, 56], [470, 770, 400, 20]], 4, .85, 'szata', [sopel(-62, 1120, 425, 210, 30, 62), sopel(28, 1160, 430, 330, 36, 64), sopel(118, 1170, 430, 190, 28, 60), sopel(280, 1130, 425, 285, 33, 62)], {});
// --- 4 rece: rekaw z tej samej masy -> skrecona wypustka z hakiem, bez dloni i szponow
tkanina([[-330, 1130, 10, 120, 110], [-500, 1150, 60, 160, 150], [-690, 1130, 100, 160, 150], [-850, 1060, 130, 150, 135], [-940, 990, 140, 150, 130]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 46], ziarno: 58, opad: 235, strzepy: { n: 12, dl: .42, ostrosc: .75 } });
zwoj([[-740, 1090, 110, 84], [-930, 1030, 150, 84], [-1090, 930, 180, 82], [-1190, 770, 200, 74], [-1210, 600, 215, 62], [-1140, 470, 225, 48], [-1030, 455, 235, 34], [-985, 530, 235, 20], [-1025, 590, 235, 4]], 3, 1.1, 'dlon', [[[-1200, 660, 230, 40], [-1105, 625, 260, 30], [-1050, 660, 270, 17], [-1035, 715, 270, 3]], sopel(-1185, 520, 215, 235, 34), sopel(-1000, 965, 170, 190, 30)]);
tkanina([[330, 1080, 10, 120, 110], [500, 1070, 70, 160, 150], [680, 985, 120, 165, 150], [820, 870, 150, 155, 135], [890, 790, 160, 155, 130]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 46], ziarno: 69, opad: 235, strzepy: { n: 12, dl: .42, ostrosc: .75 } });
zwoj([[720, 940, 130, 86], [880, 800, 165, 88], [1010, 650, 195, 86], [1090, 470, 215, 78], [1100, 290, 230, 66], [1030, 150, 245, 52], [910, 120, 255, 36], [860, 195, 255, 21], [905, 260, 255, 4]], 3, 1.1, 'dlon', [[[1090, 360, 245, 42], [990, 330, 280, 31], [935, 368, 290, 17], [922, 424, 290, 3]], sopel(950, 690, 180, 260, 34)]);
// --- 5 rury na plecach: wielki luk z prawej, urwany kikut z lewej
rura([[120, 1300, -200], [210, 1530, -210], [340, 1650, -215], [500, 1630, -215], [590, 1490, -210], [600, 1100, -200]], 62); for (const [x, y, r] of [[340, 1652, [0, 80, 14]], [590, 1480, [84, -6, 0]], [600, 1340, [90, 0, 0]]]) obrecz(66, 18, [x, y, -212], r);
rura([[600, 1200, -260], [760, 1230, -260], [840, 1120, -250], [830, 900, -240]], 40); obrecz(44, 14, [815, 1180, -255], [70, 40, 0]);
rura([[-440, 1200, -200], [-470, 1400, -200], [-560, 1480, -200], [-660, 1530, -200], [-760, 1610, -200]], 54); obrecz(60, 19, [-752, 1602, -200], [0, 84, 38]); obrecz(58, 17, [-618, 1508, -200], [0, 84, 24]); obrecz(58, 17, [-466, 1380, -200], [84, 0, 0]);
