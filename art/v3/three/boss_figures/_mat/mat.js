// Matowe figury bossów – bryła: `matL(L, cfg)` upraszcza listę części z `build()` (G.L) i zwraca nową; ruch, numery części i pozy zostają.
// Woła się to samo na pozie i na spoczynku (REST), więc liczba i siatka części dalej się zgadzają. cfg = mat.json bossa → "bryla":
//   wyrzuc: [{ mat: [..], wierzch: [od, do], srednica: [od, do], czesci: [..] }]  część znika, gdy pasuje do wszystkich pól jednej reguły
//   zostaw: [nr ..]                    wyjątki od wyrzuc
//   grubiej: [{ czesci|mat, o }]       rozdęcie wzdłuż normalnych o `o` jednostek (cienkie pręty, które inaczej zje kontur)
//   wydluz: [{ czesci, o }]           przedłużenie części o `o` na każdym końcu wzdłuż najdłuższej osi (zakrywa szpary między blaszkami; wymaga scal)
//   blizej: [{ czesci, o }]           przesunięcie do widza o `o` (część, przez którą w ruchu przebija leżąca pod nią)
//   gladz: { mat: [..], ile: 6 }       wygładzenie kutych brył (Laplace na sklejonych wierzchołkach)
//   scal: true                         wspólne normalne sklejonych wierzchołków = miękka bryła zamiast ścianek
// Część = { pos, idx, a, b }; materiał = b[0], numer = b[1] (tak jest u wszystkich figur v4).
const key = (p, i) => `${Math.round(p[i] * 500)},${Math.round(p[i + 1] * 500)},${Math.round(p[i + 2] * 500)}`;
const memo = new Map();                                            // sklejenie i średnica liczone raz, na spoczynku
const topo = (m) => { const id = new Int32Array(m.pos.length / 3), at = new Map(); for (let i = 0; i < id.length; i++) { const k = key(m.pos, i * 3); if (!at.has(k)) at.set(k, at.size); id[i] = at.get(k); }
  const lo = [1e9, 1e9, 1e9], hi = [-1e9, -1e9, -1e9]; for (let i = 0; i < m.pos.length; i++) { lo[i % 3] = Math.min(lo[i % 3], m.pos[i]); hi[i % 3] = Math.max(hi[i % 3], m.pos[i]); }
  return { id, n: at.size, d: Math.hypot(hi[0] - lo[0], hi[1] - lo[1], hi[2] - lo[2]), v: id.length }; };
/** `restL` – części spoczynku (podaj zawsze to samo): na nich liczą się reguły */
export function matL(L, cfg, restL = L) {
  const inR = (r, x) => !r || (x >= r[0] && x <= r[1]), has = (r, x) => !r || r.includes(x);
  return L.map((m, k) => [m, k]).filter(([m, k]) => { const mt = m.b[0], nr = m.b[1]; if (!memo.has(nr)) memo.set(nr, topo(restL[k])); const T = memo.get(nr);
    return (cfg.zostaw || []).includes(nr) || !(cfg.wyrzuc || []).some((r) => has(r.mat, mt) && has(r.czesci, nr) && inR(r.wierzch, T.v) && inR(r.srednica, T.d)); })
    .map(([m]) => { const mt = m.b[0], nr = m.b[1], T = memo.get(nr); let pos = m.pos; const tri = m.idx || Array.from({ length: pos.length / 3 }, (_, i) => i);
      const g = cfg.gladz && cfg.gladz.mat.includes(mt) && !m.idx ? cfg.gladz.ile : 0, fat = (cfg.grubiej || []).filter((r) => (r.czesci || r.mat).includes(r.czesci ? nr : mt)).reduce((s, r) => s + r.o, 0);
      const dz = (cfg.blizej || []).filter((r) => r.czesci.includes(nr)).reduce((s, r) => s + r.o, 0); if (dz) { pos = m.pos.slice(); for (let i = 2; i < pos.length; i += 3) pos[i] += dz; m = { ...m, pos }; }
      if (!g && !fat && (m.idx || !cfg.scal)) return m;
      const P = new Float64Array(T.n * 3), c = new Int32Array(T.n); T.id.forEach((j, i) => { c[j]++; for (let q = 0; q < 3; q++) P[j * 3 + q] += pos[i * 3 + q]; }); for (let j = 0; j < T.n; j++) for (let q = 0; q < 3; q++) P[j * 3 + q] /= c[j];
      for (let it = 0; it < g; it++) { const S = new Float64Array(T.n * 3), w = new Int32Array(T.n), l = it % 2 ? -.53 : .5;   // na przemian, żeby bryła nie malała (Taubin)
        for (let t = 0; t < tri.length; t += 3) for (let e = 0; e < 3; e++) { const x = T.id[tri[t + e]], y = T.id[tri[t + (e + 1) % 3]]; for (let q = 0; q < 3; q++) { S[x * 3 + q] += P[y * 3 + q]; S[y * 3 + q] += P[x * 3 + q]; } w[x]++; w[y]++; }
        for (let j = 0; j < T.n; j++) if (w[j]) for (let q = 0; q < 3; q++) P[j * 3 + q] += l * (S[j * 3 + q] / w[j] - P[j * 3 + q]); }
      for (const r of (cfg.wydluz || [])) if (r.czesci.includes(nr)) { const m0 = [0, 0, 0], d = [1, 0, 0]; let far = -1; for (let j = 0; j < T.n; j++) for (let q = 0; q < 3; q++) m0[q] += P[j * 3 + q] / T.n;
        const at = (j) => [0, 1, 2].map((q) => P[j * 3 + q] - m0[q]); for (let j = 0; j < T.n; j++) { const v = at(j), l = Math.hypot(...v); if (l > far) { far = l; for (let q = 0; q < 3; q++) d[q] = v[q] / l; } }
        for (let it = 0; it < 30; it++) { const e = [0, 0, 0]; for (let j = 0; j < T.n; j++) { const v = at(j), k = v[0] * d[0] + v[1] * d[1] + v[2] * d[2]; for (let q = 0; q < 3; q++) e[q] += v[q] * k; } const l = Math.hypot(...e) || 1; for (let q = 0; q < 3; q++) d[q] = e[q] / l; }
        for (let j = 0; j < T.n; j++) { const v = at(j), k = Math.sign(v[0] * d[0] + v[1] * d[1] + v[2] * d[2]) * r.o; for (let q = 0; q < 3; q++) P[j * 3 + q] += d[q] * k; } }
      const N = new Float64Array(T.n * 3); for (let t = 0; t < tri.length; t += 3) { const [x, y, z] = [0, 1, 2].map((e) => T.id[tri[t + e]] * 3), u = [0, 1, 2].map((q) => P[y + q] - P[x + q]), v = [0, 1, 2].map((q) => P[z + q] - P[x + q]);
        const n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]; for (const s of [x, y, z]) for (let q = 0; q < 3; q++) N[s + q] += n[q]; }
      for (let j = 0; j < T.n; j++) { const l = Math.hypot(N[j * 3], N[j * 3 + 1], N[j * 3 + 2]) || 1; for (let q = 0; q < 3; q++) { N[j * 3 + q] /= l; P[j * 3 + q] += N[j * 3 + q] * fat; } }
      pos = new Float32Array(m.pos.length); const nrm = new Float32Array(m.pos.length); T.id.forEach((j, i) => { for (let q = 0; q < 3; q++) { pos[i * 3 + q] = P[j * 3 + q]; nrm[i * 3 + q] = N[j * 3 + q]; } });
      return { ...m, pos, nrm: m.idx && !fat ? undefined : nrm }; }); }
