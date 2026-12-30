// ZELAZNY PALACZ, wersja 5: garbaty piec w ciezkiej, poszarpanej kapie; palenisko z krata w brzuchu, rogaty kaptur, komin na plecach, zamiast dloni kola zaworow na rurach wychodzacych z rekawow.
import { THREE, tkanina, miekka, obrecz, kula, pret, rura, dodaj, nowaCzesc } from '/kit/kit.js';
export const KADR = await (await fetch('/fig/kadr.json')).json();
const V = (a) => new THREE.Vector3(...a);
const rozlej = (moc, bok, od = .70) => (p, u, v, F) => { const e = Math.pow(Math.max(0, (v - od) / (1 - od)), 1.7); p.x += Math.cos(u) * moc * e * (.5 + F) + bok * e; p.z += Math.sin(u) * moc * .45 * e; };
// toczona bryla wzdluz osi a -> dir: prof [[r, odleglosc], ...]
const os = (prof, a, dir, mat = 'metal', o = {}) => { const m = dodaj(new THREE.LatheGeometry(prof.map(([r, y]) => new THREE.Vector2(r, y)), 96), mat, o); m.position.set(...a); m.quaternion.setFromUnitVectors(V([0, 1, 0]), V(dir).normalize()); return m; };
const PX = 20, PY = 730;                                                                  // srodek paleniska
// --- 1 kaptur: nisko, wcisniety miedzy barki, zwrocony w prawo-do widza (numer czesci 1)
const HX = 40, HY = -180, HZ = 150, OK = [[166, 1470, 235, 124, 172], [118, 1470, 170, 150, 196], [50, 1462, 70, 166, 198], [-30, 1436, -30, 156, 180], [-115, 1396, -95, 132, 152], [-200, 1350, -145, 92, 110]].map((q) => [q[0] + HX, q[1] + HY, q[2] + HZ, q[3], q[4]]);
tkanina(OK, { nu: 900, nv: 200, faldy: 7, gl: [5, 46], ziarno: 31, luz: 1.2, strzepy: null, drobne: .22, bok: V([0, 1, 0]), ksztalt: (p, u, v) => { const q = Math.min(4.999, v * 5), i = Math.floor(q), f = q - i, sr = (k) => OK[i][k] * (1 - f) + OK[i + 1][k] * f, g = Math.max(0, (p.y - 1450 - HY) / 190), c = Math.pow(1 - v, .8), w = Math.min(.74, g * g * .62) * c; p.x += (sr(0) + 30 * c - p.x) * w; p.z += (sr(2) - p.z) * w; p.y += g * g * g * 55 * c; const b = Math.max(0, (1450 + HY - p.y) / 150); p.x -= b * 34 * c; } });
kula(136, [78 + HX, 1448 + HY, 80 + HZ], 'pustka', [.74, 1.15, .74]);
// oczy - dwie skosne szczeliny
for (const [x, y, s, d] of [[152, 1290, -1, 50], [250, 1288, 1, 36]]) miekka([{ g: 1, p: [[x + s * d, y + d * .75, 420, 3], [x + s * 6, y + 6, 424, 19], [x - s * d * .8, y - d * .55, 428, 3]] }], { mat: 'akcent', krok: 3 });
// --- 2 kociol: brzuch z paleniskiem
os([[0, -400], [150, -385], [275, -300], [350, -170], [378, -10], [368, 150], [318, 280], [225, 370], [0, 400]], [PX, PY + 10, 60], [0, 1, 0]);
const ob = nowaCzesc(), zf = 424; obrecz(262, 40, [PX, PY, zf], null, 'metal', 360, { czesc: ob });
for (let i = 0; i < 8; i++) { const a = (i + .5) / 8 * Math.PI * 2; kula(19, [PX + Math.cos(a) * 262, PY + Math.sin(a) * 262, zf + 36]); }
{ const d = dodaj(new THREE.CylinderGeometry(250, 250, 40, 64), 'szklo'); d.position.set(PX, PY, zf + 6); d.rotation.x = Math.PI / 2; }
// obrecz kotla z nitami
obrecz(300, 24, [PX, PY + 300, 60], [90, 0, 0]); obrecz(352, 20, [PX, PY - 185, 60], [90, 0, 0]);
for (let i = 0; i < 7; i++) { const a = (.12 + i * .127) * Math.PI; kula(14, [PX + Math.cos(a) * 318, PY + 300, 60 + Math.sin(a) * 318]); }
// zar: niski, szeroki ogien z jezorami
const J = [[-168, 70, 20], [-112, 190, 27], [-46, 120, 22], [14, 290, 32], [74, 140, 22], [122, 215, 26], [172, 80, 18]];
miekka([{ g: 1, p: [[PX - 165, PY - 122, zf + 34, 22], [PX - 80, PY - 166, zf + 34, 30], [PX, PY - 180, zf + 34, 34], [PX + 80, PY - 166, zf + 34, 30], [PX + 165, PY - 122, zf + 34, 22]] }, ...J.map(([x, h, r], i) => { const y0 = PY - Math.sqrt(230 * 230 - x * x) + 34, k = i % 2 ? 1 : -1; return { g: 1, p: [[PX + x, y0, zf + 34, r], [PX + x + 9 * k, y0 + h * .34, zf + 34, r], [PX + x - 12 * k, y0 + h * .68, zf + 34, r * .5], [PX + x + 10 * k, y0 + h, zf + 34, 2]] }; })], { mat: 'akcent', kf: 12 });
const kr = nowaCzesc(); for (const x of [-150, -76, 0, 76, 150]) { const h = Math.sqrt(250 * 250 - x * x); pret([PX + x, PY - h, zf + 112], [PX + x, PY + h, zf + 112], 16, 16, 'metal', { czesc: kr }); }
rura([[PX - 236, PY + 62, zf + 70], [PX, PY + 62, zf + 128], [PX + 236, PY + 62, zf + 70]], 14);
// zatrzask pod drzwiczkami
os([[0, 0], [52, 0], [58, 30], [40, 54], [22, 70], [0, 74]], [PX, PY - 268, zf + 24], [0, -1, .1]);
// --- 3 kapa od garbu, z przodu otwarta na kociol
tkanina([[-20, 1370, -60, 170, 120], [-20, 1230, -40, 360, 230], [-5, 1010, -20, 440, 290], [0, 740, 0, 480, 320], [0, 440, 0, 520, 340], [0, 170, 0, 590, 370], [0, 60, 0, 620, 380]], { poziom: true, nu: 2000, nv: 240, faldy: 13, drobne: .22, gl: [10, 96], skret: .02, luz: 1.9, ziarno: 3, strzepy: { n: 17, dl: .36, ostrosc: .85 }, otwor: { u: .25, szer: .155, od: .10, do: .5 }, ksztalt: rozlej(200, 0) });
// --- 4 nogawice: dwa grube slupy tkaniny rozlane po posadzce
tkanina([[-150, 520, 10, 150, 130], [-215, 380, 40, 205, 180], [-275, 190, 60, 215, 200], [-320, 40, 70, 265, 230], [-330, -30, 70, 290, 240]], { poziom: true, nu: 1200, faldy: 8, drobne: .22, gl: [10, 70], ziarno: 14, luz: 1.6, strzepy: { n: 11, dl: .26, ostrosc: .85 }, ksztalt: rozlej(100, -95, .45) });
tkanina([[190, 520, 10, 150, 130], [255, 380, 40, 205, 180], [315, 190, 60, 215, 200], [360, 40, 70, 265, 230], [370, -30, 70, 290, 240]], { poziom: true, nu: 1200, faldy: 8, drobne: .22, gl: [10, 70], ziarno: 19, luz: 1.6, strzepy: { n: 11, dl: .26, ostrosc: .85 }, ksztalt: rozlej(100, 95, .45) });
// --- 5 pelerynka na barkach
tkanina([[0, 1385, -20, 170, 130], [-10, 1290, -10, 370, 230], [-5, 1140, 10, 500, 310], [0, 960, 20, 545, 345], [0, 640, 20, 590, 360]], { poziom: true, nu: 1800, faldy: 11, drobne: .22, gl: [8, 74], luz: 1.7, ziarno: 27, strzepy: { n: 14, dl: .52, ostrosc: .8 }, otwor: { u: .25, szer: .11, od: .04, do: .75 } });
// --- 6 zwoje pod kapturem
tkanina([[90, 1290, 130, 150, 150], [50, 1240, 100, 260, 230], [20, 1165, 80, 350, 300], [5, 1080, 70, 390, 330]], { nu: 1000, faldy: 14, gl: [10, 42], ziarno: 47, skret: .16, luz: 1.5, strzepy: { n: 10, dl: .5, ostrosc: .8 } });
// --- 7 rece: ciezki rekaw -> rura z kolnierzami -> kolo zaworu (z ilustracji autora: kola ZAMIAST dloni)
const zawor = (a, dir, n0, R, obr) => { const d = V(dir).normalize(), A = V(a), W = (t) => A.clone().addScaledVector(d, t).toArray(); // rura
  os([[0, -190], [78, -190], [80, 10], [118, 14], [122, 52], [92, 58], [86, 104], [136, 110], [140, 150], [104, 158], [84, 196], [50, 214], [0, 216]], a, dir);
  const N = V(n0).normalize(), C = V(W(352)); pret(W(190), C.toArray(), 36, 30); // kolo: plaszczyzna o normalnej N
  const q = new THREE.Quaternion().setFromUnitVectors(V([0, 0, 1]), N), g = nowaCzesc(), o = obrecz(R, 27, C.toArray(), null, 'metal', 360, { czesc: g }); o.quaternion.copy(q);
  for (let i = 0; i < 5; i++) { const e = i / 5 * Math.PI * 2 + obr, v = V([Math.cos(e), Math.sin(e), 0]).applyQuaternion(q); pret(C.clone().addScaledVector(v, 20).toArray(), C.clone().addScaledVector(v, R).toArray(), 21, 15, 'metal', { czesc: g }); }
  for (let i = 0; i < 5; i++) { const e = (i + .5) / 5 * Math.PI * 2 + obr, v = V([Math.cos(e), Math.sin(e), 0]).applyQuaternion(q); pret(C.clone().addScaledVector(v, R + 16).toArray(), C.clone().addScaledVector(v, R + 78).toArray(), 20, 2, 'metal', { czesc: g }); }
  os([[0, -20], [52, -20], [52, 26], [34, 34], [34, 66], [20, 78], [0, 80]], C.toArray(), N.toArray()); };
