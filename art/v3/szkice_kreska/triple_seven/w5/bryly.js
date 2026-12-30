// PAN 777, wersja 5: ciezka szata z automatem w piersi (trzy bebny 7-7-7, pod nimi palenisko-wyplata), przekrzywiony kapelusz, troje zielonych oczu, lewa (ekranu) dlon wyciagnieta i upuszcza monety, prawa trzyma dzwignie z czerwona kula.
import { THREE, MAT, tkanina, dlon, miekka, toczone, obrecz, kula, pret, dodaj, los, sm, SC } from '/kit/kit.js';
export const KADR = await (await fetch('/fig/kadr.json')).json();
MAT.beben = 7; MAT.rubin = 8; MAT.oko = 9; MAT.podrondo = 10; MAT.znak = 11; MAT.moneta = 12;                   // malowane w maluj_postac.py
const V = (a) => new THREE.Vector3(...a), kr = Math.PI / 180;
const rozlej = (moc, bok) => (p, u, v, F) => { const e = Math.pow(Math.max(0, (v - .70) / .30), 1.7); p.x += Math.cos(u) * moc * e * (.5 + F) + bok * e; p.z += Math.sin(u) * moc * .45 * e; };
export const M = { x: 45, y: 812, kat: -5, sk: 1.12 };                                                 // automat: srodek okna, przechyl
const wokol = (g) => (p, u, v, F) => { g(p, u, v, F); if (p.z <= 0) return; const w = (1 - sm(330, 500, Math.abs(p.x - M.x))) * sm(150, 420, p.y) * (1 - sm(1060, 1290, p.y)); if (w > 0) { const c = Math.max(p.z, 492 + 40 * F); p.z += (c - p.z) * w; } };   // poly plaszcza zawsze przed automatem
// --- 1 szata, 2 wnetrze
tkanina([[30, 1380, -40, 120, 90], [15, 1220, -30, 290, 200], [5, 960, -10, 345, 235], [0, 650, 0, 390, 270], [-5, 330, 0, 470, 325], [-10, 90, 10, 590, 385], [-10, -40, 10, 660, 415]], { poziom: true, nu: 2000, nv: 240, faldy: 13, drobne: .22, gl: [10, 100], skret: .02, luz: 1.9, ziarno: 21, strzepy: { n: 17, dl: .36, ostrosc: .85 }, ksztalt: rozlej(190, 0) });
tkanina([[20, 1180, -40, 170, 100], [10, 800, -20, 250, 130], [0, 420, -10, 340, 220], [-10, 20, 0, 520, 340]], { poziom: true, nu: 1400, faldy: 9, drobne: .22, gl: [8, 60], ziarno: 12, strzepy: { n: 15, dl: .16 }, ksztalt: rozlej(80, 0) });
// --- 3 plaszcz: dwie poly obejmuja automat i zbiegaja sie pod nim
tkanina([[45, 1400, -20, 130, 110], [35, 1300, -10, 320, 220], [30, 1150, 10, 425, 320], [30, 930, 20, 465, 380], [25, 700, 20, 475, 390], [10, 460, 20, 500, 380], [0, 180, 20, 560, 400]], { poziom: true, nu: 2000, nv: 220, faldy: 12, drobne: .22, gl: [8, 74], luz: 1.7, ziarno: 29, strzepy: { n: 14, dl: .42, ostrosc: .8 }, otwor: { u: .245, szer: .150, od: .02, do: .96, zamk: 1 }, ksztalt: wokol(() => {}) });
// --- 4 kaptur pod kapeluszem, 5 pustka twarzy, 6 zwoje kolnierza
tkanina([[50, 1640, 20, 130, 120], [50, 1560, 35, 176, 165], [50, 1450, 45, 200, 185], [45, 1350, 40, 240, 210], [35, 1230, 30, 300, 245]], { poziom: true, nu: 1200, faldy: 9, drobne: .22, gl: [6, 44], luz: 1.5, ziarno: 38, strzepy: { n: 12, dl: .3, ostrosc: .8 }, otwor: { u: .235, szer: .15, od: -.5, do: .4 } });
kula(182, [62, 1440, 60], 'pustka', [1, 1.12, .95]);
tkanina([[70, 1385, 60, 165, 140], [55, 1348, 50, 262, 215], [42, 1265, 60, 342, 290], [36, 1120, 90, 385, 340]], { poziom: true, nu: 1200, faldy: 11, gl: [10, 42], ziarno: 47, skret: .10, luz: 1.5, strzepy: { n: 11, dl: .5, ostrosc: .8 }, ksztalt: (p, u, v) => { const e = Math.max(0, Math.sin(u)) ** 2.5 * (1 - v) ** .7; p.y -= 105 * e; p.z += 40 * e; if (Math.cos(u) < 0) p.y += 46 * Math.cos(u) ** 2 * (1 - v); } });
// --- KAPELUSZ (grupa przechylona): glowka z zalamaniem, wstazka, szerokie rondo z zadartym lewym brzegiem
const KAP = new THREE.Group(); KAP.position.set(58, 1560, 60); KAP.rotation.z = -13 * kr; const doK = (m) => { KAP.add(m); return m; };
doK(tkanina([[0, 244, 0, 4, 4], [0, 238, 0, 118, 88], [0, 196, 0, 146, 114], [0, 100, 0, 158, 126], [0, -10, 0, 176, 140]], { poziom: true, nu: 900, faldy: 6, drobne: .2, gl: [4, 16], ziarno: 61, strzepy: null, ksztalt: (p) => { const w = sm(110, 236, p.y); p.y += w * (30 * Math.exp(-(((p.x + 92) / 46) ** 2)) - 46 * Math.exp(-(((p.x - 24) / 50) ** 2)) + 14 * Math.exp(-(((p.x - 105) / 30) ** 2))); const b = Math.exp(-(((p.y - 170) / 60) ** 2)); p.x *= 1 - .07 * b; } }));
doK(tkanina([[0, 74, 0, 172, 140], [0, 36, 0, 181, 147], [0, 0, 0, 189, 152]], { poziom: true, nu: 700, nv: 30, faldy: 5, drobne: .1, gl: [3, 5], ziarno: 64, strzepy: null, mat: 'dodatek' }));
const brzeg = (a) => { const c = Math.cos(a), w = a / (2 * Math.PI) * 26, i = Math.floor(w), f = w - i, n = los(i % 26, 7) * (1 - f) + los((i + 1) % 26, 7) * f; return (350 + (c < 0 ? 34 * c * c : 6)) * (1 - .055 * n); };
const rondo = (a, q) => { const c = Math.cos(a), s = Math.sin(a), r = 120 + (brzeg(a) - 120) * q; return [c * r, 120 * q ** 2.4 * Math.max(0, -c) ** 2.6 - 34 * q * q * Math.max(0, c) ** 2 * (1 - 1.5 * Math.max(0, q - .8)) - 30 * q * Math.max(0, s), s * r * .74]; };
const siatka = (nu, nv, f, mat, o) => { const P = [], D = [], I = []; for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) { P.push(...f(i / nu, j / nv)); D.push(i / nu * 420, j / nv * 300, .5); } for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const a = i * (nv + 1) + j, b = a + nv + 1; I.push(a, b, a + 1, b, b + 1, a + 1); } const G = new THREE.BufferGeometry(); G.setAttribute('position', new THREE.BufferAttribute(new Float32Array(P), 3)); G.setAttribute('dane', new THREE.BufferAttribute(new Float32Array(D), 3)); G.setIndex(I); G.computeVertexNormals(); return dodaj(G, mat, o); };
doK(siatka(500, 60, (u, v) => { const a = u * 2 * Math.PI, q = v < .5 ? v * 2 : 2 - v * 2, p = rondo(a, q); p[1] += (v < .5 ? 1 : -1) * 13 * Math.sqrt(Math.max(0, 1 - q ** 6)); return p; }, 'szata'));
doK(siatka(300, 8, (u, v) => { const a = (12 + 156 * u) * kr, p = rondo(a, .97), g = Math.sin(Math.PI * u) ** .7; return [p[0], p[1] - 10 - 19 * g * v, p[2]]; }, 'podrondo'));
KAP.updateMatrixWorld(); SC.add(KAP);
// --- OCZY: troje pionowych migdalow, opadaja rownolegle do ronda
for (const [x, y, s] of [[-32, 1468, 1], [60, 1448, 1.08], [148, 1424, .96]]) miekka([{ g: 1, p: [[x - 3, y + 42 * s, 232, 2], [x + 2, y + 6, 240, 15 * s], [x - 1, y - 14 * s, 240, 12 * s], [x + 2, y - 48 * s, 232, 2]] }], { mat: 'oko', krok: 2.5 });
// --- AUTOMAT (grupa przechylona)
const AU = new THREE.Group(); AU.position.set(M.x, M.y, 0); AU.rotation.z = M.kat * kr; const doA = (m) => { AU.add(m); return m; };
const pudlo = (w, h, d, p, mat, o = {}) => { const m = dodaj(new THREE.BoxGeometry(w, h, d, 8, 8, 2), mat, o); m.position.set(...p); return doA(m); };
pudlo(530, 500, 300, [-10, 30, 60], 'metal');
const RB = 218, ZB = 150;                                                                   // bebny: promien, z osi
AU.scale.setScalar(M.sk); const naB = (x, s, h, g) => { const a = s / RB, z = (RB + h) * Math.cos(a), c = Math.cos(g.o), q = Math.sin(g.o); return [g.x + x * c + (z - RB) * q, (RB + h) * Math.sin(a), ZB + g.dz - x * q + z * c]; };
const S7 = [[-60, 88], [-44, 78], [28, 80], [62, 90], [62, 50], [36, 8], [16, -40], [10, -92], [-42, -92], [-34, -44], [-10, 4], [14, 38], [-28, 36], [-44, 12], [-60, 12]];
[[-157, -9], [0, 0], [157, 9]].forEach(([x, o], i) => { const g = { x, o: o * kr, dz: i === 1 ? 14 : 0 };
  siatka(10, 60, (u, v) => naB((u - .5) * 142, (v - .5) * 2 * 1.35 * RB, 0, g), 'beben', { czesc: 70 + i }).removeFromParent(); doA(siatka(10, 60, (u, v) => naB((u - .5) * 142, (v - .5) * 2 * 1.35 * RB, 0, g), 'beben', { czesc: 70 + i }));
  const P = []; S7.forEach((a, k) => { const b = S7[(k + 1) % S7.length]; for (let t = 0; t < 1; t += .125) P.push(new THREE.Vector2(a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)); }); const T = THREE.ShapeUtils.triangulateShape(P, []), W = []; for (const p of P) W.push(...naB(p.x, p.y * 1.06, 44, g)); const G = new THREE.BufferGeometry(); G.setAttribute('position', new THREE.BufferAttribute(new Float32Array(W), 3)); G.setIndex(T.flat()); G.computeVertexNormals(); doA(dodaj(G, 'akcent', { czesc: 80 + i }));
  for (const s of [178, -178]) doA(siatka(6, 6, (u, v) => naB((u - .5) * 84, s + (v - .5) * 46, 4, g), 'znak', { czesc: 90 + i })); });
