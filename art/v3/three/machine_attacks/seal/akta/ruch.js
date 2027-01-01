// karta: wyskok z lekkim przechyłem, od klatki 4 z odciskiem (stempel trafia w tej samej chwili), docisk o 2 px; lot: pełny obrót na pętlę.
export const REST = ['karta', 9];
const w = (k, y, rz, znak = 0) => ({ k, y, rz, znak, rx: .05 });
export const POZY = {
  karta: [w(.5, -.5, -.5), w(.85, .05, -.18), w(1, .14, .02), w(1, .08, .05), w(1, 0, .05, 1), w(1, 0, .05, 1), w(1, .05, .05, 1), w(1, .05, .05, 1), w(1, .1, .05, 1), w(1, .22, .0, 1)],
  lot: Array.from({ length: 8 }, (_, i) => { const a = i / 8 * 2 * Math.PI; return { k: .86, znak: 1, rx: .35 * Math.sin(a), ry: a + .35, rz: .25 + .2 * Math.sin(a) }; }),
};
