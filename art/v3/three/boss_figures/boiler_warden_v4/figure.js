// Dozorca kotłowni v4 – widmo z ilustracji autora (boss_splash_boiler_warden). Punkty mierzone na wycinku ilustracji (420,20)–(1360,860) ×1,6; 116 px = 1 jednostka.
// build(taśma, klatka) składa figurę z POZY (ruch.js). Im niżej i dalej od barków, tym starszą pozę czyta ciało (lag) – stąd opóźnienie materii.
import { make, M, at, lerp } from './parts.js';
import { pose, tape, TAPES, REST, POSE, LAMP_OFF, WHEEL_OFF, MACH_OFF, CRADLE_OFF } from './ruch.js'; export { TAPES, REST, POSE, pose };
const TAU = 6.28319, U = 1 / 116, fract = (x) => x - Math.floor(x), S = Math.sin, C = Math.cos;
/** ugięcie widma w chwili t; solid – metal: jedzie z ciałem, nie faluje */
const mkbend = (name, t) => { const q = pose(name, t), LAG = tape(name)?.lag ?? 0, blow = Math.max(0, Math.min(1.3, q.trail / 1.25)), past = (d) => LAG ? pose(name, t - LAG * d) : q;
  return (x, y, solid = 0) => { const d = Math.max(0, 6 - y) / 6, up = Math.max(0, y - 6) / 5, g = past(d + .12 * up);
    let X = x - g.trail * d * d * 1.1 + g.lean * (up * up * .7 + up * .5) + g.dx, Y = y + g.lift + blow * .3 * d * d * d * Math.max(0, 1.5 - x) * .5;
    if (!solid) { X += g.amp * (q.live ? 1 : .8) * (.15 + d) * S(y * .95 + q.ph + x * .25);
      X += q.burst * (.42 * S(y * 1.9 + 1 + x * .5) * (1 - .8 * Math.min(1, up)) + x * .09); const k = Math.max(0, q.dis - y / 11); Y += k * .75 + k * k * 1.1 * Math.max(.2, 1 - y / 12); X += k * (.75 * S(y * 1.3 + k * 5 + x * 1.7) - .7 * k); }
    return [X, Y]; }; };
const raw = (px, py) => [(px - 752) * U, (1340 - py) * U];
const turn = (c, a) => (p) => { const x = p[0] - c[0], y = p[1] - c[1]; return [c[0] + x * C(a) - y * S(a), c[1] + x * S(a) + y * C(a), ...p.slice(2)]; };
const G_FALL = .28;                                                                       // jednostki / klatka²
/** latarnia: [x haka, y haka, kąt]; w śmierci po LAMP_OFF spada, staje na szpicu i przewraca się w lewo */
export function lampAt(name, t) {
  const held = (u) => { const q = pose(name, u), b = mkbend(name, u), h = turn(b(...raw(960, 500)), q.armR)(b(...raw(1236, 380), 1)); return [h[0], h[1], .115 + q.lamp + q.lean * .05]; };
  if (name !== 'die' || t <= LAMP_OFF) return held(t);
  const h = held(LAMP_OFF), need = (a) => Math.max(...[[5.99, .17], [5.36, .46], [5.08, 1.02], [4.5, 1.34], [2.42, 1.31], [1.9, 1.1]].map(([y, w]) => y * C(a) + w * Math.abs(S(a)))), T = Math.sqrt(2 * (h[1] - need(h[2])) / G_FALL), s = t - LAMP_OFF, bx = h[0] + 5.99 * S(h[2]);
  if (s < T) return [h[0], h[1] - G_FALL * s * s / 2, h[2]];
  const e = s - T, e1 = 5.2, a = e < e1 ? h[2] + (1.52 - h[2]) * (e / e1) ** 2.3 : 1.52 - .16 * Math.max(0, S((e - e1) / 2.6 * 3.1416)) * (e - e1 < 2.6 ? 1 : 0), hop = e < 2 ? .22 * S(e / 2 * 3.1416) : 0;
  return [bx - 5.99 * S(a) - .35 * Math.min(1, e / 7), need(a) + hop, a]; }
export const landing = () => { const h = lampAt('die', LAMP_OFF); let t = LAMP_OFF; while (lampAt('die', t)[2] === h[2] && t < 40) t += .05; return t; };
/** miejsce na latarni (0 = hak, y w dół osi) */
const along = ([hx, hy, a], x, y) => [hx + x * C(a) + y * S(a), hy + x * S(a) - y * C(a)];
/** szkło latarni w każdej klatce taśmy: px taśmy od stóp i obrót (rad, jak w Godocie) – do punktów efektów w grze */
export const glass = (name) => Array.from({ length: tape(name).frames }, (_, i) => { const l = lampAt(name, i), p = along(l, 0, 3.3); return [Math.round(p[0] * 32), Math.round(-p[1] * 32), +(-l[2]).toFixed(3)]; });
/** maszyneria w śmierci: po MACH_OFF spada w całości, siada na posadzce i przechyla się na bok; [wysokość środka, kąt] */
const MACH_LOW = [[-182, 133], [-150, 118], [-40, 112], [60, 60], [170, 60], [152, -290], [-105, -10]].map(([x, y]) => [x * U, -y * U]);
const machAt = (h0, t) => { const need = (a) => Math.max(...MACH_LOW.map(([x, y]) => -(x * S(a) + y * C(a)))), s = t - MACH_OFF, T = Math.sqrt(2 * Math.max(.1, h0 - need(0)) / G_FALL), e = s - T;
  if (e < 0) return [h0 - G_FALL * s * s / 2, 0]; const a = -.95 * Math.min(1, e / 5) ** 2 + .10 * (e > 5 && e < 7.5 ? S((e - 5) / 2.5 * 3.1416) : 0); return [need(a) + (e < 2 ? .16 * S(e / 2 * 3.1416) : 0), a]; };
