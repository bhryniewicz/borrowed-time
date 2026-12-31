// node poza.mjs → JSON: pola płynu w kolbie na każdej klatce, dla mat_hook.py
import { pose, TAPES } from './ruch.js';
console.log(JSON.stringify(Object.fromEntries(TAPES.flatMap((t) => Array.from({ length: t.frames }, (_, i) => { const { level, slosh, ph, boil, flow, crack } = pose(t.name, i); return [`${t.name}_${i}`, { level, slosh, ph, boil, flow, crack }]; })))));
