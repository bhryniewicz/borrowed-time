# worker_salter – solarz „Undevil Inc."

`bash run.sh` (ok. 15 s) → `assets/sprites/v3/roj/worker_salter{,_idle,_attack,_shot}.png`; podgląd (`podglad.png`, `podglad.gif`,
`strzal.png`) w katalogu roboczym z `run.sh`. Surowe rendery kasuje sam skrypt.

Klatka postaci 160×160 (kratka 80×80 ×2), kotwica: środek dołu, stopy 4 px nad dołem klatki. Zwrócony w LEWO (horda idzie w prawo).

| Taśma | Klatki | Tempo w podglądzie | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 160 ms | klatka 0 = `worker_salter.png`; oddech 1 komórka, buty stoją |
| `_attack` | 8, bez pętli | 80 ms | miech w tył (1–2), **`hit_frame` = 3**, odrzut (4–5), powrót; klatka 0 = `_idle` 0 |
| `_shot` | 6, bez pętli | 80 ms | klatka 192×96, lot w LEWO; start razem z klatką 3 ataku |

Zaczepienie strzału: punkt (186, 48) klatki `_shot` na wylocie lejka = (39, 101) klatki `_attack` 3 (`muzzle.json`);
czyli lewy górny róg `_shot` = lewy górny róg postaci + (−147, 53). Zasięg chmury ok. 150 px od wylotu.

`scene.js`: `pose()` – cały ruch, `worker()` – bryła, `shot()` – kryształy soli. `pack.py`: rampy z tokenów, jasna obwódka, kontur.