export function build(name, i) {
  const q = pose(name, i), G = make(), { ribbon, bone, ringp, poly, ball, lathe, hoop } = G; G.tear = q.tear; G.q = q; G.solid = []; const solid = (kind, f) => { const a = G.L.length; f(); G.solid.push([kind, a, G.L.length]); };   // solid: części lite, reszta to dym (dym.py)
  const blow = Math.max(0, Math.min(1.3, q.trail / 1.25)), bend = mkbend(name, i);
  const P = (px, py, z = 0) => [...bend(...raw(px, py)), z], PS = (px, py, z = 0) => [...bend(...raw(px, py), 1), z];
  const R = (z, ...r) => r.map(([x, y, l, w = l, dz = 0]) => [...P(x, y, z + dz), l, w]);
  const thin = ([x, y, w]) => [x, y, Math.max(.008, w * .62)];
  const wv = (k, a = 1) => (u, v) => { const s = (S(u * 5.2 - q.ph + k) + q.live * .45 * S(u * 9 - q.ph * 2 + k * 2.3)) * q.amp * a * u * u * 2.2, b = q.burst * u * (.55 * S(k * 2.4 + 1) + .35 * v); return [s + b, s * .3 + q.burst * u * .25 * S(k * 4.1), .06 * S(u * 7 + k - q.ph)]; };

  // --- MASZYNERIA NA PLECACH: koło zaworu, manometr na kominku, manometr boczny, kocioł, rury (za barkiem)
  const MC = PS(600, 330), TM0 = turn(MC, q.mach), TM = (p) => { const o = TM0(p); o[0] = MC[0] + (o[0] - MC[0]) * q.spread; o[1] = MC[1] + (o[1] - MC[1]) * q.spread; if (name === 'die' && i > MACH_OFF) { const F0 = PS0(600, 330), [h, a] = machAt(F0[1], i), x = o[0] - MC[0], y = o[1] - MC[1]; o[0] = F0[0] - .06 * (i - MACH_OFF) + x * C(a) - y * S(a); o[1] = h + x * S(a) + y * C(a); } return o; };
  const PS0 = (px, py) => mkbend(name, MACH_OFF)(...raw(px, py), 1);
  const mp = (x, y, z = -1.6) => TM(PS(x, y, z)), mb = (m, z, r, ...pts) => bone(m, pts.map(([x, y, k = 1]) => [...mp(x, y, z), r * k]), { knuckle: .28, tear: -1 });
  const wheelAt = () => { if (name !== 'die' || i <= WHEEL_OFF) return mp(478, 232, -1.9);          // w śmierci spada, odbija się i toczy w lewo
    const g = build.wheel0 ??= build('die', WHEEL_OFF).wheel, s = i - WHEEL_OFF, R0 = 1.06, H0 = g[1] - R0, T = Math.sqrt(2 * H0 / G_FALL), e = s - T, x = g[0] - .10 * s - (e > 0 ? 1.1 * (1 - Math.exp(-e / 3)) : 0); q.wheel = q.wheel + (g[0] - x) / 1.0; return [x, e < 0 ? g[1] - G_FALL * s * s / 2 : R0 + (e < 3.6 ? .75 * 4 * (e / 3.6) * (1 - e / 3.6) : 0), e > 0 ? 1.6 : -1.9]; };
  const m0 = G.L.length; G.keep(1); { const c = wheelAt(); G.wheel = c; const w = (a, r) => [c[0] + C(a + q.wheel) * r, c[1] + S(a + q.wheel) * r]; const el = Array.from({ length: 25 }, (_, k) => [...w(k / 24 * TAU, .93), c[2], .115 * (k % 3 ? .92 : 1.2)]); bone(M.steel, el, { nu: 144, tear: -1 });                      // wieniec z guzami
    [1.5708, 3.665, 5.76].forEach((a) => bone(M.steel, [[...w(a, .06), c[2] + .05, .085], [...w(a, .30), c[2] + .05, .10], [...w(a, .36), c[2] + .05, .14], [...w(a, .50), c[2] + .05, .075], [...w(a, .90), c[2] + .02, .095]], { tear: -1 })); ball(M.silver, [c[0], c[1], c[2] + .1], [.19, .19, .14]);
    [.4, 1.5708, 2.7, 3.9, 5.2].forEach((a) => ball(M.silver, [...w(a, .95), c[2] + .12], [.10, .10, .10])); }
  mb(M.steel, -2.0, .16, [470, 330], [455, 372], [490, 400], [560, 410]); mb(M.steel, -1.95, .11, [585, 235], [600, 205], [625, 198], [650, 215]);
  { const xf = (x, y) => { const p = mp(705 + x * 116, 215 + y * 116); return [p[0], p[1]]; };                                                             // kociołek z kołnierzami i kominkiem manometru
    lathe(M.steel, [[-.62, .16], [-.52, .18], [-.50, .30], [-.42, .52], [-.40, .56], [-.27, .56], [-.25, .47], [.12, .47], [.14, .55], [.26, .55], [.28, .47], [.9, .47]], xf, -1.9, { look: .16 });
    [-.42, -.14, .14, .42].forEach((x) => { [-.335, .2].forEach((y) => ball(M.silver, [...xf(x, y + .07), -1.36], [.05, .05, .05])); }); }
  ball(M.dark, mp(610, 300, -2.3), [.95, .62, .3]); ball(M.dark, mp(560, 370, -2.3), [.75, .5, .3]);
  const gauge = (x, y, r, z, m) => { const c = mp(x, y, z); ringp(M.steel, c, r, r * .70, { th: .10, bev: .045, tear: -1 }); ringp(M.silver, [c[0], c[1], z + .05], r * .76, r * .66, { th: .08, bev: .01, tear: -1 }); ringp(M.dial, [c[0], c[1], z - .04], r * .70, 0, { th: .02, bev: 0, tear: -1 });
    if (r > .5) for (let k = 0; k < 5; k++) { const a = 3.9 - k * 1.16; bone(M.ink ?? M.dark, [[c[0] + C(a) * r * .50, c[1] + S(a) * r * .50, z + .06, .035], [c[0] + C(a) * r * .62, c[1] + S(a) * r * .62, z + .06, .035]], { tear: -1 }); }
    const a = 3.9 - q.needle * m * 3.2, big = r > .5 ? 1 : .8; bone(M.void, [[c[0] - C(a) * r * .22, c[1] - S(a) * r * .22, z + .10, .036 * big], [c[0] + C(a) * r * .60, c[1] + S(a) * r * .60, z + .10, .022 * big]], { tear: -1, nu: 16 }); ball(M.dark, [c[0], c[1], z + .12], [.075 * big, .075 * big, .05]); };
  mb(M.steel, -1.75, .15, [735, 175], [742, 150], [748, 140]); gauge(752, 96, .57, -1.7, 1); gauge(537, 296, .43, -1.35, .7);
  mb(M.steel, -1.6, .085, [580, 290], [610, 280], [650, 300]);
  { const r = (x, y, R0, t) => { const c = mp(x, y); bone(M.steel, Array.from({ length: 17 }, (_, k) => [c[0] + C(k / 16 * TAU) * R0, c[1] + S(k / 16 * TAU) * R0, -1.7, t]), { nu: 60, tear: -1 }); }; r(622, 222, .27, .085); r(450, 408, .30, .09); r(418, 446, .17, .075); }
  G.keep(0); G.solid.push(['tyl', m0, G.L.length]);

  // --- WNĘTRZE: pustka zamiast ciała
  ribbon(M.void, R(-1.1, [860, 440, .7], [850, 600, 1.05], [820, 740, .95], [770, 900, 1.3], [720, 1060, 1.15], [670, 1200, .6]), { bulge: .1, fold: .05, folds: 4, seed: 3, tear: .9, wave: wv(0, .8) });
  // --- OGON: tylne płaty rwą się na smugi, odpływają w lewo
  [[[770, 760], [620, 890], [450, 985], [285, 960], .55, 11], [[770, 790], [610, 1000], [455, 1130], [300, 1215], .62, 12], [[800, 800], [700, 1030], [595, 1190], [500, 1290], .66, 13], [[850, 800], [830, 1040], [790, 1200], [715, 1315], .66, 14], [[900, 790], [940, 1010], [935, 1170], [880, 1300], .62, 15], [[930, 750], [1010, 900], [1055, 1040], [1030, 1190], .52, 16]].forEach(([a, b, c, d, w, s], k) =>
    ribbon(k % 2 ? M.back : M.cloth, R(-.95 + k * .03, [...a, w * .7], [...b, w * 1.1], [...c, w * .85], [...d, w * .15]), { bulge: .18, fold: .12, folds: 3, seed: s, tear: 1.15, wave: wv(k, 1.3) }));
  ribbon(M.cloth, R(-1.2, [600, 860, .16], [500, 905, .17], [400, 900, .14], [270, 872, .13], [165, 905, .11], [118, 965, .08], [122, 1040, .01]), { bulge: .1, fold: .02, folds: 1, seed: 40, tear: .3, wave: wv(2, .8), nv: 14 });      // długi, zawinięty ogon z ilustracji
  // --- LEWA RĘKA (ku nam): rękaw jak skrzydło, zwisający cień, sucha dłoń
  const SL = P(600, 440), TL = turn(SL, q.armL), l = (z, ...r) => R(z, ...r).map(TL);
  [[[560, 500], [500, 640], [455, 740], [385, 830], .72, 21], [[480, 510], [420, 620], [395, 720], [360, 800], .46, 22], [[620, 540], [590, 680], [520, 790], [470, 860], .55, 23], [[400, 520], [350, 600], [330, 660], [300, 700], .30, 24]].forEach(([a, b, c, d, w, s], k) =>
    ribbon(k % 2 ? M.cloth : M.back, l(-.6 + k * .06, [...a, w * .8], [...b, w], [...c, w * .75], [...d, w * .2]), { bulge: .2, fold: .12, folds: 3, seed: s, tear: 1.05, wave: wv(k + 1, 1.2) }));
  bone(M.bone, [[400, 555, .24], [320, 580, .19], [255, 595, .16], [205, 605, .19], [165, 625, .22], [140, 640, .13]].map(([x, y, r]) => [...TL(P(x, y, -.05)), r]), { knuckle: .18, seed: 1, tear: -1 });
  [[[150, 615], [120, 634], [82, 648], [56, 668], [42, 700]], [[152, 640], [118, 680], [94, 725], [94, 768], [117, 815]], [[178, 648], [168, 690], [165, 730], [180, 768], [206, 803]], [[205, 632], [228, 668], [240, 695], [248, 720], [246, 748]]].forEach((f, k) => { const c0 = P(...f[0]);
    bone(M.bone, f.map((p, j) => TL(turn(c0, (q.curl + q.live * .06 * S(q.ph + k * .8)) * j * .5)([...P(p[0], p[1], .06 + k * .06), [.135, .115, .10, .078, .014][j]]))), { knuckle: .38, seed: k + 2, tear: -1 }); });
  ribbon(M.cloth, l(.15, [660, 440, .50], [560, 500, .62], [460, 535, .56], [375, 545, .46], [318, 560, .36]), { bulge: .45, fold: .13, folds: 2.5, seed: 5, tear: .55, wave: wv(2, .2) });
  ribbon(M.cape, l(.34, [520, 478, .30], [420, 474, .28], [335, 466, .22], [275, 472, .16], [238, 498, .10], [224, 545, .015]), { bulge: .22, fold: .07, folds: 1.5, seed: 6, tear: .22 });                 // zadarty szpon mankietu
  ribbon(M.cape, l(.40, [345, 492, .10], [410, 520, .16], [455, 590, .17], [470, 660, .13], [452, 735, .02]), { bulge: .16, fold: .04, folds: 1, seed: 26, tear: .8, wave: wv(5, .5) });   // jasny brzeg mankietu, opada łukiem
  [[[470, 560], [505, 660], [480, 760], .20], [[540, 560], [570, 660], [545, 780], .22], [[610, 560], [640, 650], [612, 750], .20], [[425, 600], [440, 680], [405, 770], .15]].forEach(([a, b, c, w], k) => ribbon(k % 2 ? M.cloth : M.back, l(.18 + k * .02, [...a, w * .8], [...b, w * 1.4], [...c, w * .3]), { bulge: .14, fold: .05, folds: 1.5, seed: 60 + k, tear: .95, wave: wv(k, .8), nu: 50, nv: 16 }));

  // --- PRAWA RĘKA: rękaw uniesiony, garść zaciśnięta na pałąku, z którego zwisa latarnia
  const SR = P(960, 500), TR = turn(SR, q.armR), r_ = (z, ...r) => R(z, ...r).map(TR), H = (x, y, z) => TR(PS(x, y, z));
  bone(M.steel, [[930, 478], [990, 470], [1045, 445], [1088, 405], [1110, 350], [1122, 305], [1150, 278], [1190, 285], [1218, 312], [1228, 350], [1236, 378]].map(([x, y], k) => [...H(x, y, -.7 + k * .1), .135 - k * .004]), { knuckle: .30, seed: 8, tear: -1, nu: 130 });
  [[[960, 520], [980, 640], [990, 730], [965, 830], .42, 31], [[1050, 500], [1040, 610], [1020, 720], [1010, 800], .40, 32], [[1130, 450], [1120, 540], [1090, 620], [1062, 700], .26, 33]].forEach(([a, b, c, d, w, s], k) =>
    ribbon(k % 2 ? M.cloth : M.back, r_(-.5 + k * .05, [...a, w * .8], [...b, w], [...c, w * .75], [...d, w * .15]), { bulge: .2, fold: .11, folds: 3, seed: s, tear: 1.0, wave: wv(k + 3, 1.1) }));
  ribbon(M.cloth, r_(.0, [930, 520, .44], [1010, 530, .52], [1080, 495, .44], [1135, 435, .34], [1172, 385, .24]), { bulge: .4, fold: .11, folds: 2.5, seed: 7, tear: .5, wave: wv(4, .2) });
  ribbon(M.cape, r_(.42, [985, 482, .12], [1060, 462, .14], [1120, 408, .12], [1160, 362, .07]), { bulge: .14, fold: .03, folds: 1, seed: 27, tear: .6 });

  // --- SPÓDNICA: poły rozchylone od węzła, jasne brzegi fałd jak na ilustracji
  ribbon(M.cloth, R(-.1, [770, 735, .34], [650, 835, .62], [530, 945, .62], [390, 1045, .46], [270, 1090, .10]), { bulge: .34, fold: .14, folds: 3, seed: 8, tear: 1.06, wave: wv(1) });
  ribbon(M.back, R(.02, [790, 740, .36], [690, 890, .72], [580, 1060, .74], [460, 1190, .54], [345, 1265, .12]), { bulge: .32, fold: .16, folds: 3, seed: 9, tear: 1.06, wave: wv(2) });
  ribbon(M.cloth, R(.14, [815, 725, .40], [825, 880, .80], [775, 1070, .88], [680, 1220, .64], [590, 1325, .14]), { bulge: .42, fold: .18, folds: 3.5, seed: 10, tear: 1.06, wave: wv(3) });
  ribbon(M.back, R(.05, [880, 740, .40], [945, 880, .68], [980, 1040, .68], [960, 1190, .50], [900, 1310, .12]), { bulge: .32, fold: .14, folds: 3, seed: 17, tear: 1.06, wave: wv(4) });
  [[.55, [765, 745, .05], [715, 830, .13], [680, 900, .13], [600, 925, .09], [560, 905, .01]], [.45, [700, 770, .04], [600, 830, .10], [490, 885, .09], [400, 915, .01]], [.62, [862, 960, .03], [905, 1010, .10], [915, 1075, .12], [885, 1140, .11], [825, 1172, .02]], [.4, [560, 985, .03], [480, 1010, .08], [425, 1080, .09], [380, 1140, .01]], [.45, [905, 770, .05], [950, 830, .10], [1000, 800, .08], [1015, 735, .01]]].forEach(([z, ...p], k) => ribbon(M.mist, R(z, ...p.map(thin)), { bulge: .03, fold: .01, folds: 1, seed: 70 + k, tear: 1.25, wave: wv(k + 1, .7), nu: 60, nv: 10 }));
  // --- wąskie pasma cienia na wierzchu sukni: rwą się na końcach
  [[[740, 770], [640, 890], [520, 1000], [395, 1075], .24], [[770, 790], [690, 940], [590, 1080], [455, 1235], .19], [[800, 770], [775, 930], [700, 1100], [560, 1290], .27], [[830, 780], [850, 960], [800, 1130], [700, 1300], .18], [[860, 770], [905, 930], [905, 1100], [830, 1290], .28], [[890, 780], [965, 920], [1005, 1080], [975, 1240], .16], [[910, 760], [1010, 860], [1070, 990], [1085, 1120], .22], [[720, 780], [600, 860], [470, 930], [345, 985], .14]].forEach(([a, b, c, d, w], k) =>
    ribbon([M.back, M.cloth, M.cape][k % 3 === 2 && k > 4 ? 2 : k % 2], R(.52 + .02 * k, [...a, w * .4], [...b, w * 1.1], [...c, w * 1.3], [...d, w * .25]), { bulge: .04, fold: .10, folds: 2.6, seed: 100 + k, tear: 1.3, wave: wv(k, 1.1), nv: 26 }));
  // --- smugi odrywające się od dołu
  const wisp = ([x, y, a, len, c, w], k) => { let p = P(x, y), A = a - .3 * blow; len *= (1 + q.live * .16 * S(q.ph + k * 2.1)) * (1 + .3 * blow); const N = 7, Q = []; for (let i = 0; i <= N; i++) { const e = i / N, W = w * S(3.05 * e ** .62 + .06); Q.push([p[0], p[1], -.75 + .02 * k, W * 1.1, W * .75]); A += c / N * (.4 + 1.3 * e) + S(e * 7 - q.ph + k) * (.07 + .12 * q.live * e); p = [p[0] + C(A) * len / N, p[1] + S(A) * len / N]; } ribbon(k % 3 ? M.back : M.cloth, Q, { bulge: .08, fold: .03, folds: 1, seed: 44 + k, tear: .55, wave: wv(k, 1), nu: 60, nv: 12 }); };
  [[470, 1010, -2.75, 2.1, -.9, .15], [480, 1090, -2.5, 2.0, .9, .14], [560, 1160, -2.4, 1.9, -.8, .16], [660, 1190, -2.2, 1.7, .9, .14], [770, 1200, -2.0, 1.5, -.9, .15], [900, 1180, -1.8, 1.5, .8, .13], [1020, 1080, -1.6, 1.7, -.8, .13]].forEach(wisp);

  // --- TUŁÓW: ciemne płaty od barków do sukni, żeby cień był jedną masą
  [[[720, 480], [668, 600], [650, 720], [600, 850], .46, 91], [[770, 520], [720, 660], [705, 790], [670, 930], .44, 92], [[950, 500], [960, 640], [965, 790], [1000, 930], .46, 93], [[900, 660], [905, 760], [925, 860], [930, 980], .44, 94]].forEach(([a, b, c, d, w, s], k) => ribbon(k % 2 ? M.cloth : M.back, R(-.30 + k * .02, [...a, w * .9], [...b, w * 1.1], [...c, w], [...d, w * .3]), { bulge: .28, fold: .13, folds: 3, seed: s, tear: .75, wave: wv(k, .5) }));
  // --- PIERŚ: rozchylona szata, zielony ogień w haku-kołysce, łańcuch do węzła
  const CB = name === 'die' ? (px, py, z) => { const [x, y] = mkbend(name, Math.min(i, CRADLE_OFF))(...raw(px, py), 1), s = Math.max(0, i - CRADLE_OFF), y0 = mkbend(name, CRADLE_OFF)(...raw(842, 720), 1)[1]; return [x, y - Math.min(y0 - .15, G_FALL * s * s / 2), z]; } : P;      // w śmierci kołyska ognia też spada
  const F0 = CB(843, 600, .35), fire = (c, s, z, ph) => { const Q = (k, w) => Array.from({ length: 9 }, (_, j) => { const e = j / 8; return [c[0] + (.20 * S(e * 5.2 + ph) * e + .05 * S(e * 9 - ph)) * s * q.flame, c[1] + (e * 1.5 - .62) * s * q.flame * k - (1 - k) * .2 * s, z + .06 * (1 - k), w * s * Math.max(.012, S(3.1416 * Math.min(1, .10 + .92 * e ** .75))), w * s * Math.max(.012, S(3.1416 * Math.min(1, .10 + .92 * e ** .75)))]; });
    ribbon(M.glow, Q(1, .46), { bulge: .08, fold: 0, seed: 80, nu: 40, nv: 14 }); ribbon(M.core, Q(.66, .25), { bulge: .12, fold: 0, seed: 81, nu: 40, nv: 12 });
    [[-1, .62, .15, .3], [1, .50, .12, .1]].forEach(([d, L, w, y0], k) => ribbon(M.glow, Array.from({ length: 6 }, (_, j) => { const e = j / 5; return [c[0] + d * (.26 + .20 * e - .16 * e * e) * s + .06 * s * S(ph + e * 4 + k), c[1] + (-.35 + y0 + e * L) * s * q.flame, z - .03, w * s * (1 - e) + .008, w * s * (1 - e) + .008]; }), { bulge: .05, fold: 0, seed: 82 + k, nu: 24, nv: 8 })); };
  ribbon(M.void, R(.10, [850, 470, .22], [846, 540, .50], [838, 610, .56], [812, 680, .30], [798, 720, .10]), { bulge: .02, fold: 0, seed: 18, tear: .3 });
  solid('przod', () => { fire(q.cf > .04 ? F0 : [90, 90, 0], .62 * Math.max(.05, q.cf), .45, q.fl);
  { const c = CB(842, 604, .5); bone(M.steel, Array.from({ length: 13 }, (_, k) => { const a = 2.75 + k / 12 * 3.55; return [c[0] + C(a) * .55, c[1] + S(a) * .52, .5, .075 - .035 * Math.max(0, k / 12 - .6) / .4]; }), { knuckle: .15, tear: -1, nu: 70 });
    [[806, 668], [797, 690], [790, 712]].forEach(([x, y], k) => { const p = CB(x, y, .55); bone(M.steel, Array.from({ length: 9 }, (_, j) => [p[0] + C(j / 8 * TAU) * (k % 2 ? .05 : .10), p[1] + S(j / 8 * TAU) * .12, .55 + k * .02, .04]), { nu: 32, tear: -1 }); }); } });
  // węzeł szaty
  [[738, 742, .25, .23], [770, 722, .21, .19], [800, 738, .17, .19], [772, 752, .15, .13]].forEach(([x, y, w, h], k) => ball(k % 2 ? M.cape : M.cloth, P(x, y, .62 + .06 * k), [w, h, .2], { seed: 2 + k }));
  // poły na piersi
  ribbon(M.cloth, R(.30, [745, 430, .36], [735, 540, .46], [720, 640, .44], [735, 720, .22], [752, 760, .06]), { bulge: .34, fold: .14, folds: 2.5, seed: 12, tear: .7, wave: wv(2, .3) });
  ribbon(M.cloth, R(.30, [925, 470, .28], [945, 570, .36], [965, 680, .32], [975, 780, .10]), { bulge: .30, fold: .12, folds: 2.5, seed: 13, tear: .9, wave: wv(3, .5) });
  ribbon(M.cape, R(.58, [800, 455, .10], [780, 530, .11], [768, 600, .10], [776, 670, .02]), { bulge: .10, fold: .03, folds: 1, seed: 14, tear: .6, nv: 14 }); ribbon(M.mist, R(.62, ...[[880, 480, .05], [905, 560, .08], [912, 640, .08], [935, 730, .01]].map(thin)), { bulge: .03, fold: .01, folds: 1, seed: 29, tear: 1.05, nv: 12 });

  // --- NARZUTKA NA BARKU: garb, pod który wchodzi maszyneria, trzy zwisające fałdy
  ribbon(M.cape, R(.38, [790, 400, .42], [700, 385, .56], [625, 415, .58], [560, 470, .46], [505, 515, .20]), { bulge: .5, fold: .12, folds: 2.5, seed: 15, tear: .7, wave: wv(2, .3) });
  [[[760, 420], [720, 500], [660, 550], [585, 535], .22], [[790, 440], [760, 530], [715, 600], [650, 612], .22], [[690, 400], [640, 470], [570, 505], [500, 490], .20]].forEach(([a, b, c, d, w], k) => ribbon(k === 1 ? M.cloth : M.cape, R(.72 + k * .04, [...a, w * .7], [...b, w * 1.1], [...c, w], [...d, w * .25]), { bulge: .18, fold: .06, folds: 1.5, seed: 50 + k, tear: .6, wave: wv(k, .3), nv: 20 }));
  ribbon(M.mist, R(1.0, ...[[605, 372, .02], [645, 345, .08], [690, 335, .10], [740, 358, .08], [790, 410, .07], [850, 462, .02]].map(thin)), { bulge: .03, fold: .01, folds: 1, seed: 30, tear: 1.05, nv: 12 });
  // --- KAPTUR: od garbu łukiem w górę i w prawo, pusta czerń
  ribbon(M.cape, R(.30, [900, 172, .16, .10], [888, 192, .62, .52], [866, 240, .96, .98], [846, 310, 1.14, 1.24], [840, 380, 1.18, 1.20], [860, 440, .92, .82], [880, 478, .50, .40]), { bulge: .55, fold: .06, folds: 2.5, seed: 17, tear: .12 });
  const hole = R(1.05, [936, 226, .07, .06], [930, 250, .25, .21], [917, 296, .41, .38], [903, 350, .48, .47], [893, 402, .42, .43], [882, 440, .16, .18]);
  ribbon(M.void, hole, { bulge: .05, fold: 0, seed: 18, tear: -1 });
  const rim = (s, m, r, off) => bone(m, Array.from({ length: 13 }, (_, k) => { const u = k / 12, c = at(hole, u), c2 = at(hole, Math.min(1, u + .02)), c1 = at(hole, Math.max(0, u - .02)), L = Math.hypot(c2[0] - c1[0], c2[1] - c1[1]), w = (s < 0 ? c[3] : c[4]) + off; return [c[0] - (c2[1] - c1[1]) / L * w * s, c[1] + (c2[0] - c1[0]) / L * w * s, 1.12, r * (.7 + .5 * S(u * 3.14))]; }), { seed: 19, tear: -1 });
  rim(-1, M.cape, .06, 0); rim(1, M.cape, .085, 0); rim(1, M.cloth, .075, .13);
  [[[770, 300], [810, 235], [860, 198], [915, 188], .065], [[760, 350], [800, 285], [845, 235], [890, 212], .07], [[790, 410], [812, 350], [835, 290], [872, 240], .07]].forEach(([a, b, c, d, w], k) => ribbon(k ? M.cape : M.mist, R(.96 + k * .02, [...a, w * .2], [...b, w], [...c, w * 1.1], [...d, w * .2]), { bulge: .10, fold: .02, folds: 1, seed: 33 + k, tear: .4, nv: 12 }));
  ribbon(M.mist, R(1.16, ...[[845, 440, .02], [880, 468, .07], [925, 452, .08], [962, 400, .06], [980, 340, .01]].map(thin)), { bulge: .03, fold: .01, folds: 1, seed: 37, tear: 1.05, nv: 12 });

  // --- LATARNIA: wisi na pałąku, własne wahnięcie (lamp); fx = przesunięcie po urwaniu (cx, cy)
  const sm0 = G.L.length; [[2.7, 1.0, .13, M.orb], [3.6, 1.3, .20, M.glow], [4.5, 1.1, .15, M.orb], [5.5, .85, .09, M.glow]].forEach(([y, len, w, m], n) => ribbon(m, Array.from({ length: 10 }, (_, k) => { const e = k / 9, r = (.012 + w * S(3 * e ** 1.5)) * q.smear;      // smugi za latarnią w zamachu
    if (q.smear < .03) return [90 + e, 90, 0, .02, .02]; const p = along(lampAt(name, i - len * (1 - e)), 0, y); return [p[0], p[1] - .55 * S(3.1416 * e), .9 + .02 * n, r, r]; }), { bulge: .02, fold: 0, seed: 86 + n, nu: 60, nv: 10 }));
  G.solid.push(['smuga', sm0, G.L.length]); G.lamp0 = G.L.length; G.keep(1);
  const LP = lampAt(name, i), Z = 1.35, xf = (x, y) => along(LP, x, y), xb = (m, r, pts, z = Z) => bone(m, pts.map(([x, y, dz = 0, k = 1]) => [...xf(x, y), z + dz, r * k]), { tear: -1 });
  xb(M.steel, .105, Array.from({ length: 17 }, (_, k) => { const a = k / 16 * TAU; return [S(a) * .50, .46 - C(a) * .50]; }));                                    // ucho
  lathe(M.steel, [[.74, .02], [.78, .11], [.88, .15], [.95, .10], [1.02, .16], [1.10, .18]], xf, Z, { look: .13 });
  [[1.08, 1.24, .46], [1.24, 1.38, .36], [1.38, 1.50, .58], [1.50, 1.64, .50], [1.64, 1.96, .92], [1.96, 2.24, 1.12]].forEach(([y0, y1, r]) => lathe(M.steel, [[y0 - .06, r * .72], [y0, r - .05], [y0 + .035, r], [y1 - .035, r], [y1, r - .05], [y1 + .03, r * .7]], xf, Z, { look: .15 }));                      // daszek: stopnie jak na ilustracji
  lathe(M.orb, [[2.2, .98], [3.0, 1.03], [3.8, 1.03], [4.5, .98]], xf, Z - .15, { look: .13 });
  { const wl = (w0, k, z, m, sd, w = w0 * q.lf) => ribbon(m, Array.from({ length: 13 }, (_, j) => { const e = j / 12, W = w * S(3.1416 * Math.min(1, .06 + .92 * e ** .8)) * (.8 + .35 * S(e * 9 + q.fl)); return [...(q.lf > .05 ? xf : () => [90, 90])((.05 + .20 * S(e * 6.6 + q.fl)) * k * (1 - .3 * e), 4.02 - e * 1.38 * k * q.flame - (1 - k) * .22), z, Math.max(.01, W), Math.max(.01, W)]; }), { bulge: .08, fold: 0, seed: sd, nu: 60, nv: 14 }); wl(.40, 1, Z + .90, M.glow, 84); wl(.20, .82, Z + 1.0, M.core, 85); }
  [-1.07, -.62, .60, 1.07].forEach((x) => { const d = Math.sqrt(Math.max(0, 1.13 ** 2 - x * x)); xb(M.dark, .09, [[x, 2.5 + d * .13, d, 1.1], [x, 2.7 + d * .13, d, 1.5], [x, 2.82 + d * .13, d, .9], [x, 3.95 + d * .13, d, .9], [x, 4.12 + d * .13, d, 1.5], [x, 4.4 + d * .13, d, 1]]); });      // pręty z guzami
  hoop(M.steel, 2.42, 1.20, .115, xf, Z, { look: .17 }); hoop(M.silver, 2.60, 1.22, .055, xf, Z, { look: .17 }); hoop(M.steel, 4.06, 1.25, .10, xf, Z, { look: .17 }); hoop(M.steel, 4.50, 1.22, .125, xf, Z, { look: .17 });
  [[4.50, 4.76, 1.10], [4.76, 4.92, .94], [4.92, 5.08, 1.00], [5.08, 5.22, .74], [5.22, 5.36, .56], [5.36, 5.48, .36], [5.48, 5.60, .44], [5.60, 5.72, .24]].forEach(([y0, y1, r]) => lathe(M.steel, [[y0 - .04, r * .8], [y0, r - .04], [y0 + .035, r], [y1 - .05, r * .99], [y1, r * .86], [y1 + .02, r * .6]], xf, Z, { look: .15 }));   // misa stopniami
  ball(M.steel, [...xf(0, 5.82), Z], [.17, .17, .17]);
  for (let k = 0; k < 7; k++) { const a = .35 + k * .41, x = C(a) * 1.12, d = S(a) * 1.12; ball(M.silver, [...xf(x, 4.60 + d * .13), Z + d + .05], [.055, .055, .05]); }
  G.lamp1 = G.L.length; G.keep(0); G.solid.push(['przod', G.lamp0, G.lamp1]);
  // garść na pałąku (przed nim)
  [[1172, 348], [1168, 368], [1170, 390], [1178, 410]].forEach(([x, y], k) => bone(M.bone, [[x - 22, y + 10, .11], [x - 2, y - 4, .115], [x + 26, y - 6, .10], [x + 46, y + 8, .085], [x + 40, y + 20, .03]].map(([a, b, r], j) => [...H(a, b, .75 + j * .06 - (j === 4 ? .1 : 0)), r]), { knuckle: .30, seed: 90 + k, tear: -1 }));

  // --- oderwane płatki: odpływają w tył i ku górze (koło życia), w pozie stoją pod szatą
  [[330, 1130, .15], [420, 1240, .13], [560, 1280, .11], [250, 1010, .12], [700, 1290, .10], [360, 1290, .09], [980, 1250, .10], [190, 1080, .09], [820, 1310, .08], [470, 1310, .08]].forEach(([x, y, s], k) => { const c = P(x, y, -.6); let g = k < 6 + 4 * Math.min(1, blow) ? 1 : 0; if (q.live) { const h = fract(q.life + k * .381); c[0] -= h * (.8 + .6 * q.trail); c[1] += h * (.6 + .9 * fract(k * .618)); g = 1.3 * S(3.1415 * Math.min(1, h * 1.05 + .04)) ** .7; }
    if (g < .2) { c[0] = 90; g = .2; } poly(k % 2 ? M.cloth : M.cape, [[-s * 1.6, -s * .3], [-s * .2, s * .45], [s * 1.4, s * .35], [s * .5, -s * .25], [-s * .3, -s * .6]], c, { rz: .5 + k * .6, ry: .4, th: .02, bev: 0, tear: -1, k: g }); });
  return G;
}
