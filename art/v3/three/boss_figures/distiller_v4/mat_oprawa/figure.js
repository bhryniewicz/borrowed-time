// Oprawa kolby i ssawka (gadget z ../figure.js) jako osobna „postać” dla _mat/bufory.mjs; GADGET=mount|cup. Woła ../mat_fx.py.
import { gadget } from '../figure.js';
export const REST = [process.env.GADGET, 0], build = (n) => gadget(n), pose = () => ({});
