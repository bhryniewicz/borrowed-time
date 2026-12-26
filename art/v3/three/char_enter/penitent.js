// POKUTNIK (26.12.2026, nowa ilustracja autora): detektor w dłoni łapie grzech. Z jego światła szybko lecą w górę migające
// odczyty – 12 %, 47 %, 83 %, 100 % – trójwymiarowe cyfry z piksli fontu gry (BTSilkscreenPL), a za nimi drobne echa
// i iskry. Każdy odczyt to impuls: rozchodzące się koło światła odsłania kolejny kawałek nowej ilustracji; 100 % (HIT)
// odsłania resztę. Cyfry to światło: gasną razem z mignięciem, a pod jasną cyfrą ilustracja ciemnieje (czytelność).
import * as THREE from 'three';
import { PAL, W, H, rng, fbm, smooth } from './kit.js';
import { rig, V, swarm, glow, span, lerp } from './aparat.js';

const HIT = 24, D = V(-0.93, 1.09, 0.3);      // ekranik detektora na char_screen_penitent (867, 431)
// główne odczyty: start (klatka), rozmiar piksla, tor (odchyłka x u góry – na prawo od karty i sztandaru), czas lotu
const READS = [['12%', 2, 0.2, -0.55, 15], ['47%', 9, 0.225, 1.6, 15], ['83%', 16, 0.25, -0.1, 16], ['100%', HIT - 1, 0.27, 0.85, 19]];
// promień odsłonięcia (px taśmy) po kolejnych impulsach; ostatni – cały kadr
const PULSES = [[1, 62], [9, 118], [16, 205], [HIT, 1250]];

async function digits() {
  const f = new FontFace('BT', 'url(/game/assets/fonts/BTSilkscreenPL.ttf)');
  await f.load(); document.fonts.add(f);
  const PCT = ['#...#', '...#.', '..#..', '.#...', '#...#'];   // czytelniejszy niż w foncie
  const glyph = (ch) => {
    if (ch === '%') return PCT.flatMap((l, y) => [...l].flatMap((v, x) => (v === '#' ? [[x, -y]] : [])));
    const c = document.createElement('canvas'); c.width = c.height = 120;
    const x = c.getContext('2d'); x.font = '80px BT'; x.fillStyle = '#fff'; x.textBaseline = 'alphabetic'; x.fillText(ch, 20, 70);
    const d = x.getImageData(0, 0, 120, 120).data, out = [];   // 1 piksel fontu = 10 px, próbka w środku
    for (let j = 0; j < 12; j++) for (let i = 0; i < 12; i++) if (d[((j * 10 + 5) * 120 + i * 10 + 5) * 4 + 3] > 127) out.push([i, 2 - j]);
    const x0 = Math.min(...out.map((p) => p[0]));
    return out.map(([i, j]) => [i - x0, j]);
  };
  return (text) => {                          // znaki co jeden pusty piksel, środek w zerze
    const out = []; let at = 0;
    for (const ch of text) { const g = glyph(ch); out.push(...g.map(([i, j]) => [i + at, j + 2]));
      at += Math.max(...g.map((p) => p[0])) + 2; }
    return out.map(([i, j]) => [i - (at - 2) / 2, j]);
  };
}

