// Pozy bossa 7 (Krupier): każdy stan to funkcja klatki -> parametry lalki. px = px ilustracji, kąty w stopniach.
const TAU = Math.PI * 2, sin = Math.sin, cos = Math.cos;
const cl = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x)), ss = (a, b, x) => { const t = cl((x - a) / (b - a)); return t * t * (3 - 2 * t); };
export const STRIDE = 103; // droga stopy w podporze
export const COUNT = { idle: 10, walk: 20, attack: 12, hit: 5, die: 16 };
export const HIT = { attack: 7, hit: 0, die: 8 };
const base = () => ({ bob: 0, lean: 0, yaw: 0, twist: 0, shX: 0, clawF: 0, clawH: 0, clawUp: 0, hatX: 0, hatY: 0, hatR: 0, headX: 0, headY: 0,
  lever: 0, levX: 0, levY: 0, reel: [0, 0, 0], blur: 0, glow: 1, eyes: 1, footA: [0, 0, 0], footB: [0, 0, 0], ripple: 0, ripA: 5, chips: 0, burst: -1,
  sink: 0, hatDrop: 0, dissolve: 0, dark: 0, smoke: 0, squash: 0 });
const keys = (k, x) => { // [[klatka, wartość], ...] gładko między kluczami
  let i = 0; while (i < k.length - 1 && x >= k[i + 1][0]) i++;
  if (i === k.length - 1) return k[i][1]; if (x <= k[0][0]) return k[0][1];
  return k[i][1] + (k[i + 1][1] - k[i][1]) * ss(k[i][0], k[i + 1][0], x);
};
function foot(u) { // u 0–1: 0–0,56 podpór (równo wstecz), dalej przeniesienie łukiem
  const S = 0.56, half = STRIDE * S; u = ((u % 1) + 1) % 1; // 2 * STRIDE na pętlę, więc podpór cofa się 2*STRIDE*S
  if (u < S) return [half - 2 * STRIDE * u, 0, u < .07 ? -9 * (1 - u / .07) : u > .46 ? 16 * (u - .46) / .1 : 0];
  const t = (u - S) / (1 - S), e = t * t * (3 - 2 * t);
  return [-half + 2 * half * e, 40 * sin(Math.PI * Math.pow(t, .8)), 16 + (-25) * e];
}
export function pose(state, i) {
  const p = base(), n = COUNT[state], u = i / n, a = u * TAU;
  if (state === 'idle') {
    p.bob = 5 * sin(a); p.shX = 3 * sin(a - .6); p.yaw = 2.5 * sin(a); p.clawF = 3 * sin(a - .9); p.clawH = 7 * sin(a - 1.6);
    p.hatR = 1.5 * sin(a - 1); p.hatY = 2 * sin(a - .7); p.lever = 2.5 * sin(a - .5); p.levY = -3 * sin(a - .3);
    p.reel = [0, 0, 0]; p.glow = 1 + .1 * sin(a * 2); p.eyes = 1 + .15 * sin(a + 1); p.ripple = a; p.ripA = 4;
  } else if (state === 'walk') { // kolebie się jak pewny siebie gracz: cały ciężar na nogę, kapelusz i szpony z opóźnieniem
    p.footA = foot(u); p.footB = foot(u + .5);
    p.bob = -11 * Math.pow(Math.abs(cos(a + .15)), 1.6) + 7; p.squash = .012 * cos(2 * a);
    p.shX = 17 * sin(a + .35); p.lean = 2.2 + 3.1 * sin(a + .2); p.yaw = 9 * cos(a + .1); p.twist = -7 * cos(a - .2);
    p.clawF = 11 * cos(a - .5) - 2; p.clawH = 13 * cos(a - 1.2); p.clawUp = 8 * cos(a - .3);
    p.headX = 5 * sin(a - .2); p.headY = 3 * cos(2 * a - .8);
    p.hatR = 3.2 * sin(a - .9); p.hatY = 4 * cos(2 * a - 1.4); p.lever = -7 * cos(a - .35); p.levY = 7 * cos(2 * a - .5); p.levX = 5 * cos(a);
    p.reel = [3 * u, 4 * u, 5 * u]; p.blur = .1; p.glow = .95 + .12 * cos(2 * a); p.ripple = a; p.ripA = 9;
  } else if (state === 'attack') { // zamach dźwignią – szarpnięcie w dół – 777 i wyrzut żetonów – powrót
    p.lever = keys([[0, 0], [2, -16], [5, -30], [6, 20], [7, 96], [8, 104], [9.5, 76], [12, 0]], i);
    p.levX = keys([[0, 0], [5, -10], [7, 14], [9, 10], [12, 0]], i); p.levY = keys([[0, 0], [5, 26], [7, -22], [9, -14], [12, 0]], i);
    p.lean = keys([[0, 0], [5, -6], [7, 8.5], [8, 7], [12, 0]], i); p.shX = keys([[0, 0], [5, -20], [7, 26], [9, 16], [12, 0]], i);
    p.yaw = keys([[0, 0], [5, -13], [7, 13], [9, 8], [12, 0]], i); p.bob = keys([[0, 0], [5, 12], [7, -20], [8, -14], [12, 0]], i);
    p.clawF = keys([[0, 0], [4, -20], [5, -24], [7, 22], [9, 12], [12, 0]], i); p.clawH = keys([[0, 0], [5, -22], [7, 18], [8, 26], [12, 0]], i);
    p.clawUp = keys([[0, 0], [5, 34], [7, -12], [12, 0]], i);
    p.hatR = keys([[0, 0], [5, 4], [7, -7], [8, 5], [10, -2], [12, 0]], i); p.hatY = keys([[0, 0], [6, 0], [7, 16], [8, 8], [9, 0]], i);
    const r = [0, .6, 1.35, 2.25, 3.3, 4.4, 5.6, 7, 7, 7, 7, 7][i]; p.reel = [r, r, r]; p.blur = i > 0 && i < 7 ? .06 + .03 * i : 0;
    p.glow = [1, .9, .85, .9, 1, 1.15, 1.4, 2.3, 1.9, 1.5, 1.2, 1.05][i]; p.eyes = [1, 1.1, 1.3, 1.5, 1.7, 1.9, 2, 2.4, 2, 1.5, 1.2, 1][i];
    p.burst = i >= 7 ? (i - 6) / 6 : -1; p.ripple = a; p.ripA = keys([[0, 4], [7, 16], [12, 4]], i);
  } else if (state === 'hit') {
    const k = [1, .8, .45, .2, .05][i], s = [1, -.4, .5, -.2, 0][i];
    p.lean = -9 * k; p.shX = -26 * k; p.bob = -10 * k; p.yaw = -12 * k; p.hatR = 9 * s; p.hatY = 26 * k * (i ? .8 : .5); p.hatX = -10 * k; p.headX = -10 * k;
    p.clawF = 24 * k; p.clawH = -28 * k; p.clawUp = 22 * k; p.lever = -20 * k; p.levY = 12 * k; p.glow = [2, .5, 1.3, .7, 1][i]; p.eyes = [.3, .5, .8, 1, 1][i];
    p.reel = [.12 * k, -.1 * k, .2 * k]; p.ripA = 5 + 8 * k; p.ripple = i; p.burst = i < 4 ? .12 + .12 * i : -1; p.few = 1;
  } else { // śmierć: szarpnięcie, bębny gasną po kolei, szata siada, dźwignia pada, kapelusz spada ostatni; popiół
    p.sink = keys([[1, 0], [3, .1], [8, .72], [10, .76], [15, .8]], i); p.lean = keys([[0, -8], [2, -5], [6, 9], [8, 4], [16, 3]], i);
    p.shX = keys([[0, -18], [3, 6], [7, 24], [16, 20]], i); p.yaw = keys([[0, -10], [4, 8], [16, 6]], i);
    p.clawF = keys([[0, 26], [3, -14], [8, -8], [16, -8]], i); p.clawH = keys([[0, -30], [4, -34], [8, 0]], i); p.clawUp = keys([[0, 26], [4, 10], [8, 0]], i);
    p.lever = keys([[0, -18], [3, -8], [6, 34], [8, 80], [9, 72], [10, 78]], i); p.levX = keys([[3, 0], [8, 26]], i);
    p.hatR = keys([[0, 8], [3, -6], [6, 14], [9, -12], [10, -4], [16, -4]], i); p.hatX = keys([[3, 0], [9, 34], [16, 36]], i);
    p.hatY = keys([[0, 14], [3, 34], [6, 70], [8, 40], [9, 0], [10, 8], [11, 0]], i);
    p.reel = [Math.min(i, 3) * .7, Math.min(i, 5) * .7, Math.min(i, 7) * .7]; p.blur = i < 7 ? .08 : 0;
    p.glow = [2, .4, 1.6, .3, 1.1, .3, .7, .15, .4, .05, 0, 0, 0, 0, 0, 0][i]; p.eyes = [.5, 1.4, 1.2, 1, .8, .6, .45, .3, .15, 0, 0, 0, 0, 0, 0, 0][i];
    p.dissolve = keys([[9, 0], [15, .93]], i); p.dark = p.dissolve * .35; p.ripA = 8; p.ripple = i * .5; p.burst = i >= 2 ? (i - 1) / 9 : -1; p.few = 2;
  }
  p.chips = state === 'walk' || state === 'idle' ? u : 0; p.smoke = u;
  return p;
}
