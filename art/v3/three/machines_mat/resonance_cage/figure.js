// Klatka Rezonansu: bryła i pozy ze starej sceny (roj_25_12/trap_v3_resonance_cage), uproszczona do wyglądu matowego (mat.json).
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const P = JSON.parse((await import('node:fs')).readFileSync(new URL('../../roj_25_12/trap_v3_resonance_cage/frames.json', import.meta.url)));
const KAMIEN = Array.from({ length: 15 }, (_, k) => 80 + k);
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_resonance_cage/scene.js', import.meta.url), {
  ...WEJSCIA.resonance_cage, kadr: [120, 236],
  zaokraglij: { 1.4: KAMIEN, 1: [14, 15, 17, 18], 1.2: [23, 29, 38, 44, 123, 124, 125, 126] },
  // drobnica w skali gry (1 j. sceny = 1 px ekranu): trzy wysokie stopnie zamiast pięciu, szersze obejmy, większe kolce i oczy
  zmien: (m, n) => {
    if (n >= 84 && n <= 88) { if (n % 2) return false; m.scale.y = 1.8; m.position.y -= 1.5; }
    if ([23, 29, 38, 44].includes(n)) m.scale.y = 1.5;
    if (n === 31 || n === 40) m.scale.set(1.7, 1.9, 1.9);
    if (n >= 123 && n <= 126) m.scale.y = 1.5;
    if (n === 205) m.scale.multiplyScalar(1.45);
    if (n === 212) m.scale.set(1.25, 1.2, 1);
  },
  zar: (t, i) => { const f = P.find((q) => q.name === t + i) || P[0]; return { zar: 1.05 + .18 * Math.max(0, f.pulse), faza: f.t }; },
});
