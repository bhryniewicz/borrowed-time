// Pan Nadgodzina, wersja 4: widmo-zegar stojacy. Szata, kaptur, rekawy i dlonie to jedna bryla; w rozcieciu szaty (jak w szafie zegara) kolysze sie swiecace wahadlo.
export const PLOTNO = { w: 2740, h: 2260, x0: -1310, y0: -190 };
const ZX = 205, ZY = 985, WX = 40, WY = 440;                                             // tarcza zegara na piersi, soczewka wahadla (wychylona w tyl)
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[ZX + 10, ZY, 540, 290, 1.0], [WX, WY + 30, 450, 200, 1.0]] };
// materialy: 1 szata, 2 dlon, 3 pustka, 4 metal, 6 ogien (wskazowki, sierp soczewki), 7 szklo tarczy, 9 ciemny detal
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, dlon, siatka } = B, C = [];
  const osX = (y) => mix(-210, 110, ss(40, 1150, y)) - 110 * ss(420, 0, y);
  const spod = (x, y, z) => { const t = clamp((1150 - y) / 1100, 0, 1.1), rx = 275 + 185 * Math.pow(t, 1.15), rz = 200 + 95 * t, X = x - osX(y), k = Math.hypot(X / rx, z / rz); return (k - 1) * Math.min(rx, rz) * .8; };
  const kat = (x, y, z) => Math.atan2(z + 40, x - osX(y)) / Math.PI;
  const faldy = (x, y, z) => { const a = kat(x, y, z), g = ss(1080, 520, y); return g * (30 + 26 * ss(700, 100, y)) * (1 - falda(a * 4.7 + .5 * Math.sin(a * 8.3) + .22 * Math.sin(y / 240) + (y - 500) / 1250 + .32)); };
  const dol = (x, y, z) => { const a = kat(x, y, z), t = Math.abs(((a * 4.4 + .1) % 1 + 1) % 1 - .5) * 2; return (z < -20 ? 330 : 50 + 210 * t * t + 60 * Math.sin(a * 7)) - y; };
  // dol plynie jak dym za postacia: wszystko w lewo
  const strzepy = zlej(34, krzywa([[-420, 470, 0, 130], [-650, 300, 20, 92], [-880, 235, 20, 50], [-1080, 290, 0, 6]], .7), krzywa([[-350, 300, 110, 110], [-560, 110, 130, 74], [-790, 30, 100, 36], [-960, 50, 80, 5]], .65), krzywa([[-130, 270, 150, 95], [-260, 80, 165, 58], [-440, -50, 140, 28], [-590, -75, 110, 5]], .6), krzywa([[90, 320, 140, 95], [20, 140, 155, 56], [-120, 10, 140, 25], [-240, -25, 110, 5]], .6), krzywa([[240, 420, 60, 95], [215, 235, 80, 64], [110, 95, 80, 30], [0, 55, 70, 5]], .6));
  const tulow = zlej(110, elip([95, 1050, 0], [285, 280, 225]), elip([-100, 1200, -50], [290, 215, 225], 22), krzywa([[-250, 1165, 40, 120], [360, 1155, 40, 112]]));
  // kaptur: wysoki, waski, czubek zagiety w przod nad pustka
  const kaptur0 = zlej(70, elip([225, 1420, 70], [205, 275, 205], 8), krzywa([[180, 1540, 30, 170], [160, 1690, 20, 122], [210, 1820, 40, 66], [320, 1905, 70, 28], [400, 1925, 85, 6]]), krzywa([[320, 1735, 170, 30], [200, 1610, 245, 40], [165, 1430, 275, 46], [215, 1270, 285, 46], [325, 1165, 280, 34]]), krzywa([[320, 1735, 170, 30], [425, 1590, 215, 34], [455, 1430, 222, 36], [415, 1270, 245, 36], [325, 1165, 280, 34]]));
  const jama1 = elip([262, 1445, 300], [165, 262, 215], 2), jama2 = elip([372, 1450, 300], [170, 256, 215], 2), jama = (x, y, z) => smax(jama1(x, y, z), jama2(x, y, z), 10);
  const pel0 = elip([75, 1000, 0], [430, 440, 330], 6), pel = (x, y, z) => { const a = Math.atan2(z + 40, x - 60) / Math.PI, t = Math.abs(((a * 5.4 + .15) % 1 + 1) % 1 - .5) * 2; const d = pel0(x, y, z) + 13 * (1 - falda(a * 5.4 + .65)) * ss(1300, 1050, y); return smax(d, (850 + 200 * t + 40 * Math.sin(a * 7)) - y, 8); };
  // tylny rekaw: lokiec wysoko, przedramie opada; przedni wyciagniety przed siebie, z obu zwisaja strzepy
  const smin3 = (a, b) => (x, y, z) => smin(a(x, y, z), b(x, y, z), 60);
  const rB0 = krzywa([[-220, 1150, 40, 145], [-470, 1180, 90, 128], [-690, 1130, 130, 118], [-830, 990, 160, 118]], .85), rBs = smin3(krzywa([[-540, 1130, 80, 125], [-520, 930, 90, 96], [-590, 740, 100, 48], [-720, 610, 90, 5]], .5, 9), krzywa([[-700, 1050, 110, 110], [-655, 880, 120, 64], [-715, 740, 120, 5]], .5, 9));
  const rA0 = krzywa([[330, 1130, 30, 135], [560, 1010, 110, 124], [750, 960, 170, 112], [850, 955, 200, 116]], .9), rAs = smin3(krzywa([[600, 1000, 100, 118], [635, 810, 110, 90], [580, 640, 115, 44], [460, 530, 110, 5]], .5, 9), krzywa([[780, 940, 165, 104], [775, 800, 170, 58], [700, 680, 165, 5]], .5, 9));
  const wylB = elip([-875, 925, 205], [92, 100, 150], 40), wylA = elip([915, 945, 240], [80, 98, 150], 0);
  const rF = (x, y, z) => 22 * ss(-330, -520, x) * (1 - falda((y + z * .4 - x * .12) / 135 + .62)), rG = (x, y, z) => 20 * ss(430, 580, x) * (1 - falda((y + z * .4 + x * .30) / 135 + .1));
  const dB = zlej(24, dlon([-890, 890, 190], 243, 1.36, [[58, 132, -34], [24, 178, 14], [6, 212, 20], [-13, 202, 28], [-33, 160, 40]], 1, 40), krzywa([[-800, 1010, 165, 58], [-890, 890, 190, 56]]));
  const dA = zlej(24, dlon([905, 945, 225], -14, 1.3, [[-92, 122, 40], [37, 172, -40], [17, 210, -34], [-4, 202, -34], [-25, 160, -38]], 1, 40), krzywa([[780, 960, 190, 58], [905, 945, 225, 56]]));
  // rozciecie szaty: ciemna szafa zegara
  const szafa = krzywa([[ZX - 5, ZY - 120, 270, 120], [150, 720, 280, 135], [80, 520, 300, 175], [20, 370, 310, 170], [-60, 170, 300, 12]], 1.5);
  const klapaL = krzywa([[150, 1235, 290, 30], [10, 1175, 300, 50], [-62, 1040, 305, 58], [-48, 890, 310, 60], [-10, 740, 300, 54], [-90, 560, 300, 50], [-150, 380, 300, 46], [-180, 180, 270, 12]], .8), klapaP = krzywa([[330, 1225, 270, 30], [430, 1140, 275, 46], [470, 1010, 270, 52], [430, 850, 275, 54], [330, 700, 285, 48], [262, 540, 295, 44], [210, 370, 285, 40], [130, 180, 260, 10]], .8), klapy = (x, y, z) => Math.min(klapaL(x, y, z), klapaP(x, y, z));
  const szata = (x, y, z) => { let d = smax(spod(x, y, z), dol(x, y, z), 26); d = smax(d, y - 1190, 60); d = smin(d, strzepy(x, y, z), 60) + faldy(x, y, z); d = smin(d, tulow(x, y, z), 90); d = smin(d, smin(rA0(x, y, z) + rG(x, y, z), rAs(x, y, z), 60), 60); d = smin(d, smin(rB0(x, y, z) + rF(x, y, z), rBs(x, y, z), 60), 60); d = smin(d, pel(x, y, z), 9);
    const kp = kaptur0(x, y, z) + 4 * (1 - falda(Math.atan2(y - 1330, x - 400) * 3.1 + .2)) * ss(270, 40, x); d = smin(d, kp, 34); d = smax(d, -jama(x, y, z), 22); d = smax(d, -szafa(x, y, z), 20); d = smin(d, klapy(x, y, z), 38); d = smax(d, -wylA(x, y, z), 14); return smax(d, -wylB(x, y, z), 14); };
  const cialo = (x, y, z) => smin(smin(szata(x, y, z), dB(x, y, z), 12), dA(x, y, z), 12);
  C.push({ geo: siatka(cialo, [-1230, 1330, -130, 1980, -340, 470], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 40), r = w(Math.min(dB(x, y, z), dA(x, y, z)), 7), g = w(Math.min(jama(x, y, z), szafa(x, y, z), wylA(x, y, z), wylB(x, y, z)), 8) * (1 - ss(.5, .6, r)); return [Math.min(1 - r, 1 - g), r, g, 0]; }, 8), id: [1, 2, 3] });
  // --- metal
  const V = (x, y, z) => new THREE.Vector3(x, y, z), M = (p, r = [0, 0, 0], s = 1) => new THREE.Matrix4().compose(V(...p), new THREE.Quaternion().setFromEuler(new THREE.Euler(...r.map((q) => q * Math.PI / 180))), V(s, s, s)), dod = (geo, id, m, cien) => C.push({ geo, id: [id], m, cien });
  const lat = (P, n = 64) => new THREE.LatheGeometry([...P].reverse().map((p) => new THREE.Vector2(...p)), n);
  const plyta = (pkt, gr, m, id = 4, cien) => { const s = new THREE.Shape(pkt.map((p) => new THREE.Vector2(...p))); const g = new THREE.ExtrudeGeometry(s, { depth: gr, bevelEnabled: true, bevelThickness: 14, bevelSize: 9, bevelSegments: 2, curveSegments: 4 }); g.translate(0, 0, -gr / 2); dod(g, id, m, cien); };
  const pol = (r, a) => [Math.cos(a * Math.PI / 180) * r, Math.sin(a * Math.PI / 180) * r];
  /** pekniety zebaty sierp: gruby w nasadzie (a0), ostry na koncu (a1) */
  const sierp = (R, a0, a1, g, zab, m) => { const P = [], n = zab * 4, w = []; for (let i = 0; i <= n; i++) { const t = i / n, a = mix(a0, a1, t), h = (i % 4 === 1 || i % 4 === 2) && t < .86 ? mix(46, 20, t) : 0; P.push(pol(R + h, a)); } for (let i = 40; i >= 0; i--) { const t = i / 40; w.push(pol(R - g * Math.pow(1 - t, .7) - 3, mix(a0, a1, t))); } plyta([...P, ...w], 44, m, 4, false); };
  sierp(395, 214, 80, 118, 9, M([-70, 1490, -150], [-12, -14, 0])); sierp(350, -78, 88, 108, 9, M([470, 1400, -130], [-14, -8, 0]));
  // zebatka wbita w grzbiet
  { const P = []; for (let i = 0; i < 40; i++) P.push(pol(i % 4 === 1 || i % 4 === 2 ? 168 : 126, i * 9)); const s = new THREE.Shape(P.map((p) => new THREE.Vector2(...p))), o = new THREE.Path(); o.absarc(0, 0, 88, 0, Math.PI * 2, true); s.holes.push(o); const g = new THREE.ExtrudeGeometry(s, { depth: 40, bevelEnabled: true, bevelThickness: 12, bevelSize: 7, bevelSegments: 2 }); g.translate(0, 0, -20); const m = M([-640, 1305, -30], [-12, -16, 6]); dod(g, 4, m, false); for (let i = 0; i < 3; i++) dod(new THREE.CylinderGeometry(13, 15, 95, 10), 4, m.clone().multiply(M([0, 0, 0], [0, 0, i * 120 + 15])).multiply(M([0, 45, 0])), false); dod(new THREE.SphereGeometry(32, 16, 12), 4, m, false); }
  // zegar: wspolna os obrocona do widza; lokalnie os Y = do widza
  const zm = M([ZX, ZY, 330], [-6, 12, -4]), zo = zm.clone().multiply(M([0, 0, 0], [90, 0, 0])), R = 232, naT = (x, y, z, r = [0, 0, 0]) => zm.clone().multiply(M([x, y, z], r));
  dod(lat([[0, 30], [R * .80, 30], [R * .83, 62], [R * .94, 74], [R * 1.03, 52], [R * 1.04, -40], [R * .9, -150], [0, -150]]), 4, zo);
  dod(new THREE.CylinderGeometry(R * .80, R * .80, 6, 64), 7, zo.clone().multiply(M([0, 32, 0])), false);
  for (let i = 0; i < 12; i++) { const a = i * 30, gl = i % 3 === 0; dod(new THREE.BoxGeometry(gl ? 30 : 18, gl ? 56 : 36, 10), 9, naT(...pol(R * (gl ? .665 : .70), a), 38, [0, 0, a - 90]), false); }
  const wsk = (a, l, s) => plyta([[-s * .35, -34], [s * .35, -34], [s * .45, l * .45], [s, l * .62], [s * .3, l * .8], [0, l], [-s * .3, l * .8], [-s, l * .62], [-s * .45, l * .45]], 10, naT(0, 0, 62, [0, 0, a]), 6, false);
  wsk(4, 172, 30); wsk(-122, 164, 28); wsk(74, 122, 32); dod(new THREE.CylinderGeometry(34, 34, 40, 24), 6, zo.clone().multiply(M([0, 66, 0])), false);
  // wahadlo: trzy prety wchodza pod obrecz zegara, soczewka w glebi szafy
  const pret = (x0, x1, r) => dod(siatka(krzywa([[ZX + x0, ZY - 170, 250, r], [mix(ZX + x0, WX + x1, .5) + 8, mix(ZY, WY, .52), 262, r], [WX + x1, WY + 70, 270, r]]), [-160, 420, 380, 900, 200, 330], () => 0, 6), 4, undefined, false);
  pret(-78, -72, 13); pret(78, 72, 13); pret(0, 0, 21);
  const so = M([WX, WY, 285], [0, 6, 0]), sl = so.clone().multiply(M([0, 0, 0], [90, 0, 0]));
  dod(lat([[0, 10], [118, 10], [124, 34], [146, 36], [156, 14], [150, -30], [0, -40]]), 4, sl, false);
  dod(new THREE.CylinderGeometry(118, 118, 6, 48), 6, sl.clone().multiply(M([0, 14, 0])), false);
  dod(new THREE.CylinderGeometry(84, 84, 6, 48), 3, so.clone().multiply(M([8, 18, 22], [90, 0, 0])), false);
  dod(new THREE.ConeGeometry(26, 120, 12), 4, so.clone().multiply(M([-6, -200, 0], [180, 0, -4])), false);
  return C; }
