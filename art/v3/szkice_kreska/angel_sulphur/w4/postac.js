// Aniol Siarki, wersja 4: chodzacy piec w szacie. Kaptur, szata, rekawy i OBIE DLONIE to JEDNA bryla; beczka paleniska z obreczami wbita w brzuch, skrzydla-miechy (trzy z tylu, jedno z przodu), aureola-zebatka.
export const PLOTNO = { w: 3420, h: 2500, x0: -1900, y0: -230 };
export const PX = 175, PY = 945;                                                           // srodek paleniska
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[PX + 20, PY + 10, 690, 400, 1.0], [700, 850, 600, 250, .65]] };
// materialy: 1 szata, 2 dlon, 3 pustka, 4 zelazo, 5 skora miechow, 6 ogien, 7 zar w glebi, 8 rdza, 10 twarz, 11 podszewka
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, dlon, siatka } = B, C = [];
  const min = (F) => (x, y, z) => { let m = 1e9; for (const f of F) { const d = f(x, y, z); if (d < m) m = d; } return m; };
  const V = (x, y, z) => new THREE.Vector3(x, y, z), M = (p, r = [0, 0, 0]) => new THREE.Matrix4().compose(V(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), V(1, 1, 1));
  const dod = (geo, id, m, cien = false) => C.push({ geo, id: Array.isArray(id) ? id : [id], m, cien });
  const pol = (r, a) => [Math.cos(a * Math.PI / 180) * r, Math.sin(a * Math.PI / 180) * r];
  // --- szata: szeroki stozek, dol splywa w lewo
  const osX = (y) => mix(-150, 150, ss(20, 1100, y)) - 70 * ss(420, 0, y);
  const spod = (x, y, z) => { const t = clamp((1150 - y) / 1120, 0, 1.1), rx = 285 + 320 * Math.pow(t, 1.1), rz = 235 + 130 * t, X = x - osX(y), k = Math.hypot(X / rx, z / rz); return (k - 1) * Math.min(rx, rz) * .8; };
  const kat = (x, y, z) => Math.atan2(z + 40, x - osX(y)) / Math.PI;
  const faldy = (x, y, z) => { const a = kat(x, y, z), g = ss(760, 480, y); return g * (34 + 24 * ss(600, 80, y)) * (1 - falda(a * 4.7 + .4 * Math.sin(a * 7.3 + .9) + (y - 500) / 1500 + .2)); };
  const dol = (x, y, z) => { const a = kat(x, y, z), t = Math.abs(((a * 4.7 + .1) % 1 + 1) % 1 - .5) * 2; return (z < -20 ? 250 : 40 + 150 * t * t + 40 * Math.sin(a * 6)) - y; };
  const strzepy = zlej(30, krzywa([[-430, 430, -10, 125], [-660, 220, 10, 88], [-880, 110, 20, 46], [-1090, 110, 0, 5]], .7), krzywa([[-400, 280, 90, 110], [-610, 80, 110, 74], [-800, -20, 100, 36], [-960, -40, 80, 5]], .65), krzywa([[-270, 210, 170, 100], [-400, 0, 200, 62], [-540, -90, 180, 30], [-680, -110, 150, 5]], .6), krzywa([[0, 230, 230, 95], [-90, 30, 240, 60], [-200, -80, 220, 30], [-320, -120, 190, 5]], .6), krzywa([[250, 270, 210, 100], [250, 60, 240, 74], [190, -80, 225, 40], [80, -135, 190, 5]], .6), krzywa([[380, 330, 70, 115], [470, 140, 95, 86], [460, -20, 110, 48], [370, -120, 100, 5]], .6));
  const tulow = zlej(110, elip([60, 1130, -30], [330, 260, 230]), krzywa([[-270, 1210, 20, 135], [90, 1290, 0, 130], [400, 1190, 20, 125]]));
  // kolnierz-szal: gruby zwoj wokol szyi, opada na piers
  const szal = zlej(40, krzywa([[-150, 1330, 90, 78], [-20, 1255, 250, 74], [150, 1210, 300, 72], [310, 1270, 220, 66], [360, 1370, 70, 60]]), krzywa([[-190, 1240, 130, 84], [-90, 1130, 230, 70], [-140, 960, 240, 46], [-195, 820, 230, 5]], .7));
  // kaptur: zaokraglony, z dwoma zwisami materialu z tylu
  const kaptur0 = zlej(60, elip([105, 1530, 40], [205, 245, 205], 10), krzywa([[60, 1660, 20, 140], [-60, 1690, -10, 90], [-180, 1620, -40, 48], [-265, 1510, -50, 5]]), krzywa([[195, 1755, 150, 44], [75, 1665, 215, 50], [35, 1500, 240, 54], [80, 1350, 255, 54], [190, 1270, 260, 40]]), krzywa([[195, 1755, 150, 44], [305, 1650, 195, 38], [345, 1500, 200, 42], [300, 1360, 225, 42], [190, 1270, 260, 40]]));
  const j1 = elip([160, 1500, 285], [150, 225, 200], 4), j2 = elip([245, 1500, 280], [140, 215, 200], 4), jama = (x, y, z) => smax(j1(x, y, z), j2(x, y, z), 10);
  // --- rekawy: tylny opuszczony, przedni wysuniety dlonia do gory
  const rA0 = krzywa([[-340, 1200, 40, 140], [-520, 1040, 90, 132], [-610, 880, 170, 122], [-600, 720, 250, 122]], .9), rAs = min([krzywa([[-560, 830, 150, 118], [-450, 660, 170, 84], [-470, 480, 170, 42], [-580, 370, 160, 5]], .5, 9)]);
  const rB0 = krzywa([[400, 1170, 30, 135], [560, 1010, 90, 128], [660, 890, 170, 118], [810, 855, 260, 112]], .9), rBs = min([krzywa([[600, 910, 130, 118], [610, 730, 150, 86], [560, 560, 150, 44], [450, 440, 140, 5]], .5, 9), krzywa([[770, 840, 220, 104], [740, 690, 220, 64], [660, 560, 210, 5]], .5, 9)]);
  const wylA = elip([-600, 650, 285], [94, 96, 140], 5), wylB = elip([945, 856, 310], [105, 82, 115], 0);
  const rF = (x, y, z) => 22 * ss(-380, -500, x) * (1 - falda((y * .75 - x * .5 + z * .3) / 140 + .3)), rG = (x, y, z) => 20 * ss(440, 560, x) * (1 - falda((y * .8 + x * .45 + z * .3) / 140 + .3));
  const dA = zlej(24, dlon([-600, 630, 280], 262, 1.4, [[62, 130, -30], [24, 172, 6], [6, 206, 12], [-13, 196, 22], [-33, 156, 34]], 1, 42), krzywa([[-600, 750, 260, 62], [-600, 630, 280, 60]]));
  // dlon do gory: splaszczona miseczka, cztery palce wychodza z jej brzegu i zawijaja sie w gore, kciuk osobno
  const P = (s) => krzywa(s, .95, 6), miska = zlej(34, krzywa([[820, 850, 290, 62], [930, 852, 325, 60], [1035, 872, 350, 66]], 1.5));
  const palB = [P([[1045, 852, 405, 37], [1140, 850, 435, 35], [1215, 893, 440, 30], [1258, 960, 420, 15]]), P([[1060, 880, 370, 39], [1165, 912, 385, 36], [1235, 985, 380, 31], [1255, 1072, 355, 15]]), P([[1045, 905, 330, 39], [1125, 975, 335, 36], [1168, 1067, 325, 31], [1160, 1160, 305, 15]]), P([[1015, 912, 285, 37], [1052, 1005, 285, 34], [1065, 1090, 275, 29], [1045, 1170, 260, 14]]), P([[930, 880, 400, 44], [925, 962, 440, 38], [955, 1030, 448, 31], [1000, 1078, 435, 15]])];
  const dB = (x, y, z) => { let d = miska(x, y, z), g = 1e9; for (const f of palB) g = smin(g, f(x, y, z), 7); return smin(d, g, 24); };
  // --- palenisko: beczka wbita w brzuch; otwor zaokraglony prostokat
  const beczka = (x, y, z) => { const X = x - PX, Y = y - PY; const bul = 22 * (1 - (Y / 260) ** 2); return smax((Math.hypot(X / 275, (z - 80) / 300) - 1) * 275 - bul, Math.abs(Y) - 262, 16); };
  const obr = (yy, gr, h, r) => (x, y, z) => { const X = x - PX, Y = y - PY - yy + X * -.03; return smax(Math.abs((Math.hypot(X / (275 + r), (z - 80) / (300 + r)) - 1) * (275 + r)) - gr, Math.abs(Y) - h, 14); };
  const okno = (x, y, z) => { const X = Math.abs(x - PX) - 160, Y = Math.abs(y - PY) - 135; return smax(Math.hypot(Math.max(X, 0), Math.max(Y, 0)) + Math.min(Math.max(X, Y), 0) - 45, 120 - z, 10); };
  const pas = krzywa([[-215, 760, -20, 36], [-190, 700, 150, 42], [-70, 612, 335, 50], [170, 578, 385, 50], [370, 620, 300, 46], [470, 660, 80, 40]], .7), rura = krzywa([[395, 690, 190, 38], [520, 690, 190, 38], [575, 590, 180, 38], [560, 440, 170, 38], [470, 340, 200, 44]]);
  const barkA = (() => { const e = elip([-345, 1265, 40], [265, 200, 270], 26); return (x, y, z) => { const a = Math.atan2(z + 20, x + 345) / Math.PI, t = Math.abs(((a * 3.2 + .1) % 1 + 1) % 1 - .5) * 2, br = 1105 + 46 * t - (x + 345) * .12; return smax(e(x, y, z) - 20 * ss(62, 50, y - br), br - y, 10); }; })();
  const barkB = (() => { const e = elip([425, 1225, 40], [205, 165, 230], -22); return (x, y, z) => { const a = Math.atan2(z + 20, x - 425) / Math.PI, t = Math.abs(((a * 3.2 + .5) % 1 + 1) % 1 - .5) * 2, br = 1095 + 42 * t + (x - 425) * .1; return smax(e(x, y, z) - 18 * ss(62, 50, y - br), br - y, 10); }; })();
  const met = (x, y, z) => Math.min(smin(smin(beczka(x, y, z), obr(255, 38, 42, 40)(x, y, z), 10), obr(-255, 38, 42, 40)(x, y, z), 10), pas(x, y, z), rura(x, y, z), barkA(x, y, z), barkB(x, y, z));
  const pust = (x, y, z) => Math.min(jama(x, y, z), wylA(x, y, z), wylB(x, y, z), okno(x, y, z)), rece = (x, y, z) => Math.min(dA(x, y, z), dB(x, y, z));
  const cialo = (x, y, z) => { let d = smax(spod(x, y, z), dol(x, y, z), 26); d = smax(d, y - 1190, 60); d = smin(d, strzepy(x, y, z), 60) + faldy(x, y, z); d = smin(d, tulow(x, y, z), 90); d = smin(d, smin(rB0(x, y, z) + rG(x, y, z), rBs(x, y, z), 60), 60); d = smin(d, smin(rA0(x, y, z) + rF(x, y, z), rAs(x, y, z), 60), 70); d = smin(d, met(x, y, z), 14);
    d = smin(d, szal(x, y, z) + 9 * (1 - falda((x * .7 + y * .5) / 95)), 16); d = smin(d, kaptur0(x, y, z) + 7 * (1 - falda(Math.atan2(y - 1380, x - 330) * 3.1 + .2)) * ss(130, -60, x), 26); d = smax(d, -Math.min(jama(x, y, z), wylA(x, y, z), wylB(x, y, z), okno(x, y, z)), 16); return smin(d, rece(x, y, z), 12); };
  const w = (d, p) => clamp(.5 + (p - d) / 40), rama = [-1190, 1330, -180, 1830, -340, 560];
  dod(siatka(cialo, rama, (x, y, z) => { const r = w(rece(x, y, z), 7), g = w(pust(x, y, z), 8) * (1 - ss(.5, .6, r)), m = w(Math.min(met(x, y, z), 1e9), 5) * (1 - g) * (1 - r) * (1 - w(Math.min(szal(x, y, z), kaptur0(x, y, z)), 6)); return [Math.min(1 - r, 1 - g, 1 - m), r, g, m]; }, 8), [1, 2, 3, 4], undefined, true);
  // --- skrzydlo-miech: skora w harmonijke miedzy dzwigarami, gruba listwa na koncu; jedna bryla z ramieniem wychodzacym z plecow
  const miech = (H, kt, L, r0, r1, Z, ram, zg = 0, n = 4) => { const c = Math.cos(kt * Math.PI / 180), s = Math.sin(kt * Math.PI / 180), zn = zg < 0 ? -1 : 1, sw = (u, v) => { const q = v + zg * (u / L) ** 2 * L; return [H[0] + c * u - s * q, H[1] + s * u + c * q]; }, hw = (u) => mix(r0, r1, Math.pow(clamp(u / L), .8));
    const bel = [], ko = (t0, u0, u1, a, b, dz = 0) => { const Q = []; for (let i = 0; i <= 5; i++) { const u = mix(u0, u1, i / 5); Q.push([...sw(u, t0 * hw(Math.min(u, L))), Z + dz, mix(a, b, Math.pow(i / 5, 2.2))]); } return krzywa(Q, .9, 3); };
    bel.push(ko(1, 0, L * 1.10, 46, 15), ko(-1, 0, L * 1.03, 42, 13)); const zebra = []; for (let i = 1; i < n; i++) zebra.push(ko(1 - 2 * i / n, L * .1, L * (1.0 + .045 * (i % 2)), 15, 7, 12));
    const lis = (u, r) => krzywa([-1.05, -.5, 0, .5, 1.05].map((t) => [...sw(u + 26 * (1 - t * t), t * hw(u)), Z + 30, r]), .8, 3);
    const wsk = krzywa(ram), sk = (x, y, z) => { const X = x - H[0], Y = y - H[1], u = X * c + Y * s, v = -X * s + Y * c - zg * (clamp(u / L, 0, 1.2)) ** 2 * L, h = hw(u), t = v / h, f = falda((t + 1) / 2 * n), po = Math.abs(((t + 1) / 2 * n) % 1 - .5) * 2; return Math.max((Math.abs(z - Z) - 26 - 16 * f) * .8, (Math.abs(v) - h) * .9, -u, (u - L * (.90 + .09 * po + .02 * Math.sin(v / 17))) * .8); };
    const zel = min([...bel, ...zebra, lis(L * .80, 30), wsk]), f = (x, y, z) => smin(sk(x, y, z), zel(x, y, z), 8), pts = [sw(0, r0), sw(0, -r0), sw(L * 1.12, r1), sw(L * 1.12, -r1), sw(L * .5, r1), sw(L * .5, -r1), ...ram], xs = pts.map((p) => p[0]), ys = pts.map((p) => p[1]), zs = ram.map((p) => p[2]);
    dod(siatka(f, [Math.min(...xs) - 90, Math.max(...xs) + 90, Math.min(...ys) - 90, Math.max(...ys) + 90, Math.min(Z, ...zs) - 130, Math.max(Z, ...zs) + 130], (x, y, z) => { const m = w(zel(x, y, z), 5); return [1 - m, m, 0, 0]; }, 7), [5, 8], undefined, true); };
  const HA = [-700, 1690], HB = [-640, 1400], HC = [-560, 1120], HD = [585, 1470];
  miech(HC, 229, 690, 66, 178, -160, [[-120, 1130, -150, 90], [-350, 1150, -160, 70], [...HC, -160, 62]], .03, 3);
  miech(HB, 201, 770, 74, 205, -205, [[-120, 1200, -150, 100], [-400, 1330, -190, 74], [...HB, -205, 66]], .02, 3);
  miech(HA, 167, 930, 92, 262, -250, [[-80, 1200, -150, 110], [-350, 1420, -210, 84], [-540, 1560, -240, 70], [...HA, -250, 72]], -.03, 4);
  miech(HD, 1, 730, 74, 205, -230, [[150, 1250, -150, 105], [350, 1410, -200, 78], [...HD, -230, 66]], -.05, 3);
  // --- zebatki: osie skrzydel, aureola z bolcami, klamra
  const zeb = (R, r, h, n, gr, m, id, szpr, piasta, fz = [-.27, -.19, .19, .27]) => { const P = []; for (let i = 0; i < n; i++) for (const [a, q] of [[fz[0], 0], [fz[1], h], [fz[2], h], [fz[3], 0]]) P.push(pol(R + q, (i + a) * 360 / n)); const s = new THREE.Shape(P.map((p) => new THREE.Vector2(...p))), o = new THREE.Path(); o.absarc(0, 0, r, 0, Math.PI * 2, true); s.holes.push(o); const g = new THREE.ExtrudeGeometry(s, { depth: gr, bevelEnabled: true, bevelThickness: 14, bevelSize: 8, bevelSegments: 2, curveSegments: 60 }); g.translate(0, 0, -gr / 2); dod(g, id, m, true);
    for (let i = 0; i < szpr; i++) { const w = m.clone().multiply(M([0, 0, 0], [0, 0, i * 360 / szpr + 20])).multiply(M([r / 2, 0, 0], [0, 0, 90])); dod(new THREE.CylinderGeometry(piasta * .4, piasta * .48, r + 20, 10), id, w); } if (szpr) dod(new THREE.SphereGeometry(piasta, 20, 14), id, m); };
  zeb(150, 96, 38, 10, 56, M([...HA, -140], [-8, -14, 8]), 8, 5, 36); zeb(112, 70, 32, 9, 48, M([...HB, -105], [-8, -14, 3]), 8, 4, 28); zeb(96, 58, 30, 8, 44, M([...HC, -70], [-8, -12, 20]), 8, 4, 25); zeb(118, 74, 34, 9, 48, M([...HD, -130], [-8, 14, 12]), 8, 4, 29);
  const am = M([60, 1610, -130], [-6, 10, 8]); { const P = []; const n = 12; for (let i = 0; i < n; i++) for (const [a, q] of [[-.12, 0], [-.09, 52], [.09, 52], [.12, 0]]) P.push([i, a, q]); const s = new THREE.Shape(P.flatMap(([i, a, q]) => { const v = V(0, 0, 0), o = pol(356 + q, (i + a) * 30); const r = [new THREE.Vector2(...o)]; if (a === .12) for (let j = 1; j < 6; j++) r.push(new THREE.Vector2(...pol(356, (i + .12 + j * .127) * 30))); return r; })), o = new THREE.Path(); o.absarc(0, 0, 296, 0, Math.PI * 2, true); s.holes.push(o); const g = new THREE.ExtrudeGeometry(s, { depth: 40, bevelEnabled: true, bevelThickness: 14, bevelSize: 8, bevelSegments: 2, curveSegments: 90 }); g.translate(0, 0, -20); dod(g, 8, am, true); }
  dod(siatka(krzywa([[-160, 1370, -110, 40], [-300, 1470, -120, 40], [-400, 1420, -90, 40], [-420, 1290, -20, 46]]), [-500, -80, 1200, 1560, -230, 80], () => 0, 7), 4, undefined, true);     // rura miedzy plecami a barkiem
  zeb(108, 66, 34, 9, 44, M([40, 588, 425], [6, -6, 6]), 8, 4, 28);
  // --- twarz w glebi kaptura: koscista maska, oczy
  const twarz = zlej(24, elip([205, 1530, 90], [118, 140, 110]), krzywa([[205, 1500, 170, 50], [212, 1400, 195, 38], [215, 1345, 190, 26]]), krzywa([[110, 1580, 165, 30], [170, 1560, 200, 34], [218, 1520, 215, 26]]), krzywa([[312, 1580, 160, 28], [264, 1560, 198, 32], [218, 1520, 215, 26]]), krzywa([[118, 1465, 165, 30], [160, 1400, 180, 24], [208, 1350, 188, 20]]), krzywa([[306, 1465, 160, 28], [264, 1400, 178, 24], [220, 1350, 188, 20]]));
  dod(siatka(twarz, [60, 360, 1300, 1700, 0, 260], () => 0, 6), 10);
  for (const s of [-1, 1]) { const e = (u, v) => [217 + s * u, 1508 + v]; dod(siatka(krzywa([[...e(20, -26), 240, 4], [...e(44, -10), 246, 17], [...e(70, 10), 240, 14], [...e(100, 44), 218, 3]], .8), [90, 340, 1450, 1580, 190, 290], () => 0, 4), 6); }
  // --- ogien: zar w glebi, zlane jezyki, trzy prety (srodek otwarty)
  dod(new THREE.BoxGeometry(410, 370, 8), 7, M([PX, PY, 128]));
  const D0 = PY - 185, jez = (x, h, r, k) => krzywa([[PX + x, D0, 190, r * 1.3], [PX + x + k * .5, D0 + h * .28, 190, r], [PX + x - k * .6, D0 + h * .7, 190, r * .52], [PX + x + k, D0 + h, 190, 3]], .6);
  dod(siatka((x, y, z) => smax(zlej(22, jez(6, 330, 62, 24), jez(-86, 235, 48, -18), jez(98, 262, 50, 20), jez(-158, 140, 32, -10), jez(166, 150, 32, 12))(x, y, z), PY - 172 - y, 6), [PX - 215, PX + 215, D0 - 20, D0 + 360, 110, 270], () => 0, 6), 6);
  for (const x of [-128, -44, 60, 140]) { const z = 80 + 300 * Math.sqrt(1 - (x / 290) ** 2) + 14; dod(siatka(krzywa([[PX + x, PY - 205, z - 6, 17], [PX + x * 1.02, PY, z + 14, 17], [PX + x, PY + 205, z - 6, 17]]), [PX + x - 40, PX + x + 40, PY - 240, PY + 240, z - 60, z + 60], () => 0, 6), 4); }
  return C; }
