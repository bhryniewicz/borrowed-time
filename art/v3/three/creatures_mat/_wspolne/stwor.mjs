// Matowy stwór z fali: bryły opisane raz, w pozie sprite'a → klatki wszystkich taśm (boss_figures/_mat/bufory.mjs). Instrukcja: ../README.md.
//   export const { build, REST } = await stwor(import.meta.url, (b) => { …bryły… }, { dodatki, poza, krew: false });
// Układ: px obrysu dawnego sprite'a (pozy.json → wh), x w prawo, y W DÓŁ, lewy górny róg = 0,0; z w px, do widza. Podłoga y = wh[1]: co wystaje pod nią w pozie sprite'a, jest spłaszczane (podeszwa).
// Każda bryła: (część lalki, materiał, kształt, obiekt). Część = kości z pozy.json (torso, head, armN, armF, legN, legF, cloth, wingN …; N – bliższa,
// F – dalsza); bryła zgina się w stawach sama. Obiekt = nazwa: między różnymi obiektami farba rysuje kontur, w jednym – nie.
//   b.rura(część, mat, [[x, y, z, r, rz?] …], ob, { kon: [a, b], gest })  gładka rura przez punkty; kon – zaokrąglenie końców 0…1 (1 = półkula, 0 = płasko)
//   b.kula(część, mat, [x, y, z], [rx, ry, rz], ob, kąt)              elipsoida; kąt w stopniach, zgodnie z zegarem
//   b.platy(część, mat, (u, v) => [x, y, z], ob, nu, nv)              płat z funkcji (skrzydło, szmata)
//   b.szmata(część, mat, [[x środka, y, połowa szer., z] …], ob, { zeby, glebia, wypukle })  pas tkaniny z postrzępionym dołem
//   b.kat(część, mat, [[x, y] …], z, grubość, ob)                     płytka z wielokąta (blacha, tarcza, ostrze)
// poza(taśma, klatka, kości) → kości – poprawka jednej klatki (macierze 2×3 z pozy.json); krew: false – bez wspólnej krwi i popiołu.
// dodatki(taśma, klatka, { los, punkt, wh, leci }) → [{ m, at: [x, y, z], r: [rx, ry, rz], kat, lza }] (lza 0…1 = łezka, grubsza z przodu) – luźne grudki w układzie klatki (krew dochodzi sama).
import fs from 'node:fs';
const THREE = await import('three'), J = 32, RAD = Math.PI / 180;
export const MAT = { cialo: 1, tyl: 2, ciemne: 3, kosc: 4, blona: 5, zebro: 6, szmata: 7, metal: 8, oko: 9, oczodol: 10, krew: 11, kaluza: 12, popiol: 13, a: 14, b: 15, c: 16, d: 17, e: 18, f: 19, g: 20, h: 21 };
const sm = (x) => { x = Math.max(0, Math.min(1, x)); return x * x * (3 - 2 * x); }, los = (s) => () => { s = (s + 0x6D2B79F5) | 0; let t = Math.imul(s ^ (s >>> 15), 1 | s); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };

