# ZATRZYMANA GODZINA – efekt umiejętności Zegara Pokuty (25.12.2026)

`scene.js` (three.js) → `render.mjs` (przebiegi id + światło, ×6) → `pack.py` (komórki, rampy z tokenów, kontur, ×2 Nearest).

| Taśma (`assets/sprites/v3/roj/ability_penance_clock_*.png`) | Klatka | Kl. · fps | `hit_frame` | Kotwica | Warstwa, skala |
| --- | --- | --- | --- | --- | --- |
| `cast` – tarcza wychodzi z zegara, wskazówki pędzą i stają, blaknie, odłamki zawisają | 160×160 | 8 · 14 | 4 | 80, 80 (środek tarczy pułapki = środek `rect` minus 10 px w pionie) | nad, ×1 |
| `dial` – stojąca tarcza, 12 odcinków czerwonego łuku gaśnie (cała taśma = 4 s) | 160×160 | 12 · 3 | 0 | jak `cast` | nad, ×1 |
| `wave` – wyblakła tarcza zegara (XII, III, VI, IX) rozchodzi się po posadzce i staje | 512×256 | 8 · 12 | 1 | 256, 128 (środek; 20 px pod środkiem pułapki) | pod, ×3 (podgląd: ×2) |

Żadna taśma nie jest pętlą. Kolejność: `cast` od 0 → `wave` tak, by jej kl. 1 wypadła w kl. 4 `cast` (opóźnienie ok. 0,2 s) → po `cast` `dial`
(`hold: true`, `speed` = 4 / pozostały czas strefy) → na koniec strefy `cast` z `backward: true` (wskazówki ruszają, tarcza wraca do zegara).
`cast[7]` i `dial[0]` różnią się tylko łukiem, więc przejście nie skacze. Powidoki stworów nie są w taśmach – rysuje je kod ze sprite'a stwora.

```
THREE_DIR=<…>/node_modules/three ./run.sh <katalog podglądu>
```
