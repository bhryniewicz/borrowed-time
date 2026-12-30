// Odwrocony, wersja 4: stoi tylem, zgarbiony, glowa pod plaskim kapeluszem odwrocona od widza. Szata, garb, kaptur, peleryna, rekawy, dlonie i cztery wbite kolce to JEDNA bryla; osobno kapelusz, obrecz i zar w rozdartych plecach.
export const PLOTNO = { w: 2900, h: 2440, x0: -1420, y0: -200 };
const RC = [150, 1450, -330], RR = 475;                                                     // obrecz: srodek, promien
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[110, 1590, 440, 215, 1.0], [-20, 790, 610, 170, 1.0]] };
// materialy: 1 szata, 2 dlon, 3 pustka, 4 zelazo, 6 zar, 12 kapelusz
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, dlon, siatka } = B, C = [];
  const jed = (v) => { const l = Math.hypot(...v); return v.map((q) => q / l); };
  const tuleja = (c, os, r, h, k = 12) => { const u = jed(os); return (x, y, z) => { const X = x - c[0], Y = y - c[1], Z = z - c[2], t = X * u[0] + Y * u[1] + Z * u[2], q = Math.sqrt(Math.max(0, X * X + Y * Y + Z * Z - t * t)); return smax(q - r, Math.abs(t) - h, k); }; };
  const min = (F) => (x, y, z) => { let m = 1e9; for (const f of F) { const d = f(x, y, z); if (d < m) m = d; } return m; };
  // --- tulow: masa pochylona w prawo, garb pod kolcami, dol plynie w lewo
  const stoz = zlej(120, krzywa([[-150, 130, -20, 450], [-110, 450, 0, 400], [-30, 800, 0, 370], [60, 1040, 0, 290]]), elip([-40, 1050, 0], [400, 250, 310], -14));
  const poly = zlej(40, krzywa([[-430, 380, 20, 190], [-690, 170, 60, 115], [-910, 70, 80, 56], [-1090, 90, 80, 5]]), krzywa([[-330, 250, 200, 180], [-540, 40, 280, 104], [-740, -45, 290, 48], [-890, -30, 270, 5]]), krzywa([[-50, 450, 190, 160], [-100, 220, 290, 150], [-220, 0, 380, 98], [-380, -70, 360, 52], [-520, -80, 340, 5]]), krzywa([[110, 420, 200, 170], [120, 60, 300, 100], [-20, -85, 360, 44], [-140, -100, 340, 5]]), krzywa([[190, 480, 60, 200], [285, 230, 110, 140], [270, 50, 170, 84], [170, -55, 200, 40], [60, -80, 200, 5]]));
  // --- kark i glowa w kapturze, wysunieta do przodu i w dol, widac tylko potylice
  const glowa = zlej(34, elip([392, 1375, 90], [222, 232, 215], -22), krzywa([[130, 1060, 40, 200], [270, 1190, 60, 165], [360, 1290, 80, 160]]), krzywa([[230, 1290, 190, 60], [190, 1170, 230, 62], [130, 1070, 260, 40], [70, 1010, 270, 5]], .8), krzywa([[540, 1330, 120, 80], [575, 1200, 110, 66], [560, 1090, 110, 36], [520, 1000, 110, 4]], .8), elip([500, 1165, 20], [105, 120, 90]));
  // --- rece: opadaja ciezko, dlonie blisko ciala, grzbietem do widza
  const NB = [-790, 520, 230], NA = [735, 470, 240];
  const rB = krzywa([[-250, 1050, 20, 190], [-520, 940, 60, 172], [-700, 770, 130, 155], [-775, 610, 190, 142]], .9), rA = krzywa([[330, 1010, 20, 190], [570, 910, 70, 176], [715, 730, 150, 158], [742, 560, 200, 146]], .9);
  const strz = (P) => krzywa(P, .55), strzepy = min([strz([[-430, 900, 60, 130], [-460, 720, 80, 92], [-510, 580, 90, 50], [-560, 480, 95, 4]]), strz([[-580, 800, 90, 122], [-630, 620, 110, 80], [-655, 500, 115, 40], [-700, 410, 115, 4]]), strz([[480, 880, 70, 130], [500, 690, 90, 94], [480, 550, 100, 50], [430, 440, 100, 4]]), strz([[630, 780, 130, 120], [625, 600, 150, 80], [595, 480, 155, 38], [545, 400, 150, 4]])]);
  const P1 = [[74, 146, -34], [31, 188, 2], [11, 222, 12], [-10, 214, 22], [-32, 178, 34]];
  const dB = zlej(26, dlon(NB, 258, 1.5, P1, 1, 46), krzywa([[-770, 660, 180, 74], [...NB, 68]])), dA = zlej(26, dlon(NA, 281, 1.55, P1, -1, 46), krzywa([[735, 620, 190, 76], [...NA, 70]]));
  const wylB = elip([-800, 500, 230], [112, 86, 165], 20), wylA = elip([750, 445, 240], [116, 88, 170], -10);
  // --- peleryna: rozdarta na barkach, dluzszy plat na przednim ramieniu
  const pel0 = elip([20, 1010, 10], [500, 330, 372], -10), pel = (x, y, z) => { const a = Math.atan2(z + 40, x - 20) / Math.PI, t = Math.abs(((a * 5.6 + .2) % 1 + 1) % 1 - .5) * 2; const d = pel0(x, y, z) + 12 * (1 - falda(a * 5.6 + .7)) * ss(1250, 1000, y); return smax(d, (790 + 190 * t + 45 * Math.sin(a * 7 + 1) + .12 * x) - y, 8); };
  const fal = (x, y, z) => { const a = Math.atan2(z + 60, x + 90) / Math.PI, g = ss(-130, 60, y) * ss(1080, 800, y) * (1 - .85 * ss(170, 320, x)); return g * (32 + 24 * ss(700, 100, y)) * (1 - falda(a * 5.2 + .32 * Math.sin(a * 7.1 + .6) + .16 * Math.sin(y / 260) + (y - 500) / 2000 + .22)); };
  const fR = (x, y, z) => 24 * ss(-330, -480, x) * (1 - falda((y * .75 + z * .3 - x * .7) / 185 + .3)) + 24 * ss(420, 560, x) * (1 - falda((y * .8 + z * .3 + x * .62) / 185 + .1));
  const szata0 = (x, y, z) => { let d = smax(stoz(x, y, z), -12 - y, 50); d = smin(d, poly(x, y, z), 80) + fal(x, y, z); d = smin(d, smin(Math.min(rA(x, y, z), rB(x, y, z)) + fR(x, y, z), strzepy(x, y, z), 60), 90); d = smin(d, pel(x, y, z), 12); return smin(d, glowa(x, y, z) + 14 * (1 - falda(Math.atan2(y - 1000, x - 60) * 3.4 + .15 + z / 900)) * ss(1420, 1200, y), 50); };
  const pow = (x, y) => { let z = 800; for (let i = 0; i < 90; i++) { const d = szata0(x, y, z); if (d < 2) break; z -= Math.max(2, d * .7); if (z < -200) break; } return z; };
  // --- cztery wbite kolce: trzon, dwa kolnierze, dlugie ostrze; szata wybrzusza sie wokol wbicia
  const kol = (a, b, s) => { const L = (t) => a.map((q, i) => mix(q, b[i], t)), os = b.map((q, i) => q - a[i]), P = (t, r) => [...L(t), r * s]; return zlej(8, krzywa([P(0, 58), P(.25, 54), P(.52, 50), P(.60, 66), P(.70, 48), P(.86, 24), P(1, 3)], 1, 7), tuleja(L(.27), os, 98 * s, 24 * s, 14), tuleja(L(.56), os, 88 * s, 22 * s, 14)); };
  const bula = (a, b, s) => { const L = (t) => a.map((q, i) => mix(q, b[i], t)); return krzywa([[...L(-.05), 170 * s], [...L(.08), 130 * s], [...L(.17), 88 * s]]); };
  const K = [[[10, 1120, 150], [-125, 2050, 130], 1.12], [[-190, 1070, 180], [-610, 1640, 260], 1.0], [[-330, 900, 190], [-900, 1200, 330], .9], [[430, 1010, -10], [880, 1370, -30], .92]];
  const kolce = min(K.map((k) => kol(...k))), buly = min(K.map((k) => bula(...k)));
  // --- rozdarcie wzdluz kregoslupa: ciemny otwor, w nim zar, trzy zelazne klamry
  const OS = (y) => mix(-105, 15, ss(400, 1050, y)) + 14 * Math.sin(y / 95), ZS = [1050, 940, 810, 670, 530, 390].map((y) => [OS(y), y, pow(OS(y), y)]);
  const rana = krzywa(ZS.map((p, i) => [p[0], p[1], p[2] + 14, [5, 40, 66, 60, 38, 4][i]]), 1.2);
  const warga = min([-1, 1].map((s) => krzywa(ZS.map((p, i) => [p[0] + s * [3, 46, 74, 68, 44, 5][i], p[1], p[2] - 8, [8, 18, 24, 22, 16, 5][i]]))));
  const klam = min([[948, 98, 12], [610, 100, -9], [476, 74, 7]].map(([y, r, k]) => { const x = OS(y), a = pow(x - r, y - k), b = pow(x + r, y + k), z = Math.max(a, b, pow(x, y)) + 34; return krzywa([[x - r - 14, y - k - 4, a - 26, 24], [x - r + 4, y - k, a + 30, 23], [x, y, z + 14, 21], [x + r - 4, y + k, b + 30, 23], [x + r + 14, y + k + 4, b - 26, 24]]); }));
  const szata = (x, y, z) => { let d = smin(szata0(x, y, z), buly(x, y, z), 60); d = smin(d, warga(x, y, z), 26); d = smax(d, -rana(x, y, z), 14); return smax(smax(d, -wylA(x, y, z), 14), -wylB(x, y, z), 14); };
  const met = (x, y, z) => Math.min(kolce(x, y, z), klam(x, y, z)), rece = (x, y, z) => Math.min(dA(x, y, z), dB(x, y, z)), pust = (x, y, z) => Math.min(rana(x, y, z), wylA(x, y, z), wylB(x, y, z));
  const cialo = (x, y, z) => smin(smin(szata(x, y, z), rece(x, y, z), 12), met(x, y, z), 10);
  C.push({ geo: siatka(cialo, [-1200, 1000, -190, 2075, -400, 640], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), m = w(met(x, y, z), 6), r = w(rece(x, y, z), 7) * (1 - m), g = w(pust(x, y, z), 7) * (1 - r) * (1 - m); return [Math.min(1 - r, 1 - g, 1 - m), r, g, m]; }, 8.5), id: [1, 2, 3, 4] });
  const M = (p, r = [0, 0, 0]) => new THREE.Matrix4().compose(new THREE.Vector3(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), new THREE.Vector3(1, 1, 1));
  // --- kapelusz: plaska tarcza z zadarta krawedzia, niskie sciete denko; zjezdza w prawo, bo glowa patrzy w dol i od nas
  const kap = (x, y, z) => { const Y = y - 44 * Math.pow(Math.abs(x) / 350, 3) - 40 * Math.pow(Math.max(0, -z) / 300, 2) - 9 * Math.sin(x / 80 + z / 110); let d = zlej(26, elip([0, 0, 0], [345, 38, 270]), krzywa([[-280, 0, 0, 32], [-370, 6, 10, 24], [-440, 22, 20, 4]]), krzywa([[280, 0, 0, 32], [370, 0, 20, 23], [430, 14, 20, 4]]))(x, Y, z); const den = smax(elip([-10, 20, -20], [178, 230, 155])(x, y, z), y - 118 - x * .14, 16); return smin(d, den, 30); };
  C.push({ geo: siatka(kap, [-460, 460, -80, 210, -330, 330], () => 0, 7.5), id: [12], m: M([425, 1530, 90], [8, 0, -31]) });
  // --- obrecz: jeden pekniety krag za glowa
  const A0 = 66, A1 = 66 + 344, N = 26, og = krzywa(Array.from({ length: N + 1 }, (_, i) => { const t = i / N, a = mix(A0, A1, t) * Math.PI / 180, r = RR + 7 * Math.sin(i * 1.7); return [RC[0] + Math.cos(a) * r, RC[1] + Math.sin(a) * r, RC[2], 25 * Math.min(1, .12 + Math.min(t, 1 - t) * 9)]; }), 1, 4);
  C.push({ geo: siatka(og, [RC[0] - RR - 50, RC[0] + RR + 50, RC[1] - RR - 50, RC[1] + RR + 50, RC[2] - 40, RC[2] + 40], () => 0, 7), id: [6], cien: false });
  // --- zar w plecach: dlugi waski plomien
  const zar = krzywa(ZS.map((p, i) => [p[0] + [0, 5, -4, 5, -3, 0][i], p[1] - [22, 0, 0, 0, 0, -24][i], p[2] - 46, [3, 19, 38, 33, 18, 3][i]]), .8);
  C.push({ geo: siatka(zar, [-260, 180, 340, 1080, 0, 560], () => 0, 5), id: [6], cien: false });
  console.log('powierzchnia plecow z:', ZS.map((p) => Math.round(p[2])).join(' '));
  return C; }
