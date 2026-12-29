// Ikona naprawy Maszyny: klucz skrzyżowany z kołem zaworu (cena jest w Zaworach). Kadr i światło z icons_painted/kit.js.

const TAU = Math.PI * 2;
const polar = (r, a, cx = 0, cy = 0) => [cx + Math.cos(a) * r, cy + Math.sin(a) * r];
const disc = (cx, cy, r, n = 40) => Array.from({ length: n }, (_, i) => polar(r, i / n * TAU, cx, cy));
const turned = (a, cx = 0, cy = 0, s = 1) => ([x, y]) => [cx + s * (x * Math.cos(a) - y * Math.sin(a)), cy + s * (x * Math.sin(a) + y * Math.cos(a))];

/** Koło zaworu: gruby garbaty wieniec, cztery szprychy, stalowa nakrętka. R – promień, tilt – obrót szprych. */
function wheel(k, cx, cy, R, z, tilt = 0, hub = true) {
  const rim = Array.from({ length: 200 }, (_, i) => polar(R * (0.94 + 0.06 * Math.cos(i / 200 * TAU * 8)), i / 200 * TAU + tilt, cx, cy));
  const at = turned(tilt, cx, cy, R), half = 0.15, r = 0.62, a = Math.asin(half / r), holes = [];
  for (let q = 0; q < 4; q++) {
    const arc = Array.from({ length: 17 }, (_, i) => polar(r, a + (Math.PI / 2 - 2 * a) * i / 16));
    holes.push([[half, half], ...arc].map(([x, y]) => at([[x, y], [-y, x], [-x, -y], [y, -x]][q])));
  }
  k.plate(rim, { ramp: 'red', part: 1, h: 0.08, bevel: 0.1 * R, lift: 0.14 * R, holes, pos: [0, 0, z] });
  if (!hub) return;  // środek zasłania klucz
  k.turn([[0, 0.3 * R], [0.24 * R, 0.3 * R], [0.34 * R, 0.16 * R], [0.36 * R, -0.05]], { ramp: 'red', part: 1, pos: [cx, cy, z + 0.08] });
  k.plate(Array.from({ length: 6 }, (_, i) => polar(0.2 * R, i * TAU / 6 + tilt, cx, cy)), { ramp: 'steel', part: 2, h: 0.1, bevel: 0.03, pos: [0, 0, z + 0.08 + 0.28 * R] });
}

/** Klucz płaski: widełki u góry, oczko u dołu. L – pół długości, w – grubość trzonu (połowa). */
function spanner(k, at, z, L = 1.24, w = 0.12) {
  const half = [[0.13, L - 0.34], [0.15, L - 0.02], [0.27, L + 0.0], [0.38, L - 0.14], [0.42, L - 0.34], [0.34, L - 0.55], [0.19, L - 0.68], [w, L - 0.82],
    [w * 0.95, -L + 0.62], [0.23, -L + 0.5], [0.31, -L + 0.27], [0.25, -L + 0.06], [0.1, -L - 0.03]];
  const all = [...half, ...half.slice().reverse().map(([x, y]) => [-x, y])].map(at);
  k.plate(all, { ramp: 'steel', part: 5, h: 0.1, bevel: 0.085, lift: 0.1, pos: [0, 0, z] });
  k.plate(disc(0, -L + 0.25, 0.12).map(at), { ramp: 'ink', part: 5, h: 0.01, bevel: 0, pos: [0, 0, z + 0.3] });  // oczko
}

/** Klucz nastawny: stała szczęka, ruchoma szczęka niżej i radełko. */
function shifter(k, at, z, L = 1.24) {
  const body = [[-0.36, L - 0.02], [0.05, L + 0.02], [0.12, L - 0.1], [-0.1, L - 0.2], [-0.12, L - 0.46], [0.36, L - 0.5], [0.4, L - 0.64], [0.2, L - 0.84],
    [0.15, L - 1.02], [0.15, -L + 0.4], [0.17, -L + 0.2], [0.1, -L + 0.03], [-0.1, -L + 0.03], [-0.17, -L + 0.2], [-0.15, -L + 0.4], [-0.15, L - 1.0], [-0.34, L - 0.72], [-0.43, L - 0.36]];
  k.plate(body.map(at), { ramp: 'steel', part: 5, h: 0.1, bevel: 0.075, lift: 0.1, pos: [0, 0, z] });
  k.plate(disc(0, -L + 0.2, 0.075).map(at), { ramp: 'ink', part: 5, h: 0.01, bevel: 0, pos: [0, 0, z + 0.3] });
  k.plate([[0.16, L - 0.13], [0.42, L - 0.2], [0.46, L - 0.46], [0.1, L - 0.42], [0.1, L - 0.32]].map(at), { ramp: 'steel', part: 6, tone: 0.95, h: 0.1, bevel: 0.06, pos: [0, 0, z] });
  k.plate([[-0.02, L - 0.8], [0.18, L - 0.76], [0.18, L - 0.6], [-0.02, L - 0.6]].map(at), { ramp: 'ink', part: 6, h: 0.02, bevel: 0, pos: [0, 0, z + 0.18] });
}

const A = -Math.PI / 4;
export const ICONS = {
  /** a: klucz płaski na ukos przez środek koła. */
  a(k) { wheel(k, 0, 0, 0.92, -0.3, 0, false); spanner(k, turned(A), -0.1); },
  /** b: koło niżej z prawej, klucz oparty z lewej – oba kształty osobno. */
  b(k) { wheel(k, 0.34, -0.36, 0.66, 0.1, 0.0); spanner(k, turned(-A, -0.1, 0.1, 0.98), -0.45); },
  /** c: klucz nastawny przed kołem. */
  c(k) { wheel(k, 0, 0, 0.92, -0.3, 0, false); shifter(k, turned(A), -0.1); },
};
