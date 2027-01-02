// Sala „otchłań” – dno (sala `abyss` w data/rooms.json: brzegi w_edge i e, klapa s1 – wszędzie pełna posadzka). Płyta z bazaltu wisi na
// łańcuchach nad przepaścią; zamiast ściany widać szyb ze słupami skał i chłodną mgłę z dołu (`glebia` w otchlan.json).
import * as K from './kit.js';
import * as C from './kit_kaplica.js';
import * as O from './kit_otchlan.js';
import * as G from './kit_krypta.js';
const { V, at, rect } = K;
const LOW = -620;

/** Brzeg płyty w px kadru: pełny przy wejściach w_edge (96, 487), e (1350, 535), s1 (561, 933), wyrwy w narożnikach i między nimi. */
function solid([X, Y]) {
  const back = (X > 120 && X < 480) || (X > 960 && X < 1260) ? 168 : 205; // pod pylonami płyta sięga dalej, w środku szyb podchodzi bliżej
  if (Y < back || Y > 1000 || X < 62 || X > 1352) return Y >= 205 && Math.hypot(X - 561, Y - 985) < 75;
  const bite = (x, y, rx, ry) => ((X - x) / rx) ** 2 + ((Y - y) / ry) ** 2 < 1;
  return !(bite(20, 220, 130, 110) || bite(1420, 210, 190, 130) || bite(1420, 1020, 190, 170) || bite(20, 1020, 130, 150) || bite(1440, 760, 120, 80) || bite(850, 1060, 130, 70));
}

