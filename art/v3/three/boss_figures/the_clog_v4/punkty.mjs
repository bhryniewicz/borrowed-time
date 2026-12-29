// THREE_DIR=<pakiet three> node punkty.mjs > data/boss_fx/the_clog.json – miejsca efektów na każdej klatce taśm (px taśmy od stóp)
import { register } from 'node:module'; import path from 'node:path'; import { pathToFileURL } from 'node:url';
const T = pathToFileURL(path.join(process.env.THREE_DIR, 'build/three.module.js')).href;
register('data:text/javascript,' + encodeURIComponent(`export const resolve = (s, c, n) => s === 'three' ? { url: ${JSON.stringify(T)}, shortCircuit: true } : n(s, c);`));
const { build, TAPES } = await import('./figure.js'), o = { shoulder: {}, belly: {} };
for (const t of TAPES) for (let i = 0; i < t.frames; i++) { const p = build(t.name, i).spots; for (const k in o) (o[k][t.name] ??= []).push([Math.round(p[k][0] * 32), -Math.round(p[k][1] * 32)]); }
delete o.shoulder.die; delete o.belly.die;
const rows = (k) => Object.entries(o[k]).map(([n, v]) => `    "${n}": ${JSON.stringify(v)}`).join(',\n');
console.log(`{\n  "note": "Zator (scripts/ui/boss_fx/the_clog.gd) · ROBOCZE. Miejsca na każdej klatce taśm figury, px taśmy od stóp, figura zwrócona w prawo; pisze art/v3/three/boss_figures/the_clog_v4/punkty.mjs. shoulder: ujście na lewym barku (stąd odrywa się twarz), belly: okno z zaworem (tu wraca)",\n  "shoulder": {\n${rows('shoulder')}\n  },\n  "belly": {\n${rows('belly')}\n  }\n}`);
