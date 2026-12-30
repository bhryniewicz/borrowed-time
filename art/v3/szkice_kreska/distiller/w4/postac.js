// Glowny destylator, wersja 4: wyprostowany kaptur z dziobem-kranem, struga do kolby w brzuchu. Szata, kaptur, rece-wypustki, dziob, waz i kolnierz to JEDNA bryla; osobno tylko kolba i to, co swieci.
export const PLOTNO = { w: 2760, h: 2360, x0: -1330, y0: -230 };
const FX = 170, FY = 610, FR = 292, FZ = 215, LY = 668, SX = 214;                           // kolba: srodek, promien; lustro wywaru; os strugi
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[FX + 5, FY - 30, 620, 400, 1.0], [SX + 5, 1190, 490, 260, .8]] };
// materialy: 1 szata, 3 pustka, 4 metal, 5 mosiadz, 6 zar wywaru, 7 wywar, 8 puste szklo, 10 odblask szkla
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, siatka } = B, C = [];
  const jed = (v) => { const l = Math.hypot(...v); return v.map((q) => q / l); };
  const tuleja = (c, os, r, h, k = 12) => { const u = jed(os); return (x, y, z) => { const X = x - c[0], Y = y - c[1], Z = z - c[2], t = X * u[0] + Y * u[1] + Z * u[2], q = Math.sqrt(Math.max(0, X * X + Y * Y + Z * Z - t * t)); return smax(q - r, Math.abs(t) - h, k); }; };
  const min = (F) => (x, y, z) => { let m = 1e9; for (const f of F) { const d = f(x, y, z); if (d < m) m = d; } return m; };
  // --- tulow: prosty stozek, ramiona opadaja od kaptura, dol rozlewa sie w poly plynace do tylu
  const stoz = zlej(110, krzywa([[-30, 120, -20, 570], [30, 480, 0, 490], [80, 850, 0, 400], [70, 1120, 0, 315], [50, 1320, 10, 215]]), elip([190, 600, 40], [400, 420, 330]));
  const poly = zlej(40, krzywa([[-420, 330, 30, 200], [-680, 130, 60, 118], [-900, 40, 80, 58], [-1080, 45, 80, 5]]), krzywa([[-300, 230, 220, 180], [-500, 30, 300, 105], [-690, -50, 300, 50], [-840, -50, 280, 5]]), krzywa([[-60, 190, 340, 170], [-170, 0, 390, 100], [-310, -70, 370, 55], [-440, -85, 350, 5]]), krzywa([[230, 190, 340, 165], [200, -5, 390, 92], [70, -90, 370, 44], [-50, -110, 350, 5]]), krzywa([[430, 230, 200, 170], [500, 30, 270, 100], [410, -65, 270, 50], [300, -90, 260, 5]]), krzywa([[430, 330, 60, 190], [630, 150, 90, 115], [745, 10, 110, 60], [700, -65, 120, 5]]));
  // --- kaptur: wielka glowa, prosta, szpic lekko odgiety do tylu, dwa rabki spadaja na ramiona
  const kapt = zlej(60, elip([62, 1500, 40], [318, 318, 270], -3), krzywa([[30, 1710, 10, 190], [-15, 1885, -10, 104], [-80, 2005, -30, 48], [-185, 2055, -40, 4]]), krzywa([[-150, 1420, 60, 120], [-190, 1250, 90, 100], [-170, 1080, 140, 60], [-215, 960, 160, 5]]), krzywa([[290, 1420, 60, 100], [385, 1250, 70, 92], [430, 1120, 110, 55], [455, 990, 150, 5]]));
  const rabek = krzywa([[-90, 1200, 235, 44], [-192, 1380, 250, 58], [-190, 1575, 240, 64], [-75, 1750, 215, 68], [70, 1808, 205, 68], [215, 1735, 205, 64], [312, 1570, 210, 58], [326, 1385, 215, 52], [265, 1215, 225, 42]]);
  const otK = zlej(30, elip([68, 1490, 330], [192, 258, 240], 0), elip([95, 1270, 380], [130, 110, 190]));
  // --- rece-wypustki: tylna wzniesiona do ciosu, przednia nisko, siega do przodu; dlon rozchodzi sie na trzy macki
  const rB = zlej(44, krzywa([[-190, 1130, 10, 190], [-470, 1060, 40, 172], [-705, 1120, 90, 146], [-815, 1310, 130, 112], [-838, 1490, 150, 106], [-848, 1600, 150, 120]], .9), krzywa([[-870, 1610, 150, 82], [-955, 1735, 165, 56], [-960, 1870, 175, 38], [-880, 1960, 180, 21], [-800, 1940, 180, 5]]), krzywa([[-830, 1640, 155, 76], [-805, 1780, 185, 52], [-730, 1880, 200, 35], [-630, 1885, 205, 19], [-590, 1815, 200, 5]]), krzywa([[-800, 1560, 160, 74], [-690, 1600, 195, 46], [-590, 1665, 210, 29], [-515, 1640, 205, 15], [-505, 1575, 200, 5]]));
  const rA = zlej(44, krzywa([[290, 1120, 10, 185], [570, 1040, 50, 165], [770, 850, 120, 134], [890, 640, 180, 104], [960, 480, 200, 100]], .9), krzywa([[930, 520, 200, 74], [1070, 500, 220, 48], [1165, 425, 225, 30], [1165, 335, 220, 16], [1105, 310, 215, 5]]), krzywa([[965, 470, 200, 80], [1010, 330, 215, 54], [990, 205, 215, 35], [905, 150, 210, 18], [850, 190, 205, 5]]), krzywa([[900, 520, 205, 70], [855, 385, 225, 44], [775, 310, 230, 27], [705, 335, 225, 14], [695, 395, 220, 5]]));
  // strzepy rekawa: szerokie, plaskie, jeden kierunek
  const strz = (P) => krzywa(P, .55), strzepy = min([strz([[-420, 1010, 40, 130], [-450, 830, 60, 92], [-500, 690, 70, 50], [-540, 580, 75, 4]]), strz([[-560, 1030, 60, 125], [-615, 850, 80, 86], [-680, 720, 90, 44], [-735, 630, 95, 4]]), strz([[-700, 1090, 90, 118], [-775, 950, 100, 74], [-850, 850, 105, 38], [-915, 790, 105, 4]]), strz([[600, 930, 60, 120], [610, 760, 80, 82], [585, 630, 90, 42], [545, 535, 90, 4]]), strz([[745, 800, 110, 106], [735, 640, 125, 68], [700, 530, 130, 34], [655, 450, 130, 4]])]);
  const faR = min([krzywa([[-260, 1230, 140, 36], [-480, 1165, 200, 44], [-690, 1200, 235, 44], [-790, 1360, 250, 36], [-815, 1500, 235, 6]], 1, 12), krzywa([[430, 1150, 150, 32], [610, 1070, 200, 42], [780, 890, 250, 40], [880, 690, 280, 30], [915, 560, 280, 5]], 1, 12)]);
  // --- wneka na kolbe: ciemny otwor, po bokach grube poly szaty rozchylone jak kurtyna, nizsza zachodzi na szklo
  const wneka = zlej(60, elip([FX, FY, 330], [FR + 42, FR + 48, 330]), elip([FX + 20, 930, 330], [135, 130, 210]));
  const kurt = zlej(24, krzywa([[20, 1110, 280, 40], [-90, 960, 330, 60], [-190, 770, 350, 74], [-205, 560, 370, 78], [-115, 350, 420, 84], [60, 262, 450, 86], [260, 262, 440, 80], [430, 370, 400, 72], [520, 570, 340, 66], [500, 780, 310, 62], [410, 960, 290, 52], [340, 1090, 260, 36]]), krzywa([[-150, 480, 420, 66], [-70, 385, 480, 52], [30, 345, 510, 30], [115, 352, 515, 5]]));
  const marsz = (x, y, z) => { const a = Math.atan2(y - FY, x - FX), r = Math.hypot(x - FX, y - FY); return 17 * Math.sin(a * 9 + 1.6 * Math.sin(a * 2 + .5) + r / 95) * ss(290, 350, r) * ss(980, 860, y); };
  // --- metal: dziob-kran wychodzacy z pustki kaptura, waz z dzioba do ramienia; mosiezny kolnierz kolby pochylony do widza
  const DZ = 350, dziob = zlej(12, krzywa([[-40, 1545, 130, 96], [20, 1590, 250, 98], [115, 1612, DZ, 92], [198, 1562, DZ + 8, 78], [220, 1470, DZ + 4, 64], [216, 1392, DZ, 56]]), tuleja([215, 1385, DZ], [.06, 1, 0], 80, 24), tuleja([12, 1584, 236], [.62, .32, .75], 124, 26));
  const waz = krzywa([[270, 1590, 60, 58], [420, 1690, 90, 58], [600, 1665, 110, 56], [690, 1500, 120, 56], [665, 1310, 90, 56], [560, 1160, 60, 58], [430, 1060, 60, 60]]), kolW = min([tuleja([400, 1680, 88], [1, .5, .1], 78, 22), tuleja([545, 1692, 104], [1, -.2, .1], 74, 20), tuleja([682, 1560, 130], [.35, -1, -.2], 74, 20), tuleja([678, 1365, 98], [-.15, -1, -.1], 74, 20), tuleja([600, 1212, 70], [-.6, -1, 0], 74, 20)]);
  const met = (x, y, z) => smin(dziob(x, y, z), Math.min(waz(x, y, z), kolW(x, y, z)), 14);
  const OK = [0, 1, .42], NZ = FZ + 85, kol = zlej(10, tuleja([SX - 18, 902, NZ], OK, 112, 60), tuleja([SX - 14, 985, NZ + 30], OK, 142, 24), tuleja([SX - 20, 862, NZ - 10], OK, 146, 22)), gar = tuleja([SX - 14, 992, NZ + 34], OK, 104, 34, 8);
  const fal = (x, y, z) => { const a = Math.atan2(z + 60, x - 60) / Math.PI, r = Math.hypot((x - FX) / 1.05, y - FY), g = ss(-130, 60, y) * ss(1130, 820, y) * (z > 0 ? ss(330, 480, r) : 1); return g * (32 + 24 * ss(700, 100, y)) * (1 - falda(a * 5.4 + .32 * Math.sin(a * 7.1 + .6) + .16 * Math.sin(y / 260) + (y - 500) / 2600 + .1)); };
  const szata = (x, y, z) => { let d = smax(stoz(x, y, z), -12 - y, 50); d = smin(d, poly(x, y, z), 80) + fal(x, y, z); d = smin(d, kapt(x, y, z), 70); d = smin(d, smin(Math.min(rA(x, y, z), rB(x, y, z)), strzepy(x, y, z), 60), 90); d = smin(d, faR(x, y, z), 40); return smin(d, rabek(x, y, z), 40); };
  const dziury = (x, y, z) => Math.min(otK(x, y, z), wneka(x, y, z));
  const cialo = (x, y, z) => { let d = smax(szata(x, y, z), -dziury(x, y, z), 18); d = smin(d, kurt(x, y, z) + marsz(x, y, z), 40); d = smin(d, met(x, y, z), 12); return smin(d, smax(kol(x, y, z), -gar(x, y, z), 6), 10); };
  C.push({ geo: siatka(cialo, [-1150, 1300, -210, 2060, -430, 660], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), b = w(kol(x, y, z), 7), m = w(met(x, y, z), 6) * (1 - b), g = Math.max(w(dziury(x, y, z), 6) * (1 - w(kurt(x, y, z), 9)) * (1 - m) * (1 - b), w(gar(x, y, z), 5)); return [Math.min(1 - b, 1 - g, 1 - m), b * (1 - w(gar(x, y, z), 5)), g, m]; }, 8.5), id: [1, 5, 3, 4] });
  const dod = (geo, id) => C.push({ geo, id: Array.isArray(id) ? id : [id], cien: false });
  // --- kolba: u gory puste ciemne szklo, nizej wywar; lustro, struga, osad i babelki swieca
  const kula = elip([FX, FY, FZ], [FR, FR, FR]);
  dod(siatka(kula, [FX - 310, FX + 310, FY - 310, FY + 310, FZ - 20, FZ + 310], (x, y) => { const t = clamp(.5 + (LY - y + 6 * Math.sin(x / 60)) / 40); return [1 - t, t, 0, 0]; }, 8), [8, 7]);
  const PZ = FZ + FR + 14;
  dod(siatka(elip([FX, LY, PZ], [FR * .955, 36, 12]), [FX - 300, FX + 300, LY - 50, LY + 50, PZ - 30, PZ + 10], () => 0, 4), 11);
  dod(siatka(elip([SX - 8, LY - 2, PZ + 8], [66, 17, 10]), [SX - 90, SX + 80, LY - 30, LY + 30, PZ - 10, PZ + 25], () => 0, 4), 6);
  dod(siatka(krzywa([[SX + 8, 1400, DZ + 4, 30], [SX + 4, 1330, DZ + 6, 25], [SX - 8, 1200, DZ + 10, 21], [SX - 4, 1100, DZ + 14, 24], [SX - 12, 1008, DZ + 16, 30]]), [SX - 60, SX + 60, 980, 1440, DZ - 40, DZ + 60], () => 0, 5), 6);
  const osad = (x, y, z) => smax(elip([FX, FY, PZ], [FR - 26, FR - 24, 40])(x, y, z), y - (430 + 85 * Math.exp(-(((x - SX) / 62) ** 2)) + 16 * Math.sin(x / 31) + 9 * Math.sin(x / 13 + 1)), 10);
  dod(siatka((x, y, z) => smin(osad(x, y, z), krzywa([[SX - 2, 575, PZ, 4], [SX + 6, 540, PZ, 15], [SX, 480, PZ, 34]])(x, y, z), 24), [FX - 290, FX + 290, FY - 300, 850, PZ - 50, PZ + 50], () => 0, 6), 6);
  dod(siatka(krzywa([[SX - 14, 850, PZ + 4, 14], [SX - 11, 750, PZ + 6, 16], [SX - 8, LY, PZ + 8, 20]]), [SX - 60, SX + 50, LY - 30, 870, PZ - 30, PZ + 40], () => 0, 4), 6);
  for (const [x, y, r] of [[60, 560, 19], [10, 505, 12], [310, 575, 22], [355, 510, 13], [290, 500, 10], [108, 622, 11], [372, 628, 12]]) dod(siatka(elip([x, y, PZ], [r, r, r]), [x - 30, x + 30, y - 30, y + 30, PZ - 30, PZ + 30], () => 0, 4), 6);
  // odblask na pustym szkle
  dod(siatka(krzywa([[-62, 715, PZ + 5, 4], [-30, 780, PZ + 5, 15], [30, 835, PZ + 5, 17], [80, 858, PZ + 5, 4]]), [-100, 120, 690, 890, PZ - 25, PZ + 35], () => 0, 4), 10);
  return C; }
