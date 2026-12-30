// Mlodszy audytor, wersja 4: krepy rogaty osilek z plonaca pieczecia na pasie. Tulow, barki, rece, nogi, kosciana maska i rogi to JEDNA bryla; osobno przepaska z pasem, pieczec, skrzydla i ogon.
export const PLOTNO = { w: 3330, h: 2360, x0: -1480, y0: -170 };
const SX = 20, SY = 610, SZ = 430, SR = 132;                                               // pieczec na pasie
export const SWIATLA = { klucz: [-.85, .95, .5], akcent: [[SX + 10, SY + 40, SZ + 170, 315, 1.0], [385, 1200, 780, 110, .8]] };
// materialy: 1 skora, 3 pustka, 4 pas i oprawa, 5 czerwona kosc (skrzydla, ogon), 6 ogien, 7 pieczec, 8 plotno przepaski, 10 kosc maski, 11 blona
export function zbuduj(THREE, B) {
  const { elip, krzywa, zlej, smin, smax, falda, mix, ss, clamp, siatka } = B, C = [];
  const min = (F) => (x, y, z) => { let m = 1e9; for (const f of F) { const d = f(x, y, z); if (d < m) m = d; } return m; };
  const wiel = (P) => (x, y) => { let d = 1e9, s = 1; for (let i = 0, j = P.length - 1; i < P.length; j = i++) { const [ax, ay] = P[i], [bx, by] = P[j], ex = bx - ax, ey = by - ay, wx = x - ax, wy = y - ay, t = clamp((wx * ex + wy * ey) / (ex * ex + ey * ey)); d = Math.min(d, Math.hypot(wx - ex * t, wy - ey * t)); const a = y >= ay, b = y < by, c = ex * wy > ey * wx; if ((a && b && c) || (!a && !b && !c)) s = -s; } return s * d; };
  const dod = (geo, id, m, cien = false) => C.push({ geo, id: Array.isArray(id) ? id : [id], m, cien });
  const bz = (a, b, c, t) => a.map((q, i) => (1 - t) * (1 - t) * q + 2 * t * (1 - t) * b[i] + t * t * c[i]);
  // --- tulow: garb i klatka pochylone w prawo, waski brzuch
  const tul = zlej(90, elip([40, 1130, 0], [440, 310, 310], -10), elip([-70, 1300, -60], [390, 230, 260], -14), elip([-10, 800, 10], [285, 330, 235], 4), elip([-10, 560, 0], [310, 190, 240]));
  const pier = min([elip([-170, 1085, 200], [235, 175, 140], 12), elip([300, 1040, 210], [205, 160, 140], -16)]);
  const barki = min([elip([-455, 1200, 30], [235, 250, 235], 22), elip([545, 1120, 60], [210, 225, 215], -18)]);
  const row = (v, w) => Math.exp(-(v / w) * (v / w)), mies = (x, y, z) => { const c = x - mix(0, 40, ss(600, 1000, y)), g = ss(40, 140, z); return g * ss(640, 700, y) * ss(980, 900, y) * (26 * row(c, 22) + 20 * ss(260, 150, Math.abs(c)) * (row(y - 895 + Math.abs(c) * .22, 20) + row(y - 775 + Math.abs(c) * .15, 20))); };
  // --- rece: tylna zwisa ciezko jak u goryla, przednia wyciagnieta po naleznosc
  const pol = (o, a, d) => [o[0] + Math.cos(a) * d, o[1] + Math.sin(a) * d];
  /** lapa: jedna bryla srodrecza i grubych, gladko zwezajacych sie palcow. [odchylenie, dlugosc, zgiecie, z konca] */
  const lapa = (P, kat, s, palce) => { const A = kat * Math.PI / 180, F = [krzywa([[...P, 62 * s], [...pol(P, A, 60 * s), P[2] + 8, 74 * s], [...pol(P, A, 112 * s), P[2] + 10, 72 * s]], .68)];
    palce.forEach(([o, dl, zg, zk], i) => { const kc = i === 0, a = A + o * Math.PI / 180, z = zg * Math.PI / 180, L = dl * s; let p = kc ? pol(P, A + .5, 52 * s) : pol(pol(P, A, 112 * s), A + Math.PI / 2, o * 1.45 * s); const Q = [[...p, P[2] + 8, (kc ? 40 : 38) * s]]; [.33, .27, .20, .20].forEach((k, j) => { p = pol(p, a + z * (j * .62), L * k); Q.push([...p, P[2] + 10 + zk * s * [.45, .9, 1, .8][j], [36, 32, 24, 1][j] * s]); }); F.push(krzywa(Q, .92)); }); return zlej(20 * s, ...F); };
  const EB = [-800, 900, 60], WB = [-845, 560, 230], EA = [860, 800, 130], WA = [1035, 905, 400];
  const ramB = krzywa([[-470, 1150, 20, 175], [-650, 1000, 30, 168], [...EB, 142]]), pB = krzywa([[...EB, 140], [-845, 780, 130, 172], [-850, 660, 190, 140], [...WB, 98]]);
  const ramA = krzywa([[550, 1080, 60, 160], [720, 920, 80, 156], [...EA, 136]]), pA = krzywa([[...EA, 134], [945, 800, 220, 160], [1010, 850, 320, 132], [...WA, 98]]);
  const kolce = min([krzywa([[-820, 930, 0, 92], [-940, 970, -40, 50], [-1050, 1060, -60, 4]]), krzywa([[880, 760, 90, 95], [945, 670, 40, 56], [960, 540, 20, 4]])]);
  const dB = lapa([-848, 530, 242], 268, 1.55, [[74, 168, -62, 20], [30, 205, -34, 40], [0, 228, -14, 44], [-32, 200, 26, 34]]), dA = lapa([1050, 915, 410], 24, 1.55, [[82, 172, -48, 20], [33, 218, -40, 46], [0, 236, -36, 50], [-36, 206, -26, 40]]);
  const rece = (x, y, z) => { let d = smin(smin(ramB(x, y, z), pB(x, y, z), 26), smin(ramA(x, y, z), pA(x, y, z), 26), 5); d = smin(d, kolce(x, y, z), 40); return smin(d, Math.min(dB(x, y, z), dA(x, y, z)), 36); };
  // --- nogi: krotkie, grube, stopa rozchodzi sie w trzy palce
  const stopa = (x, k, s) => zlej(16, ...[[-150, 190], [0, 250], [150, 190]].map(([d, z]) => krzywa([[x + d * .2, 165, k, 104], [x + d * .8, 118, k + z * .5, 74], [x + d * 1.12 + s * 10, 74, k + z * .85, 58], [x + d * 1.38 + s * 22, 4, k + z * 1.15, 6]])));
  const nogi = zlej(34, krzywa([[-210, 540, 0, 215], [-370, 390, 90, 192], [-390, 260, 70, 136], [-385, 150, 20, 104]]), krzywa([[210, 540, 0, 205], [380, 390, 130, 186], [400, 260, 110, 134], [425, 140, 60, 110]]), stopa(-385, 20, -1), stopa(425, 60, 1));
  // --- kosciana maska: czaszka z ciezkim czolem, ostre policzki, szczeka i kly
  const HX = 360, cz = zlej(50, elip([HX, 1290, 300], [235, 195, 215], -4), krzywa([[HX + 5, 1210, 400, 150], [HX + 15, 1080, 440, 142], [HX + 20, 975, 430, 104]]));
  const pol2 = min([krzywa([[HX - 160, 1230, 350, 70], [HX - 190, 1130, 380, 48], [HX - 150, 1020, 400, 4]]), krzywa([[HX + 170, 1225, 340, 66], [HX + 200, 1125, 370, 44], [HX + 165, 1020, 390, 4]])]);
  const brwi = zlej(20, krzywa([[HX - 235, 1400, 350, 40], [HX - 115, 1345, 470, 56], [HX + 5, 1255, 545, 46]]), krzywa([[HX + 235, 1395, 340, 38], [HX + 125, 1343, 460, 54], [HX + 5, 1255, 545, 46]]), krzywa([[HX + 5, 1265, 540, 44], [HX + 10, 1190, 575, 34]]));
  const rog = (P) => { const c = new THREE.CatmullRomCurve3(P.map((q) => new THREE.Vector3(q[0], q[1], q[2]))), Q = []; for (let i = 0; i <= 20; i++) { const t = i / 20, v = c.getPoint(t); Q.push([v.x, v.y, v.z, mix(118, 4, Math.pow(t, 1.3)) * (1 + (t < .7 ? (i % 2 ? .08 : -.05) : 0))]); } return krzywa(Q, 1, 2); };
  const rogi = min([rog([[HX - 130, 1400, 280], [HX - 340, 1440, 280], [HX - 475, 1580, 270], [HX - 470, 1760, 260], [HX - 350, 1930, 250]]), rog([[HX + 140, 1395, 270], [HX + 325, 1420, 270], [HX + 440, 1540, 260], [HX + 440, 1700, 250], [HX + 340, 1850, 240]])]);
  const ocz = (s) => krzywa([[HX + 5 + s * 188, 1300, 440, 26], [HX + 5 + s * 115, 1248, 500, 48], [HX + 5 + s * 38, 1185, 540, 14]], 2.4), oL = ocz(-1), oP = ocz(1);
  const pasz = krzywa([[HX - 128, 975, 470, 26], [HX - 88, 1032, 520, 60], [HX + 17, 1050, 560, 70], [HX + 122, 1032, 515, 60], [HX + 162, 975, 465, 26]], 2.4), nos = min([krzywa([[HX - 14, 1186, 600, 6], [HX - 26, 1158, 600, 15]], 2), krzywa([[HX + 34, 1186, 600, 6], [HX + 46, 1158, 600, 15]], 2)]);
  const kly = min([[-74, 1, 124, 27], [-10, 1, 66, 18], [46, 1, 66, 18], [108, 1, 124, 27], [-36, -1, 76, 22], [72, -1, 76, 22]].map(([x, s, l, r]) => { const y = s > 0 ? 1108 - Math.abs(x - 17) * .18 : 968; return krzywa([[HX + x, y, 520, r], [HX + x - 2, y - s * l * .5, 572, r * .85], [HX + x + (x < 17 ? 8 : -8), y - s * l, 578, 2]]); }));
  const pust = (x, y, z) => Math.min(oL(x, y, z), oP(x, y, z), pasz(x, y, z), nos(x, y, z));
  const kosc = (x, y, z) => smin(smin(smin(cz(x, y, z), pol2(x, y, z), 30), brwi(x, y, z), 22), rogi(x, y, z), 26);
  const skora = (x, y, z) => { let d = smin(tul(x, y, z), pier(x, y, z), 34) + mies(x, y, z); d = smin(d, nogi(x, y, z), 50); d = smin(d, rece(x, y, z), 40); return smin(d, barki(x, y, z), 30); };
  const bez = (x, y, z) => smin(skora(x, y, z), kosc(x, y, z), 14);
  const cialo = (x, y, z) => Math.min(smax(smax(bez(x, y, z), -pust(x, y, z), 10), -y, 10), kly(x, y, z));
  const pow = (x, y, f = cialo) => { let z = 900; for (let i = 0; i < 400 && z > -300; i++) { const d = f(x, y, z); if (d < 1) break; z -= Math.max(1, d * .6); } return z; };
  dod(siatka(cialo, [-1090, 1690, -20, 1980, -420, 720], (x, y, z) => { const w = (d, p) => clamp(.5 + (p - d) / 36), kl = w(kly(x, y, z), 5), g = w(pust(x, y, z), 6) * (1 - kl), k = Math.max(kl, w(kosc(x, y, z) - Math.max(0, skora(x, y, z)) * .0, 7) * (1 - g)); return [Math.min(1 - g, 1 - k), g, k * (1 - kl), kl]; }, 8.5), [1, 3, 10, 12], undefined, true);
  for (const s of [-1, 1]) { const P = [[172, 1300, 4], [112, 1252, 27], [48, 1194, 4]].map(([x, y, r]) => { const X = HX + 5 + s * x; return [X, y, pow(X, y) + 12, r]; }); dod(siatka(krzywa(P, .8), [HX - 230, HX + 240, 1150, 1350, 250, 700], () => 0, 5), 6); }
  // --- pas i poszarpana przepaska: lezy na biodrach, strzepy plyna w lewo
  const pasY = (x) => 610 + .05 * x + .00025 * x * x, pas = (x, y, z) => smax(smin(tul(x, y, z), nogi(x, y, z), 60) - 44, Math.abs(y - pasY(x)) - 56, 14);
  const obrys = wiel([[-285, 640], [-330, 460], [-372, 330], [-430, 175], [-300, 300], [-262, 235], [-205, 330], [-190, 190], [-235, 20], [-120, 95], [-75, -15], [15, 130], [50, 60], [95, 190], [120, 330], [150, 250], [185, 160], [262, 330], [290, 470], [285, 640]]);
  const plo = (x, y, z) => { const X = x + 90 * ss(560, 0, y), z0 = 262 + 90 * ss(620, 380, y) - 95 * (X / 290) * (X / 290) + 46 * ss(600, 400, y) * (falda((X + 20) / 118 + .3 * Math.sin(X / 90)) - .6); return smax(obrys(x, y), Math.abs(z - z0) * .75 - 17, 8); };
  dod(siatka((x, y, z) => Math.min(pas(x, y, z), plo(x, y, z)), [-460, 460, -40, 760, -330, 560], (x, y, z) => { const t = clamp(.5 + (plo(x, y, z) - pas(x, y, z)) / 16); return [1 - t, t, 0, 0]; }, 7.5), [8, 4], undefined, true);
  // --- pieczec: gruba, nierowna oprawa, w niej plonacy lak z litera T
  const lak = (x, y, z) => { const X = x - SX, Y = y - SY, a = Math.atan2(Y, X), r = Math.hypot(X, Y); return Math.min(smax(smax(r - (SR + 42 + 10 * Math.sin(a * 5 + 1) + 6 * Math.sin(a * 9)), Math.abs(z - SZ + 50) - 80, 26), -smax(r - SR, SZ + 4 - z, 6), 6)); };
  const sop = krzywa([[SX - 10, SY - SR - 20, SZ - 20, 40], [SX - 16, SY - SR - 85, SZ - 10, 28], [SX - 14, SY - SR - 130, SZ - 10, 4]]);
  dod(siatka((x, y, z) => smin(lak(x, y, z), sop(x, y, z), 16), [SX - 220, SX + 220, SY - 310, SY + 220, SZ - 150, SZ + 60], () => 0, 6.5), 5);
  dod(siatka((x, y, z) => smax(Math.hypot(x - SX, y - SY) - SR + 2, Math.abs(z - SZ - 8) - 10, 4), [SX - 150, SX + 150, SY - 150, SY + 150, SZ - 20, SZ + 40], () => 0, 6), 7);
  const T = wiel([[-104, 62], [-88, 92], [88, 92], [104, 62], [92, 28], [66, 48], [28, 52], [26, -66], [48, -98], [0, -122], [-48, -98], [-26, -66], [-28, 52], [-66, 48], [-92, 28]].map(([x, y]) => [SX + x * .88, SY + 8 + y * .88]));
  dod(siatka((x, y, z) => smax(T(x, y), Math.abs(z - SZ - 24) - 12, 5), [SX - 130, SX + 130, SY - 140, SY + 130, SZ, SZ + 60], () => 0, 4.5), 6);
  // --- skrzydla: duze z lewej, male wystaje zza prawego barku
  const skrz = (bark, lok, dl, palce, przy, pazur, Z, r) => { const kosci = [krzywa([[...bark, Z + 60, r], [...bz(bark, [(bark[0] + lok[0]) / 2 + 10, (bark[1] + lok[1]) / 2 - 30], lok, .5), Z + 30, r * .8], [...lok, Z, r * .92], [...bz(lok, [(lok[0] + dl[0]) / 2, (lok[1] + dl[1]) / 2 - 20], dl, .5), Z, r * .68], [...dl, Z, r * .84]]), krzywa([[...dl, Z, r * .8], [...pazur[0], Z + 10, r * .5], [...pazur[1], Z + 10, 3]])];
    const p = palce.map(([w, k]) => Array.from({ length: 9 }, (_, i) => bz(dl, w, k, i / 8))); p.forEach((q) => kosci.push(krzywa(q.map((v, i) => [...v, Z + 6, mix(r * .56, 4, Math.pow(i / 8, 1.3))]), 1, 2)));
    const O = [bark, lok, dl, ...p[0].slice(1)], ko = [...palce.map((q) => q[1]), przy]; for (let i = 0; i < ko.length - 1; i++) { const a = ko[i], b = ko[i + 1], m = [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2], c = [mix(m[0], dl[0], .42), mix(m[1], dl[1], .42)]; for (let j = 1; j <= 8; j++) O.push(bz(a, c, b, j / 8)); }
    const w2 = wiel(O), kf = min(kosci), xs = [...O, ...pazur].map((q) => q[0]), ys = [...O, ...pazur].map((q) => q[1]);
    const f = (x, y, z) => { const k = kf(x, y, z), d2 = w2(x, y); if (d2 > 90) return Math.min(k, d2 - 20); const kk = Math.max(0, kf(x, y, Z)), a = Math.atan2(y - dl[1], x - dl[0]), rr = Math.hypot(x - dl[0], y - dl[1]), z0 = Z - 62 * (1 - Math.exp(-kk / 80)) + 20 * ss(150, 600, rr) * falda(a * 6.2 + .1 * Math.sin(rr / 160)); return smin(k, smax(d2, Math.abs(z - z0) * .8 - 14, 10), 16); };
    dod(siatka(f, [Math.min(...xs) - 70, Math.max(...xs) + 70, Math.min(...ys) - 60, Math.max(...ys) + 70, Z - 120, Z + 160], (x, y, z) => { const t = clamp(.5 + (kf(x, y, z) - 5) / 14); return [1 - t, t, 0, 0]; }, 8.5), [5, 11], undefined, true); };
  skrz([-260, 1230], [-560, 1480], [-760, 1830], [[[-1130, 1600], [-1230, 900]], [[-960, 1470], [-985, 1010]], [[-760, 1400], [-740, 1060]]], [-380, 1050], [[-800, 1940], [-720, 2020]], -240, 62);
  skrz([400, 1200], [800, 1400], [980, 1690], [[[1230, 1540], [1330, 1180]], [[1110, 1400], [1090, 1130]]], [620, 1050], [[1010, 1790], [1090, 1840]], -240, 50);
  // --- ogon
  dod(siatka(zlej(14, krzywa([[-150, 480, -220, 90], [-480, 330, -230, 68], [-800, 150, -210, 54], [-1060, 130, -200, 44], [-1210, 260, -190, 36], [-1190, 400, -190, 30]]), krzywa([[-1195, 380, -190, 78], [-1170, 455, -190, 52], [-1110, 580, -190, 3]], .5), krzywa([[-1200, 400, -190, 40], [-1285, 375, -190, 22], [-1345, 365, -190, 3]], .7), krzywa([[-1185, 400, -190, 40], [-1110, 350, -190, 22], [-1060, 325, -190, 3]], .7)), [-1400, -60, 30, 620, -340, -100], () => 0, 7), 5, undefined, true);
  return C; }
