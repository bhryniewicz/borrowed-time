// Zelazny palacz, wersja 4: chodzacy piec. Kociol, leb, barki, ramiona z kolami zaworow, nogi i komin to JEDNA bryla; osobno tylko rogi, krata z ogniem i dym.
export const PLOTNO = { w: 2800, h: 2360, x0: -1420, y0: -150 };
const FX = 130, FY = 745, FR = 262;                                                     // palenisko w brzuchu
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[FX + 10, FY - 10, 690, 400, 1.0], [FX - 20, 330, 560, 230, .9]] };
// materialy: 1 zelazo kotla, 2 wegiel (ramiona, nogi), 3 pustka, 4 metal, 5 tarcza manometru, 6 ogien, 7 zar w glebi, 8 dym, 9 ciemny detal, 10 rog
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, siatka } = B, C = [];
  const jed = (v) => { const l = Math.hypot(...v); return v.map((q) => q / l); };
  /** pierscien/tuleja wzdluz osi: srodek, os, promien, polowa dlugosci */
  const tuleja = (c, os, r, h, k = 16) => { const u = jed(os); return (x, y, z) => { const X = x - c[0], Y = y - c[1], Z = z - c[2], t = X * u[0] + Y * u[1] + Z * u[2], q = Math.sqrt(Math.max(0, X * X + Y * Y + Z * Z - t * t)); return smax(q - r, Math.abs(t) - h, k); }; };
  /** kolo zaworu jako funkcja odleglosci: obrecz, 5 szprych, piasta, galki */
  const kolo = (c, os, R, gr, faza) => { const u = jed(os), a = jed([u[2], 0, -u[0]]), b = [u[1] * a[2] - u[2] * a[1], u[2] * a[0] - u[0] * a[2], u[0] * a[1] - u[1] * a[0]];
    return (x, y, z) => { const X = x - c[0], Y = y - c[1], Z = z - c[2], g = Math.hypot(X, Y, Z) - R - 90; if (g > 160) return g; const n = X * u[0] + Y * u[1] + Z * u[2], p = X * a[0] + Y * a[1] + Z * a[2], q = X * b[0] + Y * b[1] + Z * b[2], r = Math.hypot(p, q); let d = Math.hypot(r - R, n) - gr;
      const s = Math.PI * 2 / 5; let k = Math.atan2(q, p) - faza; k -= Math.round(k / s) * s; const L = r * Math.cos(k), T = r * Math.sin(k); d = smin(d, Math.hypot(L - clamp(L, 0, R), T, n) - mix(27, 20, clamp(L / R)), 16); d = smin(d, Math.hypot(L - R - gr * .75, T, n) - gr * 1.18, 12); return smin(d, Math.hypot(r, n * .7) - 58, 14); }; };
  // --- kociol: pochylona beczka z garbem
  const wzdl = (x, y) => (x * .16 + (y - 880) * .987), beka = zlej(120, elip([10, 850, 0], [500, 520, 440], 9), elip([-60, 1150, -40], [440, 330, 380], 12));
  const obr = (t, c, h) => ss(h + 10, h - 6, Math.abs(t - c));
  const kociol = (x, y, z) => { const t = wzdl(x, y), a = Math.atan2(z, x) / Math.PI; return beka(x, y, z) - 24 * obr(t, 262, 34) - 24 * obr(t, -300, 38) + 16 * (1 - falda(a * 4 + .5)) * ss(-250, -200, t) * ss(236, 200, t); };
  const pal = [FX, FY, 0], os = [.10, .06, 1], obrecz = (x, y, z) => { const X = x - FX, Y = y - FY; return Math.hypot(Math.hypot(X, Y) - FR - 34, (z - 430) * .8) - 56; }, otwor = tuleja([FX, FY, 480], [0, 0, 1], FR, 190, 20);
  const warga = krzywa([[FX - 78, FY - FR - 40, 440, 44], [FX, FY - FR - 72, 470, 52], [FX + 78, FY - FR - 40, 440, 44]]);
  // --- leb: maska z ostrym pyskiem wrosnieta w przod kotla
  const leb = zlej(46, elip([285, 1285, 290], [225, 200, 200], 6), krzywa([[305, 1420, 420, 70], [318, 1260, 490, 66], [326, 1120, 520, 48], [330, 1000, 530, 10]]), krzywa([[180, 1210, 400, 70], [250, 1110, 460, 50], [325, 1020, 500, 14]]), krzywa([[455, 1210, 390, 66], [400, 1110, 455, 48], [335, 1020, 500, 14]]));
  const brwi = zlej(20, krzywa([[95, 1410, 340, 34], [200, 1375, 455, 46], [316, 1290, 540, 40]]), krzywa([[525, 1410, 330, 32], [435, 1375, 445, 44], [316, 1290, 540, 40]]));
  const oczL = krzywa([[140, 1318, 470, 24], [210, 1290, 510, 42], [290, 1230, 550, 14]], 2.4), oczP = krzywa([[492, 1318, 450, 24], [424, 1290, 505, 42], [345, 1230, 550, 14]], 2.4), oczy = (x, y, z) => Math.min(oczL(x, y, z), oczP(x, y, z));
  // --- barki: plyty z postrzepionym brzegiem
  const plyta = (c, r, kat, dol, faza) => { const e = elip(c, r, kat); return (x, y, z) => { const a = Math.atan2(z - c[2] + 60, x - c[0]) / Math.PI, t = Math.abs(((a * 3.4 + faza) % 1 + 1) % 1 - .5) * 2; const br = dol + 46 * t; return smax(e(x, y, z) - 20 * ss(66, 52, y - br), br - y, 10); }; };
  const barkB = plyta([-455, 1185, 20], [285, 235, 290], 24, 985, .1), barkA = plyta([470, 1125, 40], [235, 205, 270], -22, 955, .55);
  // --- ramiona: wegiel, potem mankiety i kola zamiast dloni; tylne nisko, przednie wyniesione przed siebie
  const EB = [-790, 830, 120], WB = [-905, 415, 440], EA = [770, 800, 150], WA = [1035, 1085, 450];
  const gr = (x, y, z) => 26 * (1 - falda((x * .55 + y * .8 + z * .35) / 175 + .25 * Math.sin((x - y) / 120)));
  const ramB = krzywa([[-430, 1120, 40, 180], [-660, 1000, 60, 172], [...EB, 160], [-830, 670, 230, 140]], .95), ramA = krzywa([[430, 1080, 60, 165], [620, 880, 90, 158], [...EA, 158], [865, 895, 250, 138]], .95);
  const osB = [WB[0] - EB[0], WB[1] - EB[1], WB[2] - EB[2]], osA = [WA[0] - EA[0], WA[1] - EA[1], WA[2] - EA[2]], na = (E, o, t) => E.map((q, i) => q + o[i] * t);
  const mank = (E, o) => { const f = [tuleja(na(E, o, .36), o, 168, 34), tuleja(na(E, o, .55), o, 138, 90), tuleja(na(E, o, .72), o, 172, 30), krzywa([[...na(E, o, .7), 70], [...na(E, o, 1.0), 40]])]; return (x, y, z) => { let d = 1e9; for (const q of f) d = smin(d, q(x, y, z), 10); return d; }; };
  const mB = mank(EB, osB), mA = mank(EA, osA), kB = kolo(WB, [-.30, -.34, .89], 222, 34, .5), kA = kolo(WA, [.34, .20, .92], 222, 34, .2);
  // --- nogi: krotkie slupy w rozkroku, stopy plaskie; przednia w wykroku
  const noga = (P, s) => zlej(50, krzywa(P), elip(s, [215, 150, 235])), nB = noga([[-250, 560, 0, 215], [-420, 350, 40, 190], [-430, 130, 60, 165]], [-450, 45, 110]), nA = noga([[330, 540, 40, 210], [500, 340, 130, 185], [520, 130, 150, 160]], [560, 45, 210]);
  const nogi = (x, y, z) => { const d = Math.min(nB(x, y, z), nA(x, y, z)); if (d > 90) return d; const X = x < 60 ? x + 450 : x - 560; return smax(d + gr(x, y, z) * ss(120, 190, y) + 34 * (1 - falda((X / 150) + .5)) * ss(150, 60, y), -y, 12); };
  const nagol = (x, y, z) => Math.min(tuleja([-428, 215, 60], [.05, 1, .05], 212, 44)(x, y, z), tuleja([522, 215, 150], [-.05, 1, .05], 208, 44)(x, y, z));
  // --- komin wrosniety w garb, przechylony w tyl, i rura wracajaca do barku
  const osK = [-.26, 1, -.05], kom0 = krzywa([[-190, 1330, -60, 200], [-250, 1560, -70, 158], [-300, 1740, -80, 158]]), komS = tuleja([-272, 1640, -75], osK, 160, 210, 14), komR = tuleja([-318, 1820, -80], osK, 204, 48), komP = tuleja([-232, 1490, -70], osK, 200, 32), komD = tuleja([-340, 1905, -80], osK, 140, 110, 10);
  const rura = krzywa([[-430, 1370, -110, 52], [-560, 1520, -120, 52], [-700, 1510, -100, 52], [-740, 1370, -60, 52], [-660, 1220, -20, 56]]), kolnR = tuleja([-738, 1400, -65], [-.1, -1, .15], 78, 26);
  const met = (x, y, z) => Math.min(obrecz(x, y, z), warga(x, y, z), mB(x, y, z), mA(x, y, z), kB(x, y, z), kA(x, y, z), nagol(x, y, z), komR(x, y, z), komP(x, y, z), rura(x, y, z), kolnR(x, y, z));
  const pust = (x, y, z) => Math.min(otwor(x, y, z), oczy(x, y, z), komD(x, y, z));
  const bez = (x, y, z) => { let d = kociol(x, y, z); d = smin(d, nogi(x, y, z), 60); d = smin(d, Math.min(ramB(x, y, z), ramA(x, y, z)) + gr(x, y, z), 60); d = smin(d, smax(kom0(x, y, z), y - 1720, 10), 50); d = smin(d, komS(x, y, z), 20); d = smin(d, Math.min(barkB(x, y, z), barkA(x, y, z)), 12); d = smin(d, leb(x, y, z), 26); d = smin(d, brwi(x, y, z), 16); return smin(d, met(x, y, z), 16); };
  const cialo = (x, y, z) => smax(bez(x, y, z), -pust(x, y, z), 14), pow = (x, y) => { let z = 900; for (let i = 0; i < 400 && z > -300; i++) { const d = cialo(x, y, z); if (d < 1) break; z -= Math.max(1, d * .6); } return z; };
  C.push({ geo: siatka(cialo, [-1240, 1370, -12, 1900, -470, 720], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), g = w(pust(x, y, z), 6), m = w(met(x, y, z), 7) * (1 - g), c = w(Math.min(ramB(x, y, z), ramA(x, y, z), nB(x, y, z), nA(x, y, z)), 34) * (1 - w(Math.min(kociol(x, y, z), barkB(x, y, z), barkA(x, y, z)), 8)) * (1 - m) * (1 - g); return [Math.min(1 - c, 1 - m, 1 - g), c, g, m]; }, 8), id: [1, 2, 3, 4] });
  const V = (x, y, z) => new THREE.Vector3(x, y, z), M = (p, r = [0, 0, 0], s = 1) => new THREE.Matrix4().compose(V(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), V(s, s, s)), dod = (geo, id, m, cien) => C.push({ geo, id: [id], m, cien });
  // --- rogi: wielki zagiety, prosty srodkowy, tylny ulamany
  const rogi = (x, y, z) => Math.min(krzywa1(x, y, z), krzywa2(x, y, z), krzywa3(x, y, z)), krzywa1 = krzywa([[410, 1390, 270, 84], [600, 1430, 290, 80], [735, 1560, 300, 62], [745, 1720, 290, 38], [650, 1880, 280, 4]]), krzywa2 = krzywa([[300, 1410, 400, 66], [320, 1530, 440, 50], [345, 1650, 450, 30], [350, 1790, 430, 4]]), k30 = krzywa([[150, 1390, 260, 72], [60, 1490, 240, 60], [20, 1610, 220, 50]]), krzywa3 = (x, y, z) => smax(k30(x, y, z), y - 1590 - 40 * Math.sin(x / 13), 6);
  dod(siatka(rogi, [-80, 850, 1290, 1910, 100, 560], () => 0, 7), 10);
  // --- nity na obreczach: duze i nieliczne
  for (const [x, y] of [[-330, 1210], [-190, 1190], [-400, 610], [-270, 575], [-560, 1062], [-430, 1050], [-310, 1072], [560, 1030]]) dod(new THREE.SphereGeometry(23, 14, 10), 4, M([x, y, pow(x, y)]), false);
  // --- manometr na barku kotla
  { const lat = (P, n = 48) => new THREE.LatheGeometry([...P].reverse().map((p) => new THREE.Vector2(...p)), n), gx = -215, gy = 1010, gz = pow(gx, gy), R = 112, o = M([gx, gy, gz - 6], [-8, -16, 0]).multiply(M([0, 0, 0], [90, 0, 0])); dod(lat([[0, 40], [R * .74, 40], [R * .78, 62], [R * .93, 66], [R, 48], [R, -40], [0, -40]]), 4, o); dod(new THREE.CylinderGeometry(R * .74, R * .74, 6, 40), 5, o.clone().multiply(M([0, 42, 0])), false); dod(new THREE.BoxGeometry(15, 14, 92), 9, o.clone().multiply(M([18, 52, -14], [0, -52, 0])), false); dod(new THREE.SphereGeometry(17, 12, 8), 9, o.clone().multiply(M([0, 54, 0])), false); }
  // --- palenisko: zar w glebi, jezyki ognia, przed nimi cztery prety (srodek wolny)
  dod(new THREE.CylinderGeometry(FR + 6, FR + 6, 8, 64), 7, M([FX, FY, 330], [90, 0, 0]), false);
  const jez = (x, h, r, k) => krzywa([[FX + x, FY - 300 + Math.abs(x) * .25, 372, r * 1.25], [FX + x + k * .5, FY - 215 + h * .22, 372, r * .92], [FX + x - k * .6, FY - 215 + h * .7, 372, r * .5], [FX + x + k, FY - 215 + h, 372, 3]], .6);
  dod(siatka(zlej(22, jez(0, 370, 62, 26), jez(-92, 250, 46, -18), jez(98, 285, 48, 20), jez(-168, 150, 28, -10), jez(172, 160, 28, 12)), [FX - 270, FX + 270, FY - 390, FY + 260, 300, 450], () => 0, 6), 6, undefined, false);
  for (const x of [-182, -72, 72, 182]) { const h = Math.sqrt(FR * FR - x * x) + 24; dod(siatka(krzywa([[FX + x, FY - h, 460, 19], [FX + x * 1.03, FY, 510, 19], [FX + x, FY + h, 460, 19]]), [FX + x - 40, FX + x + 40, FY - h - 30, FY + h + 30, 420, 550], () => 0, 6), 4, undefined, false); }
  dod(siatka(krzywa([[FX, FY - FR - 75, 520, 25], [FX + 2, FY - FR - 128, 526, 29], [FX, FY - FR - 200, 520, 3]]), [FX - 50, FX + 50, FY - FR - 230, FY - FR - 30, 480, 570], () => 0, 5), 6, undefined, false);
  // --- oczy: waskie szczeliny zaru
  const oko = (P) => dod(siatka(krzywa(P.map(([x, y, r]) => [x, y, pow(x, y) + 14, r]), .8), [Math.min(...P.map((p) => p[0])) - 40, Math.max(...P.map((p) => p[0])) + 40, 1190, 1350, 250, 700], () => 0, 5), 6, undefined, false);
  oko([[150, 1313, 5], [212, 1284, 25], [282, 1234, 5]]); oko([[482, 1313, 5], [422, 1284, 25], [352, 1234, 5]]);
  // --- dym: jeden gesty jezor z komina, plynie w tyl jak strzep szaty
  const kl = (x, y, r, z = -80) => elip([x, y, z], [r, r * .92, r * .8]); dod(siatka(zlej(44, kl(-335, 1880, 118), kl(-300, 1985, 92, -30), kl(-425, 2030, 128, -90), kl(-450, 1935, 88, 20), kl(-575, 2075, 104, -60), kl(-590, 1965, 104, 0), kl(-715, 2050, 92, -70), kl(-745, 1955, 74, 10), kl(-850, 2005, 72, -50), krzywa([[-840, 1985, -50, 62], [-960, 1950, -50, 40], [-1070, 1965, -50, 22], [-1150, 2030, -50, 4]])), [-1200, -170, 1740, 2200, -260, 130], () => 0, 8), 8);
  return C; }