export function build() {
  K.setSeed(29);
  // --- płyta: komórki wewnątrz obrysu, na brzegu słupy schodzące w dół
  const all = O.cells(-260, 30, 1760, 1640, 140, 172), plan = all.map((q) => ({ ...q, in: solid(K.px(V(q.c[0], 0, q.c[1]))) }));
  for (const q of plan) {
    const X = q.pts.map((p) => K.px(V(p[0], 0, p[1])));
    if (q.in) {
      const rim = plan.some((o) => !o.in && Math.hypot(o.c[0] - q.c[0], (o.c[1] - q.c[1]) * 0.85) < 250) || X.some((p) => p[1] < 215 || p[1] > 1000);
      if (rim) O.column(q.pts, -K.rnd(190, 420), K.rnd(-3, 2), 'ciosy', { cap: 'posadzka' });
      else K.flat(K.chip(q.pts, 6, 0.18), -14, K.rnd(-3, 2), 'posadzka', 5);
    }
  }
  // ciemny podkład fug – tylko pod środkiem płyty
  const P = [at(190, 320), at(1190, 320), at(1120, 902), at(300, 902)].map((p) => [p.x, p.z]); K.flat(P, -40, -12, 'fuga', 0, { soft: true, v: 0 });

  // --- przepaść: słupy niżej i dalej, dno
  const deep = O.cells(-700, -620, 2200, 1900, 130, 150, { gap: 3 });
  for (const q of deep) {
    const [X, Y] = K.px(V(q.c[0], 0, q.c[1])), back = q.c[1] < 0; let d;
    if (back) { if (q.c[1] > -130) continue; d = -K.rnd(60, 330) + (q.c[1] < -400 ? 90 : 0) - (Math.abs(q.c[0] - 702) < 240 ? 110 : 0); }
    else { if (X > 110 && X < 1300 && Y < 950 && Y > 190) continue; d = -K.rnd(230, 520); }
    O.column(q.pts, LOW, d, 'mur', { seg: [90, 200] });
  }
  K.plane(4000, 900, 'fuga', { p: V(702, LOW + 300, -640), soft: true, cast: false });
  const f = new K.T.PlaneGeometry(4400, 3600); f.rotateX(-Math.PI / 2); K.add(f, 'fuga', { p: V(702, LOW, 900), soft: true, v: 0, cast: false });

  // --- dwa pylony na tylnej krawędzi: szyld, lampy, łańcuchy trzymające płytę
  const post = (x, z, w, h) => { K.face(K.chip(rect(x - w / 2 - 12, 0, x + w / 2 + 12, 20), 4, 0.1), z - 34, z + 34, 'ciosy', 5); for (let y = 20; y < h;) { const k = Math.min(K.rnd(38, 52), h - y); K.face(K.chip(rect(x - w / 2, y + 1, x + w / 2, y + k - 1), 5, 0.2), z - 26, z + 26 + K.rnd(-1, 1), 'ciosy', 5); y += k; } };
  const z0 = 84; post(306, z0, 104, 300); post(1098, z0, 76, 300);
  K.plate(306, 74, 100, 28, z0 + 34);
  for (const [x, w] of [[306, 104], [1098, 76]]) for (const s of [-1, 1]) K.rod(V(x + s * (w / 2 + 2), 140, z0), V(x + s * (w / 2 + 12), 140, z0), 9, 'zelazo', { v: 0.3 });
  for (const [x, z, y, tx, ty, tz] of [[176, 116, 20, 40, 330, -330], [456, 104, 20, 420, 360, -300], [984, 92, 20, 1000, 360, -300], [1226, 118, 20, 1400, 330, -300]]) { O.anchor(x, z); O.cable(V(x, y + 8, z), V(tx, ty, tz), 12.5, 26); }
  // łańcuchy w głębi szybu i klatki
  for (const [x, z, y0] of [[90, -260, -300], [236, -420, -400], [610, -360, -330], [806, -300, -260], [1186, -380, -360], [1340, -240, -300]]) O.cable(V(x, y0, z), V(x + 6, 260, z), 8, 0);
  for (const [x, y, z] of [[540, -40, -170], [872, -84, -200], [1196, -30, -150], [214, -46, -160]]) { O.cage(x, y, z); O.cable(V(x, y + 70, z), V(x, 300, z), 7, 0); G.bone(V(x - 9, y + 6, z + 4), V(x + 11, y + 8, z + 8), 3); C.skull(x + 2, y + 14, z + 4, 9, { turn: 0.3 }); }

  // --- chłodne lampy na pylonach i poświata z dołu
  for (const [x, s] of [[306, 1], [1098, -1]]) {
    const X = x + s * (s > 0 ? 74 : 60), Y = 104; K.rod(V(x + s * 30, Y + 34, z0 + 4), V(X, Y + 34, z0 + 20), 3.5, 'zelazo', { v: 0 });
    K.add(new K.T.ConeGeometry(21, 16, 24, 1), 'zelazo', { p: V(X, Y + 25, z0 + 20), v: 0.3 }); K.add(new K.T.CapsuleGeometry(8.5, 12, 8, 18), 'lampa', { p: V(X, Y + 4, z0 + 20), v: 0, cast: false });
    for (let i = 0; i < 5; i++) { const a = i * Math.PI * 0.4 + 0.3, q = V(Math.cos(a) * 13, 0, Math.sin(a) * 13 + z0 + 20); K.rod(V(X, Y + 19, 0).add(q), V(X, Y - 11, 0).add(q), 1.5, 'zelazo', { v: 0, cast: false }); }
    K.rod(V(X, Y - 13, z0 + 20), V(X, Y - 10, z0 + 20), 14.5, 'zelazo', { v: 0 }); K.light(V(X, Y, z0 + 40), 400, 0.62, '#7fa6dc');
  }
  for (const x of [60, 420, 702, 1000, 1340]) K.light(V(x, -330, -120), 420, 0.8, '#5f93cc');
  for (const [X, Y] of [[10, 300], [0, 820], [1420, 260], [1430, 820], [1400, 1050], [840, 1075], [200, 1078]]) { const p = at(X, Y); K.light(V(p.x, -260, p.z + 40), 460, 0.8, '#5f93cc'); }

  // --- brzegi: gruz, kości, kotwy na dole
  for (const [X, Y, n] of [[180, 300, 5], [1170, 318, 4], [120, 690, 5], [1190, 900, 5], [700, 965, 5], [380, 232, 4], [1020, 232, 4]]) { const p = at(X, Y); for (let i = 0; i < n; i++) K.lump(p.x + K.rnd(-24, 24), 2, p.z + K.rnd(-14, 14), K.rnd(4, 10), 'ciosy'); }
  for (const [X, Y, s] of [[1222, 296, 11], [110, 640, 0], [1040, 975, 11]]) G.litter(at(X, Y), 3, 22, { skull: s });
  for (const [X, Y, tx] of [[150, 900, -50], [1312, 838, 60]]) { const p = at(X, Y); O.anchor(p.x, p.z); O.cable(V(p.x, 20, p.z), V(p.x + tx, -260, p.z + 330), 12.5, -20); }
}
