// Demon: rysunek 2D (czarna rogata sylwetka, postrzępiony płaszcz, szpony, żarzące się oczy) na płótnie 640×800.
// Układ lokalny: jednostki kapsuły, środek (0, 0) = kark; +y w górę. Płótno obejmuje x ±0.8, y od −1.05 do 0.95.
export const BOX = { x: 0.8, y0: -1.05, y1: 0.95 }, W = 800, H = 1000;
const mk = () => { const c = document.createElement('canvas'); c.width = W; c.height = H; return c; };
export const canvas = mk();
const shape = mk(), rim = mk(), ctx = canvas.getContext('2d'), sc = shape.getContext('2d'), rc = rim.getContext('2d');
const S = W / (2 * BOX.x);
const h = (i, k) => { const v = Math.sin(i * 91.7 + k * 213.3) * 43758.5453; return v - Math.floor(v); };
const base = (c) => c.setTransform(S, 0, 0, -S, BOX.x * S, BOX.y1 * S);
/** Zwężający się pas po krzywej a → c → b. */
function strip(c, a, m, b, w0, w1 = 0) {
  const n = 18, L = [], R = [];
  for (let i = 0; i <= n; i++) {
    const u = i / n, v = 1 - u, x = v * v * a[0] + 2 * u * v * m[0] + u * u * b[0], y = v * v * a[1] + 2 * u * v * m[1] + u * u * b[1];
    let dx = 2 * v * (m[0] - a[0]) + 2 * u * (b[0] - m[0]), dy = 2 * v * (m[1] - a[1]) + 2 * u * (b[1] - m[1]);
    const l = Math.hypot(dx, dy) || 1, w = (w0 + (w1 - w0) * u) / 2 * (1 - 0.12 * Math.sin(u * 9));
    dx /= l; dy /= l;
    L.push([x - dy * w, y + dx * w]); R.push([x + dy * w, y - dx * w]);
  }
  c.beginPath(); c.moveTo(...L[0]);
  for (const q of L.concat(R.reverse())) c.lineTo(...q);
  c.closePath(); c.fill();
}
/** rim – siła światła krawędzi i fałd (1 = wersja lśniąca, mniej = matowe presety). */
export function draw(d, t, rim_k = 1) {
  const { up = 0, arms = 0, press = 0 } = d;
  sc.setTransform(1, 0, 0, 1, 0, 0); sc.clearRect(0, 0, W, H); base(sc);
  sc.fillStyle = '#000'; sc.lineJoin = 'round';
  // strzępy płaszcza: w zawieszeniu falują w dół, w spadaniu lecą w górę
  const N = 15;
  for (let i = 0; i < N; i++) {
    const s = i / (N - 1) * 2 - 1, q = Math.abs(s), ax = s * 0.33, ay = -0.36 + 0.20 * q ** 3;
    const len = 0.20 + 0.15 * h(i, 1), sway = 0.055 * Math.sin(t * 4.6 + i * 1.3) + 0.02 * Math.sin(t * 9 + i * 2.1);
    const hang = [ax + s * 0.10 + sway, ay - len], fly = [s * (0.36 + 0.14 * h(i, 2)) + 0.03 * Math.sin(t * 31 + i * 2), ay + (0.16 + 0.62 * h(i, 3)) * (0.35 + 0.65 * q)];
    const lift = up * Math.min(1, Math.max(0, (q - 0.30) * 3)), b = [(hang[0] + (fly[0] - hang[0]) * lift) * (1 - 0.35 * up * (1 - lift / (up || 1))), hang[1] + (fly[1] - hang[1]) * lift - 0.10 * (up - lift)];
    const m = [(ax + b[0]) / 2 + s * (0.05 + 0.13 * lift) - sway * 0.6, (ay + b[1]) / 2 - 0.10 * lift];
    strip(sc, [ax * 0.88, ay + 0.07], m, b, 0.135 - 0.03 * up, 0.006);
  }
  // tułów z kapturem
  const br = 0.008 * Math.sin(t * 3.1), nar = 1 - 0.18 * up;
  sc.beginPath(); sc.moveTo(0, 0.185);
  for (const m of [1, -1]) {
    const P = m > 0 ? [[0.12, 0.185, 0.165, 0.10, 0.165, 0.0], [0.165, -0.06, 0.20, -0.075, 0.26, -0.10], [0.36, -0.14, 0.375 * nar, -0.26, 0.355 * nar, -0.36], [0.24, -0.47, 0.10, -0.47, 0, -0.45]]
      : [[-0.10, -0.47, -0.24, -0.47, -0.355 * nar, -0.36], [-0.375 * nar, -0.26, -0.36, -0.14, -0.26, -0.10], [-0.20, -0.075, -0.165, -0.06, -0.165, 0.0], [-0.165, 0.10, -0.12, 0.185, 0, 0.185]];
    for (const p of P) sc.bezierCurveTo(p[0], p[1] + br, p[2], p[3] + br, p[4], p[5] + br);
  }
  sc.closePath(); sc.fill();
  // rogi z załamaniem
  for (const m of [-1, 1]) {
    strip(sc, [m * 0.075, 0.08], [m * 0.27, 0.13], [m * 0.262, 0.335], 0.125, 0.045);
    strip(sc, [m * 0.264, 0.30], [m * 0.262, 0.40], [m * 0.175, 0.47], 0.056, 0.003);
    strip(sc, [m * 0.13, 0.03], [m * 0.21, 0.03], [m * 0.275, 0.075], 0.075, 0.004);  // ucho
  }
  // ręce: w górę (spadanie), wzdłuż płaszcza albo na szkle
  for (const m of [-1, 1]) {
    const fl = 0.03 * Math.sin(t * 27 + m * 2), rest = [m * 0.345, -0.34], air = [m * (0.47 + fl), 0.30 + fl], glass = [m * 0.365, -0.03 + 0.02 * Math.sin(t * 8 + m)];
    const hand = [0, 1].map((k) => rest[k] * (1 - Math.max(arms, press)) + (arms > press ? air[k] * arms : glass[k] * press) + 0);
    const el = [m * (0.40 + 0.08 * arms), -0.22 - 0.08 * press];
    strip(sc, [m * 0.22, -0.13], el, hand, 0.13, 0.055);
    const dir = arms > 0.4 ? [m * 0.35, 1] : press > 0.3 ? [m * 0.10, 1] : [m * 0.15, -1], spread = 0.050;
    for (let i = 0; i < 4; i++) {
      const k = i - 1.5, tip = [hand[0] + dir[0] * 0.12 + k * spread * 1.25, hand[1] + dir[1] * (0.135 - 0.018 * Math.abs(k))];
      strip(sc, [hand[0] + k * 0.017, hand[1] - dir[1] * 0.01], [hand[0] + k * spread * 1.5, hand[1] + dir[1] * 0.07], tip, 0.034, 0.002);
    }
  }
  // światło krawędzi: sylwetka minus jej przesunięta kopia
  const edge = (dx, dy, blur, col) => {
    rc.setTransform(1, 0, 0, 1, 0, 0); rc.globalCompositeOperation = 'source-over'; rc.clearRect(0, 0, W, H); rc.filter = 'none';
    rc.drawImage(shape, 0, 0); rc.globalCompositeOperation = 'source-in'; rc.fillStyle = col; rc.fillRect(0, 0, W, H);
    rc.globalCompositeOperation = 'destination-out'; rc.filter = `blur(${blur}px)`; rc.drawImage(shape, dx, dy); rc.filter = 'none';
  };
  ctx.setTransform(1, 0, 0, 1, 0, 0); ctx.globalCompositeOperation = 'source-over'; ctx.globalAlpha = 1; ctx.clearRect(0, 0, W, H);
  ctx.drawImage(shape, 0, 0);
  ctx.globalCompositeOperation = 'source-atop';
  const g = ctx.createLinearGradient(0, 0, 0, H); g.addColorStop(0.25, '#0a0b0c'); g.addColorStop(0.62, '#101412'); g.addColorStop(1, '#0c1a12');
  ctx.fillStyle = g; ctx.fillRect(0, 0, W, H);
  // fałdy płaszcza
  base(ctx); ctx.filter = 'blur(2.5px)';
  for (let i = 0; i < 9; i++) {
    const s = i / 8 * 2 - 1;
    ctx.fillStyle = i % 2 ? `rgba(62,84,72,${0.55 * rim_k})` : 'rgba(0,0,0,.9)';
    strip(ctx, [s * 0.10, -0.06], [s * 0.17, -0.20], [s * 0.33, -0.50], 0.012, 0.035);
  }
  ctx.filter = 'none'; ctx.setTransform(1, 0, 0, 1, 0, 0);
  ctx.globalAlpha = rim_k; edge(9, 11, 5, '#5d8f6d'); ctx.drawImage(rim, 0, 0);
  edge(3, 4, 1.6, '#a9d3ae'); ctx.globalAlpha = 0.8 * rim_k ** 2; ctx.drawImage(rim, 0, 0); ctx.globalAlpha = 0.6 * rim_k;
  edge(-6, 5, 4, '#2f6a45'); ctx.drawImage(rim, 0, 0); ctx.globalAlpha = 1;
  // mrok pod kapturem i oczy
  base(ctx);
  const f = ctx.createRadialGradient(0, -0.01, 0.02, 0, -0.01, 0.155); f.addColorStop(0, 'rgba(2,2,3,1)'); f.addColorStop(0.7, 'rgba(2,2,3,.95)'); f.addColorStop(1, 'rgba(2,2,3,0)');
  ctx.fillStyle = f; ctx.fillRect(-0.2, -0.18, 0.4, 0.34);
  const [ew, eh0] = d.eye ?? [1, 1], eh = Math.max(0.06, eh0 * (d.blink ?? 1));
  for (const m of [-1, 1]) {
    ctx.save(); ctx.translate(m * 0.077, -0.012); ctx.scale(m * ew, eh);
    const q = ctx.createRadialGradient(0, 0, 0, 0, 0, 0.13); q.addColorStop(0, 'rgba(255,190,110,.75)'); q.addColorStop(0.35, 'rgba(214,120,50,.30)'); q.addColorStop(1, 'rgba(120,60,20,0)');
    ctx.fillStyle = q; ctx.fillRect(-0.14, -0.14, 0.28, 0.28);
    const eye = (k) => { ctx.beginPath(); ctx.moveTo(-0.052 * k, -0.026 * k); ctx.quadraticCurveTo(0.012 * k, 0.012 * k, 0.062 * k, 0.040 * k); ctx.quadraticCurveTo(0.050 * k, -0.034 * k, 0.0, -0.040 * k); ctx.quadraticCurveTo(-0.032 * k, -0.040 * k, -0.052 * k, -0.026 * k); ctx.fill(); };
    ctx.fillStyle = '#e2923c'; eye(1.12); ctx.fillStyle = '#ffdc9c'; eye(0.94); ctx.fillStyle = '#fff6e2'; ctx.translate(0.008, -0.010); eye(0.52);
    ctx.restore();
  }
}
