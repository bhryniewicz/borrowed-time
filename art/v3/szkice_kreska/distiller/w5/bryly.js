// GLOWNY DESTYLATOR, wersja 5: wysoki zakapturzony olbrzym w ciezkiej szacie; z kaptura wystaje zelazny dziob-kurek, struga leci do kolby w brzuchu, waz z glowy do kolnierza; rece-wypustki: skrecone pasma tej samej tkaniny, ktore rozplataja sie w palce.
import { THREE, MAT, tkanina, miekka, toczone, obrecz, kula, pret, rura, dodaj, nowaCzesc } from '/kit/kit.js';
export const KADR = await (await fetch('/fig/kadr.json')).json();
MAT.plyn = 8; MAT.tafla = 9;                                                             // malowane w maluj_postac.py (korekta)
const V = (a) => new THREE.Vector3(...a);
export const F = { x: 95, y: 850, z: 170, rx: 292, ry: 338, rz: 235, poz: 955 };             // kolba: srodek, promienie, poziom plynu
const rozlej = (moc, bok) => (p, u, v, F) => { const e = Math.pow(Math.max(0, (v - .70) / .30), 1.7); p.x += Math.cos(u) * moc * e * (.5 + F) + bok * e; p.z += Math.sin(u) * moc * .45 * e; };
const wneka = (g) => (p, u, v, F_) => { g(p, u, v, F_); const e = Math.hypot((p.x - F.x) / F.rx, (p.y - F.y) / F.ry); if (e < 1.05) p.z = Math.min(p.z, -150 + 210 * Math.pow(e / 1.05, 6)); };   // tkanina za szklem cofnieta
const nad = (p) => { const e = Math.hypot((p.x - F.x) / F.rx, (p.y - F.y) / F.ry); if (p.z > 0 && e < 1.06) p.z = Math.max(p.z, F.z + F.rz * Math.sqrt(Math.max(0, 1 - Math.min(1, e) ** 2)) + 26); };   // plaszcz zawsze przed szklem
// --- 1 szata, 2 wnetrze
tkanina([[30, 1380, -40, 120, 90], [15, 1220, -30, 290, 200], [5, 960, -10, 345, 235], [0, 650, 0, 390, 270], [-5, 330, 0, 470, 325], [-15, 90, 10, 590, 385], [-20, -40, 10, 660, 415]], { poziom: true, nu: 2000, nv: 240, faldy: 13, drobne: .22, gl: [10, 100], skret: .02, luz: 1.9, ziarno: 7, strzepy: { n: 17, dl: .36, ostrosc: .85 }, ksztalt: wneka(rozlej(165, -20)) });
tkanina([[20, 1180, -40, 170, 100], [10, 800, -20, 250, 130], [0, 420, -10, 340, 220], [-10, 20, 0, 520, 340]], { poziom: true, nu: 1400, faldy: 9, drobne: .22, gl: [8, 60], ziarno: 12, strzepy: { n: 15, dl: .16 }, ksztalt: wneka(rozlej(80, 0)) });
// --- 3 plaszcz: rozchyla sie wokol kolby i zamyka pod nia
tkanina([[40, 1420, -20, 130, 110], [30, 1310, -10, 310, 220], [25, 1150, 10, 405, 330], [20, 930, 20, 440, 395], [10, 700, 20, 455, 400], [0, 480, 20, 480, 380], [-10, 180, 20, 540, 400]], { poziom: true, nu: 2000, nv: 220, faldy: 12, drobne: .22, gl: [8, 74], luz: 1.7, ziarno: 29, strzepy: { n: 14, dl: .40, ostrosc: .8 }, otwor: { u: .222, szer: .120, od: .04, do: .89, zamk: 1 }, ksztalt: nad });
// --- 4 kaptur: wysoki, wyprostowany, otwarty na wprost az do piersi (struga leci w czern); wiekszy niz u innych: glowa ma wazyc
tkanina([[-52, 1872, -70, 16, 16], [-18, 1822, -40, 96, 92], [22, 1725, 0, 164, 160], [46, 1590, 40, 202, 196], [48, 1450, 50, 212, 200], [40, 1330, 40, 246, 215], [30, 1200, 40, 300, 250], [22, 1080, 40, 330, 270]], { poziom: true, nu: 1300, nv: 220, faldy: 10, drobne: .22, gl: [5, 48], luz: 1.5, ziarno: 38, strzepy: { n: 12, dl: .36, ostrosc: .8 }, otwor: { u: .228, szer: .125, od: .10, do: .52 } });
kula(168, [55, 1540, 20], 'pustka', [.92, 1.45, .8]);
// --- 6 zwoje pod kapturem, rozchylone nad kolnierzem kolby
tkanina([[80, 1400, 60, 135, 115], [50, 1355, 40, 245, 185], [25, 1285, 20, 325, 245], [10, 1195, 20, 365, 270]], { nu: 1000, faldy: 14, gl: [10, 42], ziarno: 47, skret: .16, luz: 1.5, strzepy: { n: 10, dl: .5, ostrosc: .8 } });
// --- KOLBA: tylna polowa szkla, plyn (przednia polowa pod poziomem), tafla, struga w srodku
const el = (g, mat, o) => { const m = dodaj(g, mat, o); m.position.set(F.x, F.y, F.z); m.scale.set(F.rx, F.ry, F.rz); return m; }, th = Math.acos((F.poz - F.y) / F.ry);
el(new THREE.SphereGeometry(1, 96, 64, Math.PI, Math.PI), 'szklo', { czesc: 7 }); el(new THREE.SphereGeometry(1, 96, 64, 0, Math.PI, th, Math.PI - th), 'plyn', { czesc: 8 });
{ const s = Math.sin(th), d = dodaj(new THREE.CylinderGeometry(1, 1, 4, 96), 'tafla', { czesc: 9 }); d.position.set(F.x, F.poz, F.z); d.scale.set(F.rx * s, 1, F.rz * s * 1.0); }
for (let i = 0; i < 9; i++) nowaCzesc();
const SX = 118;                                                                          // os strugi
miekka([{ g: 1, p: [[SX, 1475, 335, 27], [SX + 5, 1400, 335, 19], [SX - 4, 1320, 335, 22], [SX, 1225, 335, 19]] }], { mat: 'akcent', krok: 3 });
miekka([{ g: 1, p: [[SX, 1195, 210, 13], [SX - 4, 1080, 215, 11], [SX + 2, 962, 220, 17]] }], { mat: 'akcent', krok: 3 });
miekka([{ g: 1, p: [[SX - 40, 948, 408, 3], [SX - 14, 943, 416, 15], [SX + 14, 943, 416, 15], [SX + 40, 948, 408, 3]] }, { g: 1, p: [[SX, 945, 418, 20], [SX - 5, 840, 430, 12], [SX + 4, 740, 430, 16], [SX, 662, 415, 30]] }, { g: 1, p: [[SX - 4, 670, 415, 28], [SX - 60, 645, 402, 21], [SX - 124, 660, 378, 3]] }, { g: 1, p: [[SX + 4, 670, 415, 28], [SX + 56, 642, 402, 23], [SX + 112, 668, 384, 3]] }], { mat: 'akcent', krok: 3, kf: 16 });
for (const [x, y, r] of [[-62, 830, 15], [-88, 752, 9], [238, 790, 18], [262, 868, 10], [214, 708, 8]]) { const u = (x - F.x) / F.rx, v = (y - F.y) / F.ry; obrecz(r, r * .36, [x, y, F.z + F.rz * Math.sqrt(Math.max(0, 1 - u * u - v * v)) + 8], null, 'akcent'); }
// kolnierz kolby: lejek z trzema pierscieniami
toczone([[92, 1150], [96, 1178], [84, 1192], [84, 1208], [122, 1226], [146, 1246], [146, 1264], [128, 1270], [104, 1256], [60, 1236]], [F.x + 18, 0, F.z + 70]); obrecz(90, 13, [F.x + 18, 1200, F.z + 70], [90, 0, 0]);
// zelazny uchwyt: dwie klamry na dnie kolby
// --- DZIOB-KUREK: gruby nasadowy pierscien w kapturze, hak dzioba, wylot w dol
miekka([{ g: 1, p: [[10, 1585, 130, 66], [70, 1622, 230, 80], [160, 1628, 300, 80], [250, 1590, 330, 62], [306, 1526, 340, 38], [322, 1462, 342, 18], [312, 1410, 342, 2]] }], { mat: 'metal', krok: 3.5 });
obrecz(80, 17, [52, 1612, 215], [12, 62, 0]); obrecz(85, 14, [150, 1630, 296], [8, 74, 0]);
toczone([[40, 96], [52, 70], [50, 40], [62, 22], [66, 4], [62, -10], [44, -12], [36, 6]], [SX, 1480, 330], [0, 0, 3]); kula(17, [226, 1606, 384], 'pustka', [1.5, .8, 1]);
// --- WAZ: z tylu kaptura szerokim lukiem do kolnierza
const HP = [[170, 1650, -10], [330, 1706, 20], [500, 1672, 60], [588, 1540, 110], [545, 1385, 190], [400, 1290, 260], [215, 1236, 270]]; rura(HP, 37);
{ const c = new THREE.CatmullRomCurve3(HP.map(V), false, 'centripetal'); for (const t of [.22, .36, .50, .64, .78, .95]) { const m = dodaj(new THREE.TorusGeometry(40, t > .9 ? 17 : 12, 20, 96), 'metal'); m.position.copy(c.getPoint(t)); m.quaternion.setFromUnitVectors(V([0, 0, 1]), c.getTangent(t)); } }
// --- RECE-WYPUSTKI. Pasma skrecone wokol osi ramienia, kazde przechodzi w dlugi palec bez stawow i pazurow.
function wygladz(m, ile = 10) { const pz = m.geometry.attributes.position, dn = m.geometry.attributes.dane; for (let i = 0; i < pz.count; i++) dn.setX(i, pz.getZ(i) * 1.5); const N = m.geometry.attributes.normal, I = m.geometry.index.array; for (let k = 0; k < ile; k++) { const S = new Float32Array(N.array.length); for (let i = 0; i < I.length; i += 3) for (let c = 0; c < 3; c++) { const q = N.array[I[i] * 3 + c] + N.array[I[i + 1] * 3 + c] + N.array[I[i + 2] * 3 + c]; for (let j = 0; j < 3; j++) S[I[i + j] * 3 + c] += q; } for (let i = 0; i < S.length; i += 3) { const l = Math.hypot(S[i], S[i + 1], S[i + 2]) || 1; for (let c = 0; c < 3; c++) N.array[i + c] = S[i + c] / l; } } return m; }
// os: [[x, y, z, r], ...]; palce: [[[x, y, z, r], ...], ...] - kolejne pasma dostaja kolejne palce; obr = obroty na dlugosci ramienia
function wypustka(os, palce, obr = .45, faza = 0) { const c = new THREE.CatmullRomCurve3(os.map(V), false, 'centripetal'), n = palce.length, N = 9; return wygladz(miekka(palce.map((pl, i) => { const p = []; for (let j = 0; j <= N; j++) { const t = j / N, w = t * (os.length - 1), a = Math.min(os.length - 2, Math.floor(w)), r = os[a][3] + (os[a + 1][3] - os[a][3]) * (w - a), P = c.getPoint(t), T = c.getTangent(t), e1 = new THREE.Vector3().crossVectors(V([0, 0, 1]), T).normalize(), e2 = new THREE.Vector3().crossVectors(T, e1), f = (i / n - obr * (1 - t)) * Math.PI * 2 + faza; P.addScaledVector(e1, Math.cos(f) * r * .52).addScaledVector(e2, Math.sin(f) * r * .52); p.push([P.x, P.y, P.z, r * .56]); } return { g: i + 1, p: [...p, ...pl] }; }), { mat: 'dlon', krok: 4, kf: 9 })); }
// lewa (ekranu): uniesiona, palce zakrzywione ku glowie
tkanina([[-60, 1250, -30, 90, 90], [-200, 1262, 40, 130, 130], [-370, 1180, 90, 142, 132], [-500, 1125, 130, 132, 122], [-600, 1142, 158, 112, 104]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 20], ziarno: 52, opad: 20, strzepy: { n: 9, dl: .17, ostrosc: .8 } });
tkanina([[-505, 1190, 120, 12, 12], [-512, 1165, 125, 90, 70], [-520, 1080, 140, 165, 118], [-528, 930, 135, 184, 120], [-540, 720, 125, 192, 116], [-556, 430, 110, 204, 110]], { poziom: true, nu: 1300, faldy: 9, drobne: .22, gl: [10, 60], ziarno: 58, luz: 1.6, strzepy: { n: 9, dl: .66, ostrosc: .8 } });
wypustka([[-520, 1110, 140, 74], [-640, 1180, 175, 70], [-735, 1300, 200, 66], [-775, 1410, 215, 74]], [
  [[-748, 1500, 262, 34], [-690, 1555, 300, 28], [-610, 1540, 325, 20], [-572, 1470, 325, 3]],
  [[-790, 1540, 235, 34], [-776, 1660, 262, 30], [-690, 1716, 285, 22], [-615, 1680, 295, 3]],
  [[-838, 1530, 205, 33], [-876, 1650, 215, 29], [-842, 1762, 235, 21], [-762, 1800, 245, 3]],
  [[-830, 1470, 190, 30], [-915, 1540, 190, 26], [-962, 1640, 200, 18], [-946, 1735, 205, 3]]], .5, .6);
// prawa: ciezko w dol, trzy palce zwisaja, czwarty odgiety
tkanina([[285, 1235, -30, 60, 60], [325, 1205, 30, 125, 125], [415, 1130, 90, 144, 134], [530, 985, 130, 150, 128], [620, 845, 160, 164, 138], [662, 762, 172, 182, 142]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 46], ziarno: 63, opad: 240, strzepy: { n: 12, dl: .42, ostrosc: .8 } , ksztalt: wneka(() => {}) });
wypustka([[500, 1000, 130, 80], [640, 850, 165, 76], [748, 700, 200, 72], [802, 560, 215, 72]], [
  [[752, 470, 262, 35], [700, 365, 290, 30], [688, 255, 300, 22], [735, 178, 300, 3]],
  [[812, 445, 250, 36], [796, 310, 275, 31], [806, 185, 285, 22], [866, 108, 285, 3]],
  [[872, 465, 215, 35], [892, 340, 225, 30], [912, 220, 235, 21], [975, 160, 235, 3]],
  [[892, 535, 195, 33], [946, 440, 195, 28], [972, 335, 205, 20], [1034, 268, 205, 3]]], .5, 2.2);
