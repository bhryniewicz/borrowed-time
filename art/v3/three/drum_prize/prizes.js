// Pokazy wygranych wielkiego bębna: jedna scena na nagrodę, update(t) – czysta funkcja czasu (30 kl./s).
// Zdarzenia (s) idą do manifestu: `hit` – kulminacja (wstrząs, błysk), `out` – początek wyjścia (tu wskakuje klik),
// `still` – klatka dla „Ogranicz ruch”, `hold` – klatka, na której schemat stoi, póki rysuje się tusz.
import * as K from './prizekit.js';
import * as M from './models.js';
const { THREE, add, grp, mat, box, ball, tube, seg, lerp, clamp, smooth, outC, inC, backOut, wob, Drops, rng } = K;

const out = (g, t, a, b) => {  // wyjście: przysiad i zapadnięcie w punkt
  const u = seg(t, a, b);
  g.scale.setScalar(u <= 0 ? 1 : u < 0.3 ? 1 + 0.1 * (u / 0.3) : 1.1 * (1 - ((u - 0.3) / 0.7) ** 2) + 0.001);
  return u;
};
const land = (g, t) => { const w = wob(t + 0.03, 4, 12) * 0.12; g.scale.x *= 1 + w; g.scale.y *= 1 - w; };
const star = (parent, k = 'B') => {  // czteroramienny błysk
  const g = grp(parent), m = mat(k, K.FX + 1, { flat: true });
  add(g, box(2, 34, 1, 0.1), m); add(g, box(34, 2, 1, 0.1), m); add(g, box(6, 6, 1, 0.1), m);
  return g;
};
const glint = (name) => { const m = mat('B', K.FX, { flat: true }); m.uniforms.over.value = K.TOK.indexOf(name); return m; };  // płaska barwa po nazwie tokenu
const ring = (parent, k, dither) => add(parent, new THREE.RingGeometry(0.93, 1, 72), mat(k, K.FX, { flat: true, dither }));

// strumienie: każdy to sznur kropli o tej samej drodze i coraz późniejszym starcie (łuk chlustu); aim(i) → [kąt/π, prędkość]
const jets = (r, n, t0, len, aim, p, z = 1) => [...Array(n)].flatMap((_, i) => {
  const [a, s] = aim(i), w = 3 + r() * 3.4, d = r() * 0.04, vz = (r() - 0.3) * 60 * z, life = 0.5 + r() * 0.25;
  return [...Array(len)].map((__, j) => ({ p: [p[0] + (r() - 0.5) * 2, p[1] + (r() - 0.5) * 2, p[2]],
    v: [Math.cos(a * Math.PI) * s * (1 - j * 0.014), Math.sin(a * Math.PI) * s * (1 - j * 0.014), vz],
    t0: t0 + d + j * 0.011, r: w * (j ? 0.62 + 0.3 * Math.sin(j * 1.3 + i) ** 2 : 1.15) * (1 - j / len * 0.45), life }));
});

function blood() {
  const scene = new THREE.Scene(), g = grp(scene, 0, 4), T = { hit: 0.7, out: 1.3, end: 1.5 };
  const v = M.vise(g), h = M.heart(g), r = rng(7);
  g.rotation.set(0.10, 0, 0);
  h.g.position.x = 1;
  const gush = [...jets(r, 17, T.hit, 15, (i) => [0.5 + (i / 16 - 0.5) * 0.92, 120 + r() * 95], [0, 12, 10]),
    ...jets(r, 5, T.hit + 0.10, 22, (i) => [0.5 + (i / 4 - 0.5) * 0.2, 175 + r() * 40], [0, 8, 12])];
  for (let i = 0; i < 80; i++) {  // luźne krople
    const a = (0.5 + (r() - 0.5) * 1.15) * Math.PI, s = 60 + r() * 170;
    gush.push({ p: [(r() - 0.5) * 12, 6 + r() * 14, 8 + r() * 6], v: [Math.cos(a) * s, Math.sin(a) * s, (r() - 0.35) * 60],
      t0: T.hit + r() * 0.04, r: 1 + r() ** 2 * 3.4, life: 0.5 + r() * 0.35 });
  }
  const id = K.newPart(), red = mat(K.RED, id), drops = new Drops(scene, red, gush, { g: 330, stretch: 0.007 });
  const leak = new Drops(scene, red, [...Array(26)].map((_, i) => ({ p: [(i % 2 ? 1 : -1) * (15 + r() * 3), 14 - r() * 20, 14],
    v: [(i % 2 ? 1 : -1) * r() * 26, r() * 40, 20], t0: 0.2 + i * 0.019, r: 0.9 + r() * 1.3, life: 0.4 })), { g: 330 });
  const meat = new Drops(scene, red, [...Array(12)].map(() => ({ p: [(r() - 0.5) * 16, 4 + r() * 10, 12],
    v: [(r() - 0.5) * 190, 60 + r() * 130, 40], t0: T.hit, r: 2.4 + r() * 2.6, life: 0.75, m: mat(K.RED) })), { g: 360, spin: true, geo: box(2, 1.5, 1.6, 0.4) });
  const pools = [-1, 1].map((q) => {  // krew spływa po szczękach
    const p = grp(v.jaws[(q + 1) / 2], 0, 21, 12.8), m = mat('Dr');
    return [-4, 0.5, 4.6].map((x, i) => { const s = add(p, box(3 + (i % 2) * 1.4, 1, 1.6, 0.5), m, x, 0, 0); s.userData.l = [26, 38, 18][i]; return s; });
  }).flat();
  const cap = v.jaws.map((j) => add(j, box(16, 7, 27, 3), mat(K.RED), 0, 20.5, 0));
  return { T, scene, update(t) {
    const turns = [0.10, 0.28, 0.46].reduce((s, a) => s + smooth(seg(t, a, a + 0.14)), 0);  // trzy szarpnięcia korbą
    const sq = turns / 3, b = t - T.hit, hit = b >= 0;
    v.bar.rotation.x = -turns * 2.2 - (hit ? outC(seg(b, 0, 0.3)) * 5 : 0);
    const gap = 27 - sq * 7 - (hit ? backOut(seg(b, 0, 0.12)) * 8.5 : 0);
    v.jaws[1].position.x = gap + 1; v.jaws[0].position.x = -gap + 1;
    v.screw.scale.x = 1;
    const sh = hit ? 0 : sq * Math.sin(t * 90) * 0.9, bulge = seg(t, 0.55, T.hit);
    h.g.scale.set(1 - sq * 0.27, 1 + sq * 0.16 + bulge * 0.07, 1 + sq * 0.35 + bulge * 0.15);
    h.g.position.set(1 + sh, 3 + sq * 3, sq * 6);
    h.whole.visible = !hit;
    K.setColor(h.red, t > T.hit - 0.07 && !hit ? 'B' : null);
    h.tubes.visible = !hit;
    h.halves.forEach((q, i) => {
      const s = i ? 1 : -1, u = b;
      q.visible = hit && b < 0.62;
      q.position.set(s * (6 + 78 * u), 14 + 120 * u - 240 * u * u, 10 + 60 * u);
      q.rotation.set(u * 3, 0, -s * u * 5);
      q.scale.setScalar(0.9 - 0.55 * seg(b, 0.12, 0.62));
    });
    cap.forEach((c) => { c.visible = hit; });
    pools.forEach((p, i) => { const l = p.userData.l * outC(seg(b, 0.05 + (i % 3) * 0.06, 0.55)); p.visible = l > 1; p.scale.y = Math.max(l, 0.01); p.position.y = 2 - l / 2; });
    const s = out(g, t, T.out, T.end);
    land(g, t);
    g.position.y = 4 - wob(b, 7, 9) * 4;
    leak.at(t); drops.at(t, inC(s), [0, 0, 20]); meat.at(t, inC(s), [0, 0, 20]);
  } };
}