tkanina([[-180, 1190, -20, 110, 110], [-350, 1190, 50, 150, 150], [-520, 1100, 90, 165, 155], [-650, 980, 130, 170, 150], [-745, 860, 155, 190, 155], [-790, 790, 165, 208, 160]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 48], ziarno: 52, opad: 240, strzepy: { n: 12, dl: .40, ostrosc: .8 } });
zawor([-808, 752, 190], [-.34, -.92, .20], [-.30, .22, .92], 178, .35);
tkanina([[180, 1180, -20, 110, 110], [350, 1190, 50, 150, 150], [530, 1120, 90, 165, 155], [675, 1020, 130, 170, 150], [785, 920, 155, 190, 155], [840, 860, 165, 208, 160]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 48], ziarno: 63, opad: 240, strzepy: { n: 12, dl: .40, ostrosc: .8 } });
zawor([868, 800, 190], [.36, -.91, .20], [.34, .22, .92], 170, .9);
// --- 8 rogi: wielki zagiety z prawej, kolec na czole, lewy ulamany
miekka([{ g: 1, p: [[236, 1392, 170, 44], [312, 1432, 200, 46], [388, 1520, 225, 36], [402, 1640, 215, 22], [352, 1760, 205, 2]] }], { mat: 'metal' });
miekka([{ g: 1, p: [[148, 1482, 270, 30], [160, 1540, 280, 27], [160, 1605, 280, 16], [146, 1680, 280, 2]] }], { mat: 'metal' });
miekka([{ g: 1, p: [[30, 1392, 230, 48], [-46, 1432, 215, 42], [-98, 1494, 205, 33], [-112, 1550, 200, 20], [-98, 1612, 200, 2]] }], { mat: 'metal' });
// --- 9 komin na garbie, odchylony w lewo, i rury za barkami
const K = [-300, 1240, -190], Kd = [-.20, 1, -.03];
os([[0, -80], [165, -80], [168, 60], [196, 66], [200, 108], [160, 116], [142, 150], [132, 400], [168, 408], [176, 430], [178, 520], [164, 540], [128, 540], [124, 420], [0, 418]], K, Kd);
for (const t of [205, 330]) { const o = obrecz(t === 205 ? 142 : 137, 13, V(K).addScaledVector(V(Kd).normalize(), t).toArray()); o.quaternion.setFromUnitVectors(V([0, 0, 1]), V(Kd).normalize()); }
rura([[430, 1080, -190], [440, 1330, -200], [500, 1440, -200], [590, 1440, -200], [640, 1340, -200], [640, 1120, -190]], 42); obrecz(48, 15, [436, 1300, -200], [82, 0, 0]); obrecz(48, 15, [642, 1310, -200], [82, 0, 0]);
rura([[-520, 1160, -160], [-600, 1330, -170], [-700, 1350, -170], [-730, 1240, -160], [-660, 1120, -140]], 32); obrecz(38, 13, [-590, 1315, -170], [75, 0, -20]);
// --- 10 manometr na piersi
{ const x = -215, y = 1090, z = 440, R = 74; obrecz(R, 18, [x, y, z]); const d = dodaj(new THREE.CylinderGeometry(R, R, 14, 48), 'szklo'); d.position.set(x, y, z - 6); d.rotation.x = Math.PI / 2; const a = 2.3; pret([x, y, z + 12], [x + Math.cos(a) * R * .74, y + Math.sin(a) * R * .74, z + 12], 8, 4, 'akcent'); kula(11, [x, y, z + 14]); }
