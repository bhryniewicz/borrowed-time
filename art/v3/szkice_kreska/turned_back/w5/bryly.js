// ODWROCONY, wersja 5: stoi TYLEM do widza, zgarbiony, glowa zwieszona w prawo; cztery kute kolce wbite w plecy, za nim cienka cierniowa obrecz; dlugie rece zwisaja z rekawow. Uklad brył wg wzoru autora (wzor_autora_rece.webp) i boss_splash_turned_back.
import { THREE, tkanina, dlon, kula, obrecz, pret, dodaj, nowaCzesc, sm } from '/kit/kit.js';
export const KADR = await (await fetch('/fig/kadr.json')).json();
const V = (a) => new THREE.Vector3(...a);
const rozlej = (moc, bok) => (p, u, v, F) => { const e = Math.pow(Math.max(0, (v - .70) / .30), 1.7); p.x += Math.cos(u) * moc * e * (.5 + F) + bok * e; p.z += Math.sin(u) * moc * .45 * e; };
// --- 1 szata, 2 wnetrze
tkanina([[90, 1300, -40, 130, 100], [40, 1160, -30, 280, 200], [0, 940, -10, 335, 240], [-15, 640, 0, 385, 275], [-30, 330, 0, 470, 330], [-45, 90, 10, 560, 390], [-50, -40, 10, 610, 415]], { poziom: true, nu: 2000, nv: 240, faldy: 13, drobne: .22, gl: [10, 100], skret: -.15, luz: 1.9, ziarno: 17, strzepy: { n: 17, dl: .36, ostrosc: .85 }, ksztalt: rozlej(120, 0) });
tkanina([[60, 1180, -40, 170, 100], [10, 800, -20, 250, 130], [-20, 420, -10, 340, 220], [-40, 20, 0, 520, 340]], { poziom: true, nu: 1400, faldy: 9, drobne: .22, gl: [8, 60], ziarno: 12, strzepy: { n: 15, dl: .16 }, ksztalt: rozlej(80, -20) });
// --- 3 oponcza na garbie: dwa platy, rozdarcie zaczyna sie pod prawa lopatka
tkanina([[120, 1330, 0, 130, 110], [60, 1255, 0, 290, 230], [5, 1110, 20, 395, 320], [-20, 920, 25, 430, 345], [-35, 680, 20, 450, 345], [-50, 430, 15, 480, 350]], { poziom: true, nu: 2000, nv: 220, faldy: 11, drobne: .22, gl: [8, 76], skret: -.12, luz: 1.7, ziarno: 26, strzepy: { n: 13, dl: .55, ostrosc: .8 }, otwor: { u: .185, szer: .075, od: .26, do: 1.0 } });
// --- 4 kaptur widziany z tylu: przechylona glowa, splaszczone denko z zadartym rogiem (lewo) i okapem opadajacym w prawo; otwor twarzy odwrocony od widza, widac tylko jego rabek
tkanina([[268, 1590, 0, 8, 8], [262, 1577, 0, 118, 96], [252, 1556, 0, 186, 146], [236, 1522, 0, 158, 136], [208, 1452, 0, 146, 142], [162, 1366, 0, 176, 168], [108, 1262, 0, 245, 205]], { nu: 1200, nv: 220, faldy: 7, drobne: .15, gl: [2, 40], ziarno: 35, luz: .6, strzepy: { n: 10, dl: .2, ostrosc: .8 }, otwor: { u: .045, szer: .12, od: .43, do: .80, zamk: 1 }, ksztalt: (p, u, v) => { const w = Math.exp(-(((v - .33) / .13) ** 2)), c = Math.cos(u), l = Math.max(0, -c) ** 4 * w, q = Math.max(0, c) ** 3 * w; p.x += -56 * l + 50 * q; p.y += 48 * l - 30 * q; } });
kula(140, [212, 1420, 0], 'pustka', [.86, 1.05, .82]);
// --- 6 zwoje na karku
tkanina([[205, 1300, 40, 130, 120], [140, 1262, 30, 235, 190], [80, 1195, 30, 315, 250], [40, 1110, 40, 350, 285]], { nu: 1000, faldy: 13, gl: [10, 42], ziarno: 44, skret: -.14, luz: 1.5, strzepy: { n: 10, dl: .5, ostrosc: .8 } });
// --- lewa (ekranu) reka: rekaw -> przedramie -> dlon zwisa grzbietem do widza
tkanina([[-60, 1130, -30, 90, 90], [-190, 1120, 40, 130, 130], [-340, 1010, 80, 140, 132], [-450, 880, 115, 144, 126], [-540, 760, 140, 160, 134], [-585, 690, 150, 178, 138]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 48], ziarno: 52, opad: 225, strzepy: { n: 12, dl: .42, ostrosc: .8 } });
dlon({ nadg: [-722, 610, 205], przod: [-.30, -.95, .16], grzbiet: [-.78, .2, .62], kciuk: -1, skala: 1.12, gr: 17, ramie: [[-440, 890, 120, 60], [-552, 775, 165, 52], [-662, 690, 192, 40]], palce: [[285, [16, 30, 30], 20], [340, [6, 30, 32], 6], [320, [12, 32, 32], -9], [260, [24, 36, 34], -24]], kc: [215, [20, 26], 46] });
// --- prawa: ciezsza, blizej widza, siega nizej
tkanina([[170, 1150, -10, 90, 90], [290, 1130, 60, 134, 134], [400, 1010, 110, 148, 138], [480, 870, 145, 152, 132], [555, 745, 170, 168, 140], [592, 670, 180, 186, 144]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 48], ziarno: 63, opad: 235, strzepy: { n: 12, dl: .42, ostrosc: .8 } });
dlon({ nadg: [742, 580, 235], przod: [.25, -.95, .16], grzbiet: [.70, .2, .68], kciuk: 1, skala: 1.18, gr: 17, ramie: [[470, 880, 145, 64], [575, 735, 195, 56], [684, 668, 222, 43]], palce: [[285, [14, 28, 30], 21], [350, [5, 28, 32], 7], [335, [11, 30, 32], -8], [268, [22, 36, 34], -23]], kc: [220, [18, 26], 46] });
// --- KOLCE: kute, osmiokatne; kazdy = trzon + dwa kolnierze + ostrze, u nasady kolnierz rozdartej tkaniny
function kolec(A, B, w, ziarno) {
  const a = V(A), b = V(B), L = a.distanceTo(b), q = new THREE.Quaternion().setFromUnitVectors(V([0, 1, 0]), b.clone().sub(a).normalize());
  const el = (pr, n = 8) => { const m = dodaj(new THREE.LatheGeometry(pr.map(([r, y]) => new THREE.Vector2(r * w, y * L)), n, .35).toNonIndexed(), 'metal'); m.geometry.computeVertexNormals(); m.position.copy(a); m.quaternion.copy(q); return m; };
  el([[.2, .07], [.70, .08], [.70, .2], [.62, .60]]); el([[.5, .315], [1.62, .322], [1.72, .342], [1.62, .362], [.5, .37]]); el([[.45, .565], [1.5, .571], [1.6, .588], [1.5, .606], [.45, .615]]);
  el([[.45, .60], [1.12, .655], [.98, .70], [.52, .86], [.03, 1]], 4);
  const n = b.clone().sub(a).normalize(), P = (t) => a.clone().addScaledVector(n, t).toArray(), r = w;
  tkanina([[...P(112), r * .85, r * .85], [...P(92), r * 1.25, r * 1.25], [...P(56), r * 2.1, r * 2.1], [...P(18), r * 3.4, r * 3.4]], { nu: 500, nv: 80, faldy: 6, drobne: .2, gl: [4, 20], ziarno, strzepy: { n: 7, dl: .42, ostrosc: .9 } });
}
kolec([-60, 1190, 190], [-150, 1880, 20], 47, 71);
kolec([-190, 1085, 215], [-590, 1535, 60], 44, 72);
kolec([-262, 905, 268], [-790, 1205, 130], 42, 73);
kolec([330, 1090, 150], [700, 1330, 70], 40, 74);
// --- OBRECZ za plecami + ciernie
const O = [10, 1290, -380], R = 425, g = nowaCzesc(); obrecz(R, 14, O, null, 'akcent', 360, { czesc: g });
[[24, 88, 1], [47, 70, 0], [70, 96, 1], [118, 66, 0], [140, 100, 1], [172, 74, 0], [198, 92, 1], [338, 78, 1]].forEach(([k, d, wew]) => { const f = k * Math.PI / 180, P = (r, o = 0) => [O[0] + Math.cos(f + o) * r, O[1] + Math.sin(f + o) * r, O[2]]; pret(P(R), P(R + d, .05), 14, 2, 'akcent', { czesc: g }); if (wew) pret(P(R), P(R - d * .55, .05), 12, 2, 'akcent', { czesc: g }); });
