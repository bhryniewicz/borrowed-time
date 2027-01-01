// Pompa Solna: bryła i pozy ze starej sceny (roj_25_12/trap_v3_salt_pump), uproszczona do wyglądu matowego (mat.json).
import { maszyna } from '../_wspolne/scena.mjs';
const ZAR = { idle: [1, 1.05, 1.12, 1.18, 1.12, 1.05], work: [1, 1.08, 1.18, 1.3, 1.5, 1.4, 1.25, 1.1] };
export const { build, REST } = await maszyna(new URL('../../roj_25_12/trap_v3_salt_pump/scene.js', import.meta.url), {
  kadr: [120, 236],
  klatka: (api, t, i) => api.render(t === 'idle' ? i : 6 + i),
  mat: (m) => m.userData.id,
  zaokraglij: { 3: [1], 1.2: [2], 1.6: [3, 4, 15, 18] },
  // drobnica w skali gry (1 j. sceny = 1 px ekranu): okruchy soli i manometr większe, krzyż szerszy
  zmien: (m, mt) => { const b = m.geometry.type === 'BoxGeometry'; if (mt === 18 && b) m.scale.setScalar(m.position.y > 21.4 ? 1.9 : 0); if (mt === 11 && Math.abs(m.position.y - 44) < .1) m.scale.set(1.25, 1, 1.25); if (mt === 19) m.scale.set(1.35, 1, 1.35); },
  zar: (t, i) => ({ zar: (ZAR[t] || [1])[i], faza: i / (t === 'work' ? 8 : 6) }),
});
