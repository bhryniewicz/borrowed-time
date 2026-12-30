// Duszek Ektoplazmy (kształt ikony icon_soul, gładko): canvas 800×1000 = pole x −0,8…0,8, y −1,05…0,95.
export const canvas = document.createElement('canvas'); canvas.width = 800; canvas.height = 1000;
const x = canvas.getContext('2d');
const X = (v) => (v + 0.8) * 500, Y = (v) => (0.95 - v) * 500;
/** o: fear 0…1 (oczy i usta), arms – uniesienie rąk, tail – falowanie ogona, look [x, y]; mat – płasko: 3 tony i gruby kontur. */
export function draw({ fear = 0, arms = 0, tail = 0, look = [0, 0] }, mat = false) {
  x.clearRect(0, 0, 800, 1000);
  const p = new Path2D(), M = (a, b) => p.moveTo(X(a), Y(b)), C = (...v) => p.bezierCurveTo(...v.map((n, i) => (i % 2 ? Y(n) : X(n))));
  const w = 0.05 * Math.sin(tail), w2 = 0.09 * Math.sin(tail - 0.9), u = 0.16 * arms;
  M(-0.05, 0.86);
  C(0.25, 0.87, 0.36, 0.62, 0.37, 0.34);                                  // głowa, prawa
  C(0.38, 0.24, 0.44, 0.20 + u, 0.53, 0.24 + u); C(0.60, 0.27 + u, 0.67, 0.18 + u, 0.61, 0.09 + u); C(0.55, 0.00 + u * 0.5, 0.42, -0.02, 0.36, -0.08);  // ręka
  C(0.32, -0.26, 0.33 + w, -0.42, 0.42 + w, -0.56);
  C(0.52 + w2, -0.72, 0.46 + w2, -0.94, 0.28 + w2, -0.98); C(0.34 + w2, -0.88, 0.26 + w, -0.74, 0.10 + w, -0.66);  // ogon
  C(-0.18, -0.54, -0.36, -0.32, -0.40, -0.06);
  C(-0.46, -0.03, -0.60, -0.05 + u * 0.5, -0.66, 0.06 + u); C(-0.71, 0.17 + u, -0.63, 0.26 + u, -0.55, 0.22 + u); C(-0.47, 0.19 + u, -0.44, 0.24, -0.42, 0.34);
  C(-0.42, 0.62, -0.32, 0.86, -0.05, 0.86); p.closePath();
  if (mat) {
    x.save(); x.fillStyle = '#4f7751'; x.fill(p); x.clip(p);
    x.fillStyle = '#86bd82'; x.save(); x.translate(-52, -26); x.fill(p); x.restore();                                     // światło z lewej-góry, cień po prawej
    x.fillStyle = '#b4d8a9'; x.beginPath(); x.ellipse(X(-0.20), Y(0.66), 62, 82, 0.55, 0, 7); x.fill();
    x.strokeStyle = '#4f7751'; x.lineWidth = 20; x.lineCap = 'round';
    for (const [a, b, c, d] of [[0.02, -0.10, 0.12, -0.62], [-0.2, -0.12, -0.08, -0.44]]) { x.beginPath(); x.moveTo(X(a), Y(b)); x.quadraticCurveTo(X((a + c) / 2 - 0.05), Y((b + d) / 2), X(c + w), Y(d)); x.stroke(); }
    const e = 1 + 0.35 * fear, hole = (a, b, rx, ry, r = 0) => { x.beginPath(); x.ellipse(X(a), Y(b), rx * 500, ry * 500, r, 0, 7); x.fill(); };
    x.fillStyle = '#121019'; hole(-0.19, 0.49, 0.092 * e, 0.130 * e, 0.08); hole(0.14, 0.49, 0.092 * e, 0.130 * e, -0.08); hole(-0.03, 0.235 - 0.05 * fear, 0.066 + 0.03 * fear, 0.080 + 0.10 * fear);
    x.fillStyle = '#e4efd9'; hole(-0.17 + look[0], 0.53 + look[1], 0.030, 0.036); hole(0.16 + look[0], 0.53 + look[1], 0.030, 0.036);
    x.restore(); x.strokeStyle = '#121019'; x.lineWidth = 17; x.lineJoin = 'round'; x.stroke(p); return;
  }
  x.save();
  x.shadowColor = 'rgba(96,220,110,.55)'; x.shadowBlur = 34; x.fillStyle = '#4c9a55'; x.fill(p); x.shadowBlur = 0;
  x.clip(p);
  let g = x.createLinearGradient(X(-0.4), Y(0.8), X(0.45), Y(-0.9));
  g.addColorStop(0, '#a5e09a'); g.addColorStop(0.35, '#6cb56b'); g.addColorStop(0.75, '#3c7f49'); g.addColorStop(1, '#2f6b45'); x.fillStyle = g; x.fillRect(0, 0, 800, 1000);
  g = x.createRadialGradient(X(-0.2), Y(0.62), 10, X(-0.1), Y(0.4), 330); g.addColorStop(0, 'rgba(222,255,205,.75)'); g.addColorStop(0.5, 'rgba(150,220,140,.18)'); g.addColorStop(1, 'rgba(20,60,34,.38)'); x.fillStyle = g; x.fillRect(0, 0, 800, 1000);
  // fałdy całunu i cień od prawej
  x.filter = 'blur(12px)'; x.strokeStyle = 'rgba(16,52,30,.55)'; x.lineWidth = 26;
  for (const [a, b, c, d] of [[0.30, 0.45, 0.16, -0.62], [0.05, 0.02, 0.12, -0.7], [-0.2, -0.02, -0.06, -0.55]]) { x.beginPath(); x.moveTo(X(a), Y(b)); x.quadraticCurveTo(X((a + c) / 2 - 0.05), Y((b + d) / 2), X(c + w), Y(d)); x.stroke(); }
  x.strokeStyle = 'rgba(200,255,185,.55)'; x.lineWidth = 16; x.stroke(p);
  x.filter = 'none';
  // twarz
  const e = 1 + 0.35 * fear, hole = (a, b, rx, ry, r = 0) => { x.beginPath(); x.ellipse(X(a), Y(b), rx * 500, ry * 500, r, 0, 7); x.fill(); };
  x.fillStyle = 'rgba(14,44,26,.55)'; hole(-0.19, 0.49, 0.105 * e, 0.145 * e, 0.08); hole(0.14, 0.49, 0.105 * e, 0.145 * e, -0.08);
  x.fillStyle = '#0a130e'; hole(-0.19, 0.49, 0.082 * e, 0.120 * e, 0.08); hole(0.14, 0.49, 0.082 * e, 0.120 * e, -0.08);
  x.fillStyle = '#e9ffe0'; const s = 0.026; hole(-0.17 + look[0], 0.53 + look[1], s, s * 1.2); hole(0.16 + look[0], 0.53 + look[1], s, s * 1.2);
  x.fillStyle = '#0a130e'; hole(-0.03, 0.235 - 0.05 * fear, 0.062 + 0.03 * fear, 0.075 + 0.10 * fear);
  x.fillStyle = 'rgba(60,120,70,.8)'; hole(-0.03, 0.19 - 0.15 * fear, 0.035 + 0.02 * fear, 0.03);
  x.restore();
  x.strokeStyle = 'rgba(8,20,13,.9)'; x.lineWidth = 7; x.lineJoin = 'round'; x.stroke(p);
}