// Monety (skórka `coins`): stojąca moneta wyskakuje i wiruje, wbija się w stos – stos wybucha monetami.
function coins() {
  const scene = new THREE.Scene(), g = grp(scene, 0, 0), T = { hit: 0.7, out: 1.3, end: 1.5 }, r = rng(17);
  const c = M.pile(g), home = c.lying.map((l) => l.position.clone()), top0 = c.top.position.clone();
  c.lying.forEach((l) => l.traverse((m) => { if (m.isMesh) m.material.uniforms.tone.value *= 0.72; }));
  const fly = [...Array(16)].map((_, i) => {  // duże monety ze znakiem firmy
    const a = (0.5 + (i / 15 - 0.5) * 1.05 + (r() - 0.5) * 0.06) * Math.PI, s = 120 + r() * 85;
    return { m: M.coin(scene, 6.5 + r() * 4), v: [Math.cos(a) * s, Math.sin(a) * s], z: 24 + i * 4, w: [6 + r() * 12, 4 + r() * 10], life: 0.62 + r() * 0.3, t0: T.hit + r() * 0.05 };
  });
  const gold = [...Array(6)].map(() => K.paint('gold', K.newPart(), 1.35));
  const small = new Drops(scene, null, [...Array(80)].map((_, i) => { const a = (0.5 + (r() - 0.5) * 1.25) * Math.PI, s = 70 + r() * 170;
    return { p: [(r() - 0.5) * 50, -8 + r() * 10, 6], v: [Math.cos(a) * s, Math.sin(a) * s, (r() - 0.4) * 60], t0: T.hit + r() * 0.12, r: 1.8 + r() * 2.2, life: 0.5 + r() * 0.35, m: gold[i % 6] }; }),
  { g: 330, spin: true, geo: K.cyl(1, 0.34, 20) });
  const rays = grp(scene, 0, -10, -60), rm = [mat('b', K.FX, { flat: true, dither: 0.25 }), mat('B', K.FX, { flat: true, dither: 0.25 })];
  const fan = [...Array(11)].map((_, i) => { const s = new THREE.Shape(), w = i % 2 ? 4 : 8;
    s.moveTo(-1, 0); s.lineTo(1, 0); s.lineTo(w, 125); s.lineTo(-w, 125);
    const m = add(rays, new THREE.ShapeGeometry(s), rm[i % 2], 0, 0, -i * 0.1); m.rotation.z = (i - 5) * 0.25; return m; });
  const st = star(scene), st2 = star(scene), rg = ring(scene, 'B', 0.5);
  return { T, scene, update(t) {
    const b = t - T.hit, hit = b >= 0, up = seg(t, 0.12, T.hit), u = out(g, t, T.out, T.end), s = inC(u);
    land(g, t);
    g.position.y = -wob(b, 7, 9) * 4;
    // stojąca moneta: przysiad, skok z obrotem, wbicie w stos i jeszcze jeden, mniejszy obrót
    const h = up > 0 && !hit ? Math.sin(Math.PI * up ** 0.8) * 20 : 0;
    c.top.position.set(top0.x, top0.y + h - 1.2 * smooth(seg(t, 0.04, 0.12)) * (1 - up) + (hit ? outC(seg(b, 0, 0.16)) * 7 - wob(b, 3, 6) * 3 : 0), top0.z);
    c.top.rotation.y = smooth(up) * Math.PI * 4 + (hit ? wob(b, 2.4, 5) * 0.5 : 0);
    c.lying.forEach((l, i) => {  // stos drży, w kulminacji rozskakuje się i zjeżdża
      const q = home[i], a = hit ? wob(b + 0.03 * (i % 3), 5, 7) : 0, dx = q.x * 0.10;
      l.position.set(q.x + dx * outC(seg(b, 0, 0.2)), q.y + Math.abs(a) * (5 + (i % 4)) + (hit ? 0 : Math.abs(Math.sin(t * 60 + i)) * 0.35 * up), q.z);
      l.rotation.z = a * (i % 2 ? 0.35 : -0.35);
    });
    fly.forEach((f, i) => {
      const a = t - f.t0;
      f.m.visible = a >= 0 && a < f.life;
      if (!f.m.visible) return;
      const x = f.v[0] * a, y = 4 + f.v[1] * a - 165 * a * a, k = Math.min(1, (f.life - a) / 0.16) * clamp((100 - Math.abs(x)) / 14) * clamp((72 - y) / 10);
      f.m.position.set(lerp(x, 0, s), lerp(y, 0, s), f.z);
      f.m.rotation.set(a * f.w[0], a * f.w[1], a * 3 * (i % 2 ? 1 : -1));
      f.m.scale.setScalar(k * (1 - s * 0.7) + 0.001);
    });
    small.at(t, s, [0, 0, 20]);
    rays.visible = hit && t < T.out + 0.05;
    fan.forEach((m, i) => { const k = backOut(seg(b, 0, 0.14)) * (1 - seg(t, 1.12, T.out + 0.05)); m.scale.set(k * (0.7 + 0.3 * Math.sin(t * 9 + i * 1.7)) + 0.001, k * (0.8 + 0.2 * Math.sin(t * 7 + i)) + 0.001, 1); });
    const e = seg(b, 0, 0.32); rg.visible = e > 0 && e < 1; rg.scale.setScalar(24 + 60 * outC(e)); rg.position.set(0, -6, -14);
    st.visible = hit && b < 0.3; st.position.set(-10, 24, 60); st.scale.setScalar(1.2 * Math.sin(seg(b, -0.02, 0.3) * Math.PI) + 0.01); st.rotation.z = b * 3;
    st2.visible = b > 0.14 && b < 0.4; st2.position.set(30, -12, 60); st2.scale.setScalar(0.7 * Math.sin(seg(b, 0.14, 0.4) * Math.PI) + 0.01);
  } };
}

