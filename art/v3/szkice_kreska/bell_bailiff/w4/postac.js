// Komornik z dzwonami, wersja 4: rogata czaszka na zgarbionej szacie, tablica na plecach wbita w grzbiet, trzy dzwony na piersi. Szata, narzuta, czaszka, rogi i DLONIE to jedna bryla.
export const PLOTNO = { w: 2500, h: 2200, x0: -1230, y0: -170 };
const GX = 175, GY = 1285, DX = 15, DY = 355;                                              // czaszka, wylot najwiekszego dzwonu
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[GX + 25, GY - 40, 740, 205, 1.0], [DX - 20, DY - 130, 590, 165, 1.0]] };
// materialy: 1 szata, 2 dlon, 3 pustka, 4 metal tablicy, 5 sztandar, 6 ogien, 7 wnetrze dzwonu, 8 plyta tablicy, 10 kosc, 11 braz
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, dlon, piesc, siatka } = B, C = [];
  // --- szata: zgarbiony stozek, os idzie ku przodowi (w prawo), strzepy dolu w tyl (w lewo)
  const osX = (y) => mix(-150, 90, ss(40, 1150, y));
  const spod = (x, y, z) => { const t = clamp((1150 - y) / 1100, 0, 1.1), rx = 300 + 250 * Math.pow(t, 1.1), rz = 215 + 110 * t, X = x - osX(y), k = Math.hypot(X / rx, z / rz); return (k - 1) * Math.min(rx, rz) * .8; };
  const kat = (x, y, z) => Math.atan2(z + 40, x - osX(y)) / Math.PI;
  const faldy = (x, y, z) => { const a = kat(x, y, z), g = ss(1050, 560, y); return g * (32 + 26 * ss(700, 100, y)) * (1 - falda(a * 5.1 + .4 * Math.sin(a * 7.3) + .2 * Math.sin(y / 250) + (y - 500) / 1700 + .15)); };
  const dol = (x, y, z) => { const a = kat(x, y, z), t = Math.abs(((a * 4.6 + .3) % 1 + 1) % 1 - .5) * 2; return (z < -20 ? 260 : 30 + 170 * t * t + 45 * Math.sin(a * 7)) - y; };
  const strzepy = zlej(34, krzywa([[-430, 480, 0, 130], [-640, 270, 20, 92], [-830, 120, 20, 46], [-990, 95, 0, 5]], .7), krzywa([[-330, 300, 130, 115], [-500, 110, 150, 72], [-680, 5, 120, 32], [-800, -20, 90, 5]], .65), krzywa([[-90, 280, 170, 95], [-190, 90, 185, 58], [-320, -40, 160, 26], [-430, -70, 130, 5]], .6), krzywa([[180, 300, 150, 105], [130, 110, 170, 62], [20, -30, 150, 26], [-80, -70, 120, 5]], .6), krzywa([[350, 440, 60, 110], [455, 250, 80, 84], [455, 70, 80, 40], [365, -40, 70, 5]], .6), krzywa([[310, 330, 130, 90], [310, 130, 150, 66], [235, 0, 130, 28], [140, -45, 100, 5]], .6));
  const tulow = zlej(120, elip([70, 1040, 10], [330, 280, 250]), elip([-60, 1190, -60], [360, 215, 240], 10), krzywa([[-330, 1130, 20, 130], [400, 1120, 20, 128]]));
  // narzuta na barkach z postrzepionym brzegiem i wysoki kolnierz za czaszka
  const pel0 = elip([40, 985, 10], [520, 430, 365], 4), pel = (x, y, z) => { const a = Math.atan2(z + 40, x - 40) / Math.PI, t = Math.abs(((a * 5.2 + .55) % 1 + 1) % 1 - .5) * 2, d = pel0(x, y, z) + 20 * (1 - falda(a * 5.2 + .05)) * ss(1290, 1010, y); return smax(d, (800 + 200 * t + 35 * Math.sin(a * 7)) - y, 8); };
  const koln = zlej(30, krzywa([[-190, 1120, 270, 50], [-150, 1290, 170, 66], [-10, 1400, 70, 60]]), krzywa([[480, 1090, 250, 46], [455, 1250, 170, 60], [370, 1370, 70, 56]]), krzywa([[-190, 1120, 270, 44], [-60, 990, 360, 34], [150, 925, 410, 28], [365, 975, 360, 32], [480, 1090, 250, 42]]));
  const jama = elip([165, 1190, 330], [240, 210, 165], 0);
  // rekaw tylny: lokiec w bok, przedramie w gore, reka wzniesiona jak do uderzenia w dzwon; przedni opada, piesc na lancuchu
  const WB = [-760, 1235, 190], WA = [800, 520, 260];
  const rB0 = krzywa([[-280, 1110, 20, 150], [-500, 990, 70, 140], [-670, 985, 130, 128], [-745, 1130, 180, 118]], .9), rBs = zlej(60, krzywa([[-480, 990, 70, 140], [-480, 780, 80, 112], [-560, 580, 90, 56], [-670, 440, 80, 5]], .5, 9), krzywa([[-660, 980, 120, 130], [-690, 800, 130, 88], [-790, 640, 120, 38], [-900, 560, 110, 5]], .5, 9));
  const rA0 = krzywa([[390, 1110, 20, 145], [590, 960, 90, 136], [710, 780, 170, 126], [775, 640, 230, 122]], .9), rAs = zlej(60, krzywa([[560, 960, 90, 130], [590, 740, 110, 94], [585, 570, 115, 46], [520, 430, 110, 5]], .5, 9), krzywa([[715, 760, 170, 118], [665, 600, 165, 66], [570, 470, 155, 5]], .5, 9));
  const wylB = elip([-762, 1215, 195], [96, 88, 125], -12), wylA = elip([800, 575, 260], [98, 84, 125], 20);
  const rF = (x, y, z) => 24 * ss(-370, -520, x) * (1 - falda((x + z * .4 + y * .16) / 135 + .3)), rG = (x, y, z) => 24 * ss(470, 600, x) * (1 - falda((x + z * .4 + y * .42) / 140 + .3));
  const dB = zlej(24, dlon([-768, 1240, 200], 104, 1.46, [[-72, 138, 52], [-30, 168, -8], [-7, 205, -34], [17, 205, -46], [42, 176, -62]], 1, 42), krzywa([[-735, 1090, 180, 62], [-768, 1240, 200, 58]]));
  const dA = piesc([842, 440, 300], 112, 1.32);
  // --- czaszka bydleca: szerokie czolo, waski pysk, brwi; rogi grube u nasady
  const leb = zlej(44, elip([GX - 5, GY + 105, 350], [205, 160, 165], -4), krzywa([[GX, GY + 40, 440, 122], [GX + 18, GY - 90, 480, 88], [GX + 30, GY - 235, 500, 66], [GX + 32, GY - 290, 490, 50]], .9), krzywa([[GX - 150, GY + 40, 390, 56], [GX - 80, GY - 70, 440, 40], [GX - 20, GY - 200, 480, 26]]), krzywa([[GX + 160, GY + 40, 380, 54], [GX + 110, GY - 70, 435, 38], [GX + 66, GY - 200, 480, 26]]));
  const brwi = zlej(14, krzywa([[GX - 195, GY + 112, 420, 30], [GX - 110, GY + 85, 500, 40], [GX - 26, GY + 14, 540, 26]]), krzywa([[GX + 205, GY + 112, 410, 28], [GX + 128, GY + 85, 495, 38], [GX + 48, GY + 14, 540, 26]]));
  const rogi = zlej(20, krzywa([[GX - 140, GY + 165, 320, 88], [GX - 300, GY + 185, 320, 84], [GX - 405, GY + 300, 320, 66], [GX - 385, GY + 440, 320, 42], [GX - 300, GY + 560, 310, 4]]), krzywa([[GX + 135, GY + 165, 310, 86], [GX + 300, GY + 180, 310, 82], [GX + 415, GY + 290, 310, 64], [GX + 405, GY + 430, 310, 41], [GX + 330, GY + 560, 300, 4]]));
  const pierz = (x, y) => 7 * (1 - falda(Math.hypot(x - GX, (y - GY - 60) * 1.0) / 66)) * ss(210, 250, Math.abs(x - GX)) * ss(GY + 430, GY + 330, y);
  const oczL = krzywa([[GX - 160, GY + 58, 500, 26], [GX - 98, GY + 32, 520, 48], [GX - 44, GY - 24, 540, 20]], 2.2), oczP = krzywa([[GX + 180, GY + 58, 490, 26], [GX + 122, GY + 32, 515, 46], [GX + 70, GY - 24, 540, 20]], 2.2);
  const rysa = krzywa([[GX - 4, GY + 215, 510, 10], [GX + 6, GY + 110, 550, 30], [GX + 14, GY - 10, 570, 40], [GX + 24, GY - 130, 570, 50], [GX + 30, GY - 236, 560, 30]], 1.6);
  const pustG = (x, y, z) => Math.min(oczL(x, y, z), oczP(x, y, z), rysa(x, y, z)), kosc = (x, y, z) => { let d = smin(leb(x, y, z), brwi(x, y, z), 18); d = smin(d, rogi(x, y, z) + pierz(x, y), 22); return smax(d, -pustG(x, y, z), 10); };
  // rozciecie szaty pod dzwonami
  const szpara = krzywa([[95, 900, 330, 110], [70, 700, 330, 135], [10, 460, 340, 150], [-50, 260, 350, 140], [-110, 60, 340, 60]], 1.4);
  const klapaL = krzywa([[-110, 930, 340, 40], [-90, 740, 335, 54], [-150, 500, 335, 56], [-210, 300, 335, 54], [-290, 90, 310, 14]], .8), klapaP = krzywa([[270, 920, 340, 40], [240, 720, 335, 54], [190, 480, 340, 56], [130, 280, 345, 52], [40, 80, 320, 14]], .8);
  const szata = (x, y, z) => { let d = smax(spod(x, y, z), dol(x, y, z), 26); d = smax(d, y - 1190, 60); d = smin(d, strzepy(x, y, z), 60) + faldy(x, y, z); d = smin(d, tulow(x, y, z), 90); d = smin(d, smin(rA0(x, y, z) + rG(x, y, z), rAs(x, y, z) + rG(x, y, z) * .7, 60), 60); d = smin(d, smin(rB0(x, y, z) + rF(x, y, z), rBs(x, y, z) + rF(x, y, z) * .7, 60), 60);
    d = smax(d, -szpara(x, y, z), 20); d = smin(d, Math.min(klapaL(x, y, z), klapaP(x, y, z)), 38); d = smin(d, pel(x, y, z), 10); d = smin(d, koln(x, y, z), 34); d = smax(d, -jama(x, y, z), 24); d = smax(d, -wylA(x, y, z), 14); return smax(d, -wylB(x, y, z), 14); };
  const cialo = (x, y, z) => smin(smin(smin(szata(x, y, z), kosc(x, y, z), 12), dB(x, y, z), 12), dA(x, y, z), 12), pow = (x, y) => { let z = 800; for (let i = 0; i < 400 && z > -300; i++) { const d = cialo(x, y, z); if (d < 1) break; z -= Math.max(1, d * .6); } return z; };
  C.push({ geo: siatka(cialo, [-1100, 1010, -110, 1860, -340, 640], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), r = w(Math.min(dB(x, y, z), dA(x, y, z)), 7), k = w(kosc(x, y, z), 7), g = Math.max(w(pustG(x, y, z), 7), w(Math.min(jama(x, y, z), szpara(x, y, z), wylA(x, y, z), wylB(x, y, z)), 8) * (1 - ss(.5, .6, Math.max(r, k)))); const kk = Math.min(k, 1 - g); return [Math.min(1 - r, 1 - g, 1 - kk), r, g, kk]; }, 8), id: [1, 2, 3, 10] });
  const V = (x, y, z) => new THREE.Vector3(x, y, z), M = (p, r = [0, 0, 0], s = 1) => new THREE.Matrix4().compose(V(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), V(s, s, s)), dod = (geo, id, m, cien) => C.push({ geo, id: [id], m, cien });
  // --- tablica komornicza: gruba rama z ciemnoczerwona plyta, przechylona w tyl, wchodzi w grzbiet; dwa ucha lancucha z boku
  { const box = (x, y, z, a, b, c, r) => { const X = Math.abs(x) - a + r, Y = Math.abs(y) - b + r, Z = Math.abs(z) - c + r; return Math.hypot(Math.max(X, 0), Math.max(Y, 0), Math.max(Z, 0)) + Math.min(Math.max(X, Y, Z), 0) - r; };
    const ucho = (x, y, z) => { const Y = y - clamp(y, -62, 62); return Math.hypot(Math.hypot(x, Y) - 62, z) - 27; };
    const wgl = (x, y, z) => box(x, y, z - 95, 358, 420, 75, 12) + 26 * Math.pow(Math.abs(Math.cos(Math.PI * (x + 20) / 178)), 14);
    const T = (x, y, z) => { const ob = 7 * Math.sin(y / 47 + 1) + 5 * Math.sin(y / 19) + 6 * Math.sin(x / 61); let d = smax(box(x, y, z, 462 + ob, 512 + 8 * Math.sin(x / 52 + 2), 78, 22), -wgl(x, y, z), 12); d = smin(d, box(x, y - 505, z, 470, 56, 98, 20), 12); d = smin(d, box(x + 205, y - 590, z, 42, 62, 46, 16), 14); d = smin(d, box(x - 150, y - 590, z, 42, 62, 46, 16), 14); return smin(d, Math.min(ucho(x - 512, y - 250, z), ucho(x - 512, y + 40, z)), 14); };
    dod0(siatka(T, [-520, 640, -540, 680, -120, 130], (x, y, z) => { const g = clamp(.5 + (14 - wgl(x, y, z)) / 40); return [1 - g, g, 0, 0]; }, 8), [4, 8], M([-55, 1330, -250], [0, 0, 8]));
    function dod0(geo, id, m) { C.push({ geo, id, m }); }
    for (const [x, y] of [[-408, 505], [408, 505], [-410, 180], [410, 100]]) dod(new THREE.SphereGeometry(27, 14, 10), 4, M([-55, 1330, -250], [0, 0, 8]).multiply(M([x, y, y > 400 ? 98 : 78])), false); }
  // --- sztandar: jeden pas z rozdartym koncem, splywa za dzwonami ku tylowi
  { const sX = (y) => mix(-150, 85, ss(-40, 760, y)), szt = (x, y, z) => { const X = x - sX(y), w = 104 + 14 * Math.sin(y / 90), t = Math.abs(((X + 104) / 104 % 1 + 1) % 1 - .5) * 2; let d = smax(Math.abs(X) - w, Math.abs(z - 372 - 18 * Math.sin(X / 40 + y / 170) - 34 * ss(300, 0, y)) - 15, 12); return smax(d, (-10 + 130 * (1 - t) + X * .35) - y, 6); };
    dod(siatka(szt, [-330, 260, -80, 830, 290, 480], () => 0, 7), 5); }
  // --- dzwony: rosna ku dolowi, kolysza sie w tyl; wylot najwiekszego swieci
  const lat = (P, n = 64) => new THREE.LatheGeometry([...P].reverse().map((p) => new THREE.Vector2(...p)), n);
  const dzwon = (x, y, z, R, przech, sw) => { const m = M([x, y, z], [sw ? -30 : -20, 0, przech]), g = (P) => P.map(([a, b]) => [a * R, b * R]); // punkt = srodek wylotu
    dod(lat(g([[0, 1.62], [.20, 1.62], [.40, 1.55], [.52, 1.36], [.58, 1.0], [.66, .62], [.80, .34], [1.0, .14], [1.05, .03], [.98, -.02], [.84, .03], [.70, .28], [.5, .5], [0, .5]])), 11, m);
    dod(new THREE.TorusGeometry(R * .70, R * .045, 10, 48), 11, m.clone().multiply(M([0, R * .56, 0], [90, 0, 0])), false);
    dod(new THREE.TorusGeometry(R * .24, R * .085, 10, 28), 11, m.clone().multiply(M([0, R * 1.78, 0], [0, 25, 0])), false);
    if (sw) { dod(new THREE.CylinderGeometry(R * .86, R * .86, 4, 48), 7, m.clone().multiply(M([0, R * .02, 0])), false); dod(siatka(krzywa([[0, 30, 0, 14], [0, -40, 0, 34], [0, -92, 0, 40], [0, -175, 0, 4]]), [-60, 60, -200, 60, -60, 60], () => 0, 5), 6, M([x, y, z + 50], [0, 0, przech]), false); }
    else { dod(new THREE.CylinderGeometry(R * .84, R * .84, 4, 48), 3, m.clone().multiply(M([0, R * .02, 0])), false); dod(new THREE.SphereGeometry(R * .26, 18, 14), 11, m.clone().multiply(M([0, -R * .08, 0])), false); } };
  dzwon(84, 792, 500, 88, -20, false); dzwon(196, 612, 505, 102, 17, false); dzwon(DX, DY, 520, 158, -15, true);
  dod(siatka(krzywa([[185, 960, 430, 13], [128, 930, 470, 13], [165, 800, 440, 13], [150, 760, 440, 13], [140, 620, 430, 13], [95, 640, 450, 13]]), [40, 260, 560, 1010, 380, 520], () => 0, 6), 4, undefined, false);
  // --- ogien czaszki: rysa od czola po nozdrza i skosne oczy
  const og = (P, pl = .5) => dod(siatka(krzywa(P, pl), [Math.min(...P.map((p) => p[0])) - 60, Math.max(...P.map((p) => p[0])) + 60, Math.min(...P.map((p) => p[1])) - 50, Math.max(...P.map((p) => p[1])) + 50, 420, 640], () => 0, 5), 6, undefined, false);
  og([[GX - 2, GY + 180, 545, 3], [GX + 6, GY + 90, 548, 18], [GX + 14, GY - 10, 556, 25], [GX + 24, GY - 130, 560, 33], [GX + 30, GY - 236, 556, 5]]);
  og([[GX - 150, GY + 58, 510, 5], [GX - 100, GY + 30, 530, 25], [GX - 46, GY - 24, 548, 5]]); og([[GX + 172, GY + 58, 500, 5], [GX + 124, GY + 30, 525, 25], [GX + 74, GY - 24, 548, 5]]);
  // --- lancuch z piesci: duze ogniwa, koniec odchylony w tyl
  { const P = [[930, 432, 318], [962, 360, 312], [958, 270, 305], [940, 180, 300], [912, 92, 296], [872, 12, 292]]; const o = (s) => { const t = new THREE.TorusGeometry(38, 14, 10, 28); t.scale(s, 1.45, 1); return t; }; for (let i = 0; i < P.length; i++) { const a = P[Math.max(0, i - 1)], b = P[Math.min(P.length - 1, i + 1)], k = Math.atan2(b[0] - a[0], -(b[1] - a[1])) * 180 / Math.PI; dod(o(1), 4, M(P[i], [0, i % 2 ? 72 : 12, k])); } }
  return C; }
