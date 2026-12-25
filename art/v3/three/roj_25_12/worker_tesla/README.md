# worker_tesla – operator cewki Tesli

`bash run.sh` (ok. 20 s) → `assets/sprites/v3/roj/worker_tesla{,_idle,_attack,_hit,_shot}.png` + podgląd w katalogu roboczym;
surowe rendery kasuje sam skrypt. Klatka postaci 160×160 (kratka 80×80 ×2), kotwica: środek dołu, najniższy piksel 2 px nad
dołem klatki. Zwrócony w LEWO (horda idzie w prawo). Stopy leżą na x 60–119, ok. 10 px w prawo od środka – z lewej miejsce na lancę.

| Taśma | Klatki | Tempo | Uwagi |
| --- | --- | --- | --- |
| `_idle` | 6, pętla | 6 kl./s | klatka 0 = `worker_tesla.png` |
| `_attack` | 8, bez pętli | 12 kl./s | 0–3 ładowanie, **`hit_frame` = 4** (błysk wylotu), 5–7 powrót |
| `_hit` | 4, bez pętli | 12 kl./s | 0 = błysk trafienia |
| `_shot` | 6 po 256×96, bez pętli | 18 kl./s | 0 lider, 1 pełny błysk, 2–3 przeskok, 4–5 gaśnięcie |

Strzał: zaczep (252, 48) kładziemy na wylot lancy = piksel (27, 93) klatki 4 ataku; cel wypada w (24, 48). Klatka 1 strzału razem
z klatką 4 ataku (klatka 0 jeszcze na klatce 3). Inna odległość: skala x = odległość / 228, obrót do celu, filtr Nearest.

`scene.js`: `pose()` – ruch, `build()` – bryła, `shot()` – piorun. `pack.py`: rampy z tokenów, łuki 2D, żar uzwojenia (`CHARGE`).