function souls() {
  const scene = new THREE.Scene(), g = grp(scene, 0, 0), T = { hit: 0.42, out: 1.34, end: 1.54 };
  const c = M.briefcase(g), r = rng(5);
  const beams = grp(scene, 0, 0, -30), bm = [mat('g', K.FX, { flat: true, dither: 0.5 }), mat('G', K.FX, { flat: true, dither: 0.5 }), mat('g', K.FX, { flat: true, dither: 0.25 })];
  const rays = [...Array(9)].map((_, i) => {
    const s = new THREE.Shape(), a = (i - 4) * 0.21;
    s.moveTo(-1.5, 0); s.lineTo(1.5, 0); s.lineTo(9 - (i % 2) * 4, 130); s.lineTo(-9 + (i % 2) * 4, 130);
    const m = add(beams, new THREE.ShapeGeometry(s), bm[i % 2 ? 0 : 2], (i - 4) * 7, 0, i);
    m.rotation.z = -a;
    return m;
  });
  const wisps = [...Array(6)].map((_, i) => {  // ten sam duszek co na bębnach i w liczniku
    const s = [1, 0.9, 0.8, 0.95, 1.25, 0.8][i], w = M.ghost(scene, 12.5 * s);
    return { w, x0: (i - 2.5) * 11, a: [-62, 34, -26, 64, -4, 12][i], h: [50, 62, 70, 46, 64, 38][i], t0: [0.02, 0.07, 0.13, 0.17, 0.0, 0.24][i], ph: i * 1.7, z: i * 5, q: i % 2 ? -1 : 1 };
  });
  const motes = new Drops(scene, null, [...Array(60)].map(() => ({ p: [(r() - 0.5) * 66, 4, (r() - 0.5) * 16], v: [(r() - 0.5) * 70, 50 + r() * 120, 0],
    t0: T.hit + r() * 0.6, r: 0.8 + r() * 0.9, life: 0.4 + r() * 0.3, m: mat(r() > 0.5 ? 'G' : r() > 0.5 ? 'B' : 'g', K.FX, { flat: true }) })), { g: 20, geo: box(1.6, 1.6, 1.6, 0.1), stretch: 0 });
  return { T, scene, update(t) {
    const b = t - T.hit, open = backOut(seg(b, 0, 0.16), 1.2), shut = inC(seg(t, 1.2, T.out));
    const rat = t < T.hit ? seg(t, 0.12, T.hit) : 0;  // teczka się trzęsie, coś jest w środku
    const u = out(g, t, T.out, T.end);
    land(g, t);
    g.rotation.set(0.10 + 0.26 * (open - shut), 0, Math.sin(t * 80) * 0.035 * rat);
    g.position.set(0, -12 * smooth(seg(t, 0.2, T.hit)) + 12 * shut + Math.abs(Math.sin(t * 40)) * 3 * rat - wob(b, 6, 9) * 4, 0);
    c.lid.rotation.x = -(0.10 * rat * Math.abs(Math.sin(t * 47)) + 1.75 * (open - shut));
    c.clasps.forEach((k, i) => { const o = outC(seg(t, 0.24 + i * 0.08, 0.32 + i * 0.08)) * (1 - shut); k.rotation.x = o * 1.5; k.position.y = 11 - o * 5; });
    c.sk.jaw.rotation.x = 0.4 * rat;
    c.sk.eyes.forEach((e) => { e.scale.setScalar(2.3 + rat * 1.6); });
    c.glow.visible = b > -0.1 && t < T.out;
    const on = outC(seg(b, 0, 0.12)) * (1 - shut);
    beams.visible = on > 0.02;
    beams.position.y = g.position.y;
    rays.forEach((q, i) => { q.scale.set(on * (0.8 + 0.4 * Math.sin(t * 13 + i * 2)), on * (0.8 + 0.2 * Math.sin(t * 9 + i)), 1); q.rotation.z = -((i - 4) * 0.21 + 0.05 * Math.sin(t * 5 + i)); });
    wisps.forEach((w) => {
      const a = b - w.t0, back = inC(seg(t, 1.1, T.out - 0.02));  // na koniec teczka wciąga je z powrotem
      w.w.visible = a > 0 && back < 1;
      if (!w.w.visible) return;
      const path = (q) => {
        const e = outC(clamp(q / 0.62)) * (1 - back), s = Math.sin(q * 9 + w.ph) * 6 * e;
        return [lerp(w.x0, w.a, e ** 1.5) + s, g.position.y + 2 + w.h * e + Math.sin(q * 6 + w.ph) * 2, 8 + 10 * e];
      };
      const p = path(a), p1 = path(Math.max(a - 0.05, 0)), k = Math.min(1, 0.25 + a * 6) * (1 - back * 0.75), pull = clamp((p[1] - p1[1]) / 9);
      w.w.position.set(p[0], p[1], p[2] + w.z);
      w.w.scale.set(w.q * k * (1 - pull * 0.22), k * (1 + pull * 0.35), k * 0.5);  // wyrywa się w górę – wydłuża się
      w.w.rotation.z = clamp((p1[0] - p[0]) * 0.05, -0.5, 0.5) + Math.sin(t * 9 + w.ph) * 0.13;
    });
    motes.at(t, inC(u), [0, 0, 20]);
  } };
}

