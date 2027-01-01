// Zegar Pokuty: bryła i pozy ze starej sceny (roj_25_12/trap_v3_penance_clock), uproszczona do wyglądu matowego (mat.json).
import { maszyna } from '../_wspolne/scena.mjs';
import { WEJSCIA } from '../_wspolne/wejscia.mjs';
const ZAR = { idle: [1, 1.05, 1.12, 1.18, 1.12, 1.05], work: [1, 1.05, 1.1, 1.18, 1.28, 1.4, 1.5, 1.2] };
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_penance_clock/scene.js', import.meta.url), {
  ...WEJSCIA.penance_clock,
  kadr: [120, 236],
  zaokraglij: { 1.6: [1], 1.5: [2] },
  // drobnica w skali gry: trzy grubsze zwoje cewki zamiast czterech, kreski tarczy i wskazówki szersze, łuki prądu grubsze
  zmien: (m, mt) => {
    if (mt === 16) { const k = Math.round((m.position.y - 108.5) / 3.1); if (k > 2) return false; m.position.y = 109.3 + k * 4.2; m.scale.set(1.05, 1.05, 1.45); }
    if (mt === 6 && m.geometry.type === 'BoxGeometry' && m.parent.type !== 'Group') m.scale.x = m.geometry.parameters.width > 2 ? 1.3 : 1.8;
    if (mt === 1 && m.position.y === 10) { m.position.y = 9; m.scale.y = 1.33; }   // stopień wchodzi w cokół, żeby linia styku była gładka
    if (mt === 11 && m.geometry.type === 'CylinderGeometry') m.scale.set(3.1, 1.12, 3.1);
  },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
