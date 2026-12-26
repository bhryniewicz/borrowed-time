import { THREE, st, M, C, seed, rnd, plate, rect, tube, lathe, add, lamp, rivet, blocks, pennant, horn, glow, Y } from './kit.js';
const ring = (x0, y0, x1, y1, t, m, z, d, b, col, c = 0) => plate(m, rect(x0 - t, y0 - t, x1 + t, y1 + t, Math.min(c, t * .6)), z, d, Math.min(b, t * .3), col, [rect(x0, y0, x1, y1)]); // faza i ścięcie małe względem t, inaczej otwór się zamyka
const flange = (x, y, z, r) => { const o = add(new THREE.CylinderGeometry(r, r, r * .55, 24), M.steel, [x, Y(y), z], [0, 0, 0], C.steel); return o; };
export const LAYOUT = {
  window: { W: 760, H: 600, hole: [60, 72, 640, 480], title: [112, 20, 536, 34], close: [664, 17, 40, 40] },
  incoming: { W: 640, H: 376, thumb: [36, 40, 192, 192], text: [256, 48, 344, 176], answer: [48, 260, 240, 88], decline: [352, 260, 240, 88], bell: [240, -146] },
  small: { W: 300, H: 240, hole: [30, 36, 240, 180], close: [258, 0, 40, 40] },
};
const S = {
  window() {
    const [hx, hy, hw, hh] = LAYOUT.window.hole, X1 = hx + hw, Y1 = hy + hh; seed(11);
    plate(M.iron, rect(12, 24, 748, 592, 16), 0, 12, 3, C.ironD, [rect(hx, hy, X1, Y1)]);
    blocks(10, 70, 52, 556, 8, 16, 62, true); blocks(708, 70, 750, 556, 8, 16, 62, true); blocks(14, 558, 746, 594, 8, 15, 74, false);
    ring(hx, hy, X1, Y1, 9, M.iron, 14, 14, 3.5, C.iron, 6);
    for (const x of [51.5 + 4, X1 + 4.5]) for (const y of [80, 312, 544]) rivet(x, y, 28, 3);
    // listwa tytułu
    plate(M.iron, [[22, 16], [40, 6], [330, 6], [380, 1], [430, 6], [720, 6], [738, 16], [738, 66], [22, 66]], 10, 20, 4, C.iron, [rect(110, 18, 650, 56, 6)]);
    plate(M.dark, rect(106, 14, 654, 60), 8, 5, 0, C.pit); ring(112, 20, 648, 54, 3.5, M.steel, 26, 5, 1.6, C.steel, 4);
    plate(M.dark, rect(661, 14, 707, 60, 5), 26, 5, 1.5, C.pit);
    for (const x of [122 - 22, 724]) for (const y of [16, 57]) rivet(x, y, 31, 3.4);
    horn(68, 37, 34, 23); lamp(68, 37, 38, 8.5);
    // rury głosowe po bokach i wyloty w dolnych narożach
    for (const s of [0, 1]) { const f = (x) => s ? 760 - x : x;
      tube(M.steel, [[f(31), 60, 34], [f(31), 546, 34]], 8.5, '#6f6d7c');
      for (const y of [190, 330, 470]) { flange(f(31), y, 34, 12.5); flange(f(31), y + 9, 34, 11); }
      pennant(f(31), 74, 36, 96, 48); horn(f(38), 562, 38, 30); }
    // pasek głosu: lampki i kratka
    plate(M.iron, rect(250, 562, 510, 590, 8), 20, 9, 3, C.iron); for (let i = 0; i < 7; i++) lamp(290 + i * 30, 576, 30, [5, 6, 7, 8, 7, 6, 5][i], C.green, [.5, .8, 1.1, 1.3, 1.1, .8, .5][i]);
    for (const x of [262, 498]) rivet(x, 576, 30, 3.2);
    for (const x of [170, 590]) { plate(M.iron, rect(x - 32, 562, x + 32, 590, 5), 20, 7, 2.5, C.iron); } for (const s of [152, 572]) for (let i = 0; i < 5; i++) plate(M.dark, rect(s + i * 8 - 4, 566, s + i * 8, 587, 1.5), 27, 1, 0, '#09080b');
    st.lights = { green: [[68, 37, 70, 34], [380, 576, 70, 46]], red: [[-30, 440, 170, 105], [790, 420, 170, 105]] };
  },
  small() {
    const [hx, hy, hw, hh] = LAYOUT.small.hole, X1 = hx + hw, Y1 = hy + hh; seed(23);
    plate(M.iron, rect(4, 8, 296, 236, 9), 0, 10, 3, C.ironD, [rect(hx, hy, X1, Y1)]);
    blocks(4, 36, 25, 218, 6, 13, 44, true); blocks(275, 36, 296, 218, 6, 13, 44, true); blocks(6, 219, 294, 237, 6, 13, 48, false);
    ring(hx, hy, X1, Y1, 5.5, M.iron, 12, 11, 2.4, C.iron, 4);
    plate(M.iron, [[8, 8], [16, 3], [130, 3], [150, 1], [170, 3], [284, 3], [292, 8], [292, 33], [8, 33]], 8, 17, 1.6, C.iron, [rect(48, 9, 250, 28, 2)]);
    plate(M.dark, rect(44, 6, 254, 30), 6, 5, 0, C.pit); horn(26, 18, 27, 14); lamp(26, 18, 30, 5.5);
    for (const s of [0, 1]) { const f = (x) => s ? 300 - x : x; tube(M.steel, [[f(13), 34, 24], [f(13), 214, 24]], 4.6, '#6f6d7c'); for (const y of [110, 170]) flange(f(13), y, 24, 7); pennant(f(14), 38, 19, 48, 32); horn(f(17), 222, 28, 15); }
    for (let i = 0; i < 5; i++) lamp(114 + i * 18, 228, 22, [3, 3.8, 4.6, 3.8, 3][i], C.green, [.6, .9, 1.2, .9, .6][i]);
    st.lights = { green: [[26, 18, 46, 22], [150, 228, 40, 24]], red: [[-10, 200, 80, 55], [310, 190, 80, 55]] };
  },
  incoming() {
    seed(31); const L = LAYOUT.incoming, [tx, ty] = L.thumb;
    const body = [[14, 30], [30, 14], [250, 14], [270, 4], [370, 4], [390, 14], [610, 14], [626, 30], [626, 354], [610, 370], [30, 370], [14, 354]];
    plate(M.iron, body, 0, 12, 4, C.ironD, [rect(tx, ty, tx + 192, ty + 192)]);
    blocks(10, 34, 30, 350, 6, 17, 46, true); blocks(610, 34, 630, 350, 6, 17, 46, true); blocks(30, 8, 250, 34, 6, 16, 56, false); blocks(390, 8, 610, 34, 6, 16, 56, false); blocks(30, 352, 610, 372, 6, 16, 62, false);
    blocks(236, 38, 250, 236, 6, 9, 44, true); blocks(34, 238, 606, 254, 6, 9, 52, false);
    plate(M.iron, [[262, 6], [272, 1], [368, 1], [378, 6], [386, 38], [254, 38]], 10, 20, 4, C.iron); for (const x of [272, 368]) rivet(x, 20, 31, 4);
    ring(tx, ty, tx + 192, ty + 192, 8, M.steel, 12, 13, 3.2, '#8d8c9a', 6); for (const x of [tx - 3, tx + 195]) for (const y of [ty - 3, ty + 195]) rivet(x, y, 26, 4);
    ring(256, 46, 602, 228, 6, M.iron, 10, 14, 3, C.iron, 6); plate(M.dark, rect(254, 44, 604, 230), 8, 4, 0, C.pit);
    for (const [k, c] of [['answer', C.green], ['decline', C.red]]) { const [x, y, w, h] = L[k]; ring(x - 1, y - 1, x + w + 1, y + h + 1, 5, M.iron, 9, 13, 3, C.iron, 5); plate(M.dark, rect(x - 4, y - 4, x + w + 4, y + h + 4), 8, 2, 0, '#0d0c10'); }
    horn(320, 304, 26, 25); lamp(320, 304, 30, 8, C.green, .9);
    pennant(20, 40, 24, 70, 36); pennant(620, 40, 24, 70, 36);
    for (const x of [20, 620]) { tube(M.steel, [[x, 112, 28], [x, 344, 28]], 6, '#6f6d7c'); for (const y of [170, 250, 330]) flange(x, y, 28, 9); }
    st.lights = { green: [[168, 304, 60, 34], [320, 20, 60, 34], [320, 304, 60, 26]], red: [[472, 304, 60, 34], [-20, 330, 110, 60], [660, 330, 110, 60]] };
  },
  button({ kind, state }) {
    seed(5); const ans = kind === 'answer', col = ans ? C.green : C.red, dy = state === 2 ? 3 : 0, z = state === 2 ? -5 : 0, k = [.42, .8, .34][state];
    const P = rect(3, 3 + dy, 237, 81 + dy, 12);
    plate(M.iron, P, z, 18, 5, C.iron, [rect(13, 13 + dy, 227, 71 + dy, 8)]);
    // szklana płyta: barwione szkło nad żarem
    plate(M.glass, rect(11, 11 + dy, 229, 73 + dy, 8), z + 2, 9, 3, ans ? '#1f5a34' : '#7a1c26');
    horn(46, 42 + dy, z + 20, 25, state === 1 ? '#a9a8b6' : C.steel);
    if (ans) lamp(46, 42 + dy, z + 26, 9, col, k * 2.2); else for (const a of [.785, -.785]) add(new THREE.BoxGeometry(44, 8, 5), glow(col, k * 1.8, .8), [46, Y(42 + dy), z + 34], [0, 0, a]);
    for (const x of [8.5, 231.5]) for (const y of [42]) rivet(x, y + dy, z + 17, 3);
    st.lights = ans ? { green: [[52, 42 + dy, 60, 26 * k + 12], [120, 42 + dy, 90, 58 * k], [180, 42 + dy, 90, 58 * k]], red: [] } : { red: [[52, 42 + dy, 60, 26 * k + 12], [120, 42 + dy, 90, 58 * k], [180, 42 + dy, 90, 58 * k]], green: [] };
    st.keyK = [1, 1.35, .62][state];
  },
  close({ state }) {
    seed(9); const dy = state === 2 ? 1.5 : 0, z = state === 2 ? -3 : 0; plate(M.iron, rect(2, 1.5 + dy, 38, 37 + dy, 6), z, 12, 3.5, C.iron, [rect(8, 7.5 + dy, 32, 31 + dy, 3)]); plate(M.wax, rect(6, 6 + dy, 34, 33 + dy, 3), z, 6, 1, '#5a1822');
    for (const a of [.785, -.785]) add(new THREE.BoxGeometry(23, 4.4, 4), M.steel, [20, Y(19.3 + dy), z + 11], [0, 0, a], state === 1 ? '#ffffff' : '#c9bcc4');
    st.lights = { red: state === 1 ? [[20, 19, 26, 22]] : [], green: [] }; st.keyK = [1, 1.35, .62][state];
  },
  bubble({ down }) {
    // papier firmowy z ogonkiem; naroża ze stali (9-patch: środki krawędzi wyrównuje pack.py)
    seed(41); const paper = M.paper, tail = down ? [[78, 126], [50, 156], [48, 126]] : [[28, 104], [2, 92], [28, 74]];
    const P = down ? [[38, 6], [218, 6], [226, 14], [226, 118], [218, 126], ...tail, [38, 126], [30, 118], [30, 14]] : [[36, 6], [218, 6], [226, 14], [226, 118], [218, 126], [36, 126], [28, 118], ...tail, [28, 14]];
    plate(paper, P, 0, 6, 2, '#d6c3b4'); const x0 = down ? 30 : 28;
    for (const [x, y, a, b] of [[x0, 6, 1, 1], [226, 6, -1, 1], [226, 126, -1, -1], [x0, 126, 1, -1]]) { plate(M.steel, [[x - 2 * a, y - 2 * b], [x + 18 * a, y - 2 * b], [x + 18 * a, y + 4 * b], [x + 6 * a, y + 6 * b], [x + 4 * a, y + 18 * b], [x - 2 * a, y + 18 * b]], 5, 5, 1.6, '#6f6d7c'); rivet(x + 3 * a, y + 3 * b, 10, 2.4); }
    st.lights = { green: [], red: [] };
  },
  ring({ f }) {
    seed(3); const a = .27 * Math.sin(f / 8 * 6.2832), cl = .42 * Math.sin((f - 1.1) / 8 * 6.2832), hm = f % 4 === 2;
    plate(M.iron, [[38, 142], [122, 142], [130, 150], [130, 160], [30, 160], [30, 150]], -10, 26, 4, C.iron); for (const x of [40, 120]) rivet(x, 151, 17, 3.4);
    // kabłąk
    tube(M.iron, [[42, 146, 0], [34, 110, 0], [38, 52, 0], [80, 24, 0], [122, 52, 0], [126, 110, 0], [118, 146, 0]], 5.5, C.iron);
    lamp(80, 17, 6, 8.5, C.green, f % 4 === 1 || f % 4 === 2 ? 1.6 : .8);
    // rurka parowa z zaworem
    tube(M.steel, [[118, 146, 12], [140, 140, 12], [146, 118, 12], [146, 84, 12]], 5, '#6f6d7c'); flange(146, 112, 12, 8); flange(146, 84, 12, 8.5);
    tube(M.steel, [[42, 146, 12], [20, 140, 12], [14, 118, 12], [14, 84, 12]], 5, '#6f6d7c'); flange(14, 112, 12, 8); flange(14, 84, 12, 8.5);
    const G = new THREE.Group(); G.position.set(80, Y(38), 0); st.scene.add(G); st.into = G; const at = (o, x, y, z) => { o.position.set(x, y, z); return o; };
    lathe(M.steel, [[0, -8], [9, -9], [17, -16], [21, -30], [24, -48], [30, -64], [40, -76], [42, -82], [38, -84], [33, -78], [24, -62], [18, -34], [0, -14]], [0, 0, 0], [.16, 0, 0], '#77758a');
    for (const [r, y] of [[23.6, -44], [22.6, -39], [35.5, -71]]) at(add(new THREE.TorusGeometry(r, 1.5, 8, 40), M.steel, [0, 0, 0], [Math.PI / 2 + .16, 0, 0], '#a3a2b2'), 0, y, -y * -.16);
    at(add(new THREE.TorusGeometry(7, 2.6, 10, 24), M.iron, [0, 0, 0], [0, 0, 0], C.iron), 0, -2, 0); // ucho
    add(new THREE.CylinderGeometry(9, 9, 3, 24), M.wax, [0, -33, 24], [Math.PI / 2, 0, 0], C.blood); // pieczęć z laku
    const K = new THREE.Group(); G.add(K); st.into = K; K.position.set(0, -20, 0); add(new THREE.CylinderGeometry(2, 2, 60, 8), M.iron, [0, -32, 0], [0, 0, 0], C.iron); add(new THREE.SphereGeometry(8, 20, 14), M.steel, [0, -68, 0], [0, 0, 0], '#a3a2b2'); K.rotation.z = cl - a;
    G.rotation.z = a; st.into = null;
    st.lights = { green: [[80, 17, 40, f % 4 === 1 || f % 4 === 2 ? 34 : 22]], red: [[80, 180, 60, 34]] };
  },
};
const SIZE = { button: [240, 88], close: [40, 40], ring: [160, 160], bubble: [232, 160] };
export function build(name, a) {
  const [W, H] = SIZE[name] || [LAYOUT[name].W, LAYOUT[name].H]; Object.assign(st, { W, H, scene: new THREE.Scene(), lights: {}, keyK: 1, into: null, office: false });
  st.cam = new THREE.OrthographicCamera(0, W, H, 0, 1, 1200); st.cam.position.z = 600; S[name](a);
}
