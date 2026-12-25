# mob_brute – rogaty osiłek hordy

`bash run.sh` (ok. 25 s) → `assets/sprites/v3/roj/mob_brute.png` i taśmy `mob_brute_{idle,walk,hit,die}.png`; podgląd (`podglad.png`, `podglad.gif`)
w katalogu roboczym z `run.sh`, surowe rendery kasują się same. Klatka 160×160 (kratka 80×80 ×2), kotwica: środek dołu, przodem w PRAWO.

| Taśma | Klatki | ms/klatkę | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 170 | oddech, para z nozdrzy; klatka 0 = `mob_brute.png` |
| `_walk` | 8, pętla | 120 | w miejscu; stopa cofa się równo przez 60 % cyklu; przesuw bez ślizgania: ok. 45 px na cykl (ok. 47 px/s przy 160 px) |
| `_hit` | 4, raz | 80 | klatka 0 = błysk, 1 = największy odrzut, potem powrót do idle |
| `_die` | 8, raz | 110 | odrzut, upadek na kolana, od klatki 2 rozpad w zieloną ektoplazmę; obręcze spadają na posadzkę |

`scene.js` – bryły i pozy (`pose()`), `pack.py` – kolory z tokenów, obwódka, dym, kurz, obręcze na posadzce, podgląd.
