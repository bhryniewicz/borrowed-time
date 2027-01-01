// Wbudowanie Maszyny w gniazdo: 34 klatki, 30 kl./s. Miara = px gry; y w górę, 0 = posadzka; z ku widzowi.
export const FPS = 30, FRAMES = 34, HIT = 21;
export const HOLE = 66, RIM = 78;            // promień otworu i obręczy
export const DEEP = -150;                    // skąd rusza podest (Maszyna cała pod posadzką)
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const seg = (t, a, b) => clamp((t - a) / (b - a));
export const smooth = (u) => u * u * (3 - 2 * u);
export const h = (i, k) => { const v = Math.sin(i * 127.1 + k * 311.7) * 43758.5453; return v - Math.floor(v); };

/** Klapa: najpierw opada na zamku, potem połówki wjeżdżają pod posadzkę. */
export const lidDrop = (f) => 9 * smooth(seg(f, 1, 3.5));
export const lidOpen = (f) => 72 * seg(f, 3, 9) ** 1.7;
/** Wysokość podestu: rozpęd, wyjazd ponad posadzkę, osiadanie na klatce HIT i małe odbicie. */
export function lift(f) {
  if (f <= 5) return DEEP;
  if (f <= 18) { const u = seg(f, 5, 18); return DEEP + (9 - DEEP) * (1 - (1 - u) ** 2.1) * smooth(Math.min(1, u * 3.2)); }
  if (f <= 19) return 10;
  if (f < HIT) return 10 - 10 * seg(f, 19, HIT) ** 2;
  return [0, -3, -1, 1.5, 0.5][f - HIT] ?? 0;
}
/** Kotwy: wyskakują z uszu obręczy, zawisają i wbijają się; na końcu chowają się w posadzce. */
export function anchor(f, i) {
  const d = [0.6, 0, 0, 0.6][i], g = f - d;
  if (g < 7) return -16;
  if (g < 12) { const u = seg(g, 7, 12); return -16 + 62 * (1 - (1 - u) ** 2.4); }
  if (g < 18.4) return 46 + 3 * Math.sin((g - 12) * 0.9);
  if (g < HIT - 0.6) return 46 + 8 * seg(g, 18.4, 19.4) - 54 * seg(g, 19.2, HIT - 0.6) ** 2;
  if (f < 28) return [0, 2.5, 1, 0][f - HIT] ?? 0;
  return -16 * smooth(seg(f, 28, 32));
}