function sand() {
  const scene = new THREE.Scene(), T = { hit: 1.06, out: 2.44, end: 2.64 };  // out − hit = 1,38 s: gra nie zatrzymuje taśmy na podpis
  const PY = 122, piv = grp(scene, 0, PY), w = M.watch(piv), all = grp(piv);
  const links = M.chain(all, 14), arc = grp(w.g), r = rng(9);
  const st = star(w.g), st2 = star(w.g);
  // złoty pył: osypuje się z koperty, gdy zegarek się buja, i strząsa się przy zatrzymaniu – powoli opada i migocze
  const dust = [...Array(120)].map((_, i) => {
    const shake = i >= 38, x = -100 + r() * 164, big = r() < 0.2;
    const m = grp(scene), k = glint(['gold', 'gold+bone', 'gold-dark+gold', 'gold'][i % 4]);
    if (big) { add(m, box(0.9, 5.4, 0.4, 0.05), k); add(m, box(5.4, 0.9, 0.4, 0.05), k); } else add(m, box(1.4, 1.4, 0.4, 0.05), k);
    return { m, x, y: 48 - r() * 78, z: r() < 0.8 ? -26 : 24, t0: shake ? T.hit + r() * 0.85 - 0.02 : 0.3 + r() * 0.75, life: 0.7 + r() * 0.7,
      fall: 20 + r() * 26, drift: (r() - 0.5) * 9, sway: r() * 6.28, k: big ? 1 + r() * 0.5 : 0.9 + r() * 0.9, big };
  });
  return { T, scene, update(t) {
    const b = t - T.hit, u = seg(t, T.out, T.end);
    // wahadło: rozbujanie, dwa wychylenia, stop w kulminacji
    const amp = 0.27 * smooth(seg(t, 0.03, 0.25)) * (1 - smooth(seg(t, 0.82, T.hit)));
    piv.rotation.z = amp * Math.sin((t - 0.03) * 8.2) + wob(b, 5, 8) * 0.03 + 0.022 * smooth(seg(b, 0.25, 0.7)) * Math.sin((b - 0.25) * 5.2);
    w.g.position.y = -PY;
    w.g.rotation.set(0.05, -amp * 2.2 * Math.cos((t - 0.03) * 8.2), 0);
    const k = seg(t, 0.16, T.hit), back = 1.1 * k * k * k * 6.2832 * 5;  // wskazówki cofają się coraz szybciej
    w.hands[1].rotation.z = -1.05 + back; w.hands[0].rotation.z = 0.96 + back / 5; w.hands[2].rotation.z = 0.9 + back * 1.7;  // 10:10 jak na symbolu
    w.lid.rotation.y = 1.02 - amp * 0.7 * Math.sin((t - 0.03) * 8.2) - wob(b, 4, 6) * 0.3;
    if (b >= 0) { w.hands.forEach((h, i) => { h.rotation.z = wob(b, 9, 14) * 0.5 * (i + 1); }); w.hands[2].rotation.z -= Math.floor(Math.max(b - 0.2, 0) / 0.3 + 0.001) * Math.PI / 30; }
    // łańcuch spada z góry ekranu, na końcu zostaje porwany w górę
    links.forEach((l, i) => { const a = seg(t, 0.0, 0.10); l.position.y = -PY + 46 + i * 6.2 + (1 - outC(a)) * 110 + inC(u) * 130; l.visible = true; });
    const s = u <= 0 ? 1 : u < 0.3 ? 1 + 0.1 * u / 0.3 : 1.1 * (1 - ((u - 0.3) / 0.7) ** 2) + 0.001;
    const pop = 1 + wob(b, 4, 9) * 0.22, w0 = wob(t + 0.03, 4, 12) * 0.12;
    w.g.scale.set(s * pop * (1 + w0), s * pop * (1 - w0), s * pop);
    w.g.scale.multiplyScalar(1.42);
    // błysk koperty
    st.visible = b >= 0 && b < 0.3; st.position.set(-15, 15, 14); st.scale.setScalar(1.5 * Math.sin(seg(b, -0.02, 0.3) * Math.PI) + 0.01); st.rotation.z = b * 3;
    st2.visible = b > 0.1 && b < 0.33; st2.position.set(17, -9, 14); st2.scale.setScalar(0.8 * Math.sin(seg(b, 0.1, 0.33) * Math.PI) + 0.01);
    dust.forEach((d) => {
      const a = t - d.t0, e = a / d.life;
      d.m.visible = a >= 0 && e < 1;
      if (!d.m.visible) return;
      d.m.position.set(d.x + d.drift * a + Math.sin(a * 5 + d.sway) * 1.6, d.y - d.fall * a - 14 * a * a, d.z);
      const tw = d.big ? 0.45 + 0.55 * Math.abs(Math.sin(a * 9 + d.sway)) : 1;
      d.m.scale.setScalar(d.k * tw * Math.min(1, e * 8, (1 - e) * 3) * (1 - u) + 0.001);
    });
    K.setColor(w.disc.material, b >= 0 && b < 0.05 ? 'B' : null);
  } };
}

