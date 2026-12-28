// Ikona STWORÓW w Dzienniku (29.12.2026, autor: „cały diablik, jeden wielki, a nie sama głowa”): krępa postać od frontu –
// rogi, nietoperze skrzydła, ogon z grotem i widły. Duża głowa, żeby twarz czytała się przy 84 px. Maluje art/v3/gen_journal.py.
import { smooth, mirror } from '/kit.js';

const flip = (pts, s) => pts.map(([x, y, z]) => [x * s, y, z ?? 0]);

export const ICONS = {
  creatures(k) {
    // skrzydła za plecami: błona z trzema ząbkami i kostne palce
    for (const s of [1, -1]) {
      const web = [[0.16, 0.08], [0.50, 0.44], [0.98, 0.62], [1.02, 0.22], [0.92, -0.20], [0.76, -0.04], [0.62, -0.34],
        [0.46, -0.14], [0.24, -0.32]];
      k.plate(flip(web, s), { ramp: 'red', part: 1, tone: 0.42, h: 0.03, bevel: 0.02, pos: [0, 0, -0.45] });
      const at = [0.50, 0.42];
      for (const tip of [[0.98, 0.60], [0.91, -0.17], [0.62, -0.31]]) {
        k.tube(flip([[...at, 0], [(at[0] + tip[0]) / 2 + 0.05, (at[1] + tip[1]) / 2 + 0.05, 0.02], [...tip, 0]], s), 0.034,
          { ramp: 'red', part: 1, tone: 0.95, pos: [0, 0, -0.38] });
      }
      k.tube(flip([[0.16, 0.05, 0], [0.34, 0.20, 0.02], [...at, 0]], s), 0.05, { ramp: 'red', part: 1, tone: 0.95, pos: [0, 0, -0.38] });
    }
    // ogon: od bioder łukiem w prawo, grot w górę
    k.tube([[0.12, -0.62, -0.3], [0.42, -0.84, -0.28], [0.74, -0.80, -0.26], [0.82, -0.56, -0.25]], 0.055, { ramp: 'red', part: 2, tone: 0.9 });
    k.plate([[0.82, -0.28], [1.00, -0.60], [0.83, -0.52], [0.64, -0.58]], { ramp: 'red', part: 2, tone: 1.1, h: 0.08, bevel: 0.035, pos: [0, 0, -0.28] });
    // nogi z kopytami
    for (const s of [1, -1]) {
      k.tube(flip([[0.13, -0.46, 0], [0.25, -0.66, 0.08], [0.20, -0.86, 0]], s), 0.125, { ramp: 'red', part: 3 + (s > 0), tone: 0.85 });
      k.plate(flip([[0.09, -0.86], [0.31, -0.86], [0.38, -1.05], [0.04, -1.05]], s), { ramp: 'dark', part: 5 + (s > 0), tone: 1.3, h: 0.2, bevel: 0.03, pos: [0, 0, 0] });
    }
    // tułów z jaśniejszym brzuchem
    k.ball(0.36, { ramp: 'red', part: 7, scale: [0.94, 1.02, 0.7], pos: [0, -0.32, 0.12] });
    k.ball(0.2, { ramp: 'red', part: 7, tone: 1.25, scale: [0.95, 1.15, 0.5], pos: [0, -0.36, 0.33] });
    // widły w lewej ręce (dla widza), druga ręka na biodrze
    k.tube([[-0.74, -1.02, 0.2], [-0.74, 0.44, 0.2]], 0.042, { ramp: 'bone', part: 8, tone: 0.75 });
    k.tube([[-0.96, 0.80, 0.2], [-0.95, 0.52, 0.2], [-0.74, 0.42, 0.2], [-0.53, 0.52, 0.2], [-0.52, 0.80, 0.2]], 0.042, { ramp: 'bone', part: 8 });
    k.tube([[-0.74, 0.40, 0.2], [-0.74, 0.86, 0.2]], 0.042, { ramp: 'bone', part: 8 });
    for (const [x, y] of [[-0.96, 0.80], [-0.74, 0.88], [-0.52, 0.80]]) {
      k.plate([[x - 0.075, y - 0.05], [x + 0.075, y - 0.05], [x, y + 0.19]], { ramp: 'bone', part: 8, tone: 1.1, h: 0.05, bevel: 0.02, pos: [0, 0, 0.17] });
    }
    k.tube([[-0.28, -0.14, 0.14], [-0.50, -0.34, 0.24], [-0.70, -0.20, 0.32]], 0.092, { ramp: 'red', part: 9 });
    k.ball(0.13, { ramp: 'red', part: 9, tone: 1.15, pos: [-0.74, -0.16, 0.34] });
    k.tube([[0.28, -0.14, 0.14], [0.55, -0.30, 0.2], [0.34, -0.52, 0.36]], 0.092, { ramp: 'red', part: 10 });
    // głowa: rogi, uszy, brwi, oczy, uśmiech z kłami
    for (const s of [1, -1]) {
      const horn = smooth(flip([[0.12, 0.62], [0.30, 0.52], [0.47, 0.70], [0.50, 1.06], [0.33, 0.84]], s), 60);
      k.plate(horn, { ramp: 'bone', part: 11 + (s > 0), h: 0.1, bevel: 0.06, lift: 0.08, pos: [0, 0, 0.12] });
      k.plate(flip([[0.36, 0.38], [0.70, 0.46], [0.54, 0.14], [0.38, 0.14]], s), { ramp: 'red', part: 13 + (s > 0), tone: 0.8, h: 0.08, bevel: 0.04, pos: [0, 0, 0.16] });
    }
    const face = smooth(mirror([[0, 0.72], [0.28, 0.66], [0.45, 0.42], [0.42, 0.14], [0.24, -0.08], [0, -0.18]]), 160);
    k.plate(face, { ramp: 'red', part: 15, tone: 1.05, h: 0.2, bevel: 0.16, lift: 0.2, pos: [0, 0, 0.3] });
    for (const s of [1, -1]) {
      k.plate(flip([[0.055, 0.25], [0.33, 0.46], [0.36, 0.28], [0.22, 0.17], [0.10, 0.18]], s), { ramp: 'ink', part: 16, h: 0.02, bevel: 0, pos: [0, 0, 0.75] });
      k.plate(flip([[0.10, 0.245], [0.30, 0.37], [0.30, 0.28], [0.20, 0.215]], s), { ramp: 'bone', part: 16, tone: 1.5, h: 0.02, bevel: 0, pos: [0, 0, 0.8] });
    }
    k.plate(mirror([[0, 0.00], [0.14, 0.02], [0.28, 0.09], [0.18, -0.06], [0, -0.10]]), { ramp: 'ink', part: 17, h: 0.02, bevel: 0, pos: [0, 0, 0.75] });
    for (const s of [1, -1]) {
      k.plate(flip([[0.11, 0.03], [0.20, 0.06], [0.145, -0.055]], s), { ramp: 'bone', part: 17, tone: 1.5, h: 0.02, bevel: 0, pos: [0, 0, 0.8] });
    }
  },
};