export async function stwor(url, rysuj, o = {}) {
  const P = JSON.parse(fs.readFileSync(new URL('./pozy.json', url))), [W, H] = P.wh; if (o.poza) for (const t in P.klatki) P.klatki[t] = P.klatki[t].map((K, i) => o.poza(t, i, K)); const czesci = [], nr = new Map();
  const num = (ob) => { if (!nr.has(ob)) nr.set(ob, nr.size + 1); return nr.get(ob); };
  const dodaj = (part, mat, v, idx, ob) => { if (!(mat in MAT)) throw new Error('materiał ' + mat); for (let i = 1; i < v.length; i += 3) v[i] = Math.min(v[i], H); czesci.push({ part, mt: MAT[mat], v: new Float32Array(v), idx, ob: num(ob || `${part}_${mat}`) }); };
  const siatka = (nu, nv, zamknij) => { const t = []; for (let i = 0; i < nu; i++) for (let j = 0; j < nv; j++) { const a = i * (nv + 1) + j, c = a + nv + 1; t.push(a, a + 1, c, c, a + 1, c + 1); } return t; };
  const b = {
    rura(part, mat, pts, ob, { kon = [1, 1], gest = 10 } = {}) {
      const at = (u) => { const n = pts.length - 1, k = Math.min(n - 1, Math.floor(u * n)), t = u * n - k, p = (i) => pts[Math.max(0, Math.min(n, i))], g = (i, q) => p(i)[q] ?? p(i)[3]; return [0, 1, 2, 3, 4].map((q) => { const [a, c, d, e] = [g(k - 1, q), g(k, q), g(k + 1, q), g(k + 2, q)]; return c + .5 * t * (d - a + t * (2 * a - 5 * c + 4 * d - e + t * (3 * (c - d) + e - a))); }); };
      const n = (pts.length - 1) * gest, R = [], cap = 6, tg = (u) => { const a = at(Math.max(0, u - .02)), c = at(Math.min(1, u + .02)), l = Math.hypot(c[0] - a[0], c[1] - a[1]) || 1; return [(c[0] - a[0]) / l, (c[1] - a[1]) / l]; };
      const ring = (u, s, d) => { const p = at(u), [tx, ty] = tg(u); R.push([p[0] + tx * d, p[1] + ty * d, p[2], tx, ty, Math.max(.01, p[3]) * s, Math.max(.01, p[4]) * s]); };
      for (let i = 0; i < cap; i++) { const a = (1 - i / cap) * Math.PI / 2; ring(0, Math.cos(a) + .001, -Math.sin(a) * at(0)[3] * kon[0]); }
      for (let i = 0; i <= n; i++) ring(i / n, 1, 0); for (let i = 1; i <= cap; i++) { const a = i / cap * Math.PI / 2; ring(1, Math.cos(a) + .001, Math.sin(a) * at(1)[3] * kon[1]); }
      const nv = 28, v = []; for (const [x, y, z, tx, ty, r, rz] of R) for (let j = 0; j <= nv; j++) { const a = j / nv * 2 * Math.PI; v.push(x - ty * r * Math.cos(a), y + tx * r * Math.cos(a), z + rz * Math.sin(a)); } dodaj(part, mat, v, siatka(R.length - 1, nv), ob);
    },
    kula(part, mat, c, r, ob, kat = 0) { const v = [], k = Math.cos(kat * RAD), s = Math.sin(kat * RAD); for (let i = 0; i <= 18; i++) for (let j = 0; j <= 28; j++) { const a = i / 18 * Math.PI, e = j / 28 * 2 * Math.PI, x = r[0] * Math.sin(a) * Math.cos(e), y = -r[1] * Math.cos(a); v.push(c[0] + x * k - y * s, c[1] + x * s + y * k, c[2] + (r[2] ?? r[0]) * Math.sin(a) * Math.sin(e)); } dodaj(part, mat, v, siatka(18, 28), ob); },
    platy(part, mat, f, ob, nu = 40, nv = 14) { const v = []; for (let i = 0; i <= nu; i++) for (let j = 0; j <= nv; j++) v.push(...f(i / nu, j / nv)); dodaj(part, mat, v, siatka(nu, nv), ob); },
    szmata(part, mat, rows, ob, { zeby = 3, glebia = 12, wypukle = 6 } = {}) { const n = rows.length - 1, at = (u) => { const k = Math.min(n - 1, Math.floor(u * n)), t = sm(u * n - k) * .5 + (u * n - k) * .5; return rows[k].map((a, q) => a + (rows[k + 1][q] - a) * t); };
      b.platy(part, mat, (u, v) => { const s = u * 2 - 1, zab = Math.abs(((u * zeby) % 1) - .5) * 2, p = at(v), dol = v > .5 ? (v - .5) * 2 : 0; return [p[0] + s * p[2], p[1] - glebia * zab * dol, p[3] + wypukle * Math.sqrt(1 - s * s * .96) + 1.6 * Math.cos(s * Math.PI * zeby) * v]; }, ob, 48, 18); },
    kat(part, mat, pts, z, g, ob) { const sh = new THREE.Shape(pts.map(([x, y]) => new THREE.Vector2(x, y))), e = new THREE.ExtrudeGeometry(sh, { depth: g, bevelEnabled: true, bevelThickness: g * .3, bevelSize: g * .3, bevelSegments: 2, curveSegments: 24 }), v = Array.from(e.attributes.position.array); for (let i = 2; i < v.length; i += 3) v[i] += z; dodaj(part, mat, v, v.filter((_, i) => i % 3 === 0).map((_, i) => i), ob); },
  };
  rysuj(b, P);
  // --- zginanie w stawach: te same wagi co w starej lalce (creature_states.py: warp)
  const zgnij = (c, K) => { const ms = K[c.part]; if (!ms) throw new Error(`brak części „${c.part}” w pozy.json; są: ${Object.keys(K)}`); const js = P.stawy[c.part] || (c.part === 'torso' ? [P.punkty.pelvis, [0, 1].map((q) => P.punkty.pelvis[q] * .6 + P.punkty.chest[q] * .4)] : []), soft = (P.miekko[c.part] ?? P.miekko.inne) * H, v = c.v, r = new Float32Array(v.length);
    const os = []; for (let i = 1; i < ms.length; i++) { const A = js[i - 1], B = js[i], C = js[i + 1], n = (x, y) => { const l = Math.hypot(x, y) || 1; return [x / l, y / l]; }, a = n(B[0] - A[0], B[1] - A[1]), e = C ? n(C[0] - B[0], C[1] - B[1]) : a; os.push([B, n(a[0] + e[0], a[1] + e[1])]); }
    for (let i = 0; i < v.length; i += 3) { const x = v[i], y = v[i + 1]; let X = 0, Y = 0, rest = 1; ms.forEach((m, k) => { let w = rest; if (k < os.length) { const [B, n] = os[k], t = sm(((x - B[0]) * n[0] + (y - B[1]) * n[1]) / soft + .5); w = rest * (1 - t); rest *= t; } X += w * (m[0][0] * x + m[0][1] * y + m[0][2]); Y += w * (m[1][0] * x + m[1][1] * y + m[1][2]); }); r[i] = X; r[i + 1] = Y; r[i + 2] = v[i + 2]; } return r; };
  const N = Object.fromEntries(Object.entries(P.klatki).map(([k, v]) => [k, v.length])), upadek = N.die - (N.die > 8 ? 5 : 4);      // klatka uderzenia o posadzkę w die (potem tylko rozpad)
  // --- krew i popiół: duże, nieliczne grudki; te same miejsca co w starych taśmach (pierś), coraz dalej i niżej
  const lezy = czesci.filter((c) => c.part !== 'wingF').map((c) => zgnij(c, P.klatki.die[upadek])), px = (() => { const x = []; lezy.forEach((v) => { for (let i = 0; i < v.length; i += 9) if (v[i + 1] > H * .78) x.push(v[i]); }); x.sort((a, c) => a - c); return [x[Math.floor(x.length * .04)], x[Math.floor(x.length * .96)]]; })();
  const q = H / 216, rana = (t, i) => { const m = P.klatki[t][i].torso.at(-1), [x, y] = [P.punkty.chest[0], P.punkty.chest[1]]; return [m[0][0] * x + m[0][1] * y + m[0][2], m[1][0] * x + m[1][1] * y + m[1][2]]; };
  const krew = (t, i) => { const r = los(P.seed * 31 + 7), L = [];
    const n = t === 'hit' ? [9, 7, 4][i] : t === 'die' && i < upadek ? [10, 8, 6, 5][i] : 0;
    // rozprysk: kilka dużych kropel w wachlarzu za plecy, między nimi drobne; z klatki na klatkę lecą dalej, opadają i maleją
    if (n) { const c = rana(t, t === 'hit' ? 0 : i), s = t === 'hit' ? [.5, .85, 1.1][i] : [.55, .8, 1, 1.15][i]; for (let k = 0; k < n; k++) { const a = Math.PI + (k / (n - 1) - .5) * 2.3 + (r() - .5) * .3, far = (k % 2 ? .62 : 1) * (.85 + .3 * r()), d = H * .30 * s * far, duza = k % 3 === 0, R = Math.max(5, (duza ? 8.6 : 5.8) * (1 - .1 * i)) * q, dl = duza ? 2.5 - .35 * i : 1.7 - .15 * i; L.push({ m: 'krew', at: [c[0] + Math.cos(a) * d, c[1] + Math.sin(a) * d * .85 - 6 * q + 30 * q * (i * .5) ** 2, 70], r: [R * dl, R * .82, R * .82], kat: a / RAD - 20 * i, lza: .6 }); } if (i < 2) L.push({ m: 'krew', at: [c[0] - 4 * q, c[1], 60], r: [12 * q, 9 * q, 7 * q], kat: -30 }, { m: 'krew', at: [c[0] - 15 * q, c[1] - 7 * q, 60], r: [8 * q, 5.5 * q, 6 * q], kat: 25 }); }
    if (t === 'die' && i >= upadek - 1) { const k = i - upadek, m = k < 0 ? W / 2 : (px[0] + px[1]) / 2, R = (k < 0 ? .2 * W : (px[1] - px[0]) * .5 * [.8, .95, 1, 1, 1][k]); L.push({ m: 'kaluza', at: [m, H - R * .09, -130], r: [R * 1.08, R * .10 + 1, 6] }, { m: 'kaluza', at: [m - R * .7, H - R * .07, -129], r: [R * .55, R * .075 + 1, 6] }, { m: 'kaluza', at: [m + R * .75, H - R * .06, -128], r: [R * .5, R * .065 + 1, 6] }); }
    if (t === 'die' && i > upadek) { const k = i - upadek, e = N.die - 1 - upadek, n2 = k === e ? 7 : 11; for (let j = 0; j < n2; j++) { const v = lezy[Math.floor(r() * lezy.length)], a = Math.floor(r() * v.length / 3) * 3, R = (7.5 - 2.6 * k / e) * q * (.6 + .6 * r()), up = (10 + 62 * r()) * q * k / e * 1.25; L.push({ m: 'popiol', at: [v[a] - up * .12 + (r() - .5) * 10, Math.min(H - R, v[a + 1]) - up, 55], r: [R * 1.25, R * .85, R], kat: r() * 180 }); } }
    return L; };
  const ctx = { los, wh: [W, H], upadek, punkt: (t, i, part, x, y) => { const c = zgnij({ part, v: [x, y, 0] }, P.klatki[t][i]); return [c[0], c[1]]; } }, fx = {}, ile = {};
  for (const t in N) for (let i = 0; i < N[t]; i++) { const L = [...(o.krew === false ? [] : krew(t, i)), ...(o.dodatki?.(t, i, ctx) || [])]; fx[t + i] = L; const c = {}; L.forEach((g) => { c[g.m] = (c[g.m] || 0) + 1; }); for (const m in c) ile[m] = Math.max(ile[m] || 0, c[m]); }
  // --- składanie klatki w jednostkach _mat (32 px, y w górę, środek obrysu = 0)
  const swiat = (v) => { const r = new Float32Array(v.length); for (let i = 0; i < v.length; i += 3) { r[i] = (v[i] - W / 2) / J; r[i + 1] = (H - v[i + 1]) / J; r[i + 2] = v[i + 2] / J; } return r; };
  const kulka = []; { const s = b; const przed = czesci.length; s.kula('torso', 'krew', [0, 0, 0], [1, 1, 1], '_wzor'); kulka.push(czesci[przed].v, czesci[przed].idx); czesci.length = przed; }
  const a4 = (n) => new Float32Array(n * 4), spocz = czesci.map((c) => swiat(c.v)), cialo = (K) => czesci.map((c, k) => ({ pos: K ? swiat(zgnij(c, K)) : spocz[k], idx: c.idx, a: a4(c.v.length / 3), b: [c.mt, c.ob] }));
  const grudki = (L) => Object.entries(ile).flatMap(([m, n]) => { const g = L.filter((x) => x.m === m); return Array.from({ length: n }, (_, k) => { const e = g[k], v = new Float32Array(kulka[0].length); if (e) { const c = Math.cos((e.kat || 0) * RAD), s = Math.sin((e.kat || 0) * RAD); for (let i = 0; i < v.length; i += 3) { const x = kulka[0][i] * e.r[0], y = kulka[0][i + 1] * e.r[1] * (1 + (e.lza || 0) * kulka[0][i]); v[i] = e.at[0] + x * c - y * s; v[i + 1] = e.at[1] + x * s + y * c; v[i + 2] = e.at[2] + kulka[0][i + 2] * e.r[2]; } } else v.fill(-9999); return { pos: swiat(v), idx: kulka[1], a: a4(v.length / 3), b: [MAT[m], m === 'kaluza' ? 900 : 901 + MAT[m] * 40 + k] }; }); });
  function build(t, i) { if (t === 'spoczynek') return { L: [...cialo(null), ...grudki([])], q: {} }; const L = [...cialo(P.klatki[t][i]), ...grudki(fx[t + i])], k = t === 'die' ? i - upadek : 0, e = N.die - 1 - upadek; return { L, q: { dis: k > 0 ? [0, .36, .6, .88][Math.round(k / e * 3)] : 0, k: i } }; }
  return { build, REST: ['spoczynek', 0], czesci, N };
}