function schematic() {
  const scene = new THREE.Scene(), g = grp(scene, 0, 0), T = { hit: 0.3, open: 0.86, hold: 1.1, out: 1.2, end: 1.5 };
  const SW = 100, SH = 76, TOP = 38, r = rng(3);
  const tex = K.decal(SW, SH, (s) => {
    for (let y = 0; y < SH; y++) for (let x = 0; x < SW; x++) {
      const edge = Math.min(x, SW - 1 - x), e = SH - 1 - y, tear = [0, 1, 1, 2, 1, 0, 0, 1, 3, 2, 1, 0, 0, 1, 2, 1][((x >> 1) + (x >> 4)) % 16];
      const side = [0, 0, 1, 1, 0, 1, 0, 0, 0, 1, 2, 1, 0][((y >> 1) * 3 + (x > 50 ? 5 : 0)) % 13];
      let c = 'B';
      if (edge < side || e < tear) c = ' ';
      else if (edge === side || e === tear || e === tear + 1) c = 'b';
      else if (y > 9 && (x % 10 === 5 || y % 10 === 4)) c = 'b';
      else if (y >= 4 && y < 9 && edge > 4) c = y === 8 ? 'A' : 'a';  // pasek druku (bez napisów)
      s(x, y, c);
    }
    for (const [x, y, n] of [[8, 14, 12], [8, 17, 8], [80, 62, 12], [84, 65, 8], [8, 65, 14]]) K.line(s, x, y, x + n, y, 'F');  // dopiski kreślarza
    for (const [x, y] of [[70, 40], [76, 52], [22, 58]]) for (let i = 0; i < 7; i++) s(x + r() * 4, y + r() * 4, 'b');
  });
  // arkusz rozwijany z góry: każda klatka to siatka przycięta do długości + wałek na dole
  const sheetM = mat('B', K.newPart(), { map: tex, flat: true }), sheet = add(g, new THREE.PlaneGeometry(1, 1), sheetM);
  const rollM = mat(K.CLOTH), roll = add(g, K.cyl(1, SW - 2, 28), rollM);
  roll.rotation.z = Math.PI / 2;
  const caps = [-1, 1].map((q) => { const c = grp(g), id = K.newPart(); add(c, K.cyl(1, 5, 24), mat(K.BONE, id)).rotation.z = Math.PI / 2; add(c, K.cyl(0.5, 0.6, 20), mat('D', id, { flat: true }), q * 2.6).rotation.z = Math.PI / 2; return c; });
  // pył z papieru spod wałka, gdy zwój uderza i się rozwija
  const puff = new Drops(g, null, [...Array(34)].map((_, i) => { const q = i % 2 ? 1 : -1; return { p: [q * (8 + r() * 42), TOP - 6 - r() * 5, -8],
    v: [q * (12 + r() * 60), 8 + r() * 46, 0], t0: T.hit + r() * 0.05, r: 0.5 + r() * 0.8, life: 0.3 + r() * 0.35, m: mat('BbFb'[i % 4], K.FX, { flat: true }) }; }),
  { g: 120, geo: box(1.8, 1.8, 1.8, 0.1) });
  return { T, scene, update(t) {
    const b = t - T.hit, wind = seg(t, T.out, T.out + 0.2);
    let len = lerp(3, SH, smooth(seg(t, T.hit + 0.06, T.open - 0.1))) + wob(t - T.open + 0.1, 5, 10) * 2;
    len = Math.max(3, Math.min(SH, len) * (1 - inC(wind)));
    const geo = sheet.geometry, p = geo.attributes.position, uv = geo.attributes.uv, y1 = TOP - len;
    [[-SW / 2, TOP, 0, 1], [SW / 2, TOP, 1, 1], [-SW / 2, y1, 0, 1 - len / SH], [SW / 2, y1, 1, 1 - len / SH]].forEach((q, i) => { p.setXYZ(i, q[0], q[1], 0); uv.setXY(i, q[2], q[3]); });
    p.needsUpdate = uv.needsUpdate = true;
    geo.computeBoundingSphere();
    const left = 1 - len / SH, rad = 1.6 + 7.4 * Math.sqrt(left), flat = left < 0.004;
    roll.visible = !flat; caps.forEach((c, i) => { c.visible = !flat; c.position.set((i ? 1 : -1) * (SW / 2 + 1), y1, rad * 0.5); c.rotation.x = len * 0.14; c.scale.set(1, rad + 1.4, rad + 1.4); });
    roll.position.set(0, y1, rad * 0.5); roll.scale.set(rad, 1, rad);
    puff.at(t);
    const u = out(g, t, T.out + 0.12, T.end);
    if (t < 0.3) land(g, t);
    // zwój podskakuje i uderza (hit), potem wjeżdża na górę kompozycji i się rozwija
    const h = seg(t, 0.1, T.hit), hop = 20 * (h < 0.6 ? outC(h / 0.6) : 1 - ((h - 0.6) / 0.4) ** 2);
    const mid = 1 - smooth(seg(t, T.hit + 0.06, T.open - 0.1)), rew = inC(wind);
    g.position.set(0, -TOP * mid * 0.9 - TOP * rew * 0.9 + hop - wob(b, 8, 9) * 5, 0);
    g.rotation.z = -0.07 * hop / 20 + wob(b, 6, 9) * 0.05;
    void u;
  } };
}