const luk = (y, w, ug, z, r, mat, tip) => doA(miekka([{ g: 1, p: [[-w - 34, y + tip, z - 110, 4], [-w, y + tip * .25, z - 60, r * .95], [-w * .5, y + ug * .75, z, r], [0, y + ug, z + 14, r], [w * .5, y + ug * .75, z, r], [w, y + tip * .25, z - 60, r * .95], [w + 34, y + tip, z - 110, 4]] }], { mat, krok: 3.5 }));
for (const [x, d] of [[-79, 6], [79, 6]]) doA(pret([x, -200, 385 + d], [x, 200, 385 + d], 13, 13, 'metal'));
for (const s of [-1, 1]) { doA(miekka([{ g: 1, p: [[s * 238, -214, 350, 25], [s * 252, 0, 356, 25], [s * 238, 214, 350, 25]] }], { mat: 'dodatek', krok: 3.5 })); }
luk(208, 268, 20, 392, 36, 'dodatek', 62); luk(262, 214, 18, 330, 26, 'metal', 6); luk(-208, 205, -20, 396, 36, 'dodatek', 10);
for (const [x, y] of [[-205, 216], [205, 216], [-176, -222], [176, -222]]) doA(kula(14, [x, y, 418], 'metal'));
// palenisko-wyplata: owalna paszcza w dolnej plycie, zeby z gory, zar, wystajaca warga
doA(miekka([{ g: 1, p: [[-190, -262, 330, 40], [-150, -340, 340, 52], [0, -376, 352, 56], [150, -340, 340, 52], [190, -262, 330, 40]] }], { mat: 'metal', krok: 4 }));
doA(kula(100, [0, -292, 330], 'pustka', [1.42, .72, .5]));
doA(miekka([{ g: 1, p: [[-92, -318, 392, 14], [-46, -326, 396, 26], [0, -328, 398, 32], [46, -326, 396, 26], [92, -318, 392, 14]] }, ...[[-74, 62, 13], [-30, 74, 16], [14, 100, 19], [62, 70, 14]].map(([x, h, r], i) => ({ g: 1, p: [[x, -332, 394, r], [x + (i % 2 ? 7 : -7), -332 + h * .55, 394, r * .8], [x + (i % 2 ? -5 : 6), -332 + h, 394, 2]] }))], { mat: 'akcent', krok: 3, kf: 10 }));
for (const [x, h] of [[-104, 36], [-52, 26], [44, 24], [98, 34]]) doA(pret([x, -226, 412], [x + 4, -232 - h, 412], 21, 2, 'metal'));
SC.add(AU);
// --- LEWA (ekranu) reka: ciezki rekaw w bok, dlon wyciagnieta z opadajacymi palcami
tkanina([[-60, 1220, -30, 90, 90], [-200, 1232, 40, 132, 132], [-370, 1140, 90, 148, 136], [-520, 1010, 130, 152, 130], [-640, 890, 160, 164, 138], [-700, 822, 172, 182, 142]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 46], ziarno: 52, opad: 240, strzepy: { n: 12, dl: .42, ostrosc: .8 } });
dlon({ nadg: [-800, 742, 235], przod: [-.62, -.70, .30], grzbiet: [-.66, .62, .55], kciuk: -1, skala: 1.12, gr: 17, ramie: [[-540, 1010, 130, 60], [-660, 890, 175, 52], [-745, 800, 212, 40]], palce: [[285, [8, 34, 34], 26], [340, [2, 32, 36], 9], [325, [8, 34, 36], -9], [262, [20, 38, 36], -27]], kc: [222, [16, 30], 52] });
// monety wypadajace spod dloni
const moneta = (p, r, e) => { const g = new THREE.Group(), o = { czesc: 61 }; const a = (m, y) => { m.position.y = y; g.add(m); return m; }; a(dodaj(new THREE.CylinderGeometry(r, r, 20, 72), 'moneta', o), 0); for (const k of [-1, 1]) { a(dodaj(new THREE.TorusGeometry(r - 7, 7, 12, 72), 'moneta', o), k * 9).rotation.x = Math.PI / 2; a(dodaj(new THREE.CylinderGeometry(r * .42, r * .42, 8, 4), 'moneta', { czesc: 62 }), k * 11); } g.position.set(...p); g.rotation.set(...e.map((q) => q * kr)); SC.add(g); return g; };
moneta([-812, 258, 250], 52, [52, 0, 26]); moneta([-925, 172, 250], 50, [30, 0, -30]); moneta([-806, 62, 250], 54, [58, 0, -14]);
// --- PRAWA reka: rekaw do lokcia, przedramie w gore, piesc na dzwigni
tkanina([[100, 1210, -30, 90, 90], [250, 1222, 40, 130, 130], [420, 1118, 90, 144, 134], [570, 985, 130, 148, 128], [690, 880, 156, 144, 120], [775, 862, 170, 122, 106], [828, 905, 180, 104, 94]], { nu: 1000, faldy: 8, drobne: .24, gl: [8, 34], ziarno: 63, opad: 90, strzepy: { n: 7, dl: .12, ostrosc: .8 } });
tkanina([[640, 960, 120, 90, 90], [660, 880, 130, 152, 118], [675, 750, 130, 178, 120], [688, 580, 120, 188, 116], [702, 360, 105, 200, 110]], { poziom: true, nu: 1300, faldy: 9, drobne: .22, gl: [10, 60], ziarno: 58, luz: 1.6, strzepy: { n: 9, dl: .66, ostrosc: .8 } });
{ const w = 7 * kr, T = V([Math.sin(w), Math.cos(w), 0]), sk = 1.22, R0 = V([835, 1165, 300]);                         // T = os dzwigni, R0 = punkt chwytu na osi
  const f0 = V([-.5, 0, .87]), f = f0.addScaledVector(T, -f0.dot(T)).normalize(), d = new THREE.Vector3().crossVectors(T, f), n = R0.clone().addScaledVector(f, -140 * sk).addScaledVector(d, 58 * sk);
  const pal = (L, e) => [L, [35 + e, 75, 70], 0];
  dlon({ nadg: n.toArray(), przod: f.toArray(), grzbiet: d.toArray(), kciuk: 1, skala: sk, gr: 18, ramie: [[735, 835, 150, 54], [838, 925, 190, 47], [n.x - 52, n.y - 112, n.z - 4, 34]], palce: [pal(222, 0), pal(236, -2), pal(230, 0), pal(208, 4)], kc: [135, [34, 72], 8] });
  const P = (t) => R0.clone().addScaledVector(T, t).toArray(), rot = [0, 0, -7];
  pret(P(-196), P(365), 27, 21); toczone([[0, -30], [30, -28], [38, -8], [36, 14], [26, 26]], P(-196), rot);
  toczone([[24, -52], [40, -44], [42, -26], [30, -18], [30, -2], [52, 8], [56, 28], [40, 40], [0, 42]], P(365), rot);
  kula(104, P(492), 'rubin', null, { czesc: 60 }); }
