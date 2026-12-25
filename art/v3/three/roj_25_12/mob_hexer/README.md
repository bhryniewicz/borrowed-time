# mob_hexer – demon-urzędnik rzucający klątwy (25.12.2026)

Chudy demon z czaszką kozła, biretem i monoklem, w podartej todze; w wyciągniętej ręce dymiący zwój klątwy, w drugiej pióro.
Klatka 160×160 (kratka 80×80 ×2), kotwica: środek dołu, zwrócony w PRAWO (marsz hordy od schodów po lewej).

| Taśma | Klatki | Tempo | Pętla |
| --- | --- | --- | --- |
| `mob_hexer_idle.png` | 6 | 6 kl./s | tak; klatka 0 = `mob_hexer.png` |
| `mob_hexer_walk.png` | 8 | 10 kl./s | tak; stopa cofa się o ok. 6,4 px na klatkę → bez ślizgania ok. 64 px/s |
| `mob_hexer_hit.png` | 4 | 12 kl./s | nie; klatka 0 = trafienie (błysk) |
| `mob_hexer_die.png` | 8 | 10 kl./s | nie; rozpad w ektoplazmę, bez krwi, od klatki 2 |

```
THREE_DIR=<…>/node_modules/three node render.mjs <raw>
python3 pack.py <raw> <katalog podglądu>
```
`scene.js` – bryła i pozy (`pose()`), `pack.py` – pikselizacja, rampy z tokenów, dym, błysk i rozpad. Pliki robocze, poza manifestem.
