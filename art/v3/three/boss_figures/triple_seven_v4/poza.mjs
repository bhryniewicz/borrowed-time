// node poza.mjs → JSON: pola pozy z tablicami (lampki, oczy, żar) na każdej klatce, dla mat_hook.py
import { pose, TAPES } from './ruch.js';
console.log(JSON.stringify(Object.fromEntries(TAPES.filter((t) => t.fps).flatMap((t) => Array.from({ length: t.frames }, (_, i) => { const { lamp, eyes, glow, ember } = pose(t.name, i); return [`${t.name}_${i}`, { lamp, eyes, glow, ember }]; })))));
