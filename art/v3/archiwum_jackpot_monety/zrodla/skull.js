// Rogata czaszka z monety gry (ten sam znak co `icon_coin` i ../big_coin): ścieżka na płótnie, środek (cx, cy), `r` – promień monety. Wypełniać 'evenodd'.
export function skull(x, cx, cy, r) {
  const P = (a, b) => [cx + a * r, cy - b * r], mid = (a, b) => [(a[0] + b[0]) / 2, (a[1] + b[1]) / 2];
  const L = [[-0.455, 0.60], [-0.555, 0.44], [-0.565, 0.27], [-0.50, 0.13], [-0.435, 0.03], [-0.425, -0.12], [-0.37, -0.23], [-0.275, -0.31], [-0.265, -0.57]], R = L.slice(0, 7).reverse().map(([a, b]) => [-a, b]);
  x.beginPath(); x.moveTo(...P(...L[0]));
  for (let i = 1; i < 7; i++) x.quadraticCurveTo(...P(...L[i]), ...P(...mid(L[i], L[i + 1])));
  for (const q of [L[7], L[8], [-0.165, -0.585], [-0.165, -0.43], [-0.075, -0.43], [-0.075, -0.60], [0.075, -0.60], [0.075, -0.43], [0.165, -0.43], [0.165, -0.585], [0.265, -0.57], [0.275, -0.31]]) x.lineTo(...P(...q));
  for (let i = 0; i < 6; i++) x.quadraticCurveTo(...P(...R[i]), ...P(...mid(R[i], R[i + 1])));
  x.lineTo(...P(0.455, 0.60));
  for (const [a, b, c, d] of [[0.415, 0.36, 0.33, 0.265], [0.20, 0.205, 0, 0.205], [-0.20, 0.205, -0.33, 0.265], [-0.415, 0.36, -0.455, 0.60]]) x.quadraticCurveTo(...P(a, b), ...P(c, d));
  x.closePath();
  for (const s of [-1, 1]) { const [a, b] = P(s * 0.215, -0.02), e = r * 0.125; x.moveTo(a + e, b); x.ellipse(a, b, e, e, 0, 0, 7); }
  x.moveTo(...P(0, -0.13)); x.lineTo(...P(-0.055, -0.27)); x.lineTo(...P(0.055, -0.27)); x.closePath();
}
