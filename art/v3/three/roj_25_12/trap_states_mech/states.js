// Zniszczenia: przesuwają, chowają i dokładają bryły w gotowej scenie pułapki. Ruszone bryły są oznaczane (userData.t),
// żeby pack.py podmienił tylko ich komórki; reszta sprite'a zostaje z trap_<id>.png.
let T, root, mk, name, seed;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
const hash = (n) => { const s = Math.sin(n * 127.1 + 3.3) * 43758.5453; return s - Math.floor(s); };
const meshes = () => { const l = []; root.traverse((o) => o.isMesh && l.push(o)); return l; };
const centre = (o) => { o.geometry.computeBoundingBox(); return o.geometry.boundingBox.getCenter(new T.Vector3()).applyMatrix4(o.matrixWorld); };
/** Bryły o środku w pudełku [x0,x1,y0,y1,z0,z1]; mats – lista nazw materiałów (pusta = wszystkie). */
function pick(b, mats = []) {
  root.updateMatrixWorld(true);
  const l = meshes().filter((o) => { const c = centre(o); return !o.userData.fresh && c.x >= b[0] && c.x <= b[1] && c.y >= b[2] && c.y <= b[3] && c.z >= (b[4] ?? -99) && c.z <= (b[5] ?? 99) && (!mats.length || mats.includes(name(o))); });
  if (!l.length) console.log('PUSTY WYBÓR', window.WRECK.join(' '), b.join(), mats.join());
  return l;
}
const touch = (o) => { if (!o.userData.t) { root.updateMatrixWorld(true); root.attach(o); o.updateMatrix(); o.userData.t = 1; o.userData.m0 = o.matrix.clone(); } return o; };
const hide = (l) => l.forEach((o) => { touch(o).visible = false; });
/** Obrót świata (x, potem y, potem z) wokół punktu `at` i przesunięcie `by`. */
function mv(l, at, rot = [0, 0, 0], by = [0, 0, 0]) {
  const a = new T.Vector3(...at), m = new T.Matrix4().makeTranslation(...a.clone().add(new T.Vector3(...by)).toArray())
    .multiply(new T.Matrix4().makeRotationFromEuler(new T.Euler(...rot, 'ZYX'))).multiply(new T.Matrix4().makeTranslation(-a.x, -a.y, -a.z));
  for (const o of l) { touch(o).applyMatrix4(m); }
  return l;
}
function neu(geo, mat, p = [0, 0, 0], rot = [0, 0, 0]) {
  const o = mk(geo, mat); o.position.set(...p); o.rotation.set(...rot); o.userData.t = 1; o.userData.fresh = 1; return o;
}
const box = (w, h, d) => new T.BoxGeometry(w, h, d);
const cyl = (r, h, n = 20, r2 = r) => new T.CylinderGeometry(r2, r, h, n);
/** Słup skrócony do ułamka k (dół zostaje), z poszarpanym końcem. */
function stump(o, k, mat, w) {
  o.geometry.computeBoundingBox(); const b = o.geometry.boundingBox, c = centre(o), h = b.max.y - b.min.y, y = c.y - h / 2;
  touch(o); o.position.y = y + h * k / 2; o.scale.y = k;
  for (let i = 0; i < 3; i++) neu(new T.ConeGeometry(w * .3, 5 + 3 * rnd(), 4), mat, [c.x + (i - 1) * w * .32, y + h * k + 1.8, c.z + w * .2], [0, rnd(), (i - 1) * -.25]);
}
/** Gruz na posadzce. */
function rubble(mat, n, x, z, y0, size) {
  for (let i = 0; i < n; i++) {
    const s = size * (.55 + .8 * rnd()), g = new T.DodecahedronGeometry(s, 0); g.scale(1.25, .75, 1);
    neu(g, mat, [x[0] + (x[1] - x[0]) * rnd(), y0 + s * .5, z[0] + (z[1] - z[0]) * rnd()], [rnd() * 3, rnd() * 3, 0]);
  }
}
/** Zębatka z wyłamanymi zębami (skip) i szprychami (cut). */
function gear(r, teeth, d, hole, spokes, skip = [], h = r * .17 + .8) {
  const s = new T.Shape();
  for (let i = 0; i < teeth; i++) for (const [t, q] of [[0, r - h], [.18, r], [.5, r], [.68, r - h]]) {
    const a = (i + t) / teeth * Math.PI * 2, k = skip.includes(i) ? r - h - .8 * hash(i + t) : q;
    s[i || t ? 'lineTo' : 'moveTo'](Math.cos(a) * k, Math.sin(a) * k);
  }
  for (let i = 0; i < spokes; i++) {
    const a0 = (i + .16) / spokes * 6.2832, a1 = (i + .84) / spokes * 6.2832, p = new T.Path();
    p.absarc(0, 0, r - h - 2.4, a0, a1, false); p.absarc(0, 0, hole + 1.6, a1, a0, true); p.closePath(); s.holes.push(p);
  }
  return new T.ExtrudeGeometry(s, { depth: d, bevelEnabled: false, curveSegments: 6 }).translate(0, 0, -d / 2);
}
/** Płaski poszarpany kształt z listy punktów. */
const plate = (pts, d = .8) => new T.ExtrudeGeometry(new T.Shape(pts.map(([x, y]) => new T.Vector2(x, y))), { depth: d, bevelEnabled: false });
const swap = (o, geo) => { touch(o).userData.g0 = o.geometry; o.geometry = geo; return o; };
/** Naklejka na walcu zbiornika: poszarpany otwór w kątach (a) i wysokościach (y). */
function hole(cx, r, pts, mat) {
  const c = pts.reduce((s, p) => [s[0] + p[0] / pts.length, s[1] + p[1] / pts.length], [0, 0]), pos = [], P = (a, y) => [cx + Math.sin(a) * r, y, Math.cos(a) * r];
  const K = 6;
  pts.forEach((p, i) => { const q = pts[(i + 1) % pts.length], L = (u, k) => P(c[0] + (u[0] - c[0]) * k / K, c[1] + (u[1] - c[1]) * k / K);
    for (let k = 0; k < K; k++) pos.push(...L(p, k), ...L(p, k + 1), ...L(q, k + 1), ...L(p, k), ...L(q, k + 1), ...L(q, k)); });
  const g = new T.BufferGeometry(); g.setAttribute('position', new T.Float32BufferAttribute(pos, 3)); g.computeVertexNormals();
  return neu(g, mat);
}

