// node --experimental-default-type=module punkty.mjs > data/boss_fx/triple_seven.json – środek okna bębnów na każdej klatce (px taśmy od stóp),
// liczony z tej samej pozy i tych samych przekształceń co figure.js (cabS -> world -> w0)
import { pose, TAPES } from './ruch.js';
const sm = (a, b, x) => { const t = Math.max(0, Math.min(1, (x - a) / (b - a))); return t * t * (3 - 2 * t); }, rot = (x, y, cx, cy, a) => [cx + (x - cx) * Math.cos(a) - (y - cy) * Math.sin(a), cy + (x - cx) * Math.sin(a) + (y - cy) * Math.cos(a)];
const at = (q) => { const Y = 5.6 * .985, Z = .75, k = .30 * sm(.6, 5.2, 5.6), cy = Math.cos(.27), sy = Math.sin(.27); let p = rot(Z * sy, Y + k * Z * cy, 0, 1, q.cab - .022 * sm(1, 6, 5.6)); p = [p[0], p[1] - 2.2 * q.crush];
  p = rot(p[0], p[1] * (1 - .05 * q.squash * sm(0, 3, p[1])), q.tilt < 0 ? 2.6 : -2.6, 0, q.tilt); return [Math.round((p[0] + q.dx) * 32), Math.round(-(p[1] + q.hop) * 32)]; };
const rows = TAPES.filter((t) => t.fps).map((t) => `    "${t.name}": ${JSON.stringify(Array.from({ length: t.frames }, (_, i) => at(pose(t.name, i))))}`);
console.log(`{\n  "note": "Pan 777 (scripts/ui/boss_fx/triple_seven.gd) · ROBOCZE. chest: środek okna bębnów na każdej klatce taśm figury, px taśmy od stóp (art/v3/three/boss_figures/triple_seven_v4/punkty.mjs)",\n  "chest": {\n${rows.join(',\n')}\n  }\n}`);
