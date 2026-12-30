// Druk firmowy: papier, czerwony nagłówek, siatka, rubryki i pole pieczątki (jak assets/ui/form/form_*.png) – malowane w kodzie.
import { canvas, h, seg, P as MAT } from '/kit.js';  // MAT – preset matowy: papier w 3 płaskich tonach, bez ziarna
export const S = 2, W = 720, H = 540;
const RED = MAT ? '142,44,44' : '136,61,61', INKC = '38,26,34';
const vn = (x, y, k) => { const i = Math.floor(x), j = Math.floor(y), f = (v) => v * v * (3 - 2 * v), u = f(x - i), v = f(y - j), g = (a, b) => h(a + 57 * b, k); return (g(i, j) * (1 - u) + g(i + 1, j) * u) * (1 - v) + (g(i, j + 1) * (1 - u) + g(i + 1, j + 1) * u) * v; };
const fbm = (x, y, k) => 0.5 * vn(x, y, k) + 0.25 * vn(x * 2.1, y * 2.1, k + 1) + 0.15 * vn(x * 4.3, y * 4.3, k + 2) + 0.10 * vn(x * 9, y * 9, k + 3);

function paper(seed, dark) {
  return canvas(W * S, H * S, (x, w, hh) => {
    const im = x.createImageData(w, hh), d = im.data;
    const edge = (u, k) => 5 + 9 * fbm(u * 0.012, 0, k) + 3 * fbm(u * 0.09, 3, k);  // naddarte brzegi: góra i dół
    for (let j = 0; j < hh; j++) for (let i = 0; i < w; i++) {
      const u = i / S, v = j / S, n = fbm(u * 0.012, v * 0.022, seed), m0 = Math.min(1, Math.max(0, (n - 0.30) * 2.3)), m = MAT ? 0.62 + 0.20 * seg(m0, 0.24, 0.30) + 0.18 * seg(m0, 0.52, 0.58) : m0;
      const t = v - edge(u, seed + 5), b = H - v - edge(u, seed + 9), side = Math.min(u - 1.5 - 1.5 * vn(v * 0.2, 1, 3), W - u - 1.5 - 1.5 * vn(v * 0.2, 2, 4)), e = Math.min(t, b), o = 4 * (j * w + i);
      const grain = MAT ? 0 : (h(i * 0.37, j * 0.73) - 0.5) * 7 + (j % 4 < 2 ? 1.5 : -1.5) + (i % 5 < 2 ? 1 : -1);
      let k = (1 - dark) * (MAT ? (Math.min(e, side) < 16 ? 0.93 : 1) : 0.93 + 0.07 * Math.min(1, Math.min(e, side) / 26)); const lip = e < 4.5 ? 1 : 0; if (e >= 4.5 && e < 7) k *= 0.80 + 0.08 * (e - 4.5);
      const c = [198 + 52 * m, 183 + 58 * m, 174 + 61 * m]; for (let q = 0; q < 3; q++) d[o + q] = (lip ? [246, 240, 232][q] - 10 * vn(u, v, 8) : (c[q] + grain) * k);
      d[o + 3] = 255 * Math.min(1, Math.max(0, Math.min(e, side) * 1.2));
    }
    x.putImageData(im, 0, 0);
    for (let i = 0; i < (MAT ? 0 : 90); i++) { x.fillStyle = `rgba(90,70,66,${0.15 + 0.35 * h(i, seed + 20)})`; x.beginPath(); x.arc(h(i, seed + 21) * w, 30 + h(i, seed + 22) * (hh - 60), 0.8 + 2 * h(i, seed + 23), 0, 7); x.fill(); }
  });
}
/** Farba drukarska z ziarnem: pasek nagłówka. */
function band(x, X, Y, w, hh, text, no, size) {
  x.save(); x.beginPath(); x.rect(X, Y, w, hh); x.clip(); x.fillStyle = `rgba(${RED},.97)`; x.fillRect(X, Y, w, hh);
  if (!MAT) for (let i = 0; i < w * hh * 0.10; i++) { x.fillStyle = h(i, 3) > 0.5 ? 'rgba(170,100,98,.16)' : 'rgba(105,28,32,.18)'; x.fillRect(X + h(i, 1) * w, Y + h(i, 2) * hh, 1.6, 1.6); }
  x.restore(); x.fillStyle = '#f1e6de'; x.font = `${size}px Elite`; x.textBaseline = 'middle'; x.textAlign = 'left'; x.fillText(text, X + 14, Y + hh / 2 + 2); x.textAlign = 'right'; if (no) x.fillText(no, X + w - 14, Y + hh / 2 + 2); x.textAlign = 'left';
}
const line = (x, a, b, c, d) => { x.beginPath(); x.moveTo(a, b); x.lineTo(c, d); x.stroke(); };
const creases = (x) => { for (const [a, b, c, d] of [[W / 2, 8, W / 2, H - 8], [2, H / 3, W - 2, H / 3], [2, H * 2 / 3, W - 2, H * 2 / 3]]) { x.lineWidth = 1.6; x.strokeStyle = 'rgba(120,98,92,.34)'; line(x, a, b, c, d); x.strokeStyle = 'rgba(255,252,246,.28)'; line(x, a + 1.6, b + 1.6, c + 1.6, d + 1.6); } };