function jackpot() {
  const scene = new THREE.Scene(), g = grp(scene, 0, -6), T = { hit: 0.62, out: 2.2, end: 2.45 };
  const m = M.boss(g), r = rng(21), eyes = m.sk.eyes;
  const glare = [-1, 1].map((q) => { const e = grp(m.head, q * 8.3, -1.3, 28), rays = [];
    for (let i = 0; i < 4; i++) rays.push(add(e, box(i % 2 ? 2 : 2.4, [58, 15, 9, 15][i], 1, 0.1), mat(i % 2 ? 'r' : 'R', K.FX, { flat: true })));
    add(e, ball(3.6), mat('B', K.FX + 1, { flat: true }), 0, 0, 2);
    rays.forEach((a, i) => { a.rotation.z = i * 0.785 + (i % 2 ? 0 : 1.57); });
    return e; });
  const cone = [mat('r', K.FX, { flat: true, dither: 0.5 }), mat('D', K.FX, { flat: true, dither: 0.5 })];
  const fan = grp(scene, 0, 2, -60), spokes = [...Array(16)].map((_, i) => { const s = new THREE.Shape(), w = i % 2 ? 7 : 11;
    const an = i / 16 * 6.2832 - 0.3, L = Math.min(100 / Math.max(Math.abs(Math.sin(an)), 0.01), 72 / Math.max(Math.abs(Math.cos(an)), 0.01));
    s.moveTo(-1, 20); s.lineTo(1, 20); s.lineTo(w * L / 130, L); s.lineTo(-w * L / 130, L);
    const q = add(fan, new THREE.ShapeGeometry(s), cone[i % 2], 0, 0, -i * 0.1); q.rotation.z = i / 16 * 6.2832; return q; });
  const red = mat(K.RED), burst = [];
  burst.push(...jets(r, 20, T.hit, 12, (i) => [i / 10, 165 + r() * 80], [0, 0, -14], 0.4));
  for (let i = 0; i < 90; i++) { const a = r() * 6.2832, s = 70 + r() * 190; burst.push({ p: [Math.cos(a) * 20, Math.sin(a) * 16, -20 + r() * 50], v: [Math.cos(a) * s, Math.sin(a) * s * 0.8 + 50, (r() - 0.4) * 90],
    t0: T.hit + r() * 0.05, r: 1.2 + r() ** 2 * 4, life: 0.5 + r() * 0.5 }); }
  const rain = [];
  for (let i = 0; i < 150; i++) rain.push({ p: [(r() - 0.5) * 212, 92, (r() - 0.62) * 90], v: [-8 + r() * 6, -70 - r() * 50, 0], t0: 0.86 + r() * 1.0, r: 1 + r() * 1.7, life: 0.85 });
  const bones = [...Array(26)].map((_, i) => ({ p: [(r() - 0.5) * 20, -2, 20], v: [(r() - 0.5) * 230, 90 + r() * 150, 30], t0: T.hit + 0.02 + (i % 5) * 0.02, r: 1.6 + r() * 1.5, life: 1.0, m: mat(i % 3 ? K.BONE : K.STEELB) }));
  const dB = new Drops(scene, red, burst, { g: 300 }), dR = new Drops(scene, red, rain, { g: 200, stretch: 0.012 }), dK = new Drops(scene, red, bones, { g: 330, spin: true, geo: box(3.2, 1.3, 1.3, 0.4) });
  const rg = ring(scene, 'R', 0.75), rg2 = ring(scene, 'r', 0.5);
  return { T, scene, update(t) {
    const b = t - T.hit, u = out(g, t, T.out, T.end), hit = b >= 0;
    land(g, t);
    // głowa pochyla się w cień i wyjeżdża na widza
    const dip = smooth(seg(t, 0.08, 0.34)) * (1 - smooth(seg(t, 0.40, T.hit))), come = smooth(seg(t, 0.38, T.hit + 0.02));
    const big = 1 + 0.42 * come + wob(b, 3.5, 6) * 0.16;
    g.scale.multiplyScalar(big);
    m.head.rotation.x = dip * 0.65 - come * 0.05 + (hit ? Math.sin(b * 21) * 0.09 * (1 - seg(b, 0.7, 1.2)) : 0);
    m.head.rotation.z = hit ? Math.sin(b * 6.2) * 0.07 * (1 - seg(b, 0.9, 1.5)) : 0;
    m.head.position.set(0, 8 - dip * 9 + come * 3, 6 + dip * 6 + come * 16);
    // śmiech: szczęka kłapie
    m.sk.jaw.rotation.x = hit ? 0.18 + 0.36 * Math.abs(Math.sin(b * 10.5)) * (1 - seg(b, 0.9, 1.35)) : 0;
    m.sk.jaw.position.y = M.JAW - (hit ? 3.5 * Math.abs(Math.sin(b * 10.5)) * (1 - seg(b, 0.9, 1.35)) + 1 : 0);
    const dark = t > 0.12 && t < T.hit - 0.1, lit = t >= T.hit - 0.1;
    eyes.forEach((e) => { K.setColor(e.material, dark ? 'S' : null); e.scale.setScalar(dark ? 1.4 : lit ? 3.6 + Math.sin(t * 30) * 0.4 : 2.3); });
    const ga = t - (T.hit - 0.1);
    glare.forEach((e, i) => { const k = ga < 0 ? 0 : Math.max(1.5 * Math.sin(seg(ga, 0, 0.32) * Math.PI), 0); e.visible = k > 0.05; e.scale.setScalar(k + 0.001); e.rotation.z = ga * 0.5 * (i ? 1 : -1); });
    fan.visible = hit && t < T.out; fan.rotation.z = -b * 0.2;
    spokes.forEach((q, i) => { const k = backOut(seg(b, 0, 0.16)) * (1 - 0.35 * seg(b, 0.3, 0.9)) * (1 - seg(t, 1.95, T.out)); q.scale.set(k * (0.75 + 0.25 * Math.sin(t * 8 + i * 1.7)) + 0.001, 0.7 + 0.3 * k, 1); });
    [rg, rg2].forEach((q, i) => { const e = seg(b, i * 0.06, 0.4 + i * 0.05); q.visible = e > 0 && e < 1; q.scale.setScalar(30 + 60 * outC(e)); q.position.z = -30; });
    const s = inC(u);
    dB.at(t, s); dR.at(t, s); dK.at(t, s);
    g.position.y = -6 - come * 4 - wob(b, 9, 8) * 5;
  } };
}

