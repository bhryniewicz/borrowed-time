// Pan 777, wersja 4: zywy automat. Plaszcz, barki, kolnierz, rekawy, dlonie i rama automatu wrosnieta w piers to JEDNA bryla; osobno tylko kapelusz, dzwignia z kula i to, co swieci.
// UWAGA: tej postaci nie wolno odbijac (siodemki).
export const PLOTNO = { w: 2740, h: 2260, x0: -1410, y0: -200 };
const MP = [115, 800, 400], MR = [-3, 9, -5];                                             // automat: srodek bebnow, obrot (st.)
const HP = [170, 1560, 110], HR = [-15, 6, -13];                                          // kapelusz
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[125, 800, 640, 250, 1.0], [85, 400, 610, 170, 1.0]] };
// materialy: 1 plaszcz, 2 dlon, 3 pustka, 4 metal, 5 rama automatu, 6 siodemki i zar, 7 bebny, 8 ciemny brzeg bebna, 9 wstazka, 10 kula, 12 kapelusz, 13 oczy, 14 monety
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, dlon, piesc, siatka } = B, C = [];
  const M = (p, r = [0, 0, 0]) => new THREE.Matrix4().compose(new THREE.Vector3(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), new THREE.Vector3(1, 1, 1));
  const wloc = (m, f) => { const e = m.clone().invert().elements; return (x, y, z) => f(e[0] * x + e[4] * y + e[8] * z + e[12], e[1] * x + e[5] * y + e[9] * z + e[13], e[2] * x + e[6] * y + e[10] * z + e[14]); };
  const box = (c, h, r = 12) => (x, y, z) => { const a = Math.abs(x - c[0]) - h[0] + r, b = Math.abs(y - c[1]) - h[1] + r, d = Math.abs(z - c[2]) - h[2] + r; return Math.hypot(Math.max(a, 0), Math.max(b, 0), Math.max(d, 0)) + Math.min(0, Math.max(a, b, d)) - r; };
  const min = (F) => (x, y, z) => { let m = 1e9; for (const f of F) { const d = f(x, y, z); if (d < m) m = d; } return m; };
  const dod = (geo, id, m, cien = false) => C.push({ geo, id: Array.isArray(id) ? id : [id], m, cien });
  // --- plaszcz: ciezka gora, garb, dol plynie do tylu jak dym
  const stoz = zlej(120, krzywa([[-90, 130, -20, 470], [-20, 480, 0, 425], [60, 850, 10, 420], [70, 1080, 10, 330]]), elip([60, 1080, -20], [500, 230, 300], -4));
  const poly = zlej(40, krzywa([[-380, 380, 20, 190], [-640, 170, 60, 115], [-860, 70, 80, 56], [-1030, 85, 80, 5]]), krzywa([[-270, 250, 200, 180], [-470, 40, 280, 104], [-660, -45, 290, 48], [-810, -35, 270, 5]]), krzywa([[-40, 190, 330, 165], [-150, 0, 380, 98], [-300, -70, 360, 52], [-430, -80, 340, 5]]), krzywa([[240, 200, 330, 160], [200, 0, 380, 90], [70, -85, 360, 44], [-50, -100, 340, 5]]), krzywa([[430, 280, 190, 160], [490, 60, 250, 98], [400, -50, 260, 48], [290, -80, 250, 5]]), krzywa([[540, 960, 0, 125], [600, 720, 10, 120], [580, 470, 20, 130]]), krzywa([[420, 380, 50, 170], [610, 170, 80, 104], [690, 30, 100, 54], [640, -60, 110, 5]]));
  // --- glowa w kolnierzu: dwa sterczace rogi kolnierza, w srodku pustka
  const glowa = zlej(70, elip([155, 1410, 60], [250, 230, 215]), elip([110, 1200, 60], [370, 160, 250], -4));
  const koln = zlej(26, krzywa([[120, 1165, 330, 62], [-40, 1205, 310, 74], [-140, 1310, 230, 74], [-190, 1430, 160, 54], [-255, 1545, 110, 5]], .9), krzywa([[150, 1160, 330, 60], [310, 1190, 300, 70], [410, 1280, 220, 70], [470, 1385, 150, 48], [555, 1470, 110, 5]], .9));
  const jama = elip([160, 1425, 330], [190, 235, 235], 4);
  // --- rece: tylna wysunieta, lokiec wysoko, dlon zwisa i siega; przednia trzyma dzwignie jak berlo
  const NB = [-905, 640, 260], NA = [862, 890, 330];
  const rB = krzywa([[-270, 1110, 20, 190], [-560, 1100, 60, 178], [-790, 960, 130, 158], [-895, 750, 200, 150]], .9), rA = krzywa([[420, 1080, 20, 175], [660, 890, 60, 168], [850, 640, 170, 166], [905, 735, 270, 158]], .9);
  const strz = (P) => krzywa(P, .55), strzepy = min([strz([[-430, 1030, 50, 135], [-470, 840, 70, 96], [-520, 690, 80, 52], [-560, 570, 85, 4]]), strz([[-590, 1030, 80, 125], [-660, 850, 100, 84], [-705, 700, 105, 42], [-770, 600, 105, 4]]), strz([[640, 830, 70, 135], [660, 630, 90, 96], [640, 480, 100, 52], [590, 360, 100, 4]]), strz([[800, 680, 170, 128], [810, 500, 180, 82], [770, 380, 180, 40], [710, 300, 175, 4]])]);
  const dB = zlej(30, dlon(NB, 246, 1.62, [[80, 112, -34], [38, 168, 30], [12, 200, 36], [-13, 192, 40], [-42, 158, 44]], 1, 46), krzywa([[-870, 800, 210, 74], [...NB, 68]]));
  // piesc w ukladzie dzwigni: lokalne x = wzdluz trzonka w gore, y = na zewnatrz
  const la = 7 * Math.PI / 180, ls = Math.sin(la), lc = Math.cos(la), S = 1.55, p0 = piesc([0, 0, 0], 168, S), kciuk = krzywa([[-20 * S, 70 * S, 34 * S, 30 * S], [16 * S, 48 * S, 82 * S, 28 * S], [44 * S, 8 * S, 98 * S, 23 * S], [48 * S, -22 * S, 90 * S, 15 * S]]), grzbiet = elip([-4 * S, 46 * S, 4 * S], [74 * S, 50 * S, 62 * S]);
  const pz = (x, y, z) => { const X = x - NA[0], Y = y - NA[1]; return [X * ls + Y * lc, X * lc - Y * ls, z - NA[2]]; }, dA = (x, y, z) => { const q = pz(x, y, z); return smin(smin(p0(...q), grzbiet(...q), 14 * S), kciuk(...q), 9); };
  const wylB = elip([-925, 640, 260], [116, 84, 165], 24), wylA = elip([912, 850, 330], [118, 100, 175], -8);
  // --- automat: rama z trzema oknami, gzyms z rogami, belka, skrzynia z paszcza wyplaty
  const am = M(MP, MR), fale = (x) => 8 * Math.sin(x / 90 + .6) + 5 * Math.sin(x / 37);
  const okna = min([-196, 0, 196].map((x) => box([x, 0, 0], [83, 172, 200], 14))), paszcza = zlej(20, box([0, -386, 0], [200, 88, 260], 40), box([0, -340, 0], [140, 60, 260], 20));
  const gzyms = (x, y, z) => { const Y = y - 34 * Math.cos(x / 260) - fale(x); return Math.min(box([0, 218, -30], [362, 42, 118], 16)(x, Y, z), box([0, 268, -50], [318, 26, 96], 14)(x, Y, z)); }, rogi = min([krzywa([[-310, 232, 30, 46], [-395, 262, 40, 38], [-432, 345, 30, 5]]), krzywa([[310, 232, 30, 46], [385, 262, 50, 38], [420, 345, 50, 5]]), krzywa([[-60, 290, 0, 30], [0, 345, 20, 34], [60, 290, 0, 30]])]);
  const belka = (x, y, z) => box([0, -226, -20], [388, 42, 122], 16)(x, y + 26 * Math.cos(x / 260) - fale(x + 60) - 20, z), warga = krzywa([[-215, -430, 50, 26], [-130, -492, 100, 34], [0, -508, 120, 38], [130, -492, 100, 34], [215, -430, 50, 26]]);
  const kly = min([[-128, 88], [-48, 66], [40, 92], [122, 62]].map(([x, l]) => krzywa([[x, -272, 74, 27], [x + 3, -290 - l * .5, 80, 18], [x + 8, -290 - l, 76, 3]])));
  const rama0 = (x, y, z) => { let d = smax(box([0, -10, -60], [336, 230, 92], 20)(x, y, z), -okna(x, y, z), 8); d = smin(d, smax(box([0, -400, -60], [300, 170, 110], 40)(x, y, z), -paszcza(x, y, z), 12), 10); d = Math.min(d, smin(gzyms(x, y, z), rogi(x, y, z), 18), belka(x, y, z)); d = smin(d, warga(x, y, z), 14); return Math.min(d, kly(x, y, z)); };
  const rama = wloc(am, rama0), dziuraO = wloc(am, (x, y, z) => Math.min(okna(x, y, z), paszcza(x, y, z))), wneka = wloc(am, zlej(30, box([0, 20, 90], [372, 300, 240], 60), box([0, -330, 90], [318, 210, 240], 60)));
  // klapy plaszcza: rozchylone jak kurtyna, zachodza na boki ramy
  const platy = min([krzywa([[-60, 1185, 320, 50], [-215, 1090, 360, 74], [-305, 920, 420, 88], [-300, 740, 440, 74], [-250, 560, 440, 90], [-240, 380, 450, 78], [-330, 200, 430, 84], [-470, 80, 380, 10]], .75), krzywa([[320, 1180, 300, 48], [470, 1070, 320, 68], [540, 900, 370, 84], [525, 720, 410, 70], [470, 540, 430, 84], [430, 360, 430, 70], [390, 200, 420, 64], [270, 80, 410, 10]], .75), krzywa([[-225, 340, 440, 74], [-70, 232, 500, 66], [100, 205, 515, 62], [270, 232, 500, 62], [420, 350, 430, 68]], .8)]);
  // rozdarte zeby plaszcza zachodza na rame - plaszcz trzyma automat jak lapa
  const zeby = min([krzywa([[-290, 890, 440, 74], [-215, 800, 480, 46], [-165, 712, 490, 4]], .6), krzywa([[-260, 560, 450, 72], [-180, 480, 500, 42], [-135, 400, 505, 4]], .6), krzywa([[520, 860, 390, 74], [455, 755, 450, 46], [418, 660, 465, 4]], .6), krzywa([[465, 520, 430, 70], [385, 440, 480, 40], [345, 360, 490, 4]], .6)]), klapy = zlej(30, platy, zeby);
  const fal = (x, y, z) => { const a = Math.atan2(z + 60, x - 20) / Math.PI, g = ss(-130, 60, y) * ss(1130, 780, y); return g * (32 + 24 * ss(700, 100, y)) * (1 - falda(a * 5.2 + .32 * Math.sin(a * 7.1 + .6) + .16 * Math.sin(y / 260) + (y - 500) / 2200 + .3)); };
  const fR = (x, y, z) => 24 * ss(-330, -500, x) * (1 - falda((y * .9 + z * .3 - x * .55) / 180 + .3)) + 24 * ss(470, 600, x) * (1 - falda((y * .8 + z * .3 + x * .6) / 180 + .1));
  const szata = (x, y, z) => { let d = smax(stoz(x, y, z), -12 - y, 50); d = smin(d, poly(x, y, z), 80) + fal(x, y, z); d = smin(d, smin(Math.min(rA(x, y, z), rB(x, y, z)) + fR(x, y, z), strzepy(x, y, z), 60), 90); d = smin(d, glowa(x, y, z), 60); d = smin(d, koln(x, y, z), 26); return smax(smax(d, -wylA(x, y, z), 14), -wylB(x, y, z), 14); };
  const pust = (x, y, z) => Math.min(jama(x, y, z), wneka(x, y, z), wylA(x, y, z), wylB(x, y, z)), rece = (x, y, z) => Math.min(dA(x, y, z), dB(x, y, z));
  const cialo = (x, y, z) => { let d = smax(szata(x, y, z), -Math.min(jama(x, y, z), wneka(x, y, z)), 16); d = Math.min(d, rama(x, y, z)); d = smin(d, klapy(x, y, z), 30); return smin(d, rece(x, y, z), 12); };
  dod(siatka(cialo, [-1300, 1130, -190, 1680, -380, 680], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), k = w(klapy(x, y, z), 16), r = w(rece(x, y, z), 7), m = w(rama(x, y, z), 6) * (1 - k) * (1 - r), g = Math.max(w(pust(x, y, z), 7), w(dziuraO(x, y, z), -2)) * (1 - k) * (1 - r) * (1 - w(rama(x, y, z), 4)); return [Math.min(1 - r, 1 - g, 1 - m), r, g, m]; }, 8.5), [1, 2, 3, 5], undefined, true);
  // --- bebny: wspolna os, wypukle; brzegi ciemnieja jak na zakrecie
  const CZ = -285, CR = 300, bw = (R, g) => (x, y, z) => Math.abs(Math.hypot(y, z - CZ) - R) - g;
  for (const x of [-196, 0, 196]) dod(siatka((X, y, z) => smax(Math.hypot(y, z - CZ) - CR, Math.abs(X - x) - 88, 6), [x - 100, x + 100, -200, 200, -120, 40], (X, y) => { const t = clamp(.5 + (Math.abs(y) - 138 + 5 * Math.sin(X / 14)) / 30); return [1 - t, t, 0, 0]; }, 7), [7, 8], am);
  const W7 = [[-64, 94], [64, 94], [64, 52], [14, -26], [0, -96], [-56, -96], [-34, -22], [8, 44], [-26, 44], [-36, 18], [-64, 18]].map(([x, y]) => [x * 1.08, y * 1.12]);
  const wiel = (P) => (x, y) => { let d = 1e9, s = 1; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const [ax, ay] = P[i], [bx, by] = P[j], ex = bx - ax, ey = by - ay, wx = x - ax, wy = y - ay, t = clamp((wx * ex + wy * ey) / (ex * ex + ey * ey)); d = Math.min(d, Math.hypot(wx - ex * t, wy - ey * t)); const a = y >= ay, b = y < by, c = ex * wy > ey * wx; if ((a && b && c) || (!a && !b && !c)) s = -s; } return s * d; }, p7 = wiel(W7), sk = bw(CR + 6, 9);
  for (const x of [-196, 0, 196]) dod(siatka((X, y, z) => smax(p7(X - x, y) - 3, sk(X, y, z), 4), [x - 95, x + 95, -130, 130, -70, 45], () => 0, 4), 6, am);
  // --- zar w paszczy i lampki na gzymsie
  const jez = (x, h, r, k) => krzywa([[x, -470, 20, r * 1.2], [x + k * .5, -462 + h * .3, 20, r * .85], [x - k * .5, -462 + h * .7, 20, r * .45], [x + k, -462 + h, 20, 3]], .6);
  dod(siatka(zlej(18, jez(0, 128, 44, 12), jez(-72, 92, 36, -12), jez(78, 98, 36, 14), jez(-128, 52, 26, -8), jez(134, 54, 26, 8)), [-190, 190, -520, -290, -40, 80], () => 0, 5), 6, am);
  for (const x of [-290, -145, 0, 145, 290]) dod(new THREE.SphereGeometry(17, 16, 12), 6, am.clone().multiply(M([x, 218 + 34 * Math.cos(x / 260) + fale(x), 90])));
  // monety wysypuja sie przez warge
  for (const [x, y, z, a, b] of [[-95, -478, 128, 62, 14], [20, -486, 150, 74, -10], [118, -474, 126, 58, -22], [66, -528, 156, 40, 12]]) dod(new THREE.CylinderGeometry(44, 44, 15, 28), 14, am.clone().multiply(M([x, y, z], [a, 0, b])), true);
  // --- kapelusz: rondo z zadartym tylem, wgniecione denko, wstazka
  const hm = M(HP, HR), wyg = (x) => (x < 0 ? 120 : 34) * Math.pow(Math.abs(x) / 430, 2.3) - (x > 0 ? 40 * Math.pow(x / 430, 1.2) : 0);
  const rondo = (x, y, z) => { const Y = y - wyg(x) - 8 * Math.sin(x / 120 + z / 160); return zlej(24, elip([0, 0, 0], [425, 27, 345]), krzywa([[-330, 0, 0, 26], [-430, 14, 10, 21], [-505, 34, 20, 4]]), krzywa([[330, 0, 30, 26], [425, -8, 40, 19], [495, -20, 45, 4]]))(x, Y, z); };
  const denko = (x, y, z) => { let d = zlej(50, elip([0, 40, 0], [250, 150, 215]), elip([-70, 215, 0], [165, 135, 165], 12), elip([92, 190, 0], [135, 118, 155], -10)); d = d(x, y, z); d = smax(d, -elip([30, 370, 60], [62, 120, 260], -14)(x, y, z), 40); return smax(d, -8 - y, 8); };
  const wst = (x, y, z) => { const t = y - 74 + x * .04; return smax(denko(x, y, z) - 13, Math.abs(t) - 40, 6); };
  dod(siatka((x, y, z) => smin(smin(rondo(x, y, z), denko(x, y, z), 40), wst(x, y, z), 5), [-570, 560, -110, 390, -370, 370], (x, y, z) => { const t = clamp(.5 + (4 - wst(x, y, z)) / 14); return [1 - t, t, 0, 0]; }, 7.5), [12, 9], hm, true);
  // --- troje oczu
  for (const [x, y] of [[70, 1462], [160, 1440], [248, 1414]]) dod(siatka(krzywa([[x + 3, y + 62, 210, 3], [x, y + 22, 226, 18], [x, y - 14, 226, 21], [x - 2, y - 74, 210, 3]], .8), [x - 40, x + 40, y - 100, y + 90, 180, 270], () => 0, 4), 13);
  // --- dzwignia: trzonek przez piesc, kielich i kula
  const lm = M(NA, [0, 0, -7]), gw = (y, r, h, k = 10) => (x, Y, z) => smax(Math.hypot(x, z) - r, Math.abs(Y - y) - h, k);
  dod(siatka(zlej(16, krzywa([[0, -90, 0, 26], [0, 0, 0, 32], [0, 100, 0, 34], [0, 420, 0, 40]]), gw(190, 54, 20), gw(405, 74, 24), gw(445, 58, 22)), [-90, 90, -410, 480, -90, 90], () => 0, 6), 4, lm, true);
  dod(siatka(elip([0, 575, 0], [138, 138, 138]), [-150, 150, 425, 725, -150, 150], () => 0, 7), 10, lm, true);
  return C; }
