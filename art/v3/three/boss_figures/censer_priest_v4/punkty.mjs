// THREE_DIR=<pakiet three> node punkty.mjs – miejsca żaru kadzielnicy na każdej klatce taśm (px taśmy od stóp, w dół +), sekcja `censer` w data/boss_fx/censer_priest.json
import { register } from 'node:module'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const T = pathToFileURL(path.join(process.env.THREE_DIR, 'build/three.module.js')).href;
register('data:text/javascript,' + encodeURIComponent(`export const resolve = (s, c, n) => s === 'three' ? { url: ${JSON.stringify(T)}, shortCircuit: true } : n(s, c);`));
const { build, TAPES } = await import('./figure.js'), o = {};
for (const t of TAPES) if (t.name !== 'die') o[t.name] = Array.from({ length: t.frames }, (_, i) => build(t.name, i).spots.slice(0, 2)).map(([x, y]) => [Math.round(x * 32), -Math.round(y * 32)]);
console.log(JSON.stringify(o));
