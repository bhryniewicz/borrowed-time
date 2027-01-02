// Klocki otchłani (uzupełnienie kit.js): słupy bazaltu o nieregularnym przekroju (ta sama komórka = płyta posadzki albo skała w przepaści),
// wielkie łańcuchy między punktami, klatka.
import * as K from './kit.js';
const { T, V, rnd } = K;

/** Komórki Woronoja na rozsuniętej siatce [x, z]; zwraca [{ c: [x, z], pts }]. */
export function cells(x0, z0, x1, z1, sx, sz, { jit = 0.3, gap = 7 } = {}) {
  const nx = Math.ceil((x1 - x0) / sx), nz = Math.ceil((z1 - z0) / sz), P = [], out = [];
  for (let j = 0; j <= nz; j++) { P.push([]); for (let i = 0; i <= nx; i++) P[j].push([x0 + (i + (j % 2) / 2 + rnd(-jit, jit)) * sx, z0 + (j + rnd(-jit, jit)) * sz]); }
  for (let j = 0; j <= nz; j++) for (let i = 0; i <= nx; i++) {
    const c = P[j][i]; let q = K.rect(c[0] - sx * 1.2, c[1] - sz * 1.2, c[0] + sx * 1.2, c[1] + sz * 1.2);
    for (let b = -2; b <= 2; b++) for (let a = -2; a <= 2; a++) {
      const o = P[j + b]?.[i + a]; if (!o || o === c) continue;
      const nxv = o[0] - c[0], nzv = o[1] - c[1], L = Math.hypot(nxv, nzv), D = L / 2 - gap / 2, f = (p) => ((p[0] - c[0]) * nxv + (p[1] - c[1]) * nzv) / L - D, r = [];
      for (let k = 0; k < q.length; k++) { const s = q[k], e = q[(k + 1) % q.length], fs = f(s), fe = f(e); if (fs <= 0) r.push(s); if (fs * fe < 0) { const t = fs / (fs - fe); r.push([s[0] + (e[0] - s[0]) * t, s[1] + (e[1] - s[1]) * t]); } }
      q = r; if (q.length < 3) break;
    }
    q = q.filter((p, k) => { const n = q[(k + 1) % q.length]; return Math.hypot(p[0] - n[0], p[1] - n[1]) > 9; }); // drobne krawędzie psują fazę
    if (q.length > 2) out.push({ c, pts: q });
  }
  return out;
}
/** Słup bazaltu: wierzch w y1, dół w y0; kilka poziomych spękań jako osobne kęsy. */
export function column(pts, y0, y1, mat = 'mur', { cap = mat, seg = [60, 150] } = {}) {
  let y = y1, first = true; const v = rnd(-1, 1);
  while (y > y0 + 4) {
    const h = Math.min(first ? rnd(26, 46) : rnd(...seg), y - y0); K.flat(K.chip(pts, 5, first ? 0.2 : 0.05), y - h + 2, y, first ? cap : mat, first ? 5 : 3, { v: v + rnd(-0.2, 0.2) });
    y -= h; first = false;
  }
}
/** Łańcuch między dwoma punktami; `sag` – zwis w środku. */
export function cable(a, b, r = 12, sag = 20) {
  const L = a.distanceTo(b), n = Math.max(2, Math.round(L / (r * 2.5))), P = (t) => a.clone().lerp(b, t).add(V(0, -Math.sin(Math.PI * t) * sag, 0)), up = V(0, 1, 0);
  for (let i = 0; i < n; i++) {
    const p = P((i + 0.5) / n), d = P((i + 1) / n).sub(P(i / n)).normalize(), m = K.add(new T.TorusGeometry(r, r * 0.34, 10, 22), 'zelazo', { p, v: 0.2 });
    m.quaternion.setFromUnitVectors(up, d).multiply(new T.Quaternion().setFromAxisAngle(up, i % 2 ? 1.25 : -0.25)); m.scale.y = 1.5;
  }
}
/** Kotwa: żelazna płyta na posadzce i ucho. */
export function anchor(x, z, r = 17) {
  K.flat(K.chip(K.rect(x - 26, z - 20, x + 26, z + 20), 5, 0), -2, 7, 'zelazo', 3, { v: 0 });
  for (const a of [-19, 19]) for (const b of [-13, 13]) K.ball(V(x + a, 8, z + b), 3, 'zelazo', { v: 0.6 });
  K.add(new T.TorusGeometry(r, r * 0.3, 12, 26), 'zelazo', { p: V(x, 8 + r * 0.7, z), r: [0, 0.5, 0], v: 0.5 });
}
/** Wisząca klatka na potępionego: obręcze, pręty, denko; zawieszenie dodaje `cable`. */
export function cage(x, y, z, r = 24, h = 62) {
  const id = K.group(), o = { id, v: 0 }, hoop = (Y, R) => { K.add(new T.TorusGeometry(R, 2.6, 10, 34), 'zelazo', { ...o, p: V(x, Y, z) }).rotation.x = Math.PI / 2; };
  hoop(y, r); hoop(y + h * 0.5, r); hoop(y + h * 0.8, r); K.rod(V(x, y - 2, z), V(x, y + 2, z), r, 'zelazo', o);
  for (let i = 0; i < 9; i++) { const a = i * Math.PI * 2 / 9, c = Math.cos(a) * r, s = Math.sin(a) * r; K.rod(V(x + c, y, z + s), V(x + c, y + h * 0.8, z + s), 1.9, 'zelazo', o); K.rod(V(x + c, y + h * 0.8, z + s), V(x, y + h * 1.12, z), 1.9, 'zelazo', o); }
}