export async function make() {
  const R = rig({ exposure: 1.05, keyInt: 2, domeInt: 1.2 }), { scene, state } = R, r = rng(23), cells = await digits();
  const rand = (a, b) => lerp(a, b, r()), add = { transparent: true, blending: THREE.AdditiveBlending };
  const cube = new THREE.BoxGeometry(1, 1, 1.3), green = new THREE.Color(PAL.grace);
  // ścianki cyfr: przód świeci, boki ciemniejsze – bryła czytelna bez światła sceny
  const shades = [0.22, 0.16, 0.1, 0.4, 1, 0];
  function number(text, px) {
    const mats = shades.map((k) => { const m = new THREE.MeshBasicMaterial({ color: green, toneMapped: false, ...add }); m.k = k; return m; });
    const pts = cells(text), m = new THREE.InstancedMesh(cube, mats, pts.length), o = new THREE.Matrix4();
    pts.forEach(([x, y], i) => m.setMatrixAt(i, o.makeTranslation(x, y, 0)));
    m.userData.add = true; m.frustumCulled = false; m.renderOrder = px > 0.15 ? 2 : 3; scene.add(m);
    return { m, px, set(k) { m.visible = k > 0.004; mats.forEach((q) => q.color.copy(green).multiplyScalar(q.k * k)); } };
  }
  const reads = READS.map(([t, born, px, dx, life]) => ({ ...number(t, px), born, dx, life }));
  const echoes = ['3%', '7%', '19%', '26%', '31%', '38%', '52%', '58%', '64%', '71%', '77%', '89%', '94%', '96%', '98%', '99%'].map((t, i) => (
    { ...number(t, rand(0.06, 0.1)), born: 3 + i * 1.75 + r(), life: rand(11, 15), x0: rand(-0.5, 0.5), dx: rand(-2, 3.6), z: rand(-1.6, 0.2),
      up: rand(5.2, 7), ph: Math.floor(r() * 4) }));
  // iskry wydłużone wzdłuż lotu i smugi światła za cyframi
  const spark = new THREE.MeshBasicMaterial({ color: new THREE.Color(PAL.grace).multiplyScalar(1.3), ...add, depthWrite: false });
  const sparks = swarm(scene, new THREE.BoxGeometry(0.035, 0.05, 0.035), spark, [...Array(130)].map((_, i) => {
    const k = i % 4, t = r() * 6.283; return { born: PULSES[k][0] + r() * 5, p: D.clone().add(V(rand(-0.25, 0.25), rand(-0.1, 0.2), 0)),
      v: V(Math.cos(t) * rand(1, 7), rand(9, 30), rand(-3, 9)), axis: V(0, 0, 1), w: 0, g: 10, drag: 1.4, s: rand(0.5, 1.5), life: rand(0.12, 0.3), along: 0.35 }; }), true);
  const lamp = glow(scene, PAL.grace, 4), core = glow(scene, 0x8cc88c, 1.2), beam = glow(scene, PAL.grace, 1);
  lamp.position.copy(D); core.position.copy(D);

  const pulse = (f) => READS.reduce((s, q) => s + (f >= q[1] - 1 ? Math.exp(-(f - q[1] + 1) * 0.3) : 0), 0);
  const blink = (t, ph = 0) => ((Math.floor(t / 2) + ph) % 2 ? 0.42 : 1);
  const api = R.api((f) => {
    state.whole = false; state.newLit = 0;
    const p = Math.min(1.25, pulse(f)), end = 1 - smooth(span(f, 38, 47));
    for (const o of reads) {                        // wyskok z detektora, potem pęd w górę
      const t = f - o.born, u = t / o.life, e = 0.35 * u + 0.65 * u * u, s = o.px * lerp(0.25, 1, smooth(span(t, 0, 4)));
      o.set(t < 0 || u > 1 ? 0 : 1.1 * blink(t) * smooth(span(t, 0, 1.5)) * (1 - smooth(span(u, 0.72, 1))));
      o.m.position.set(D.x + o.dx * Math.sqrt(Math.max(0, u)), D.y + 0.35 + 5.1 * e, 0.6 + 1.2 * u);
      o.m.scale.set(s, s, s); o.m.rotation.set(-0.42 + 0.2 * u, 0.2 - 0.18 * o.dx, -0.04 * o.dx);
    }
    for (const o of echoes) {
      const t = f - o.born, u = t / o.life;
      o.set(t < 0 || u > 1 ? 0 : 0.5 * blink(t, o.ph) * smooth(span(t, 0, 2)) * (1 - u * u));
      o.m.position.set(D.x + o.x0 + o.dx * u, D.y + 0.2 + o.up * (0.6 * u + 0.4 * u * u), o.z);
      o.m.scale.setScalar(o.px); o.m.rotation.set(-0.3, 0.06 * o.dx, 0);
    }
    sparks(f);
    lamp.scale.setScalar(2.2 + 3.2 * p); lamp.material.opacity = Math.min(0.7, 0.16 + 0.42 * p) * smooth(span(f, 0, 2)) * end;
    core.scale.setScalar(0.55 + 0.6 * p); core.material.opacity = Math.min(1, 0.25 + 0.75 * p) * smooth(span(f, 0, 1.5)) * end;
    beam.position.set(D.x, D.y + 2.6, 0); beam.scale.set(1.5 + p, 7.5, 1); beam.material.opacity = 0.16 * p * end;
  });

  // --- impuls odsłania ilustrację: koło z poszarpanym brzegiem, wydłużone w górę; brzeg świeci zielenią
  const n1 = fbm(512, 41, 6, 6), n2 = fbm(512, 77, 24, 4), g = [0x71, 0xb0, 0x71];
  const dx0 = W / 2 + D.x * 50, dy0 = H / 2 - D.y * 50;
  const radius = (f) => { let q = 0; for (const [t, to] of PULSES) { const u = span(f, t, t + (to > 900 ? 15 : 5));
    q = lerp(q, to, to > 900 ? u * u * (1.6 - 0.6 * u) : 1 - (1 - u) ** 3); } return q; };
  const pixels = async (url) => { const b = await createImageBitmap(await (await fetch(url)).blob());
    const c = document.createElement('canvas'); c.width = W; c.height = H; const x = c.getContext('2d'); x.drawImage(b, 0, 0);
    return [c, x, x.getImageData(0, 0, W, H)]; };
  const base = api.render;
  api.render = async (f, s) => {
    const out = base(f, s), [ca, xa, a] = await pixels(out.rgb), [cb, xb, b] = await pixels(out.mask);
    const q = radius(f + 0.4), p = pulse(f + 0.4), fade = 1 - smooth(span(f, 33, 42));
    const old = 1 - 0.45 * smooth(span(f, 1, HIT)), flick = f % 4 < 2 ? 1 : 0.8;
    for (let y = 0; y < H; y++) for (let x = 0; x < W; x++) {
      const i = (y * W + x) * 4, k = (y % 512) * 512 + (x % 512), ddx = x - dx0, ddy = y - dy0;
      const no = (n1[k] - 0.5) * 0.9 + (n2[k] - 0.5) * 0.25, dist = Math.hypot(ddx, ddy * (ddy < 0 ? 0.68 : 1.15));
      const e = q <= 0 ? -99 : q - dist * (1 + no * 0.75), soft = 5 + q * 0.03;
      const w = smooth(Math.max(0, Math.min(1, e / soft + 0.5)));
      const rim = Math.exp(-Math.abs(e) / 5) * 0.5 + (e > 0 ? Math.exp(-e / (18 + q * 0.12)) * 0.2 : Math.exp(e / 14) * 0.16);
      const add2 = q > 0 ? rim * fade * flick * (0.55 + 0.45 * Math.min(1, p)) : 0;
      const lum = Math.min(1, a.data[i + 1] / 0xb0), under = 1 - 0.8 * smooth(Math.max(0, Math.min(1, (lum - 0.5) / 0.4)));
      for (let c = 0; c < 3; c++) a.data[i + c] = Math.min(g[c] * 1.1, g[c] * (lum + add2));   // sama zieleń łaski, bez bieli
      b.data[i] = 255 * (1 - w) * old * under; b.data[i + 1] = 0; b.data[i + 2] = 255 * w * under * lerp(0.86 + 0.14 * Math.min(1, p), 1, smooth(span(f, HIT, 44)));
    }
    xa.putImageData(a, 0, 0); xb.putImageData(b, 0, 0);
    return { rgb: ca.toDataURL('image/png'), mask: cb.toDataURL('image/png'), ids: out.ids };
  };
  return api;
}
