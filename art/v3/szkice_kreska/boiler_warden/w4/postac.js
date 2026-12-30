// Dozorca kotlowni, wersja 4: jedna zlana bryla plaszcza z kapturem, rekawami i dlonmi; metal i ogien osobno.
export const PLOTNO = { w: 2460, h: 2100, x0: -1130, y0: -130 };
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[800, 830, 190, 400, 1.0], [206, 950, 400, 240, 1.0]] };
// materialy: 1 szata, 2 dlon, 3 pustka (kaptur, wnetrze), 4 metal, 5 tarcza zegara, 6 ogien, 7 szklo latarni, 8 mosiadz/obrecze, 9 wskazowka
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, dlon, piesc, siatka } = B, C = [];
  const osX = (y) => mix(-200, 90, ss(40, 1150, y)) - 90 * ss(420, 0, y);
  const spod = (x, y, z) => { const t = clamp((1150 - y) / 1100, 0, 1.1), rx = 262 + 175 * Math.pow(t, 1.25), rz = 190 + 90 * t, X = x - osX(y), k = Math.hypot(X / rx, z / rz); return (k - 1) * Math.min(rx, rz) * .8; };
  const kat = (x, y, z) => Math.atan2(z + 40, x - osX(y)) / Math.PI;                     // 0 prawo, .5 przod, 1 lewo
  const faldy = (x, y, z) => { const a = kat(x, y, z), g = ss(1120, 500, y); return g * (30 + 26 * ss(700, 100, y)) * (1 - falda(a * 5.1 + .55 * Math.sin(a * 9.5) + .22 * Math.sin(y / 230) + (y - 500) / 1300 + .1)); };
  const dol = (x, y, z) => { const a = kat(x, y, z), t = Math.abs(((a * 5.2 + .2) % 1 + 1) % 1 - .5) * 2; return (z < -20 ? 330 : 60 + 230 * t * t + 70 * Math.sin(a * 7) + 60 * ss(.6, .1, a)) - y; };
  // jezory dolu: wszystkie plyna w te sama strone (w lewo, za ruchem) - inaczej czyta sie je jak nogi
  const strzepy = zlej(30, krzywa([[-400, 430, 20, 110], [-590, 250, 40, 74], [-790, 165, 30, 40], [-960, 195, 10, 6]], .7), krzywa([[-330, 300, 120, 95], [-500, 110, 140, 58], [-690, 20, 110, 28], [-820, 25, 90, 5]], .6), krzywa([[-130, 280, 150, 90], [-240, 90, 165, 54], [-400, -40, 140, 26], [-530, -62, 110, 5]], .6), krzywa([[70, 330, 130, 85], [10, 160, 150, 50], [-110, 30, 140, 22], [-215, -8, 110, 5]], .6), krzywa([[200, 420, 60, 90], [170, 250, 80, 60], [80, 110, 80, 28], [-10, 70, 70, 5]], .6));
  const tulow = zlej(110, elip([70, 1060, 0], [265, 270, 215]), elip([-130, 1215, -60], [290, 235, 235], 26), krzywa([[-250, 1160, 60, 120], [300, 1150, 60, 105]]));
  const kaptur0 = zlej(70, elip([255, 1395, 90], [225, 245, 215], 12), krzywa([[230, 1530, 60, 165], [110, 1640, 0, 105], [-20, 1735, -40, 46], [-110, 1800, -60, 6]]), krzywa([[340, 1650, 190, 26], [215, 1545, 260, 40], [180, 1380, 285, 46], [235, 1220, 285, 46], [350, 1130, 260, 34]]), krzywa([[340, 1650, 190, 26], [455, 1520, 215, 34], [490, 1370, 220, 36], [445, 1220, 235, 36], [350, 1130, 260, 34]]));
  const jama1 = elip([275, 1385, 300], [205, 262, 215], 4), jama2 = elip([405, 1390, 300], [210, 262, 215], 4), jama = (x, y, z) => smax(jama1(x, y, z), jama2(x, y, z), 10);
  // peleryna na barkach: ta sama szata, postrzepiony brzeg odstaje od tulowia
  const pel0 = elip([62, 1030, 10], [408, 420, 338], 8), pel = (x, y, z) => { const a = Math.atan2(z + 40, x - 40) / Math.PI, t = Math.abs(((a * 6.4 + .42) % 1 + 1) % 1 - .5) * 2; let d = pel0(x, y, z) + 13 * (1 - falda(a * 6.4 + .92)) * ss(1300, 1050, y); return smax(d, (900 + 175 * t + 35 * Math.sin(a * 7)) - y, 8); };
  // rekaw przedni (podnosi latarnie) i tylny (opuszczony, szeroki wylot)
  const rA = zlej(60, krzywa([[270, 1120, 40, 125], [450, 1040, 70, 118], [600, 1110, 90, 100], [690, 1215, 100, 74]]), krzywa([[520, 1050, 80, 100], [585, 900, 90, 62], [565, 770, 80, 8]], .55), krzywa([[610, 1090, 90, 80], [660, 960, 95, 38], [650, 880, 90, 6]], .5));
  const rB = zlej(70, krzywa([[-230, 1130, 90, 140], [-420, 960, 150, 135], [-570, 790, 200, 128], [-625, 700, 215, 122]], .85), krzywa([[-540, 760, 180, 110], [-500, 600, 180, 62], [-520, 470, 170, 8]], .6), krzywa([[-660, 760, 190, 80], [-745, 650, 190, 36], [-790, 590, 180, 5]], .6));
  const wylot = elip([-640, 655, 250], [104, 84, 150], 45);
  const rF = (x, y, z) => { const t = ((x + 230) * -.68 + (y - 1130) * -.73) / 600; return 20 * ss(.1, .5, t) * (1 - falda(((x - z * .5) * .73 - y * .68) / 92 + .3)); };
  const dB = zlej(24, dlon([-690, 605, 215], 238, 1.34, [[-88, 135, 50], [-27, 190, 26], [-7, 222, 16], [13, 212, 4], [35, 165, -10]], 1, 40), krzywa([[-590, 730, 190, 62], [-690, 610, 215, 60]]));
  const dA = piesc([770, 1290, 110], 222, 1.12);
  const piers = krzywa([[205, 1165, 290, 14], [205, 1080, 290, 66], [208, 960, 290, 98], [196, 840, 290, 70], [165, 680, 290, 8]], 2.6);
  const szata = (x, y, z) => { let d = smax(spod(x, y, z), dol(x, y, z), 26); d = smax(d, y - 1190, 60); d = smin(d, strzepy(x, y, z), 60) + faldy(x, y, z); d = smin(d, tulow(x, y, z), 90); d = smin(d, rA(x, y, z), 60); d = smin(d, rB(x, y, z) + rF(x, y, z), 50); d = smin(d, pel(x, y, z), 9);
    const kp = kaptur0(x, y, z) + 9 * (1 - falda(Math.atan2(y - 1290, x - 420) * 3.1 + .2)) * ss(300, 60, x); d = smin(d, kp, 34); d = smax(d, -jama(x, y, z), 22); d = smax(d, -piers(x, y, z), 20); return smax(d, -wylot(x, y, z), 14); };
  const cialo = (x, y, z) => smin(smin(szata(x, y, z), dB(x, y, z), 10), dA(x, y, z), 26);
  C.push({ geo: siatka(cialo, [-1010, 960, -120, 1850, -340, 440], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), r = w(Math.min(dB(x, y, z), dA(x, y, z)), 7), g = w(Math.min(jama(x, y, z), piers(x, y, z), wylot(x, y, z)), 8) * (1 - ss(.5, .6, r)); return [Math.min(1 - r, 1 - g), r, g, 0]; }, 8), id: [1, 2, 3] });
  // --- metal na plecach: kociol wrasta w garb, z niego kolo zaworu i manometr na rurze
  const V = (x, y, z) => new THREE.Vector3(x, y, z), M = (p, r = [0, 0, 0], s = 1) => new THREE.Matrix4().compose(V(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), V(s, s, s)), dod = (geo, id, m, cien) => C.push({ geo, id: [id], m, cien });
  const rura = (P, id = 4) => dod(siatka(krzywa(P), [Math.min(...P.map((p) => p[0])) - 90, Math.max(...P.map((p) => p[0])) + 90, Math.min(...P.map((p) => p[1])) - 90, Math.max(...P.map((p) => p[1])) + 90, Math.min(...P.map((p) => p[2])) - 90, Math.max(...P.map((p) => p[2])) + 90], () => 0, 8), id);
  const lat = (P, n = 40) => new THREE.LatheGeometry([...P].reverse().map((p) => new THREE.Vector2(...p)), n);
  const kr = [0, 0, 24], kc = [-320, 1420, -100];
  dod(lat([[0, 260], [70, 250], [128, 215], [150, 165], [150, 150], [168, 148], [168, 108], [150, 106], [150, -60], [168, -62], [168, -100], [150, -104], [150, -260]]), 4, M(kc, kr));
  for (const yy of [128, -82]) for (const a of [-50, -15, 20, 55]) dod(new THREE.SphereGeometry(15, 12, 8), 4, M(kc, kr).multiply(M([Math.sin(a / 57.3) * 168, yy, Math.cos(a / 57.3) * 168])));
  rura([[-415, 1620, -90, 48], [-430, 1715, -70, 44], [-395, 1785, -50, 44], [-310, 1800, -30, 46]]);
  const zegar = (x, y, z, R, ry, kw) => { const m = M([x, y, z], [90, 0, 0]), o = M([x, y, z], [0, ry, 0]).multiply(M([0, 0, 0], [90, 0, 0])); dod(lat([[0, 40], [R * .74, 40], [R * .78, 62], [R * .93, 66], [R, 48], [R, -30], [0, -30]]), 4, o); dod(new THREE.CylinderGeometry(R * .74, R * .74, 6, 40), 5, o.clone().multiply(M([0, 42, 0]))); dod(new THREE.BoxGeometry(R * .13, 14, R * .8), 9, o.clone().multiply(M([Math.sin(kw) * R * .22, 50, -Math.cos(kw) * R * .22], [0, -kw * 57.3, 0]))); };
  zegar(-285, 1800, 10, 128, 14, .8); dod(new THREE.SphereGeometry(20, 16, 10), 9, M([-262, 1800, 72]));
  const kolo = [-640, 1330, 0], ko = M(kolo, [6, -16, 8]); dod(new THREE.TorusGeometry(205, 31, 14, 60), 4, ko); for (let i = 0; i < 5; i++) { const a = i * 72 + 18; dod(new THREE.CylinderGeometry(15, 22, 200, 10), 4, ko.clone().multiply(M([0, 0, 0], [0, 0, a])).multiply(M([0, 100, 0]))); dod(new THREE.SphereGeometry(39, 16, 12), 4, ko.clone().multiply(M([0, 0, 0], [0, 0, a])).multiply(M([0, 222, 0]))); }
  dod(new THREE.SphereGeometry(50, 20, 14), 4, ko); rura([[-640, 1330, -20, 36], [-540, 1330, -110, 44], [-380, 1330, -130, 52]]);
  // --- latarnia: wisi z piesci na pierscieniu
  const pocz = C.length, lx = 790, L = (y, r = [0, 0, 0]) => M([lx, y, 110], [7, 0, -4]).multiply(M([0, 0, 0], r)), n = false;
  dod(new THREE.TorusGeometry(66, 15, 12, 40), 4, M([780, 1225, 110], [0, 25, 0]), n);
  dod(lat([[0, 268], [34, 262], [44, 235], [30, 215], [62, 205], [70, 180], [58, 172], [130, 140], [196, 78], [204, 52], [190, 40], [0, 40]].map(([a, b]) => [a, b])), 4, L(905), n);
  dod(lat([[0, 0], [158, 0], [205, -8], [208, -44], [176, -56], [150, -86], [92, -120], [52, -134], [44, -160], [26, -196], [0, -226]]), 4, L(700), n);
  for (const y of [905, 742]) dod(new THREE.TorusGeometry(176, 13, 10, 48), 4, M([lx, y + 20, 110], [97, 0, 0]), n);
  for (let i = 0; i < 6; i++) { const a = i * Math.PI / 3; dod(new THREE.CylinderGeometry(12, 12, 262, 8), 4, M([lx + Math.cos(a) * 172, 822, 110 + Math.sin(a) * 172]), n); }
  dod(new THREE.CylinderGeometry(150, 150, 250, 40), 7, M([lx, 822, 60]).multiply(new THREE.Matrix4().makeScale(1, 1, .4)), n);
  const plomien = (x, y, z, s) => dod(siatka(zlej(26, krzywa([[0, -78, 0, 40], [6, -30, 0, 62], [-10, 40, 0, 40], [16, 110, 0, 17], [2, 168, 0, 3]], .6), krzywa([[-24, -40, 0, 38], [-54, 20, 0, 20], [-42, 78, 0, 3]], .6), krzywa([[26, -40, 0, 36], [56, 0, 0, 18], [54, 52, 0, 3]], .6)), [-130, 130, -150, 200, -70, 70], () => 0, 6), 6, M([x, y, z], [0, 0, 0], s), false);
  plomien(lx, 806, 150, .72); const G = new THREE.Matrix4().makeTranslation(780, 1240, 110).multiply(new THREE.Matrix4().makeScale(1.13, 1.13, 1.13)).multiply(new THREE.Matrix4().makeTranslation(-780, -1240, -110)); for (let i = pocz; i < C.length; i++) C[i].m = G.clone().multiply(C[i].m); plomien(206, 915, 300, .84);
  return C; }