const DO = {
  horn_crusher: {
    damaged() {
      mv(pick([-28, 28, 76, 120, -25, 25]), [-18, 76, 0], [0, 0, -.2], [2, 1, 0]);             // lej przekrzywiony
      hide(pick([22, 27, 60, 90, 15, 25], ['steel']));                                         // zerwany łańcuch
      mv(pick([-70, -53, 30, 80], ['iron', 'cloth', 'sign']), [-52, 69, 2], [0, 0, .32]);        // proporzec obwisł
      hide(pick([-40, -22, 48, 72, 8, 30], ['spike']).filter((_, i) => i % 2));
      const sp = pick([-18, 18, 25, 64, 12, 40], ['spike']); hide(sp.filter((_, i) => i % 3 === 1)); mv(sp.filter((_, i) => i % 3 === 2), [0, 43, 0], [0, 0, .13]);
      mv(pick([40, 60, 5, 46, -5, 30], ['iron', 'brass']).filter((o) => centre(o).x > 48), [50, 8, 21], [0, 0, -.2]);  // rura odchodzi od ramy
      mv(pick([-5, 5, 15, 18, 19, 24], ['iron']), [-46, 17, 21], [0, 0, -.05]);                  // belka pękła i siadła
    },
    broken() {
      hide(pick([22, 27, 60, 90, 15, 25], ['steel']));
      const hop = pick([-28, 28, 76, 120, -25, 25]);
      mv(hop.filter((o) => name(o) !== 'bone'), [0, 83, 0], [.62, -.3, -.5], [21, -66, 30]);   // lej zleciał na bok
      hop.filter((o) => name(o) === 'bone').forEach((o, i) => { const c = centre(o); mv([o], c.toArray(), [.2, i * .4, 1.35], [[-30, -12, 2, 24][i % 4] - c.x, [4, 4, 5, 4][i % 4] - c.y, [38, 42, 40, 44][i % 4] - c.z]); });
      mv(pick([-23, 23, 70, 75, -15, 15], ['iron']).filter((o) => centre(o).y > 71), [-20, 72, 0], [0, 0, -.5], [0, -4, 0]);
      hide(pick([19, 22, 30, 60, 5, 30], ['iron']).filter((o) => centre(o).z > 5));
      mv(pick([-36, -26, 14, 74]).filter((o) => ['iron', 'steel', 'dark', 'brass', 'spike'].includes(name(o)) && centre(o).z < 32 && Math.hypot(centre(o).y - 43, centre(o).z) < 31 && Math.abs(centre(o).x + 31) < 8), [-31, 43, 0], [0, .25, .42], [-3, -11, 4]);
      hide(pick([-60, -18, 10, 74, 5, 60], ['spike']).filter((_, i) => i % 3 !== 0));
      mv(pick([1, 18, 20, 66], ['iron', 'spike']).filter((o) => Math.hypot(centre(o).y - 43, centre(o).z) < 25), [9.6, 43, 0], [.5, 0, -.38], [4, -9, 6]);
      hide(pick([-18, 26, 14, 66], ['spike']).filter((_, i) => i % 2));
      mv(pick([-70, -46, 30, 80], ['iron', 'cloth', 'sign', 'steel']).filter((o) => centre(o).x < -52.5 || centre(o).y > 74), [-52, 40, 2], [0, 0, 1.15], [4, -26, 20]);  // proporzec na ziemi
      hide(pick([-54, -50, 30, 40], ['iron'])); neu(cyl(1.6, 34, 10), 'iron', [-52, 17, 2]);
      hide(pick([40, 62, 5, 46, -5, 30], ['iron', 'brass']).filter((o) => centre(o).x > 48));
      mv(pick([-5, 5, 15, 18, 19, 24], ['iron']), [-46, 17, 21], [0, 0, -.13]);
      rubble('iron', 9, [-40, 10], [30, 48], 0, 2.2); rubble('stone', 9, [-46, -5], [28, 38], 0, 2.4);
      for (let i = 0; i < 6; i++) neu(cyl(1.6, 7, 8, .3), 'spike', [-38 + i * 9, 1.6, 40 + 6 * rnd()], [1.5, rnd() * 3, 0]);
    },
  },
  salt_pump: {
    damaged() {
      mv(pick([-10, 35, 87.5, 120, -26, 26], ['dome', 'band', 'brass', 'rivet']).filter((o) => centre(o).x < 34), [-10, 88, 0], [0, 0, .11], [0, 1.5, 0]);   // kopuła odskoczyła
      neu(cyl(22, 3, 40), 'needle', [12, 88, 0]);
      mv(pick([-29, -17, 74, 83], ['iron', 'cloth']), [-23, 75, 6], [0, 0, .55], [0, 0, 1]);
      mv(pick([46, 60, 40, 96, -12, 0], ['cloth', 'sigil', 'brass']).concat(pick([41, 45, 90, 93, -12, -8], ['iron'])), [40, 92, -10], [0, 0, -.3]);
      const w = pick([25, 60, 0, 36, 20, 36], ['spoke', 'wheel', 'brass']); hide(w.filter((o) => name(o) === 'spoke').slice(1, 2)); mv(w, [41, 17, 24], [0, .35, .3], [1, -1, 0]);
      mv(pick([-12, -8, 38, 50, 12, 20], ['brass', 'dial', 'needle']), [-10, 38, 14], [0, 0, .3]);
      hole(12, 23.8, [[-.62, 56], [-.5, 60], [-.42, 54], [-.3, 50], [-.42, 47], [-.5, 43], [-.6, 49]], 'needle');      // pęknięcie, z niego sól
      for (let i = 0; i < 26; i++) { const t = i / 26; neu(box(2.2 - t * .6, 2.6, 1.6), 'salt', [1.2 - t * 3 + rnd() * 1.6, 47 - t * 25, 23.5 + t * 3]); }
      const h = new T.ConeGeometry(8, 5, 16); neu(h, 'salt', [-2, 23, 25]);
    },
    broken() {
      hide(pick([-60, -5, 21.5, 50], ['stream', 'salt']).filter((o) => name(o) === 'stream' || centre(o).y > 30));
      const dome = pick([-12, 36, 87.5, 120, -26, 26], ['dome', 'band', 'brass', 'rivet']);
      mv(dome.filter((o) => centre(o).y > 88.2), [12, 88, 0], [.15, 0, -.55], [15, -7, 5]);                       // kopuła zsunięta na bok
      hide(pick([-12, 36, 84, 92, -26, 26], ['band', 'rivet']).filter((_, i) => i % 3 === 0));
      neu(cyl(22.4, 2.4, 40), 'needle', [12, 88, 0]);
      for (let i = 0; i < 7; i++) { const a = -1.4 + i * .47; neu(plate([[-4, -3], [4, -3], [2 + 2 * hash(i), 4 + 5 * hash(i + 4)], [-1, 2], [-3, 5 * hash(i + 9) + 2]]), 'tank', [12 + Math.sin(a) * 23, 88, Math.cos(a) * 23], [.25, a, 0]); }
      hole(12, 23.9, [[-.75, 70], [-.45, 78], [-.3, 71], [-.05, 76], [.1, 66], [.42, 62], [.2, 54], [.3, 44], [-.05, 40], [-.3, 46], [-.6, 41], [-.55, 53], [-.85, 58]], 'needle');
      hide(pick([-10, 30, 40, 80, 20, 30], ['cross']));
      const pr = []; for (let i = 0; i <= 14; i++) { const t = i / 14; pr.push(new T.Vector2(21 * t + .01, 25 * Math.pow(1 - t, 1.5))); }
      neu(new T.LatheGeometry(pr, 40), 'salt', [8, 20.5, 18]);
      const pg = new T.LatheGeometry(pr, 40); pg.scale(.8, .46, .22); neu(pg, 'salt', [6, 0, 17]);
      for (let i = 0; i < 22; i++) neu(box(1.6, 1.3, 1.6), 'salt', [-24 + rnd() * 56, .8, 17 + rnd() * 5]);
      const p = pick([-40, -10, 48, 86, 0, 12], ['pipe', 'flange', 'brass', 'needle', 'iron', 'cloth']);
      mv(p, [-14, 71, 6], [.1, 0, 1.0], [-7, -21, 8]);                                                               // rura zwisła z podestu
      hide(pick([-24, -15, 70, 84, -12, 0], ['flange'])); mv(pick([-21, 0, 40, 70, -12, -4], ['pipe']), [-20, 21, -8], [0, 0, .12]);
      hide(pick([-12, -8, 20, 52, 11, 22], ['brass', 'dial', 'needle', 'pipe']));
      neu(cyl(7, 3, 24), 'brass', [-38, 27, 14], [1.2, 0, .35]); neu(cyl(5.6, 1, 24), 'dial', [-38.4, 27.6, 15.6], [1.2, 0, .35]); neu(box(1, 6, 1), 'needle', [-38.4, 28, 16.8], [0, 0, 1.2]);
      const w = pick([25, 60, 0, 36, 20, 36], ['spoke', 'wheel', 'brass']); hide(w.filter((o) => name(o) === 'spoke').slice(0, 2)); mv(w, [41, 3, 24], [-.62, 0, .25], [4, 0, 0]);
      hide(pick([30, 60, 60, 100, -12, 0], ['chain']));
      mv(pick([46, 60, 40, 96, -12, 0], ['cloth', 'sigil', 'brass']).concat(pick([41, 45, 90, 93, -12, -8], ['iron'])), [40, 92, -10], [0, 0, -1.2], [0, -4, 0]);
      rubble('stone', 7, [-52, -20], [15, 20], 0, 2.4); rubble('iron', 6, [-16, 30], [12, 15], 21, 1.8);
    },
  },
  exorcism_bell: {
    damaged() {
      mv(pick([-22, 22, 45, 90.5, -14, 14], ['iron', 'steel', 'bell', 'brass', 'sigil']).filter((o) => centre(o).y < 86 || name(o) !== 'iron'), [7, 87, 0], [0, 0, .24], [1, -4, 0]);  // dzwon na jednym uchu
      const g = pick([-3, 3, 80, 92, 18, 30], ['brass']); swap(g[0], gear(12, 14, 4, 3.6, 4, [2, 3, 4, 9], 2.2)); mv(g.concat(pick([-3, 3, 85, 91, 20, 30], ['steel'])), [0, 88, 24], [0, .3, .2], [-2, -2, 1]);
      const ch = pick([25, 31, 36, 86, 24, 34], ['steel']).filter((o) => o.geometry.type === 'TorusGeometry'); hide(ch.filter((o) => centre(o).y < 66));
      mv(pick([-12, 12, 93, 125, -12, 12]), [18, 92, 0], [0, 0, .12], [2, .5, 0]);                                       // daszek zjechał
      hide(pick([33, 35, 92, 102, 14, 20], ['steel']));
      mv(pick([-60, -38, 44, 90, 14, 28], ['iron', 'steel', 'cloth', 'mark']).filter((o) => centre(o).y > 50), [-29, 78, 17], [0, 0, .3]);
      hide(pick([-22, -15, 70, 80, 14, 20], ['iron']));
      rubble('stone', 6, [-20, 12], [26, 29], 7, 2);
    },
    broken() {
      const bell = pick([-22, 22, 45, 92, -14, 14], ['iron', 'steel', 'bell', 'brass', 'sigil']).filter((o) => !(name(o) === 'iron' && centre(o).y > 90));
      mv(bell, [0, 62, 0], [.25, -.2, 1.05], [-9, -30, 13]);                                                          // dzwon leży na cokole
      mv(pick([-12, 12, 93, 125, -12, 12]), [0, 96, 0], [.1, .1, -.5], [13, -19, 4]);                                   // daszek zapadnięty na prawo
      mv(pick([-2, 2, 86, 92, 14, 20], ['iron', 'steel']), [-34, 88, 17], [0, 0, -.62], [0, -4, 0]);                       // przednia belka pękła
      const fr = pick([26, 28, 45, 55, 16, 18], ['iron']); stump(fr[0], .55, 'iron', 6.5); hide(pick([25, 29, 58, 86, 14, 22], ['steel', 'iron']));
      hide(pick([-22, 22, 70, 80, 14, 20], ['iron'])); hide(pick([33, 35, 92, 102, 14, 20], ['steel'])); hide(pick([-35, -33, 92, 102, 14, 20], ['steel']));
      hide(pick([-3, 3, 80, 92, 18, 30], ['steel']));
      const g = pick([-3, 3, 80, 92, 18, 30], ['brass']); swap(g[0], gear(12, 14, 4, 3.6, 4, [2, 3, 4, 9, 10], 2.2)); mv(g, [0, 88, 24], [-.25, .1, .3], [9, -61, 1]);
      hide(pick([14, 40, 80, 92, 20, 34], ['brass', 'steel']).filter((o) => o.geometry.type !== 'TorusGeometry').filter((_, i) => i % 2));
      mv(pick([14, 23, 82, 92, 20, 30], ['steel']), [18.6, 88, 24.5], [-1.1, 0, 0], [-30, -69, 3]);
      hide(pick([28, 34, 82, 92, 20, 30], ['brass']));
      const ch = pick([25, 40, 36, 86, 24, 34], ['steel']).filter((o) => o.geometry.type === 'TorusGeometry');
      ch.forEach((o, i) => { const c = centre(o); mv([o], c.toArray(), [1.2, rnd() * 3, 0], [-6 + (i % 9) * 3.2 - c.x, 16.5 + (i % 2) * 1.6 - c.y, 25 + 1.5 * Math.sin(i * .9) - c.z]); });
      const d = pick([28, 38, 28, 36, 20, 30], ['brass']); swap(d[0], gear(11, 12, 4, 3.6, 4, [1, 2, 6], 2.2)); mv(d.concat(pick([28, 38, 28, 36, 23, 28], ['steel']).filter((o) => o.geometry.type === 'CylinderGeometry')), [33, 32, 25], [0, .2, .35], [3, -4, 2]);
      mv(pick([-60, -33, 44, 90, 14, 28], ['iron', 'steel', 'cloth', 'mark']), [-29, 78, 17], [0, 0, 1.0], [-9, -8, 4]);
      mv(pick([-45, -34, 14, 38, 8, 22]).filter((o) => name(o) !== 'stone'), [-39, 14, 15], [.2, 0, -1.4], [2, 4, 9]);     // latarnia przewrócona
      hide(pick([28, 34, 15, 28, 24, 32], ['dark']));
      rubble('stone', 14, [-44, 42], [26.5, 29], 7, 2.3); rubble('iron', 6, [-20, 25], [20, 26], 16, 1.8);
    },
  },
  relic_mill: {
    damaged() {
      const hop = pick([-20, 24, 70, 125, -20, 14]).filter((o) => !['iron', 'chain'].includes(name(o)) && !(name(o) === 'iron_l' && centre(o).y > 88 && centre(o).y < 94));
      mv(hop, [-14, 92, 0], [0, 0, -.2], [2, 0, 0]);
      mv(pick([-32, 32, 47, 68, -32, 32], ['stone_l', 'groove', 'iron_l', 'brass', 'iron']).filter((o) => Math.hypot(centre(o).x, centre(o).z) < 32), [28, 49, 0], [0, 0, -.09], [0, .5, 0]);   // kamień wypadł z osi
      const g = pick([40, 48, 54, 62, 10, 16], ['brass']); swap(g[0], gear(17, 14, 3.6, 3.6, 5, [4, 5, 6, 11])); mv(g, [44, 58, 13], [0, -.35, .1], [1, -3, 0]);
      hide(pick([40, 66, 50, 90, 19, 40], ['iron_l', 'wood', 'brass']).filter((o) => Math.hypot(centre(o).x - 44, centre(o).y - 58) > 6));
      mv(pick([-66, -45, 40, 86, -4, 4]).filter((o) => centre(o).x < -47.5 && centre(o).y > 60), [-38, 84, -2], [0, 0, .28]);
      mv(pick([-1, 1, 86, 88, 9, 11], ['iron']), [-40, 87, 10], [0, 0, -.09]);
      hide(pick([24, 26, 66, 84, 12, 14], ['chain']).slice(2));
      rubble('stone_l', 5, [24, 36], [28, 34], 6, 2);
    },
    broken() {
      const top = pick([-32, 32, 47, 70, -32, 32], ['stone_l', 'groove', 'iron_l', 'brass', 'iron', 'glow']).filter((o) => Math.hypot(centre(o).x, centre(o).z) < 32); hide(top);
      const half = (a) => new T.CylinderGeometry(30, 30, 12, 22, 1, false, a, Math.PI), cap = (o) => o;     // żarno pęknięte na pół
      const L = [neu(half(Math.PI), 'stone_l', [0, 55, 0]), neu(box(.8, 11.6, 59), 'stone', [-.2, 55, 0])], R = [neu(half(0), 'stone_l', [0, 55, 0]), neu(box(.8, 11.6, 59), 'stone', [.2, 55, 0])];
      for (let i = 0; i < 12; i++) { const a = (i + .3) / 12 * 6.2832; (Math.cos(a) < 0 ? L : R).push(neu(box(15, .5, 1.3), 'groove', [Math.cos(a) * 20, 61.2, Math.sin(a) * 20], [0, -a + .35, 0])); }
      mv(L, [-8, 49, 0], [0, .1, .20], [-5, -1, 0]); mv(R, [30, 49, 0], [.25, -.25, -.62], [6, -9, 9]);
      const hop = pick([-20, 24, 70, 125, -20, 14]).filter((o) => !['iron', 'chain'].includes(name(o)) && !(name(o) === 'iron_l' && centre(o).y > 88 && centre(o).y < 94));
      hide(hop.filter((o) => ['salt', 'herb', 'silver', 'bone'].includes(name(o))));
      hide(hop.filter((o) => name(o) === 'brass'));
      mv(hop.filter((o) => ['hopper', 'iron_l'].includes(name(o))), [0, 90, -2], [.55, .3, .8], [-31, -74, 30]);                   // lej na posadzce
      hide(pick([24, 26, 66, 84, 12, 14], ['chain'])); hide(pick([-22, 22, 89, 92, -5, 0], ['iron_l']));
      const p = pick([37, 39, 48, 54, -4, -2], ['iron']); stump(p[0], .56, 'iron', 7); hide(pick([28, 44, 61, 104, -8, 4], ['iron_l', 'iron']).filter((o) => centre(o).x > 25));
      mv(pick([-1, 1, 86, 88, 9, 11], ['iron']), [-38, 87, 10], [0, 0, -.55], [0, -2, 6]); mv(pick([-1, 1, 86, 88, -16, -14], ['iron']), [-38, 87, -15], [0, 0, -.3], [0, -2, 0]);
      const g = pick([40, 48, 54, 62, 10, 16], ['brass']); swap(g[0], gear(17, 14, 3.6, 3.6, 5, [4, 5, 6, 11, 12])); mv(g, [44, 58, 13], [-.4, -.25, .3], [3, -41, 19]);
      hide(pick([40, 66, 50, 90, 15, 40], ['iron_l', 'wood', 'brass']).filter((o) => Math.hypot(centre(o).x - 44, centre(o).y - 58) > 1.5 || centre(o).z > 16));
      hide(pick([0, 4, 20, 32, 28, 33], ['powder']));
      const cr = pick([-16, 22, 6, 18, 30, 45], ['wood', 'brass', 'groove', 'mark']); mv(cr.filter((o) => centre(o).z > 34), [3, 6, 37], [1.2, .1, .06], [2, -5, 0]);   // przód skrzynki wyłamany
      const hp = new T.SphereGeometry(1, 20, 10, 0, 6.2832, 0, Math.PI / 2); hp.scale(19, 6.5, 6); neu(hp, 'powder', [3, 0, 36]);
      const sp = new T.SphereGeometry(1, 16, 8, 0, 6.2832, 0, Math.PI / 2); sp.scale(11, 8, 7); neu(sp, 'salt', [-44, 0, 36]);
      for (let i = 0; i < 9; i++) neu(new T.DodecahedronGeometry(1.4 + rnd(), 0), 'salt', [-50 + rnd() * 34, 1.4, 42 + rnd() * 5]);
      neu(cyl(1.3, 13, 8), 'bone', [-20, 2, 45], [0, .4, 1.4]);
      mv(pick([-66, -45, 40, 86, -4, 4]).filter((o) => centre(o).x < -47.5 && centre(o).y > 60), [-38, 84, -2], [0, 0, .95], [0, -4, 0]);
      mv(pick([-39, -36, 69, 73, 2, 9], ['brass', 'dial', 'groove']), [-38, 64, 4], [0, 0, .7], [0, -3, 0]);
      rubble('stone_l', 10, [10, 50], [30, 44], 0, 2.6); rubble('stone_d', 6, [-46, -20], [26, 34], 0, 2.2);
    },
  },
};
window.wreck = (c) => { ({ THREE: T, root, mk, name } = c); seed = 4242; root.updateMatrixWorld(true); const [k, s] = window.WRECK; if (s) DO[k][s](); };
/** Maska: białe = ruszone bryły; now = 1 w nowym miejscu, 0 tam, gdzie stały przedtem. */
window.touchPass = (THREE, r, cam, g, now) => {
  const s = new THREE.Scene(), w = new THREE.MeshBasicMaterial({ color: 0xffffff, side: 2 }), b = new THREE.MeshBasicMaterial({ color: 0x000000, side: 2 });
  s.add(g);
  g.traverse((o) => { if (!o.isMesh) return; o.material = o.userData.t ? w : b;
    if (!now) { o.visible = !o.userData.fresh; if (o.userData.m0) { o.matrixAutoUpdate = false; o.matrix.copy(o.userData.m0); if (o.userData.g0) o.geometry = o.userData.g0; } } });
  r.render(s, cam); return r.domElement.toDataURL('image/png');
};
