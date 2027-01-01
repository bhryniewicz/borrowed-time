// Jak wywołać klatkę w starej scenie każdej pułapki i skąd wziąć numer materiału (sprawdzone: wszystkie się wczytują; sylwetki – tabela w ../README.md).
// figure.js maszyny: `import { WEJSCIA } from '../_wspolne/wejscia.mjs'` → maszyna(url, { ...WEJSCIA.<id>, kadr, zaokraglij, zmien, zar }).
import fs from 'node:fs';
const dane = (id, f) => JSON.parse(fs.readFileSync(new URL(`../../roj_25_12/trap_v3_${id}/${f}`, import.meta.url)));
const w = globalThis, NAZWY = [];
/** nazwa materiału → numer (kolejność pojawienia); spis wypisuje NAZWY */
const nr = (n) => (typeof n === 'number' ? n : (NAZWY.includes(n) || NAZWY.push(n), NAZWY.indexOf(n) + 1));
const ud = (k) => (m) => nr(m.userData[k]), uni = (m) => { const v = m.material.uniforms.id.value; return Math.round(typeof v === 'number' ? (v < 1 ? v * 255 : v) : v.x * 255); };
let P, api_;
export { NAZWY };
export const WEJSCIA = {
  horn_crusher: { klatka: (a, t, i) => a.render(t, i), mat: ud('m') },
  exorcism_bell: { klatka: (a, t, i) => w.shoot(t, i), mat: ud('mat') },
  relic_mill: { klatka: (a, t, i) => { api_ = w.api; return w.api.render(t, i, false); }, mat: (m) => nr(api_.parts[m.pid]) },
  fear_condenser: { klatka: () => w.shoot(), mat: ud('m') },                                     // jedna poza; ruch tylko w pack.py
  sacred_light: { klatka: (a, t, i) => w.shoot(t === 'idle' ? i / 6 : (i * 3 / 8) % 1, t === 'idle' ? -.6 : [-.6, -1, -1.45, -1.9, -2.3, -2.5, -1.6, -1][i], false), mat: uni },
  sigil_projector: { klatka: (a, t, i) => w.shoot((P ||= dane('sigil_projector', 'poses.json'))[t][i]), mat: (m) => m.userData.id + 1 },   // numer = część, nie materiał
  penance_clock: { przed: () => { P = dane('penance_clock', 'poses.json'); w.location = { search: `?p=${encodeURIComponent(JSON.stringify(P.idle[0]))}` }; w.__pomin = 1e9; },
    klatka: async (a, t, i) => { w.location = { search: `?p=${encodeURIComponent(JSON.stringify(P[t][i]))}` }; await import(new URL(`../../roj_25_12/trap_v3_penance_clock/scene.js?k=${t}${i}`, import.meta.url)); }, mat: ud('mat') },
  resonance_cage: { klatka: (a, t, i) => w.shoot((P ||= dane('resonance_cage', 'frames.json')).find((f) => f.name === t + i)), mat: uni },
  mist_compressor: { klatka: (a, t, i) => { api_ ||= a.make(); return api_.render(+(t === 'work'), t === 'idle' ? .1 + i * Math.PI / 18 : .55 + i * Math.PI / 12, true); }, mat: (m) => m.userData.id + 1 },   // numer = część
  soul_separator: { klatka: (a, t, i) => w.render(t + i), mat: ud('id') },
  ecto_still: { klatka: (a, t, i) => w.api.render(t === 'work', i, t === 'work' ? 8 : 6), mat: ud('id') },
  seal_generator: { klatka: (a, t, i) => w.shoot((P ||= dane('seal_generator', 'frames.json'))[`${t}_${i}`]), mat: ud('mat') },
  cleansing_furnace: { przebieg: 1, klatka: (a, t, i) => a.render((P ||= dane('cleansing_furnace', 'poses.json'))[`p${t[0]}${i}`]), mat: uni },   // pierwszy render to mapa cienia
  curse_splitter: { klatka: (a, t, i) => w.shoot((P ||= dane('curse_splitter', 'frames.json'))[`${t}_${i}`]), mat: ud('mat') },
  sin_archive: { klatka: (a, t, i) => { api_ = w.api; P ||= dane('sin_archive', 'frames.json'); return w.api.render({ ...P.base, ...P[t][i] }); }, mat: (m) => nr(api_.parts[m.pid]) },
};