// Ocalony: skute dłonie szarpią łańcuch, łańcuch pęka, dłonie składają się do modlitwy – zielone światło łaski i iskierki w górę.
function survivor() {
  const scene = new THREE.Scene(), T = { snap: 0.46, hit: 0.9, out: 2.28, end: 2.48 }, r = rng(31);
  const g = grp(scene, 0, 0), turn = grp(g, 0, 2);
  turn.scale.setScalar(0.96);
  turn.rotation.set(0.10, 0.62, 0);
  const side = [-1, 1].map((q) => {
    const arm = grp(turn), h = M.hand(arm, q), low = grp(arm, q * 5.5, -27, -1);
    const sl = M.sleeve(low, q > 0 ? 5 : 11), cf = grp(arm, q * 5.6, -22, -1);
    M.cuff(cf);
    return { q, arm, h, low, sl, cf };
  });
  const N = 9, links = [...Array(N)].map((_, i) => ({ g: M.link(turn, i % 2), v: [(i - 4) * 26 + (r() - 0.5) * 40, 60 + r() * 80, 40 + r() * 50], w: [(r() - 0.5) * 24, (r() - 0.5) * 24] }));
  const chip = new Drops(scene, null, [...Array(34)].map((_, i) => { const a = r() * 6.2832, s = 60 + r() * 130;
    return { p: [0, -22, 34], v: [Math.cos(a) * s, Math.sin(a) * s + 30, 0], t0: T.snap, r: 0.6 + r() * 0.8, life: 0.22 + r() * 0.3, m: mat('BbFB'[i % 4], K.FX, { flat: true }) }; }),
  { g: 260, geo: box(1.8, 1.8, 1.8, 0.1) });
  const bm = [mat('g', K.FX, { flat: true, dither: 0.5 }), mat('g', K.FX, { flat: true, dither: 0.25 }), mat('G', K.FX, { flat: true, dither: 0.25 })];
  const fan = grp(scene, 0, 6, -70), rays = [...Array(13)].map((_, i) => {
    const s = new THREE.Shape(), a = (i - 6) * 0.235, L = Math.min(84 / Math.max(Math.cos(a), 0.01), 126), w = (i % 2 ? 5 : 9) * L / 100;
    s.moveTo(-1.5, 0); s.lineTo(1.5, 0); s.lineTo(w, L); s.lineTo(-w, L);
    const m = add(fan, new THREE.ShapeGeometry(s), bm[i % 3], 0, 0, -i * 0.1);
    m.rotation.z = -a;
    return { m, a };
  });
  // iskierki łaski: rodzą się przy dłoniach i powoli wznoszą
  const motes = [...Array(84)].map((_, i) => {
    const big = r() < 0.22, m = grp(scene), k = mat(['G', 'G', 'B', 'g'][i % 4], K.FX, { flat: true }), burst = i < 34, a = (0.5 + (r() - 0.5) * 1.3) * Math.PI;
    if (big) { add(m, box(0.9, 5.2, 0.4, 0.05), k); add(m, box(5.2, 0.9, 0.4, 0.05), k); } else add(m, box(1.4, 1.4, 0.4, 0.05), k);
    return { m, x: burst ? Math.cos(a) * 8 : (r() - 0.5) * 120, y: burst ? 16 : -40 + r() * 60, vx: burst ? Math.cos(a) * (40 + r() * 60) : 0, vy: burst ? Math.sin(a) * (30 + r() * 50) : 0,
      up: 16 + r() * 22, z: r() < 0.7 ? -30 : 40, t0: burst ? T.hit + r() * 0.04 : T.hit + r() * 0.95, life: 0.7 + r() * 0.7, sway: r() * 6.28, big, k: big ? 0.8 + r() * 0.5 : 0.8 + r() * 0.9 };
  });
  const st = star(scene), st2 = star(scene);
  return { T, scene, update(t) {
    const b = t - T.hit, c = t - T.snap, u = out(g, t, T.out, T.end);
    land(g, t);
    // dwa szarpnięcia łańcucha, przy drugim pęka; potem dłonie składają się z rozpędu
    const pull = Math.sin(seg(t, 0.12, 0.27) * Math.PI) * 0.6 + smooth(seg(t, 0.32, T.snap));
    const fold = c < 0 ? 0 : seg(t, T.snap + 0.13, T.hit) ** 2.2, fling = c < 0 ? 0 : wob(c, 2.2, 7) * 7;
    const gap = b >= 0 ? wob(b, 7, 11) * 1.6 : lerp(25 + pull * 7 + fling, 0, fold), open = b >= 0 ? 0 : 1 - fold;
    const shake = c < 0 ? pull * Math.sin(t * 95) * 0.8 : 0;
    const calm = smooth(seg(b, 0.15, 0.6)), rise = calm * (4 + Math.sin((b - 0.15) * 3.6) * 1.1);
    turn.rotation.y = lerp(0.12, 0.62, b >= 0 ? 1 : smooth(fold));
    g.position.y = rise - wob(b, 7, 9) * 3;
    side.forEach(({ q, arm, h, low, cf }) => {
      arm.position.set(q * gap + shake, -open * 3 - Math.abs(fling) * 0.3, 0);
      arm.rotation.z = -q * open * (0.16 + pull * 0.10);
      arm.rotation.y = q * open * 0.55;  // otwarte dłonie widać od wnętrza
      low.rotation.z = q * lerp(0.30, 0.10, open);
      h.fingers.forEach((f, i) => { f.rotation.x = open * (1.5 - i) * -0.10; f.rotation.z = q * open * (0.26 + 0.06 * i + pull * 0.22); });
      h.thumb.rotation.x = open * 0.42;
      const d = Math.max(0, c);  // obręcz spada razem z łańcuchem
      cf.position.set(q * (5.6 + d * 34), -22 + d * 30 - 260 * d * d, -1 + d * 20);
      cf.rotation.z = -q * d * 5;
      cf.visible = d < 0.62;
    });
    links.forEach((l, i) => {
      const s = i / (N - 1), x0 = -gap - 5, sag = (1 - Math.min(1, pull)) * 9 + 2;
      if (c < 0) { l.g.position.set(lerp(x0, -x0, s) + shake, -24 - Math.sin(s * Math.PI) * sag, 13 + Math.sin(s * Math.PI) * 6); l.g.rotation.z = Math.cos(s * Math.PI) * -sag * 0.05; l.g.scale.setScalar(1); l.g.visible = true; return; }
      l.g.visible = c < 0.6;
      l.g.position.set(lerp(-30, 30, s) + l.v[0] * c, -24 + l.v[1] * c - 200 * c * c, 16 + l.v[2] * c);
      l.g.rotation.set(l.w[0] * c, 0, l.w[1] * c);
      l.g.scale.setScalar(Math.min(1, (0.6 - c) / 0.2) + 0.001);
    });
    chip.at(t);
    st.visible = c >= 0 && c < 0.2; st.position.set(0, -24, 60); st.scale.setScalar(1.1 * Math.sin(seg(c, -0.02, 0.2) * Math.PI) + 0.01); st.rotation.z = c * 4;
    st2.visible = b >= 0 && b < 0.3; st2.position.set(-12, 34, 60); st2.scale.setScalar(1.1 * Math.sin(seg(b, -0.02, 0.3) * Math.PI) + 0.01); st2.rotation.z = b * 3;
    fan.visible = b >= 0 && t < T.out + 0.05;
    const on = backOut(seg(b, 0, 0.16)) * (1 - 0.18 * seg(b, 0.3, 0.8)) * (1 - inC(seg(t, T.out - 0.2, T.out + 0.05)));
    rays.forEach(({ m, a }, i) => { m.scale.set(on * (0.8 + 0.25 * Math.sin(t * 5 + i * 1.9)) + 0.001, Math.min(1, on) * (0.86 + 0.14 * Math.sin(t * 4 + i * 1.3)) + 0.001, 1); m.rotation.z = -a - 0.03 * Math.sin(t * 2.4 + i); });
    motes.forEach((d) => {
      const a = t - d.t0, e = a / d.life;
      d.m.visible = a >= 0 && e < 1;
      if (!d.m.visible) return;
      const dr = 1 - Math.exp(-a * 3.2);
      d.m.position.set(d.x + d.vx * dr / 1.6 + Math.sin(a * 4 + d.sway) * 2, d.y + d.vy * dr / 1.6 + d.up * a, d.z);
      d.m.scale.setScalar(d.k * (d.big ? 0.45 + 0.55 * Math.abs(Math.sin(a * 8 + d.sway)) : 1) * Math.min(1, e * 8, (1 - e) * 3) * (1 - u) + 0.001);
    });
  } };
}

export const PRIZES = { survivor,  big_coin: coins, big_blood: blood, big_souls: souls, big_sand: sand, schematic, jackpot };
let cur;
export function open(id) {
  cur = PRIZES[id]();
  return { frames: Math.round(cur.T.end * K.FPS), T: cur.T };
}
export function frame(i) {
  cur.update(i / K.FPS);
  const b = K.shoot(cur.scene);
  let s = '';
  for (let k = 0; k < b.length; k += 8192) s += String.fromCharCode(...b.subarray(k, k + 8192));
  return btoa(s);
}