const base = paper(3, 0.02); { const x = base.getContext('2d'); x.scale(S, S);
  x.lineWidth = 1; x.strokeStyle = `rgba(${RED},.55)`; line(x, 20.5, 14, 20.5, H - 14); line(x, 25.5, 14, 25.5, H - 14);
  band(x, 36, 24, 660, 44, 'UNDEVIL INC.', 'S-16', 27); x.strokeStyle = `rgba(${RED},.95)`; x.lineWidth = 2; line(x, 36, 73, 696, 73);
  x.lineWidth = 0.8; x.strokeStyle = `rgba(${RED},.17)`; for (let i = 0; i <= 18; i++) line(x, 38 + i * 24, 88, 38 + i * 24, 520); for (let j = 0; j <= 18; j++) line(x, 38, 88 + j * 24, 470, 88 + j * 24);
  x.lineWidth = 1.5; x.strokeStyle = `rgba(${RED},.75)`; x.strokeRect(38, 88, 432, 432);
  for (let i = 0; i < 6; i++) { const y = 118 + i * 44; x.fillStyle = `rgba(${RED},.80)`; x.fillRect(490, y - 18, 34 + 30 * h(i, 5), 5); x.lineWidth = 1; x.strokeStyle = `rgba(${RED},.60)`; line(x, 490, y + 12, 694, y + 12); }
  x.setLineDash([9, 6]); x.lineWidth = 1.6; x.strokeStyle = `rgba(${RED},.80)`; x.strokeRect(490, 392, 204, 126); x.setLineDash([]); creases(x);
}
/** Spód arkusza (rysowany tak, jak widać go od tyłu): na środkowym lewym polu okładka złożonego druku. */
export const back = paper(41, 0.10); { const x = back.getContext('2d'); x.scale(S, S); creases(x);
  band(x, 14, 196, 332, 34, 'UNDEVIL INC.', 'S-16', 21); x.strokeStyle = `rgba(${RED},.95)`; x.lineWidth = 2; line(x, 14, 234, 346, 234);
  x.save(); x.translate(180, 296); x.fillStyle = `rgba(${INKC},.88)`; x.beginPath(); for (let i = 0; i < 80; i++) { const a = i / 80 * 6.2832, r = Math.floor(i / 4) % 2 ? 42 : 52; x.lineTo(Math.cos(a) * r, Math.sin(a) * r); } x.closePath(); x.arc(0, 0, 31, 0, 6.2832, true); x.fill(); for (let i = 0; i < 5; i++) { x.fillRect(-4, 8, 8, 26); x.rotate(6.2832 / 5); } x.beginPath(); x.arc(0, 0, 13, 0, 7); x.arc(0, 0, 5, 0, 7, true); x.fill(); x.restore();
  x.strokeStyle = `rgba(${RED},.7)`; x.lineWidth = 1.2; for (const s of [0, 1]) for (let i = 0; i < 4; i++) line(x, 30 + s * 226, 262 + i * 20, 30 + s * 226 + 74 - 22 * h(i, 9 + s), 262 + i * 20);
}

