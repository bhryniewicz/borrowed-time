// Podmalówki G5: znaki stanu Maszyny na sali – wyłączona (znak zasilania) i spowolniona (szewrony w dół).

const arc = (R, from, to, n = 48) => Array.from({ length: n + 1 }, (_, i) => {
  const a = (from + (to - from) * i / n) * Math.PI / 180;
  return [Math.cos(a) * R, Math.sin(a) * R - 0.08];
});

/** Pierścień otwarty u góry i kreska – znak wyłącznika, gruby, żeby trzymał się w 26 px. */
function off(k) {
  const R = 0.80, r = 0.50, a = 40;
  k.plate([...arc(R, 90 + a, 450 - a), ...arc(r, 450 - a, 90 + a)], { ramp: 'red', part: 1, h: 0.16, bevel: 0.05 });
  k.plate([[-0.155, 0.02], [0.155, 0.02], [0.155, 0.98], [-0.155, 0.98]], { ramp: 'red', part: 2, h: 0.2, bevel: 0.05 });
}

/** Dwa grube kątowniki w dół: odwrotność znaku przyspieszenia (szewrony w górę przy wzmocnionej Maszynie). */
function slow(k) {
  const chevron = (y, part) => k.plate([[-0.86, y + 0.62], [0, y + 0.02], [0.86, y + 0.62], [0.86, y + 0.16], [0, y - 0.46],
    [-0.86, y + 0.16]], { ramp: 'bone', part, h: 0.2, bevel: 0.07 });
  chevron(0.36, 1);
  chevron(-0.46, 2);
}

export const ICONS = { off, slow };
