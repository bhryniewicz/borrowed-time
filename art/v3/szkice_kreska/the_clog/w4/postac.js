// Zator, wersja 4: fala szlamu pochylona do przodu. Masa, kaptur, geby z jezorami, rece-wypustki, rury, obrecz okna i kolo zaworu to JEDNA bryla; osobno tylko szyba i blyskawica.
export const PLOTNO = { w: 3080, h: 2360, x0: -1500, y0: -210 };
const WX = 150, WY = 790, WR = 222, GX = 350, GY = 335;                                  // okno w brzuchu; geba z zarem
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[WX + 5, WY - 20, 690, 400, 1.0], [GX, GY - 40, 610, 230, .9]] };
// materialy: 1 szlam, 2 jezory, 3 pustka, 4 metal, 6 wyladowanie, 7 szyba
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, siatka } = B, C = [];
  const jed = (v) => { const l = Math.hypot(...v); return v.map((q) => q / l); };
  const tuleja = (c, os, r, h, k = 12) => { const u = jed(os); return (x, y, z) => { const X = x - c[0], Y = y - c[1], Z = z - c[2], t = X * u[0] + Y * u[1] + Z * u[2], q = Math.sqrt(Math.max(0, X * X + Y * Y + Z * Z - t * t)); return smax(q - r, Math.abs(t) - h, k); }; };
  const min = (F) => (x, y, z) => { let m = 1e9; for (const f of F) { const d = f(x, y, z); if (d < m) m = d; } return m; };
  // --- masa: stozek pochylony ku przodowi, u gory kaptur z zawinietym w tyl czubem
  const osX = (y) => mix(-70, 260, ss(0, 1650, y));
  const stoz = zlej(110, krzywa([[-60, 140, -20, 590], [10, 560, 0, 500], [90, 980, 0, 375], [210, 1330, 20, 262], [290, 1520, 50, 205]]), elip([470, 620, 60], [235, 400, 285], 8));
  const kapt = zlej(50, elip([300, 1545, 70], [222, 248, 225], -12), krzywa([[235, 1690, 30, 145], [130, 1850, 0, 84], [-10, 1935, -20, 38], [-130, 1925, -20, 4]]));
  const jezory = zlej(40, krzywa([[-430, 380, 40, 220], [-740, 170, 70, 128], [-1000, 60, 90, 62], [-1220, 50, 90, 5]]), krzywa([[-300, 230, 230, 190], [-520, 50, 310, 110], [-730, -40, 310, 52], [-890, -45, 290, 5]]), krzywa([[-60, 190, 340, 170], [-190, 10, 390, 105], [-340, -60, 370, 62], [-480, -80, 350, 5]]), krzywa([[250, 190, 330, 170], [200, 0, 390, 95], [60, -90, 370, 45], [-70, -110, 350, 5]]), krzywa([[470, 260, 180, 190], [560, 50, 250, 110], [470, -50, 260, 54], [350, -80, 250, 5]]), krzywa([[520, 360, 40, 200], [740, 160, 70, 115], [890, 60, 90, 58], [1010, 75, 90, 5]]));
  // --- rece-wypustki: tylna ciezko zwisa i zawija sie w hak, przednia wzniesiona do ciosu, rozchodzi sie na trzy macki; wzdluz rak biegna grube strugi
  const rB = zlej(46, krzywa([[-200, 1080, 20, 190], [-470, 1130, 40, 172], [-740, 1040, 80, 150], [-900, 810, 130, 122], [-960, 590, 160, 92], [-1050, 440, 170, 66], [-1190, 410, 170, 45], [-1280, 500, 165, 28], [-1240, 590, 160, 6]]), krzywa([[-890, 800, 140, 100], [-860, 600, 190, 66], [-880, 440, 200, 40], [-960, 330, 195, 6]]), krzywa([[-960, 700, 130, 80], [-1090, 620, 130, 52], [-1190, 650, 125, 28], [-1220, 730, 120, 5]]));
  const rA = zlej(46, krzywa([[340, 1030, 40, 200], [640, 930, 110, 178], [900, 880, 180, 154], [1110, 990, 230, 128], [1190, 1200, 250, 100], [1170, 1400, 250, 70], [1215, 1545, 245, 48], [1320, 1580, 240, 28], [1375, 1490, 235, 6]]), krzywa([[1130, 1010, 240, 100], [1290, 1030, 265, 70], [1390, 960, 265, 42], [1390, 850, 255, 24], [1320, 815, 250, 5]]), krzywa([[1150, 1130, 250, 88], [1275, 1235, 270, 58], [1385, 1265, 270, 36], [1450, 1195, 260, 20], [1430, 1130, 255, 5]]));
  const strugi = min([krzywa([[-300, 1190, 150, 40], [-500, 1200, 200, 46], [-730, 1130, 215, 46], [-880, 940, 240, 42], [-950, 740, 235, 30], [-985, 600, 215, 6]], 1, 14), krzywa([[-420, 1080, 200, 36], [-620, 1050, 220, 44], [-770, 900, 225, 40], [-830, 730, 215, 8]], 1, 14), krzywa([[440, 1080, 220, 36], [650, 1010, 275, 46], [860, 960, 320, 46], [1030, 1030, 345, 40], [1110, 1170, 340, 28], [1130, 1300, 310, 6]], 1, 14), krzywa([[620, 860, 250, 34], [820, 820, 300, 42], [1000, 860, 335, 38], [1130, 960, 340, 8]], 1, 14)]);
  const kap1 = (x, y, z, r, L) => krzywa([[x, y, z, r], [x - 6, y - L * .55, z + 6, r * .5], [x - 10, y - L * .8, z + 8, r * .46], [x - 14, y - L, z + 8, 3]]);
  const kapie = min([kap1(-420, 1010, 70, 78, 420), kap1(-560, 1000, 80, 82, 540), kap1(-700, 950, 100, 74, 400), kap1(745, 830, 130, 80, 470), kap1(880, 790, 170, 74, 330), kap1(1005, 850, 200, 62, 260)]);
  const gola = (x, y, z) => { let d = smax(stoz(x, y, z), -12 - y, 50); d = smin(d, kapt(x, y, z), 60); d = smin(d, jezory(x, y, z), 80); return smin(d, Math.min(rA(x, y, z), rB(x, y, z)), 90); };
  const pow = (x, y, f = gola) => { let z = 900; for (let i = 0; i < 400 && z > -400; i++) { const d = f(x, y, z); if (d < 1) break; z -= Math.max(1, d * .6); } return z; };
  // --- geby: otwor pod okapem kaptura, z niego jezor rozdzielony na trzy strugi
  const G = [[305, 1530, 1.42, -6, 3.9], [-330, 1130, 1.0, 10, 1.9], [-225, 760, .92, 6, 1.7], [500, 1130, .88, -8, 1.4], [575, 640, 1.0, -8, 1.9], [-90, 385, .95, 3, 1.5], [GX, GY, 1.2, -4, 1.3]];
  const kapy = [], dziury = [], lej = [];
  for (const [x, y, s, k, L] of G) { const z = pow(x, y), a = k * Math.PI / 180, q = (u, v) => [x + (u * Math.cos(a) - v * Math.sin(a)) * s, y + (u * Math.sin(a) + v * Math.cos(a)) * s];
    kapy.push(zlej(34 * s, elip([...q(0, 25), z - 25 * s], [138 * s, 158 * s, 115 * s], k), krzywa([[...q(-96, -90), z + 25 * s, 30 * s], [...q(-112, 40), z + 52 * s, 44 * s], [...q(-64, 142), z + 82 * s, 52 * s], [...q(20, 172), z + 100 * s, 56 * s], [...q(88, 110), z + 82 * s, 50 * s], [...q(112, 10), z + 50 * s, 42 * s], [...q(92, -90), z + 25 * s, 28 * s]])));
    dziury.push(elip([...q(0, 8), z + 85 * s], [80 * s, 118 * s, 125 * s], k)); }
  const kapS = min(kapy), dziS = min(dziury);
  // --- okno: obrecz wbita w brzuch, kolo zaworu z 5 szprychami, okap szlamu z soplami nad obrecza
  const WZ = pow(WX, WY) - 5, otwor = tuleja([WX, WY, WZ + 60], [0, 0, 1], WR, 230, 14);
  const obr = (x, y, z) => Math.hypot(Math.hypot(x - WX, y - WY) - WR - 34, (z - WZ) * .75) - 50;
  const kolo = (x, y, z) => { const X = x - WX, Y = y - WY, r = Math.hypot(X, Y), s = Math.PI * 2 / 5; let k = Math.atan2(Y, X) - .32; k -= Math.round(k / s) * s; const L = r * Math.cos(k), T = r * Math.sin(k), Z = z - WZ - 20; return smin(Math.hypot(L - clamp(L, 0, WR + 20), T, Z) - mix(23, 17, clamp(L / WR)), Math.hypot(r, Z * .8) - 47, 14); };
  const okap = zlej(20, krzywa([[WX - 330, WY + 60, WZ - 10, 40], [WX - 268, WY + 215, WZ + 5, 58], [WX - 110, WY + 318, WZ + 10, 66], [WX + 90, WY + 325, WZ + 5, 66], [WX + 255, WY + 220, WZ - 5, 58], [WX + 330, WY + 50, WZ - 30, 40]]), krzywa([[WX - 190, WY + 270, WZ + 30, 50], [WX - 196, WY + 180, WZ + 62, 28], [WX - 200, WY + 90, WZ + 60, 4]]), krzywa([[WX - 60, WY + 315, WZ + 30, 46], [WX - 66, WY + 220, WZ + 62, 25], [WX - 68, WY + 150, WZ + 58, 4]]), krzywa([[WX + 205, WY + 255, WZ + 20, 48], [WX + 214, WY + 150, WZ + 58, 26], [WX + 216, WY + 50, WZ + 56, 4]]));
  const wierzch = (x, y, z) => smin(smin(gola(x, y, z), kapS(x, y, z), 46), okap(x, y, z), 30);
  for (const [x, y, s, k, L] of G) { const z = pow(x, y), a = k * Math.PI / 180, q = (u, v) => [x + (u * Math.cos(a) - v * Math.sin(a)) * s, y + (u * Math.sin(a) + v * Math.cos(a)) * s];
    const st = (u, r, l) => { const p = q(u, -86), P = [[p[0], p[1], z + 34 * s, r * s]]; for (const [t, g] of [[.14, 1.02], [.32, .9], [.52, .72], [.72, .5], [.88, .5], [1, .06]]) { const X = p[0] - 8 * s * t, Y = p[1] - l * 100 * s * t; P.push([X, Y, pow(X, Y, wierzch) + 12 * s, r * g * s]); } return krzywa(P); };
    lej.push(zlej(16 * s, st(-50, 30, L * .55), st(0, 40, L), st(48, 30, L * .72))); }
  const lejS = min(lej);
  // --- rury wyrastajace z grzbietu: petla z przodu, zlamana z tylu
  const petla = krzywa([[430, 1240, -120, 74], [520, 1560, -150, 70], [680, 1725, -140, 70], [860, 1650, -120, 70], [920, 1440, -80, 70], [880, 1180, -40, 72], [790, 900, 0, 76]]), zlam0 = krzywa([[-140, 1230, -110, 78], [-330, 1330, -140, 74], [-425, 1490, -150, 72], [-430, 1760, -150, 72]]);
  const zlam = (x, y, z) => smax(zlam0(x, y, z), y - 1690 - 46 * Math.sin(x / 21 + 1) - (x + 430) * .4, 6), wnZ = krzywa([[-430, 1600, -150, 48], [-430, 1860, -150, 48]]);
  const koln = min([tuleja([538, 1585, -150], [.45, 1, 0], 96, 24), tuleja([846, 1662, -122], [1, -.75, .1], 96, 24), tuleja([915, 1400, -75], [-.06, -1, .1], 96, 24), tuleja([-372, 1395, -146], [-.6, 1, 0], 98, 24), tuleja([-430, 1590, -150], [0, 1, 0], 96, 24)]);
  const met = (x, y, z) => Math.min(petla(x, y, z), zlam(x, y, z), koln(x, y, z), obr(x, y, z));
  // --- strugi szlamu na zboczach: glebokie, nieliczne, znikaja przy oknie i kapturze
  const fal = (x, y, z) => { const a = Math.atan2(z + 60, x - osX(y)) / Math.PI, g = ss(-130, 60, y) * ss(1480, 950, y) * ss(255, 420, Math.hypot(x - WX, y - WY)); return g * (30 + 24 * ss(700, 100, y)) * (1 - falda(a * 5.2 + .35 * Math.sin(a * 7.3) + .22 * Math.sin(y / 230) + (y - 500) / 2100 + .2)); };
  const szlam = (x, y, z) => { let d = smax(stoz(x, y, z), -12 - y, 50); d = smin(d, jezory(x, y, z), 80) + fal(x, y, z); d = smin(d, kapt(x, y, z), 60); d = smin(d, smin(Math.min(rA(x, y, z), rB(x, y, z)) , kapie(x, y, z), 60), 90); d = smin(d, strugi(x, y, z), 40); return smin(d, kapS(x, y, z), 46); };
  const pust = (x, y, z) => Math.min(dziS(x, y, z), wnZ(x, y, z));
  const cialo = (x, y, z) => { let d = smin(szlam(x, y, z), met(x, y, z), 16); d = smax(d, -Math.min(pust(x, y, z), otwor(x, y, z)), 14); d = smin(d, okap(x, y, z), 30); d = smin(d, kolo(x, y, z), 8); return smin(d, lejS(x, y, z), 16); };
  C.push({ geo: siatka(cialo, [-1350, 1520, -190, 1990, -430, 720], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), l = w(lejS(x, y, z), 7), o = w(okap(x, y, z), 6), k = w(kolo(x, y, z), 6), g = w(pust(x, y, z), 7) * (1 - l), m = Math.max(k, w(met(x, y, z), 7) * (1 - o)) * (1 - l) * (1 - g); return [Math.min(1 - l, 1 - g, 1 - m), l, g, m]; }, 8.5), id: [1, 2, 3, 4] });
  const V = (x, y, z) => new THREE.Vector3(x, y, z), M = (p, r = [0, 0, 0]) => new THREE.Matrix4().compose(V(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), V(1, 1, 1)), dod = (geo, id, m) => C.push({ geo, id: [id], m, cien: false });
  // --- szyba i wyladowanie: jadro za piasta, zygzaki miedzy szprychami
  dod(new THREE.CylinderGeometry(WR + 6, WR + 6, 8, 64), 7, M([WX, WY, WZ - 110], [90, 0, 0]));
  const zyg = (kat, R, r) => { const P = []; for (let i = 0; i <= 4; i++) { const t = i / 4, a = (kat + [0, 13, -11, 9, 0][i]) * Math.PI / 180; P.push([WX + Math.cos(a) * R * t, WY + Math.sin(a) * R * t, WZ - 70, r * [1.5, 1, .8, .55, .12][i]]); } return krzywa(P, .6, 1); };
  dod(siatka(zlej(26, elip([WX, WY, WZ - 70], [98, 98, 40]), zyg(-18, 224, 28), zyg(54, 178, 22), zyg(126, 224, 30), zyg(198, 185, 23), zyg(270, 224, 36)), [WX - 240, WX + 240, WY - 240, WY + 240, WZ - 130, WZ - 10], () => 0, 5), 6);
  // --- zar w dolnej gebie
  { const z = pow(GX, GY) + 24; dod(siatka(krzywa([[GX - 2, GY - 108, z, 34], [GX + 4, GY - 48, z, 47], [GX - 10, GY + 20, z, 32], [GX + 12, GY + 75, z, 17], [GX + 2, GY + 125, z, 3]], .7), [GX - 80, GX + 80, GY - 170, GY + 160, z - 60, z + 60], () => 0, 5), 6); }
  console.log('okno z', WZ, 'geba z', pow(GX, GY)); return C; }
