# worker_catcher – łapacz duchów (pracownik firmy)

`bash run.sh` → `assets/sprites/v3/roj/worker_catcher{,_idle,_attack,_shot}.png`; podgląd (`podglad.png`, `podglad.gif`) w katalogu
roboczym z `run.sh`. Surowe rendery kasuje sam skrypt. Zwrócony w LEWO (horda idzie w prawo).

Broń: kowalski miech ssący z dwiema deskami i skórzaną harmonijką, mosiężna tuba, manometr, pod szyją wisi szklana butla
na ektoplazmę. Szarpnięcie górnej deski zasysa zielony dym, poziom w butli rośnie.

| Taśma | Klatka | Klatki | Tempo w podglądzie | Uwagi |
| --- | --- | --- | --- | --- |
| `_idle` | 160×160 | 6, pętla | 6 kl./s | klatka 0 = `worker_catcher.png` |
| `_attack` | 160×160 | 8, raz | 10 kl./s | **`hit_frame` = 3** (szarpnięcie miecha); 1–2 ściśnięcie, 3–5 ssanie, 6–7 domknięcie i para |
| `_shot` | 160×80 | 6, raz | 12 kl./s | start razem z `hit_frame`; prawy brzeg = wylot tuby, lewy = cel |

Kotwica postaci: środek dołu klatki (podeszwy 4 px wyżej). Wylot tuby w klatce 160×160: spoczynek (36, 99), klatki ataku 3–5
ok. (38, 93). Strzał kładź tak, by punkt (150, 40) jego klatki wypadł w wylocie tuby.
