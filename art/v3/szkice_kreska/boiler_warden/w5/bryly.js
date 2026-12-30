// DOZORCA KOTLOWNI, wersja 5: ciezka szata, dlon wyrastajaca z rekawa, latarnia na zagietych palcach, armatura na plecach, plomien w piersi.
import { THREE, tkanina, dlon, miekka, toczone, obrecz, kula, pret, rura, dodaj, nowaCzesc } from '/kit/kit.js';
export const KADR = await (await fetch('/fig/kadr.json')).json();
// --- szata: przekroje poziome, dol rozlany w ostre jezory i zamieciony w lewo
const rozlej = (moc, lewo) => (p, u, v, F) => { const e = Math.pow(Math.max(0, (v - .72) / .28), 1.8); p.x += Math.cos(u) * moc * e * (.5 + F) - lewo * e; p.z += Math.sin(u) * moc * .5 * e; };
tkanina([[70, 1330, -40, 120, 90], [40, 1180, -30, 270, 190], [20, 940, -10, 315, 225], [-10, 640, 0, 350, 260], [-40, 330, 0, 425, 310], [-70, 90, 10, 520, 370], [-80, 6, 10, 570, 400]], { poziom: true, nu: 2000, nv: 240, faldy: 13, drobne: .22, gl: [10, 100], skret: -.045, luz: 1.9, ziarno: 3, strzepy: { n: 17, dl: .36, ostrosc: .85 }, otwor: { u: .222, szer: .085, od: .16, do: .74, zamk: 1 }, ksztalt: rozlej(150, 70) });
// wnetrze (ciemna druga warstwa w rozcieciu, wystaje miedzy jezorami)
tkanina([[70, 1200, -40, 170, 100], [30, 800, -20, 230, 120], [-10, 420, -10, 310, 210], [-60, 40, 0, 500, 330]], { poziom: true, nu: 1400, faldy: 9, drobne: .22, gl: [8, 60], ziarno: 12, strzepy: { n: 15, dl: .16 }, ksztalt: rozlej(60, 40) });
// --- pelerynka na ramionach: poszarpane platy, rozchylone na piersi
tkanina([[90, 1370, -20, 130, 110], [50, 1265, -10, 290, 205], [10, 1120, 0, 375, 275], [-20, 930, 10, 405, 300], [-45, 640, 10, 440, 315]], { poziom: true, nu: 1800, faldy: 11, drobne: .22, gl: [8, 70], luz: 1.7, ziarno: 21, strzepy: { n: 14, dl: .52, ostrosc: .8 }, otwor: { u: .222, szer: .085, od: .05, do: .9 } });
// --- kaptur: od otworu twarzy (v=0) do zalamanego szpica z tylu (v=1); otwor ostry u gory
tkanina([[290, 1432, 165, 104, 158], [235, 1440, 115, 132, 180], [150, 1432, 40, 146, 178], [60, 1405, -40, 128, 150], [-20, 1360, -90, 96, 110], [-90, 1300, -110, 50, 60]], { nu: 900, nv: 200, faldy: 10, gl: [6, 52], ziarno: 35, luz: 1.4, strzepy: null, drobne: .3, bok: new THREE.Vector3(0, 1, 0), ksztalt: (p, u, v) => { const g = Math.max(0, (p.y - 1420) / 180), c = Math.pow(1 - v, 1.5); const w = Math.min(.8, g * g * .62) * c; p.x += (318 - p.x) * w; p.z += (215 - p.z) * w; p.y += g * g * g * 60 * c; const b = Math.max(0, (1430 - p.y) / 150); p.x -= b * 46 * c; } });
kula(132, [215, 1430, 50], 'pustka', [.8, 1.05, .8]);
// golf - zwoje materialu pod kapturem
tkanina([[215, 1335, 60, 120, 110], [160, 1300, 40, 215, 170], [110, 1240, 20, 285, 225], [80, 1170, 20, 315, 245]], { nu: 1000, faldy: 14, gl: [10, 40], ziarno: 47, skret: .16, luz: 1.5, strzepy: { n: 10, dl: .45, ostrosc: .8 } });
// --- lewa (ekranu) reka: rekaw -> przedramie -> dlon z grzbietem do widza
tkanina([[-60, 1190, -30, 90, 90], [-190, 1190, 40, 128, 128], [-350, 1090, 80, 135, 130], [-490, 965, 120, 140, 125], [-610, 850, 150, 165, 135], [-680, 775, 165, 185, 140]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 48], ziarno: 52, opad: 210, strzepy: { n: 12, dl: .42, ostrosc: .8 } });
dlon({ nadg: [-752, 668, 215], przod: [-.30, -.95, .12], grzbiet: [-.80, .2, .60], kciuk: -1, skala: 1.12, gr: 17, ramie: [[-470, 985, 120, 48], [-610, 850, 170, 42], [-705, 745, 200, 31]], palce: [[290, [16, 30, 30], 20], [345, [6, 30, 32], 6], [325, [12, 32, 32], -9], [262, [24, 36, 34], -24]], kc: [215, [20, 26], 46] });
// --- prawa reka: ramie wzniesione, obrecz latarni wisi na zagietych palcach
const RX = 790;
tkanina([[150, 1180, -30, 90, 90], [270, 1180, 40, 124, 124], [400, 1090, 90, 130, 125], [500, 1080, 130, 125, 120], [580, 1150, 160, 125, 115], [625, 1215, 170, 135, 115]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 42], ziarno: 63, opad: 250, strzepy: { n: 12, dl: .40, ostrosc: .8 } });
dlon({ nadg: [660, 1290, 190], przod: [.93, .10, .2], grzbiet: [-.10, .9, .46], kciuk: -1, skala: 1.0, gr: 17, ramie: [[470, 1075, 130, 44], [570, 1185, 165, 37], [630, 1262, 185, 29]], palce: [[285, [38, 58, 40], 12], [300, [30, 60, 42], 3], [285, [26, 58, 44], -6], [240, [24, 56, 46], -16]], kc: [170, [50, 40], 20] });
// --- latarnia
const L = [RX + 20, 0, 190], o = nowaCzesc(); obrecz(98, 17, [L[0], 1120, 190], [0, 52, 0]); toczone([[0, 60], [18, 60], [26, 40], [26, 0], [0, 0]], [L[0], 968, 190]);
toczone([[0, 985], [44, 980], [52, 955], [40, 938], [66, 925], [74, 900], [70, 890], [104, 872], [128, 838], [132, 815], [122, 812], [152, 786], [158, 756], [150, 742], [0, 742]], L);
for (let i = 0; i < 8; i++) { const a = (i + .3) / 8 * Math.PI * 2, c = Math.cos(a) * 134, s = Math.sin(a) * 134; pret([L[0] + c, 750, 190 + s], [L[0] + c, 440, 190 + s], 11, 11, 'metal', { czesc: o }); }
obrecz(146, 13, [L[0], 520, 190], [90, 0, 0]); obrecz(146, 11, [L[0], 700, 190], [90, 0, 0]);
toczone([[0, 450], [160, 450], [168, 432], [160, 410], [138, 396], [142, 376], [110, 346], [78, 326], [84, 308], [58, 284], [30, 268], [34, 246], [22, 226], [0, 190]], L);
dodaj(new THREE.CylinderGeometry(96, 96, 300, 48, 1, true), 'szklo').position.set(L[0], 596, 150);
miekka([{ g: 1, p: [[L[0] - 4, 478, 262, 46], [L[0] + 16, 535, 262, 40], [L[0] - 18, 592, 262, 29], [L[0] + 14, 645, 262, 17], [L[0] - 6, 700, 262, 2]] }, { g: 1, p: [[L[0] + 24, 500, 262, 28], [L[0] + 48, 552, 262, 14], [L[0] + 40, 600, 262, 2]] }], { mat: 'akcent' });
// --- plomien w piersi w zelaznym uchwycie
const px = 118, py = 1000, pz = 330;
miekka([{ g: 1, p: [[px, py - 40, pz, 42], [px + 10, py + 10, pz, 38], [px - 12, py + 60, pz, 24], [px + 8, py + 128, pz, 2]] }, { g: 1, p: [[px - 22, py - 20, pz, 26], [px - 48, py + 16, pz, 13], [px - 56, py + 52, pz, 2]] }, { g: 1, p: [[px + 24, py - 20, pz, 26], [px + 48, py + 16, pz, 12], [px + 40, py + 50, pz, 2]] }], { mat: 'akcent' });
for (const k of [-1, 1]) rura([[px + k * 8, py - 150, pz - 20], [px + k * 66, py - 96, pz], [px + k * 96, py - 20, pz + 6], [px + k * 74, py + 52, pz + 6]], 13); kula(24, [px, py - 142, pz - 6]); pret([px, py - 142, pz - 10], [px - 8, py - 250, pz - 40], 17, 4);
// --- armatura na plecach
const kolo = (x, y, z, R, r, n, rot) => { const g = nowaCzesc(); obrecz(R, r, [x, y, z], rot, 'metal', 360, { czesc: g }); const e = new THREE.Euler(...rot.map((a) => a * Math.PI / 180)); for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2 + .4, v = new THREE.Vector3(Math.cos(a) * R, Math.sin(a) * R, 0).applyEuler(e); pret([x, y, z], [x + v.x, y + v.y, z + v.z], r * .72, r * .5, 'metal', { czesc: g }); const w = v.clone().multiplyScalar(1 + r / R * .7); kula(r * .85, [x + w.x, y + w.y, z + w.z], 'metal', null, { czesc: g }); } kula(r * 1.9, [x, y, z + 6]); };
kolo(-300, 1490, -190, 205, 25, 5, [0, 18, 0]);
rura([[-120, 1150, -220], [-150, 1330, -230], [-90, 1480, -230], [30, 1560, -230], [60, 1650, -230]], 44); obrecz(50, 15, [52, 1640, -228], [80, 0, 0]); obrecz(50, 15, [-104, 1465, -230], [55, 0, -35]);
const zegar = (x, y, z, R, kat) => { obrecz(R, R * .22, [x, y, z]); const d = dodaj(new THREE.CylinderGeometry(R, R, 14, 48), 'szklo'); d.position.set(x, y, z - 6); d.rotation.x = Math.PI / 2; const a = kat * Math.PI / 180; pret([x, y, z + 12], [x + Math.cos(a) * R * .72, y + Math.sin(a) * R * .72, z + 12], 8, 4, 'akcent'); kula(R * .13, [x, y, z + 14]); };
zegar(66, 1735, -215, 82, 40); zegar(-215, 1300, -120, 62, 130); rura([[-215, 1240, -140], [-205, 1160, -140], [-150, 1100, -140]], 26); rura([[-440, 1330, -200], [-470, 1230, -190], [-400, 1130, -180], [-300, 1080, -170]], 34); obrecz(40, 13, [-462, 1252, -190], [80, 0, 10]);
