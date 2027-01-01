// r, h – rozlanie i grubość laku; krople odpryskują i zastygają obok (rzut 0…1).
export const REST = ['stoi', 0];
export const KROPLE = [[2.75, 1.22, .13], [.35, 1.28, .11], [1.25, 1.2, .09], [3.9, 1.25, .10]];
const z = (r, h, znak, krople, rzut) => ({ r, h, znak, krople, rzut }), KON = z(.98, 1, 1, 1, 1);
const MALA = z(.44, .6, 1, 0, 1);
export const POZY = {
  rozlew: [z(.78, .5, 0, 0, .5), z(.92, .7, 0, 1.1, .8), z(1.04, .9, 0, 1.1, 1), z(1.02, 1.05, 1, 1, 1), z(.98, 1.05, 1, 1, 1), KON],
  stoi: [KON],
  mala: [[.30, .9], [.52, .5], [.47, .7], [.44, .6], [.44, .6], [.44, .6], [.44, .6], [.44, .6], [.44, .6], [.44, .6]].map(([r, h]) => ({ ...MALA, r, h })),
};