const front = canvas(W * S, H * S, () => {}), X = front.getContext('2d');
/** Kreska prowadzona piórem: część `u` łamanej. */
function pen(pts, u, w = 1.7, a = 0.88) {
  if (u <= 0) return; let L = 0; const len = pts.slice(1).map((p, i) => { const l = Math.hypot(p[0] - pts[i][0], p[1] - pts[i][1]); L += l; return l; }); let left = L * Math.min(1, u);
  X.lineWidth = w; X.strokeStyle = `rgba(${INKC},${a})`; X.beginPath(); X.moveTo(...pts[0]);
  for (let i = 0; i < len.length && left > 0; i++) { const k = Math.min(1, left / Math.max(len[i], 1e-6)); X.lineTo(pts[i][0] + (pts[i + 1][0] - pts[i][0]) * k, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * k); left -= len[i]; }
  X.stroke(); if (u < 1) { X.fillStyle = `rgba(${INKC},.95)`; X.beginPath(); }
}
const hand = (x0, y0, w, k) => Array.from({ length: Math.round(w / 2.4) }, (_, i) => { const u = i * 2.4, gap = vn(u * 0.055, k, 7) < 0.33; return [x0 + u + 2.2 * Math.sin(u * 0.9 + k), y0 - (gap ? 0 : 13 * Math.abs(Math.sin(u * 0.36 + 2 * vn(u * 0.1, k, 3))) * (0.5 + vn(u * 0.13, k, 5)))]; });
/** Przód arkusza: `u` – postęp kresek 0…1, `stamp` – odcisk pieczątki (obraz) albo null, `wet` – świeży tusz 0…1. */
export function paint(u, stamp, wet) {
  X.setTransform(1, 0, 0, 1, 0, 0); X.clearRect(0, 0, W * S, H * S); X.drawImage(base, 0, 0); X.scale(S, S); X.lineCap = X.lineJoin = 'round';
  const at = (a, b) => seg(u, a, b), cx = 254, y0 = 118, y1 = 492;
  // osie, wymiary, odnośniki – wokół miejsca na Maszynę
  X.setLineDash([14, 5, 3, 5]); pen([[cx, 98], [cx, 512]], at(0, 0.35), 1, 0.45); pen([[48, 306], [460, 306]], at(0.05, 0.40), 1, 0.45); X.setLineDash([]);
  pen([[76, y0 - 8], [cx, y0 - 8], [432, y0 - 8]], at(0.10, 0.45)); pen([[58, y1], [58, 306], [58, y0]], at(0.20, 0.55)); pen([[90, 506], [418, 506]], at(0.35, 0.65));
  const tip = (x, y, dx, dy, k) => { pen([[x + dx * 9 - dy * 4, y + dy * 9 - dx * 4], [x, y], [x + dx * 9 + dy * 4, y + dy * 9 + dx * 4]], k); pen([[x - dy * 9, y - dx * 9], [x + dy * 9, y + dx * 9]], k); };
  tip(76, y0 - 8, 1, 0, at(0.40, 0.48)); tip(432, y0 - 8, -1, 0, at(0.42, 0.5)); tip(58, y0, 0, 1, at(0.50, 0.58)); tip(58, y1, 0, -1, at(0.52, 0.6)); tip(90, 506, 1, 0, at(0.60, 0.7)); tip(418, 506, -1, 0, at(0.62, 0.72));
  [[446, 160, 400, 196], [446, 250, 414, 268], [446, 420, 404, 398]].forEach(([x, y, a, b], i) => { const k = 0.45 + 0.13 * i, r = 13; pen(Array.from({ length: 25 }, (_, j) => [x + Math.cos(j / 24 * 6.2832) * r, y + Math.sin(j / 24 * 6.2832) * r]), at(k, k + 0.14)); pen([[x - 11, y + (b - y) * 0.25], [a, b]], at(k + 0.1, k + 0.2)); if (u > k + 0.14) { X.fillStyle = `rgba(${INKC},.9)`; X.font = '17px Elite'; X.textAlign = 'center'; X.textBaseline = 'middle'; X.fillText(String(i + 1), x, y + 1); } });
  for (let i = 0; i < 6; i++) pen(hand(494, 126 + i * 44, 110 + 84 * h(i, 12), i * 3.7), at(0.12 + 0.13 * i, 0.32 + 0.13 * i), 1.6, 0.85);
  if (stamp) { X.save(); X.translate(591, 452); X.rotate(-0.075); X.globalCompositeOperation = 'multiply'; X.globalAlpha = 0.94; const w = 236, hh = w * stamp.height / stamp.width; X.drawImage(stamp, -w / 2, -hh / 2, w, hh); if (wet > 0) { X.globalAlpha = 0.55 * wet; X.drawImage(stamp, -w / 2, -hh / 2, w, hh); } X.restore(); }
  return front;
}
